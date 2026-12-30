#pragma once

// Log lines that explain why no hardware H.264 encoder accepted a capture (issue #64): which GPU
// captured, and which GPUs have an encoder the user can move the virtual displays to.

#include <span>
#include <string>
#include <string_view>

namespace osplay::engine {

/// One GPU as the log and the settings picker describe it.
struct GpuSummary {
    std::string name;
    bool has_h264_encoder = false;
};

/// The hint logged when every encoder refused a capture on `capture_gpu`: the other GPUs with a
/// hardware H.264 encoder and where to choose one. Empty when there is no such GPU.
[[nodiscard]] std::string encoder_hint(std::string_view capture_gpu,
                                       std::span<const GpuSummary> gpus);

/// "0x8000FFFF": an HRESULT as the log shows it.
[[nodiscard]] std::string hresult_text(long result);

} // namespace osplay::engine
