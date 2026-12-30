#pragma once

// When the Windows viewer draws the cursor a Windows host sends apart from the picture. Portable,
// so the timing rules are tested on every platform; the decode thread only follows the answer.

#include <cstdint>

namespace osplay::engine {

struct CursorRedrawInput {
    /// The shown picture has the cursor somewhere else, in another shape, or not at all.
    bool cursor_changed = false;
    /// A cursor is to be drawn: its shape is known and its position visible on the monitor.
    bool cursor_visible = false;
    /// A picture is kept to draw the cursor on.
    bool has_kept_frame = false;
    /// A received frame waits to be decoded; presenting it draws the cursor.
    bool frame_waiting = false;
    std::uint64_t now_us = 0;
    /// When the last frame was presented; 0 before the first.
    std::uint64_t last_frame_us = 0;
    /// One frame at the stream's refresh rate.
    std::uint64_t frame_interval_us = 0;
    /// How long a keyframe request may go unanswered before it is sent again.
    std::uint64_t keyframe_retry_us = 0;
};

enum class CursorRedrawAction : std::uint8_t {
    Nothing,
    /// Present the kept picture with the cursor now.
    DrawNow,
    /// A frame is on its way and draws the cursor; decide again at `wait_until_us`.
    WaitForFrame,
    /// No picture is kept to draw on: ask for a keyframe, which will be kept; decide again at
    /// `wait_until_us`.
    RequestKeyframe,
};

struct CursorRedrawDecision {
    CursorRedrawAction action = CursorRedrawAction::Nothing;
    std::uint64_t wait_until_us = 0;
};

/// The host sends a position before it encodes the frame that goes with it, so while video plays
/// that frame follows within about a frame; drawing the cursor alone first would take a refresh of
/// the screen from it. On a still screen the cursor is drawn at once.
CursorRedrawDecision decide_cursor_redraw(const CursorRedrawInput& input);

} // namespace osplay::engine
