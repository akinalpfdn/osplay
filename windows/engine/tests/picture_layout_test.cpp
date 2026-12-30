#include "viewer/picture_layout.hpp"

#include <gtest/gtest.h>

#include <cstdint>
#include <limits>
#include <optional>

namespace {

using osplay::engine::fit_picture;
using osplay::engine::PictureRect;
using osplay::engine::place_cursor;
using osplay::engine::ViewerCursorPosition;
using osplay::engine::ViewerCursorShape;

ViewerCursorShape arrow(std::uint32_t shape_id = 7) {
    ViewerCursorShape shape{.shape_id = shape_id, .image = {}};
    shape.image.width = 32;
    shape.image.height = 32;
    shape.image.hotspot_x = 4;
    shape.image.hotspot_y = 2;
    shape.image.bgra.assign(std::size_t{32} * 32 * 4, 0xFF);
    return shape;
}

ViewerCursorPosition at(std::int32_t x, std::int32_t y, std::uint32_t shape_id = 7) {
    return {.visible = true, .shape_id = shape_id, .x = x, .y = y};
}

TEST(PictureLayout, AStreamWithTheMonitorsShapeFillsIt) {
    EXPECT_EQ(fit_picture(1920, 1080, 1920, 1080),
              (PictureRect{.left = 0, .top = 0, .right = 1920, .bottom = 1080}));
}

TEST(PictureLayout, ANarrowerStreamIsCentredWithBarsAtTheSides) {
    EXPECT_EQ(fit_picture(1440, 1080, 1920, 1080),
              (PictureRect{.left = 240, .top = 0, .right = 1680, .bottom = 1080}));
}

TEST(PictureLayout, AWiderStreamIsCentredWithBarsAboveAndBelow) {
    EXPECT_EQ(fit_picture(2560, 1080, 1920, 1080),
              (PictureRect{.left = 0, .top = 135, .right = 1920, .bottom = 945}));
}

TEST(PictureLayout, TheCursorHotspotSitsOnThePositionAtOneToOne) {
    const auto rect = place_cursor(arrow(), at(100, 50), 1920, 1080, 1920, 1080);
    ASSERT_TRUE(rect.has_value());
    EXPECT_EQ(*rect, (PictureRect{.left = 96, .top = 48, .right = 128, .bottom = 80}));
}

TEST(PictureLayout, TheCursorScalesAndMovesWithAnEnlargedPicture) {
    // A 1080p stream on a 4K monitor: everything doubles.
    const auto rect = place_cursor(arrow(), at(100, 50), 1920, 1080, 3840, 2160);
    ASSERT_TRUE(rect.has_value());
    EXPECT_EQ(*rect, (PictureRect{.left = 192, .top = 96, .right = 256, .bottom = 160}));
}

TEST(PictureLayout, TheCursorFollowsThePictureIntoItsBars) {
    const auto rect = place_cursor(arrow(), at(0, 0), 1440, 1080, 1920, 1080);
    ASSERT_TRUE(rect.has_value());
    EXPECT_EQ(rect->left, 240 - 4);
    EXPECT_EQ(rect->top, -2);
}

TEST(PictureLayout, AHiddenCursorIsNotDrawn) {
    ViewerCursorPosition hidden = at(100, 50);
    hidden.visible = false;
    EXPECT_EQ(place_cursor(arrow(), hidden, 1920, 1080, 1920, 1080), std::nullopt);
}

TEST(PictureLayout, APositionForAShapeNotYetReceivedIsNotDrawn) {
    EXPECT_EQ(place_cursor(arrow(7), at(100, 50, 8), 1920, 1080, 1920, 1080), std::nullopt);
}

TEST(PictureLayout, AnEmptyStreamOrMonitorDrawsNoCursor) {
    EXPECT_EQ(place_cursor(arrow(), at(1, 1), 0, 0, 1920, 1080), std::nullopt);
    EXPECT_EQ(place_cursor(arrow(), at(1, 1), 1920, 1080, 0, 0), std::nullopt);
}

TEST(PictureLayout, ACursorPartlyOffTheMonitorIsStillDrawn) {
    const auto rect = place_cursor(arrow(), at(0, 0), 1920, 1080, 1920, 1080);
    ASSERT_TRUE(rect.has_value());
    EXPECT_EQ(*rect, (PictureRect{.left = -4, .top = -2, .right = 28, .bottom = 30}));
}

TEST(PictureLayout, ACursorEntirelyOffTheMonitorIsNotDrawn) {
    EXPECT_EQ(place_cursor(arrow(), at(-100, 50), 1920, 1080, 1920, 1080), std::nullopt);
    EXPECT_EQ(place_cursor(arrow(), at(100, 1200), 1920, 1080, 1920, 1080), std::nullopt);
}

TEST(PictureLayout, ExtremePositionsFromTheHostAreNotDrawn) {
    constexpr auto kMin = std::numeric_limits<std::int32_t>::min();
    constexpr auto kMax = std::numeric_limits<std::int32_t>::max();
    EXPECT_EQ(place_cursor(arrow(), at(kMin, kMin), 1920, 1080, 3840, 2160), std::nullopt);
    EXPECT_EQ(place_cursor(arrow(), at(kMax, kMax), 1920, 1080, 3840, 2160), std::nullopt);
    EXPECT_EQ(place_cursor(arrow(), at(kMin, kMax), 640, 480, 3840, 2160), std::nullopt);
}

} // namespace
