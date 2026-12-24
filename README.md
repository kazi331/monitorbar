# MonitorBar
A small native macOS menu-bar popover for external monitor hardware brightness.
SwiftUI + AppKit, Swift Package (macOS 26+, Xcode 26+), Apple Silicon. No App Store sandbox.

## 1. Build the DDC helper
This app uses the MIT-licensed m1ddc command-line tool, not a simulated brightness overlay.
https://github.com/waydabber/m1ddc

In Terminal:
```
git clone https://github.com/waydabber/m1ddc.git
cd m1ddc
make
./m1ddc display list
./m1ddc display 1 get luminance
./m1ddc display 1 max luminance
```
Choose the correct display number before testing a write:
```
./m1ddc display 1 set luminance 50
```
DDC/CI must be enabled in the monitor's own OSD. Not every monitor, dock, adapter or port supports DDC. m1ddc supports Apple Silicon and certain connection paths; see upstream documentation. If the command fails, this app cannot make that connection support DDC.

## 2. Run in Xcode
Open Package.swift in Xcode, select the MonitorBar executable scheme and Run.
For Xcode launch, set M1DDC_PATH in Product > Scheme > Edit Scheme > Run > Arguments > Environment Variables to the absolute path of the built m1ddc binary. Alternatively install the binary at /usr/local/bin/m1ddc or /opt/homebrew/bin/m1ddc. GUI apps do not inherit your shell PATH.

Click the sun icon in the menu bar. The popover lists displays reported by m1ddc, with a slider for each readable DDC luminance control. Displays are rescanned each time the popover opens. Quit exits the app. Slider writes are debounced and serialized. Reopen the popover after plugging/unplugging displays; display indices are session-dependent. Avoid changing connections while dragging.

## 3. Make a standalone .app
From the MonitorBar directory:
```
M1DDC_PATH=/absolute/path/to/m1ddc ./build-app.sh
open Build/MonitorBar.app
```

## 4. To build dmg
```
hdiutil create -volname MonitorBar -srcfolder Build/MonitorBar.app \
  -ov -format UDZO Build/MonitorBar.dmg
  ```
This bundles the helper and ad-hoc signs the app. If M1DDC_PATH is omitted, the app searches the two standard locations above. Move the app to Applications if desired. Keep the upstream MIT license with any redistributed helper. For personal local use only; distribution/notarization is not configured.

## Limitations
External DDC displays only; no built-in display, Apple-specific brightness, software dimming, keyboard hotkeys or automatic launch. This uses m1ddc's private macOS hardware interfaces, which may change across OS releases. The helper is not included; build it from upstream. No permissions or kernel extensions are requested by this app. The code has not been compiled or tested on macOS in this environment. If a display is listed but brightness is unavailable, verify the get/max commands in Terminal. The app reads brightness on opening; it does not continuously poll external changes.
