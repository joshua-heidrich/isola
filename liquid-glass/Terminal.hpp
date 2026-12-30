#pragma once

// Terminals in milk glass (terminal.frag says how). On with `milk = true` for the window
// classes in `terminals`: "kitty, org.ai.panel".
//
// The window's own surface is not drawn at all, this draws in its place, from the same
// buffer and in the same frame: one pass over what has changed, no copy, no blur. The
// pane is opaque and shows the wallpaper alone, so what lies under it is not drawn either.

#include "Milk.hpp"

#include <hyprland/src/render/pass/SurfacePassElement.hpp>

namespace Liquid::Terminal {

// This window is drawn here
[[nodiscard]] bool takes(const PHLWINDOW& window);
// The element that stands in for the window's surface, or null: draw it the usual way
[[nodiscard]] UP<IPassElement> replace(UP<IPassElement>& surface);

void forget(MONITORID monitor);
void destroy();

} // namespace Liquid::Terminal
