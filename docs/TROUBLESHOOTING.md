# Troubleshooting

> Status: outline. Entries are added as the features they cover land.

## Windows: SmartScreen warns about the installer

Osplay's Windows installer is not code-signed, so SmartScreen shows "Windows protected your PC".
Choose **More info → Run anyway** only if you downloaded the installer from the official GitHub
Releases page. To check the download, compare its hash with `Osplay-Setup.exe.sha256` on the same
release:

```powershell
(Get-FileHash .\Osplay-Setup.exe -Algorithm SHA256).Hash.ToLower()
```

## Content from streaming services appears black

DRM-protected video is blocked from screen capture by both macOS and Windows. This cannot be
worked around.

## macOS: sharing stops with "Screen Recording permission was turned off"

ScreenCaptureKit stops every capture when Screen Recording is revoked, and macOS 15 and later
may ask again for permission periodically. Turn Osplay back on in **System Settings → Privacy &
Security → Screen Recording** and connect again. Development builds signed ad hoc get a new
signature on every build, which macOS treats as a new app; see "Code signing for local
development" in `BUILDING.md`.

## macOS development: encoders take minutes to start

If the app or its tests run from a build folder inside `~/Documents`, `~/Desktop` or
`~/Downloads`, each `VTCompressionSessionCreate` can block for minutes while macOS issues a
sandbox extension for the app bundle to the encoder service (seen on macOS 26). Build into a
folder outside those locations, for example Xcode's default DerivedData
(`~/Library/Developer/Xcode/DerivedData`), by leaving out `-derivedDataPath`.

## Playing a debug stream dump

The debug menu's host media test writes raw H.264 Annex B files (`.h264`) to `~/Movies/Osplay`.
QuickTime Player cannot open raw H.264; use IINA, VLC or `ffplay`.

## Measuring end-to-end latency

The statistics show capture-to-delivery latency, which leaves out decoding and the display. The
whole path is measured with a camera:

1. On the host, open two windows of a millisecond clock that redraws every frame (any browser
   stopwatch with milliseconds): one on the host's own physical screen, one on the shared display.
   Both read the host's clock.
2. Put the host's physical screen and the viewer's screen side by side so one photo shows both
   clocks.
3. Take 20 or more photos (burst mode, 1/250 s shutter or faster). Latency is the host's physical
   screen value minus the viewer's value.
4. Report the median and the worst value, with the network (wired gigabit or 5 GHz Wi-Fi).

DEVPLAN targets: median under 40 ms on wired gigabit, under 60 ms on 5 GHz Wi-Fi.

## Windows viewer: the hide/show shortcut does nothing

Another program registered the same global shortcut first; Osplay says so when the connection
starts. Choose another shortcut in Settings › General (it applies from the next connection), or close
the other program.

## Windows: "Sharing this PC's screen" shows a problem

Sharing needs the OsplayHelper service and the Virtual Display Driver. Settings › Advanced shows
which one is missing; start "OsplayHelper" in Services, or reinstall Osplay, which installs both
again and keeps the paired devices. Logs are in `%LOCALAPPDATA%\Osplay\logs`.

## Windows: sharing ends with "No hardware video encoder is available"

On a PC with two GPUs (for example a processor's integrated graphics and an older graphics card),
Windows may attach Osplay's virtual displays to the GPU without a hardware H.264 encoder. Capture
runs on that GPU, no encoder accepts it, and the session ends.

1. In **Settings › Advanced**, set **Virtual display GPU** to a GPU without "(no H.264 encoder)"
   next to it. It applies to the next connection; while another computer views this PC, new
   displays stay on that session's GPU.
2. **Copy diagnostics** shows each capture's GPU, every encoder tried and why it refused, and which
   GPUs have an encoder.

The second GPU can stay on for its own monitors.

## macOS: a Windows viewer cannot connect

macOS asks once whether Osplay may use the local network. If it was denied, enable Osplay in System
Settings › Privacy & Security › Local Network. With the macOS firewall on, also allow incoming
connections for Osplay.

## The other computer does not appear in the device list

Both computers must be on the same network and subnet (guest Wi-Fi networks often isolate devices).
On the Mac, Osplay needs Local Network access (System Settings › Privacy & Security › Local
Network); without it the list stays empty, or the menu says Bonjour is not allowed. On Windows the
installer allows Osplay through Windows Defender Firewall on every network profile, Public included.
A development build runs from another folder, so Windows asks once instead: allow it for the network
type you are on. `OsplayViewerTest.exe --browse` shows what the PC sees.

If the PC appears but the other computer cannot connect to it ("timed out"), the firewall drops the
connection: check that Windows Defender Firewall › Inbound Rules has an enabled "Osplay" rule, and
run the installer again to restore it.

## An iPad on the USB cable does not connect

On the iPad, tap **Computer on the USB cable** in Osplay; the computer connects only while the iPad
waits there, and only while it shares (**Extend this Mac** / **Extend this PC**). The iPad must trust
the computer: unlock it when plugging in and answer "Trust This Computer". A PC reaches the iPad
through the Apple Mobile Device Service, which the Apple Devices app (Microsoft Store) or iTunes
installs; without it the PC never sees the iPad. A cable that only charges carries no data: Finder
(Mac) or Apple Devices (PC) shows the iPad when the cable works.

## Android on the USB cable does not connect

A Mac or PC that shares (**Extend this Mac** / **Extend this PC**) switches an Android device on
the cable into Osplay's accessory mode; Android then asks "Open Osplay?". Answer OK (tick "Always"
to skip the question).

- The first time, macOS asks "Allow accessory to connect?" for the device in Osplay's mode; allow
  it. Android gives up on the switch after 10 s, so the Mac switches it again once allowed.
- After a disconnect the device stays in Osplay's mode and nothing reconnects; tap **Computer on
  the USB cable** on Android. When the computer's sharing was turned off and on meanwhile, the same.
- A cable that only charges carries no data.
- **PC: "USB debugging is on…"** A device with USB debugging on cannot use the cable to a PC. Turn
  it off in Developer options and plug the cable in again, or connect over Wi-Fi.
- **PC: nothing happens when plugged in.** The PC switches only devices Windows shows as a phone
  for files or photos (MTP or PTP). Pick "File transfer" in Android's USB notification. After the
  first install, Windows must restart once before the cable works (the installer says so on its
  last page). UsbDk must be installed (Settings › Apps › Installed apps › "UsbDk Runtime Libraries"); run the Osplay
  installer again if it is not.
- **PC: "Open Osplay?" appears but nothing connects.** Device Manager › Universal Serial Bus
  devices must show "Osplay Android USB" while the device is in Osplay's mode. If it shows with a
  warning, or under Other devices, run the installer again and read
  `%ProgramData%\Osplay\logs\accessory-driver.log`. A policy that blocks adding certificates to the
  machine's Root store prevents this driver.

## An Android TV stays black after connecting

The session runs (the stats overlay counts frames) but the picture stays black. If `adb logcat`
shows `MI_VIDEO_Start Failed` or `ERROR(0x80001000)` from `OMX.MS.AVC.Decoder`, the TV's video
driver is stuck, typically after the app was force-stopped while decoding (an `adb install` over a
running session). Restart the TV fully (Settings › Device Preferences › About › Restart, or
`adb reboot`); standby is not enough. Osplay retries with a simpler decoder setup meanwhile, and
every new connection starts with the low-latency one again.

## No router: the PC's own network

Panel › **No router? Open this PC's network** opens a Wi-Fi network the other device joins with the
password shown, or by pointing a phone's or tablet's camera at the code. Then use Osplay as usual.

- The network is Windows' Mobile hotspot under Osplay's name. A hotspot you opened yourself is
  turned off and opened again with Osplay's name; your own name, password and power-saving setting
  come back when you close the network or quit Osplay.
- "Windows is turning Mobile hotspot on or off": try again in a moment.
- "Windows cannot open Mobile hotspot on this PC's Wi-Fi card": the card, its driver or a policy
  does not allow a hotspot. Settings › Network & internet › Mobile hotspot says which.
- "Windows could not open the network": the Osplay log (Settings › Advanced › Logs) has Windows'
  reason; Settings › Network & internet › Mobile hotspot shows it too.
- Android says the network has no internet (the PC is offline): choose to stay connected. Osplay
  sends its traffic over the Wi-Fi network even while mobile data stays on.
- If the PC is online, joined devices reach the internet through it.

## A paired computer is refused

The other side revoked it ("refused this Mac" / "refused this PC"). On that side, remove the device
from Paired devices; the next connection asks for a pairing code again.

## Swap roles does nothing or fails

- "older Osplay without role swap": update both computers; the swap needs protocol 1.1 on both.
- "cannot extend itself right now": the other computer lacks what hosting needs — Screen Recording on
  a Mac, the OsplayHelper service and the Virtual Display Driver on Windows (Settings › Advanced
  there says which).
- "did not appear after the swap": the new host could not advertise (Local Network permission on the
  Mac). Pick it under Nearby computers once it shows up.
- The shortcut is ignored: another program owns it; the menu says so. Use the "Swap roles" button or
  record another shortcut in Settings.

## The viewer keeps "waiting for … to come back"

After sleep or a network drop the viewer reconnects when the host advertises itself again. If it
does not: check that the host is awake and still in its sharing role, and that both are on the same
network (Local Network permission on the Mac, a Private network on Windows). Choosing the computer
under Nearby computers, or another role, ends the wait. Copy diagnostics (Settings › Advanced) for a
bug report.

## A Mac on Wi-Fi drops frames on an otherwise quiet network

macOS uses AWDL (Apple Wireless Direct Link) for AirDrop, Sidecar, Universal Control and AirPlay
to a Mac. To listen for nearby devices it moves the Mac's Wi-Fi to other channels several times a
second, and packets sent meanwhile arrive late or are lost. Osplay marks its traffic as interactive
video, which gives it Wi-Fi priority; if the overlay still shows loss or keyframe requests with a
Mac on Wi-Fi, turn AWDL off for the session on each Mac involved:

```bash
sudo ifconfig awdl0 down
```

AirDrop, Sidecar and Universal Control stop working until `sudo ifconfig awdl0 up` or a restart.
Measured on 2026-10-25 (Mac → Mac over Wi-Fi, two 1080p streams): with AWDL on, frames were
resent and dropped every few seconds; with it off, none were.

