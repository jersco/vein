package blood

import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.mlkit.vision.documentscanner.GmsDocumentScannerOptions
import com.google.mlkit.vision.documentscanner.GmsDocumentScanning
import com.google.mlkit.vision.documentscanner.GmsDocumentScanningResult
import java.util.UUID
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** Google's scanner, which lives in Play services: a phone without them cannot scan. */
class ScannerPlugin : Plugin(), ScannerCalls {
    override suspend fun here(): ScannerEvent = ScannerEvent.Here(
        if (GoogleApiAvailability.getInstance().isGooglePlayServicesAvailable(context) == ConnectionResult.SUCCESS) NativeHere.Yes else NativeHere.NoneHere)

    override suspend fun scan(most: Long): ScannerEvent {
        val options = GmsDocumentScannerOptions.Builder().setScannerMode(GmsDocumentScannerOptions.SCANNER_MODE_FULL)
            .setGalleryImportAllowed(true).setResultFormats(GmsDocumentScannerOptions.RESULT_FORMAT_JPEG)
        if (most > 0) options.setPageLimit(most.toInt())
        val sender = suspendCoroutine { c ->
            GmsDocumentScanning.getClient(options.build()).getStartScanIntent(activity)
                .addOnSuccessListener { c.resume(it) }
                .addOnFailureListener { c.resumeWithException(Failure("unavailable", it.message ?: "This device cannot scan.")) }
        }
        val data = suspendCoroutine { c -> visit(sender) { c.resume(it) } }
        val pages = GmsDocumentScanningResult.fromActivityResultIntent(data)?.pages.orEmpty()
        if (pages.isEmpty()) throw Failure("cancelled", "Nothing was scanned.")
        val run = UUID.randomUUID()
        return suspendCoroutine { c ->
            beside {
                c.resumeWith(runCatching {
                    ScannerEvent.Pages(pages.mapIndexed { n, page ->
                        val path = "tmp:scan-$run-${n + 1}.jpg"
                        context.contentResolver.openInputStream(page.imageUri)!!.use { from -> files.write(path) { to -> from.copyTo(to) } }
                        path
                    })
                })
            }
        }
    }
}
