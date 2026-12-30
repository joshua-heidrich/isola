#include "Terminal.hpp"
#include "Kit.hpp"
#include "../Diagnostics.hpp"
#include "../GlassDecoration.hpp"
#include "../Globals.hpp"
#include "../PluginConfig.hpp"
#include "../RenderGuards.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <drm_fourcc.h>
#include <sstream>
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
uniform sampler2D lightTex;
uniform float light;
flat out vec3 one, two;
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

// A color of the wallpaper as type to be read: like a headline (milk.frag), not as strong
vec3 air(vec3 c, vec3 mean) {
    float y = dot(c, LUMA), ym = dot(mean, LUMA);
    vec3  hue = (c - y) / max(y, 0.12), all = (mean - ym) / max(ym, 0.12);
    float wide = max(hue.r, max(hue.g, hue.b)) - min(hue.r, min(hue.g, hue.b));
    hue = mix(all * 0.7, hue, smoothstep(0.04, 0.22, wide));
    wide = max(hue.r, max(hue.g, hue.b)) - min(hue.r, min(hue.g, hue.b));
    hue *= min(1.6, mix(0.44, 0.85, light) / max(wide, 1e-3));
    float tone = light > 0.5 ? mix(0.20, 0.27, y) : mix(0.84, 0.93, smoothstep(0.15, 0.85, y));
    vec3  to = clamp(tone + hue * tone, 0.0, 1.0), l = to * to;
    // 7.4 : 1 on the brightest pane there is (in light: on the darkest)
    float is = dot(l, LUMA), least = 0.665, most = 0.052;
    if (light > 0.5) return is > most ? sqrt(l * most / is) : to;
    return is < least ? sqrt(mix(l, vec3(1.0), (least - is) / (1.0 - is))) : to;
}

void main() {
    // (a little further apart than they are)
    vec3 a = texelFetch(lightTex, ivec2(3, 0), 0).rgb, b = texelFetch(lightTex, ivec2(4, 0), 0).rgb, mean = texelFetch(lightTex, ivec2(1, 0), 0).rgb;
    one = air(max(a - 0.22 * (b - a), 0.0), mean);
    two = air(max(b + 0.22 * (b - a), 0.0), mean);
    gl_Position = vec4(proj * vec3(pos, 1.0), 1.0);
    v_texcoord  = texcoord;
    ivec2 far   = ivec2(texPx) - 3;
    ground      = texelFetch(tex, ivec2(2), 0);
    vec4 others[3] = vec4[3](texelFetch(tex, ivec2(far.x, 2), 0), texelFetch(tex, ivec2(2, far.y), 0), texelFetch(tex, far, 0));
    for (int i = 0; i < 3; i++)
        if (others[i].a < ground.a - 0.004) ground = others[i];
}
)GLSL";

SProgram g_draw, g_tone, g_map;

struct STones {
    SP<Render::IFramebuffer> pane, map;
    uint64_t                 taken = 0;
    float                    light = -1.0f, white = -1.0f;
};
std::unordered_map<MONITORID, STones> g_tones;

bool compileAll() {
    return compile(g_draw, FRAG, nullptr, VERT) && compile(g_tone, FRAG, "TONE") && compile(g_map, FRAG, "MAP", VERT);
}

// The colors of cells which are dyed glass: "#ffb074 #28292b=#ffb074", what the terminal paints
// and, if that is only a mark, what it stands for
struct SDyes {
    std::string          said;
    std::vector<GLfloat> from, to;
} g_dyes;

void readDyes() {
    const auto said = readStringConfig(g_pGlobalState->config.terminalDyes);
    if (said == g_dyes.said)
        return;
    g_dyes = {std::string(said), {}, {}};
    const auto color = [](const std::string& word, std::vector<GLfloat>& into) {
        unsigned rgb = 0;
        if (word.size() != 7 || std::sscanf(word.c_str(), "#%6x", &rgb) != 1)
            return false;
        for (const int shift : {16, 8, 0})
            into.push_back(static_cast<float>(rgb >> shift & 255) / 255.0f);
        return true;
    };
    std::istringstream words(g_dyes.said);
    for (std::string word; words >> word && g_dyes.from.size() < 48;) {
        const auto equals = word.find('=');
        if (!color(word.substr(0, equals), g_dyes.from))
            continue;
        if (equals == std::string::npos || !color(word.substr(equals + 1), g_dyes.to))
            color(word.substr(0, equals), g_dyes.to);
    }
}

// The pane depends on the place on the screen alone
bool tone(STones& tones, const Milk::SWallpaper& wall, const Vector2D& frame, float light, float white, float black, bool pieces) {
    const int width = std::max(static_cast<int>(frame.x) / 8, 1), height = std::max(static_cast<int>(frame.y) / 8, 1);
    if (tones.pane && tones.pane->m_size == Vector2D{width, height} && tones.taken == wall.taken && tones.light == light && tones.white == white)
        return true;
    if (!allocate(tones.pane, width, height, DRM_FORMAT_ABGR16161616F))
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
    glUniform1f(g_tone.at("black"), black);
    glUniform1i(g_tone.at("pieces"), pieces);
    glUniform1f(g_tone.at("light"), light);
    glUniform2f(g_tone.at("frame"), frame.x, frame.y);
    glUniform4f(g_tone.at("wallMap"), -wall.map.srcX0 / wall.map.fullWidth, -wall.map.srcY0 / wall.map.fullHeight, 1.0f / wall.map.fullWidth, 1.0f / wall.map.fullHeight);
    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(tones.pane));
    bindTexture(0, wall.deep->getTexture());
    bindTexture(1, wall.light->getTexture());
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
    tones.taken = wall.taken;
    tones.light = light;
    tones.white = white;
    return true;
}

// What both passes over the terminal have to know
void handOver(SProgram& program, const Vector2D& px, float scale, float light) {
    glUniform1i(program.at("tex"), 0);
    glUniform1i(program.at("lightTex"), 2);
    glUniform2f(program.at("texPx"), px.x, px.y);
    glUniform1f(program.at("scale"), scale);
    glUniform1f(program.at("light"), light);
    readDyes();
    glUniform1i(program.at("dyeCount"), static_cast<GLint>(g_dyes.from.size() / 3));
    if (!g_dyes.from.empty()) {
        glUniform3fv(program.at("dyes"), static_cast<GLsizei>(g_dyes.from.size() / 3), g_dyes.from.data());
        glUniform3fv(program.at("dyesTo"), static_cast<GLsizei>(g_dyes.to.size() / 3), g_dyes.to.data());
    }
    // terminal_ink in scripts/lib.sh
    if (light < 0.5f)
        glUniform3f(program.at("code"), 0xf1 / 255.0f, 0xf3 / 255.0f, 0xf0 / 255.0f);
    else
        glUniform3f(program.at("code"), 0x10 / 255.0f, 0x12 / 255.0f, 0x0f / 255.0f);
}

// Which ground is where, at a quarter of the size: `part` of the terminal's picture, px. One map
// serves all windows of a monitor, each fills in what it is about to read
bool map(STones& tones, const Vector2D& frame, const SP<Render::ITexture>& picture, const Milk::SWallpaper& wall, const CBox& part, float scale, float light) {
    const auto&    px   = picture->m_size;
    const Vector2D all  = {std::ceil(px.x / 4.0), std::ceil(px.y / 4.0)};
    const Vector2D had  = tones.map ? tones.map->m_size : Vector2D{};
    if (!allocate(tones.map, static_cast<int>(std::max({had.x, all.x, std::ceil(frame.x / 4.0)})), static_cast<int>(std::max({had.y, all.y, std::ceil(frame.y / 4.0)})), DRM_FORMAT_ABGR8888))
        return false;
    // (the shader looks at the next ones as well)
    const int left = std::clamp(static_cast<int>(std::floor(part.x / 4.0)) - 2, 0, static_cast<int>(all.x)), top = std::clamp(static_cast<int>(std::floor(part.y / 4.0)) - 2, 0, static_cast<int>(all.y)),
              right = std::clamp(static_cast<int>(std::ceil((part.x + part.w) / 4.0)) + 2, left, static_cast<int>(all.x)), bottom = std::clamp(static_cast<int>(std::ceil((part.y + part.h) / 4.0)) + 2, top, static_cast<int>(all.y));
    if (right == left || bottom == top)
        return true;

    scissorOff();
    g_pHyprRenderer->blend(false);
    auto shader = g_pHyprOpenGL->useShader(g_map.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    handOver(g_map, px, scale, light);
    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(tones.map));
    g_pHyprOpenGL->setViewport(left, top, right - left, bottom - top);
    bindTexture(0, picture);
    bindTexture(2, wall.light->getTexture(), GL_NEAREST);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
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
        const float scale = monitor->m_scale > 0.0f ? monitor->m_scale : 1.0f, light = m_dark ? 0.0f : 1.0f;
        float       black = 0.0f;
        bool        pieces = false;
        const float white = linearWhite(ctx, &black, &pieces);
        if (!damage.empty()) {
            Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::ApplyGlassEffect);
            Diagnostics::recordWindowGlassDraw(monitor->m_id);
            auto& tones = g_tones[monitor->m_id];
            if (!tone(tones, *wall, wall->sharp->m_size, light, white, black, pieces))
                return false;

            // While it is resized its picture has the old size: that stays as it is, from the corner on.
            // Only a picture made for another scale is stretched
            const auto& px = data.texture->m_size;
            Vector2D    stretch{1.0, 1.0};
            if (const auto made = data.surface ? data.surface->m_current.size * monitor->m_scale : box.size(); made.x > 1.0 && made.y > 1.0 &&
                (std::abs(px.x - made.x) > 2.0 || std::abs(px.y - made.y) > 2.0))
                stretch = px / made;

            const auto part = damage.getExtents();
            if (!map(tones, wall->sharp->m_size, data.texture, *wall, CBox((part.x - box.x) * stretch.x, (part.y - box.y) * stretch.y, part.w * stretch.x, part.h * stretch.y), scale, light))
                return false;

            g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(target));
            g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(target->m_size.x), static_cast<int>(target->m_size.y));
            Mat3x3 matrix = g_pHyprRenderer->projectBoxToTarget(ctx, box);
            matrix.transpose();
            auto shader = g_pHyprOpenGL->useShader(g_draw.shader);
            shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, matrix.getMatrix());

            bindTexture(0, data.texture);
            bindTexture(1, tones.pane->getTexture());
            bindTexture(2, wall->light->getTexture(), GL_NEAREST);
            bindTexture(3, wall->sharp->getTexture(), GL_LINEAR_MIPMAP_LINEAR);
            bindTexture(4, tones.map->getTexture(), GL_NEAREST);
            g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);
            glUniform1i(g_draw.at("paneTex"), 1);
            glUniform1i(g_draw.at("wallTex"), 3);

            glUniform2f(g_draw.at("sizePx"), box.w, box.h);
            glUniform2f(g_draw.at("origin"), box.x, box.y);
            glUniform2f(g_draw.at("frame"), target->m_size.x, target->m_size.y);
            glUniform2f(g_draw.at("stretch"), stretch.x, stretch.y);
            glUniform1f(g_draw.at("radius"), data.dontRound ? 0.0f : static_cast<float>(data.rounding));
            glUniform1f(g_draw.at("power"), std::max(data.roundingPower, 1.0f));
            glUniform1f(g_draw.at("fade"), std::clamp(data.fadeAlpha, 0.0f, 1.0f));
            // decoration:inactive_opacity: a pane stays a pane, its type steps back a little
            glUniform1f(g_draw.at("quiet"), std::clamp((1.0f - data.alpha) * 10.0f, 0.0f, 1.0f));
            glUniform1f(g_draw.at("white"), white);
            glUniform1f(g_draw.at("black"), black);
            glUniform1i(g_draw.at("pieces"), pieces);
            handOver(g_draw, px, scale, light);
            glUniform1i(g_draw.at("mapTex"), 4);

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

// The windows drawn like this, and in which scheme. One that closes has lost its decoration (and
// maybe its client) when Hyprland keeps its last picture to fade it out: that is milk glass still
struct SSeen {
    PHLWINDOWREF window;
    bool         dark;
};
std::vector<SSeen> g_seen;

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
    if (classes.empty() || g_draw.failed || g_tone.failed || g_map.failed || !listed(std::string(classes), window->metadata().appID()))
        return false;
    const auto* decoration = glassDecorationFor(window);
    return decoration && decoration->isGlassEnabled();
}

UP<IPassElement> replace(UP<IPassElement>& element) {
    const auto& data    = static_cast<CSurfacePassElement*>(element.get())->m_data;
    const auto  monitor = data.pMonitor.lock();
    if (!data.mainSurface || data.popup || !data.pWindow || !data.texture || !monitor)
        return nullptr;
    auto& ctx = g_pHyprRenderer->context();
    if (RenderGuards::isForeignRender(ctx) && !ctx.m_renderingSnapshot)
        return nullptr;
    const auto seen = std::ranges::find_if(g_seen, [&](const auto& one) { return one.window == data.pWindow; });
    bool       dark = false;
    if (takes(data.pWindow)) {
        dark = glassDecorationFor(data.pWindow)->isThemeDark();
        if (seen != g_seen.end())
            seen->dark = dark;
        else {
            std::erase_if(g_seen, [](const auto& one) { return one.window.expired(); });
            g_seen.push_back({data.pWindow, dark});
        }
    } else if (seen != g_seen.end() && ctx.m_renderingSnapshot && !glassDecorationFor(data.pWindow) && Milk::enabled())
        dark = seen->dark;
    else
        return nullptr;
    Milk::want(monitor);
    return makeUnique<CTerminalElement>(std::move(element), dark);
}

void forget(MONITORID monitor) {
    g_tones.erase(monitor);
}

void destroy() {
    for (auto* program : {&g_draw, &g_tone, &g_map}) {
        if (program->shader)
            program->shader->destroy();
        *program = {};
    }
    g_tones.clear();
    g_seen.clear();
}

} // namespace Liquid::Terminal
