#include "encode/gpu_encoders.hpp"

#include <dxgi1_2.h>
#include <mfapi.h>
#include <mftransform.h>
#include <wrl/client.h>

#include <algorithm>
#include <cstddef>
#include <iterator>
#include <span>

namespace osplay::engine {
namespace {

using Microsoft::WRL::ComPtr;

bool same_luid(const LUID& a, const LUID& b) {
    return a.LowPart == b.LowPart && a.HighPart == b.HighPart;
}

/// Whether Media Foundation lists a hardware NV12 → H.264 encoder for the adapter `luid`.
bool has_h264_encoder(const LUID& luid) {
    ComPtr<IMFAttributes> attributes;
    if (FAILED(MFCreateAttributes(&attributes, 1)) ||
        FAILED(attributes->SetBlob(MFT_ENUM_ADAPTER_LUID, reinterpret_cast<const UINT8*>(&luid),
                                   sizeof(luid)))) {
        return false;
    }
    const MFT_REGISTER_TYPE_INFO input{.guidMajorType = MFMediaType_Video,
                                       .guidSubtype = MFVideoFormat_NV12};
    const MFT_REGISTER_TYPE_INFO output{.guidMajorType = MFMediaType_Video,
                                        .guidSubtype = MFVideoFormat_H264};
    IMFActivate** activates = nullptr;
    UINT32 count = 0;
    if (FAILED(MFTEnum2(MFT_CATEGORY_VIDEO_ENCODER,
                        MFT_ENUM_FLAG_HARDWARE | MFT_ENUM_FLAG_SORTANDFILTER, &input, &output,
                        attributes.Get(), &activates, &count))) {
        return false;
    }
    for (IMFActivate* activate : std::span(activates, count)) {
        activate->Release();
    }
    CoTaskMemFree(static_cast<void*>(activates));
    return count > 0;
}

} // namespace

std::string utf8(const wchar_t* text) {
    if (text == nullptr || *text == L'\0') {
        return {};
    }
    const int length = WideCharToMultiByte(CP_UTF8, 0, text, -1, nullptr, 0, nullptr, nullptr);
    if (length <= 1) {
        return {};
    }
    std::string result(static_cast<std::size_t>(length), '\0');
    WideCharToMultiByte(CP_UTF8, 0, text, -1, result.data(), length, nullptr, nullptr);
    result.pop_back(); // the NUL
    return result;
}

std::vector<GpuSummary> list_gpus() {
    std::vector<GpuSummary> gpus;
    ComPtr<IDXGIFactory1> factory;
    if (FAILED(CreateDXGIFactory1(IID_PPV_ARGS(&factory)))) {
        return gpus;
    }
    std::vector<LUID> seen;
    ComPtr<IDXGIAdapter1> adapter;
    for (UINT a = 0; factory->EnumAdapters1(a, adapter.ReleaseAndGetAddressOf()) == S_OK; ++a) {
        DXGI_ADAPTER_DESC1 desc{};
        if (FAILED(adapter->GetDesc1(&desc)) ||
            (desc.Flags & static_cast<UINT>(DXGI_ADAPTER_FLAG_SOFTWARE)) != 0U ||
            std::ranges::any_of(
                seen, [&](const LUID& luid) { return same_luid(luid, desc.AdapterLuid); })) {
            continue;
        }
        seen.push_back(desc.AdapterLuid);
        gpus.push_back({.name = utf8(std::data(desc.Description)),
                        .has_h264_encoder = has_h264_encoder(desc.AdapterLuid)});
    }
    return gpus;
}

} // namespace osplay::engine
