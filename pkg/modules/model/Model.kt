package blood

/** Android has Gemini Nano on a few phones, which Vein does not use yet: every Android phone answers that it has none. */
class ModelPlugin : Plugin(), ModelCalls {
    override suspend fun here() = ModelEvent.Here(ModelAvailability.NotThisPhone)
    override suspend fun ask(prompt: String, instructions: String, longest: Long, answers: Answers<ModelEvent>) = none()
    override suspend fun fill(prompt: String, instructions: String, shape: String, answers: Answers<ModelEvent>) = none()
    private fun none(): Unit = throw Failure("unavailable", "This phone has no model to ask.")
}
