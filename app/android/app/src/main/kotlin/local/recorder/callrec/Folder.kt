package local.recorder.callrec

/**
 * Which calls are in the folder of the recordings, and which of them are finished.
 *
 * A call is known by its key, the time in the name of its file, and never by the whole name: as
 * soon as the phone's call log says who it was with, the file is renamed after that person.
 * No Android in here: it is all tested.
 */
object Folder {
    class Entry(val name: String, val modified: Long)

    /** Every call that has a file, finished or not. A transcript whose call is not here belongs to no recording. */
    fun present(files: List<Entry>): Set<String> = files.mapNotNullTo(LinkedHashSet()) { Backup.keyOf(it.name) }

    /**
     * The finished recordings, newest first: key to file name. [active] is the file being recorded
     * and [saved] the one the recorder has just finished, both as the recorder named them. Of
     * any other new file only its age tells whether it is complete.
     */
    fun finished(files: List<Entry>, active: String, saved: String, now: Long): Map<String, String> {
        val activeKey = Backup.keyOf(active.substringAfterLast('/'))
        val savedKey = Backup.keyOf(saved.substringAfterLast('/'))
        val out = LinkedHashMap<String, String>()
        for (f in files.sortedByDescending { it.name }) {
            val key = Backup.keyOf(f.name) ?: continue
            if (key != savedKey && (key == activeKey || now - f.modified < YOUNG)) continue
            out[key] = f.name
        }
        return out
    }

    private const val YOUNG = 4000L
}
