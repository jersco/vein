package blood

import android.database.Cursor
import android.database.DatabaseUtils
import android.database.sqlite.SQLiteCursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteProgram
import java.io.File
import java.util.concurrent.Executors

class SqliteModule : Module() {
    // One thread: a transaction belongs to the thread that began it.
    private val queue = Executors.newSingleThreadExecutor()
    private val db by lazy {
        SQLiteDatabase.openDatabase(File(activity.filesDir, "app.sqlite"), SQLiteDatabase.OpenParams.Builder().addOpenFlags(SQLiteDatabase.CREATE_IF_NECESSARY)
            .setJournalMode("WAL").setSynchronousMode("NORMAL").build()).apply { setForeignKeyConstraintsEnabled(true) }
    }
    override fun setup() {
        on("run") { call ->
            val a = call.args; val sql = a.text(); val values: List<Any?> = a.list { when (a.int()) { 1 -> a.long(); 2 -> a.num(); 3 -> a.text(); 4 -> a.data(); else -> null } }
            queue.execute { try { val rows = run(sql, values); call.reply("rows") { raw(rows) } } catch (e: Exception) { call.fail(e) } }
        }
    }
    private fun bind(to: SQLiteProgram, values: List<Any?>) = values.forEachIndexed { i, v ->
        when (v) { is Long -> to.bindLong(i + 1, v); is Double -> to.bindDouble(i + 1, v); is String -> to.bindString(i + 1, v); is ByteArray -> to.bindBlob(i + 1, v); else -> to.bindNull(i + 1) }
    }
    private fun number(sql: String) = db.compileStatement(sql).use { it.simpleQueryForLong() }
    private fun run(sql: String, values: List<Any?>): ByteArray {
        val rows = Writes(); var count = 0; var columns = emptyArray<String>(); val before = number("SELECT total_changes()")
        val kind = DatabaseUtils.getSqlStatementType(sql); val asks = kind == DatabaseUtils.STATEMENT_SELECT || kind == DatabaseUtils.STATEMENT_PRAGMA || (kind == DatabaseUtils.STATEMENT_UPDATE && Regex("\\bRETURNING\\b", RegexOption.IGNORE_CASE).containsMatchIn(sql)) || Regex("^\\s*(WITH|EXPLAIN|VALUES)\\b", RegexOption.IGNORE_CASE).containsMatchIn(sql)
        if (asks) db.rawQueryWithFactory({ _, driver, table, query -> bind(query, values); SQLiteCursor(driver, table, query) }, sql, null, "").use { c ->
            columns = c.columnNames
            while (c.moveToNext()) {
                count++
                for (i in columns.indices) when (c.getType(i)) {
                    Cursor.FIELD_TYPE_INTEGER -> rows.int(1).long(c.getLong(i))
                    Cursor.FIELD_TYPE_FLOAT -> rows.int(2).num(c.getDouble(i))
                    Cursor.FIELD_TYPE_STRING -> rows.int(3).text(c.getString(i))
                    Cursor.FIELD_TYPE_BLOB -> rows.int(4).data(c.getBlob(i))
                    else -> rows.int(0)
                }
            }
        } else db.compileStatement(sql).use { bind(it, values); it.execute() }
        return Writes().long(number("SELECT total_changes()") - before).long(number("SELECT last_insert_rowid()")).list(columns.asList()) { text(it) }.int(count).raw(rows.bytes).bytes
    }
}
