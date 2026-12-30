#include "viewer/cursor_redraw.hpp"

#include <gtest/gtest.h>

#include <cstdint>

namespace {

using osplay::engine::CursorRedrawAction;
using osplay::engine::CursorRedrawInput;
using osplay::engine::decide_cursor_redraw;

constexpr std::uint64_t kInterval = 16'667; // 60 Hz
constexpr std::uint64_t kRetry = 300'000;
constexpr std::uint64_t kNow = 10'000'000;

/// A kept picture, a visible cursor that moved, and a screen that has been still for a second.
CursorRedrawInput still_screen() {
    return {.cursor_changed = true,
            .cursor_visible = true,
            .has_kept_frame = true,
            .frame_waiting = false,
            .now_us = kNow,
            .last_frame_us = kNow - 1'000'000,
            .frame_interval_us = kInterval,
            .keyframe_retry_us = kRetry};
}

TEST(CursorRedraw, AMovedCursorOnAStillScreenIsDrawnAtOnce) {
    EXPECT_EQ(decide_cursor_redraw(still_screen()).action, CursorRedrawAction::DrawNow);
}

TEST(CursorRedraw, ACursorWhereThePictureShowsItCostsNothing) {
    auto input = still_screen();
    input.cursor_changed = false;
    EXPECT_EQ(decide_cursor_redraw(input).action, CursorRedrawAction::Nothing);
}

TEST(CursorRedraw, AMovedCursorWaitsForTheFrameOfAPlayingVideo) {
    auto input = still_screen();
    input.last_frame_us = kNow - 5'000;
    const auto decision = decide_cursor_redraw(input);
    EXPECT_EQ(decision.action, CursorRedrawAction::WaitForFrame);
    EXPECT_EQ(decision.wait_until_us, kNow - 5'000 + (2 * kInterval));
}

TEST(CursorRedraw, AMovedCursorIsDrawnOnceTheVideoStops) {
    auto input = still_screen();
    input.last_frame_us = kNow - (2 * kInterval);
    EXPECT_EQ(decide_cursor_redraw(input).action, CursorRedrawAction::DrawNow);
}

TEST(CursorRedraw, AWaitingFrameDrawsTheCursorAndIsCheckedAgainLater) {
    auto input = still_screen();
    input.frame_waiting = true;
    const auto decision = decide_cursor_redraw(input);
    EXPECT_EQ(decision.action, CursorRedrawAction::WaitForFrame);
    EXPECT_EQ(decision.wait_until_us, kNow + (2 * kInterval));
}

TEST(CursorRedraw, WithoutAKeptPictureAVisibleCursorAsksForAKeyframe) {
    auto input = still_screen();
    input.has_kept_frame = false;
    const auto decision = decide_cursor_redraw(input);
    EXPECT_EQ(decision.action, CursorRedrawAction::RequestKeyframe);
    EXPECT_EQ(decision.wait_until_us, kNow + kRetry);
}

TEST(CursorRedraw, AKeyframeIsAskedForAgainEvenIfTheCursorDidNotMove) {
    auto input = still_screen();
    input.has_kept_frame = false;
    input.cursor_changed = false;
    EXPECT_EQ(decide_cursor_redraw(input).action, CursorRedrawAction::RequestKeyframe);
}

TEST(CursorRedraw, WithoutAKeptPictureAWaitingFrameIsGivenTheChanceFirst) {
    auto input = still_screen();
    input.has_kept_frame = false;
    input.frame_waiting = true;
    const auto decision = decide_cursor_redraw(input);
    EXPECT_EQ(decision.action, CursorRedrawAction::WaitForFrame);
    EXPECT_EQ(decision.wait_until_us, kNow + kRetry);
}

TEST(CursorRedraw, AHiddenCursorNeedsNoKeptPicture) {
    auto input = still_screen();
    input.has_kept_frame = false;
    input.cursor_visible = false;
    EXPECT_EQ(decide_cursor_redraw(input).action, CursorRedrawAction::Nothing);
}

TEST(CursorRedraw, ACursorThatWasHiddenIsTakenOffTheKeptPicture) {
    auto input = still_screen();
    input.cursor_visible = false;
    EXPECT_EQ(decide_cursor_redraw(input).action, CursorRedrawAction::DrawNow);
}

TEST(CursorRedraw, NoKeyframeIsAskedForBeforeTheFirstFrame) {
    auto input = still_screen();
    input.has_kept_frame = false;
    input.last_frame_us = 0;
    EXPECT_EQ(decide_cursor_redraw(input).action, CursorRedrawAction::Nothing);
}

} // namespace
