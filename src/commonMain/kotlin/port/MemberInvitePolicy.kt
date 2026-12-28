package port

/** Hosts may restrict attribution to registration. Preserve supplemental binding by default. */
data class MemberInvitePolicy(val allowSupplementalBinding: Boolean = true)
