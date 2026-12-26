package blood

import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.container.Mp4OrientationData
import androidx.media3.effect.Presentation
import androidx.media3.transformer.AudioEncoderSettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.InAppMp4Muxer
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import java.io.File
import java.util.UUID
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

class CompressPlugin : Plugin(), CompressCalls {
    override suspend fun here(): CompressEvent = CompressEvent.Here(NativeHere.Yes)

    override suspend fun video(path: String, bytes: Long, seconds: Double, sizes: List<CompressSize>, answers: Answers<CompressEvent>) {
        val from = files.at(path)
        if (!from.exists()) throw Failure("missing", "There is no file $path.")
        val about = aside { about(from) } ?: throw Failure("failed", "That is not a video that can be read.")
        val length = if (seconds > 0) min(seconds, about.length) else about.length
        Shrink(from, about, length, bytes, sizes, answers).next(0)
    }

    /** The picture's sides as it is shown, and how many seconds it runs. Null for what is no video. */
    private class About(val width: Int, val height: Int, val length: Double)

    private fun about(file: File): About? {
        val pictured = MediaExtractor().let { e ->
            try {
                e.setDataSource(file.path)
                (0 until e.trackCount).any { e.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("video/") == true }
            } catch (_: Exception) { false } finally { e.release() }
        }
        if (!pictured) return null
        val r = MediaMetadataRetriever()
        return try {
            r.setDataSource(file.path)
            fun number(key: Int) = r.extractMetadata(key)?.toLongOrNull() ?: 0L
            val w = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH).toInt()
            val h = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT).toInt()
            val turned = number(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION) % 180L != 0L
            val length = number(MediaMetadataRetriever.METADATA_KEY_DURATION) / 1000.0
            if (w <= 0 || h <= 0 || length <= 0) null else About(if (turned) h else w, if (turned) w else h, length)
        } catch (_: RuntimeException) { null } finally { r.release() }
    }

    /** One video being made, at one size after another. Everything here runs on the main thread, as Transformer asks. */
    private inner class Shrink(
        val from: File, val about: About, val length: Double, val bytes: Long, val sizes: List<CompressSize>, val answers: Answers<CompressEvent>,
    ) {
        /** What the bytes allow each second, with a little kept for the file's own tables. */
        private var budget = bytes * 8.0 / length * 0.92
        private val main = Handler(Looper.getMainLooper())
        private var transformer: Transformer? = null
        private var out: File? = null
        private var said = 0.0
        private var stopped = false

        init {
            answers.onStop {
                stopped = true
                main.removeCallbacks(clock)
                transformer?.cancel()
                transformer = null
                out?.delete()
            }
        }

        private val clock = object : Runnable {
            private val held = ProgressHolder()
            override fun run() {
                val t = transformer ?: return
                if (t.getProgress(held) == Transformer.PROGRESS_STATE_AVAILABLE) {
                    val at = held.progress / 100.0
                    if (at - said >= 0.01) { said = at; answers.send(CompressEvent.Progress(at)) }
                }
                main.postDelayed(this, 200)
            }
        }

        fun next(first: Int) {
            if (stopped) return
            var at = first
            while (at < sizes.size && min(sizes[at].most.toDouble(), budget - sizes[at].sound) < sizes[at].least) at++
            if (at >= sizes.size) return end(CompressEvent.TooLong)
            val size = sizes[at]
            val picture = min(size.most.toDouble(), budget - size.sound).toInt()
            val scale = min(1.0, size.side.toDouble() / max(about.width, about.height))
            // A picture's sides are even.
            val width = max(2, (about.width * scale / 2).roundToInt() * 2)
            val height = max(2, (about.height * scale / 2).roundToInt() * 2)
            val path = "tmp:compress/${UUID.randomUUID()}.mp4"
            val to = files.at(path)
            to.parentFile?.mkdirs()
            out = to
            said = 0.0
            val encoders = DefaultEncoderFactory.Builder(context)
                .setRequestedVideoEncoderSettings(VideoEncoderSettings.Builder().setBitrate(picture).build())
                .setRequestedAudioEncoderSettings(AudioEncoderSettings.Builder().setBitrate(size.sound.toInt()).build())
                .build()
            val made = Transformer.Builder(context)
                .setVideoMimeType(MimeTypes.VIDEO_H264)
                .setAudioMimeType(MimeTypes.AUDIO_AAC)
                .setEncoderFactory(encoders)
                // Where, when and on what it was filmed does not go along: only which way up it is.
                .setMuxerFactory(InAppMp4Muxer.Factory { entries -> entries.removeAll { it !is Mp4OrientationData } })
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, result: ExportResult) {
                        transformer = null
                        main.removeCallbacks(clock)
                        if (stopped) { to.delete(); return }
                        val took = to.length()
                        if (took in 1..bytes) return end(CompressEvent.Made(CompressVideo(path, took, width.toLong(), height.toLong(), length)))
                        to.delete()
                        budget *= bytes.toDouble() / max(1L, took) * 0.95
                        next(at + 1)
                    }

                    override fun onError(composition: Composition, result: ExportResult, error: ExportException) {
                        transformer = null
                        main.removeCallbacks(clock)
                        to.delete()
                        if (stopped) return
                        val words = if ((to.parentFile?.usableSpace ?: Long.MAX_VALUE) < 8_000_000) "There is no room on the phone for the video."
                            else "That video could not be made smaller: ${error.errorCodeName}."
                        answers.fail(Failure("failed", words))
                        answers.end()
                    }
                })
                .build()
            val item = EditedMediaItem.Builder(MediaItem.Builder().setUri(Uri.fromFile(from))
                .setClippingConfiguration(MediaItem.ClippingConfiguration.Builder().setEndPositionMs((length * 1000).toLong()).build()).build())
                .setEffects(Effects(listOf(), listOf(Presentation.createForWidthAndHeight(width, height, Presentation.LAYOUT_SCALE_TO_FIT))))
                .build()
            val composition = Composition.Builder(EditedMediaItemSequence.Builder(item).build())
                // An HDR video is made into an ordinary one.
                .setHdrMode(Composition.HDR_MODE_TONE_MAP_HDR_TO_SDR_USING_OPEN_GL)
                .build()
            transformer = made
            made.start(composition, to.path)
            main.postDelayed(clock, 200)
        }

        private fun end(event: CompressEvent) {
            answers.send(event)
            answers.end()
        }
    }
}
