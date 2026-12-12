#pragma once

// The PC's GPUs and whether each has a hardware H.264 encoder (issue #64): for the diagnostics
// log, and for the settings picker that chooses where the virtual monitors render.

#include "encode/encoder_report.hpp"

#include <windows.h>

#include <string>
#include <vector>

namespace osplay::engine {

/// Text from a Win32 API as UTF-8.
[[nodiscard]] std::string utf8(const wchar_t* text);

/// Every hardware GPU once, in DXGI's order (software adapters left out), with whether Media
/// Foundation lists a hardware NV12 → H.264 encoder for it. The name is the adapter description
/// the Virtual Display Driver's GPU setting takes. Needs COM on the calling thread.
[[nodiscard]] std::vector<GpuSummary> list_gpus();

} // namespace osplay::engine
