#include "encode/encoder_report.hpp"

#include <gtest/gtest.h>

#include <vector>

namespace {

using osplay::engine::encoder_hint;
using osplay::engine::GpuSummary;
using osplay::engine::hresult_text;

TEST(EncoderReport, HintNamesTheOtherGpusWithAnEncoder) {
    const std::vector<GpuSummary> gpus{
        {.name = "NVIDIA GeForce GT 630", .has_h264_encoder = false},
        {.name = "AMD Radeon(TM) Graphics", .has_h264_encoder = true}};

    const std::string hint = encoder_hint("NVIDIA GeForce GT 630", gpus);

    EXPECT_EQ(hint,
              "No hardware H.264 encoder accepted the capture on NVIDIA GeForce GT 630. "
              "GPUs with one: AMD Radeon(TM) Graphics. Choose one under Settings > Advanced > "
              "Virtual display GPU.");
}

TEST(EncoderReport, HintIsEmptyWhenOnlyTheCapturingGpuHasAnEncoder) {
    const std::vector<GpuSummary> gpus{
        {.name = "AMD Radeon(TM) Graphics", .has_h264_encoder = true},
        {.name = "NVIDIA GeForce GT 630", .has_h264_encoder = false}};

    EXPECT_TRUE(encoder_hint("AMD Radeon(TM) Graphics", gpus).empty());
}

TEST(EncoderReport, HintListsEveryOtherGpuWithAnEncoder) {
    const std::vector<GpuSummary> gpus{{.name = "A", .has_h264_encoder = true},
                                       {.name = "B", .has_h264_encoder = true},
                                       {.name = "C", .has_h264_encoder = true}};

    EXPECT_NE(encoder_hint("B", gpus).find("GPUs with one: A, C."), std::string::npos);
}

TEST(EncoderReport, HresultIsEightUppercaseHexDigits) {
    EXPECT_EQ(hresult_text(static_cast<long>(0x8000FFFFU)), "0x8000FFFF");
    EXPECT_EQ(hresult_text(0), "0x00000000");
}

} // namespace
