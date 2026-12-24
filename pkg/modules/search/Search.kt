package blood

/** Android has no search an app can count on being shown in: see docs/device.md. */
class SearchPlugin : Plugin(), SearchCalls {
    override suspend fun here() = SearchEvent.Here(false)
    override suspend fun add(items: List<SearchItem>) = none()
    override suspend fun remove(at: List<String>) = none()
    override suspend fun clear() = none()
    private fun none(): Unit = throw Failure("unavailable", "This phone's search cannot be filled by an app.")
}
