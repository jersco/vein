package blood

/** Android has no seats: `vein do --seat` speaks to a Mac app. */
class SeatsPlugin : Plugin(), SeatsCalls {
    override suspend fun watch(answers: Answers<SeatsEvent>) { answers.send(SeatsEvent.All(SeatsThose(emptyList()))) }
}
