package local.recorder.callrec

/**
 * One progress, from 0 to 1, for all the calls in the queue together. A call counts by the size
 * of its recording, so an hour moves the bar more than a minute does. The value never goes
 * back: when a call joins the queue, the bar waits until the work has caught up with it.
 */
class BatchProgress {
    private var done = 0L
    private var shown = 0f

    /** [left] is the size of all calls not finished yet, the current one ([size], [part] of it done) included. */
    @Synchronized
    fun at(left: Long, size: Long, part: Float): Float {
        val total = done + left
        if (total > 0) shown = maxOf(shown, ((done + size * part.coerceIn(0f, 1f)) / total).toFloat().coerceIn(0f, 1f))
        return shown
    }

    @Synchronized
    fun finished(size: Long) { done += size }

    @Synchronized
    fun reset() { done = 0; shown = 0f }
}
