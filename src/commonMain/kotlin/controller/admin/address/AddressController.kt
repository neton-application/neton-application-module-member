package controller.admin.address

import model.Address
import logic.MemberAddressLogic
import neton.core.annotations.Controller
import neton.core.annotations.Get
import neton.core.annotations.Permission

@Controller("/member/address")
class AddressController(private val logic: MemberAddressLogic) {

    @Get("/list")
    @Permission("member:address:query")
    suspend fun list(userId: Long): List<Address> = logic.listByUser(userId)
}
