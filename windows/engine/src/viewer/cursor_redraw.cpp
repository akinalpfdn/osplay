#include "viewer/cursor_redraw.hpp"

namespace osplay::engine {

CursorRedrawDecision decide_cursor_redraw(const CursorRedrawInput& input) {
    if (!input.has_kept_frame) {
        // Frames went straight to the screen, so there is nothing to draw on. A request can be
        // dropped by the rate limits on its way and the core passes each shape only once, so it
        // is repeated until a kept frame answers it.
        const bool frames_shown = input.last_frame_us != 0;
        if (!input.cursor_visible || !frames_shown) {
            return {};
        }
        // A waiting frame is kept when presented; if it never is, ask then.
        return {.action = input.frame_waiting ? CursorRedrawAction::WaitForFrame
                                              : CursorRedrawAction::RequestKeyframe,
                .wait_until_us = input.now_us + input.keyframe_retry_us};
    }
    if (!input.cursor_changed) {
        return {};
    }
    const std::uint64_t video_stops_us = input.last_frame_us + (2 * input.frame_interval_us);
    if (input.frame_waiting) {
        // Checked again later in case the decoder holds the frame back or it is skipped.
        return {.action = CursorRedrawAction::WaitForFrame,
                .wait_until_us = input.now_us + (2 * input.frame_interval_us)};
    }
    if (input.last_frame_us != 0 && input.now_us < video_stops_us) {
        return {.action = CursorRedrawAction::WaitForFrame, .wait_until_us = video_stops_us};
    }
    return {.action = CursorRedrawAction::DrawNow, .wait_until_us = 0};
}

} // namespace osplay::engine
