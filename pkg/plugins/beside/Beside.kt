package blood

/** Android shows no other programs: only a Mac app of `vein dev` does. */
class BesidePlugin : Plugin(), BesideCalls {
    override suspend fun watch(answers: Answers<BesideEvent>) {}
    override suspend fun go(file: String, seat: String, address: String): BesideEvent = throw Failure("unavailable", "Only a Mac shows other apps.")
    override suspend fun look(files: List<String>) {}
}
