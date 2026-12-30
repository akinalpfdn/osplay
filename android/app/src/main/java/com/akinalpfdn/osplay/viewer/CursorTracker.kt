package com.akinalpfdn.osplay.viewer

/**
 * Which host cursor image is drawn, and where, for separate-cursor streams. The host sends a new
 * shape just before the position that names it: until that position arrives the old shape stays
 * on screen, since switching at once would hide the cursor while the old position names the old
 * shape. A shape the position already names (it came late, after a loss) is shown at once.
 */
class CursorTracker<Image : Any> {
    /** The image to draw and its hotspot position in stream pixels. */
    data class Placement<Image>(val image: Image, val x: Int, val y: Int)

    private class Shape<Image>(val id: Int, val image: Image)

    private data class Position(val visible: Boolean, val shapeId: Int, val x: Int, val y: Int)

    private var shown: Shape<Image>? = null
    private var waiting: Shape<Image>? = null
    private var position: Position? = null

    /** A new shape from the host; returns where the cursor is drawn now, or null while hidden. */
    fun shape(id: Int, image: Image): Placement<Image>? {
        val incoming = Shape(id, image)
        if (shown == null || position?.shapeId == id) {
            shown = incoming
            waiting = null
        } else {
            waiting = incoming
        }
        return placement()
    }

    /** A new position from the host; returns where the cursor is drawn now, or null while hidden. */
    fun move(visible: Boolean, shapeId: Int, x: Int, y: Int): Placement<Image>? {
        position = Position(visible, shapeId, x, y)
        waiting?.takeIf { it.id == shapeId }?.let {
            shown = it
            waiting = null
        }
        return placement()
    }

    fun clear() {
        shown = null
        waiting = null
        position = null
    }

    private fun placement(): Placement<Image>? {
        val current = position?.takeIf { it.visible } ?: return null
        val image = shown?.takeIf { it.id == current.shapeId } ?: return null
        return Placement(image.image, current.x, current.y)
    }
}
