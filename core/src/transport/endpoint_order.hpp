#pragma once

#include <asio/ip/address.hpp>
#include <asio/ip/tcp.hpp>

#include <algorithm>
#include <cstdint>
#include <string>
#include <vector>

namespace osplay::transport {

/// The order a viewer tries a host's addresses in: IPv4 first. A host name on a LAN often also
/// resolves to an IPv6 link-local address that drops connections; tried first, it used up the
/// whole connect timeout before IPv4 was reached (2026-11-24). Keeps the resolver's order within
/// each family.
inline void prefer_ipv4(std::vector<asio::ip::tcp::endpoint>& endpoints) {
    std::ranges::stable_partition(endpoints, [](const asio::ip::tcp::endpoint& endpoint) {
        return endpoint.address().is_v4();
    });
}

inline std::string describe_address_v4(const asio::ip::address_v4& address) {
    const std::uint32_t v4 = address.to_uint();
    const auto in = [v4](std::uint32_t network, int prefix) {
        return (v4 >> (32 - prefix)) == (network >> (32 - prefix));
    };
    if (in(0x7F000000U, 8)) {
        return "IPv4 loopback";
    }
    if (in(0xA9FE0000U, 16)) {
        return "IPv4 link-local";
    }
    if (in(0x0A000000U, 8)) {
        return "IPv4 private (10/8)";
    }
    if (in(0xAC100000U, 12)) {
        return "IPv4 private (172.16/12)";
    }
    if (in(0xC0A80000U, 16)) {
        return "IPv4 private (192.168/16)";
    }
    if (in(0x64400000U, 10)) {
        return "IPv4 shared (100.64/10)";
    }
    return "IPv4 public";
}

/// What kind of address a viewer dials, for the log: diagnostics hide addresses, but the kind
/// tells a LAN address from a virtual adapter's or a VPN's (issue #68).
inline std::string describe_address(const asio::ip::address& address) {
    if (address.is_v4()) {
        return describe_address_v4(address.to_v4());
    }
    const asio::ip::address_v6 v6 = address.to_v6();
    if (v6.is_v4_mapped()) {
        return describe_address_v4(asio::ip::make_address_v4(asio::ip::v4_mapped, v6));
    }
    if (v6.is_loopback()) {
        return "IPv6 loopback";
    }
    if (v6.is_link_local()) {
        return "IPv6 link-local";
    }
    return (v6.to_bytes()[0] & 0xFEU) == 0xFCU ? "IPv6 unique local" : "IPv6 global";
}

/// "port 49152, 2 addresses: IPv4 private (192.168/16), IPv6 link-local", in the order they are
/// tried.
inline std::string describe_endpoints(const std::vector<asio::ip::tcp::endpoint>& endpoints) {
    std::string text = endpoints.empty()
                           ? std::string()
                           : "port " + std::to_string(endpoints.front().port()) + ", ";
    text += std::to_string(endpoints.size()) + (endpoints.size() == 1 ? " address" : " addresses");
    for (std::size_t index = 0; index < endpoints.size(); ++index) {
        text += (index == 0 ? ": " : ", ") + describe_address(endpoints[index].address());
    }
    return text;
}

} // namespace osplay::transport
