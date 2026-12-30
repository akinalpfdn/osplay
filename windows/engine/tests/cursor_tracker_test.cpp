#include "viewer/cursor_tracker.hpp"

#include <gtest/gtest.h>

#include <cstdint>

namespace {

using osplay::engine::CursorTracker;
using osplay::engine::ViewerCursorPosition;
using osplay::engine::ViewerCursorShape;

ViewerCursorShape shape(std::uint32_t shape_id) {
    ViewerCursorShape result{.shape_id = shape_id, .image = {}};
    result.image.width = 1;
    result.image.height = 1;
    result.image.bgra.assign(4, 0xFF);
    return result;
}

ViewerCursorPosition naming(std::uint32_t shape_id) {
    return {.visible = true, .shape_id = shape_id, .x = 10, .y = 20};
}

TEST(CursorTracker, TheFirstShapeIsShownAtOnce) {
    CursorTracker tracker;
    EXPECT_TRUE(tracker.set_shape(shape(1)));
    ASSERT_TRUE(tracker.shape().has_value());
    EXPECT_EQ(tracker.shape()->shape_id, 1U);
}

TEST(CursorTracker, TheOldShapeStaysUntilAPositionNamesTheNewOne) {
    CursorTracker tracker;
    tracker.set_shape(shape(1));
    tracker.move(naming(1));

    EXPECT_FALSE(tracker.set_shape(shape(2)));
    ASSERT_TRUE(tracker.shape().has_value());
    EXPECT_EQ(tracker.shape()->shape_id, 1U) << "the old position still names shape 1";

    EXPECT_TRUE(tracker.move(naming(2)));
    ASSERT_TRUE(tracker.shape().has_value());
    EXPECT_EQ(tracker.shape()->shape_id, 2U);
}

TEST(CursorTracker, AShapeThePositionAlreadyNamesIsShownAtOnce) {
    // The shape was lost and came back with a keyframe after the position naming it.
    CursorTracker tracker;
    tracker.set_shape(shape(1));
    tracker.move(naming(2));

    EXPECT_TRUE(tracker.set_shape(shape(2)));
    ASSERT_TRUE(tracker.shape().has_value());
    EXPECT_EQ(tracker.shape()->shape_id, 2U);
}

TEST(CursorTracker, APositionForTheShownShapeChangesNothing) {
    CursorTracker tracker;
    tracker.set_shape(shape(1));
    EXPECT_FALSE(tracker.move(naming(1)));
    EXPECT_EQ(tracker.position().x, 10);
}

TEST(CursorTracker, OnlyTheNewestWaitingShapeIsKept) {
    CursorTracker tracker;
    tracker.set_shape(shape(1));
    tracker.move(naming(1));
    tracker.set_shape(shape(2));
    tracker.set_shape(shape(3));

    EXPECT_TRUE(tracker.move(naming(3)));
    ASSERT_TRUE(tracker.shape().has_value());
    EXPECT_EQ(tracker.shape()->shape_id, 3U);
}

} // namespace
