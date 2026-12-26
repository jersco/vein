package blood

/** Apple has no sheet of its own on Android: an app there signs in on Apple's web page, with its server. */
class AppleidPlugin : Plugin(), AppleidCalls {
    override suspend fun here(): AppleidEvent = AppleidEvent.Here(NativeHere.NoneHere)
    override suspend fun signIn(wanted: AppleidWanted): AppleidEvent = no()
    override suspend fun check(user: String): AppleidEvent = no()
    private fun no(): Nothing = throw Failure("unavailable", "Sign in with Apple is only on Apple's devices.")
}
