package com.akinalpfdn.osplay

import com.akinalpfdn.osplay.viewer.CursorTracker
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class CursorTrackerTest {
    private val tracker = CursorTracker<String>()

    @Test
    fun `should draw the cursor once its shape and a visible position naming it arrived`() {
        assertNull(tracker.shape(1, "arrow"))

        assertEquals(CursorTracker.Placement("arrow", 10, 20), tracker.move(true, 1, 10, 20))
    }

    @Test
    fun `should draw a shape at once when it arrives after the position naming it`() {
        tracker.shape(1, "arrow")
        tracker.move(true, 1, 10, 20)
        assertNull("the position names a shape still missing", tracker.move(true, 2, 10, 20))

        // The keyframe brings the lost shape; the core passes the same position on only once.
        assertEquals(CursorTracker.Placement("beam", 10, 20), tracker.shape(2, "beam"))
    }

    @Test
    fun `should keep the old shape on screen until a position names the new one`() {
        tracker.shape(1, "arrow")
        tracker.move(true, 1, 10, 20)

        assertEquals(CursorTracker.Placement("arrow", 10, 20), tracker.shape(2, "beam"))
        assertEquals(CursorTracker.Placement("beam", 11, 20), tracker.move(true, 2, 11, 20))
    }

    @Test
    fun `should hide the cursor while the host hides it`() {
        tracker.shape(1, "arrow")

        assertNull(tracker.move(false, 1, 10, 20))
    }

    @Test
    fun `should forget the cursor when cleared`() {
        tracker.shape(1, "arrow")
        tracker.move(true, 1, 10, 20)
        tracker.clear()

        assertNull(tracker.move(true, 1, 10, 20))
    }
}
