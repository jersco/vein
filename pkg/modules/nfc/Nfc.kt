package blood

import android.nfc.NdefMessage
import android.nfc.NdefRecord
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.Ndef
import android.nfc.tech.NdefFormatable
import android.os.Handler
import android.os.Looper

/** NFC tags, in Android's reader mode: while the app waits for a tag it gets it, and no other app does. */
class NfcPlugin : Plugin(), NfcCalls {
    private val main = Handler(Looper.getMainLooper())
    private var waiting: Answers<NfcEvent>? = null

    private fun adapter(): NfcAdapter? = NfcAdapter.getDefaultAdapter(context)

    override suspend fun here(): NfcEvent {
        val adapter = adapter() ?: return NfcEvent.Here(NativeHere.NoneHere)
        return NfcEvent.Here(if (adapter.isEnabled) NativeHere.Yes else NativeHere.TurnedOff)
    }

    // Android shows no sheet, so the message is for iPhone only.
    override suspend fun read(message: String, answers: Answers<NfcEvent>) = hold(answers) { NfcEvent.Read(read(it)) }

    override suspend fun write(records: List<NfcRecord>, message: String, answers: Answers<NfcEvent>) {
        if (records.isEmpty()) throw Failure("failed", "Give at least one record.")
        val wanted = try { NdefMessage(records.map { made(it) }.toTypedArray()) }
            catch (e: IllegalArgumentException) { throw Failure("failed", "This cannot be written to a tag: ${e.message}") }
        hold(answers) { write(it, wanted); NfcEvent.Written }
    }

    private fun hold(answers: Answers<NfcEvent>, with: (Tag) -> NfcEvent) {
        val adapter = adapter() ?: throw Failure("unavailable", "This device has no NFC.")
        if (!adapter.isEnabled) throw Failure("unavailable", "NFC is turned off.")
        waiting?.let { it.fail(Failure("cancelled", "Another tag was asked for.")); it.end() }
        waiting = answers
        val screen = activity
        answers.onStop { if (waiting === answers) { waiting = null; adapter.disableReaderMode(screen) } }
        val kinds = NfcAdapter.FLAG_READER_NFC_A or NfcAdapter.FLAG_READER_NFC_B or NfcAdapter.FLAG_READER_NFC_F or NfcAdapter.FLAG_READER_NFC_V
        adapter.enableReaderMode(screen, { tag ->
            val result = runCatching { with(tag) }
            main.post {
                if (waiting !== answers) return@post
                waiting = null
                result.fold({ answers.send(it) }, { answers.fail(it as? Failure ?: Failure("failed", "The tag was lost. Hold it still.")) })
                answers.end()
                // The tag is often still there: left to itself at once, Android would open it in another app.
                main.postDelayed({ if (waiting == null) adapter.disableReaderMode(screen) }, 2000)
            }
        }, kinds, null)
    }

    private fun read(tag: Tag): NfcTag {
        val id = tag.id.joinToString("") { "%02x".format(it) }
        val ndef = Ndef.get(tag)
        if (ndef == null) {
            if (NdefFormatable.get(tag) == null) throw Failure("unavailable", "This tag holds no NDEF records.")
            return NfcTag(id, emptyList(), true, 0)
        }
        ndef.use {
            it.connect()
            val records = it.ndefMessage?.records.orEmpty().filter { r -> r.tnf != NdefRecord.TNF_EMPTY }.map { r -> told(r) }
            return NfcTag(id, records, it.isWritable, it.maxSize.toLong())
        }
    }

    private fun write(tag: Tag, message: NdefMessage) {
        val ndef = Ndef.get(tag)
        if (ndef == null) {
            val blank = NdefFormatable.get(tag) ?: throw Failure("unavailable", "This tag holds no NDEF records.")
            blank.use { it.connect(); it.format(message) }
            return
        }
        ndef.use {
            it.connect()
            if (!it.isWritable) throw Failure("denied", "This tag cannot be written.")
            val size = message.toByteArray().size
            if (size > it.maxSize) throw Failure("failed", "This tag holds ${it.maxSize} bytes, and that is $size.")
            it.writeNdefMessage(message)
        }
    }

    private fun made(r: NfcRecord): NdefRecord = when (r.kind) {
        NfcKind.Text -> NdefRecord.createTextRecord(null, r.text)
        NfcKind.Link -> NdefRecord.createUri(r.text)
        NfcKind.Data -> NdefRecord.createMime(r.mime, r.bytes)
    }

    private fun told(r: NdefRecord): NfcRecord {
        val payload = r.payload
        if (r.tnf == NdefRecord.TNF_WELL_KNOWN && r.type.contentEquals(NdefRecord.RTD_TEXT) && payload.isNotEmpty()) {
            // The first byte says how long the language's name is, and whether the words are UTF-16.
            val head = payload[0].toInt()
            val from = 1 + (head and 0x3f)
            if (from <= payload.size) return NfcRecord(NfcKind.Text, "", String(payload, from, payload.size - from, if (head and 0x80 == 0) Charsets.UTF_8 else Charsets.UTF_16), ByteArray(0))
        }
        val link = if (r.tnf == NdefRecord.TNF_EXTERNAL_TYPE) null else r.toUri()
        if (link != null) return NfcRecord(NfcKind.Link, "", link.toString(), ByteArray(0))
        val mime = r.toMimeType() ?: if (r.tnf == NdefRecord.TNF_EXTERNAL_TYPE) String(r.type, Charsets.US_ASCII) else ""
        return NfcRecord(NfcKind.Data, mime, "", payload)
    }
}
