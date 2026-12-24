package blood

import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import java.util.UUID

/** Google's scanner, which lives in Play services: a phone without them cannot scan. */
class ScannerModule : Module() {
    override fun setup() {
        on("here") { call -> call.reply("here") { flag(GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(context) == ConnectionResult.SUCCESS) } }
        on("scan") { call ->
            val most = call.args.int()
            val options = GmsDocumentScannerOptions.Builder().setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_FULL)
                .setGalleryImportAllowed(true).setResultFormats(GmsDocumentScannerOptions.RESULT_FORMAT_JPEG)
            if (most > 0) options.setPageLimit(most)
            GmsDocumentScanning.getClient(options.build()).getStartScanIntent(activity)
                .addOnSuccessListener { sender ->
                    try {
                        visit(sender) { data ->
                            val pages = GmsDocumentScanningResult.fromActivityResultIntent(data)?.pages.orEmpty()
                            if (pages.isEmpty()) return@visit call.fail("cancelled", "Nothing was scanned.")
                            val run = UUID.randomUUID()
                            work(call) {
                                val paths = pages.mapIndexed { n, page ->
                                    val path = "tmp:scan-$run-${n + 1}.jpg"
                                    context.contentResolver.openInputStream(page.imageUri)!!.use { from -> files.write(path) { to -> from.copyTo(to) } }
                                    path
                                }
                                call.reply("pages") { list(paths) { text(it) } }
                            }
                        }
                    } catch (e: Exception) { call.fail(e) }
                }
                .addOnFailureListener { call.fail("unavailable", it.message ?: "This device cannot scan.") }
        }
    }
}
