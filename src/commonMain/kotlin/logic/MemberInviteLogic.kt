package logic

import model.MemberInviteCode
import model.MemberInviteRecord
import model.Account
import table.MemberInviteCodeTable
import table.MemberInviteRecordTable
import table.AccountTable
import neton.database.api.DbContext
import neton.database.dsl.*
import neton.logging.Logger
import neton.core.http.BadRequestException
import neton.core.http.HttpException
import neton.core.http.NetonErrorCode
import neton.core.http.NotFoundException
import kotlin.time.Clock
import kotlin.random.Random

/**
 * 邀请码(MEMBER_INVITE_CODE v1.0)。
 *
 * 注意:不用 @Logic —— 需要注入可选的 [port.MemberInvitePort](KSP Logic 装配只支持
 * log/db 固定依赖),在 [init.MemberRuntimeBootstrap] 手动装配(MemberSignInLogic 同款)。
 *
 * 关键不变量:
 * - 一个用户只绑定一次(invitee_user_id UNIQUE 幂等锚点)。
 * - used_count 递增与 record 写入同一事务(评审 C:码被消耗则用户必已绑上)。
 * - 自动加好友弱一致:绑定成功、加好友失败 → FAILED 可补偿,不回滚(评审拍板 §2-6)。
 */
class MemberInviteLogic(
    private val log: Logger,
    private val db: DbContext,
    private val invitePort: port.MemberInvitePort? = null,
    private val rewardRegistry: port.MemberInviteRewardRegistry? = null,
    private val policy: port.MemberInvitePolicy = port.MemberInvitePolicy(),
) {

    // ─────────── 生成与校验 ───────────

    /** 生成 8 位邀请码(排除 0/O/1/I);唯一索引兜底,冲突重试。 */
    private fun randomCode(): String =
        (1..8).map { CODE_ALPHABET[Random.nextInt(CODE_ALPHABET.length)] }.joinToString("")

    /**
     * 校验邀请码可用性;返回码实体。
     * 任一不满足抛 BadRequestException(统一文案,不泄露具体原因给枚举攻击)。
     *
     * **自己的码不再拒绝**:每个用户都能有自己的码(见 [getOrCreateMyCode]),而开启
     * `inviteCodeRequired` 后未绑定就进不了主界面——拒绝自绑等于把码主永久关在补全页外面。
     * 自绑改为在 [applyInTx] 里记成"无邀请人"(见那里),加好友与邀请奖励都不会触发。
     */
    suspend fun validate(rawCode: String): MemberInviteCode {
        val code = rawCode.trim()
        if (code.isEmpty()) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        val entity = MemberInviteCodeTable.oneWhere { MemberInviteCode::code eq code }
            ?: throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        val now = Clock.System.now().toEpochMilliseconds()
        if (entity.status != 1) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        if (entity.expiresAt != null && entity.expiresAt <= now) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        if (entity.maxUses > 0 && entity.usedCount >= entity.maxUses) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        val owner = entity.ownerUserId
        if (owner != null) {
            val inviter = AccountTable.get(owner)
            if (inviter == null || inviter.status == 0) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        }
        return entity
    }

    // ─────────── 绑定(注册时 / 注册后补填共用) ───────────

    /**
     * 事务内绑定:原子计数 + 写 record。**必须在 db.transaction 内调用**
     * (注册路径与用户插入同事务;补填路径自带事务)。返回 record(含自增 id)。
     */
    suspend fun applyInTx(
        codeEntity: MemberInviteCode,
        inviteeUserId: Long,
        registerMode: String,
        registerIdentifierMasked: String?,
        bindScene: Int,
    ): MemberInviteRecord {
        if (bindScene != 1 && !policy.allowSupplementalBinding)
            throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        // 自绑(码主填自己的码):记来源但**不算一次使用**,也**没有邀请人**。
        //
        // 「谁邀请了你」这个问题,码主没有答案——inviterUserId=null 是这条记录的事实,
        // 不是兜底值。下游 dispatchAutoFriend / dispatchInviteReward 都已经在 inviter
        // 为空时返回,所以自绑天然不加好友、不发奖励,也就没有自邀刷奖的口子(那正是
        // 旧的 INVITE_CODE_SELF 拒绝想防的事)。used_count 同理不加:自己不是自己的下线。
        val selfBind = codeEntity.ownerUserId != null && codeEntity.ownerUserId == inviteeUserId
        if (!selfBind) {
            // 行级原子计数,防并发超发(评审 C:与 record 同事务,record 失败整体回滚)
            val updated = db.execute(
                "UPDATE member_invite_codes SET used_count = used_count + 1, updated_at = :now " +
                    "WHERE id = :id AND (max_uses = 0 OR used_count < max_uses)",
                mapOf("id" to codeEntity.id, "now" to Clock.System.now().toEpochMilliseconds()),
            )
            if (updated == 0L) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        }
        val record = MemberInviteRecordTable.insert(
            MemberInviteRecord(
                codeId = codeEntity.id,
                code = codeEntity.code,
                inviterUserId = codeEntity.ownerUserId.takeUnless { selfBind },
                inviteeUserId = inviteeUserId,
                registerMode = registerMode,
                registerIdentifierMasked = registerIdentifierMasked,
                bindScene = bindScene,
                autoFriendStatus = 0,
                boundAt = Clock.System.now().toEpochMilliseconds(),
            ),
        )
        log.info(
            "member.invite.bound",
            mapOf(
                "recordId" to record.id, "code" to codeEntity.code,
                "invitee" to inviteeUserId, "scene" to bindScene, "selfBind" to selfBind,
            ),
        )
        return record
    }

    /**
     * 事务提交后的自动加好友(弱一致):owner 为空 → SKIPPED;
     * port 未装配 → SKIPPED(builtin 模式);失败 → FAILED + error,可补偿。
     */
    suspend fun dispatchAutoFriend(recordId: Long) {
        val record = MemberInviteRecordTable.get(recordId) ?: return
        val inviter = record.inviterUserId
        if (inviter == null || invitePort == null) return // SKIPPED(默认 0)
        try {
            // 码级打招呼用语:表是 member 的,由这里解析后传给 adapter(空白视同未配置)。
            val welcome = MemberInviteCodeTable.get(record.codeId)
                ?.welcomeMessage?.trim()?.takeIf { it.isNotEmpty() }
            invitePort.autoFriend(inviter, record.inviteeUserId, record.code, welcome)
            MemberInviteRecordTable.update(record.copy(autoFriendStatus = 1, autoFriendError = null))
            log.info("member.invite.auto_friend.success", mapOf("recordId" to recordId))
        } catch (e: Exception) {
            MemberInviteRecordTable.update(
                record.copy(autoFriendStatus = 2, autoFriendError = e.message?.take(255)),
            )
            log.warn("member.invite.auto_friend.failed", mapOf("recordId" to recordId, "error" to (e.message ?: "")))
        }
    }

    /**
     * 事务提交后触发所有已注册的邀请奖励回调(弱一致,与 autoFriend 同位)。
     * 计算邀请人累计成功邀请数作为阈值锚点;单回调失败只记录、不影响其它。
     */
    suspend fun dispatchInviteReward(recordId: Long) {
        val registry = rewardRegistry ?: return
        if (registry.listeners.isEmpty()) return
        val record = MemberInviteRecordTable.get(recordId) ?: return
        val inviter = record.inviterUserId ?: return
        val total = MemberInviteRecordTable.query {
            where { MemberInviteRecord::inviterUserId eq inviter }
        }.list().size.toLong()
        val event = port.MemberInviteRewardEvent(
            inviterUserId = inviter,
            inviteeUserId = record.inviteeUserId,
            recordId = recordId,
            code = record.code,
            totalInvited = total,
        )
        for (listener in registry.listeners) {
            try {
                listener.onInviteReward(event)
            } catch (e: Exception) {
                log.warn("member.invite.reward.failed",
                    mapOf("recordId" to recordId, "error" to (e.message ?: "")))
            }
        }
    }

    /** 注册路径绑定:计数+record 同一事务(评审 C)。bindScene=REGISTER。 */
    suspend fun applyInviteForNewUser(
        codeEntity: MemberInviteCode,
        inviteeUserId: Long,
        registerMode: String,
        identifierMasked: String?,
    ): MemberInviteRecord = db.transaction {
        applyInTx(codeEntity, inviteeUserId, registerMode, identifierMasked, bindScene = 1)
    }

    // ─────────── 补填(【我】页) ───────────

    suspend fun myBinding(userId: Long): MemberInviteRecord? =
        MemberInviteRecordTable.oneWhere { MemberInviteRecord::inviteeUserId eq userId }

    /** 注册后补填。已绑定 → 拒绝;成功返回 record。 */
    suspend fun bind(userId: Long, rawCode: String, registerMode: String, identifierMasked: String?): MemberInviteRecord {
        if (!policy.allowSupplementalBinding) throw BadRequestException(MemberErrorCodes.INVITE_CODE_INVALID)
        if (myBinding(userId) != null) throw BadRequestException(MemberErrorCodes.INVITE_ALREADY_BOUND)
        val entity = validate(rawCode)
        val record = db.transaction {
            applyInTx(entity, userId, registerMode, identifierMasked, bindScene = 2)
        }
        dispatchAutoFriend(record.id)
        dispatchInviteReward(record.id)
        return MemberInviteRecordTable.get(record.id) ?: record
    }

    // ─────────── 个人专属邀请码 ───────────

    /**
     * 获取当前用户的专属邀请码，不存在则生成（全员可有自己的码，用于分享邀请）。
     * 无限次数（maxUses=0）、永久有效。幂等：已有则直接返回。
     */
    suspend fun getOrCreateMyCode(userId: Long): MemberInviteCode {
        MemberInviteCodeTable.oneWhere { MemberInviteCode::ownerUserId eq userId }?.let { return it }
        val now = Clock.System.now().toEpochMilliseconds()
        var attempt = 0
        while (true) {
            val code = randomCode()
            if (MemberInviteCodeTable.oneWhere { MemberInviteCode::code eq code } == null) {
                return MemberInviteCodeTable.insert(
                    MemberInviteCode(
                        code = code, ownerUserId = userId, maxUses = 0, usedCount = 0,
                        status = 1, createdBy = userId, createdAt = now, updatedAt = now,
                    ),
                )
            }
            if (++attempt > 5) throw HttpException(NetonErrorCode.OPERATION_CONFLICT, MemberErrorCodes.INVITE_CODE_GENERATION_CONFLICT)
        }
    }

    // ─────────── Admin ───────────

    suspend fun adminCreate(input: MemberInviteCode): MemberInviteCode {
        val explicit = input.code.trim()
        if (explicit.isNotEmpty() && !CODE_REGEX.matches(explicit)) {
            throw HttpException(
                NetonErrorCode.INVALID_FORMAT,
                MemberErrorCodes.INVITE_CODE_FORMAT_INVALID,
                MemberErrorCodes.field("code", MemberErrorCodes.INVITE_CODE_FORMAT_INVALID),
            )
        }
        val now = Clock.System.now().toEpochMilliseconds()
        var attempt = 0
        while (true) {
            val code = explicit.ifEmpty { randomCode() }
            val exists = MemberInviteCodeTable.oneWhere { MemberInviteCode::code eq code }
            if (exists == null) {
                return MemberInviteCodeTable.insert(input.copy(code = code, usedCount = 0, createdAt = now, updatedAt = now))
            }
            if (explicit.isNotEmpty()) throw HttpException(
                NetonErrorCode.RESOURCE_ALREADY_EXISTS,
                MemberErrorCodes.INVITE_CODE_ALREADY_EXISTS,
                MemberErrorCodes.field("code", MemberErrorCodes.INVITE_CODE_ALREADY_EXISTS),
            )
            if (++attempt > 5) throw HttpException(NetonErrorCode.OPERATION_CONFLICT, MemberErrorCodes.INVITE_CODE_GENERATION_CONFLICT)
        }
    }

    suspend fun adminUpdate(input: MemberInviteCode) {
        val existing = MemberInviteCodeTable.get(input.id)
            ?: throw NotFoundException(MemberErrorCodes.INVITE_CODE_NOT_FOUND)
        // code/owner/usedCount 不可改(改码等于换码;owner 改绑争议大,v1 禁止)
        MemberInviteCodeTable.update(
            existing.copy(
                maxUses = input.maxUses,
                status = input.status,
                expiresAt = input.expiresAt,
                remark = input.remark,
                welcomeMessage = input.welcomeMessage,
                updatedAt = Clock.System.now().toEpochMilliseconds(),
            ),
        )
    }

    suspend fun adminGet(id: Long): MemberInviteCode? = MemberInviteCodeTable.get(id)

    suspend fun adminDelete(id: Long) {
        MemberInviteCodeTable.destroy(id)
    }

    suspend fun listAll(): List<MemberInviteCode> =
        MemberInviteCodeTable.query { orderBy(MemberInviteCode::id.desc()) }.list()

    suspend fun recordsOfCode(codeId: Long): List<MemberInviteRecord> =
        MemberInviteCodeTable.get(codeId)?.let { c ->
            MemberInviteRecordTable.query {
                where { MemberInviteRecord::codeId eq c.id }
                orderBy(MemberInviteRecord::id.desc())
            }.list()
        } ?: emptyList()

    suspend fun recordOfInvitee(inviteeUserId: Long): MemberInviteRecord? = myBinding(inviteeUserId)

    /**
     * 补偿:重放邀请奖励回调(与 [retryAutoFriend] 同款运维入口)。
     *
     * **不校验结果、也无法校验**:奖励落在哪个模块、用什么状态记录,member 一概不知道
     * (这正是 port 契约的目的)。所以本方法的语义只能是「把这条记录的奖励事件再发一遍」,
     * 幂等由各回调自己按 ref 保证 —— 网关那边是台账 ref 唯一约束,重放不会二次入账。
     * 调用方要确认是否真的到账,得去下游的账本看(网关:gateway_quota_transactions 里
     * `ref = invite:{recordId}:inviter|invitee` 的行)。这里返回成功只代表事件发出去了。
     *
     * 记录不存在必须**报错**而不是静默返回:[dispatchInviteReward] 对缺失记录是 `?: return`,
     * 那是给正常链路用的(不该因为一条脏记录影响注册);但运维手工补发时拿到 200 却什么都没发生,
     * 比拿到一个 400 糟得多 —— 他会以为已经补上了。
     */
    suspend fun retryInviteReward(recordId: Long) {
        MemberInviteRecordTable.get(recordId)
            ?: throw NotFoundException(MemberErrorCodes.INVITE_RECORD_NOT_FOUND)
        dispatchInviteReward(recordId)
        log.info("member.invite.reward.retried", mapOf("recordId" to recordId))
    }

    /** 后台补偿:对 FAILED 记录重试自动加好友。 */
    suspend fun retryAutoFriend(recordId: Long) {
        val record = MemberInviteRecordTable.get(recordId)
            ?: throw NotFoundException(MemberErrorCodes.INVITE_RECORD_NOT_FOUND)
        if (record.autoFriendStatus == 1) return
        dispatchAutoFriend(recordId)
        val after = MemberInviteRecordTable.get(recordId)
        if (after?.autoFriendStatus != 1) {
            log.warn("member.invite.autofriend.retry.failed", mapOf("recordId" to recordId, "error" to (after?.autoFriendError ?: "unknown")))
            throw HttpException(NetonErrorCode.SERVICE_UNAVAILABLE, MemberErrorCodes.INVITE_AUTO_FRIEND_RETRY_FAILED)
        }
    }

    companion object {
        private const val CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        // 自定义码放宽为任意 1-32 位非空白字符(用户拍板:纯数字如 "1" 也合法);
        // 随机生成仍用 8 位防混淆字母表。精确匹配、区分大小写。
        private val CODE_REGEX = Regex("^\\S{1,32}$")
    }
}
