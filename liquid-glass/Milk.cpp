#include "Milk.hpp"
#include "Kit.hpp"
#include "../Diagnostics.hpp"
#include "../Globals.hpp"
#include "../RenderGuards.hpp"
#include "../WindowGeometry.hpp"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <drm_fourcc.h>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/view/LayerSurface.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopTimer.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>
#include <hyprland/src/state/MonitorState.hpp>

namespace Liquid::Milk {

using namespace Kit;

namespace {

const char* const MILK_FRAG =
#include "milk.frag.inc"
    ;
// What is half there cannot be read: a picture at half its strength is type to the letter. So the
// shell paints all of it at full strength, also on its way, and says in the corner of its surface
// how far it is (Arrival.qml): an opaque mark, 8 logical px, red the milk, green what is on it, blue
// the pictures. Where the mark is, milk.frag draws what belongs there
const char* const MILK_VERT = R"GLSL(#version 300 es
precision highp float;
uniform mat3 proj;
uniform sampler2D drawnTex;
uniform float fade;          // the layer's own alpha
in vec2 pos;
in vec2 texcoord;
out vec2 v_texcoord;
flat out highp float faded;
flat out highp vec4 way;

void main() {
    gl_Position = vec4(proj * vec3(pos, 1.0), 1.0);
    v_texcoord  = texcoord;
    faded       = fade;
    vec4 mark   = texelFetch(drawnTex, ivec2(3), 0) / fade;
    way         = mark.a > 0.99 ? vec4(mark.rgb, 1.0) : vec4(1.0, 1.0, 1.0, 0.0);
}
)GLSL";
const char* const LIGHT_FRAG =
#include "light.frag.inc"
    ;

const char* const PROFILE_FRAG =
#include "profile.frag.inc"
    ;

SProgram g_milk, g_bare, g_film, g_tone, g_light, g_profile;

using Clock = std::chrono::steady_clock;

struct SWall {
    SWallpaper        picture;
    bool              due      = true;
    bool              animated = false;
    bool              missed   = true; // it changed while nothing showed it
    bool              open     = false; // the tone of the glass is still on its way to the picture
    int               steps    = 0;     // left of that way, once the picture stands still
    float             share = 1.0f, choice = 1.0f; // of the capture queued: how far tone and choice go to the new one
    Clock::time_point since, last, taken; // it moves since, last did, was last captured
    uint64_t          layers = 0; // which stood behind the windows when it was taken
    uint64_t          frame  = 0, wanted = 0;
};
std::unordered_map<MONITORID, SWall> g_walls;
SP<CEventLoopTimer>                  g_rest; // for the way that is left when nothing draws any more

// A wallpaper that moves for longer than this is a video. Until then the glass keeps close to it
// (one that changes into another takes about three seconds)
constexpr float VIDEO = 4.0f;
// What was chosen from it stays, also when it is paused
constexpr float SETTLED = 12.0f;
constexpr int   STEPS   = 10;

float seconds(Clock::duration span) { return std::chrono::duration<float>(span).count(); }

void again(std::chrono::milliseconds delay) {
    if (!g_rest) {
        g_rest = makeShared<CEventLoopTimer>(
            delay,
            [](SP<CEventLoopTimer>, void*) {
                for (const auto& monitor : State::monitorState()->monitors())
                    if (const auto it = g_walls.find(monitor->m_id); it != g_walls.end() && (it->second.due || it->second.open))
                        g_pHyprRenderer->damageMonitor(monitor);
            },
            nullptr);
        g_pEventLoopManager->addTimer(g_rest);
    } else
        g_rest->updateTimeout(delay);
}

// The next drawing goes only `share` of the way from what is there to what it draws
void partly(float share) {
    glEnable(GL_BLEND);
    glBlendColor(0.0f, 0.0f, 0.0f, share);
    glBlendFunc(GL_CONSTANT_ALPHA, GL_ONE_MINUS_CONSTANT_ALPHA);
}
void wholly() {
    glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    g_pHyprRenderer->blend(false);
}
std::array<SP<Render::IFramebuffer>, 2> g_between; // of soften(), of no use after it
SP<Render::IFramebuffer>                g_plain;   // of draw(), too

bool                                      compileAll() {
    return compile(g_milk, MILK_FRAG, nullptr, MILK_VERT) && compile(g_bare, MILK_FRAG, "BARE", MILK_VERT) &&
        compile(g_film, MILK_FRAG, "FILM", MILK_VERT) && compile(g_tone, MILK_FRAG, "TONE") && compile(g_light, LIGHT_FRAG, nullptr) &&
        compile(g_profile, PROFILE_FRAG, nullptr);
}

// Framebuffer px -> UV of what was sampled: offset, scale
std::array<float, 4> mapOf(const GlassRenderer::SSampleMap& map) {
    return {static_cast<float>(-map.srcX0) / map.fullWidth, static_cast<float>(-map.srcY0) / map.fullHeight, 1.0f / map.fullWidth, 1.0f / map.fullHeight};
}

// The small passes, only around what changed
bool film(Render::CRenderContext& ctx, const SDraw& data, const CRegion& damage, float scale, float light, float white) {
    const SCheck check("milk film");
    auto&     f = data.film;
    const int w = static_cast<int>(data.box.w), h = static_cast<int>(data.box.h);
    const auto at = [](int size, int by) { return std::max((size + by - 1) / by, 1); };
    const bool fresh = f.box != data.box || !f.quarter;
    if (!allocate(f.profile, 64, 39, DRM_FORMAT_ABGR16161616F) || !allocate(f.quarter, at(w, 4), at(h, 4), DRM_FORMAT_ABGR8888) || !allocate(f.eighth, at(w, 8), at(h, 8), DRM_FORMAT_ABGR8888) ||
        !allocate(f.between, at(w, 16), at(h, 16), DRM_FORMAT_ABGR16161616F) || !allocate(f.far, at(w, 16), at(h, 16), DRM_FORMAT_ABGR16161616F) ||
        !allocate(f.line, at(w, 16), at(h, 16), DRM_FORMAT_ABGR16161616F) || !allocate(f.middle, at(w, 16), at(h, 16), DRM_FORMAT_ABGR16161616F) || !allocate(f.pane, at(w, 8), at(h, 8), DRM_FORMAT_ABGR16161616F) ||
        !allocate(f.chip, at(w, 8), at(h, 8), DRM_FORMAT_ABGR16161616F))
        return false;
    f.box = data.box;

    // Past its bounds the layer is empty, whatever it left there: a closing island says that it is smaller
    // a frame before it is, and nothing draws that rest again. The passes look further than those bounds,
    // and would go on throwing its shadow, cut off where the bounds are
    CRegion region = fresh ? CRegion(data.box) : damage.copy().add(f.parts.copy().subtract(data.parts));
    CRegion rest   = region.copy().expand(16.0 * std::max(scale, 1.0f)).intersect(data.box).subtract(data.parts);
    f.parts        = data.parts;
    if (!rest.empty()) {
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(data.drawn));
        glClearColor(0.0f, 0.0f, 0.0f, 0.0f);
        rest.forEachRect([&](const auto& r) {
            g_pHyprOpenGL->scissor(ctx, CBox(r.x1, r.y1, r.x2 - r.x1, r.y2 - r.y1), false);
            glClear(GL_COLOR_BUFFER_BIT);
        });
    }
    CRegion source = region.copy().expand(16.0 * std::max(scale, 1.0f)).intersect(data.box).add(CBox{0, 0, 260.0 * scale, 8.0 * scale}); // MILK_VERT and GlassMap
    region.translate(-data.box.pos());

    scissorOff();
    g_pHyprRenderer->blend(false);
    auto shader = g_pHyprOpenGL->useShader(g_film.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glUniform1i(g_film.at("drawnTex"), 0);
    glUniform1i(g_film.at("tex"), 0);
    glUniform1i(g_film.at("farTex"), 1);
    glUniform1f(g_film.at("fade"), std::max(data.alpha, 0.01f));
    glUniform1f(g_film.at("white"), white);
    glUniform1f(g_film.at("sheet"), data.sheet ? 1.0f : 0.0f);
    glUniform1f(g_film.at("reach"), scale);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));

    const auto into = [&](const SP<Render::IFramebuffer>& to) {
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(to->m_size.x), static_cast<int>(to->m_size.y));
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(to));
    };
    if (white > 0.0f) {
        if (!allocate(g_plain, static_cast<int>(data.drawn->m_size.x), static_cast<int>(data.drawn->m_size.y), DRM_FORMAT_ABGR8888))
            return false;
        into(g_plain);
        bindTexture(0, data.drawn->getTexture());
        glUniform1i(g_film.at("mode"), 7);
        float black = 0.0f;
        bool pieces = false;
        linearWhite(ctx, &black, &pieces);
        glUniform1f(g_film.at("black"), black);
        glUniform1i(g_film.at("pieces"), pieces);
        source.forEachRect([&](const auto& r) {
            g_pHyprOpenGL->scissor(ctx, CBox(r.x1, r.y1, r.x2 - r.x1, r.y2 - r.y1), false);
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        });
    }
    const auto drawn = white > 0.0f ? g_plain : data.drawn;
    const auto fill = [&](int cell, double grow) {
        region.copy().expand(grow).intersect(CBox{0, 0, data.box.w, data.box.h}).forEachRect([&](const auto& r) {
            const double x = std::floor(static_cast<double>(r.x1) / cell), y = std::floor(static_cast<double>(r.y1) / cell);
            g_pHyprOpenGL->scissor(ctx, CBox(x, y, std::ceil(static_cast<double>(r.x2) / cell) - x, std::ceil(static_cast<double>(r.y2) / cell) - y), false);
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        });
    };
    const auto pass = [&](int mode, const SP<Render::IFramebuffer>& from, const SP<Render::IFramebuffer>& to, int cell, double grow) {
        into(to);
        bindTexture(0, from->getTexture());
        glUniform1i(g_film.at("mode"), mode);
        glUniform2f(g_film.at("texel"), 1.0f / from->m_size.x, 1.0f / from->m_size.y);
        glUniform2f(g_film.at("uvScale"), to->m_size.x * cell / from->m_size.x, to->m_size.y * cell / from->m_size.y);
        fill(cell, grow);
    };
    // The box starts at the framebuffer's corner or the drawing is read from there on
    glUniform2f(g_film.at("uvOffset"), data.box.x / data.drawn->m_size.x, data.box.y / data.drawn->m_size.y);
    pass(0, drawn, f.quarter, 4, 8);
    pass(1, f.quarter, f.eighth, 8, 16);
    pass(2, f.eighth, f.between, 16, 32);
    pass(3, f.between, f.far, 16, 64);
    pass(4, f.far, f.line, 16, 400);
    bindTexture(1, f.far->getTexture());
    pass(8, f.line, f.middle, 16, 400);

    // Geometry can change even on an already toned sheet. Read it on
    // the GPU with the same fade and colour conversion as the layer itself.
    scissorOff();
    into(f.profile);
    shader = g_pHyprOpenGL->useShader(g_profile.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    bindTexture(0, drawn->getTexture());
    bindTexture(1, data.wall.sharp->getTexture(), GL_LINEAR_MIPMAP_LINEAR);
    glUniform1i(g_profile.at("drawnTex"), 0);
    glUniform1i(g_profile.at("wallTex"), 1);
    glUniform1f(g_profile.at("sheet"), data.sheet ? 1.0f : 0.0f);
    glUniform1f(g_profile.at("scale"), scale);
    glUniform1f(g_profile.at("white"), white);
    glUniform1f(g_profile.at("fade"), std::max(data.alpha, 0.01f));
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);

    if (data.sheet && !fresh && f.toned == data.wall.taken && f.light == light && f.white == white) {
        g_pHyprOpenGL->scissor(ctx, nullptr);
        glBindVertexArray(0);
        g_pHyprRenderer->blend(true);
        return true;
    }
    if (data.sheet)
        region = CRegion{0, 0, w, h};
    f.toned = data.sheet ? data.wall.taken : 0;
    f.light = light;
    f.white = white;

    shader = g_pHyprOpenGL->useShader(g_tone.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glUniform1i(g_tone.at("wallDeep"), 0);
    glUniform1i(g_tone.at("liveDeep"), 1);
    glUniform1i(g_tone.at("lightTex"), 2);
    glUniform1i(g_tone.at("farTex"), 3);
    glUniform2f(g_tone.at("frame"), data.drawn->m_size.x, data.drawn->m_size.y);
    glUniform1f(g_tone.at("scale"), scale);
    glUniform2f(g_tone.at("sizePx"), data.box.w, data.box.h);
    glUniform2f(g_tone.at("origin"), data.box.x, data.box.y);
    glUniform4fv(g_tone.at("wallMap"), 1, mapOf(data.wall.map).data());
    glUniform4fv(g_tone.at("liveMap"), 1, mapOf(data.live ? data.liveMap : data.wall.map).data());
    glUniform2f(g_tone.at("live"), data.live ? data.liveFrom : -1.0f, 56.0f * scale);
    glUniform1f(g_tone.at("light"), light);
    glUniform1f(g_tone.at("sheet"), data.sheet ? 1.0f : 0.0f);
    glUniform1f(g_tone.at("white"), white);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    for (int chip = 0; chip < 2; chip++) {
        into(chip ? f.chip : f.pane);
        bindTexture(0, data.wall.deep->getTexture());
        bindTexture(1, (data.live ? data.live : data.wall.deep)->getTexture());
        bindTexture(2, data.wall.light->getTexture());
        bindTexture(3, f.far->getTexture());
        glUniform1f(g_tone.at("chip"), static_cast<float>(chip));
        fill(8, 64);
    }

    g_pHyprOpenGL->scissor(ctx, nullptr);
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
    return true;
}

// `source` holds the whole monitor as it is before any window
void capture(Render::CRenderContext& ctx, const PHLMONITOR& monitor, const SP<Render::IFramebuffer>& source) {
    const SCheck check("wallpaper");
    auto& state = g_walls[monitor->m_id];
    auto& wall  = state.picture;
    if (!compileAll())
        return;

    if (!wall.sharp)
        wall.sharp = g_pHyprRenderer->createFB("isola-wallpaper");
    if (wall.sharp->m_size != source->m_size || wall.sharp->m_drmFormat != source->m_drmFormat)
        wall.sharp->alloc(static_cast<int>(source->m_size.x), static_cast<int>(source->m_size.y), source->m_drmFormat);
    const bool first = !wall.light;
    if (!wall.sharp->isAllocated() || !allocate(wall.light, 5, 1, DRM_FORMAT_ABGR16161616F))
        return;

    Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::SampleBackground);
    const int                      width = static_cast<int>(source->m_size.x), height = static_cast<int>(source->m_size.y);
    scissorOff();
    g_pHyprOpenGL->bindFramebuffer(GL_READ_FRAMEBUFFER, fbId(source));
    g_pHyprOpenGL->bindFramebuffer(GL_DRAW_FRAMEBUFFER, fbId(wall.sharp));
    glBlitFramebuffer(0, 0, width, height, 0, 0, width, height, GL_COLOR_BUFFER_BIT, GL_NEAREST);

    GlassRenderer::sampleBackground(ctx, wall.half, wall.sharp, CBox{{}, source->m_size}, wall.map, DOWNSCALE);
    buildPyramid(ctx, wall.half, wall.map, wall.pyramid, 1.0f, wall.sharp, source);
    if (!wall.pyramid.ready())
        return;
    soften(ctx, wall.pyramid, wall.deep, source, state.share);
    static uint64_t captures = 0;
    wall.taken = ++captures;

    scissorOff();
    bindTexture(0, wall.sharp->getTexture(), GL_LINEAR_MIPMAP_LINEAR);
    glGenerateMipmap(GL_TEXTURE_2D);

    state.due = false;
    if (state.choice <= 0.0f && !first)
        return;
    g_pHyprRenderer->blend(false);
    auto shader = g_pHyprOpenGL->useShader(g_light.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    g_pHyprOpenGL->setViewport(0, 0, 5, 1);
    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(wall.light));
    bindTexture(0, wall.pyramid.steps[2]->getTexture());
    glUniform1i(g_light.at("tex"), 0);
    glUniform1f(g_light.at("white"), linearWhite(ctx));
    const auto map = mapOf(wall.map);
    glUniform4f(g_light.at("map"), map[0], map[1], map[2] * width, map[3] * height);
    if (state.choice < 1.0f && !first)
        partly(state.choice);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    wholly();
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
}

// Queued before the first window. The frame it is in draws the whole screen, also what
// lies under an opaque window
class CCaptureElement : public IPassElement {
  public:
    std::vector<UP<IPassElement>> draw(Render::CRenderContext& ctx) override {
        const auto monitor = ctx.m_data.pMonitor.lock();
        const auto source  = ctx.m_data.currentFB;
        if (!g_pGlobalState || !monitor || !source)
            return {};
        capture(ctx, monitor, source);
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(source->m_size.x), static_cast<int>(source->m_size.y));
        source->bind();
        return {};
    }
    bool                needsLiveBlur(Render::CRenderContext&) override { return true; }
    bool                needsPrecomputeBlur(Render::CRenderContext&) override { return false; }
    bool                requiresFullDamage(Render::CRenderContext&) override { return true; }
    std::optional<CBox> boundingBox(Render::CRenderContext& ctx) override {
        const auto monitor = ctx.m_data.pMonitor.lock();
        return monitor ? CBox{{}, monitor->m_size} : CBox{0, 0, 1, 1};
    }
    const char*      passName() override { return "CGlassWallpaperElement"; }
    ePassElementType type() override { return EK_CUSTOM; }
};

// Something behind the windows has drawn. `other`: another layer than before
void moved(SWall& state, bool other = false) {
    const auto now = Clock::now();
    if (other || seconds(now - state.last) > 0.7f)
        state.since = now;
    state.last  = now;
    state.due   = true;
    state.steps = 0;
}

// Whether to capture in this frame, and how far the glass follows
bool step(SWall& state) {
    const auto  now   = Clock::now();
    const float age   = seconds(state.last - state.since), still = seconds(now - state.last), passed = seconds(now - state.taken);
    const bool  video = age > VIDEO;
    if (state.missed) {
        state.share = state.choice = 1.0f;
        state.missed = state.open = false;
    } else if (state.last == state.since) {
        // drawn once: another picture, or the same one again
        if (still < 0.1f) {
            again(std::chrono::milliseconds(110));
            return false;
        }
        state.share = state.choice = 1.0f;
        state.open  = false;
    } else if (still < (video ? 0.7f : 0.1f)) {
        const float every = video ? 0.125f : 0.030f, span = std::min(passed, every * 1.5f);
        again(std::chrono::milliseconds(video ? 720 : 110));
        if (passed < every)
            return false;
        state.share  = 1.0f - std::exp(-span / (video ? 1.5f : 0.25f));
        state.choice = video ? 0.0f : std::min(1.0f, span / (0.3f + age)); // the mean of all there was so far
        state.open   = true;
    } else {
        // it stands: the rest of the way, evenly
        if (state.steps == 0)
            state.steps = STEPS;
        state.share  = 1.0f / state.steps;
        state.choice = age < SETTLED ? state.share : 0.0f;
        state.open   = --state.steps > 0;
        if (state.open)
            again(std::chrono::milliseconds(40));
    }
    state.taken = now;
    return true;
}

} // namespace

bool enabled() {
    const auto& config = g_pGlobalState->config;
    return Liquid::enabled() && config.milk && **config.milk && !g_milk.failed && !g_bare.failed && !g_film.failed && !g_tone.failed && !g_light.failed && !g_profile.failed;
}

void want(PHLMONITOR monitor) {
    if (!monitor)
        return;
    auto& state = g_walls[monitor->m_id];
    // it was not taken while nothing showed it
    if (state.due && state.wanted != state.frame)
        g_pHyprRenderer->damageMonitor(monitor);
    state.wanted = state.frame;
}

void backdropChanged(PHLMONITOR monitor) {
    if (!monitor)
        return;
    if (const auto it = g_walls.find(monitor->m_id); it != g_walls.end())
        moved(it->second);
}

void queueCapture(Render::CRenderContext& ctx) {
    if (!enabled() || RenderGuards::isForeignRender(ctx) || ctx.m_renderingSnapshot || ctx.m_data.projectionType != Render::RPT_MONITOR)
        return;
    const auto monitor = ctx.m_data.pMonitor.lock();
    const auto source  = ctx.m_data.currentFB;
    if (!monitor || !source || source->m_size.x <= 0 || source->m_size.y <= 0)
        return;
    const auto it = g_walls.find(monitor->m_id);
    if (it == g_walls.end())
        return;
    auto& state = it->second;
    // a second one in the same frame (special workspace) has windows under it
    if (state.frame == g_pGlobalState->frameSerial)
        return;
    const bool shown = state.wanted == state.frame;
    state.frame      = g_pGlobalState->frameSerial;

    // Layers that come, go, move or fade commit nothing
    uint64_t layers   = 1;
    bool     animated = false;
    for (int level = 0; level < 2; level++)
        for (const auto& reference : monitor->m_layerSurfaceLayers[level]) {
            const auto layer = reference.lock();
            if (!layer)
                continue;
            layers = layers * 1099511628211ULL ^ reinterpret_cast<uintptr_t>(layer.get()) ^ (layer->mapped() ? 1 : 0);
            animated |= layer->positionAnimation()->isBeingAnimated() || layer->sizeAnimation()->isBeingAnimated() ||
                layer->alpha()[Desktop::View::LS_ALPHA_FADE]->isBeingAnimated();
        }
    const auto& held = state.picture.sharp;
    if (!held || held->m_size != source->m_size || held->m_drmFormat != source->m_drmFormat)
        state.due = state.missed = true;
    if (layers != state.layers || animated || state.animated)
        moved(state, layers != state.layers);
    state.layers   = layers;
    state.animated = animated;

    if (!shown)
        state.missed |= state.due;
    else if ((state.due || state.open) && step(state))
        g_pHyprRenderer->currentPass(ctx).add(makeUnique<CCaptureElement>());
}

const SWallpaper* wallpaper(MONITORID monitor) {
    const auto it = g_walls.find(monitor);
    return it != g_walls.end() && it->second.picture.light && it->second.picture.deep ? &it->second.picture : nullptr;
}

void forget(MONITORID monitor) {
    g_walls.erase(monitor);
}

void soften(Render::CRenderContext& ctx, const SPyramid& pyramid, SP<Render::IFramebuffer>& deep, const SP<Render::IFramebuffer>& caller, float share) {
    const SCheck check("soften");
    const auto& from = pyramid.steps[3];
    if (!from || !from->getTexture() || !compileAll())
        return;
    const int width = static_cast<int>(from->m_size.x), height = static_cast<int>(from->m_size.y);
    if (!deep || deep->m_size != Vector2D{width * 4.0, height * 4.0})
        share = 1.0f;
    if (!allocate(g_between[0], width, height, DRM_FORMAT_ABGR16161616F) || !allocate(g_between[1], width, height, DRM_FORMAT_ABGR16161616F) ||
        !allocate(deep, width * 4, height * 4, DRM_FORMAT_ABGR16161616F))
        return;

    Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::BlurBackground);
    scissorOff();
    g_pHyprRenderer->blend(false);
    auto shader = g_pHyprOpenGL->useShader(g_film.shader);
    shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
    glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
    glUniform1i(g_film.at("tex"), 0);
    const auto pass = [&](int mode, const SP<Render::IFramebuffer>& source, const SP<Render::IFramebuffer>& to, float x, float y) {
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(to->m_size.x), static_cast<int>(to->m_size.y));
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(to));
        bindTexture(0, source->getTexture());
        glUniform1i(g_film.at("mode"), mode);
        glUniform2f(g_film.at("texel"), x, y);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    };
    pass(5, from, g_between[0], 1.0f / width, 0.0f);
    pass(5, g_between[0], g_between[1], 0.0f, 1.0f / height);
    if (share < 1.0f)
        partly(share);
    pass(6, g_between[1], deep, 0.0f, 0.0f);
    wholly();
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(caller));
    g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(caller->m_size.x), static_cast<int>(caller->m_size.y));
}

std::optional<CBox> windowsBehind(PHLMONITOR monitor, const CRegion& panes) {
    if (!monitor || panes.empty())
        return std::nullopt;

    CRegion pixels = panes.copy().translate(-monitor->m_position);
    pixels.scale(static_cast<float>(monitor->m_scale));

    double top = 1e9;
    for (const auto& window : Desktop::viewState()->windows()) {
        if (!window || !window->mapped() || window->isHidden() || window->presentation().alphaTotal() == 0.f || !g_pHyprRenderer->shouldRenderWindow(window, monitor))
            continue;
        const auto box = WindowGeometry::computeWindowBox(window, monitor);
        if (!box)
            continue;
        if (CRegion covered = pixels.copy().intersect(*box); !covered.empty())
            top = std::min(top, static_cast<double>(covered.getExtents().y));
    }
    if (top > 1e8)
        return std::nullopt;

    // every pane that reaches below that line, a window behind it or not: one line for all
    CRegion below;
    pixels.forEachRect([&](const auto& r) {
        if (r.y2 > top)
            below.add(CBox(r.x1, top, r.x2 - r.x1, r.y2 - top));
    });
    return below.getExtents();
}

CBox sampleBox(PHLMONITOR monitor, const CBox& behind) {
    constexpr double STEP = 480.0;
    const double     x0 = std::floor(behind.x / STEP) * STEP, y0 = std::floor(behind.y / STEP) * STEP;
    const double     x1 = std::ceil((behind.x + behind.w) / STEP) * STEP, y1 = std::ceil((behind.y + behind.h) / STEP) * STEP;
    return CBox{x0, y0, x1 - x0, y1 - y0}.intersection(CBox{{}, monitor->m_transformedSize});
}

bool draw(Render::CRenderContext& ctx, const SDraw& data, const SResolveContext& settings) {
    const SCheck check("milk");
    if (!data.target || !data.drawn || !data.drawn->getTexture() || !compileAll())
        return false;
    const auto monitor = ctx.m_data.pMonitor.lock();
    if (!monitor)
        return false;

    CRegion damage = ctx.m_data.damage.copy().intersect(data.box).intersect(data.parts);
    if (damage.empty())
        return true;
    const float scale = monitor->m_scale > 0.0f ? monitor->m_scale : 1.0f;
    const float white = linearWhite(ctx);
    if (!film(ctx, data, damage, scale, settings.isDark ? 0.0f : 1.0f, white))
        return false;

    g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(data.target));
    g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(data.target->m_size.x), static_cast<int>(data.target->m_size.y));

    Mat3x3 matrix = g_pHyprRenderer->projectBoxToTarget(ctx, data.box);
    matrix.transpose();
    // the light the pointer carries
    const Vector2D mouse = (g_pInputManager->getMouseCoordsInternal() - monitor->m_position) * scale - data.box.pos();
    double pixels = 0.0;
    damage.forEachRect([&](const auto& r) { pixels += static_cast<double>(r.x2 - r.x1) * (r.y2 - r.y1); });

    const auto pass = [&](SProgram& program) {
        auto       shader = g_pHyprOpenGL->useShader(program.shader);
        const auto at     = [&](const char* name) { return program.at(name); };
        shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, matrix.getMatrix());

        int        unit = 0;
        const auto bind = [&](const char* name, const SP<Render::IFramebuffer>& from, GLint filter = GL_LINEAR) {
            bindTexture(unit, from->getTexture(), filter);
            glUniform1i(at(name), unit++);
        };
        bind("drawnTex", white > 0.0f ? g_plain : data.drawn);
        bind("wallTex", data.wall.sharp, GL_LINEAR_MIPMAP_LINEAR);
        bind("paneTex", data.film.pane);
        bind("chipTex", data.film.chip);
        bind("lightTex", data.wall.light);
        bind("filmTex", data.film.quarter);
        bind("farTex", data.film.far);
        bind("middleTex", data.film.middle);
        bind("profileTex", data.film.profile);
        g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);

        glUniform2f(at("sizePx"), data.box.w, data.box.h);
        glUniform2f(at("origin"), data.box.x, data.box.y);
        glUniform2f(at("frame"), data.drawn->m_size.x, data.drawn->m_size.y);
        glUniform1f(at("scale"), scale);
        glUniform1f(at("fade"), std::max(data.alpha, 0.01f));
        glUniform1f(at("light"), settings.isDark ? 0.0f : 1.0f);
        glUniform1f(at("sheet"), data.sheet ? 1.0f : 0.0f);
        glUniform1f(at("white"), white);
        glUniform2f(at("pointer"), mouse.x, mouse.y);

        glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
        g_pHyprRenderer->blend(true);
        damage.forEachRect([&](const auto& r) {
            g_pHyprOpenGL->scissor(ctx, CBox(r.x1, r.y1, r.x2 - r.x1, r.y2 - r.y1), ctx.m_data.transformDamage);
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        });
        glBindVertexArray(0);
    };

    // Type is fine and spread all over a sheet, and next to every pixel of it the graphics card would work
    // through all the others of its block as well. So a short pass draws what is bare and marks it, and
    // what is left comes as one dense pile
    if (pixels > 400000.0 && data.target->getStencilTex()) {
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, true);
        glStencilMask(0xFF);
        glClearStencil(0);
        const auto r = damage.getExtents();
        g_pHyprOpenGL->scissor(ctx, r, ctx.m_data.transformDamage);
        glClear(GL_STENCIL_BUFFER_BIT);
        glStencilFunc(GL_ALWAYS, 1, 0xFF);
        glStencilOp(GL_KEEP, GL_KEEP, GL_REPLACE);
        pass(g_bare);
        glStencilFunc(GL_NOTEQUAL, 1, 0xFF);
        glStencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
        pass(g_milk);
        g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, false);
    } else
        pass(g_milk);
    g_pHyprOpenGL->scissor(ctx, nullptr);
    Diagnostics::recordGlassPixels(monitor->m_id, pixels);
    return true;
}

void destroy() {
    for (auto* program : {&g_milk, &g_bare, &g_film, &g_tone, &g_light, &g_profile}) {
        if (program->shader)
            program->shader->destroy();
        *program = {};
    }
    if (g_rest)
        g_pEventLoopManager->removeTimer(g_rest);
    g_rest.reset();
    g_walls.clear();
    g_between = {};
    g_plain.reset();
}

} // namespace Liquid::Milk
