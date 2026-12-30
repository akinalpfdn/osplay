#include "viewer/picture_layout.hpp"

#include <algorithm>
#include <cmath>
#include <limits>

namespace osplay::engine {

PictureRect fit_picture(std::uint32_t stream_width, std::uint32_t stream_height,
                        std::uint32_t monitor_width, std::uint32_t monitor_height) {
    if (stream_width == 0 || stream_height == 0) {
        return {.left = 0,
                .top = 0,
                .right = static_cast<std::int32_t>(monitor_width),
                .bottom = static_cast<std::int32_t>(monitor_height)};
    }
    const auto scaled_width = static_cast<std::uint32_t>(
        static_cast<std::uint64_t>(monitor_height) * stream_width / stream_height);
    if (scaled_width <= monitor_width) {
        const auto left = static_cast<std::int32_t>((monitor_width - scaled_width) / 2);
        return {.left = left,
                .top = 0,
                .right = left + static_cast<std::int32_t>(scaled_width),
                .bottom = static_cast<std::int32_t>(monitor_height)};
    }
    const auto scaled_height = static_cast<std::uint32_t>(
        static_cast<std::uint64_t>(monitor_width) * stream_height / stream_width);
    const auto top = static_cast<std::int32_t>((monitor_height - scaled_height) / 2);
    return {.left = 0,
            .top = top,
            .right = static_cast<std::int32_t>(monitor_width),
            .bottom = top + static_cast<std::int32_t>(scaled_height)};
}

std::optional<PictureRect> place_cursor(const ViewerCursorShape& shape,
                                        const ViewerCursorPosition& position,
                                        std::uint32_t stream_width, std::uint32_t stream_height,
                                        std::uint32_t monitor_width, std::uint32_t monitor_height) {
    if (!position.visible || position.shape_id != shape.shape_id || shape.image.width == 0 ||
        shape.image.height == 0 || stream_width == 0 || stream_height == 0 || monitor_width == 0 ||
        monitor_height == 0) {
        return std::nullopt;
    }
    const PictureRect picture =
        fit_picture(stream_width, stream_height, monitor_width, monitor_height);
    const double scale =
        static_cast<double>(picture.right - picture.left) / static_cast<double>(stream_width);
    // In double: the position is whatever the host sent, and may lie far outside the stream.
    // Whole pixels: at 1:1 the cursor stays as sharp as the host drew it.
    const double left = std::round(
        picture.left +
        ((static_cast<double>(position.x) - static_cast<double>(shape.image.hotspot_x)) * scale));
    const double top = std::round(
        picture.top +
        ((static_cast<double>(position.y) - static_cast<double>(shape.image.hotspot_y)) * scale));
    const double width = std::round(shape.image.width * scale);
    const double height = std::round(shape.image.height * scale);
    if (width <= 0.0 || height <= 0.0 || left + width <= 0.0 || top + height <= 0.0 ||
        left >= monitor_width || top >= monitor_height) {
        return std::nullopt; // too small to see, or entirely off the monitor
    }
    // Now within a cursor's size of the monitor, so the values fit; the clamp only makes it plain.
    const auto pixel = [](double value) {
        return static_cast<std::int32_t>(
            std::clamp(value, static_cast<double>(std::numeric_limits<std::int32_t>::min()),
                       static_cast<double>(std::numeric_limits<std::int32_t>::max())));
    };
    return PictureRect{.left = pixel(left),
                       .top = pixel(top),
                       .right = pixel(left + width),
                       .bottom = pixel(top + height)};
}

} // namespace osplay::engine
