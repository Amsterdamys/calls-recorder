package local.recorder.callrec

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaMetadataRetriever
import android.provider.CallLog
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.text.SimpleDateFormat
import java.util.Locale

/** Lists the recordings on disk and attaches who the call was with (from the phone's call log). */
object RecordingIndex {
    private val nameRe = Regex("""^(\d{4}-\d{2}-\d{2} \d{2}\.\d{2}\.\d{2}).*\.(m4a|aac)$""")
    private fun fmt() = SimpleDateFormat("yyyy-MM-dd HH.mm.ss", Locale.US)
    private fun meta(c: Context) = c.getSharedPreferences("meta", Context.MODE_PRIVATE)

    @Synchronized
    fun list(c: Context): JSONArray {
        val out = JSONArray()
        val dir = File(Prefs.DIR)
        val files = dir.listFiles() ?: return out
        val st = HelperClient.status()
        val active = st?.optJSONObject("session")?.optString("file") ?: ""
        val sp = meta(c)
        val edit = sp.edit()
        val canLog = c.checkSelfPermission(Manifest.permission.READ_CALL_LOG) == PackageManager.PERMISSION_GRANTED
        val now = System.currentTimeMillis()
        val keepMs = Prefs.autoDeleteDays(c).toLong() * 86400000L

        for (f0 in files.sortedByDescending { it.name }) {
            var f = f0
            val m = nameRe.find(f.name) ?: continue
            if (f.absolutePath == active) continue
            val key = m.groupValues[1]
            val start = try { fmt().parse(key)?.time ?: continue } catch (_: Throwable) { continue }
            val meta = try { JSONObject(sp.getString(key, "{}") ?: "{}") } catch (_: Throwable) { JSONObject() }
            var dirty = false

            if (keepMs > 0 && now - start > keepMs && !meta.optBoolean("star")) {
                f.delete(); edit.remove(key); continue
            }
            // A stream left by a crash that the helper has not finished yet is still playable.
            if (!meta.has("durMs") || meta.optLong("size") != f.length()) {
                meta.put("durMs", duration(f)); meta.put("size", f.length()); dirty = true
            }
            if (!meta.optBoolean("resolved") && canLog && now - start > 3000) {
                val hit = lookup(c, start)
                if (hit != null) {
                    meta.put("number", hit.optString("number")); meta.put("name", hit.optString("name"))
                    meta.put("type", hit.optInt("type")); meta.put("resolved", true); dirty = true
                    val label = hit.optString("name").ifEmpty { hit.optString("number") }
                        .replace(Regex("""[\\/:*?"<>|\n\r]"""), "").trim().take(40)
                    if (label.isNotEmpty() && f.name.endsWith(".m4a")) {
                        val target = File(dir, "$key $label.m4a")
                        if (!target.exists() && f.renameTo(target)) f = target
                    }
                } else if (now - start > 15 * 60000L) {
                    meta.put("resolved", true); dirty = true
                }
            }
            if (dirty) edit.putString(key, meta.toString())
            out.put(
                JSONObject().put("key", key).put("path", f.absolutePath).put("file", f.name)
                    .put("startMs", start).put("durMs", meta.optLong("durMs")).put("size", f.length())
                    .put("number", meta.optString("number")).put("name", meta.optString("name"))
                    .put("type", meta.optInt("type")).put("star", meta.optBoolean("star"))
            )
        }
        edit.apply()
        return out
    }

    private fun duration(f: File): Long {
        val r = MediaMetadataRetriever()
        return try {
            r.setDataSource(f.absolutePath)
            r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0L
        } catch (_: Throwable) { 0L } finally { try { r.release() } catch (_: Throwable) { } }
    }

    /** Recording starts when the call is answered or dialled, so the entry begins shortly before. */
    private fun lookup(c: Context, start: Long): JSONObject? = try {
        c.contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(CallLog.Calls.NUMBER, CallLog.Calls.CACHED_NAME, CallLog.Calls.TYPE, CallLog.Calls.DATE),
            "${CallLog.Calls.DATE} BETWEEN ? AND ?",
            arrayOf((start - 120000).toString(), (start + 15000).toString()),
            "${CallLog.Calls.DATE} DESC"
        )?.use { cur ->
            if (cur.moveToFirst()) JSONObject().put("number", cur.getString(0) ?: "")
                .put("name", cur.getString(1) ?: "").put("type", cur.getInt(2)) else null
        }
    } catch (_: Throwable) { null }

    @Synchronized
    fun delete(c: Context, path: String, key: String): Boolean {
        val f = File(path)
        if (f.parentFile?.absolutePath != Prefs.DIR) return false
        val ok = !f.exists() || f.delete()
        if (ok) meta(c).edit().remove(key).apply()
        return ok
    }

    @Synchronized
    fun star(c: Context, key: String, star: Boolean) {
        val sp = meta(c)
        val meta = try { JSONObject(sp.getString(key, "{}") ?: "{}") } catch (_: Throwable) { JSONObject() }
        meta.put("star", star)
        sp.edit().putString(key, meta.toString()).apply()
    }
}
