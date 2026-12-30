# Decisions

This file tracks all non-trivial technical decisions made during this project.
Entries are append-only. The stack itself is specified in `DEVPLAN.md`; only deviations and
choices the plan leaves open are logged here.

---

## 2026-10-17 — Repository visibility and branch flow
**Chosen:** User decision: public GitHub repository `akinalpfdn/osplay`. Every DEVPLAN phase is developed on its own branch (`feature/phase-XX-<slug>`) and lands through a pull request that the user merges once CI is green.
**Alternatives:** Private repository until MVP; committing directly to `main`.
**Why:** The project is open source by design, public repositories get unlimited Actions minutes, and a PR per phase gives a reviewable, revertable unit that matches the phase acceptance gates.
**Trade-offs:** Work is visible before it is usable; every phase needs a PR round-trip.
**Revisit if:** Outside contributors arrive and need a different integration model.

---

## 2026-10-17 — Identifier prefix
**Chosen:** User decision: `com.akinalpfdn.osplay` as the macOS bundle ID and the prefix for every reverse-DNS identifier (Keychain service, logging subsystem, Sparkle, helper names).
**Alternatives:** `com.akinalpfidan.osplay`, `io.github.akinalpfdn.osplay`.
**Why:** Matches the GitHub handle that owns the repository.
**Trade-offs:** Changing it later resets TCC permissions, Keychain items and saved display arrangement for existing users.
**Revisit if:** Never after the first public release.

---

## 2026-10-17 — Work tracking
**Chosen:** User decision: progress is tracked only in `.claude/phases/` and this file, not in Lore.
**Alternatives:** Lore work items and sessions.
**Why:** One source of truth that lives in the repository.
**Trade-offs:** No cross-project board view.
**Revisit if:** The user asks for board tracking.

---

## 2026-10-17 — Virtual Display Driver distribution
**Chosen:** Bundle the official signed VDD release binaries, pinned to an exact release, inside the Windows installer, with VDD's MIT license reproduced in `docs/THIRD_PARTY.md` and the installer's license page.
**Alternatives:** Download the release at install time; install through `winget`.
**Why:** VirtualDrivers/Virtual-Display-Driver is MIT licensed (verified 2026-10-17 via the GitHub license API: "Copyright (c) 2024 Virtual Display"), which permits redistribution of binaries as long as the copyright and permission notice are included. Bundling makes installs offline-capable, reproducible and immune to upstream release renames.
**Trade-offs:** Osplay must ship an installer update to pick up VDD fixes; installer size grows by the driver package.
**Revisit if:** VDD changes its license, or its signed packages stop being redistributable (e.g. signing terms of SignPath Foundation forbid it).

---

## 2026-10-17 — Pinned lint tool versions via PyPI wheels
**Chosen:** `clang-format` and `clang-tidy` are run through `uvx` at exact versions pinned in `scripts/lint.sh`; `swift-format` comes from the Xcode toolchain.
**Alternatives:** Homebrew `llvm` (unpinned, moves with every `brew upgrade`); distro packages on CI.
**Why:** Formatter output differs between major versions. Pinned wheels give byte-identical results on every developer machine and CI runner, on macOS, Windows and Linux.
**Trade-offs:** Requires `uv` on developer machines; first run downloads the wheels.
**Revisit if:** swift-format needs a pin too (Xcode updates change its rules).

---

## 2026-10-17 — macOS code signing configuration
**Chosen:** The committed project signs ad hoc (`CODE_SIGN_IDENTITY = -`). Developers put their team in a gitignored `macos/Config/Signing.local.xcconfig`, picked up by an optional `#include?`.
**Alternatives:** Committing `DEVELOPMENT_TEAM = WQ54PPL5VQ` in `project.yml`.
**Why:** A fresh clone must build for any contributor and on CI without an Apple account. The maintainer still gets a stable signature locally, which matters because TCC grants (Screen Recording) are bound to the code signature.
**Trade-offs:** The maintainer must create the local file once per machine (documented in `BUILDING.md`).
**Revisit if:** Release signing moves to CI (Phase 14) — that uses its own explicit settings.

---

## 2026-10-17 — Windows native build generator
**Chosen:** CMake presets use the Ninja generator with MSVC from a Visual Studio developer shell, entered through `vswhere` + `Enter-VsDevShell`.
**Alternatives:** `Visual Studio 17 2022` / `Visual Studio 18 2026` generators.
**Why:** Visual Studio generators are tied to one VS major version; GitHub's Windows images currently ship both VS 2022 and VS 2026 variants. Ninja + the dev shell works with whichever VS is installed and produces `compile_commands.json` for tooling.
**Trade-offs:** Builds must start from a developer shell (documented, and scripted in CI).
**Revisit if:** A dependency requires a VS-generator-only feature.

---

## 2026-10-17 — Branch and tag protection
**Chosen:** User decision: only `akinalpfdn` may change `main`. Ruleset "main protection" blocks deletion, force push and any update (push or merge) for everyone, and requires a PR with green `macOS` and `Windows` checks. The repository admin role (only `akinalpfdn`) bypasses all of it, force push included. Ruleset "release tag protection" applies the same owner-only rule to creating, moving and deleting `v*` tags.
**Alternatives:** Legacy branch protection; no bypass (owner bound by the rules too).
**Why:** Outside contributors work through forks and PRs; merging stays with the owner. Rulesets are the current GitHub mechanism and cover tags too.
**Trade-offs:** The bypass also applies to tools acting with the owner's credentials (gh CLI, Claude Code), so PR-per-phase stays a working rule rather than something GitHub enforces against the owner. Published tags can still be moved by the owner; the rule against doing that is a discipline, not a technical block.
**Revisit if:** Another person gets write access, or releases need technically immutable tags.

---

## 2026-10-17 — macOS virtual display default resolution
**Chosen:** Virtual displays are created with "looks like" modes at 1, ¾ and ½ of the remote monitor's pixel size and, when HiDPI is on, a 2× backing limit. Whoever creates a display picks the "crisp" HiDPI resolution (looks like half size, backing exactly the remote pixel size) as the default instead of macOS's own choice.
**Alternatives:** Let macOS choose; limit `maxPixels` to the native size so no larger backing exists.
**Why:** Measured in Phase 1: on a new identity macOS selects the largest 2× mode, i.e. a 5120×2880 backing for a 2560×1440 monitor — four times the pixels the stream carries, rendered and then scaled down during capture, for each of two displays on a MacBook Air. Capping `maxPixels` would remove the ¾ "more space" HiDPI option users expect.
**Trade-offs:** The default looks like a small 1280×720 desktop on a 1440p monitor; users who want more space pick a larger size in System Settings, which macOS then remembers per identity.
**Revisit if:** Phase 11 per-peer HiDPI settings define a different default, or capture cost at 2× backing turns out negligible.

---

## 2026-10-17 — Hardware tests outside CI
**Chosen:** Tests that create real virtual displays live in `OsplayHardwareTests`, run through a separate `OsplayHardware` scheme, manually on a Mac and after macOS updates.
**Alternatives:** Run them in the default scheme and CI; no automated hardware tests.
**Why:** They change the developer's screen layout while running, and hosted CI runners are not a reliable stand-in for the M3 Air the go/no-go decision is about. Logic is covered by unit tests with a fake provider in CI.
**Trade-offs:** A private-API break is only caught when someone runs the scheme.
**Revisit if:** CI gets a dedicated Mac with a known display setup.

---

## 2026-10-17 — Windows virtual monitor control
**Chosen:** OsplayHelper owns the Virtual Display Driver: it rewrites `vdd_settings.xml` (one monitor, one exact mode) and enables or disables the driver's device through SetupAPI. The monitor is tied to the helper's single pipe client: when that client disconnects, the console user changes or the service starts or stops, the device is disabled. The driver's own named pipe is not used.
**Alternatives:** Driving VDD through its pipe (`SETDISPLAYCOUNT`, `RELOAD_DRIVER`); keeping the device enabled with a hidden monitor; forking VDD.
**Why:** The driver reads its settings only when the device starts and coerces a count of 0 to 1 (source reading, Phase 2), so neither modes nor removal are possible through the pipe; its pipe also accepts any local user. Tying the monitor to the client connection guarantees that a crashed engine never leaves an invisible monitor that windows move onto.
**Trade-offs:** Every session start and resolution change restarts the device (a short display reconfiguration). Osplay conflicts with other software that uses the same VDD installation.
**Revisit if:** Device restarts prove too slow or disruptive on real hardware (then: fork VDD or a minimal IddCx driver, per DEVPLAN risks).

---

## 2026-10-17 — Portable Windows libraries
**Chosen:** The helper protocol, request handler, settings renderer and engine provider logic live in Windows-header-free libraries (`windows/shared`, `osplay_engine_logic`) that build, test and get clang-tidy on macOS and Linux through the `portable` preset, as well as on Windows.
**Alternatives:** Keep all Windows code Windows-only and rely on the Windows CI job.
**Why:** The maintainer develops on a Mac; logic that can be tested locally gets tested before CI and catches errors earlier than a remote MSVC build.
**Trade-offs:** Windows-specific layers (SetupAPI, pipes, service) stay thin and are verified only on Windows.
**Revisit if:** Never needed; the split costs little.

---

## 2026-10-17 — Protocol fixtures from an independent encoder
**Chosen:** Binary fixtures are written by a Python encoder (`protocol/tools/generate_fixtures.py`) that follows `docs/PROTOCOL.md` and shares no code with the C++ codec. Tests check that every valid fixture decodes to the documented field values and re-encodes byte for byte, and that every malformed fixture fails with its documented error. CI fails if the files differ from the generator's output.
**Alternatives:** Generating fixtures with the C++ encoder; hand-written hex files.
**Why:** Fixtures produced by the implementation under test only prove it agrees with itself. Two independent encoders that agree byte for byte catch misreadings of the specification. A generator keeps 82 files reviewable as code.
**Trade-offs:** A protocol change has to be made in the document, the generator and the codec.
**Revisit if:** A third implementation (e.g. a C# decoder) appears; it would test against the same fixtures.

---

## 2026-10-17 — CoreBridge lives in the Swift package
**Chosen:** `CoreBridge`, the Swift wrapper over the C API, is a target of the root Swift package (`macos/CoreBridge/`), not part of the app target. The app depends on the `CoreBridge` product; `swift test` runs the fixture tests through it.
**Alternatives:** Keep CoreBridge in the app target (DEVPLAN's layout) and test it through the app's test bundle.
**Why:** DEVPLAN asks for Swift tests via CoreBridge against the shared fixtures; as a package target they run with `swift test` in seconds, without building and hosting the app, and the wrapper's public API is explicit.
**Trade-offs:** One more module boundary; CoreBridge types must be `public`.
**Revisit if:** CoreBridge needs app-only frameworks.

---

## 2026-10-17 — MediaSetup control message
**Chosen:** A 20th control message, MediaSetup (host → viewer: UDP port and session token), in addition to DEVPLAN's list.
**Alternatives:** Put the token in Capabilities; advertise the UDP port through Bonjour.
**Why:** DEVPLAN requires a session token issued over the control channel for the UDP association, and the viewer also needs the host's ephemeral UDP port. Capabilities are symmetric and sent by both sides; a dedicated host message keeps both concerns explicit.
**Trade-offs:** None significant.
**Revisit if:** Media moves to a different transport.

---

## 2026-10-17 — Platform-supplied randomness for core
**Chosen:** Core obtains random bytes through an injected `crypto::RandomSource`; the C API takes an `osplay_random_source` callback that platforms back with `SecRandomCopyBytes` / `BCryptGenRandom`.
**Alternatives:** `std::random_device`; calling OS APIs from core.
**Why:** DEVPLAN keeps platform headers out of core. `std::random_device` is not guaranteed to be cryptographically secure (some toolchains have shipped deterministic implementations). Injection also makes the handshake reproducible in tests, which is how the published Noise vectors are checked.
**Trade-offs:** Every API that needs randomness takes a source; platforms must wire it.
**Revisit if:** Core gains a portable, vetted CSPRNG dependency.

---

## 2026-10-17 — Session key derivation and pairing code
**Chosen:** Control channel keys are Noise's standard `Split()`; media keys come from a second HKDF over the final chaining key with the label "Osplay media keys v1". The pairing code is BLAKE2b-256("Osplay pairing code v1" || handshake hash), first 8 bytes little-endian, mod 10^6. The viewer is the Noise initiator.
**Alternatives:** Using the Split keys for both channels with separate nonce spaces; deriving media keys from the Split keys; a pairing code from the first bytes of the hash without a label.
**Why:** DEVPLAN requires separate keys per direction and per channel. Keeping the control channel exactly Noise transport lets the published vectors cover it. Labels give domain separation, so no derived value can be confused with another use of the same secret.
**Trade-offs:** The media derivation is an Osplay extension that other Noise libraries would need to replicate; it is documented in PROTOCOL.md.
**Revisit if:** A Noise revision standardises extra key derivation.

---

## 2026-10-17 — Sans-I/O session engine under a thin Asio transport
**Chosen:** The whole session protocol (handshake, pairing, negotiation, heartbeat, loss recovery) is a `SessionEngine` that takes bytes, datagrams and time and produces bytes, datagrams and callbacks; `AsioSession` only moves bytes and runs a 2 ms timer on one I/O thread per session.
**Alternatives:** Protocol logic inside Asio completion handlers; one shared I/O thread for all sessions.
**Why:** Loss, reordering, outages and timeouts can be tested deterministically and fast with a simulated network and clock, which the acceptance criteria require (5% loss, 3 s outage). One thread per session matches DEVPLAN ("core owns one I/O thread") and there is one session per device.
**Trade-offs:** A command from the platform waits for the I/O thread (bounded by 5 s); real-socket behaviour is covered by a smaller set of loopback and relay tests.
**Revisit if:** A device needs several concurrent sessions.

---

## 2026-10-17 — One PairingConfirm per side, also for trusted peers
**Chosen:** After the handshake each side sends exactly one PairingConfirm: immediately when it trusts the peer's key, after the user decides when the key is unknown.
**Alternatives:** PairingConfirm only during a first pairing.
**Why:** Trust is decided per side. A Mac that still trusts a Windows PC whose user removed the pairing must not start streaming; an explicit answer from both sides makes the state machine the same for both cases.
**Trade-offs:** One extra small message per connection.
**Revisit if:** Never expected.

---

## 2026-10-17 — MAX_ENUM sentinels in the C API
**Chosen:** Every C enum in `osplay.h` ends with `*_MAX_ENUM = 0x7FFFFFFF`; values from bindings are range-checked.
**Alternatives:** Taking `uint32_t` parameters instead of enum types.
**Why:** Swift and C# can pass any 32-bit value. Without the sentinel, an out-of-range value is undefined behaviour in C++ (UBSan reported it in Phase 5). The sentinel keeps typed parameters and the existing bindings unchanged (the same convention as Vulkan).
**Trade-offs:** One unused value per enum that bindings will see.
**Revisit if:** The header moves to C23 enums with a fixed underlying type.

---

## 2026-10-17 — Keyframes for unchanged screens re-encode the last frame
**Chosen:** A keyframe request makes the host encode the last captured frame again immediately, as a keyframe with a fresh timestamp.
**Alternatives:** Wait for the next captured frame; capture periodic frames on idle screens.
**Why:** ScreenCaptureKit produces no frames while nothing changes, so a viewer that starts or recovers from loss would see nothing until the screen moves. Re-encoding the retained IOSurface costs one encode and no capture.
**Trade-offs:** One extra capture buffer stays retained per stream (queue depth raised to 5).
**Revisit if:** ScreenCaptureKit gains a way to request a frame on demand.

---

## 2026-10-17 — Low-latency rate control with a realtime fallback
**Chosen:** VideoToolbox sessions request `EnableLowLatencyRateControl`; if creation fails, a plain realtime session is used and logged. Only realtime, no reordering, profile and bitrate are mandatory properties; frame rate, keyframe interval, color tags, speed priority and peak data rate are applied when supported.
**Alternatives:** Fail when low-latency mode is unavailable; require hardware encoding.
**Why:** Apple Silicon supports low-latency mode, but virtual machines (CI) and older encoders may not; failing there would make the pipeline untestable and brittle across macOS releases.
**Trade-offs:** On the fallback path rate control allows larger bursts and slightly higher latency.
**Revisit if:** Telemetry shows the fallback on real user hardware.

---

## 2026-10-17 — Debug host test streams to an in-process viewer
**Chosen:** The Phase 6 acceptance harness runs a real host session (virtual displays, ScreenCaptureKit, VideoToolbox, core) over loopback into a headless core viewer in the same app, which measures pacing, bitrate and latency; a moving test pattern fills each virtual display.
**Alternatives:** Measure only at the encoder output; wait for the Phase 7 viewer.
**Why:** It exercises the whole host path including packetization and reassembly, without a second device or decoder, and the pacing figures are what the viewer will actually receive.
**Trade-offs:** Debug-only code that Phase 7's visual loopback partly supersedes.
**Revisit if:** Phase 7's loopback viewer covers the same measurements.

---

## 2026-10-18 — Capture interval with headroom
**Chosen:** `SCStreamConfiguration.minimumFrameInterval` is half the stream's frame interval (`Tunables.Capture.frameRateHeadroom = 2`).
**Alternatives:** Exactly one frame interval (1/60 s).
**Why:** Measured on the M3 Air with two 1440p60 virtual displays: with exactly 1/60 s ScreenCaptureKit dropped frames that arrived slightly early (56.3 fps, frequent 33 ms gaps); with headroom 59.1 fps and a p99 interval of 21.5 ms. The virtual display's refresh rate still caps the frame rate, so the headroom adds no frames.
**Trade-offs:** If a display ever refreshes faster than the stream, capture could exceed the stream's rate.
**Revisit if:** Virtual displays run at a higher refresh than their stream.

---

## 2026-10-18 — Default viewer hotkey ⌃⌥⌘V
**Chosen:** User decision: ⌃⌥⌘V toggles the viewer (hide/show); configurable in Phase 11.
**Alternatives:** ⌃⌥⌘Esc; ⌃⌥⌘V plus Esc inside the viewer window.
**Why:** Unlikely to collide with other apps, close to ⌥⌘Esc (Force Quit) without the risk of hitting it.
**Trade-offs:** Not discoverable without the onboarding/settings UI.
**Revisit if:** Users report conflicts.

---

## 2026-10-18 — Lost cursor shapes come back through a keyframe request
**Chosen:** Shapes are never retransmitted; a viewer that sees visible positions naming a shape it lacks for 100 ms sends KeyframeRequest, and the host resends the shape with every keyframe.
**Alternatives:** Periodic shape resends; NACKs for shape fragments; a new control message.
**Why:** Keeps the protocol unchanged and costs nothing in steady state; shapes change rarely and loss is rare on a LAN. A keyframe is a few hundred kilobytes at worst.
**Trade-offs:** Recovering a lost shape costs a keyframe; a cursor that does not move is not recovered until it does.
**Revisit if:** Wi-Fi tests show frequent keyframes caused by cursor loss.

---

## 2026-10-18 — Full-screen viewer as a borderless window above the menu bar
**Chosen:** A borderless window at menu bar level + 1 covering the target display, on all Spaces, instead of a native full-screen Space.
**Alternatives:** `toggleFullScreen` (own Space); `NSApplication.presentationOptions` hiding menu bar and Dock.
**Why:** A Space switch animates and takes time, and moves away from the user's other Spaces; presentation options only apply while the app is frontmost, which a menu bar app often is not. The window appears and disappears instantly, which the hotkey relies on.
**Trade-offs:** The menu bar and Dock of that display are covered, not hidden; system alerts can appear beneath.
**Revisit if:** macOS restricts windows above the menu bar.

---

## 2026-10-18 — Windows host pipeline on one thread, orchestration portable
**Chosen:** One pipeline thread owns the D3D11 device, Desktop Duplication, the video processor and the async Media Foundation encoder (events polled without blocking between frames). The session logic (`HostOrchestrator`), cursor conversion and keyframe repair are portable C++ in `osplay_engine_logic`, tested on macOS and Linux CI.
**Alternatives:** Separate capture and encoder threads with a blocking MF event loop; orchestration inside the Windows-only C API code.
**Why:** A single owner avoids cross-thread COM and texture hand-off problems and makes shutdown simple; polling adds at most 1 ms. The Windows code can only be compiled on CI, so everything that is not an API call lives where it can be unit tested.
**Trade-offs:** A slow encoder output delays the next capture poll by up to 1 ms; the Win32 parts are verified only by the developer's manual run.
**Revisit if:** Profiling shows the loop limits frame rate at higher refresh rates.

---

## 2026-10-18 — Screen-inverting cursor pixels as black with a white outline
**Chosen:** Monochrome AND 1 / XOR 1 pixels and masked-colour XOR pixels, which invert the screen, are drawn opaque black with a one-pixel white outline.
**Alternatives:** Opaque black only; opaque white; a separate inversion flag in the protocol.
**Why:** BGRA cannot express inversion. The text beam is made of inverting pixels; black with an outline stays visible on light and dark content without a protocol change.
**Trade-offs:** The beam looks slightly heavier than on Windows.
**Revisit if:** The protocol gains a blend mode for cursors.

---


## 2026-10-18 — User decision: Windows viewer hotkey Ctrl+Alt+Shift+V
**Chosen:** Ctrl+Alt+Shift+V hides and shows the Windows viewer.
**Alternatives:** Ctrl+Alt+V.
**Why:** On Turkish and other AltGr layouts Ctrl+Alt is AltGr, so Ctrl+Alt+V would collide with typing.
**Trade-offs:** A four-key chord; it becomes configurable with the settings UI.
**Revisit if:** Users report a conflict.

---

## 2026-10-18 — User decision: Phase 9 two-stream test through a temporary IP connection
**Chosen:** A debug "Host for a remote viewer" on the Mac and `OsplayViewerTest --connect HOST PORT` on Windows; both trust any peer and are removed when Phase 10 adds discovery.
**Alternatives:** Wait for Phase 10 to test two streams; a Windows-only test with two virtual monitors.
**Why:** The Windows host streams one monitor only, so two real streams need the Mac host; discovery does not exist yet.
**Trade-offs:** Throwaway code in both apps; the debug host trusts any viewer while it runs.
**Revisit if:** Phase 10 starts.

---

## 2026-10-18 — Windows viewer presents from one decode thread per stream
**Chosen:** Each stream's thread decodes (MF H.264 decoder on D3D11), converts with the video processor and presents a `FLIP_DISCARD` swap chain (waitable, maximum latency 1) at once on a borderless window without a redirection bitmap; one UI thread owns only windows, the hotkey and display changes.
**Alternatives:** A DirectComposition or composition swap chain; a pixel shader for NV12 → RGB; presenting all streams from the UI thread.
**Why:** A plain flip-model window that covers its monitor is what DWM promotes to independent flip, which removes a composition frame of latency. Separate threads keep one slow monitor from delaying the other. The video processor is the hardware path the encoder side already uses.
**Trade-offs:** Overlays drawn above the window (notifications) drop it back to composition while visible; no custom scaling filter.
**Revisit if:** PresentMon shows composed flip on common setups, or the video processor is slow on some GPUs.

---

## 2026-10-18 — Viewer monitor ids by desktop position, matched by GDI name
**Chosen:** Offered monitors are numbered left to right (then top to bottom); after a display change they are matched by GDI device name to decide which are still attached.
**Alternatives:** Ids from the CCD target id; matching by EDID name.
**Why:** Position ids are small, stable while nothing changes and match what the user sees; GDI names survive the renumbering an unplug causes. EDID names are not unique when two identical monitors are attached.
**Trade-offs:** Windows may reuse a GDI name for a different monitor plugged in later during the same session.
**Revisit if:** Monitor ids need to persist across sessions (per-monitor settings).

---

## 2026-10-19 — Streams capped at 60 Hz until high refresh support
**Chosen:** Both hosts stream at most 60 Hz; a viewer monitor at 120 or 144 Hz gets a 60 Hz virtual display and stream.
**Alternatives:** Stream at the monitor's rate; cap only the Mac host.
**Why:** DEVPLAN lists 120 Hz streams as post-MVP. Measured on the MacBook Air M3: a 1440p120 virtual display captures at only ~80 fps next to a 1080p60 one, and the Phase 9 PC test showed 40–65 ms latency on that stream against 3–13 ms at 60 Hz.
**Trade-offs:** High refresh monitors show 60 fps motion.
**Revisit if:** The post-MVP high refresh work starts.

---

## 2026-10-19 — Clock offset from the fastest recent ping
**Chosen:** The peer clock offset is the offset of the ping exchange with the smallest round trip among the last eight (one per second), as NTP does.
**Alternatives:** An exponential average of every sample (the previous behaviour); discarding samples above a fixed round trip.
**Why:** In the Phase 9 test over Wi-Fi a stalled exchange (round trip of seconds) shifted the average by up to half its round trip, so reported latency jumped to 1–3 s and took about half a minute to settle. The fastest exchange is the one closest to symmetric; a fixed threshold would need tuning per network.
**Trade-offs:** A genuine clock step is picked up only once a fast exchange carries it (within 8 s).
**Revisit if:** Latency statistics drive behaviour (adaptive bitrate) rather than display only.

---

## 2026-10-19 — Initial virtual display resolution follows the viewer's scaling
**Chosen:** A viewer monitor the user runs below 150% scaling starts at one point per pixel (2560×1440 looks like 2560×1440); at 150% and above it starts in the crisp HiDPI resolution (looks like half size). Refines the 2026-10-18 crisp-HiDPI default.
**Alternatives:** Crisp HiDPI for every monitor (the previous default); macOS's own default (largest 2× mode, four times the pixels).
**Why:** In the Phase 9 test both Windows monitors run at 100%, and the crisp default made them look like a 1280×720 desktop — not what the user sees on Windows. The viewer already reports its scaling, so the host can match it; both choices keep the backing equal to the stream size.
**Trade-offs:** Text at one point per pixel is not HiDPI-smoothed on a low-density monitor, as on Windows itself.
**Revisit if:** Phase 11 per-peer display settings let the user choose.

---

## 2026-10-19 — User decision: the WPF tray menu is Phase 10's Windows UI
**Chosen:** Discovered hosts, role, connect and the pairing dialog in the existing WPF tray, with the real P/Invoke layer (`LibraryImport`, function pointers).
**Alternatives:** A command-line tool for discovery and pairing.
**Why:** It is the closest to real use and the interop layer is reused by Phase 12's UI.
**Trade-offs:** More work now; the tray menu is temporary.
**Revisit if:** Phase 12 starts.

---

## 2026-10-19 — macOS Bonjour through the DNS-SD C API, not Network.framework
**Chosen:** `DNSServiceRegister` / `DNSServiceBrowse` / `DNSServiceResolve` on a serial queue.
**Alternatives:** `NWListener` advertising and `NWBrowser` (DEVPLAN named Network.framework).
**Why:** The core owns the listening socket, and `NWListener` can only advertise a port it owns itself. `NWBrowser` returns service endpoints without a port; resolving one means opening a connection, which would take the host's single viewer slot.
**Trade-offs:** C callbacks with unmanaged context pointers in Swift.
**Revisit if:** Network.framework gains resolve-without-connect, or the core hands its socket to the platform.

---

## 2026-10-19 — Identity and trust handled inside the Windows engine
**Chosen:** Sessions started without a secret key load the DPAPI identity, answer trust queries from the stored peers and store pairings themselves; the shell only shows the code and lists or revokes peers.
**Alternatives:** The shell loads the secret and answers every trust query over P/Invoke.
**Why:** The secret key never enters managed memory, and the core's trust query (which blocks its I/O thread) never waits for the UI thread.
**Trade-offs:** Developer tools keep passing their own keys to get the old behaviour.
**Revisit if:** Several users share one Windows account and need separate identities.

---

## 2026-10-19 — Revoked devices are kept and refused
**Chosen:** Revoke marks the peer; its key is answered with "blocked" and the session fails with `NOT_TRUSTED`. Removing the peer lets it pair again. Revoking or removing a device also ends a session already running with it, on both platforms.
**Alternatives:** Revoke deletes the peer (the next connection would show a pairing code).
**Why:** DEVPLAN requires a revoked device to be refused, not invited to pair again.
**Trade-offs:** Re-pairing a revoked device takes two steps.
**Revisit if:** Users find the distinction confusing (Phase 11/12 UI).

---

## 2026-10-19 — User decisions: native look, recordable hotkey, corner stats overlay
**Chosen:** System fonts, colours and SF Symbols with a Control Center–like menu bar window; the hide/show shortcut is recorded in Settings; the stats overlay is a small box in the top-left corner of the watched display.
**Alternatives:** A branded palette; a fixed shortcut; stats only in the menu bar window.
**Why:** The user chose these; a native look follows light/dark and accessibility settings without extra work.
**Trade-offs:** Less visual identity; a recorder needs conflict handling (another app owning the combination is reported).
**Revisit if:** The project gets a visual identity.

---

## 2026-10-19 — Quality presets as bits per pixel per frame
**Chosen:** Balanced 0.06, High 0.10 (the previous fixed value, default), Ultra 0.16 bits per pixel per frame, clamped to 2–80 Mbit/s; the host reads the preset when a viewer's monitors arrive.
**Alternatives:** Fixed bitrates per preset.
**Why:** DEVPLAN asks for presets that scale with resolution and refresh; High keeps the measured Phase 6–9 behaviour.
**Trade-offs:** A preset change applies from the next connection, not mid-stream.
**Revisit if:** Adaptive bitrate arrives.

---

## 2026-10-19 — Local Network permission read from a Bonjour browse
**Chosen:** The permissions window shows Local Network as allowed when a Network.framework browse for `_osplay._tcp` becomes ready and as denied when it waits with a policy error.
**Alternatives:** Not showing a status (macOS has no query API).
**Why:** The Phase 10 test showed a denied permission silently hides every device; a visible status is the only way users find the setting.
**Trade-offs:** Until macOS answers, the status is unknown.
**Revisit if:** macOS adds an API for the Local Network permission.

---

## 2026-10-19 — Osplay arranges the virtual displays itself
**Chosen:** Settings › Displays has an arrangement canvas per paired device, like the old System Settings Arrange view: this Mac's main display and each of the device's monitors as boxes. A dropped monitor snaps to an edge without overlapping (`DisplayLayout`), the arrangement is saved per device, applied at once to a running session and to every later connection (`CGConfigureDisplayOrigin`, saved permanently). Without a saved arrangement the monitors start in a row to the right.
**Alternatives:** Relying on System Settings; a fixed position per device (left/right/above/below).
**Why:** On macOS 26 System Settings shows neither an Arrange button nor draggable display icons with these displays attached, so the user could not arrange them at all; a hardware test shows the window server accepts the move from code. The user chose free dragging over a position list.
**Trade-offs:** The canvas needs one connection to learn the monitors' sizes; the arrangement only covers this Mac's main display and that device's monitors.
**Revisit if:** System Settings offers arrangement for these displays again.

---

## 2026-10-19 — User decision: "Extend this Mac" names the hosting role
**Chosen:** The Mac's hosting role is "Extend this Mac" ("Bu Mac'i genişlet"); the viewer role stays "Use as display". Both are cards with a one-line explanation instead of a segmented control.
**Alternatives:** "Share screens"; "Use other screens"; "Add displays".
**Why:** The user found "Share screens" unclear; a segmented control truncated the longer Turkish labels.
**Trade-offs:** The menu window is taller.
**Revisit if:** Usability feedback.

---

## 2026-10-20 — The host repeats a stream's last fragment while the screen is still
**Chosen:** After a stream's newest frame, its final fragment is sent again at 50, 200 and 700 ms unless a newer frame went out. A viewer that lost the whole frame learns of it from the repeat and NACKs the rest.
**Alternatives:** A new control message announcing the newest frame ID; periodic keyframes; repeating the whole last frame.
**Why:** A viewer finds a lost frame only when a later fragment arrives. When the last frame before the screen goes still is lost entirely (a full send buffer drops datagrams), nothing ever reveals it and the viewer keeps the previous picture; the core's loopback test hit this under ThreadSanitizer. Repeating one fragment fixes it without changing the protocol and costs three small datagrams per pause.
**Trade-offs:** Recovery after such a loss takes up to 50 ms plus a round trip; if all three repeats are lost too, the picture stays old until the screen changes.
**Revisit if:** The protocol gets a newest-frame announcement in another message (e.g. a host report).

---

## 2026-10-20 — User decision: the Windows shell mirrors the Mac's menu bar app
**Chosen:** A tray icon whose click opens a panel (roles, devices, monitors, quality) and a separate Settings window, instead of a main window with a navigation pane.
**Alternatives:** A Fluent main window with a left navigation pane (Home, Devices, Settings) opened from the tray.
**Why:** The user wanted both apps to work the same way; Osplay is used in short visits, which a panel suits.
**Trade-offs:** The panel has a fixed width, so long lists scroll less comfortably than in a window.
**Revisit if:** The panel grows beyond what fits above the taskbar.

---

## 2026-10-20 — The engine draws the Windows stats overlay; the shell writes its text
**Chosen:** `osplay_engine_viewer_set_overlay(stream, text)` takes one UTF-8 line that the shell formats (localized) from `on_stats`; the stream thread draws it with Direct2D/DirectWrite on the swap chain. While it shows, frames go through a kept texture so the text can be redrawn without a new frame.
**Alternatives:** A WPF topmost window over the viewer; the engine formatting the text itself.
**Why:** A window over the fullscreen swap chain would end independent flip and add latency; the engine returns codes, never user-facing text (DEVPLAN), so the shell owns the wording.
**Trade-offs:** One extra GPU copy per frame while the overlay is on.
**Revisit if:** The overlay needs more than one line or per-monitor placement.

---

## 2026-10-20 — Every engine call from the shell runs on one serial queue
**Chosen:** `Native.Run` chains every P/Invoke call as a thread pool task, one at a time; view models await it.
**Alternatives:** `Task.Run` per call with a lock per handle; a dedicated engine thread.
**Why:** DEVPLAN forbids native calls on the UI thread, engine.h forbids overlapping calls on a handle, and a destroy must never race a call on the same handle; one queue guarantees all three with no per-handle bookkeeping.
**Trade-offs:** A slow call (a session teardown) delays unrelated calls such as listing monitors.
**Revisit if:** A call routinely takes long enough to make the UI feel stuck.

## 2026-10-20 — User decision: an instant role swap comes right after Phase 12
**Chosen:** A new DEVPLAN Phase 12b (phase file PHASE-016-SWAP-01): one shortcut on either computer reverses host and viewer of a running session, through a new control message; it runs before Phase 13.
**Alternatives:** After Phase 13; inside Phase 13 with the reconnect logic.
**Why:** The user sees it as the feature that sets Osplay apart and wants it next.
**Trade-offs:** A protocol change before the robustness phase; a swap takes seconds (virtual display creation and the first keyframe), and windows on a removed virtual display move to the main screen.
**Revisit if:** Swap time is too long to feel useful.

## 2026-10-20 — Role swap is one control message with request, accept and refuse
**Chosen:** RoleSwap (0x14) with a step field; the accepting side sends accept then Bye(5) and both sessions close; the former viewer hosts and the former host reconnects by device ID through Bonjour. Simultaneous requests are settled by the host accepting. An unanswered request expires after 10 s locally. Protocol minor version 1; requests are not sent to minor-0 peers.
**Alternatives:** Only Bye(5) without asking (the other side might be unable to host and both would end up disconnected); turning the running connection around in place (a host and a viewer are different sessions with different sockets, so it would need a new session anyway); keeping both directions open at once.
**Why:** Asking first lets the side that would host check its permission, driver and service before anything closes, so a refused swap leaves the session untouched; reconnecting through the normal discovery and session paths needs no new transport code.
**Trade-offs:** A swap takes seconds (new virtual displays, the first keyframe) and windows on a removed virtual display move to the main screen.
**Revisit if:** Measured swap times are too long; then keep a warm host listener on the viewer side.

## 2026-10-20 — Bitrate adaptation lives in the core, driven by frame loss and resends
**Chosen:** Each host stream has a BitrateController: 75% on an interval with ≥1% lost frames or ≥5% resent fragments, +8% after three clean intervals, between a quarter of the configured bitrate (at least 1 Mbit/s) and the configured bitrate; changes under 5% are not passed on. The platform encoders only apply `on_bitrate_target`.
**Alternatives:** Per-platform controllers in the apps; delay-based congestion control (send-time vs. receive-time gradients); renegotiating StreamConfig.
**Why:** One implementation for both hosts, unit-tested with the simulated network; the reports already carry loss, and resends show congestion before frames are lost. Delay-based control needs per-packet timing the protocol does not report yet.
**Trade-offs:** It reacts once per second and only to loss, so a link that is slow but lossless is not detected.
**Revisit if:** Wi-Fi tests show stalls without loss; then add RTT growth as a congestion signal.

---

## 2026-10-20 — Interruptions end the session and the viewer reconnects
**Chosen:** Sleep sends Bye 3 (new result PEER_SLEEPING on the other side); timeouts, network errors, a sleeping peer and a changed viewer monitor mode all end the session, and the viewer waits for the same host by device ID and reconnects. A user disconnect never reconnects.
**Alternatives:** Keeping sessions alive across sleep; renegotiating monitors inside a running session (a second ViewerMonitors).
**Why:** A new session reuses the paths that already work (discovery, handshake, trusted keys, display creation) and recovers from any socket or display state left behind by sleep; renegotiation would need protocol and orchestration changes on both hosts for a rare event.
**Trade-offs:** Recovery takes a few seconds (a new handshake and first keyframe); windows on removed virtual displays move to the main screen.
**Revisit if:** Users find reconnects after display changes too slow.

## 2026-10-20 — A host keeps its control port across sessions
**Chosen:** Each new host session listens on the previous session's TCP port (falling back to an ephemeral one when it is taken), so the Bonjour advertisement viewers already resolved stays right.
**Alternatives:** Resolving the service again before every connection attempt; a fixed well-known port.
**Why:** A host listens anew after every session; with a new ephemeral port each time, a viewer whose browse saw no change (Bonjour reports instances, not changed SRV records) kept connecting to the closed old port, so Disconnect followed by Connect never worked. Reusing the port needs no change in either app's discovery.
**Trade-offs:** If the port is taken in between, the stale-port case returns until the advertisement changes; a changed IP address is not covered.
**Revisit if:** Users hit failed reconnects after IP changes; then resolve again before each connection.

## 2026-10-21 — User decision: every direction, every monitor, several viewers — before release
**Chosen:** New DEVPLAN Phase 13b (SYM-01…03) before Phase 14: Windows hosts make one virtual display per viewer monitor, Mac viewers offer every display, and hosts serve several viewers at once; Mac→Mac and PC→PC are first-class.
**Alternatives:** Ship with the original asymmetry (Windows host: one display) and add this later; only symmetry now, several viewers later.
**Why:** The single-display Windows host came from an early assumption (a single-screen MacBook as the viewer) that was never put to the user; a laptop extending onto a two-monitor PC, or onto two other laptops, is a core use.
**Trade-offs:** Release moves later; the Windows multi-monitor work changes the helper protocol and needs testing on the developer's hardware.
**Revisit if:** —

## 2026-10-22 — The host paces large frames; bitrate adaptation reacts less
**Chosen:** Frames of more than 4 fragments are spread over half the frame interval (shared among streams) instead of one burst. Bitrate adaptation now drops to 85% (was 75%) and counts resends as congestion only from 20% (was 5%).
**Alternatives:** Only lowering the bitrate further on loss; FEC; a larger socket send buffer.
**Why:** On Wi-Fi the user saw constant loss and grainy video while scrolling, with good fps and ping: a keyframe or scroll frame of dozens of datagrams sent at once overflows the access point's queue. Each loss then lowered the bitrate steeply, which made the picture grainy even when resends had already repaired the frames.
**Trade-offs:** A large frame arrives up to half a frame interval later (about 8 ms at 60 Hz); a burst outage that begins mid-frame now costs that frame instead of only later ones.
**Revisit if:** Latency tests (Q4) get worse, or loss stays high on Wi-Fi; then consider FEC.

## 2026-10-22 — User decision: one NACK per frame stays
**Chosen:** A frame is NACKed once, halfway through the frame interval, and dropped after one frame interval plus max(RTT, 2 ms) without progress, as DEVPLAN specifies.
**Alternatives:** Up to three NACKs per frame, spaced 1.5 RTT apart, with a deadline long enough for them (tried on this branch and reverted).
**Why:** On the user's Wi-Fi, dropped frames fell only from 0.57 to 0.41 per second, while every frame that was really lost held the picture about 100 ms instead of about 40 ms before the keyframe request; the user saw it as stutter. That repeats barely helped points to loss in bursts, where the repairs are lost too.
**Trade-offs:** A repair that arrives later than one frame interval plus RTT is wasted, and the frame costs a keyframe.
**Revisit if:** Loss turns out to be isolated packets rather than bursts (for example once the Mac's AWDL is ruled out), or if FEC is added.

## 2026-10-25 — Session sockets are marked as real-time traffic on macOS
**Chosen:** On macOS the media socket gets the network service type "interactive video" and the control socket "signaling" (`SO_NET_SERVICE_TYPE`). Other platforms are unchanged for now.
**Alternatives:** An opt-in setting that turns AWDL off during sessions through a privileged helper; documenting `sudo ifconfig awdl0 down` only; DSCP marking on Windows through qWAVE.
**Why:** The remaining Wi-Fi loss was AWDL: in the Mac → Mac test drops went to zero with `awdl0` down on both Macs. Apple documents the service type as what selects the Wi-Fi access category and tells the stack a latency-sensitive flow is running; it costs a few lines, needs no privileges and is correct for this traffic. User decision: mark first and measure, and only then consider the helper.
**Trade-offs:** Whether macOS shortens AWDL's off-channel time for marked traffic is not documented; it has to be measured with AWDL on.
**Revisit if:** The measurement shows little change (then the opt-in AWDL toggle), or Windows hosts show loss that DSCP priority would help.

## 2026-10-25 — User decision: streams are capped at 1080p by default, chosen on the extending computer
**Chosen:** A new phase (DEVPLAN 13c, STR-01) caps each stream at 720p, 1080p (default), 1440p or Native, fitted to the monitor's aspect ratio; the virtual display keeps the viewer monitor's resolution and the viewer scales the stream up. The setting sits next to quality on the extending computer. No bandwidth warning and no network test.
**Alternatives:** Making the virtual display itself 1080p (rejected: everything on it gets bigger); a setting on the viewing computer; a bandwidth estimate with a warning, or a throughput test between the two computers (rejected by the user).
**Why:** In the Mac → Mac test an M1 host extending onto a 3420×2214 MacBook and a 4K monitor managed 0–36 fps per stream and lost so much over Wi-Fi that both displays were unusable. A 1080p cap cuts pixels and bitrate to about a quarter; the encoder and the link both have room again.
**Trade-offs:** Text on a large viewer display is softer than at Native; Native stays available for strong hosts and fast links.
**Revisit if:** Typical hosts and links handle Native comfortably, or a 1440p default looks clearly better at the same cost.

## 2026-10-25 — User decision: one driver device per Windows virtual monitor
**Chosen:** OsplayHelper drives every virtual monitor with its own `Root\MttVDD` device, each configured for one monitor. It adds devices from the installed driver package when a session needs more than exist, enables as many as there are monitors and disables the rest.
**Alternatives:** One device with `<count>N</count>` (the previous design); building the driver from upstream source, which has the fix, and signing it ourselves (works only on machines that trust our certificate; shipping it needs a real code-signing certificate such as SignPath Foundation's); limiting the Windows host to one virtual monitor until upstream ships a signed fix.
**Why:** Two monitors on one device make the whole Windows desktop stutter, even with no capture running (measured on the RTX 3080 PC with OsplayVdTool, at 2 × 1080p as well as at 3420×2214 + 4K); one monitor does not. Upstream issues #140, #319 and #449 report the same. PR #482 fixes it (one swapchain worker for all monitors), but the latest signed release, 25.7.23, predates it. Separate devices avoid the shared worker and keep the signed driver. Issue #140 reports this workaround removing the lag on a similar Windows 11 + NVIDIA setup.
**Trade-offs:** The machine gets up to four root devices instead of one, and uninstall has to remove all of them. Every device reads the same settings file, so every monitor offers every session mode (the engine sets each one's own mode, as before).
**Revisit if:** A signed upstream release includes PR #482 and one device with several monitors runs smoothly.

## 2026-10-25 — User decision: several viewers share four virtual displays, one row per viewer
**Chosen:** A host extends onto several computers at once with at most four virtual displays in total; a Mac host still gives one viewer at most two. A new viewer gets the displays that are left, as many as it offers, and is refused as busy when none are. The Mac menu and the Windows panel show one row per connected computer (its name, how many displays it uses, its own Disconnect icon) and a row for the next computer the host waits for.
**Alternatives:** A limit per viewer only (rejected: the Windows driver cannot go past four devices' worth anyway, and a Mac host's encoder would run out); one summary card with a "disconnect all" button and the computers in a disclosure list.
**Why:** Four is what the Windows host can drive (helper protocol and driver devices) and about what one host's capture and encoder handle at 1080p. Rows keep every connection and its Disconnect one click away.
**Trade-offs:** A third viewer may get fewer displays than it offers, or none.
**Revisit if:** Hosts with more encoder capacity make more than four displays worthwhile.

## 2026-10-25 — Helper protocol 3: devices named by mask, one helper connection per engine
**Chosen:** Enable and Disable carry a mask of driver devices and Configure only writes the settings file, so one host session's monitors start and stop without restarting another's. All host sessions of the engine share one helper connection (`VirtualDisplayHub`); the helper keeps every device at the index it first got while the service runs, and the engine finds a session's new monitors as the ones that were not on the desktop before its devices started.
**Alternatives:** Keeping protocol 2 (Configure restarts every running device, so a second viewer would interrupt the first); one helper connection per session (the helper serves one client to stay simple and safe); naming devices by instance ID on the wire (more to validate, and the engine would need the helper's device list).
**Why:** Several viewers at once (SYM-03) need monitors that come and go independently. Instance IDs can fill gaps left by removed devices, so sorting them would move a running device to another index; a stable order avoids that.
**Trade-offs:** A device removed by hand while the service runs shifts the indices of the ones after it until the next session.
**Revisit if:** The helper ever serves more than one client, or a signed driver release makes one device with several monitors usable again.

## 2026-10-25 — Every driver device in its own host process
**Chosen:** OsplayHelper sets `HostProcessSharingEnabled` = 0 under each `Root\MttVDD` device's `Device Parameters\WUDF` key (the value the INF directive `UmdfHostProcessSharing = ProcessSharingDisabled` writes) before the device starts, so every device runs in a WUDFHost process of its own.
**Alternatives:** Listing a fixed set of common modes in every settings file (a viewer with another mode still fails); restarting every device when a viewer joins (interrupts the viewers already streaming); keeping one shared process.
**Why:** In the PC → two Macs test the second Mac's monitor could not take its 3360×2100 mode. UMDF pools a driver's devices into one host process, and the driver (25.7.23) appends each monitor's modes to a global list it never clears and reports the first entries, so a device started after another offers only the earlier device's modes. Upstream PR #482 clears that list, but no signed release has it.
**Trade-offs:** Up to four WUDFHost processes instead of one, a few megabytes each. The value is undocumented outside the INF directive; Windows reads it when the device starts.
**Revisit if:** A signed driver release clears its mode list per monitor.

## 2026-10-25 — Every driver device also gets a device group of its own
**Chosen:** Besides `HostProcessSharingEnabled` = 0, OsplayHelper writes `DeviceGroupId` = `Osplay.` plus the device's instance ID under `Device Parameters\WUDF`. A device it adds gets both values after `DiInstallDevice`, which applies them from the device's next start.
**Alternatives:** Restarting a new device after writing its values (stalled about 60 s, then UMDF reported the device offline after a driver crash); installing it disabled with `CONFIGFLAG_DISABLED` (the install started it anyway); writing the values before the install (the INF overwrites the group).
**Why:** The PC → two Macs test still failed with sharing disabled: the INF puts every device in `MttVDDGroup`, and devices of one group share a WUDFHost process, so the second monitor offered only 3420×2214. With a group per device, four devices ran in four processes and each monitor offered its own mode; two MacBooks then streamed at once.
**Trade-offs:** Devices added in one Enable request start together in the INF's group and share a process until their next start (issue #30).
**Revisit if:** A signed driver release clears its mode list per monitor, or issue #30 needs devices created before any session.

## 2026-10-25 — User decision: how releases are built and how users learn about updates
**Chosen:** Pushing a version tag makes CI build the Windows installer, unsigned, and attach it to a GitHub release. The macOS DMG is built, Developer ID signed, notarized (keychain profile `mac-notary`) and stapled on the maintainer's Mac by one script, which uploads it to the same release. Both apps check the latest GitHub release once a day and offer the download; no Sparkle. The README comes in English and Turkish and the repository gets a description and topics written for search.
**Alternatives:** Signing and notarizing the Mac app in CI with repository secrets and publishing a Sparkle appcast (the original Phase 14 plan); a Windows code-signing certificate (SignPath Foundation or paid); Sparkle for automatic installs on the Mac.
**Why:** The maintainer releases from a Mac, and the Windows build needs no Windows machine when CI makes it. No signing secret has to live in CI. A plain release check behaves the same on both platforms and needs no signing key or appcast.
**Trade-offs:** Windows shows SmartScreen once ("More info → Run anyway"); Mac users install updates by hand; every release needs the maintainer's Mac for the DMG.
**Revisit if:** A code-signing certificate becomes available, or users miss automatic updates.

## 2026-10-25 — What the Windows installer does on install, upgrade and uninstall
**Chosen:** An Inno Setup installer (admin, x64 Windows only) installs the self-contained app and the release-preset native binaries (static MSVC runtime), adds the bundled driver package with `pnputil /add-driver /install`, and runs `OsplayHelper.exe --install`, which adds the first `Root\MttVDD` device and registers or repoints the service. One inbound firewall rule allows `Osplay.exe` on private networks. An upgrade only stops the service (`--stop`) before replacing files and keeps the driver devices. Uninstall force-closes Osplay, runs `--uninstall` (service, devices, settings), asks before `--remove-driver` (silent uninstalls remove it) and deletes the rule, the Run entry and the helper's logs; paired devices and settings stay. Downloads carry no version in their names (`Osplay-Setup.exe`, `Osplay.dmg`) and each has a SHA-256 file.
**Alternatives:** devcon or the driver's own installer (more binaries to bundle, and devcon caused duplicate devices during development); removing and re-adding the devices on every upgrade; a framework-dependent app that needs the .NET Desktop Runtime; versioned asset names; Inno Setup 7's 64-bit setup.
**Why:** The helper already owns the devices, so installing and removing them in it keeps one implementation and no manual driver commands. Keeping devices across upgrades keeps the virtual monitors' layout in Windows. Self-contained and static builds need nothing else on a clean PC. Fixed asset names make `releases/latest/download/...` links in the README permanent. A 32-bit setup with `{sysnative}` compiles with both Inno Setup 6 and 7.
**Trade-offs:** The installer is about 60 MB larger than a framework-dependent one. Osplay has no way to be asked to quit, so install and uninstall close it forcibly. Another app that uses the same driver loses it if the user agrees to remove it. Browsers name a second download `Osplay-Setup (1).exe`.
**Revisit if:** Osplay gets a single-instance mutex (then use AppMutex), ARM64 Windows gets a driver, or a code-signing certificate becomes available.

## 2026-10-26 — User decision: the firewall rule covers every network profile
**Chosen:** The installer's inbound rule for `Osplay.exe` uses `profile=any`, and the Windows app no longer shows a Public-network hint (the panel banner and the Settings "Network" section are gone; the network category stays in the diagnostics report). Replaces "private networks" in the 2026-10-25 installer entry and DEVPLAN's "Private profile only".
**Alternatives:** Keeping the private-only rule and the hint that suggests switching the network to Private; asking at install time.
**Why:** Testing the 0.1.0 draft, a Mac could find the PC but every connection timed out: the PC's network was Public, so the private-only rule did not apply and Windows did not ask again because a rule for the program existed. The development build had worked on the same network because the user's answer to Windows' prompt covered Public. Windows 11 marks new networks Public, so most installs would have failed the same way.
**Trade-offs:** While Osplay runs, its listener accepts connections on public networks such as café Wi-Fi; only paired devices get past the Noise handshake, so the exposure is the handshake and protocol parsing, which are fuzzed.
**Revisit if:** A security review finds the pre-pairing surface too large for public networks, or users ask for a way to restrict Osplay to private networks.

## 2026-10-26 — User decision: tablets as viewers, then USB and Wi-Fi Direct
**Chosen:** A new Phase 15 adds an iPad viewer, then an Android tablet viewer, then USB connections (Android tethering, iPad through usbmuxd), then Wi-Fi Direct for PC ↔ PC and PC ↔ Android. Tablets are viewers only and forward no touch input.
**Alternatives:** Touch input forwarded as mouse events (Sidecar and spacedesk do it); Android first; Wi-Fi Direct before USB.
**Why:** iPadOS and Android give apps no system virtual displays, so a tablet can only be a display. The iPad reuses most of the Mac viewer, so it comes first. USB through tethering costs Android almost nothing, while the iPad needs a media transport without UDP. Apple has no Wi-Fi Direct for apps, so it can only join Windows and Android.
**Trade-offs:** Without touch input a tablet is a passive display. The iPad's USB path depends on Apple Devices being installed on Windows. Wi-Fi Direct shares the Wi-Fi card's channel with the router connection.
**Revisit if:** Users ask for touch input, or Apple opens a peer-to-peer Wi-Fi API.

## 2026-10-26 — Code shared by the Mac and iPad apps lives in macos/Shared
**Chosen:** The viewer pipeline, decoder, Bonjour discovery, key store, logging and the shared tunables move to `macos/Shared/`, which XcodeGen compiles into both the macOS and the iPad app targets. Platform parts (AppKit presenter, IOKit power assertion, local display list) stay in each app.
**Alternatives:** A Swift package target or framework shared by both apps; a full copy in the iPad app.
**Why:** A separate module would need almost every type made `public` and its own test target; compiling the same sources into both apps keeps internal access, the existing tests and the code unchanged. A copy would drift.
**Trade-offs:** The boundary is a folder, not enforced by the compiler; Mac-only code could creep into `Shared` (the iPad build catches it).
**Revisit if:** The shared code grows large enough to need its own tests on iOS, or a third Apple target appears.

## 2026-10-26 — Protocol 1.2: tablet platforms and the "pm" TXT key
**Chosen:** Platforms 3 (iPadOS) and 4 (Android) are added now, for both TAB-01 and TAB-02. The minor version becomes 2, and the Bonjour record gains a `pm` key with it. A record without `pm` comes from Osplay 0.1.
**Alternatives:** iPads announcing themselves as macOS (Osplay 0.1 would accept them, but the host would show and treat an iPad as a Mac); adding Android only in TAB-02 (a second protocol change); no `pm` key (an iPad would connect to a 0.1 host and fail with a closed connection).
**Why:** Osplay 0.1 validates the platform in Hello and in the TXT record and refuses unknown values, so tablets need a newer desktop app in any case. With `pm` an iPad can tell which computers need that update before it tries.
**Trade-offs:** iPads and Android tablets work only with Osplay 0.2 or later on the computer.
**Revisit if:** Another platform is added (it takes the next value and the next minor version).

## 2026-10-27 — Android app structure
**Chosen:** A Kotlin and Jetpack Compose app under `android/` with the C++ core built by the NDK through a small JNI bridge (`osplay_jni.cpp`). Discovery uses NsdManager, decoding uses MediaCodec in low-latency mode onto a SurfaceView, and the identity key is encrypted with an Android Keystore AES key. Services are wired in one composition root (`AppDependencies`) without a DI framework, and the view model sees only interfaces.
**Alternatives:** Hilt for injection (the Kotlin rules' default); a Kotlin port of the protocol; Flutter or React Native.
**Why:** One implementation of the protocol and crypto, as on every other platform. The app has one screen state and about ten services, so a hand-written root, like the Mac app's `AppDependencies`, is enough and keeps the build small. Text crosses JNI as UTF-8 bytes, because JNI's modified UTF-8 breaks names outside the BMP.
**Trade-offs:** Native code needs the NDK and CMake 3.31 in CI. The view model cannot be unit tested past the identity without the native library on the JVM.
**Revisit if:** The app grows several screens with their own state, or the JVM tests need the core.

## 2026-10-27 — iPad over USB: a usbmuxd stream link started from the iPad
**Chosen:** User decision: a cable session starts on the iPad. Its home screen has a "USB cable" row; tapping it makes the iPad listen on loopback port 41847, and a sharing Mac or PC on the cable connects through usbmuxd within seconds. Control frames and media datagrams share that stream as records (PROTOCOL.md "Stream links"). Neither side reconnects by itself after a disconnect. Android over USB stays IP tethering, which only Windows supports.
**Alternatives:** The computer connecting by itself whenever Osplay is open on an attached iPad; the computer listing "Apple device on USB" for its user to pick; negotiating the framing in Hello; the usbmuxd client in each platform app instead of the core.
**Why:** Only the computer can open a connection over the cable, and it cannot learn the iPad's name or whether Osplay waits before connecting. Starting on the iPad keeps the choice where it is on Wi-Fi, with the tablet's user, and tries that fail while the iPad is not waiting cost nothing visible. The connection itself says it is a stream link, so nothing needs negotiating. One usbmuxd client in the core serves macOS (its Unix socket) and Windows (the Apple Mobile Device Service on 127.0.0.1:27015).
**Trade-offs:** A sharing computer tries every attached iPad (and iPhone) every 2 s. TCP over the cable turns congestion into delay, bounded by dropping media beyond 1 MiB queued. A PC needs Apple Devices or iTunes installed. A Mac reaches an Android phone over the cable only through the phone's Wi-Fi hotspot.
**Revisit if:** Users expect plugging in to be enough, or a usbmuxd change refuses connections to app ports.

## 2026-10-27 — Without a router, the PC opens its own network
**Chosen:** User decision: Wi-Fi Direct in legacy mode. The PC becomes the group owner of a WPA2 network opened from the panel, and the other device joins it as an ordinary Wi-Fi network; discovery, pairing and sessions run over it unchanged. The name and password are generated once and kept, and the panel shows a standard Wi-Fi QR code. The shell gets the WinRT projections by targeting `net10.0-windows10.0.19041.0`, and QRCoder (MIT) draws the code. On Android, Osplay binds its sockets to such a Wi-Fi network while mobile data is the default route.
**Alternatives:** Real Wi-Fi Direct P2P between Windows and Android (WifiP2pManager) with discovery over its advertisement; both; Windows' Mobile hotspot (needs an internet connection to share).
**Why:** Every platform joins an ordinary network, Macs and iPads included, and nothing above the link changes. P2P would reach only Windows and Android, show Windows' pairing dialog on every connection and needs its own discovery; no documented Windows ↔ Android setup was found.
**Trade-offs:** The joining device has no internet while it is on the PC's network. The PC's Wi-Fi card must support Wi-Fi Direct, and Mobile hotspot stops it. Macs and iPads can join but not open such a network.
**Revisit if:** Users need their internet while connected, or Apple opens a peer-to-peer Wi-Fi API.

## 2026-10-28 — User decision: the PC's own network is Windows' Mobile hotspot
**Chosen:** Osplay opens the PC's network with Windows' Mobile hotspot (`NetworkOperatorTetheringManager`) under Osplay's name and password, saving the user's own hotspot name, password and idle timeout and putting them back when the network closes. It reads the hotspot's state every two seconds.
**Alternatives:** Wi-Fi Direct legacy mode (the 2026-10-27 design); keeping it and sending keep-alive traffic to joined devices; using both, the hotspot first.
**Why:** On the RTX 3080 PC with a Galaxy S23, Windows ended every client of the Wi-Fi Direct network exactly two minutes after it joined ("Wireless security stopped"); the phone still showed itself joined but nothing passed, so discovery and sessions failed after two idle minutes. Pinging the phone every five seconds did not prevent it. Microsoft treats the same report as a platform issue (Windows-classic-samples issue #82). On Mobile hotspot the same phone, with the same pings, stayed reachable for 4.5 minutes, and Osplay streamed over it at 60 fps for three minutes across the two-minute mark; it also opened with the PC off its router.
**Trade-offs:** The hotspot's settings are Windows-wide; if Osplay is killed while the network is open, the hotspot keeps Osplay's name until the user changes it. A PC that is online shares its internet with joined devices. The per-session configuration that would avoid changing the user's settings needs Windows 11 24H2's SDK.
**Revisit if:** Osplay moves to the 10.0.26100 SDK (use the per-session configuration), or Mobile hotspot is unavailable on PCs where Wi-Fi Direct works.

## 2026-10-29 — Android on the USB cable through Android Open Accessory
**Chosen:** A sharing Mac switches an Android device on the cable into AOA mode and runs the stream link over its bulk endpoints; Android's "Open Osplay?" starts the session (user decision). The computer side uses each platform's USB API (IOUSBHost and IOKit's device interface on the Mac), the AOA requests and the link stay in the core; the Android side reads the accessory's file descriptor in the core.
**Alternatives:** USB tethering (TAB-03, reaches only a PC from a phone); ADB forwarding (needs developer options); libusb (an LGPL dependency, and on Windows it needs a driver anyway); a menu entry on the computer instead of switching automatically.
**Why:** AOA needs nothing on the device beyond the app and works on every Android 12+ phone and tablet with a Mac. Measured on a Galaxy S23: the device opens without seizing while macOS's ACM driver holds two interfaces; Android's accessory driver drops zero-length packets and does not return a blocked read when the cable goes, so the app interrupts its read with SIGURG; adb holds the device exclusively, so switching uses IOKit's device interface, whose control requests need no open.
**Trade-offs:** While the Mac shares, any Android device plugged in leaves its normal USB mode (file transfer) until it is unplugged. macOS asks once per accessory identity. Windows blocks both steps today (its MTP driver holds the device; no driver binds the accessory), so the PC is not covered yet.
**Revisit if:** The PC experiment shows a driver-free way on Windows, or Android changes its accessory driver.

## 2026-10-28 — Android browses with its own mDNS query next to NsdManager
**Chosen:** The Android app runs NsdManager and `MulticastDiscovery` (a PTR query for `_osplay._tcp.local` from port 5353 on the Wi-Fi network, answers read from the same socket) together; `CombinedDiscovery` lists a computer while either sees it.
**Alternatives:** NsdManager only; running the own query only when NsdManager finds nothing after a delay; asking the PC to listen on a fixed port the app connects to directly.
**Why:** On the PC's Wi-Fi Direct network, Android 16's NsdManager (Galaxy S23) logged its queries as sent, yet none reached the PC in four live windows, while the same query sent from the phone's shell did and Windows answered it at once. Running both needs no timing guess and costs one small query every ten seconds.
**Trade-offs:** A second browser on Wi-Fi, and the `CHANGE_WIFI_MULTICAST_STATE` permission (granted at install). A computer that leaves is dropped after about 30 s of silence or its goodbye packet.
**Revisit if:** NsdManager is shown to reach the PC on the Mobile hotspot network, which would make the second browser unnecessary.

## 2026-10-30 — User decision: Android on the USB cable on Windows through UsbDk and a self-signed WinUSB binding
**Chosen:** The PC sends the AOA switch through UsbDk (Red Hat's signed USB filter driver, Apache-2.0, installed with Osplay), only to devices Windows already knows as MTP, PTP or ADB devices. The accessory interface (`USB\VID_18D1&PID_2D00`, the same on every Android device) is bound to Windows' WinUSB by a driver package the installer signs with a per-machine self-signed certificate whose private key is discarded after signing (the method Zadig uses), and the engine reads it through the WinUSB API. A device with USB debugging on (`18D1:2D01`) is not supported on the cable: Osplay detects it and asks the user to turn USB debugging off or use Wi-Fi.
**Alternatives:** No cable on Windows (Wi-Fi and the PC's own network only); an attestation-signed INF (needs an EV certificate, and does not solve the switch); asking users to run Zadig; replacing the phone's MTP driver (breaks file transfer); libusb (LGPL, rejected on 2026-10-28).
**Why:** Tested on the RTX 3080 PC with a Galaxy S23 and USB debugging off: without drivers Windows cannot send the switch (Samsung's composite driver, the modem and MTP hold the device; no WinUSB interface). UsbDk sent it (AOA 2), the device came back as 18D1:2D00 with no driver, and once WinUSB was bound to that ID (done with Zadig, which signs the same way on this Windows 11) interface 0 opened and read. The 2026-10-28 note that self-signed catalogs fail on Windows 11 did not hold here. With USB debugging on, the accessory comes back as 18D1:2D01 and Windows binds MTP to its accessory interface through the compatible ID `USB\MS_COMP_MTP`; Zadig did not list it and the inbox `winusb.inf` refuses it. Wi-Fi-only tablets, the main target, have no USB tethering, so the cable needs AOA.
**Trade-offs:** UsbDk's last release is from 2020 and it is a kernel filter on every USB device; it opens the switched device briefly, so only phone-like devices are touched. The installer adds a root certificate per machine (no reusable key). Developer-mode devices fall back to Wi-Fi.
**Revisit if:** UsbDk stops loading on a Windows release, a policy blocks the root certificate, or a signed driver package becomes affordable.

## 2026-10-30 — User decision: count only unanswered accessory switches
**Chosen:** While sharing, a device is switched to the accessory at most `kAccessorySwitchAttempts` / `accessorySwitchAttempts` (3) times without an answer, counted per serial number (and port on the Mac). Once Osplay on the device opens the accessory and the session's viewer introduces itself, that device's count goes back to zero, on the PC and the Mac alike. On the PC, a device that shows an ADB interface in its normal mode (USB debugging on) is not switched at all; the panel warns instead.
**Alternatives:** A fixed limit per watch, as built first (a phone plugged in a fourth time while sharing was never switched again until sharing restarted); no limit (an ignored "Open Osplay?" prompt comes back every 10 s); resetting on unplug (on Windows a switch also removes the device, so an unplug cannot be told from a switch).
**Why:** The limit exists only to stop the prompt loop when nobody answers; a session that opened proves somebody did. Found on the PC; the Mac had the same limit. Not switching a device with USB debugging on keeps adb working and avoids a prompt for an accessory Windows would give to MTP anyway.
**Trade-offs:** A device without a serial number is counted by port (PC: Windows' instance ID), so moving it to another port starts a new count. The Mac part is checked by CI and a Mac test only.
**Revisit if:** A device keeps asking after the user said no, or a device appears whose serial differs between its normal and its accessory mode.

## 2026-10-30 — Sign the Android accessory driver with PowerShell at install time
**Chosen:** `AccessoryDriver.ps1`, run elevated by the installer, makes the catalog with `New-FileCatalog -CatalogVersion 2`, signs it with a certificate from `New-SelfSignedCertificate` (non-exportable key in the machine store), adds the public certificate to the machine's Root and TrustedPublisher stores, deletes the private key and runs `pnputil /add-driver /install`. Upgrades remove the earlier package and certificate first. UsbDk is installed from its bundled MSI only when absent, and removed on uninstall only when Osplay installed it (`HKLM\Software\Osplay\InstalledUsbDk`).
**Alternatives:** The same steps in C++ inside OsplayHelper (`CryptCAT*` and `SignerSignEx`, as libwdi does); shipping a fixed catalog signed with one certificate (its private key would have to exist somewhere, and a leak would let anyone sign drivers trusted on every Osplay PC); removing UsbDk on every uninstall.
**Why:** Probed on the developer PC (Windows 11 26200): the PowerShell catalog without OS attributes was accepted by `pnputil` silently, and after Zadig's package was deleted Windows installed this one on the S23's accessory by itself. The PowerShell route is about 100 lines with no new native code, and every cmdlet ships with Windows 10 and 11. UsbDk is shared with other apps (SPICE, QEMU), so another app's copy must survive Osplay's uninstall.
**Trade-offs:** PowerShell must be allowed to run (Constrained Language Mode or an AppLocker rule blocking it makes the step fail with a message; Wi-Fi still works). A certificate per machine sits in Trusted Root until uninstall, with no private key anywhere.
**Revisit if:** A Windows release rejects the catalog, a policy blocks PowerShell on users' PCs, or the helper gains a reason to do driver work itself.

## 2026-10-31 — User decision: distribute the Android APK from the repository until Google Play
**Chosen:** The release-signed APK is committed to `android/release/` (0.1.1 first), with a `.sha256`, and attached to GitHub releases from the next release on. The release build uses R8 (minify and resource shrinking), which took the APK from 48 MB to 4.5 MB.
**Alternatives:** Only GitHub release assets (no binary in git history); committing the unshrunk 48 MB APK (near GitHub's 50 MB warning).
**Why:** The user wants a download in the repository before the Play listing exists. Without R8 most of the APK was unused library code (material icons).
**Trade-offs:** Every committed APK stays in git history (about 4.5 MB each). R8 can break code reached by name: the JNI callbacks are kept by `proguard-rules.pro`; AGP 8.13's R8 warns that it cannot read Kotlin 2.3 metadata, which matters only for kotlin-reflect, not used here. The user opened the 0.1.1 APK and it worked; a full Wi-Fi and cable pass is not recorded.
**Revisit if:** The app is published on Google Play, or the repository grows uncomfortably from APKs.

## 2026-11-01 — User decision: three TV phases, hosts first
**Chosen:** DEVPLAN Phase 16 in three parts: TV-01 makes the Mac and PC hosts ready for TV viewers (decoder limits, unknown size, scale, 4K60, a simulated TV in the developer tools), TV-02 an Apple TV app, TV-03 Android TV in the existing Android app.
**Alternatives:** One phase per TV with the host work inside the first; Android TV before Apple TV.
**Why:** The user has no Apple TV and never will, and the 4K Android TV is not at hand, so neither TV can be tested now. The host work is shared by both TVs and testable from a Mac viewer posing as a TV. Apple TV is verified in the tvOS simulator only and ships as an experimental TestFlight build.
**Trade-offs:** Apple TV latency, hardware decoding and HDMI 4K are never measured by the maintainer; they surface only through TestFlight users.
**Revisit if:** An Apple TV becomes available for testing.

## 2026-11-01 — Hosts honour the viewer's decoder limits
**Chosen:** The core passes the viewer's Capabilities to the host with its monitors (a new `osplay_capabilities*` in `on_viewer_monitors`); Mac and PC fit each stream inside both the host's stream-size setting and the viewer's max_width × max_height, and cap its frame rate at max_refresh_hz. The virtual display keeps the viewer monitor's resolution and refresh rate; on the PC it no longer takes the stream's rate.
**Alternatives:** The core clamping StreamConfig itself (the host's encoder and capture would disagree with it); lowering the virtual display's refresh rate with the stream's (the driver's mode list may not have 30 Hz).
**Why:** Until now the host ignored the limits every viewer already sends. TV chips often decode H.264 4K only at 30 Hz, so a 4K60 stream would fail there.
**Trade-offs:** Capabilities hold one size and one rate, so a decoder that does 1080p60 or 4K30 must pick one of the two.
**Revisit if:** The protocol gains per-size decoder limits or a second codec.

## 2026-11-01 — User decision: the PC sets each virtual monitor's scale to the viewer's
**Chosen:** After creating its virtual monitors, and before capture starts, the Windows host sets each one's display scale to the Windows step closest to the viewer monitor's `scale_percent` (a Retina Mac or a 4K TV at 200%), through `DisplayConfigGetDeviceInfo`/`DisplayConfigSetDeviceInfo` with the undocumented request types -3 and -4 that Settings › Display uses (layout as in the Unlicense windows-DPI-scaling-sample). A refusal leaves the scale Windows chose and the session continues.
**Alternatives:** Writing `PerMonitorSettings\…\DpiValue` in the registry before the monitor appears (also undocumented, needs the monitor's ID in advance); leaving the scale to Windows and the user.
**Why:** The Mac host already starts each virtual display at the viewer's scale. On the PC, Windows picked a scale from the driver's fixed EDID, and the same driver device serves different viewers, so a remembered scale was right for one viewer and wrong for the next; a 4K TV would open at an unreadable 100%.
**Trade-offs:** An undocumented API can change in a Windows update; the code checks the structure sizes and the reported range and falls back to Windows' choice. A scale the user changes by hand is replaced at the next session.
**Revisit if:** Windows documents a per-monitor scale API, or the requests stop working on a Windows release.

## 2026-11-01 — A viewer monitor of unknown size gets a size from its pixels
**Chosen:** A monitor that sends 0 mm gets, on a Mac host, the size its pixels have at 96 dpi × scale_percent / 100.
**Alternatives:** Assuming a typical TV size (a 55-inch panel); refusing the monitor.
**Why:** `CGVirtualDisplay` needs a size and the Mac host refused 0 mm, so PC → Mac failed for Windows monitors without a size in their EDID; tvOS gives no size at all. The starting resolution follows scale_percent, so the assumed size changes nothing a user sees.
**Trade-offs:** macOS shows a made-up diagonal for such displays.
**Revisit if:** macOS starts deriving behaviour from the size that users notice.

## 2026-11-11 — User decision: Android TV before Apple TV, on Android 12 and later
**Chosen:** Phase 16's Android TV part comes second (TV-02) and Apple TV last (TV-03). Android TV support goes into the existing Android app and keeps its minimum, Android 12 (minSdk 31). TV-01's acceptance is run on the user's Vestel Android TV (Android 14) instead of with the simulated TV.
**Alternatives:** Apple TV first (simulator only); lowering the minimum for TVs on Android 9–11; closing TV-01 with the simulated TV first.
**Why:** The user now has an Android TV at hand and will never have an Apple TV, so Android TV is the part that can be verified on hardware, and it verifies the host work too. Most TVs sold since Android TV 12 (late 2022) run 12 or later.
**Trade-offs:** TVs that stayed on Android 9–11 cannot install Osplay.
**Revisit if:** Users ask for older TVs.

## 2026-11-20 — Encoders reference one frame
**Chosen:** The Mac (`kVTCompressionPropertyKey_ReferenceBufferCount`) and PC (`CODECAPI_AVEncVideoMaxNumRefFrame`) encoders reference one frame.
**Alternatives:** Rewriting the SPS on the viewer to claim a smaller decoder buffer (invalid while the stream may reference 12 frames); viewer-side flushing.
**Why:** VideoToolbox's default stream declared 12 reference frames and a 12-frame decoder buffer. The Arçelik TV's MediaTek decoder held that many frames before showing one: half a second of lag, and on a still screen the last frames (with the cursor) never appeared. Screen content gains little from more references, and every encoder honours the setting or ignores it harmlessly.
**Trade-offs:** Slightly larger P-frames for content that would reuse older frames. On the Mac the setting goes only to an encoder with low-latency rate control outside a virtual machine: CI's virtual encoder accepted it and then dropped half the frames, so VMs keep VideoToolbox's default.
**Revisit if:** Bitrate at equal quality drops noticeably with more references on some encoder, or a real Mac's encoder drops frames with it.

## 2026-11-20 — Android builds for 32-bit ARM too
**Chosen:** The APK carries `armeabi-v7a` next to `arm64-v8a` and `x86_64`.
**Alternatives:** 64-bit only, as before.
**Why:** The user's Android TV (MediaTek MT5867) runs a 32-bit system, as many TV chips do; the app did not install there.
**Trade-offs:** About 2.6 MB more per APK.
**Revisit if:** Google Play requires splitting by ABI (an app bundle does that by itself).

## 2026-11-20 — Sound is Opus in the core, trimmed libopus vendored
**Chosen:** The core encodes and decodes sound with libopus 1.5.2, vendored in `core/third_party/opus` with only the float codec (no DNN/DRED/OSCE models, no hand-written SIMD), built by CMake (Windows, Android, tests) and SwiftPM (Apple apps).
**Alternatives:** Platform codecs (AAC through AudioToolbox, Media Foundation and MediaCodec); uncompressed PCM; libopus with its machine-learning parts; Opus from each platform's package manager.
**Why:** One implementation on every host and viewer, like the rest of the wire protocol. Opus has built-in loss concealment and 2.5–10 ms frames, where AAC's frames and encoder delay are longer and differ per platform. PCM (1.5 Mbit/s stereo) would cost Wi-Fi airtime the video needs. The ML parts add 17 MB of model data for gains (DRED, deep PLC) that need more delay than a display can spend; the generic C code encodes a 10 ms stereo frame in a fraction of a millisecond.
**Trade-offs:** About 2 MB more source in the repository and a BSD notice every app must ship (THIRD_PARTY.md). Updates are manual.
**Revisit if:** Deep packet loss concealment becomes cheap enough for 10 ms frames, or a platform needs SIMD to keep up.

## 2026-11-20 — Audio is CELT-only 10 ms frames without retransmission
**Chosen:** Hosts send stereo 48 kHz Opus in restricted low-delay mode (CELT only), 10 ms frames at 128 kbps. Packets are never retransmitted; a lost one is concealed by the decoder. "Plays audio" is a Capabilities flag sent only to peers of protocol 1.3 or later.
**Alternatives:** Opus' audio mode (SILK/hybrid with in-band FEC, 6.5 ms look-ahead); 20 ms frames; NACK-based retransmission like video; sending each frame twice.
**Why:** Desktop sound is mostly music and video, which CELT carries well at this bitrate, with 2.5 ms of look-ahead. A retransmitted frame arrives after its turn to play unless the reserve grows by an RTT, and the jitter buffer already holds 40 ms. In-band FEC works only in SILK modes. Older peers refuse unknown Capabilities flags, so the flag has to follow the peer's minor version.
**Trade-offs:** A burst of loss is heard as a short fade instead of being recovered. CELT's concealment is weaker on speech than SILK's.
**Revisit if:** Field reports show audible gaps on Wi-Fi (then: redundancy of the previous frame, or retransmission with a larger reserve).

## 2026-11-20 — The viewer's audio device pulls from the core's jitter buffer
**Chosen:** The viewer's platform reads PCM from the core (`osplay_session_read_audio`) on its audio device's own thread. The jitter buffer behind it starts at a 40 ms reserve, grows by 20 ms when the reserve runs dry (to 200 ms), lowers it every 10 s towards the least the network needed, and holds it against clock drift by resampling up to 0.2 % (Catmull-Rom, exact while the reserve is within 8 ms of its target).
**Alternatives:** The core pushing decoded PCM to a callback on the I/O thread, with each platform keeping its own ring buffer and drift handling; a fixed reserve; dropping or repeating whole frames for drift.
**Why:** Only the device knows when it needs samples, so a pull keeps the buffer on the device's clock and puts drift handling in one tested place instead of four platforms. Network jitter differs widely between Ethernet, Wi-Fi and Wi-Fi with AWDL, so the reserve adapts instead of being sized for the worst case. Dropping whole frames for drift clicks; 0.2 % of pitch is inaudible and corrects 2 ms per second.
**Trade-offs:** The device thread takes a mutex shared with the I/O thread (held for microseconds). The adaptive reserve can grow after a single stall and takes 10 s to shrink.
**Revisit if:** A platform's audio thread shows priority-inversion glitches, or users notice audio running behind the picture.

## 2026-11-20 — The Mac host taps the whole mix and mutes it while tapped
**Chosen:** A global stereo Core Audio process tap (`CATapDescription(stereoGlobalTapButExcludeProcesses: [])`, `muteBehavior = .mutedWhenTapped`) read through a private aggregate device on the default output device, rebuilt when the default output changes. The System Audio Recording permission is read and requested through TCC's `TCCAccessPreflight`/`TCCAccessRequest` (dlsym), offered as optional in onboarding and asked again when the user turns sound on for a display.
**Alternatives:** ScreenCaptureKit audio (keeps playing on the Mac, tied to a display capture); a Core Audio HAL plug-in as a real output device (installer, admin rights); asking for the permission only by starting a capture.
**Why:** The user wants the sound on the display instead of the Mac; only the tap's muted mode does that without a driver. macOS has no public call that reads or asks for the AudioCapture permission without capturing, and a denied tap delivers silence instead of an error, so the app could not tell the user why the TV stays silent. The app already depends on private API for virtual displays.
**Trade-offs:** TCC's functions are private and may change; then the status reads unknown and the first capture shows the prompt. Every app's sound goes to the display, including notifications.
**Revisit if:** Apple adds a public AudioCapture authorization API, or users ask to keep some apps on the Mac.

## 2026-11-23 — The viewer's sound reserve starts at 30 ms; the PC's device buffer is 10 ms
**Chosen:** User decision after the first Mac → PC listening test (reserve 50 ms, 60 ms capture to device, about 90–100 ms to the ear): the jitter buffer's least reserve drops from 40 to 30 ms, and the WASAPI buffer from 20 to 10 ms. The reserve still grows by 20 ms after it runs dry.
**Alternatives:** A 20 ms reserve; only the smaller device buffer; a "low latency / smooth sound" setting.
**Why:** The reserve was half of the delay. At 20 ms only one 10 ms frame is left as slack, so a single reordered or 10 ms late packet is concealed every time, and concealment does not grow the reserve (core tests showed it). 30 ms keeps one frame of jitter without concealment.
**Trade-offs:** On Wi-Fi the reserve runs dry once or twice more before it settles; each time is a short audible gap.
**Revisit if:** Listening tests on Wi-Fi show more gaps than before, or users still hear the sound behind the picture.

## 2026-11-23 — Apple viewers play sound through an AVAudioEngine source node
**Chosen:** Mac, iPad and Apple TV share one output: an `AVAudioSourceNode` whose render block reads interleaved PCM from the core (`readAudio`) and splits it into the node's channel buffers, connected to the engine's main mixer on the default output. The engine is restarted after a configuration change; iPad and Apple TV set the `.playback` category with a 5 ms preferred buffer and restart after an interruption ends.
**Alternatives:** An `AVAudioPlayerNode` fed with scheduled buffers; a raw AudioUnit (RemoteIO / HAL output) with its own render callback.
**Why:** A pull keeps the jitter buffer on the device's clock, like the PC's WASAPI thread, so drift handling stays in the core. Scheduling player buffers would push from another thread and add a queue. A source node is a render callback with AVAudioEngine handling device and format changes, and the same code builds for macOS, iOS and tvOS.
**Trade-offs:** The main mixer may add a buffer of its own; the render block takes the core's audio mutex (held for microseconds).
**Revisit if:** Measured latency on Apple viewers is clearly above the PC's, or the render thread shows glitches.

## 2026-11-23 — Android plays sound in the JNI layer through AAudio
**Chosen:** The JNI bridge owns an `AudioPlayer`: an AAudio output stream (shared mode, low-latency performance mode, float, 48 kHz, two bursts of buffer) whose data callback calls `osplay_session_read_audio`. A lost output is reopened by the player's own thread, since AAudio forbids closing a stream inside its error callback. Kotlin only gets the sound's figures with the stats.
**Alternatives:** `AudioTrack` written from a Kotlin thread; Oboe (Google's C++ wrapper over AAudio/OpenSL ES); exclusive sharing mode.
**Why:** A data callback pulls on the device's clock like the PC and Apple outputs, so drift stays in the core, and keeping the sound in C++ avoids JNI calls and garbage collection on the audio path. The app's minSdk is 31, so AAudio is always there and Oboe's OpenSL ES fallback buys nothing for a new dependency. Exclusive mode fails or steals the device from other apps on many phones and TVs.
**Trade-offs:** No audio focus: other apps' music keeps playing alongside. Bluetooth outputs add their own latency, which the overlay does not show.
**Revisit if:** Users hear other apps over the host's sound, or a device's AAudio low-latency path glitches.

## 2026-11-23 — A viewer mutes the host's sound by playing silence, not by stopping it
**Chosen:** User decision: every viewer has a live mute in its viewing controls and a setting "Play the other computer's sound". The live mute keeps reading the sound from the core and writes silence to the output; the setting decides whether the viewer announces sound (capabilities flag), so with it off the host offers no sound button. Changing the setting applies from the next connection.
**Alternatives:** A protocol message asking the host to stop sending; closing the output while muted; a setting only, or a mute only.
**Why:** Reading on keeps the jitter buffer drained and on the device's clock, so unmuting is instant and the reserve does not jump; a new message would need protocol 1.4 for something the viewer can do alone. The host keeps the sound off its own speakers while a display has it, which is what the host's button means; the display's mute only quiets that display.
**Trade-offs:** A muted viewer still receives about 130 kbit/s of sound. The host is not told about the mute, so its own speakers stay silent until its button is pressed.
**Revisit if:** Users expect the display's mute to bring the sound back to the host.

## 2026-11-23 — The sharing Mac's volume applies to the sound it sends
**Chosen:** User decision: like a TV over HDMI, both the sharing computer's volume and the display's own volume change what the display plays. The Mac reads the default output's mute and volume (`kAudioDevicePropertyVolumeDecibels`, else the virtual main volume scalar), follows changes with property listeners, and scales the tapped samples before they are encoded. An output without a volume control sends the sound unchanged.
**Alternatives:** Only the display's volume; sending the volume as a protocol message for the viewer to apply.
**Why:** The process tap captures the mix before the device's volume, so without this the volume keys did nothing to the display. Scaling before encoding needs no protocol change and works with every viewer.
**Trade-offs:** At very low volumes the encoder spends its bits on a quiet signal; a volume step is applied at once, without a ramp.
**Revisit if:** Volume changes click audibly, or users want the two volumes independent.

## 2026-11-24 — The PC sends its sound through WASAPI loopback with its speakers muted
**Chosen:** User decision after the experiment (OsplayAudioTest on the user's PC): WASAPI loopback of the default speakers, with the endpoint muted while a display has the sound. Loopback keeps the full level while muted and follows the endpoint's volume, so the volume keys work on the display without extra code. The mute key would unmute the speakers; an `IAudioEndpointVolumeCallback` catches changes that are not Osplay's (an event-context GUID marks Osplay's own), mutes the speakers again and toggles the display's sound. The user's own mute is restored on stop; a marker file lets the next start unmute speakers left muted by a crash.
**Alternatives:** A virtual audio driver set as the default device; process loopback (Windows 10 2004+) without muting; loopback with the sound on both the PC and the display.
**Why:** No driver to sign, install and remove, and it matches the Mac's process tap with mutedWhenTapped. Process loopback cannot silence the speakers either.
**Trade-offs:** A mute-key press can let a moment of sound out of the speakers before they are muted again. Windows' volume mixer still shows the speakers muted while sending. A crash leaves the speakers muted until Osplay starts again.
**Revisit if:** Users notice the moment of sound on the mute key, or loopback misses sound on some drivers (exclusive-mode apps are not in the loopback mix).

## 2026-11-23 — The menu and the tray panel open by themselves after the first launch
**Chosen:** User decision: after installing, people did not notice Osplay had started. The Mac menu bar window and the Windows tray panel open once by themselves at the first launch (on the Mac after the permissions window closes, which would otherwise take focus and close the menu), and whenever Osplay is opened again while it runs (Windows already did this; the Mac now does it through `applicationShouldHandleReopen`). SwiftUI's `MenuBarExtra` has no call to open its window, so the Mac clicks its own status item's button (`NSStatusBarButton.performClick`), retrying until the icon exists.
**Alternatives:** Opening only at the first launch; at every launch except at login; a notification pointing at the icon; replacing `MenuBarExtra` with an own `NSStatusItem` and panel.
**Why:** A window next to the icon shows where the app lives and that it runs, without asking anything. A login launch must stay quiet, and telling it apart is unreliable with `SMAppService`, so only the first launch and explicit reopens qualify. Clicking the status item keeps SwiftUI's window and behaviour instead of rebuilding the menu.
**Trade-offs:** Finding the status item's button relies on AppKit's view hierarchy; if a macOS release changes it, the menu just does not open by itself (a log line says so). Existing users see the menu or panel once after updating.
**Revisit if:** A macOS release breaks the status item lookup, or SwiftUI adds a way to open a `MenuBarExtra`.

## 2026-11-26 — The Mac app stays on GitHub; iPad and Apple TV go to the App Store
**Chosen:** User decision: only the iPad and Apple TV apps (one App Store record, `com.akinalpfdn.osplay.ipad`) are submitted to the App Store. The Mac app stays a notarized DMG on GitHub with both roles. The store apps link to the Mac and Windows downloads (a QR code on Apple TV, which cannot open links).
**Alternatives:** A sandboxed, display-only Mac App Store build next to the GitHub one; the full Mac app in the store.
**Why:** Extending a Mac needs virtual displays, which macOS offers only through the private `CGVirtualDisplay` class, and the sound permission check uses private TCC functions; App Review rejects private API (guideline 2.5.1). Store apps must be sandboxed, which very likely blocks the usbmuxd socket the iPad cable uses. A display-only Mac build would split the Mac app in two and raise "why can't it extend" questions.
**Trade-offs:** Mac users find Osplay only through GitHub and the README.
**Revisit if:** macOS gains a public virtual display API, or users ask for a store Mac app that only acts as a display.

## 2026-12-05 — "Sharp text, more space": scaled HiDPI on the Mac's virtual displays
**Chosen:** User decision: a fourth resolution choice per viewer. The display looks like three quarters of the remote monitor (1440×810 on 1080p, 1920×1080 on 1440p), the window server renders it at twice that, and capture scales it down to the monitor, as macOS does for scaled modes on a real monitor. The virtual display's colour profile is left as it is.
**Alternatives:** Keeping the user's resolution from System Settings across reconnects; setting sRGB chromaticities on the virtual display, as a tester's report suggested.
**Why:** On a 1080p or 1440p viewer, one point per pixel gives thin, soft text (macOS has no subpixel smoothing) and the crisp 2× mode leaves too little space. The ¾ mode was already offered but every connection reset it. A hardware test measured the virtual display's default colours as identical to sRGB (primaries, white and 50 % grey), so the colour change would have changed nothing.
**Trade-offs:** 2.25 times the pixels to render and capture; the stream itself stays at the monitor's size, so the bitrate does not change.
**Revisit if:** Users want any System Settings resolution to persist, or a colour shift is measured on real hardware.

## 2026-12-12 — Windows host: a GPU choice for the virtual displays, not an encoder choice (issue #64)
**Chosen:** User decision: diagnostics for every encoder start (capture GPU, each encoder with the step and HRESULT at which it refused, the PC's GPUs with or without an H.264 encoder, and a hint), and a "Virtual display GPU" setting (Automatic by default, which keeps the driver's default) that sets the Virtual Display Driver's GPU friendly name. While another session streams, new monitors keep that session's GPU, since the helper takes one GPU for every device.
**Alternatives:** Letting the user pick the encoder; switching the GPU automatically when no encoder accepts the capture.
**Why:** Capture runs on the GPU the virtual display is attached to, and an encoder only accepts a device of its own GPU, so picking an encoder of another GPU cannot work; the GPU that renders the displays is what decides. Every encoder is already tried. Switching automatically could break setups that work today, and on a PC with an integrated and a discrete GPU the cause is not yet measured (the reporter's diagnostics will show it).
**Trade-offs:** The user has to find and choose the setting; the driver matching the name against the adapter description is not yet verified on a two-GPU PC.
**Revisit if:** Diagnostics show the driver ignores the name, or reports show the same failure often enough to pick a GPU with an encoder automatically.

## 2026-12-30 — Viewer keeps its other connections until the host answers
**Chosen:** User decision: fix the race before 0.4.0. The viewer still dials every address at once (issue #68), but keeps every connection that comes up until the host's first bytes arrive. If the connection it used closes before then, it moves to another one (or waits for one still being dialled, up to the connect timeout) and sends its Hello there again. The fix is in the viewer only.
**Alternatives:** Changing the host to accept connections until a viewer speaks; dialling one address at a time as before #68.
**Why:** A host accepts one connection per session and then closes its listener. Measured on macOS: two connections to the same listener both come up at the client, the listener takes one, and closing it resets the other. A viewer whose two addresses answer at nearly the same time could use the one the host did not take, and the connection failed. Released hosts (0.3.0) cannot change, so only the viewer can fix the race for them. Dialling in turn would bring back #68's timeouts.
**Trade-offs:** While the host has not answered, IPv6 addresses are still dialled after their delay, so a slow host can get one extra connection, which its listener resets. Windows' reset of a queued connection is inferred, not measured.
**Revisit if:** A host ever has to accept more than one connection per session.
## 2026-12-30 — Windows viewer: the host's cursor drawn onto the kept picture (issue #56)
**Chosen:** User decision: the Windows viewer draws the cursor packets a Windows host sends with Direct2D over the picture, the way the stats overlay is drawn. While a cursor is known the picture is kept, so a moving cursor is drawn again without a new frame on a still screen; while video plays the next frame draws it (the host sends a position before encoding its frame, so a separate present would take that frame's refresh), decided by the portable `cursor_redraw`.
**Alternatives:** A small transparent window above each viewer window, moved to the cursor position; compositing the cursor into the video on the Windows host, as screen-sharing apps do.
**Why:** Desktop Duplication never puts the cursor into the frames, so the host sends it apart (DEVPLAN: lower latency, no re-encode on movement). The Mac, iPad and Android viewers drew it, the Windows viewer did not, so the pointer was missing only from PC to PC. Drawing into the same swap chain keeps one presentation path; a second window brings stacking, hiding and DPI problems and may lag a frame. Compositing on the host would make every movement on a still screen cost an encoded frame and tie the cursor to the video's delay.
**Trade-offs:** One extra copy of the picture on the GPU per frame while a cursor is known, and one present per cursor movement on a still screen.
**Revisit if:** The extra copy shows up in measurements on weak GPUs, or a moving cursor stutters while the screen is still.

---

## 2026-12-30 — Host keeps early cursors and repeats the last cursor position (issue #56)
**Chosen:** The core host keeps the newest cursor shape and position per stream, also when the capture reports them before the streams are configured, and sends both with every keyframe. After a position is really sent, the host sends it again at 50, 200 and 700 ms unless a newer one replaces it. Viewer cores pass a repeated position to the app only once. Viewers keep drawing the old shape until a position names the new one, and draw a late shape at once when the position already names it. Supersedes the trade-off "a cursor that does not move is not recovered until it does" in the 2026-10-18 entry on lost cursor shapes.
**Alternatives:** Retransmitting positions with NACKs; repeating the position periodically for the whole session; keeping the early cursor in the Windows host engine instead of the core.
**Why:** A lost last position (the cursor hidden, or come to rest) left a ghost cursor on every viewer until the mouse moved, and a shape reported before the streams existed was dropped. The repeats follow the frame tail repeats already in the core and the wire format is unchanged. Keeping the cursor in the core fixes it for every host that sends a separate cursor.
**Trade-offs:** Three extra position datagrams after each movement stops. Older viewers see the repeats as identical positions. A position lost together with all three repeats still waits for the next keyframe or movement.
**Revisit if:** Wi-Fi tests show ghost cursors despite the repeats, or a viewer platform redraws visibly on identical positions.
