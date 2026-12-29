#pragma once

// Isola's own glass optics. hyprglass brings the compositor side (when to
// sample, damage, caching, fades, layer masks); with `liquid = true` this
// file replaces everything it draws: the blur, the lens, the tones, the light.
//
// The settings keep hyprglass's names, so presets, themes and live
// switching work as before. What they mean here:
//   blur_strength         spread of the blur, 1 = about 14 px
//   vibrancy              share of the large-scale backdrop color in the body
//   saturation            of the backdrop
//   brightness            gain for dark backdrops
//   adaptive_dim          how far white is pulled down (black up, in light glass)
//   edge_thickness_px     width of the rounded wall, logical px
//   edge_height           thickness of the glass, logical px
//   refraction_strength   bend of the wall, 1 = real glass
//   refraction_spread     how much sharper the wall sees than the body, 0..1
//   chromatic_aberration  width of the spectrum along the wall
//   fresnel_reflection    what the wall mirrors from outside
//   bevel_strength/_size  the hairline: brightness, width in logical px
//   bevel_angle           where the lamp stands, clockwise from the top
//   bevel_shadow          shadow under the shell's shapes, 0..1
//   specular_strength     soft light inside the edge that faces the lamp
//   fresnel_strength      light that gathers at the far edge
//   focus_light           how much brighter the active window's edge is
//   frost                 blurs further over other windows

#include "../GlassRenderer.hpp"
#include "../PluginConfig.hpp"

#include <array>
#include <hyprland/src/render/Shader.hpp>

namespace Liquid {

[[nodiscard]] bool enabled();

// The sample is always half size: the wall looks through it directly, the
// blur starts from it.
inline constexpr int DOWNSCALE = 2;

// Every step halves the one before. Going down four and coming back up
// twice, each from its own depth, leaves two blurs in the same textures:
//   steps[0]  1/4 of the screen's resolution, the body of the glass
//   steps[2]  1/16, only the light behind it
struct SPyramid {
    std::array<SP<Render::IFramebuffer>, 4> steps;

    [[nodiscard]] bool ready() const { return steps[0] && steps[0]->getTexture() && steps[2] && steps[2]->getTexture(); }
    void               release() { steps = {}; }
};

// Blurs `sample` (as sampleBackground() left it) into the pyramid. `caller`
// is bound again afterwards.
void buildPyramid(Render::CRenderContext& ctx, const SP<Render::IFramebuffer>& sample, const GlassRenderer::SSampleMap& map, SPyramid& pyramid, float spread,
                  const SP<Render::IFramebuffer>& source, const SP<Render::IFramebuffer>& caller);

struct SDraw {
    SP<Render::IFramebuffer>        sample;
    const SPyramid*                 pyramid = nullptr;
    SP<Render::IFramebuffer>        target;
    CBox                            box; // framebuffer px
    float                           alpha    = 1.0f;
    float                           radiusPx = 0.0f;
    float                           focus    = 1.0f; // 0..1, the active window's light
    float                           frost    = 0.0f; // 0..1
    const GlassRenderer::SMaskInfo* mask     = nullptr; // layers
};

// The shell's shadow: how far it reaches and how far it falls
inline constexpr float SHADOW_LOGICAL_PX      = 26.0f;
inline constexpr float SHADOW_DROP_LOGICAL_PX = 7.0f;

// False when the programs did not compile: the caller draws the classic glass.
bool draw(Render::CRenderContext& ctx, const SDraw& data, const GlassRenderer::SSampleMap& map, const SResolveContext& settings);

void destroy();

} // namespace Liquid
