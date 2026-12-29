#include "Liquid.hpp"
#include "../BuiltInPresets.hpp"
#include "../Diagnostics.hpp"
#include "../Globals.hpp"

#include <GLES3/gl32.h>
#include <algorithm>
#include <chrono>
#include <cmath>
#include <drm_fourcc.h>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <unordered_map>
#include <vector>

namespace Liquid {

namespace {

const char* const PYRAMID_FRAG =
#include "pyramid.frag.inc"
    ;
const char* const FIELD_FRAG =
#include "field.frag.inc"
    ;
const char* const MATTER_FRAG =
#include "matter.frag.inc"
    ;
const char* const MATERIAL_FRAG =
#include "material.frag.inc"
    ;

// Uniform locations by name, asked once per program
struct SProgram {
    SP<CShader>                                  shader;
    std::unordered_map<std::string_view, GLint>  locations; // keys are string literals
    bool                                         failed = false;

    GLint at(std::string_view name) {
        const auto [it, fresh] = locations.try_emplace(name, -1);
        if (fresh)
            it->second = glGetUniformLocation(shader->program(), name.data());
        return it->second;
    }
};

SProgram g_pyramid, g_window, g_layer, g_field, g_matter;

GLuint   fbId(const SP<Render::IFramebuffer>& framebuffer) {
    return dynamic_cast<Render::GL::CGLFramebuffer*>(framebuffer.get())->getFBID();
}

bool compile(SProgram& program, std::string source, const char* define) {
    if (program.shader)
        return !program.failed;

    if (define) {
        const auto line = source.find('\n', source.find("#version"));
        source.insert(line + 1, std::string("#define ") + define + " 1\n");
    }

    program.shader = makeShared<CShader>();
    // dynamic: a program the driver rejects comes back false instead of aborting the compositor
    program.failed = !program.shader->createProgram(g_pHyprOpenGL->m_shaders->TEXVERTSRC, source, true, true);
    if (program.failed) {
        Log::logger->log(Log::ERR, "[{}] The liquid glass shader failed to compile", PLUGIN_NAME);
        HyprlandAPI::addNotification(PHANDLE, std::format("[{}] The liquid glass shader failed to compile, drawing the classic glass", PLUGIN_NAME),
                                     CHyprColor{1.0, 0.6, 0.2, 1.0}, 8000);
    }
    return !program.failed;
}

// The value of SDR white where Hyprland composites in linear light (HDR), 0 where it does not
float linearWhite(Render::CRenderContext& ctx) {
    const auto monitor = ctx.m_data.pMonitor.lock();
    const auto space   = g_pHyprRenderer->workBufferImageDescription(ctx);
    if (!monitor || !space || space->value().transferFunction != NColorManagement::CM_TRANSFER_FUNCTION_EXT_LINEAR)
        return 0.0f;
    const auto sdr = g_pHyprRenderer->getCMSettings(ctx, NColorManagement::DEFAULT_SRGB_IMAGE_DESCRIPTION, space, nullptr, true, monitor->m_sdrMinLuminance,
                                                    monitor->m_sdrMaxLuminance, false);
    return std::max(sdr.srcTFRange.max * sdr.sdrBrightnessMultiplier / std::max(sdr.dstTFRange.max, 1.0f), 0.1f);
}

bool compileAll() {
    return compile(g_pyramid, PYRAMID_FRAG, nullptr) && compile(g_window, MATERIAL_FRAG, nullptr) && compile(g_layer, MATERIAL_FRAG, "LIQUID_LAYER");
}

// The part of the sample that holds screen content, in its UV, half a texel
// of `width` x `height` in from the border
std::array<float, 4> validUV(const GlassRenderer::SSampleMap& map, const Vector2D& source, double width, double height) {
    const double x0 = std::max(map.readX0, 0) - map.srcX0, y0 = std::max(map.readY0, 0) - map.srcY0;
    const double x1 = std::min<double>(map.readX1, source.x) - map.srcX0, y1 = std::min<double>(map.readY1, source.y) - map.srcY0;
    const double hx = 0.5 / width, hy = 0.5 / height;
    const double u0 = x0 / map.fullWidth + hx, v0 = y0 / map.fullHeight + hy;
    return {static_cast<float>(u0), static_cast<float>(v0), static_cast<float>(std::max(x1 / map.fullWidth - hx, u0)),
            static_cast<float>(std::max(y1 / map.fullHeight - hy, v0))};
}

void scissorOff() {
    g_pHyprOpenGL->setCapStatus(GL_SCISSOR_TEST, false);
    if (glIsEnabled(GL_SCISSOR_TEST))
        glDisable(GL_SCISSOR_TEST);
    g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, false);
    if (glIsEnabled(GL_STENCIL_TEST))
        glDisable(GL_STENCIL_TEST);
}

float positive(float value, float fallback = 0.0f) {
    return std::isfinite(value) && value > 0.0f ? value : fallback;
}

} // namespace

bool enabled() {
    const auto& config = g_pGlobalState->config;
    return config.liquid && **config.liquid && !g_pyramid.failed && !g_window.failed && !g_layer.failed;
}

void buildPyramid(Render::CRenderContext& ctx, const SP<Render::IFramebuffer>& sample, const GlassRenderer::SSampleMap& map, SPyramid& pyramid, float spread,
                  const SP<Render::IFramebuffer>& source, const SP<Render::IFramebuffer>& caller) {
    if (!sample || !sample->getTexture() || !source || !caller || !compileAll())
        return;

    Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::BlurBackground);
    if (const auto monitor = ctx.m_data.pMonitor.lock())
        Diagnostics::recordBlurPasses(monitor->m_id, 6);

    // Eight bits band in blurs this wide; ten are as cheap
    const DRMFormat format = sample->m_drmFormat == DRM_FORMAT_ABGR16161616F || sample->m_drmFormat == DRM_FORMAT_XBGR16161616F ? sample->m_drmFormat :
                                                                                                                                  DRM_FORMAT_XRGB2101010;

    int width = static_cast<int>(sample->m_size.x), height = static_cast<int>(sample->m_size.y);
    for (auto& step : pyramid.steps) {
        width  = std::max(1, (width + 1) / 2);
        height = std::max(1, (height + 1) / 2);
        if (!step)
            step = g_pHyprRenderer->createFB("isola-liquid");
        if (step->m_size.x != width || step->m_size.y != height || step->m_drmFormat != format)
            step->alloc(width, height, format);
        if (!step->isAllocated() || !step->getTexture()) {
            pyramid.release();
            return;
        }
    }

    static constexpr std::array<float, 9> FULLSCREEN = {2.0f, 0.0f, 0.0f, 0.0f, 2.0f, 0.0f, -1.0f, -1.0f, 1.0f};

    g_pHyprRenderer->blend(false);
    scissorOff();

    auto shader = g_pHyprOpenGL->useShader(g_pyramid.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    shader->setUniformInt(SHADER_TEX, 0);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    glUniform1f(g_pyramid.at("top"), std::max(linearWhite(ctx), 1.0f));
    g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);

    const auto pass = [&](const SP<Render::IFramebuffer>& from, const SP<Render::IFramebuffer>& to, bool up, float reach) {
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(to->m_size.x), static_cast<int>(to->m_size.y));
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(to));
        const auto texture = from->getTexture();
        texture->bind();
        texture->setTexParameter(GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        texture->setTexParameter(GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        const auto valid = validUV(map, source->m_size, from->m_size.x, from->m_size.y);
        glUniform4fv(g_pyramid.at("validUV"), 1, valid.data());
        glUniform2f(g_pyramid.at("texel"), 0.5f * reach / from->m_size.x, 0.5f * reach / from->m_size.y);
        glUniform1i(g_pyramid.at("up"), up ? 1 : 0);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    };

    auto&       steps = pyramid.steps;
    const float reach = std::clamp(spread, 0.25f, 2.0f);
    pass(sample, steps[0], false, reach);
    pass(steps[0], steps[1], false, reach);
    pass(steps[1], steps[2], false, 1.0f);
    pass(steps[2], steps[3], false, 1.0f);
    pass(steps[3], steps[2], true, 1.5f);
    pass(steps[1], steps[0], true, reach);

    g_pHyprRenderer->blend(true);
    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(caller));
    glBindVertexArray(0);
    g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(caller->m_size.x), static_cast<int>(caller->m_size.y));
}

bool draw(Render::CRenderContext& ctx, const SDraw& data, const GlassRenderer::SSampleMap& map, const SResolveContext& settings) {
    if (!data.sample || !data.sample->getTexture() || !data.pyramid || !data.pyramid->ready() || !data.target || !compileAll())
        return false;

    const auto monitor = ctx.m_data.pMonitor.lock();
    const float scale  = monitor && monitor->m_scale > 0.0f ? monitor->m_scale : 1.0f;

    // Only damaged pixels reach the screen
    CBox clip = ctx.m_data.damage.copy().intersect(data.box).getExtents();
    if (clip.w <= 0 || clip.h <= 0)
        return true;

    Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::ApplyGlassEffect);
    if (monitor)
        Diagnostics::recordGlassPixels(monitor->m_id, clip.w * clip.h);

    const auto& defaults = settings.isDark ? DARK_THEME_DEFAULTS : LIGHT_THEME_DEFAULTS;
    const auto  value    = [&](auto preset, auto config, float fallback = 0.0f) { return resolvePresetFloat(settings, preset, config, fallback); };

    auto&      program = data.mask ? g_layer : g_window;
    const auto at      = [&](const char* name) { return program.at(name); };

    Mat3x3     matrix = g_pHyprRenderer->projectBoxToTarget(ctx, data.box);
    matrix.transpose();

    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(data.target));
    const auto bind = [&](int unit, const SP<Render::ITexture>& texture) {
        g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0 + unit);
        texture->bind();
        texture->setTexParameter(GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        texture->setTexParameter(GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    };
    const auto& soft = data.pyramid->steps[0];
    const auto& deep = data.pyramid->steps[2];
    bind(2, soft->getTexture());
    bind(3, deep->getTexture());
    if (data.mask) {
        g_pHyprOpenGL->setActiveTexture(GL_TEXTURE1);
        glBindTexture(data.mask->target, data.mask->textureId);
        if (data.mask->contourTextureId != 0) {
            g_pHyprOpenGL->setActiveTexture(GL_TEXTURE4);
            glBindTexture(GL_TEXTURE_2D, data.mask->contourTextureId);
        }
    }
    bind(0, data.sample->getTexture());

    auto shader = g_pHyprOpenGL->useShader(program.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, matrix.getMatrix());
    glUniform1i(at("sharpTex"), 0);
    glUniform1i(at("softTex"), 2);
    glUniform1i(at("deepTex"), 3);

    const float width = static_cast<float>(data.box.w), height = static_cast<float>(data.box.h);
    glUniform2f(at("sizePx"), width, height);

    // The sample may cover less than the drawn box (a layer's hinted region)
    Vector2D uvOffset = map.uvOffset, uvScale = map.uvScale;
    if (data.mask && data.mask->sampleUVScale.x > 0.0 && data.mask->sampleUVScale.y > 0.0) {
        uvScale  = {map.uvScale.x / data.mask->sampleUVScale.x, map.uvScale.y / data.mask->sampleUVScale.y};
        uvOffset = {map.uvOffset.x - data.mask->sampleUVOffset.x * uvScale.x, map.uvOffset.y - data.mask->sampleUVOffset.y * uvScale.y};
    }
    glUniform2f(at("texUVOffset"), static_cast<float>(uvOffset.x), static_cast<float>(uvOffset.y));
    glUniform2f(at("texUVScale"), static_cast<float>(uvScale.x), static_cast<float>(uvScale.y));
    const auto valid = validUV(map, data.target->m_size, data.sample->m_size.x, data.sample->m_size.y);
    glUniform4fv(at("validUV"), 1, valid.data());

    using P = SPresetValues;
    using C = SOverridableConfig;

    const float side = std::min(width, height);
    const float rim  = std::max(positive(value(&P::edgeThicknessPx, &C::edgeThicknessPx), 16.0f) * scale, 1.0f);
    glUniform1f(at("scale"), scale);
    glUniform1f(at("radiusPx"), data.radiusPx);
    glUniform1f(at("opacity"), data.mask ? 1.0f : data.alpha);
    glUniform1f(at("light"), settings.isDark ? 0.0f : 1.0f);
    glUniform1f(at("white"), linearWhite(ctx));
    glUniform1f(at("rimPx"), data.mask ? rim : std::min(rim, 0.45f * side));
    glUniform1f(at("heightPx"), positive(value(&P::edgeHeight, &C::edgeHeight), 24.0f) * scale);
    glUniform1f(at("bend"), positive(value(&P::refractionStrength, &C::refractionStrength, 1.0f)));
    glUniform1f(at("dispersion"), positive(value(&P::chromaticAberration, &C::chromaticAberration)));
    glUniform1f(at("clarity"), std::min(positive(value(&P::refractionSpread, &C::refractionSpread)), 1.0f));
    glUniform1f(at("frost"), std::clamp(data.frost, 0.0f, 1.0f));

    glUniform1f(at("cohesion"), std::min(positive(value(&P::vibrancy, &C::vibrancy, defaults.vibrancy)), 1.0f));
    glUniform1f(at("saturation"), positive(value(&P::saturation, &C::saturation, defaults.saturation)));
    glUniform1f(at("gain"), positive(value(&P::brightness, &C::brightness, defaults.brightness), 1.0f));
    glUniform1f(at("ceiling"), 1.0f - std::clamp(value(&P::adaptiveDim, &C::adaptiveDim, defaults.adaptiveDim), 0.0f, 0.95f));
    const auto tint = GlassRenderer::resolveTint(settings);
    glUniform4f(at("tint"), tint.color.r, tint.color.g, tint.color.b, tint.alpha);

    const float focusLight = std::min(positive(value(&P::focusLight, &C::focusLight)), 1.0f);
    const float edge       = data.mask ? 1.0f : 1.0f - focusLight * (1.0f - data.focus);
    glUniform1f(at("hairline"), positive(value(&P::bevelStrength, &C::bevelStrength)) * edge);
    glUniform1f(at("hairlinePx"), std::max(positive(value(&P::bevelSize, &C::bevelSize), 1.0f) * scale, 1.0f));
    glUniform1f(at("sheen"), positive(value(&P::specularStrength, &C::specularStrength)) * edge);
    glUniform1f(at("glow"), positive(value(&P::fresnelStrength, &C::fresnelStrength)) * edge);
    glUniform1f(at("reflection"), std::min(positive(value(&P::fresnelReflection, &C::fresnelReflection)), 1.0f));
    const float angle = value(&P::bevelAngle, &C::bevelAngle) * static_cast<float>(M_PI) / 180.0f;
    glUniform2f(at("lamp"), std::sin(angle), -std::cos(angle));

    if (const auto* mask = data.mask) {
        glUniform1i(at("maskTex"), 1);
        glUniform1i(at("fieldTex"), 4);
        glUniform2f(at("maskUVOffset"), static_cast<float>(mask->uvOffset.x), static_cast<float>(mask->uvOffset.y));
        glUniform2f(at("maskUVScale"), static_cast<float>(mask->uvScale.x), static_cast<float>(mask->uvScale.y));
        glUniform1f(at("bodyAlpha"), std::max(mask->alphaThreshold + mask->coverage, 0.002f));
        glUniform2f(at("fieldUVScale"), static_cast<float>(mask->contourUVScale.x), static_cast<float>(mask->contourUVScale.y));
        glUniform1f(at("fieldReachPx"), mask->contourTextureId != 0 ? mask->contourReachPx : 0.0f);
        glUniform1f(at("shadowAlpha"), std::min(positive(value(&P::bevelShadow, &C::bevelShadow)), 1.0f) * std::clamp(data.alpha, 0.0f, 1.0f));
        glUniform1f(at("shadowPx"), SHADOW_LOGICAL_PX * scale);
        glUniform1f(at("shadowDropPx"), SHADOW_DROP_LOGICAL_PX * scale);
    }

    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    ctx.m_data.damage.copy().intersect(data.box).forEachRect([&](const auto& rect) {
        g_pHyprOpenGL->scissor(ctx, CBox(rect.x1, rect.y1, rect.x2 - rect.x1, rect.y2 - rect.y1), ctx.m_data.transformDamage);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    });
    g_pHyprOpenGL->scissor(ctx, nullptr);
    return true;
}

// ---------------------------------------------------------------- matter ----

namespace {

using FB = SP<Render::IFramebuffer>;

// The body of the glass and its surroundings, for the layer drawn last. One set for all of
// them: it is rebuilt within a fraction of a millisecond, and as large as a screen.
struct SWork {
    static constexpr int LEVELS = 6; // 1/1 .. 1/32: so coarse that a few steps settle it

    std::array<std::array<FB, 2>, LEVELS> height;  // r: height squared, g: glass
    std::array<FB, 6>                     color;   // [1] 1/2 .. [5] 1/32
    std::array<FB, 6>                     blurred; // [2] 1/4, [3], [4]
    std::array<FB, 3>                     haze;    // 1/8 .. 1/32
    std::array<FB, 2>                     hazeUp;
    std::array<FB, 3>                     bulk;    // 1/8 .. 1/32
    std::array<FB, 2>                     bulkUp;
    FB                                    middle;  // 1/16

    CBox        box; // framebuffer px
    CRegion     parts;
    const void* owner = nullptr;
    float       fade = 0.0f, white = -1.0f;
} g_work;

struct SWave {
    Vector2D                              at; // global logical
    std::chrono::steady_clock::time_point since;
};
std::vector<SWave> g_waves;
constexpr float    WAVE_SECONDS = 1.3f;
constexpr float    MARK_LOGICAL_PX = 4.0f; // shell/liquid/Focus.qml

float              ageOf(const SWave& wave) {
    return std::chrono::duration<float>(std::chrono::steady_clock::now() - wave.since).count();
}

bool allocate(FB& framebuffer, int width, int height) {
    if (!framebuffer)
        framebuffer = g_pHyprRenderer->createFB("isola-matter");
    if (framebuffer->m_size.x != width || framebuffer->m_size.y != height || framebuffer->m_drmFormat != DRM_FORMAT_ABGR16161616F) {
        framebuffer->alloc(width, height, DRM_FORMAT_ABGR16161616F);
        if (!framebuffer->isAllocated() || !framebuffer->getTexture())
            return false;
        glBindFramebuffer(GL_FRAMEBUFFER, fbId(framebuffer));
        glClearColor(0.0f, 0.0f, 0.0f, 0.0f);
        glClear(GL_COLOR_BUFFER_BIT);
    }
    return true;
}

bool sameRegion(const CRegion& a, const CRegion& b) {
    return pixman_region32_equal(const_cast<CRegion&>(a).pixman(), const_cast<CRegion&>(b).pixman());
}

// Six levels need sizes that halve six times
CBox workBox(const CRegion& parts, const CBox& box) {
    const CBox   extents = const_cast<CRegion&>(parts).getExtents();
    const double x = std::floor((extents.x - box.x) / 64.0) * 64.0, y = std::floor((extents.y - box.y) / 64.0) * 64.0;
    return {box.x + x, box.y + y, std::ceil((extents.x + extents.w - box.x - x) / 64.0) * 64.0, std::ceil((extents.y + extents.h - box.y - y) / 64.0) * 64.0};
}

bool solve(Render::CRenderContext& ctx, const SMatterDraw& data, float scale, float white) {
    const CBox box   = workBox(data.parts, data.box);
    const bool moved = box != g_work.box || !sameRegion(data.parts, g_work.parts);
    if (!moved && !data.changed && g_work.owner == data.owner && g_work.fade == data.alpha && g_work.white == white)
        return true;

    scissorOff();
    const int w = static_cast<int>(box.w), h = static_cast<int>(box.h);
    bool      ok = true;
    const auto level = [&](FB& fb, int l) { ok = ok && allocate(fb, std::max(w >> l, 1), std::max(h >> l, 1)); };
    for (int l = 0; l < SWork::LEVELS; l++)
        for (auto& fb : g_work.height[l])
            level(fb, l);
    for (int l = 1; l <= 5; l++)
        level(g_work.color[l], l);
    for (int l = 2; l <= 4; l++)
        level(g_work.blurred[l], l);
    for (int l = 0; l < 3; l++)
        level(g_work.haze[l], l + 3);
    for (int l = 0; l < 2; l++)
        level(g_work.hazeUp[l], l + 3);
    for (int l = 0; l < 3; l++)
        level(g_work.bulk[l], l + 3);
    for (int l = 0; l < 2; l++)
        level(g_work.bulkUp[l], l + 3);
    level(g_work.middle, 4);
    if (!ok)
        return false;

    static constexpr std::array<float, 9> FULLSCREEN = {2.0f, 0.0f, 0.0f, 0.0f, 2.0f, 0.0f, -1.0f, -1.0f, 1.0f};
    g_pHyprRenderer->blend(false);
    auto shader = g_pHyprOpenGL->useShader(g_field.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    const auto at = [&](const char* name) { return g_field.at(name); };
    glUniform1i(at("tex"), 0);
    glUniform1i(at("coverTex"), 1);
    glUniform2f(at("uvOffset"), box.x / data.drawn->m_size.x, box.y / data.drawn->m_size.y);
    glUniform2f(at("uvScale"), box.w / data.drawn->m_size.x, box.h / data.drawn->m_size.y);
    glUniform1f(at("fade"), std::max(data.alpha, 0.01f));
    glUniform1f(at("white"), white);
    glUniform1f(at("spread"), 18.0f * scale);
    glUniform4f(at("mark"), data.box.x / data.drawn->m_size.x, data.box.y / data.drawn->m_size.y, (data.box.x + MARK_LOGICAL_PX * scale) / data.drawn->m_size.x,
                (data.box.y + MARK_LOGICAL_PX * scale) / data.drawn->m_size.y);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));

    const auto bind = [&](int unit, const FB& from) {
        g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0 + unit);
        const auto texture = from->getTexture();
        texture->bind();
        texture->setTexParameter(GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        texture->setTexParameter(GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        texture->setTexParameter(GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        texture->setTexParameter(GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    };
    // `whole`: the parts moved, nothing of the old ones may stay behind
    std::vector<CBox> rects;
    data.parts.copy().translate(-box.pos()).forEachRect([&](const auto& r) { rects.emplace_back(r.x1, r.y1, r.x2 - r.x1, r.y2 - r.y1); });
    const auto pass = [&](int mode, const FB& from, const FB& to) {
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(to->m_size.x), static_cast<int>(to->m_size.y));
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(to));
        bind(0, from);
        glUniform1i(at("mode"), mode);
        glUniform2f(at("texel"), 1.0f / from->m_size.x, 1.0f / from->m_size.y);
        if (moved) {
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
            return;
        }
        const double cell = box.w / to->m_size.x;
        for (const auto& r : rects) {
            const double x = std::floor(r.x / cell), y = std::floor(r.y / cell);
            g_pHyprOpenGL->scissor(ctx, CBox(x, y, std::ceil((r.x + r.w) / cell) - x, std::ceil((r.y + r.h) / cell) - y), false);
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        }
        g_pHyprOpenGL->scissor(ctx, nullptr);
        scissorOff();
    };

    // How much glass, at every size
    pass(0, data.drawn, g_work.color[1]);
    for (int l = 2; l <= 5; l++)
        pass(1, g_work.color[l - 1], g_work.color[l]);

    // The surface: a coarse guess first, every finer level only corrects it
    const FB* guess = nullptr;
    for (int l = SWork::LEVELS - 1; l >= 0; l--) {
        auto& pair = g_work.height[l];
        glUniform1f(at("cell"), static_cast<float>(1 << l));
        bind(1, l == 0 ? data.drawn : g_work.color[l]);
        if (!guess)
            guess = &g_work.height[l][1]; // whatever is there: it is forgotten within these steps
        static constexpr std::array<int, SWork::LEVELS> STEPS = {4, 6, 8, 10, 12, 16}; // even: ends in [1]
        for (int i = 0; i < STEPS[l]; i++) {
            pass(2, *guess, pair[i & 1]);
            guess = &pair[i & 1];
        }
    }

    pass(4, g_work.color[5], g_work.blurred[4]);
    pass(4, g_work.blurred[4], g_work.blurred[3]);
    pass(4, g_work.color[3], g_work.blurred[2]);

    pass(3, data.drawn, g_work.haze[0]);
    // no wider than the margin around the drawing (MATTER_REACH_LOGICAL_PX), or it would end in a line
    for (int l = 1; l < 3; l++)
        pass(1, g_work.haze[l - 1], g_work.haze[l]);
    pass(4, g_work.haze[2], g_work.hazeUp[1]);
    pass(4, g_work.hazeUp[1], g_work.hazeUp[0]);

    pass(5, g_work.height[2][1], g_work.bulk[0]);
    for (int l = 1; l < 3; l++)
        pass(1, g_work.bulk[l - 1], g_work.bulk[l]);
    pass(4, g_work.bulk[2], g_work.bulkUp[1]);
    // (on a small screen half as wide, or a large figure makes the type next to it stout)
    pass(4, box.h < 1500 ? g_work.bulk[1] : g_work.bulkUp[1], g_work.bulkUp[0]);
    glUniform1f(at("cell"), 16.0f);
    // (the scenes grow with the screen: on a small one the next figure is nearer)
    glUniform1f(at("spread"), std::min(18.0f * scale, static_cast<float>(box.h) / 96.0f));
    pass(6, g_work.bulkUp[1], g_work.middle);

    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
    g_work.box   = box;
    g_work.parts = data.parts;
    g_work.owner = data.owner;
    g_work.fade  = data.alpha;
    g_work.white = white;
    return true;
}

} // namespace

bool matterEnabled() {
    const auto& config = g_pGlobalState->config;
    return enabled() && config.matter && **config.matter && !g_field.failed && !g_matter.failed;
}

void press(const Vector2D& at) {
    std::erase_if(g_waves, [](const auto& wave) { return ageOf(wave) > WAVE_SECONDS; });
    if (g_waves.size() >= 4)
        g_waves.erase(g_waves.begin());
    g_waves.push_back({at, std::chrono::steady_clock::now()});
}

bool restless() {
    return std::ranges::any_of(g_waves, [](const auto& wave) { return ageOf(wave) < WAVE_SECONDS; });
}

bool drawMatter(Render::CRenderContext& ctx, const SMatterDraw& data, const GlassRenderer::SSampleMap& map, const SResolveContext& settings) {
    if (!data.sample || !data.sample->getTexture() || !data.pyramid || !data.pyramid->ready() || !data.target || !data.drawn || data.parts.empty() ||
        !compile(g_field, FIELD_FRAG, nullptr) || !compile(g_matter, MATTER_FRAG, nullptr))
        return false;

    const auto monitor = ctx.m_data.pMonitor.lock();
    if (!monitor)
        return false;
    const float scale = monitor->m_scale > 0.0f ? monitor->m_scale : 1.0f;
    const float white = linearWhite(ctx);

    CRegion     damage = ctx.m_data.damage.copy().intersect(data.box).intersect(data.parts);
    if (damage.empty())
        return true;

    if (!solve(ctx, data, scale, white))
        return false;

    using P = SPresetValues;
    using C = SOverridableConfig;
    const auto& defaults = settings.isDark ? DARK_THEME_DEFAULTS : LIGHT_THEME_DEFAULTS;
    const auto  value    = [&](auto preset, auto config, float fallback = 0.0f) { return resolvePresetFloat(settings, preset, config, fallback); };

    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(data.target));
    g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(data.target->m_size.x), static_cast<int>(data.target->m_size.y));

    auto       shader = g_pHyprOpenGL->useShader(g_matter.shader);
    const auto at     = [&](const char* name) { return g_matter.at(name); };
    Mat3x3     matrix = g_pHyprRenderer->projectBoxToTarget(ctx, data.box);
    matrix.transpose();
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, matrix.getMatrix());

    int        unit = 0;
    const auto bind = [&](const char* name, const FB& from) {
        g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0 + unit);
        const auto texture = from->getTexture();
        texture->bind();
        texture->setTexParameter(GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        texture->setTexParameter(GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        glUniform1i(at(name), unit++);
    };
    bind("sharpTex", data.sample);
    bind("softTex", data.pyramid->steps[0]);
    bind("deepTex", data.pyramid->steps[2]);
    bind("drawnTex", data.drawn);
    bind("heightTex", g_work.height[0][1]);
    bind("bulkTex", g_work.bulkUp[0]);
    bind("middleTex", g_work.middle);
    bind("colorTex", g_work.blurred[2]);
    bind("castTex", g_work.blurred[3]);
    bind("hazeTex", g_work.hazeUp[0]);
    g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);

    glUniform2f(at("sizePx"), data.box.w, data.box.h);
    Vector2D uvOffset = map.uvOffset, uvScale = map.uvScale;
    if (data.sampleUVScale.x > 0.0 && data.sampleUVScale.y > 0.0) {
        uvScale  = {map.uvScale.x / data.sampleUVScale.x, map.uvScale.y / data.sampleUVScale.y};
        uvOffset = {map.uvOffset.x - data.sampleUVOffset.x * uvScale.x, map.uvOffset.y - data.sampleUVOffset.y * uvScale.y};
    }
    glUniform2f(at("texUVOffset"), uvOffset.x, uvOffset.y);
    glUniform2f(at("texUVScale"), uvScale.x, uvScale.y);
    const auto valid = validUV(map, data.target->m_size, data.sample->m_size.x, data.sample->m_size.y);
    glUniform4fv(at("validUV"), 1, valid.data());
    glUniform2f(at("drawnUVOffset"), data.box.x / data.drawn->m_size.x, data.box.y / data.drawn->m_size.y);
    glUniform2f(at("drawnUVScale"), data.box.w / data.drawn->m_size.x, data.box.h / data.drawn->m_size.y);
    glUniform2f(at("workOffset"), g_work.box.x - data.box.x, g_work.box.y - data.box.y);
    glUniform2f(at("workSize"), g_work.box.w, g_work.box.h);

    glUniform1f(at("scale"), scale);
    glUniform2f(at("mark"), MARK_LOGICAL_PX * scale / data.box.w, MARK_LOGICAL_PX * scale / data.box.h);
    glUniform1f(at("fade"), std::max(data.alpha, 0.01f));
    glUniform1f(at("light"), settings.isDark ? 0.0f : 1.0f);
    glUniform1f(at("white"), white);
    glUniform1f(at("dispersion"), positive(value(&P::chromaticAberration, &C::chromaticAberration)));
    glUniform1f(at("bend"), positive(value(&P::refractionStrength, &C::refractionStrength, 1.0f)));
    glUniform1f(at("dim"), std::clamp(value(&P::adaptiveDim, &C::adaptiveDim, defaults.adaptiveDim), 0.0f, 1.0f));
    const float angle = value(&P::bevelAngle, &C::bevelAngle) * static_cast<float>(M_PI) / 180.0f;
    glUniform2f(at("lamp"), std::sin(angle), -std::cos(angle));

    const auto tint = GlassRenderer::resolveTint(settings);
    glUniform4f(at("theme"), tint.color.r, tint.color.g, tint.color.b, tint.alpha);

    // From the desk to this box
    const auto toBox = [&](const Vector2D& global) { return (global - monitor->m_position) * scale - data.box.pos(); };
    const auto mouse = toBox(g_pInputManager->getMouseCoordsInternal());
    glUniform2f(at("pointer"), mouse.x, mouse.y);
    glUniform1f(at("pointerLight"), std::min(positive(value(&P::focusLight, &C::focusLight)), 1.0f));
    std::array<float, 16> waves{};
    for (size_t i = 0; i < g_waves.size() && i < 4; i++) {
        const auto center = toBox(g_waves[i].at);
        const auto age    = ageOf(g_waves[i]);
        waves[i * 4]      = center.x;
        waves[i * 4 + 1]  = center.y;
        waves[i * 4 + 2]  = age;
        waves[i * 4 + 3]  = age < WAVE_SECONDS ? 1.0f : 0.0f;
    }
    glUniform4fv(at("waves"), 4, waves.data());

    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    g_pHyprRenderer->blend(true);
    damage.forEachRect([&](const auto& rect) {
        g_pHyprOpenGL->scissor(ctx, CBox(rect.x1, rect.y1, rect.x2 - rect.x1, rect.y2 - rect.y1), ctx.m_data.transformDamage);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    });
    g_pHyprOpenGL->scissor(ctx, nullptr);
    return true;
}

void destroy() {
    for (auto* program : {&g_pyramid, &g_window, &g_layer, &g_field, &g_matter}) {
        if (program->shader)
            program->shader->destroy();
        *program = {};
    }
    g_work = {};
}

} // namespace Liquid
