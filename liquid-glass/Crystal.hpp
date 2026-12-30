#pragma once

// Windows that hand over a material instead of a picture (isola-material-v1.xml): a terminal that
// knows of every pixel what it is. crystal.frag says what is made of it.
//
// As with Terminal.hpp the window's own surface is not drawn at all, this draws in its place, from
// the same buffer and in the same frame. But nothing has to be guessed from colors here.

#include "Milk.hpp"

#include <hyprland/src/render/pass/SurfacePassElement.hpp>

namespace Liquid::Crystal {

// The protocol. Last in PLUGIN_INIT, first in PLUGIN_EXIT
void init();
void exit();
// Tells the clients whether material is drawn, should that have changed
void refresh();

// This window shows material: it brings its own pane
[[nodiscard]] bool takes(const PHLWINDOW& window);
// The element that stands in for the window's surface, or null: draw it the usual way
[[nodiscard]] UP<IPassElement> replace(UP<IPassElement>& surface);

void forget(MONITORID monitor);
void destroy();

} // namespace Liquid::Crystal
