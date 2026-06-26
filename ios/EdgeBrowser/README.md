# EdgeBrowser (iOS)

A working, WebKit-based iOS web browser styled after Microsoft Edge's look and
core workflows. This is **not** a port of Edge's actual engine — Apple
requires every iOS browser to render with WebKit, so Edge's real Chromium/Blink
engine cannot run on iOS at all, even Edge's own App Store build uses WebKit
under the hood. This project reimplements the *experience* (tabs, address bar,
favorites, history, downloads, reading mode, dark mode, private browsing) on
top of `WKWebView`.

## What's implemented

- **Tabs** — multiple regular tabs plus isolated InPrivate (private) tabs,
  each private tab backed by its own non-persistent `WKWebsiteDataStore` so
  cookies/cache never touch disk and are discarded when the tab closes.
  Grid-based tab switcher with page snapshots.
- **Address bar** — combined search/URL bar; typed text that looks like a
  URL navigates directly, anything else is sent to the selected search engine
  (Bing, Google, DuckDuckGo, or Yahoo).
- **Favorites & History** — bookmark toggle from the address bar, dedicated
  list screens, history grouped by day, swipe-to-delete, clear-all actions.
- **Downloads** — native `WKDownload` handling with a downloads list,
  per-item progress, and files saved into the app's Documents/Downloads
  folder.
- **Reading mode** — lightweight heuristic content extraction (no
  third-party Readability dependency) with a distraction-free reader view
  that follows the system/app appearance setting.
- **Dark mode** — explicit Light/Dark/System appearance setting, applied via
  `preferredColorScheme`.
- **Tracking prevention** — Basic/Strict levels modeled after Edge's, backed
  by compiled `WKContentRuleList` blocklists that match third-party tracker
  *resource* requests (not first-party site domains), so site functionality
  keeps working while cross-site trackers are blocked.
- **Desktop/mobile site toggle**, pull-to-refresh, find-on-page (native
  `UIFindInteraction`), share sheet, popup blocking, long-press link context
  menu, and a "Clear Browsing Data" action in Settings.

## Explicitly out of scope

Per the agreed scope ("core browser, Edge-styled"), the following real Edge
features were intentionally **not** attempted, since they depend on
infrastructure (cloud sync accounts, AI backends, extension runtimes,
enterprise device management) far beyond a single local app:

- Collections, vertical tabs, Sidebar apps
- Cross-device sync / Microsoft account sign-in
- Copilot / AI features
- Browser extensions
- Enterprise policies / Internet Explorer mode

## Important: unverified build

This code was written in a Linux container with **no Swift, Xcode, or
`xcodebuild` toolchain available**, so nothing in this project has been
compiled or run in this session. Every file was hand-written and reviewed
manually (including a generated-from-scratch `project.pbxproj`, validated by
script for structural consistency — matched braces/parens and full
object-ID cross-referencing). You should expect to fix at least minor
compiler errors the first time you build this in Xcode.

## Requirements

- macOS with Xcode 15 or later
- iOS 16.0+ deployment target (set in the project)

## Building

1. Open `ios/EdgeBrowser/EdgeBrowser.xcodeproj` in Xcode.
2. Select the `EdgeBrowser` target, go to **Signing & Capabilities**, and set
   your own Development Team (required for code signing).
3. Choose an iPhone simulator (or a connected device) as the run destination.
4. Build & Run (`Cmd+R`).

## Project layout

```
EdgeBrowser/
  EdgeBrowserApp.swift        App entry point
  Models/                     Tab, bookmark, history, download, settings models
  Services/                   Persistence, tracking prevention, downloads, reader extraction
  WebView/                    WKWebView controller + SwiftUI bridging
  Views/                      All SwiftUI screens (address bar, toolbar, tab switcher, settings, etc.)
  Assets.xcassets/            App icon slot + accent color
```
