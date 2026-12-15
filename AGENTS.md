# AGENTS.md — ~/.hammerspoon

## What this is

This directory is the configuration for [Hammerspoon](https://www.hammerspoon.org/), a macOS automation tool that bridges the operating system and Lua. Hammerspoon runs as a menu-bar app and exposes macOS functionality (windows, apps, hotkeys, the pasteboard, AppleScript, shell commands, timers, etc.) through Lua APIs under the global `hs` namespace — e.g. `hs.application`, `hs.hotkey`, `hs.eventtap`, `hs.osascript`.

On launch (and on every reload), Hammerspoon executes `init.lua` in this directory. That single file is the entire configuration: everything it defines — hotkeys, helper functions, watchers — is live for as long as Hammerspoon runs. There is no build step; edit the file and reload.

Hammerspoon also supports **Spoons** — prepackaged, distributable plugins (directories named `*.spoon/` containing an `init.lua` with a documented API) that you load with `hs.loadSpoon("Name")`. See the [Spoons introduction](https://www.hammerspoon.org/go/#spoonsintro). This config currently uses no Spoons; everything is hand-written in `init.lua`.

## Purpose of init.lua

The config is built around a **Hyper key**: Karabiner-Elements maps a physical key (right option) to `F18`, and `init.lua` turns `F18` into a modal modifier (`hs.hotkey.modal`). Holding Hyper and pressing another key fires a binding. Because some BLE keyboards (e.g. the Lofree Flow84) report Apple's own vendor/product IDs and Karabiner passes their events through unremapped, `init.lua` also treats a **raw right-option press** as Hyper via a `flagsChanged` eventtap; every hyper binding is therefore registered both with and without the `alt` flag (see `hyperBind`) — always use `hyperBind`, not `hyper:bind`, when adding bindings. The file provides:

1. **App toggles** — `toggleApp(name)` focuses an app, or hides it if it's already frontmost. `toggleViaOpen(name)` is a variant that cold-launches via `open` for apps that misbehave with `launchOrFocus` (e.g. unsigned apps like Scarlet).
2. **Quick-note capture** — helpers that grab the frontmost browser tab's URL/title (`currentPage`, via AppleScript against Safari/Chrome/Arc/Brave/Edge) or the current text selection, and append them as a timestamped line to a note named "Quick Notes" in Apple Notes (`quickNote`, direct AppleScript; creates the note if it doesn't exist). Hyper+`d` triggers the macOS system Quick Note shortcut (Fn+Q).
3. **Utility bindings** — paste-as-keystrokes (defeats paste-blocking fields), open the home folder, reload the config, open this config in an editor.

## Current keybindings

All bindings are Hyper (F18) + key unless marked Shift.

### App toggles (numbers)

| Key | App |
|-----|-----|
| `1` | Google Chrome |
| `2` | Notion Calendar |
| `3` | Notion |
| `4` | Obsidian |
| `5` | Apple Notes |
| `6` | Spotify |
| `7` | Messages |
| `8` | FaceTime |
| `9` | Ghostty |
| `k` | KVoice |
| `s` | Slack |
| `;` | Scarlet (via `toggleViaOpen`) |
| `m` | Hermes Agent |
| `v` | Visual Studio Code |
| `,` | Claude |
| `.` | ChatGPT |

### Other

| Key | Action |
|-----|--------|
| `/` | Open a new Finder window in Downloads |
| `q` | Save current browser page (title + URL) to Quick Notes |
| `Shift+q` | Save current text selection (+ page URL) to Quick Notes |
| `d` | Trigger the macOS system Quick Note (sends Fn+Q) |
| `Shift+v` | Type out clipboard contents as keystrokes |
| `r` | Reload Hammerspoon config |
| `Shift+f` | Open home folder in Finder |
| `Shift+r` | Open init.lua in VS Code |

## Conventions for editing

- Add app toggles to the `hyperKeys` table (number/symbol keys need `["x"] =` syntax); the loop below it binds them. Shift-layer bindings go in `hyperShiftKeys`.
- App names passed to `toggleApp` must match the app's exact name as macOS reports it (e.g. `"FaceTime"`, `"Notion Calendar"`).
- After editing, reload with Hyper+`r` (or the Hammerspoon menu-bar "Reload Config"). A successful load shows the "Hammerspoon loaded" alert; syntax errors surface in the Hammerspoon Console (menu bar → Console).
- Timing hacks (`hs.timer.doAfter` around clipboard reads, app relaunches) are deliberate — don't "simplify" them away.
