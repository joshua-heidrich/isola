#include "Terminal.hpp"
#include "Kit.hpp"
#include "../Diagnostics.hpp"
#include "../GlassDecoration.hpp"
#include "../Globals.hpp"
#include "../PluginConfig.hpp"
#include "../RenderGuards.hpp"

#include <algorithm>
#include <cmath>
#include <drm_fourcc.h>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowMetadata.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/render/OpenGL.hpp>

namespace Liquid::Terminal {

using namespace Kit;

namespace {

const char* const FRAG =
#include "terminal.frag.inc"
    ;
// The ground: whichever corner is barest. One of them can lie under a tab bar
const char* const VERT = R"GLSL(#version 300 es
precision highp float;
uniform mat3 proj;
uniform sampler2D tex;
uniform vec2 texPx;
in vec2 pos;
in vec2 texcoord;
out vec2 v_texcoord;
flat out vec4 ground;

void main() {
    gl_Position = vec4(proj * vec3(pos, 1.0), 1.0);
    v_texcoord  = texcoord;
    ivec2 far   = ivec2(texPx) - 3;
    ground      = texelFetch(tex, ivec2(2), 0);
    vec4 others[3] = vec4[3](texelFetch(tex, ivec2(far.x, 2), 0), texelFetch(tex, ivec2(2, far.y), 0), texelFetch(tex, far, 0));
    for (int i = 0; i < 3; i++)
        if (others[i].a < ground.a - 0.004) ground = others[i];
}
)GLSL";

SProgram g_draw, g_tone;

struct STones {
    SP<Render::IFramebuffer> pane, ink;
    uint64_t                 taken = 0;
    float                    light = -1.0f, white = -1.0f;
};
std::unordered_map<MONITORID, STones> g_tones;

bool compileAll() {
    return compile(g_draw, FRAG, nullptr, VERT) && compile(g_tone, FRAG, "TONE");
}

// The pane and the light in its type depend on the place on the screen alone
bool tone(STones& tones, const Milk::SWallpaper& wall, const Vector2D& frame, float light, float white) {
    const int width = std::max(static_cast<int>(frame.x) / 8, 1), height = std::max(static_cast<int>(frame.y) / 8, 1);
    if (tones.pane && tones.pane->m_size == Vector2D{width, height} && tones.taken == wall.taken && tones.light == light && tones.white == white)
        return true;
    if (!allocate(tones.pane, width, height, DRM_FORMAT_ABGR16161616F) || !allocate(tones.ink, width, height, DRM_FORMAT_ABGR16161616F))
        return false;

    scissorOff();
    g_pHyprRenderer->blend(false);
    auto shader = g_pHyprOpenGL->useShader(g_tone.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    g_pHyprOpenGL->setViewport(0, 0, width, height);
    glUniform1i(g_tone.at("wallDeep"), 0);
    glUniform1i(g_tone.at("lightTex"), 1);
    glUniform1f(g_tone.at("white"), white);
    glUniform1f(g_tone.at("light"), light);
    glUniform2f(g_tone.at("frame"), frame.x, frame.y);
    glUniform4f(g_tone.at("wallMap"), -wall.map.srcX0 / wall.map.fullWidth, -wall.map.srcY0 / wall.map.fullHeight, 1.0f / wall.map.fullWidth, 1.0f / wall.map.fullHeight);
    for (int ink = 0; ink < 2; ink++) {
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(ink ? tones.ink : tones.pane));
        bindTexture(0, wall.deep->getTexture());
        bindTexture(1, wall.light->getTexture());
        glUniform1i(g_tone.at("ink"), ink);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    }
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
    tones.taken = wall.taken;
    tones.light = light;
    tones.white = white;
    return true;
}

class CTerminalElement : public IPassElement {
  public:
    CTerminalElement(UP<IPassElement> surface, bool dark) : m_surface(std::move(surface)), m_dark(dark) {}

    std::vector<UP<IPassElement>> draw(Render::CRenderContext& ctx) override {
        std::vector<UP<IPassElement>> usual;
        if (!paint(ctx))
            usual.emplace_back(std::move(m_surface));
        return usual;
    }
    void discard(Render::CRenderContext& ctx) override {
        if (m_surface)
            m_surface->discard(ctx);
    }
    bool                needsLiveBlur(Render::CRenderContext&) override { return false; }
    bool                needsPrecomputeBlur(Render::CRenderContext&) override { return false; }
    std::optional<CBox> boundingBox(Render::CRenderContext& ctx) override { return m_surface ? m_surface->boundingBox(ctx) : std::nullopt; }
    CRegion             opaqueRegion(Render::CRenderContext& ctx) override {
        const auto& data    = surface().m_data;
        const auto  monitor = data.pMonitor.lock();
        // What lies under it is wanted for the wallpaper, until that is taken
        if (!monitor || data.fadeAlpha < 1.0f || !Milk::wallpaper(monitor->m_id))
            return {};
        CBox box = surface().getTexBox();
        box.expand(-std::ceil(data.dontRound ? 0.0 : data.rounding / monitor->m_scale) - 1.0);
        return box.w > 0 && box.h > 0 ? CRegion(box) : CRegion{};
    }
    const char*      passName() override { return "CGlassTerminalElement"; }
    ePassElementType type() override { return EK_CUSTOM; }

  private:
    UP<IPassElement> m_surface;
    bool             m_dark;

    CSurfacePassElement& surface() { return *static_cast<CSurfacePassElement*>(m_surface.get()); }

    bool paint(Render::CRenderContext& ctx) {
        const SCheck check("terminal");
        const auto&  data    = surface().m_data;
        const auto   monitor = ctx.m_data.pMonitor.lock();
        const auto   target  = ctx.m_data.currentFB;
        if (!monitor || !target || !data.texture || data.texture->m_type != Render::TEXTURE_RGBA || !compileAll())
            return false;
        const auto* wall = Milk::wallpaper(monitor->m_id);
        if (!wall || !wall->deep || !wall->sharp)
            return false; // taken with the next frame, which is on its way

        CBox box = surface().getTexBox();
        box.scale(monitor->m_scale);
        box.round();
        CRegion damage = ctx.m_data.damage.copy().intersect(box);
        if (!data.clipBox.empty())
            damage.intersect(data.clipBox);
        const float scale = monitor->m_scale > 0.0f ? monitor->m_scale : 1.0f, white = linearWhite(ctx), light = m_dark ? 0.0f : 1.0f;
        if (!damage.empty()) {
            Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::ApplyGlassEffect);
            Diagnostics::recordWindowGlassDraw(monitor->m_id);
            auto& tones = g_tones[monitor->m_id];
            if (!tone(tones, *wall, wall->sharp->m_size, light, white))
                return false;

            g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(target));
            g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(target->m_size.x), static_cast<int>(target->m_size.y));
            Mat3x3 matrix = g_pHyprRenderer->projectBoxToTarget(ctx, box);
            matrix.transpose();
            auto shader = g_pHyprOpenGL->useShader(g_draw.shader);
            shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, matrix.getMatrix());

            bindTexture(0, data.texture);
            bindTexture(1, tones.pane->getTexture());
            bindTexture(2, tones.ink->getTexture());
            bindTexture(3, wall->sharp->getTexture(), GL_LINEAR_MIPMAP_LINEAR);
            g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);
            glUniform1i(g_draw.at("tex"), 0);
            glUniform1i(g_draw.at("paneTex"), 1);
            glUniform1i(g_draw.at("inkTex"), 2);
            glUniform1i(g_draw.at("wallTex"), 3);

            // While it is resized its picture has the old size: that stays as it is, from the corner on.
            // Only a picture made for another scale is stretched
            const auto& px = data.texture->m_size;
            Vector2D    stretch{1.0, 1.0};
            if (const auto made = data.surface ? data.surface->m_current.size * monitor->m_scale : box.size(); made.x > 1.0 && made.y > 1.0 &&
                (std::abs(px.x - made.x) > 2.0 || std::abs(px.y - made.y) > 2.0))
                stretch = px / made;
            glUniform2f(g_draw.at("sizePx"), box.w, box.h);
            glUniform2f(g_draw.at("origin"), box.x, box.y);
            glUniform2f(g_draw.at("frame"), target->m_size.x, target->m_size.y);
            glUniform2f(g_draw.at("texPx"), px.x, px.y);
            glUniform2f(g_draw.at("stretch"), stretch.x, stretch.y);
            glUniform1f(g_draw.at("scale"), scale);
            glUniform1f(g_draw.at("radius"), data.dontRound ? 0.0f : static_cast<float>(data.rounding));
            glUniform1f(g_draw.at("power"), std::max(data.roundingPower, 1.0f));
            glUniform1f(g_draw.at("fade"), std::clamp(data.fadeAlpha, 0.0f, 1.0f));
            // decoration:inactive_opacity: a pane stays a pane, its type steps back a little
            glUniform1f(g_draw.at("quiet"), std::clamp((1.0f - data.alpha) * 10.0f, 0.0f, 1.0f));
            glUniform1f(g_draw.at("light"), light);
            glUniform1f(g_draw.at("white"), white);
            // terminal_ink in scripts/lib.sh
            if (m_dark)
                glUniform3f(g_draw.at("code"), 0xf1 / 255.0f, 0xf3 / 255.0f, 0xf0 / 255.0f);
            else
                glUniform3f(g_draw.at("code"), 0x10 / 255.0f, 0x12 / 255.0f, 0x0f / 255.0f);

            glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
            g_pHyprRenderer->blend(true);
            double pixels = 0.0;
            damage.forEachRect([&](const auto& r) {
                g_pHyprOpenGL->scissor(ctx, CBox(r.x1, r.y1, r.x2 - r.x1, r.y2 - r.y1), ctx.m_data.transformDamage);
                glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
                pixels += static_cast<double>(r.x2 - r.x1) * (r.y2 - r.y1);
            });
            glBindVertexArray(0);
            g_pHyprOpenGL->scissor(ctx, nullptr);
            Diagnostics::recordGlassPixels(monitor->m_id, pixels);
        }
        // As Hyprland does after it has drawn a surface: the terminal waits for it
        if (!ctx.m_blockSurfaceFeedback && data.surface)
            data.surface->presentFeedback(data.when, monitor);
        return true;
    }
};

bool listed(const std::string& classes, const std::string& name) {
    for (size_t from = 0; from < classes.size();) {
        const size_t to   = std::min(classes.find(',', from), classes.size());
        size_t       a = from, b = to;
        while (a < b && classes[a] == ' ') a++;
        while (b > a && classes[b - 1] == ' ') b--;
        if (b > a && classes.compare(a, b - a, name) == 0)
            return true;
        from = to + 1;
    }
    return false;
}

} // namespace

bool takes(const PHLWINDOW& window) {
    const auto& config = g_pGlobalState->config;
    if (!window || !Milk::enabled())
        return false;
    const auto classes = readStringConfig(config.terminals);
    if (classes.empty() || g_draw.failed || g_tone.failed || !listed(std::string(classes), window->metadata().appID()))
        return false;
    const auto* decoration = glassDecorationFor(window);
    return decoration && decoration->isGlassEnabled();
}

UP<IPassElement> replace(UP<IPassElement>& element) {
    const auto& data    = static_cast<CSurfacePassElement*>(element.get())->m_data;
    const auto  monitor = data.pMonitor.lock();
    if (!data.mainSurface || data.popup || !data.pWindow || !data.texture || !monitor || !takes(data.pWindow))
        return nullptr;
    auto& ctx = g_pHyprRenderer->context();
    if (RenderGuards::isForeignRender(ctx) && !ctx.m_renderingSnapshot)
        return nullptr;
    Milk::want(monitor);
    return makeUnique<CTerminalElement>(std::move(element), glassDecorationFor(data.pWindow)->isThemeDark());
}

void forget(MONITORID monitor) {
    g_tones.erase(monitor);
}

void destroy() {
    for (auto* program : {&g_draw, &g_tone}) {
        if (program->shader)
            program->shader->destroy();
        *program = {};
    }
    g_tones.clear();
}

} // namespace Liquid::Terminal
