package blood

/** Apple has no sheet of its own on Android: an app there signs in on Apple's web page, with its server. */
class AppleidModule : Module() {
    override fun setup() {
        on("here") { call -> call.reply("here") { flag(false) } }
        for (name in listOf("sign_in", "check")) on(name) { throw Failure("unavailable", "Sign in with Apple is only on Apple's devices.") }
    }
}
