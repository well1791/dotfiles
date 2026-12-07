-- Keep only your personal keybinding overrides here. Add new bindings with
-- o.bind or replace defaults with o.rebind.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding. o.rebind takes the same arguments as o.bind.
-- This example replaces the default file manager with Flea.
-- o.rebind("SUPER + SHIFT + F", "File manager", { launch = "flea" })

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, { panel = "omarchy.emojis" })

-- flea --default: begin. Written by `flea --default`; `flea --default off` removes the block whole.
hl.unbind("SUPER + SHIFT + F")
o.bind("SUPER + SHIFT + F", "File manager", { launch = 'flea --gui' })
hl.unbind("SUPER + ALT + SHIFT + F")
o.bind("SUPER + ALT + SHIFT + F", "File manager (cwd)", { launch = 'flea --gui "$(omarchy-cmd-terminal-cwd)"' })
-- flea --default: end.

-- flea --picker: begin. Written by `flea --picker`; `flea --picker off` removes the block whole.
o.window("com.thisisgm.flea.picker", { tag = "+floating-window" })
-- flea --picker: end.

-- Global app shortcuts (CTRL + ALT + SHIFT prefix, raise-or-focus).
o.bind("CTRL + ALT + SHIFT + W", "WhatsApp", { webapp = "https://web.whatsapp.com/", focus = true })
o.bind("CTRL + ALT + SHIFT + G", "Helium", { launch = "helium-browser --user-data-dir=$HOME/.config/helium-mine --class=helium-mine", focus = "^helium-mine$" })
o.bind("CTRL + ALT + SHIFT + H", "Google Chrome", { launch = "google-chrome-stable", focus = "^google-chrome$" })
o.bind("CTRL + ALT + SHIFT + I", "Ghostty", { launch = "ghostty", focus = "^com.mitchellh.ghostty$" })
o.bind("CTRL + ALT + SHIFT + T", "Teams", { launch = "teams-for-linux", focus = "^teams-for-linux$" })

-- Window cycling: the ALT+TAB / ALT+SHIFT+TAB pairs moved to SUPER+W / SUPER+S.
-- Each chord keeps Omarchy's two-dispatcher pair (cycle + raise; see the
-- defaults in tiling.lua). SUPER+W replaced Close window (SUPER+Q still
-- closes); SUPER+S replaced Toggle scratchpad.
o.rebind("SUPER + W", "Focus on next window", hl.dsp.window.cycle_next())
o.bind("SUPER + W", "Reveal active window on top", hl.dsp.window.bring_to_top())
o.rebind("SUPER + S", "Focus on previous window", hl.dsp.window.cycle_next({ next = false }))
o.bind("SUPER + S", "Reveal active window on top", hl.dsp.window.alter_zorder({ mode = "bottom" }))
hl.unbind("ALT + TAB")
hl.unbind("ALT + SHIFT + TAB")

-- Unbound defaults: terminal (SUPER+RETURN), the browser launchers, and the
-- X webapp. The CTRL+ALT+SHIFT app shortcuts above cover browser access.
hl.unbind("SUPER + RETURN")
hl.unbind("SUPER + SHIFT + RETURN")
hl.unbind("SUPER + SHIFT + B")
hl.unbind("SUPER + SHIFT + ALT + B")
hl.unbind("SUPER + SHIFT + X")
