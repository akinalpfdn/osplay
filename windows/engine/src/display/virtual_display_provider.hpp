#pragma once

#include <osplay/win/expected.hpp>
#include <osplay/win/helper_protocol.hpp>

#include <cstddef>
#include <cstdint>
#include <optional>
#include <span>
#include <string>
#include <vector>

namespace osplay::engine {

enum class DisplayError : std::uint8_t {
    InvalidArgument,
    HelperUnavailable,
    HelperBusy,
    HelperAccessDenied,
    HelperNotTrusted,
    ProtocolMismatch,
    ConnectionLost,
    VddNotInstalled,
    DeviceControlFailed,
    ConfigWriteFailed,
    Rejected,
    MonitorNotFound,
    ModeChangeFailed,
    /// Other host sessions use every virtual monitor this PC can have.
    NoMonitorLeft,
};

using VirtualMonitorConfig = win::helper::MonitorConfig;
using VirtualMonitorStatus = win::helper::MonitorStatus;

/// Adds and removes one host session's Windows virtual monitors. They exist only while the
/// provider is alive; destroying it removes them.
class VirtualDisplayProvider {
public:
    virtual ~VirtualDisplayProvider() = default;

    /// Replaces this provider's monitors with these (1...kMaxMonitors), each in its own mode, and
    /// returns their GDI names (\\.\DISPLAYn) in the same order. NoMonitorLeft when other
    /// sessions use too many.
    [[nodiscard]] virtual win::Expected<std::vector<std::wstring>, DisplayError>
    create_monitors(std::span<const VirtualMonitorConfig> configs) = 0;
    [[nodiscard]] virtual win::Status<DisplayError> remove_monitors() = 0;
    /// Sets one of this provider's monitors (by GDI name) to the display scale closest to
    /// `percent`, the viewer's backing scale × 100.
    [[nodiscard]] virtual win::Status<DisplayError> set_scale(const std::wstring& gdi_name,
                                                              std::uint16_t percent) = 0;
    [[nodiscard]] virtual win::Expected<VirtualMonitorStatus, DisplayError> status() = 0;
    /// How many monitors create_monitors could make now: the free ones and this provider's own.
    /// Never blocks.
    [[nodiscard]] virtual std::size_t available_monitors() const = 0;
    /// After create_monitors: the GPU of another session's running monitors that the new ones
    /// joined instead of the requested one (every device renders on one GPU); nullopt when the
    /// requested GPU was used.
    [[nodiscard]] virtual std::optional<std::string> joined_gpu() const { return std::nullopt; }
};

} // namespace osplay::engine
