#!/usr/bin/env bash
# "Pop out" a window: float, shrink to 30% of the monitor, move to the
# lower right, pin (SUPER + O). Pressing again undoes it (unpin + back into
# the tiling). One Lua eval, so the steps run in order without a frame in
# between.
set -euo pipefail
. "$HOME/.config/isola/scripts/lib.sh"
hl_eval '
local w = hl.get_active_window()
if not w then return end
if w.floating then
  hl.dispatch(hl.dsp.window.pin({ action = "disable" }))
  hl.dispatch(hl.dsp.window.float({ action = "disable" }))
else
  local m = hl.get_active_monitor()
  local lw, lh = m.width / m.scale, m.height / m.scale
  hl.dispatch(hl.dsp.window.float({ action = "enable" }))
  hl.dispatch(hl.dsp.window.resize({ x = lw * 0.30, y = lh * 0.30 }))
  hl.dispatch(hl.dsp.window.move({ x = lw * 0.68, y = lh * 0.66 }))
  hl.dispatch(hl.dsp.window.pin({ action = "enable" }))
end
'
