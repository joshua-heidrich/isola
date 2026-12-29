#include "Liquid.hpp"
#include "../BuiltInPresets.hpp"
#include "../Diagnostics.hpp"
#include "../Globals.hpp"

#include <GLES3/gl32.h>
#include <cmath>
#include <drm_fourcc.h>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <unordered_map>

namespace Liquid {

namespace {

const char* const PYRAMID_FRAG =
#include "pyramid.frag.inc"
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

SProgram g_pyramid, g_window, g_layer;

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
    // HDR composites in linear light where 1.0 is 80 nits
    const auto space  = g_pHyprRenderer->workBufferImageDescription(ctx);
    const bool linear = space && space->value().transferFunction == NColorManagement::CM_TRANSFER_FUNCTION_EXT_LINEAR;
    float      white  = 0.0f;
    if (linear && monitor) {
        const auto sdr = g_pHyprRenderer->getCMSettings(ctx, NColorManagement::DEFAULT_SRGB_IMAGE_DESCRIPTION, space, nullptr, true, monitor->m_sdrMinLuminance,
                                                        monitor->m_sdrMaxLuminance, false);
        white          = std::max(sdr.srcTFRange.max * sdr.sdrBrightnessMultiplier / std::max(sdr.dstTFRange.max, 1.0f), 0.1f);
    }
    glUniform1f(at("white"), white);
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

void destroy() {
    for (auto* program : {&g_pyramid, &g_window, &g_layer}) {
        if (program->shader)
            program->shader->destroy();
        *program = {};
    }
}

} // namespace Liquid
