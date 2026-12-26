package blood

class CellularPlugin : Plugin(), CellularCalls {
    override suspend fun about(): CellularEvent {
        val phone = context.getSystemService(android.telephony.TelephonyManager::class.java)
        // Before Android 13 the kind of network is only told to apps that may read the whole phone's state.
        val type = try { phone?.dataNetworkType ?: 0 } catch (_: SecurityException) { 0 }
        val generation = when (type) {
            0 -> ""; 20 -> "5G"; 13, 19 -> "4G"; 1, 2, 4, 7, 11, 16 -> "2G"; else -> "3G"
        }
        return CellularEvent.About(CellularAbout(generation, phone?.networkOperatorName ?: ""))
    }
}
