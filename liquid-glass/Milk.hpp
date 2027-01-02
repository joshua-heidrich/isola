#pragma once

// Milk glass: islands, pills, chips and type of the shell (milk.frag says what
// they are and how the shell tells them apart). It is on with `milk = true`.
//
// What it costs is decided here, not in the shader:
//  - The wallpaper is captured once, in focus and blurred, and again only when a
//    layer behind the windows has changed. All type looks at that capture. One that
//    moves (a video) is captured a few times a second and not at every frame: the
//    picture in the figures moves on, the tone of the glass follows it slowly, and
//    what is chosen from it (light.frag) is chosen once.
//  - The blur of what is really behind, windows and all, is only taken for panes
//    that have a window behind them (CGlassLayerSurface::windowsBehind()).
//  - Everything else follows the damage.

#include "Liquid.hpp"

#include <optional>

namespace Liquid::Milk {

[[nodiscard]] bool enabled();

// The shadow of a pane ends within this
inline constexpr double REACH_LOGICAL_PX = 40.0;

struct SWallpaper {
    SP<Render::IFramebuffer>  sharp;   // with mipmaps
    SP<Render::IFramebuffer>  half;
    SP<Render::IFramebuffer>  light;   // light.frag
    SP<Render::IFramebuffer>  deep;    // the milk: see soften()
    SPyramid                  pyramid;
    GlassRenderer::SSampleMap map;
    uint64_t                  taken = 0; // another number for every capture
};

// A layer in milk is drawn on this monitor in this frame: its wallpaper is wanted
void want(PHLMONITOR monitor);
// A layer behind the windows has drawn something new
void                            backdropChanged(PHLMONITOR monitor);
// RENDER_PRE_WINDOWS: takes the wallpaper when the one held is no longer true
void                            queueCapture(Render::CRenderContext& ctx);
[[nodiscard]] const SWallpaper* wallpaper(MONITORID monitor);
void                            forget(MONITORID monitor);

// The blur of a pane, much deeper and more even than the pyramid it comes from. `caller`
// is bound again afterwards. `share`: how far it goes from what `deep` held to the new one
void soften(Render::CRenderContext& ctx, const SPyramid& pyramid, SP<Render::IFramebuffer>& deep, const SP<Render::IFramebuffer>& caller, float share = 1.0f);

// Which part of `panes` (global logical) has a window behind it, framebuffer px: from
// the highest such window down. Nullopt: none, the wallpaper is all there is
[[nodiscard]] std::optional<CBox> windowsBehind(PHLMONITOR monitor, const CRegion& panes);
// What to sample for it: in coarse steps, so that an island which opens blurs the same
// few boxes and not a new one in every frame
[[nodiscard]] CBox sampleBox(PHLMONITOR monitor, const CBox& behind);

// Where the panes of a layer end, its figures have their middle, and what color a pane and a
// chip have, at a fraction of its size
struct SFilm {
    SP<Render::IFramebuffer> quarter, eighth;
    SP<Render::IFramebuffer> between, far, line, middle; // 1/16
    SP<Render::IFramebuffer> pane, chip;           // 1/8
    SP<Render::IFramebuffer> profile; // rectangles and wallpaper treatment, 5 by 2
    CBox                     box;
    CRegion                  parts;        // where the layer drew the last time, framebuffer px
    uint64_t                 toned = 0; // a sheet: the capture its tones are from, they depend on nothing else
    float                    light = -1.0f, white = -1.0f;
};

struct SDraw {
    const SWallpaper&         wall;
    SP<Render::IFramebuffer>  live;           // with the windows; null: there are none behind
    GlassRenderer::SSampleMap liveMap;
    float                     liveFrom = 0.0f; // px from the top of the box: no window is behind what lies above
    SP<Render::IFramebuffer>  target;
    SP<Render::IFramebuffer>  drawn; // the layer's own pixels, in framebuffer coordinates
    CBox                      box;   // framebuffer px
    CRegion                   parts; // where the layer draws, framebuffer px
    SFilm&                    film;
    float                     alpha = 1.0f;
    bool                      sheet = false; // its pane covers the screen: a page to read, not a thing on the desk
};
// False when it cannot be drawn: the caller takes the classic way
bool draw(Render::CRenderContext& ctx, const SDraw& data, const SResolveContext& settings);

void destroy();

} // namespace Liquid::Milk
