package blood

import android.content.Intent
import android.net.Uri

class FilesModule : Module() {
    override fun setup() {
        on("read") { call -> val path = call.args.text(); work(call) { val bytes = files.open(path).use { it.readBytes() }; call.reply("data") { text(path); data(bytes) } } }
        on("write") { call -> val path = call.args.text(); val bytes = call.args.data(); work(call) { files.write(path, bytes); call.reply("done") { text(path) } } }
        on("remove") { call -> val path = call.args.text(); work(call) { files.at(path).deleteRecursively(); call.reply("done") { text(path) } } }
        on("list") { call ->
            val path = call.args.text()
            work(call) {
                val found = if (path.startsWith("asset:")) activity.assets.list("assets/${path.drop(6).trim('/')}".trim('/')).orEmpty().map { Triple(it, 0L, !it.contains('.')) }
                    else files.at(path).listFiles()?.map { Triple(it.name, if (it.isDirectory) 0L else it.length(), it.isDirectory) } ?: throw Failure("missing", "There is no folder $path.")
                call.reply("names") { text(path); list(found.sortedBy { it.first }) { text(it.first); long(it.second); flag(it.third) } }
            }
        }
        on("pick") { call ->
            val many = call.args.flag(); val kinds = call.args.list { call.args.text() }.mapNotNull(::type)
            visit(Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType(kinds.singleOrNull() ?: "*/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, many)
                .apply { if (kinds.size > 1) putExtra(Intent.EXTRA_MIME_TYPES, kinds.toTypedArray()) }) { answer ->
                val from = uris(answer)
                if (from.isEmpty()) call.fail("cancelled", "Nothing was picked.")
                else work(call) { val paths = from.map { files.take(it, "picked") }; call.reply("picked") { list(paths) { text(it) } } }
            }
        }
    }
    /** Apple's names for kinds of files, which apps give, as Android's. */
    private fun type(name: String): String? = when (name) {
        "public.image" -> "image/*"; "public.png" -> "image/png"; "public.jpeg" -> "image/jpeg"; "public.movie", "public.video" -> "video/*"; "public.audio" -> "audio/*"
        "com.adobe.pdf" -> "application/pdf"; "public.text" -> "text/*"; "public.plain-text" -> "text/plain"; "public.comma-separated-values-text" -> "text/csv"; "public.json" -> "application/json"
        "public.zip-archive" -> "application/zip"; "public.html" -> "text/html"; "public.item", "public.data", "public.content" -> "*/*"
        else -> if (name.contains('/')) name else null
    }
    companion object {
        fun uris(answer: Intent?): List<Uri> = answer?.clipData?.let { c -> List(c.itemCount) { c.getItemAt(it).uri } } ?: listOfNotNull(answer?.data)
    }
}
