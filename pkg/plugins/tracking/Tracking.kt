package blood

/** Android has no such question. Its advertising id comes with a library of Google's, which this does not bring. */
class TrackingPlugin : Plugin(), TrackingCalls {
    override suspend fun here() = TrackingEvent.Here(NativeHere.NoneHere)
    override suspend fun access(): TrackingEvent = none()
    override suspend fun advertisingId(): TrackingEvent = none()
    override suspend fun ask(): TrackingEvent = none()
    private fun none(): Nothing = throw Failure("unavailable", "Only Apple's devices ask about tracking.")
}
