#include "viewer/cursor_tracker.hpp"

#include <utility>

namespace osplay::engine {

bool CursorTracker::set_shape(ViewerCursorShape shape) {
    // Shown at once when nothing is shown yet or the position already names it (it came late,
    // after a loss); otherwise it waits for the position that names it.
    if (!shown_ || (has_position_ && position_.shape_id == shape.shape_id)) {
        shown_ = std::move(shape);
        waiting_.reset();
        return true;
    }
    waiting_ = std::move(shape);
    return false;
}

bool CursorTracker::move(const ViewerCursorPosition& position) {
    position_ = position;
    has_position_ = true;
    if (waiting_ && waiting_->shape_id == position.shape_id) {
        shown_ = std::exchange(waiting_, std::nullopt);
        return true;
    }
    return false;
}

} // namespace osplay::engine
