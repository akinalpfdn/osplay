#pragma once

// Where a received stream and the host's cursor go on the monitor that shows them. Portable, so
// the arithmetic is tested on every platform; the Windows presenter only draws the results.

#include "media/pointer_shape.hpp"

#include <cstdint>
#include <optional>

namespace osplay::engine {

/// A rectangle in monitor pixels, right and bottom exclusive.
struct PictureRect {
    std::int32_t left = 0;
    std::int32_t top = 0;
    std::int32_t right = 0;
    std::int32_t bottom = 0;

    friend bool operator==(const PictureRect&, const PictureRect&) = default;
};

/// A cursor image the host sends apart from the picture (OSPLAY_CURSOR_SEPARATE).
struct ViewerCursorShape {
    std::uint32_t shape_id = 0;
    CursorImage image; ///< premultiplied BGRA
};

/// Where the host's cursor hotspot is, in stream pixels.
struct ViewerCursorPosition {
    bool visible = false;
    std::uint32_t shape_id = 0;
    std::int32_t x = 0;
    std::int32_t y = 0;
};

/// The largest rectangle with the stream's aspect ratio centred in the monitor.
PictureRect fit_picture(std::uint32_t stream_width, std::uint32_t stream_height,
                        std::uint32_t monitor_width, std::uint32_t monitor_height);

/// Where the cursor image is drawn: scaled like the picture, its hotspot on the position. Nothing
/// while the cursor is hidden, before the shape the position names has arrived, while it lies
/// entirely off the monitor, or for an empty stream or monitor.
std::optional<PictureRect> place_cursor(const ViewerCursorShape& shape,
                                        const ViewerCursorPosition& position,
                                        std::uint32_t stream_width, std::uint32_t stream_height,
                                        std::uint32_t monitor_width, std::uint32_t monitor_height);

} // namespace osplay::engine
