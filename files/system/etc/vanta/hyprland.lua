-- VantaOS desktop. One thing at a time: every window gets its own full-size view and the
-- sidebar switches between them. Side by side only happens on request (Super+S / Super+T).

local settings = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/vanta/"

-- Live mode (vanta-dev on): commands come from the source folders named in this file.
local dev = io.open(settings .. "dev")
if dev then
    local system = dev:read("l")
    dev:close()
    if system then
        local bin = system .. "/files/system/usr/bin"
        local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
        if path:sub(1, #bin + 1) ~= bin .. ":" then hl.env("PATH", bin .. ":" .. path) end
    end
end

-- Screen zoom chosen in the sidebar, one "output scale" pair per line (see vanta-zoom).
hl.monitor({output = "", mode = "preferred", position = "auto", scale = 1})
local zoom = io.open(settings .. "scale.conf")
if zoom then
    for line in zoom:lines() do
        local output, scale = line:match("^([%w%-_%.]+)%s+([%d%.]+)$")
        if output and tonumber(scale) then hl.monitor({output = output, mode = "preferred", position = "auto", scale = tonumber(scale)}) end
    end
    zoom:close()
end

hl.config({
    general = { gaps_in = 0, gaps_out = 0, border_size = 0, layout = "master" },
    -- First window on the left, every later one on the right, wherever the mouse is.
    master = { mfact = 0.5, new_status = "slave", new_on_top = false, orientation = "left", drop_at_cursor = false },
    decoration = { rounding = 0, blur = {enabled = false}, shadow = {enabled = false} },
    animations = {enabled = false},
    -- The pointer stays where the hand left it when the view changes.
    cursor = {no_warps = true},
    -- Any zoom value is allowed, not only those giving whole logical pixels.
    debug = {disable_scale_checks = true},
    misc = {disable_hyprland_logo = true, disable_splash_rendering = true, force_default_wallpaper = 0, background_color = "rgb(0b0b0e)"},
    -- follow_mouse 2: scrolling works under the pointer, typing only moves on click.
    binds = {allow_pin_fullscreen = true},
    input = {kb_layout = "fr", kb_options = "ctrl:nocaps", follow_mouse = 2, touchpad = {tap_to_click = true, natural_scroll = false, disable_while_typing = true}},
})

-- Dialogs and floating video stay above the current view.
hl.window_rule({name="vanta-own-view", match={class="negative:.*(xfce-polkit|xdg-desktop-portal|impl.portal).*",initial_title="negative:^(Open File|Save File|Ouvrir|Enregistrer.*|Sign in.*|Picture.in.[Pp]icture|Incrustation vidéo|Image dans l.image)$",float=false}, workspace="emptynm"})
hl.window_rule({name="vanta-chrome", match={class="^(google-chrome|google-chrome-stable)$", initial_title=".*Google Chrome.*"}, tile=true, fullscreen_state="0 2", focus_on_activate=true})
hl.window_rule({name="vanta-video", match={initial_title="^(Picture.in.[Pp]icture|Incrustation vidéo|Image dans l.image)$"}, float=true, pin=true, size="480 270", move="monitor_w-500 monitor_h-290"})
hl.window_rule({name="vanta-dialogs",match={initial_title="^(Open File|Save File|Ouvrir|Enregistrer.*|Sign in.*)$"},float=true,center=true,size="900 620"})

-- The bar gives every window that floats by itself a frame and a card (welcome() in place.rs).
hl.window_rule({name="vanta-chooser", match={class="^(xdg-desktop-portal.*|org.freedesktop.impl.portal.*)$"}, float=true, center=true, size="900 620"})
hl.window_rule({name="vanta-password", match={class="^(.*[Xx]fce-polkit.*)$"}, float=true, center=true, stay_focused=true, pin=true})
-- Where Windows programs draw the icons that no bar has taken: an empty strip, never shown.
hl.window_rule({name="vanta-wine-tray", match={class="^explorer.exe$", title="^$"}, float=true, no_focus=true, workspace="special:tray silent"})
-- The empty window of Chrome that waits for the next page (extension/worker.js of Vanta): never seen.
hl.window_rule({name="vanta-spare", match={class="^google-chrome", initial_title="^Vanta spare"}, workspace="special:spare silent", no_initial_focus=true})
-- A page taken out of its Chrome window does not always get the client state from the rule.
hl.on("window.open", function(w)
    if w.class:match("^google%-chrome") and not w.floating and w.fullscreen_client ~= 2 then
        hl.dispatch(hl.dsp.window.fullscreen_state({internal = 0, client = 2, action = "set", window = "address:" .. w.address}))
    end
end)
hl.window_rule({name="vanta-bar-page", match={tag="low"}, suppress_event="maximize"})
-- A page of the bar that asks for the full screen (a video, a game) gets it inside its own place: it is told that it is full
-- screen and keeps its size. Hyprland refuses pinned windows unless allow_pin_fullscreen, and would then give the whole screen.
hl.on("window.fullscreen", function(w)
    if not w or not w.fullscreen or w.fullscreen == 0 then return end
    local low = false
    for _, t in ipairs(w.tags or {}) do low = low or t:match("^low") ~= nil end
    if not low then return end
    local at = "address:" .. w.address
    hl.dispatch(hl.dsp.window.fullscreen_state({internal = 0, client = w.fullscreen >= 2 and 2 or 0, action = "set", window = at}))
    if not w.pinned then hl.dispatch(hl.dsp.window.pin({action = "enable", window = at})) end
end)
-- The room of the bar, given by the bar itself (give_room() in place.rs). A reserved area would change every page at each step
-- while the edge of the bar is pulled, hidden ones included: they redraw for nothing, and what is pulled lags. Here only the
-- view on the screen changes; the others get their room when they are shown.
local room = {width = 0, monitor = "", views = {}}
local function give(view)
    if not view or view.special then return end
    local left = view.monitor and view.monitor.name == room.monitor and room.width or 0
    if (room.views[view.id] or 0) == left then return end
    room.views[view.id] = left
    hl.workspace_rule({workspace = tostring(view.id), gaps_out = {left = left, top = 0, right = 0, bottom = 0}})
end
function vanta_room(width, monitor)
    room.width, room.monitor = width, monitor
    for _, m in ipairs(hl.get_monitors()) do give(m.active_workspace) end
end
hl.on("workspace.created", give)
hl.on("workspace.active", give)
-- Closing the last window of a view returns to the previous one instead of an empty screen.
hl.on("window.destroy", function(gone)
    -- (a page of the bar was in no view)
    for _, t in ipairs(gone and gone.tags or {}) do if t:match("^low") then return end end
    local view = hl.get_active_workspace()
    if not view or view.special then return end
    local previous
    -- A pinned window (the page at the bottom of the bar) is in every view: it fills none.
    for _, w in ipairs(hl.get_windows()) do if w.mapped and not w.pinned and w.workspace and w.workspace.id == view.id then return end end
    for _, w in ipairs(hl.get_windows()) do
        if w.mapped and not w.pinned and w.workspace and not w.workspace.special and (not previous or w.focus_history_id < previous.focus_history_id) then previous = w end
    end
    if previous then hl.dispatch(hl.dsp.focus({window = "address:" .. previous.address})) end
end)

local function exec(key,command,opts) hl.bind(key,hl.dsp.exec_cmd(command),opts) end
hl.on("hyprland.start",function() hl.exec_cmd("vanta-session-start") end)
-- Shortcuts. A description makes the shortcut appear in the help page (Super+F1).
-- Actions of the sidebar go to it directly, without starting a command.
local function bar(key,action,description,opts)
    opts = opts or {}; opts.description = description
    hl.bind(key,hl.dsp.global("vanta:"..action),opts)
end
local function app(key,command,description) exec(key,command,{description=description}) end

-- Open and close
-- The Windows key alone, or with Space or D.
bar("SUPER + Super_L","super",nil,{release=true})
-- Held: the numbers of the rows are shown.
bar("Super_L","hold",nil,{non_consuming=true,ignore_mods=true})
bar("SUPER + Space","open","Open")
bar("SUPER + D","open")
app("SUPER + Return","vanta-foot","Terminal")
app("SUPER + E","pcmanfm","Files")
bar("SUPER + L","address","Edit the address")
bar("SUPER + V","clipboard","Clipboard")
bar("SUPER + A","notes","Notifications")
app("SUPER + Q","vanta-close","Close")
exec("ALT + F4","vanta-close")
bar("SUPER + Z","undo","Undo a close")
app("SUPER + Escape","vanta-lock","Lock")

-- The open pages are a vertical list: up and down follow it, numbers go straight to a row.
bar("SUPER + Up","previous","Next tab",{repeating=true})
bar("SUPER + Down","next","Next tab",{repeating=true})
-- Key positions of the digit row, so that Shift is not needed on AZERTY.
for n = 1,9 do bar("SUPER + code:"..(9+n),"row"..n,"Go to tab") end
for n = 1,9 do bar("SUPER + SHIFT + code:"..(9+n),"place"..n,"Move the tab there") end
-- The pages from the one last seen, one further at each Tab while Alt (or the Windows key) is held; back with Shift. It opens when the key is let go.
bar("SUPER + Tab","tab","Last pages, one further each time")
bar("ALT + Tab","tab")
bar("SUPER + SHIFT + Tab","tabback")
bar("ALT + SHIFT + Tab","tabback")
bar("Alt_L","alt",nil,{non_consuming=true,ignore_mods=true})
bar("SUPER + SHIFT + Up","up","Move the tab",{repeating=true})
bar("SUPER + SHIFT + Down","down","Move the tab",{repeating=true})

bar("SUPER + CTRL + Up","spaceprevious","Next space")
bar("SUPER + CTRL + Down","spacenext","Next space")

-- Side by side: left and right. One above the other: the same keys go up and down.
local function side(across,along)
    return function()
        local now, stacked = hl.get_active_window(), false
        for _,w in ipairs(now and hl.get_windows({workspace=now.workspace}) or {}) do
            if w.address ~= now.address and not w.floating and (w.at.y >= now.at.y+now.size.y or now.at.y >= w.at.y+w.size.y) and w.at.x < now.at.x+now.size.x and now.at.x < w.at.x+w.size.x then stacked = true end
        end
        hl.dispatch(hl.dsp.focus({direction=across}))
        local after = hl.get_active_window()
        if stacked and now and after and after.address == now.address then hl.dispatch(hl.dsp.focus({direction=along})) end
    end
end
bar("SUPER + S","split","Side by side")
bar("SUPER + R","turn","Turn them: side by side, or one above the other")
bar("SUPER + T","pane","New page on the right")
hl.bind("SUPER + Left",side("l","u"),{description="Other side"})
hl.bind("SUPER + Right",side("r","d"),{description="Other side"})
bar("SUPER + SHIFT + Left","swapleft","Swap sides")
bar("SUPER + SHIFT + Right","swapright","Swap sides")
bar("SUPER + CTRL + Left","narrower","Resize",{repeating=true})
bar("SUPER + CTRL + Right","wider","Resize",{repeating=true})
bar("SUPER + SHIFT + T","merge","Gather all tabs")

-- Floating: a page above the others. It goes away when something behind it is chosen.
bar("SUPER + O","float","Show or hide the floating page")
bar("SUPER + SHIFT + O","floatpage","Float this page, or put it back")
bar("SUPER + W","low","Put the page at the bottom of the bar, or back in the list")
bar("SUPER + mouse:272","floatmove","Move it (drag)")
bar("SUPER + mouse:273","floatsize","Resize it (drag)")

-- Every click is also told to the bar: one outside closes its menu, one behind a floating page puts it away.
bar("mouse:272","click",nil,{non_consuming=true,ignore_mods=true})
bar("mouse:273","click",nil,{non_consuming=true,ignore_mods=true})

-- Screen and sidebar
bar("SUPER + B","bar","Fold the bar")
bar("SUPER + I","settings","Settings")
bar("SUPER + N","night","Night light")
bar("SUPER + F1","keys","This help")
hl.bind("SUPER + F",hl.dsp.window.fullscreen({mode="maximized",action="toggle"}))
-- F11: the whole screen, without the sidebar; again to come back. Chrome never sees the key,
-- otherwise it would bring its own tab strip back.
hl.bind("F11",function()
    local w = hl.get_active_window()
    if not w then return end
    local on = w.fullscreen == 0
    local chrome = w.class:match("^google%-chrome") ~= nil
    hl.dispatch(hl.dsp.window.fullscreen_state({internal = on and 2 or 0, client = (on or chrome) and 2 or 0, action = "set"}))
end,{description="Full screen"})
hl.bind("SUPER + SHIFT + F",hl.dsp.window.fullscreen_state({internal=0,client=2,action="set"}))
hl.gesture({fingers=3,direction="horizontal",action="workspace"})
-- Screen zoom: the three keys after 9 ("à" 100 %, ")" smaller, "=" larger), or the numeric keypad.
exec("SUPER + code:21","vanta-zoom in",{repeating=true,description="Zoom in"})
exec("SUPER + code:20","vanta-zoom out",{repeating=true,description="Zoom out"})
exec("SUPER + code:19","vanta-zoom set 100",{description="Zoom 100 %"})
exec("SUPER + KP_Add","vanta-zoom in",{repeating=true})
exec("SUPER + KP_Subtract","vanta-zoom out",{repeating=true})
exec("SUPER + KP_0","vanta-zoom set 100")
for key,command in pairs({W="vanta-waydroid",S="vanta-app-steam",L="vanta-app-lutris",G="vanta-app-godot4",B="vanta-app-blender",K="vanta-app-kdenlive"}) do exec("SUPER + SHIFT + "..key,command) end
bar("XF86AudioRaiseVolume","louder",nil,{repeating=true,locked=true})
bar("XF86AudioLowerVolume","quieter",nil,{repeating=true,locked=true})
exec("XF86AudioMute","wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",{locked=true})
exec("XF86AudioMicMute","wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle",{locked=true})
bar("XF86MonBrightnessUp","brighter",nil,{repeating=true,locked=true})
bar("XF86MonBrightnessDown","darker",nil,{repeating=true,locked=true})
exec("Print","vanta-shot area",{description="Capture an area"})
exec("SHIFT + Print","vanta-shot full",{description="Capture the screen"})
exec("SUPER + Print","vanta-shot text",{description="Copy text from the screen"})
