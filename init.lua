-------------------------------------------------------------------
-- Browser helpers
-------------------------------------------------------------------

-------------------------------------------------------------------
-- App toggle: focus if not front, hide if already front
-------------------------------------------------------------------
local function toggleApp(name)
  return function()
    local app = hs.application.get(name)
    if app and app:isFrontmost() then app:hide()
    else hs.application.launchOrFocus(name) end
  end
end

-- Like toggleApp, but cold-launches via `open` (for unsigned apps like Scarlet)
local function toggleViaOpen(name)
  return function()
    local front = hs.application.frontmostApplication()
    if front and front:name() == name and #front:visibleWindows() > 0 then
      front:hide()
      return
    end
    -- find the real main process (the one with a bundle ID and windows)
    local target
    for _, a in ipairs({ hs.application.find(name) }) do
      if a.isFrontmost and a:bundleID() then target = a; break end
    end
    if target and target:isHidden() then
      target:unhide(); target:activate()
    elseif target and #target:allWindows() == 0 then
      target:kill()
      hs.timer.doAfter(0.6, function() hs.execute("open -a '" .. name .. "'") end)
    else
      hs.execute("open -a '" .. name .. "'")
    end
  end
end

local function currentPage()
  local app = hs.application.frontmostApplication():name()
  local script
  if app == "Safari" then
    script = [[tell application "Safari" to return (URL of front document) & "|" & (name of front document)]]
  elseif app == "Google Chrome" or app == "Arc" or app == "Brave Browser" or app == "Microsoft Edge" then
    script = 'tell application "' .. app .. '" to return (URL of active tab of front window) & "|" & (title of active tab of front window)'
  else
    return nil
  end
  local ok, result = hs.osascript.applescript(script)
  if not ok then return nil end
  return result:match("^(.-)|(.*)$")
end

-- Appends a timestamped line to the "Quick Notes" note, creating it if needed
local function quickNote(text)
  local stamp = os.date("%m/%d/%y %I:%M%p"):lower():gsub("^0", ""):gsub("/0", "/"):gsub(" 0", " ")
  local entry = stamp .. ": " .. text:gsub("%s+", " ")
  local html = entry:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
  local escaped = html:gsub("\\", "\\\\"):gsub('"', '\\"')
  local ok = hs.osascript.applescript([[
    tell application "Notes"
      if not (exists note "Quick Notes") then
        make new note with properties {body:"<h1>Quick Notes</h1>"}
      end if
      set target to note "Quick Notes"
      set body of target to (body of target) & "<div>]] .. escaped .. [[</div>"
    end tell
  ]])
  if not ok then hs.alert.show("Quick note failed") end
end

local function saveCurrentPage()
  local url, title = currentPage()
  if url then
    quickNote(title .. " — " .. url)
    hs.alert.show("Saved to Quick Note")
  else
    hs.alert.show("No browser URL found")
  end
end


-------------------------------------------------------------------
-- Hyper (F18 from Karabiner)
-------------------------------------------------------------------
local hyper = hs.hotkey.modal.new({}, nil)
-- Voice harness (~/Local/Projects/andarvis): Hyper + Right Shift toggles voice mode.
-- Must come before any hyper bindings so they can cancel the chord.
require("voiceharness").attachHyper(hyper)
hs.hotkey.bind({}, "F18", function() hyper:enter() end, function() hyper:exit() end)

-- Some BLE keyboards (e.g. Lofree Flow84) report Apple's own vendor/product IDs,
-- which Karabiner passes through unmodified — its right_option→F18 remap never
-- fires. Treat a raw right-option press as Hyper too. Global to avoid GC.
rightOptTap = hs.eventtap.new({hs.eventtap.event.types.flagsChanged}, function(e)
  if e:getKeyCode() == hs.keycodes.map.rightalt then
    if e:getFlags().alt then hyper:enter() else hyper:exit() end
  end
  return false
end)
rightOptTap:start()

-- Keys pressed while right-option-as-Hyper is held carry the alt flag,
-- so every hyper binding is registered with and without alt.
local function hyperBind(mods, key, fn)
  hyper:bind(mods, key, fn)
  local withAlt = {"alt"}
  for _, m in ipairs(mods) do table.insert(withAlt, m) end
  hyper:bind(withAlt, key, fn)
end

-- Triggers the macOS system Quick Note shortcut (Fn+Q)
local function openQuickNote()
  hs.eventtap.keyStroke({"fn"}, "q")
end

local hyperKeys = {
  ["1"] = toggleApp("Google Chrome"),
  ["2"] = toggleApp("Notion Calendar"),
  ["3"] = toggleApp("Notion"),
  ["4"] = toggleApp("Obsidian"),
  ["5"] = toggleApp("Notes"),
  ["6"] = toggleApp("Spotify"),
  ["7"] = toggleApp("Messages"),
  ["8"] = toggleApp("FaceTime"),
  ["9"] = toggleApp("Ghostty"),
  k = toggleApp("KVoice"),
  s = toggleApp("Slack"),
  [";"] = toggleViaOpen("Scarlet"),
  m = toggleApp("Hermes"),
  v = toggleApp("Visual Studio Code"),
  [","] = toggleApp("Claude"),
  ["."] = toggleApp("ChatGPT"),
  ["/"] = function()
    hs.osascript.applescript([[
      tell application "Finder"
        make new Finder window to folder "Downloads" of home
        activate
      end tell
    ]])
  end,

  q = saveCurrentPage,
  d = openQuickNote,                -- "d" for nothing, it's just ergonomic
  r = hs.reload,
}

for key, fn in pairs(hyperKeys) do
  hyperBind({}, key, fn)
end


local home = os.getenv("HOME")
local function openFolder(sub)
  return function() hs.open(home .. "/" .. sub) end
end

local hyperShiftKeys = {
  f = function() hs.open(home) end,  -- home folder
  -- add your own: s = openFolder("code/startup"),
}

for key, fn in pairs(hyperShiftKeys) do
  hyperBind({"shift"}, key, fn)
end

local function clean(s)
  return (s or ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
end

local function saveSelection()
  local prev = hs.pasteboard.getContents()
  hs.eventtap.keyStroke({"cmd"}, "c")
  hs.timer.doAfter(0.15, function()
    local sel = hs.pasteboard.getContents()
    local url = currentPage()
    local line = '"' .. (clean(sel) or "") .. '"' .. (url and (" — " .. url) or "")
    quickNote(line)
    if prev then hs.pasteboard.setContents(prev) end
    hs.alert.show("Clipped")
  end)
end
hyperBind({"shift"}, "q", saveSelection)

hyperBind({"shift"}, "v", function()
  hs.eventtap.keyStrokes(hs.pasteboard.getContents() or "")
end)

hyperBind({"shift"}, "r", function()
  hs.execute("open -a 'Visual Studio Code' ~/.hammerspoon/init.lua")
end)

hs.alert.show("Hammerspoon loaded")