package local.recorder.callrec

/**
 * The number under which the next notification of the setup is shown.
 *
 * The field for the pairing code must be there at once. A notification that gets its field by
 * an update can stay in the shape it already has on the screen: on Honor phones the pop-up then
 * shows only a small arrow where the field should be. So a notification with the field never
 * takes the place of one without it. It comes under a number of its own, and the phone builds
 * the pop-up from the start. All other changes update the notification that is up.
 */
class PairSlot {
    private var at = 0
    private var field = false

    fun next(withField: Boolean): Int {
        if (withField && !field) at = (at + 1) % IDS.size
        field = withField
        return IDS[at]
    }

    /** Nothing is up any more. */
    fun clear() { field = false }

    companion object {
        val IDS = intArrayOf(10, 11, 12)
    }
}
