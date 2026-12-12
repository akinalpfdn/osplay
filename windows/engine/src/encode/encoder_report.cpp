#include "encode/encoder_report.hpp"

#include <cstdint>
#include <format>

namespace osplay::engine {

std::string encoder_hint(std::string_view capture_gpu, std::span<const GpuSummary> gpus) {
    std::string others;
    for (const GpuSummary& gpu : gpus) {
        if (!gpu.has_h264_encoder || gpu.name == capture_gpu) {
            continue;
        }
        others += others.empty() ? gpu.name : ", " + gpu.name;
    }
    if (others.empty()) {
        return {};
    }
    return std::format("No hardware H.264 encoder accepted the capture on {}. GPUs with one: {}. "
                       "Choose one under Settings > Advanced > Virtual display GPU.",
                       capture_gpu, others);
}

std::string hresult_text(long result) {
    return std::format("0x{:08X}", static_cast<std::uint32_t>(result));
}

} // namespace osplay::engine
