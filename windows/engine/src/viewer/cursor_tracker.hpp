#pragma once

// Which cursor shape the Windows viewer draws, and where. Portable, so the hand-over between shapes
// is tested on every platform.

#include "viewer/picture_layout.hpp"

#include <optional>

namespace osplay::engine {

/// The host sends a new shape just before the position that names it. Until that position
/// arrives the old shape stays on screen; switching at once would hide the cursor for a frame,
/// since the old position names the old shape.
class CursorTracker {
public:
    /// True when the shape to draw changed.
    bool set_shape(ViewerCursorShape shape);
    /// True when the shape to draw changed (the position names a shape that was waiting).
    bool move(const ViewerCursorPosition& position);

    /// The shape to draw; nothing until the host sends one.
    [[nodiscard]] const std::optional<ViewerCursorShape>& shape() const { return shown_; }
    [[nodiscard]] const ViewerCursorPosition& position() const { return position_; }

private:
    std::optional<ViewerCursorShape> shown_;
    std::optional<ViewerCursorShape> waiting_; // arrived, not yet named by a position
    ViewerCursorPosition position_;
    bool has_position_ = false;
};

} // namespace osplay::engine
