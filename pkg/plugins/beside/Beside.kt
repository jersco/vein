package blood

/** Android shows no other programs: only a Mac app of `vein dev` does. */
class BesidePlugin : Plugin(), BesideCalls {
    override suspend fun watch(answers: Answers<BesideEvent>) {}
}
