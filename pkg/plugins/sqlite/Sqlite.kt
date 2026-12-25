package blood

import android.database.Cursor
import android.database.DatabaseUtils
import android.database.sqlite.SQLiteCursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteProgram
import java.io.File
import java.util.concurrent.Executors
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

class SqlitePlugin : Plugin(), SqliteCalls {
    // One thread: a transaction belongs to the thread that began it.
    private val queue = Executors.newSingleThreadExecutor()
    private val db by lazy {
        SQLiteDatabase.openDatabase(File(context.filesDir, "app.sqlite"), SQLiteDatabase.OpenParams.Builder().addOpenFlags(SQLiteDatabase.CREATE_IF_NECESSARY)
            .setJournalMode("WAL").setSynchronousMode("NORMAL").build()).apply { setForeignKeyConstraintsEnabled(true) }
    }
    override suspend fun refuse(why: String): SqliteEvent = throw Failure("failed", why)
    override suspend fun run(sql: String, values: List<SqliteValue>): SqliteEvent = suspendCoroutine { c ->
        queue.execute { try { c.resume(SqliteEvent.Rows(rows(sql, values))) } catch (e: Exception) { c.resumeWithException(e) } }
    }
    private fun bind(to: SQLiteProgram, values: List<SqliteValue>) = values.forEachIndexed { i, v ->
        when (v) {
            is SqliteValue.Int -> to.bindLong(i + 1, v.value)
            is SqliteValue.Num -> to.bindDouble(i + 1, v.value)
            is SqliteValue.Text -> to.bindString(i + 1, v.value)
            is SqliteValue.Bytes -> to.bindBlob(i + 1, v.value)
            SqliteValue.Null -> to.bindNull(i + 1)
        }
    }
    private fun number(sql: String) = db.compileStatement(sql).use { it.simpleQueryForLong() }
    private fun rows(sql: String, values: List<SqliteValue>): SqliteRows {
        val rows = ArrayList<List<SqliteValue>>(); var columns = emptyArray<String>(); val before = number("SELECT total_changes()")
        val kind = DatabaseUtils.getSqlStatementType(sql); val asks = kind == DatabaseUtils.STATEMENT_SELECT || kind == DatabaseUtils.STATEMENT_PRAGMA || (kind == DatabaseUtils.STATEMENT_UPDATE && Regex("\\bRETURNING\\b", RegexOption.IGNORE_CASE).containsMatchIn(sql)) || Regex("^\\s*(WITH|EXPLAIN|VALUES)\\b", RegexOption.IGNORE_CASE).containsMatchIn(sql)
        if (asks) db.rawQueryWithFactory({ _, driver, table, query -> bind(query, values); SQLiteCursor(driver, table, query) }, sql, null, "").use { c ->
            columns = c.columnNames
            while (c.moveToNext()) rows.add(columns.indices.map { i ->
                when (c.getType(i)) {
                    Cursor.FIELD_TYPE_INTEGER -> SqliteValue.Int(c.getLong(i))
                    Cursor.FIELD_TYPE_FLOAT -> SqliteValue.Num(c.getDouble(i))
                    Cursor.FIELD_TYPE_STRING -> SqliteValue.Text(c.getString(i))
                    Cursor.FIELD_TYPE_BLOB -> SqliteValue.Bytes(c.getBlob(i))
                    else -> SqliteValue.Null
                }
            })
        } else db.compileStatement(sql).use { bind(it, values); it.execute() }
        return SqliteRows(columns.asList(), rows, number("SELECT total_changes()") - before, number("SELECT last_insert_rowid()"))
    }
}
