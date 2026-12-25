# VantaOS — project brief and instructions for local coding agents

## Mission

Continue the owner's personal Linux desktop configuration on the actual Dell Latitude 5400 (Intel graphics). VantaOS is a configuration layer on Fedora Atomic / Wayblue Hyprland, NOT a new distribution or a custom system image. The end result should feel like a cohesive, minimal, fast, browser-first operating system, suitable for everyday use, software development, games and creative work.

The owner wants working software on the machine, not just instructions, mockups or CI success. Inspect the live system, implement changes in the correct repository, test them in the running session and report what actually works. Prefer small, reversible changes with measurable results. Explain important limitations in plain language. The owner prefers French in conversation.

## Architecture and repository boundaries

- VantaOS: https://github.com/codeurdeter/vantaos — this repository owns the Wayblue configuration, installation, packages, desktop integration, hardware settings and developer tooling.
- Vanta: https://github.com/codeurdeter/vanta — independent Chrome workspace application, for Linux. Generic sidebar, tab/window management, Chrome extension, local bridge and tiling integration belong here. It uses Hyprland. Folders (December 24): `src/`, one Rust program called `vanta` (`bar/` what the bar knows, decides and shows; `screen/` its surfaces; `chrome/` the link with the extension; `system/` the computer around it), `extension/`, `tests/` (the extension's; the others are beside what they check). No Python and no shell script in Vanta, but `tools/icons.py`, only needed to add an icon.
- The old repository codeurdeter/ventaos (with an e) is historical. Do not develop there.
- vanta.lock pins the exact Vanta revision integrated in VantaOS. Update it deliberately after testing a new Vanta commit; do not maintain two competing copies of the application.
- wayblue.lock currently targets Fedora 44. Use official upstream Wayblue Hyprland, not an independently built image. Fedora/Wayblue retain responsibility for the base OS, kernel, graphics, security updates, display manager and power management.
- No custom ISO, Containerfile/bootc build pipeline, custom registry, remote build infrastructure or CI secrets for OS construction. CI is for source checks; it is not proof of working hardware.

## Desired desktop experience

The central interface is VantaBar, a narrow, collapsible, left-side sidebar that manages normal Chrome tabs across native browser windows and exposes desktop controls. Chrome is the actual Google Chrome installation; do not build a browser, embed websites in a webview/iframe, or reopen a page just to move its tab.

The goal is a single unified workspace: tabs are selected through the sidebar; an existing tab can be detached into its own native window and tiled by Hyprland; windows can be merged back without losing page state. Other native apps can tile alongside Chrome. Preserve browser profiles, sessions, logins, downloads, tab history, pins and groups. Private/incognito windows must remain private. Favor native Chrome APIs and stable compositor APIs over simulated clicks and fragile window hacks.

Chrome should occupy the available tiled area, with redundant browser chrome hidden if the installed Hyprland/Chrome versions support client-only fullscreen reliably. VantaBar must reserve its screen area and remain usable. Do not break dialogs, file pickers, sign-in, fullscreen media, window focus or escape paths. Verify actual behavior before declaring this achieved; Windows parity is a separate longer-term goal.

Optimize for responsiveness on modest laptop hardware: event-driven updates, debounced snapshots, virtualized lists, small cached/asynchronous favicons and low idle CPU/GPU usage. Avoid heavy animations, effects, busy polling and unnecessary background processes. The owner values fluidity more than minimizing code size. Use actual measurements when claiming performance.

The personal profile also provides app launchers/favorites, workspaces, sound and mic, brightness, night light, power profiles, network and capture controls. Reuse existing Wayblue tools where sensible rather than installing redundant desktop components. Check all keyboard and media keys; keep a reliable terminal and a way to restore the normal desktop.

### Decisions made with the owner (keep this list up to date)

Every request, refusal and taste the owner states goes here, in the same turn, so that it is never asked or undone again.

General
- Flat, monochrome (black, greys, white; no colour), English interface, no rounded corners or button effects, no tooltips, no wasted pixels. Beautiful and ergonomic at the same time: frequent buttons are large and never move.
- Everything is a flat block, edge to edge, from the top buttons to the bottom line and inside every panel. Between two blocks, and between the bar and what is on its right: one black line of one real pixel, two only from a zoom of 200 % or on a very dense screen, the same thickness everywhere. All sizes are whole real pixels, never a Layout, which rounds to logical ones.
- When something is rewritten, a difference of one pixel is accepted for words and signs, never for the black lines: same place, same thickness (owner, December 24).
- A sign stands in the middle of its block (owner, December 24: the battery was not; the font of Lucide has no margins, `icons.py` writes them).
- The desktop has to be beautiful and need very little: measure memory and processor before and after a change.
- Zero hitch is the goal (December 23): not the average speed, but no small moment where something lags. The owner wants this enough to rewrite in Rust, even for small gains, and to replace the programs the bar starts by direct low-level calls. Agreed order: 1) priority of the desktop on the processor (DONE: `session-.scope.d/50-vanta.conf`, `limits.d/90-vanta.conf`, real-time priority 1 for Hyprland in `vanta-session-start`, nice -11 for the bar); 2) one Rust program, `src/` in Vanta (DONE, everything but the drawing: starting the bar, link with Chrome, settings, light, state of the system, icons of hidden programs, Wi-Fi, clipboard, history, files, phone, battery, packing of the extension; measured against Python: memory 14.7 to 1.2 MB, ready in 9 ms instead of 172, history in 73 ms instead of 536); 3) the drawing of the bar in Rust (DONE December 24) (measured December 23: the bar holds 106 MB of its own, an empty Quickshell window 36; in the test desktop, half of its pictures take 2 ms, but 5 of 108 took more than the 16.7 of a frame, worst 27, and the longest preparation 79). Measured with every core busy: Hyprland waited 447 ms each second for a core, up to 35 ms at once; with the priority 0 ms. The code itself never blocked: longest stretch 4.9 ms for the bar, 7.8 for Hyprland (a frame lasts 16.7).
- Changing the screen zoom redraws everything sharply: `vanta-zoom` prefers the values where the screen divides into whole pixels (125, 133, 150, 160, 167, 175, 188, 200).
- The Rust bar must make everything feel quicker, first of all the change of page; the change of size matters less (owner, December 24). Assembler by hand was considered for the last small lags: nothing visible to gain. What counts is that the bar never waits: orders to the lamps, files, D-Bus and fonts are asked beside, panels are drawn once for nobody after the start, the memory of its pictures is kept, and it goes before the other programs (`VANTA_SLOW=1 vanta bar` prints every turn that takes longer than this many milliseconds, with its cause).
- When speed and memory conflict, speed wins. The owner likes to see work in progress live: send each tested step to the running desktop.
- One view fills the screen; side by side only on request. Application windows carry no close/maximize/minimize buttons: the bar does that.

Top of the bar
- Five equal cells in the corner of the screen, in this order (owner, December 23): new terminal, new tab, reload, back, forward. Below them one field, "Go to…" (never called Search): one flat slab with a magnifier, a little lighter than a tab, focused or not. No outline, no relief ("Windows XP").
- That field does everything (there is no separate "Open"): applications by use, open pages, commands, sums, files, projects, questions to Claude (a question mark or "Ask Claude"; no local model, no Voxtype), Chrome history (read locally), Google proposals, and completion like Chrome: "what" + Enter goes to web.whatsapp.com. A page already open is shown rather than loaded again. It has a cross to leave.
- A short press on Super opens it; holding Super never does, and shows the row numbers at once.
- A row opens its page when the mouse button goes DOWN, like the tabs of Chrome, not when it comes up (December 24): 1 to 5 ms on the test desktop instead of the time the finger stays down (about 100). A tab that is dragged stays open wherever it is put in the bar. The page of before comes back in two cases only: the tab is taken out over the screen (it is put on that page or beside it), or it is dropped on another space. Rows that already show their page, and blocks, still wait for the button to come up.
- Choosing Chrome opens a new tab with the keyboard in the field, never the first pinned tab.

Tabs
- Blocks 32 px high, 14 px text, a one-pixel line between them, always-visible cross (30 px was too small, 34 too big). The icon of the page or program always at the far left (owner, December 25; before, text only), and the chosen tab is never bold.
- A pinned tab is an ordinary tab that has no cross and cannot be closed, and shows no button at all under the pointer; Super+Q on it goes to the previous page (`vanta-close` always asks the bar).
- Numbered places: Super+3 with fewer tabs makes a third place; what opens there takes it. Super+Shift+3 moves the tab there and leaves its old place empty. Empty places are only remembered, never drawn: the list shows no "Empty" rows, except the place being looked at. The numbers shown while Super is held tell the real places.
- The reload button is a cross while the page loads, and stops it.
- Floating pages: windows that float by nature (passwords, file choosers, sign-in windows opened by a page) are floating pages like the others. In front of the others until something behind is clicked or another tab is chosen, never because the pointer moved. A visible contour moves them, the corners resize them. They cannot be pinned in front (removed December 23). They never stay under the bar, even when a program places itself again.

- The bar is as wide as wanted, up to the whole screen (owner, December 24). Whole, it hides the page and no tab is lit; clicking a tab, or the button "«" at the end of the actions, gives the last width back. The page at its bottom may take all the height left.

Bottom of the bar
- Pages in the bar (owner, December 23): any tab or window (page, video, terminal, game) can be shown in the bar, at the bottom, under its own title and its media controls. In the bar and stuck at the bottom are ONE thing: a row is never there without its page, a page never elsewhere in the list. One is shown at a time, and as many as wanted wait there (owner, December 24): they are a stack of tabs like the one above, a click changes the one that is shown. No small map on them: their place says it. By `Super+W`, "Bar" in its options, or dropped there; dragged back into the list it is an ordinary tab again. It is the real window, seen and clicked through a hole of the bar, and it stays when the tab beside the bar changes.
- The height is shared by one rule (`logic.rs`), so that nothing is ever drawn over something else: an ordinary page gives way first (five lines of the list stay, four when they hold two tabs), then a video or a game (three lines, or two; black appears around it), then what was set by hand. The page folds (titles stay) only when a panel or "Go to…" needs their place. The list follows the page on the screen: its row is always in sight.
- Heights by hand (owner, December 23): a handle above the page takes from the list. What was set by hand stays while the bar keeps its width; once the width changes, a video or a game takes its real shape again. Double click on a handle: real shapes.
- A game leads (owner, December 23): Hearthstone goes back to the middle of the screen at each new size, and takes back 400 px of height a few seconds later. Nothing announces it: windows of the X11 kind are looked at just after each size, then every 0.8 s while one is in the bar; put back where they belong, and the size they insist on becomes a limit for their page and for the bar (`low_floor`, forgotten when they leave the bar). They take a new size only once the handle is let go.
- The height of a page in the bar follows the width of the bar when it shows a video or a game: on the full screen of a web page the extension gives the shape (order `shape`, `fill` of the tab), for a player or a game of the system it is read on the screen from the black around the picture (`vanta frame`). Nothing black is left. The width of the bar only changes when the owner pulls its edge, never by itself.
- Handles that change a size are wide (16 px for the bar, half on each side of its edge) and come before the clicks around them (owner, December 23). The line they show stays thin.
- Two columns of tabs from a quarter of the screen (owner, late December 23; refused earlier the same day, then asked for): the same limit as everything else that changes with the width (`broad`, never under 440 px). Filled from left to right, each block going to the column with fewer rows (`logic::lines`, for the list and for the pages of the bar). Pages shown together are one block, always in the same column, one under the other (owner). What a tab unfolds, its player above all, is exactly as wide as the tab and right under it (owner: as wide as the bar, nobody knew whose it was); it is not counted when the columns are filled, so unfolding never sends a tab to the other column. A dropped tab takes the place under the pointer, shown by a box (`logic::landing`).
- More tabs than room: a 3 px line between the two columns, which scroll together; it is pulled, or the wheel is used. With one column it is only a sign against the edge of the bar, where the handle of the width comes first. No line when everything fits.
- Programs that run out of sight (tray): their icon is in the last line of the bar, left of the battery and of the notifications. Those with a window are not repeated, except Windows programs, whose name is not known. Left click opens, right click gives the menu of the program. Icons of Windows and old X11 programs come from `src/tray.rs`, which gives them an unseen tray window.
- Window buttons that a program draws itself (Battle.net) stay: the owner gave that up (December 23).
- Head of the bar: its layout follows its width by itself, nothing to set (owner, December 23). The time is white and the date grey; a sign is always followed by its number.
  - Small (the whole date does not fit beside the signs): the time and date alone on the first line, then the signs in equal cells, then the five actions under them, then "Go to…".
  - Medium: time and signs on one line, actions, "Go to…".
  - From a quarter of the screen (`broad`): two lines only. The actions are on the right of "Go to…", and the height won goes to the pages in the bar.
- Icons: Lucide (ISC licence, may be shipped), thin lines of one thickness, by name (`Sign { name: "bell" }`). A small font holds only the ones used; `tools/icons.py` makes it. Font Awesome is not used by the bar any more.
- Browsers, for the open source version: nothing of Chrome may be shipped with it, nor its logo or its name in the name of the project. Chromium and what is made from it first, Firefox and LibreWolf later. A licence still has to be chosen by the owner.
- Linux only for now (December 23): the Windows version of Vanta and everything about Windows in both repositories is removed. No `.github` folder either: the checks run here.
- VS Code is a server always ready on this computer (`vanta-code.service`, 127.0.0.1:9990, a secret in `~/.config/vanta/code-token` that must never be shown), and opens in a tab of Chrome: from Go to, from "code" in a terminal, from a file. A folder already open is not opened twice (`vanta-open`). The original program is removed (December 23).
- The pages of Chrome's own menu, which the bar hides, are commands of Go to: "Chrome settings", "Chrome extensions", "Chrome passwords"... (December 23).
- Pages shown together: FOUR AT MOST, two by two (owner, December 24). One tab is one line of the list. The group is one block, and each line starts with a small map of the screen, its own part lit; the pointer on one line lights the whole block. The order of the list is the order on the screen, left to right then top to bottom, and a page that is added never moves the others in the list. Dropped on another one it exchanges with it; dropped outside, it leaves the group. A full group takes no fifth page by any way (menu, drag, keys).
- A floating page keeps its row in the list, with the same small map (December 23). A click on the row brings it in front, a second click puts it away.
- "Go to…" acts on the page that has the keyboard, the one written in the address, also when it is shown in the bar (owner, December 24). Every order sent to Chrome names its page: without a name Chrome takes its last window with tabs, never a page of the bar.
- Floating pages (owner, December 24): they go anywhere on the screen, over the bar too when they are put there by hand, but never outside of it, frame included; one that is larger than the screen is made smaller. By themselves they stay beside the bar. While one is over it the bar goes to the layer below the windows, and the page is pinned (tag `over`), or it would be drawn behind the pages of the bar.
- The frame of a floating page has a head: its title, and three ways to make it go: put away (a click in the list, `Super+O` or Alt+Tab brings it back), an ordinary page again, closed. Clicking behind it, or choosing another tab, puts it away too.
- Alt+Tab and Super+Tab (owner, December 25: like everywhere else): the pages in the order they were last seen, the previous one first, so a short press goes back and forth between two; with Shift the other way, floating pages included. Held, a panel in the middle of the screen shows them, only icon and title, no picture of the windows. Nothing opens before the key is let go. Done by the bar (`tab_step`, `logic::last_seen`, `draw_walk`), which knows the tabs of Chrome; the compositor alone opened the hidden view of the floating pages, without their frame.
- Sides (owner, December 24: "Beside" and "Below" were not clear, one did not know where the page would go). In the menu of a tab one chooses a side of the screen: Left, Right, Up, Down. The page takes that whole side, and the ones already there share the rest. Each drawing is exactly what will be seen, its own page in white, the bar always drawn; a line says it in words under the pointer ("On the right of A and B"). With four pages only the column can be chosen: Up and Down are dim; with four already there everything is dim and the line says why. `Super+R` turns a group: left to up, right to down.
- The sides are about the page on the screen: a line names it before the click, and they are off for that page itself when it is alone. The choice it has now is bright and does nothing.
- `Super+Shift+Left/Right` exchanges two pages in the list, and the screen follows. Done by the compositor alone, the list put them back at the next change.
- Writing our own compositor instead of Hyprland (asked December 24): measured with a video and a game in the bar, Hyprland takes 35 MB and 3 % of one core, the bar 135 MB and 1.7 %, Chrome 2.6 GB. Advised against; the Rust bar comes first.
- What can be done with a tab unfolds under it, from an arrow beside its cross or a right click. Buttons of a row from the right: cross, arrow, then the sound only when there is some. The arrow points where the menu unfolds: down in the list, up for the page of the bar. Left, Right, Up, Down, then Alone, Float, Bar (the floating page is drawn in the middle, over the bar), then Pin, Duplicate, Sleep, New space. Every choice always has the same place. Nothing there repeats the cross or the sound.
- What plays has its controls right under its own row, in the same block as it, with no line between them: buttons (previous, pause, next, ten seconds back, thirty forward) and volume, then the time alone on the last line. Thin lines rather than filled strips, greys that are quiet while the tab is behind and wake up in front or under the pointer, and one sign of sound at a time: once open, the one of the title is a quiet dash that folds them (owner, December 24). They are exactly two rows high, one in a bar where the page is folded, so that two columns stay level. There can be several, each acts on its own page or program. No mixer and no player at the bottom of the bar: the Sound panel only keeps the output, the microphone, and what makes sound without a row.
- A video that nobody sees must not be drawn, only heard (owner, December 23). Chrome does it by itself ten seconds after a tab goes behind another one of its window, but believes that a window on a hidden view is seen; so a video alone in its window is put behind another page after five seconds (`tuckable` in logic.js, order `tuck`). Measured: 30 pictures a second before, 0 after. Checked December 24: a page that changes its picture is stopped by itself when its view is hidden (0 pictures); only a loop that draws nothing goes on, for nearly nothing.
- Memory of the tabs (owner, December 24): Memory Saver of Chrome is on ("Balanced", 4 hours). Chrome never puts to sleep the page that a window shows, even on a hidden view, so a page alone in its window for ten minutes out of sight goes behind the page of another one (`lonely` in logic.rs, same order `tuck`), without loading again. Not the pinned ones, groups, pages of the bar, nor what has sound. Tried in the test desktop.
- Light and sound are on the first line, left of the tray (owner, December 23): two thin lines (sign, line, number) when there is room, one button otherwise. The pointer resting on this button, or a click that keeps them, unfolds them over the line below, which does not move. The keys of the keyboard show them for a moment, the wheel on the button is the sound. A click on the sun is the night light, on the speaker silence; a right click opens the panel.
- The row of the page at the bottom stays selectable: back and reload act on it (December 23).
- "Restart Chrome" in Go to: chrome://restart cannot be opened by the extension. Tried in the test desktop: Chrome is back in one second. NOT CHECKED YET: a pinned tab and a page at the bottom through this restart.
- The volume under a page is the volume of the video itself, the same slider as in YouTube, Twitch (both tried, December 23) or VLC. For this the extension looks into the pages that make sound, and only reads and changes their volume, plays, pauses and moves.
- Any level: sign, name, thin line, number on one row, like light and sound. Steps of 5 % down to 1 %; exact values by dragging, scrolling or typing on the number. A click anywhere else leaves the number. Muted sound is greyed, no red cross.
- Date, battery, bell, clipboard and settings always hold on one line, time first at the far left; the date loses its last words rather than wrapping. The battery is a picture with its number inside, away from the date.
- Panels (settings, battery, clipboard, notifications, date, Wi-Fi, Bluetooth, shortcuts) open right under the first line, next to the sign that was clicked, which is lit with a white line (December 23; before, they rose from the bottom, far from the click). They lie over the actions and the tabs, which do not move; what is left of the list is dimmed. One at a time, left by a large cross, Escape, their sign, or a click anywhere outside.
- Settings show everything at once, no "More", and nothing useless (no date, no list of things that work): links, captures, sound output, microphone, keyboard light, night light, zoom, power.
- Notifications have a zone at the bottom of the bar, never over the screen: unfolded when they arrive, then one line each until removed. The bell is always visible.
- The date is one format string with ordered presets and a short list of codes.
- Phone panel through KDE Connect. The firewall (ports 1714-1764) is closed until the owner chooses for which network.
- Super+Print copies the text of an area of the screen.
- Hotspot (owner, December 24): a tile in the settings of the bar, beside Wi-Fi, shares the Wi-Fi by Wi-Fi (`vanta-hotspot`). The chip (Intel 9000) does both on one channel only, takes one client card only, and may not start a network at 5 GHz: the computer goes to 2.4 GHz meanwhile. NetworkManager cannot do it (it turns the second card back into a client), so `vanta-hotspot.service` runs wpa_supplicant and dnsmasq itself. The name and the password are in `/etc/vanta/hotspot`, never in the repository; changing them asks for the password of the computer, the button does not (polkit rule for this one service).
- Bluetooth audio (owner, December 25): the bar serves its own `org.bluez.Agent1` over D-Bus (`src/system/blue.rs`). When a Bluetooth audio output connects (`bluez_*`), the default sink and every playing stream switch to it automatically; when it disconnects, they return automatically to the output that was active before (`src/bar/pulse.rs`).
- Claude Remote Control (owner, December 25): `claude-rc.service` (`~/.config/systemd/user/claude-rc.service`, user linger on) runs `claude remote-control --permission-mode bypassPermissions` under `systemd-inhibit --what=idle:sleep` so the computer stays awake while it is on; a tile "Claude" ("Claude Remote" in Go to) beside Tailscale in the settings starts and stops it (`src/bar/act.rs`, `src/system/machine.rs`). On mains power only, the lid can be closed without sleep while it runs: `claude-rc-lid.service` (`~/.local/bin/claude-rc-lid`) holds `handle-lid-switch`, because logind ignores the `sleep` lock for the lid; closing still locks the screen.

This machine
- Games go in ~/.local/share/games, not in a visible ~/Games. The terminal font must be an installed one with equal widths (`foot.ini`).
- Texts open in Mousepad (owner, December 25: a simple notepad used on Fedora; GTK 3, 1.9 MB), code and settings too, no longer in VS Code. Pages of the web stay in Chrome.
- Pictures open in imv (owner, December 25: the lightest open source viewer that is popular on Fedora; it comes with Wayblue, 0.3 MB). `install-user.sh` makes it the default through `imv-dir.desktop`, so that the arrows go through the folder. Drawings of GIMP and Krita keep their own program.
- Touchpad scrolling is not "natural". Time zone Europe/Lisbon.

Publishing
- The desktop environment is meant to be open source and usable by others; VantaOS is the owner's own machine and may stay rough. NEXT TASK, asked on December 23 with full rights on the GitHub account: separate them properly. The session (Hyprland configuration, lock, idle, `vanta-*` commands, session start) has to leave vantaos for the Vanta side, with an installer that works on a normal distribution; vantaos keeps the image, the packages and personal choices. New repositories are allowed when they really help.
- Asked too: one password for the disk and the account, typed once at start.

Refused or impossible, do not propose again
- `google-chrome --kiosk`: it hides the full screen messages but also disables the right-click menu (tested December 23, Chrome 159).
- Chrome shows "To exit full screen, press and hold Esc" in every new window that becomes full screen, whoever asks for it. No setting removes it (`PressAndHoldEscToExitBrowserFullscreen` only changes the words). Answer since December 24: a window always ready (see "The window kept ready"). It can still be seen in a window that Chrome opens by itself, and the round cross that comes at the very top of a page of the screen cannot be removed.
- "Download started. To see it, press and hold Esc": removed on the owner's request (December 24). The extension (3.11.0, rights `downloads` and `downloads.ui`) calls `chrome.downloads.setUiOptions({enabled:false})` at every start; Chrome then shows nothing about downloads. The list stays in Go to, "Chrome downloads".
- Redrawing hidden pages in the background after the edge of the bar was pulled, or the one under the pointer: tried, refused by the owner (December 24). A page that is hidden is left alone; it takes its new size when it is shown.
- Disabling the protection that stops the processor (`BD PROCHOT`): dangerous, and useless since `vanta-watts`.
- A plugin inside Hyprland, or our own compositor: a crash would close the session, and the switch of page already takes a single picture.

Work on the running desktop with `vanta-dev on` (sources used directly), but try changes in a nested Hyprland first: a saved file changes the owner's screen at once. `vanta-dev install` runs tools/update.sh to install the sources (extension, policies, scripts).

## How the system works (written December 24, for the next ones who work on it)

The bar in Rust (on the owner's desktop since December 24, 04:38)
- One program, `vanta start`: it speaks to Wayland, Hyprland, D-Bus and the sound server itself, and draws its pictures itself (no Qt, no graphics chip). Same optimised builds, same gestures, on the test desktop: 13 MB instead of 79, 1.3 % of a core instead of 6.3 while changing pages quickly. On a calm computer the change of page itself takes as long as before (18 to 19 ms, one picture of the screen).
- The bar before that one was written in QML for Quickshell. Removed the same day, when the owner said the new one was good; it is in the history of the repository (`bar/`, up to b615c55).
- After a change: `cargo build --release` in Vanta, then `vanta-dev restart`. The whole build takes 3 to 6 minutes, 14 beside another big one; `cargo build` is enough to try.
- `src/bar/rules.jsonl` holds made-up screens and the right answers of the rules (`logic.rs`, `find.rs`): change its lines only when a rule changes on purpose.
- Rewriting the installation scripts or `icons.py` in Rust was considered with the owner (December 24): nothing to gain.
- Enough was done about small lags (the owner asked whether it was over-engineered, December 24): measure only when one is felt.

Parts and who talks to whom
- Hyprland 0.57 places the windows. Its settings are Lua (`files/system/etc/vanta/hyprland.lua`), read again at once when the file is saved. Layout `master`, no gap, no border, no animation.
- The bar draws, decides and orders. It asks Hyprland through `.socket.sock` (one question per connection, 0.06 ms) and listens to `.socket2.sock`. Orders are Lua: `eval hl.dispatch(hl.dsp....)`; several in one `eval` are done in one picture, and this matters: anything sent in two steps is seen.
- The extension (`extension/worker.js`) knows the tabs of Chrome; it speaks to the bar itself on 127.0.0.1:9999, and proves who it is by its origin. Hyprland only knows windows, Chrome only tabs: they are matched by title and order (`map_windows`).
- `~/.config/vanta/settings.json` holds the settings, `~/.local/state/vanta/session.json` the rows, groups, sides and pages of the bar, to find them again after a restart.
- Keys: `hl.dsp.global("vanta:NAME")` goes straight to the bar, no program is started. Orders from a terminal: `vanta toggle | settings | search | page NAME...`.

The button held while the page changes
- Hyprland lets go of every held button when it changes the view (`releaseAllMouseButtons` in `changeWorkspace`), and gives the pointer to the page: the bar hears a release that did not happen, and a drag would stop there. While `Hover::quick` is set the bar ignores it; the real release comes from the shortcut "click" (`mouse:272`, non consuming), and outside of the bar the pointer is read with `cursorpos` (`follow_far`).

Full screen without full screen
- Chrome hides its own tabs only when it believes it is full screen: `fullscreen_state` internal 0, client 2. Pages in the bar are windows of the kind popup, without tabs, the only ones Chrome lets be narrow; there client is 0. A page of the bar that asks for the full screen (video, game) gets it inside its own place (`window.fullscreen` in hyprland.lua).

The window kept ready (December 24)
- `extension/spare.html` in a normal Chrome window, in the view `special:spare`, already told that it is full screen. A page that must have its own window moves into it (`openWindow`), and the empty page leaves for a new window: the next one. Never listed. Taken: the bar gives it a view of its own, then goes on as for a new window (`spare_out`, `spare_taken`, `settle_detach`).
- The message comes back at the first key after 15 minutes without any (Chrome counts keys, not the pointer). So `hush` (`place.rs`) sends F24 to the page in front every 10 minutes, and to hidden pages when nothing is disturbed: only the tab in front of its window, never a conversation (`logic::talks`) nor a page that sleeps. The three empty windows are drawn at 1 % for 7.5 s (`air`; at 5.7 s the message came back), then refreshed in turn (December 25).
- Measured after 17 minutes without a touch: clean from the terminal; from a page of Chrome, the second new page in a row can still show it. Six new pages in 25 s use up the three windows: the sixth shows it.

The room of the bar
- No reserved area: Hyprland would resize every page, hidden ones included, at each step of a pull. The bar gives its width to `vanta_room(width, monitor)`, which puts a left gap on the view that is shown; the others get theirs when they are shown. When the bar grows it is drawn first, the page follows 25 ms later.

Pages together
- One view, layout `master`. The first page has a side (`orientationleft/right/top/bottom`), its share is `mfact`; four pages are two masters. `mfact` is a share of the whole screen, the bar included. A third page arrives first when the first of the two has the focus, last otherwise; `addmaster` takes the page in focus.
- Lines between pages are thin windows of the bar above everything. At a crossing the handle moves three or four lines at once, with the right pointer, and the lines that touch follow.

Start of the session
- `vanta-warm.service` reads the programs into memory while the password is typed. `vanta-session-start`: bar first, Chrome at once beside it, then the rest. The login screen waited 5.5 s behind a script of NetworkManager about iSCSI disks: masked when there is none. NOT MEASURED YET on a real start.

The power of this computer (December 24)
- With four cores busy or more, the mainboard ordered the processor to stop (signal PROCHOT, read in the register 0x64F): 400 MHz at 50 degrees, fan off, and Chrome lagged. Its bursts asked for 51 W. `vanta-watts` brings them down to the steady 25 W, at each start, after a sleep and when the charger changes: eight cores do 2261 MB/s of sha512 instead of 449. "Fast" was the slowest of the three modes under load. Not known: whether the charger (65 W, USB-C) or the battery (65 % of its first capacity) is the reason.
- The graphics chip rests at 600 MHz instead of 300 with the charger: a heavy tab is there one picture sooner.

Switching pages, measured from the key to the picture (December 24, `sw.py`): program to program, program to Chrome, Chrome to Chrome in two windows: one picture (2 to 18 ms), also after 25 s out of sight. Two heavy tabs of the same window: 34 ms, 18 with the graphics chip at 600 MHz.

Trying things out
- Never on the owner's desktop first. A second Hyprland runs inside the first one, in a hidden view, with its own network, its own Chrome profile and an empty policy folder. Send to the real desktop only what was seen to work there, one file at a time (`file.new` then `mv`): a saved file changes the screen at once.
- Saving hyprland.lua makes Hyprland forget the gaps of the hidden views: they take the whole screen until they are shown. Harmless, but not to be done for nothing.
- Never `pkill -f` a pattern that the real bar matches, never restart `foot-server.service` (the terminals of the owner live in it), never touch Battle.net and Hearthstone.

## Personal workstation requirements

- French AZERTY; Caps Lock becomes an additional Ctrl in the graphical session (normal Ctrl stays unchanged). Verify the login screen, touchpad, audio, Wi-Fi, Bluetooth, brightness, suspend/resume and external screens on the Dell.
- Keep TuneD/tuned-ppd from Wayblue. Do not install competing TLP or power-profiles-daemon. Preserve upstream defaults unless measurements justify a change (`vanta-watts` is one, see "The power of this computer").
- Desired visible HOME directories: ~/downloads, ~/media, ~/projects and ~/drive. Media is flat: screenshots, recordings, photos, music and videos directly in ~/media, not generated subdirectories. Keep projects strictly local; never sync them to Google Drive. Do not delete or relocate existing user files or directories without explicit approval.
- Google Drive via rclone remote named google mounted at ~/drive. Authenticate interactively; never write into the unmounted mountpoint as if it were the cloud. Keep tokens local. Tailscale is installed but account authentication and access rules are the owner's choice.
- Native Google Chrome, VS Code as a page of Chrome, Git and rootless Podman/Compose. Creative apps: Godot, Blender, Kdenlive, OBS, GIMP, Krita, Audacity, Inkscape. Games: Steam, Lutris, Gamescope, MangoHud/GameMode, Waydroid. Use existing package lists and prefer Flatpak for desktop creative/game apps when appropriate. Do not add Firefox/Chromium, LibreOffice or Thunderbird as VantaOS defaults; don't forcibly remove upstream apps just for tidiness.
- Development: Linux and web stacks, JVM/Kotlin/Gradle, Python, C/C++, Go, Rust, .NET, Swift, Flutter, Windows cross-compilation, official Android SDK/NDK and emulators for phones/tablets, Google TV/Android TV and Wear OS. Use KVM acceleration where supported; never run emulators automatically on startup. Download large SDKs only on demand; keep them under hidden local directories.
- Apple targets: the owner's desired approach is a LOCAL OSX-KVM workflow, not a remote macOS runner. Current scripts restrict this to compatible Apple hosts; the Dell is not supported by the standard Apple macOS license. Treat this as an unresolved compatibility/licensing issue, not as a completed Apple development stack. Discuss limitations before changing this strategy. Never claim Linux Swift provides Xcode or Apple simulators.

## Installation and maintenance contract

The owner should be able to run ./install.sh once for initial setup. Wayblue's required rpm-ostree deployment transitions may need reboots, but the installer must resume automatically. Daily computer boots must NEVER require rerunning the installer. No format, repartition, clean reinstall or automatic destructive cleanup.

An existing signed Wayblue Hyprland deployment should be reused, not rebased unnecessarily. Reboot only after verifying a genuinely new expected deployment is staged. Stop safely on no change, rollback, failure or unrelated staged deployment; never get into an automatic reboot loop. Save the user's work before any disruptive operation. Keep /usr immutable; use persistent /etc, /usr/local, /var and user config paths. Separate root operations from unprivileged user setup, preserve backups and keep scripts idempotent.

Known earlier bugs:
- Old installer detected wget/nodejs/npm by exact RPM name although Fedora supplied the commands via alternate providers. It asked for reboots after rpm-ostree reported No change. Current code uses tools/rpm-helpers.sh and checks for a staged deployment.
- Fedora 44 rejected java-17-openjdk-devel and java-21-openjdk-devel in the actual transaction. The current package list uses java-25-openjdk-devel; Android/Gradle projects may still need a separately installed compatible JDK 17/21 or Studio JBR. Honor JAVA_HOME.
- Last observed installation log (2026-12-23): dependency resolution succeeded and rpm-ostree announced 465 packages / 1.5 GB, then started downloading. Completion is NOT confirmed. Inspect before taking action. The service logs, not the quiet original terminal, show progress.

## Start here: inspect the actual machine

Before modifying anything, check the current checkout, running deployment, services and logs. If a transaction is running, do not launch another installer, reboot, cancel it, or change its source files underneath it.

    git status --short --branch
    git log -1 --oneline
    rpm -E %fedora
    rpm-ostree status
    systemctl status vantaos-installer-resume.service --no-pager
    sudo journalctl -u vantaos-installer-resume.service -b -n 100 --no-pager
    systemctl --user status vantaos-first-login.service --no-pager
    journalctl --user -u vantaos-first-login.service -b -n 100 --no-pager
    hyprctl version
    hyprctl configerrors

Check the installed files and service state rather than treating this document as live telemetry. The system service may be disabled after successful installation; inspect its logs and completion markers. Only perform Hyprland commands in a working graphical session. Do not blindly reinstall a completed stage.

Important remaining engineering issues (not yet verified or fixed):
- Root resume service currently reads scripts from the checkout under the user's HOME. Before using it as a long-lived unattended installer, stage a reviewed committed source snapshot in a root-owned persistent directory; never execute mutable unprivileged files as root on boot. Avoid root writes into user-controlled paths; create user configuration as the target user.
- Persist and validate expected deployment/checksum transitions, bound reboot attempts and handle rollback. Make resume services nonblocking for boot, with clear progress and explicit error/recovery instructions; avoid retry loops and user-manager ordering deadlocks. Verify upstream provisioning before signed rebase.
- Ensure an update reruns the appropriate setup stages rather than skipping because an old completion marker exists. Keep per-version state; test first install, interrupted resume, update and repeated execution.
- Check actual Hyprland version and Lua support, Chrome class/window rules, fullscreen behavior, startup commands, bridge identity and Chrome extension policy. Do not assume the prototype GUI works; validate from the real session. 
- Check RPM and Flatpak availability, native tools, developer SDK compatibility and actual hardware acceleration. Do not silently drop requested capabilities to make the installation pass.
- Local bridge currently uses authenticated loopback HTTP; Native Messaging is planned, not implemented. Keep it bound to loopback, validate origins/identity, never expose authentication tokens, browser data, rclone credentials or /var/lib/vantaos/chrome.key. Do not weaken SELinux, permissions or firewall to paper over failures.

## Working method and definition of done

Never start another Chrome on the owner's network and system policies, even hidden: the policy installs the extension of the bar in it, its tabs replace the owner's in the bar, and the pinned pages are opened again and again (happened December 23). Use a separate network (`pasta --config-net -t none -u none -T none -U none -- unshare -m`) with an empty folder mounted over /etc/opt/chrome/policies/managed.

Read README.md, dev/README.md, install.sh, tools/, files/system/ and package lists before editing. Inspect the pinned Vanta source when a desktop issue involves the sidebar/extension. Preserve unrelated local changes and the user's existing code comments. Use version-specific upstream docs and actual command output. No blind recursive deletion, hard reset, system rebuild, unexpected reboot, credentials upload or destructive changes. Ask before an irreversible or disruptive action not authorized by the owner.

Prioritize making the current installation and graphical session reliable, then fulfill the desktop/workflow requirements, then optimize and add developer conveniences. Keep repo docs and lock files consistent with actual behavior. Run existing checks plus targeted tests, and test the live session on the Dell when feasible. Report changed files, actual commands/results, untested paths and next actions; distinguish confirmed behavior from design intent. Do not claim a green source CI means a functioning OS. Commit/push only when authorized; never commit personal configuration secrets, logs with credentials or private keys.

A successful VantaOS install means upstream Wayblue remains bootable and updateable, Vanta starts automatically at normal login, Chrome and native apps tile reliably, controls and hardware work, desired local/cloud paths are correct, requested tools are available or have documented on-demand setup, and the owner can use the computer without repeating installer commands.
