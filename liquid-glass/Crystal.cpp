#include "Crystal.hpp"
#include "Kit.hpp"
#include "material-helper.h"
#include "../Diagnostics.hpp"
#include "../Globals.hpp"
#include "../MemfdLoad.hpp"
#include "../RenderGuards.hpp"

#include <algorithm>
#include <cmath>
#include <dlfcn.h>
#include <drm_fourcc.h>
#include <fcntl.h>
#include <format>
#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/helpers/Color.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/render/OpenGL.hpp>
#include <sys/mman.h>
#include <unistd.h>

// The helper is a file of its own (material-helper-blob.S)
extern "C" {
extern const unsigned char isolaMaterialHelperStart[];
extern const unsigned char isolaMaterialHelperEnd[];
}

namespace Liquid::Crystal {

using namespace Kit;

namespace {

const char* const FRAG =
#include "crystal.frag.inc"
    ;

SProgram g_draw, g_small, g_range;

const struct isola_material_helper_api* g_api = nullptr;

// What depends on the wallpaper and the scheme alone
struct SLight {
    SP<Render::IFramebuffer> range, thin, calm, look;
    uint64_t                 taken = 0;
    float                    light = -1.0f, white = -1.0f;
};
std::unordered_map<MONITORID, SLight> g_lights;

bool compileAll() {
    return compile(g_draw, FRAG, nullptr) && compile(g_small, FRAG, "SMALL") && compile(g_range, FRAG, "RANGE");
}

wl_resource* wire(const SP<CWLSurfaceResource>& surface) {
    const auto wrapper = surface ? surface->getResource() : nullptr;
    return wrapper ? wrapper->resource() : nullptr;
}

// Two bytes in every channel: nothing else asks for such a buffer. The driver knows it by heart
bool deep(const SP<Render::ITexture>& texture) {
    if (!texture || texture->m_type != Render::TEXTURE_RGBA || !texture->m_texID)
        return false;
    GLint red = 0, alpha = 0;
    g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);
    texture->bind();
    glGetTexLevelParameteriv(GL_TEXTURE_2D, 0, GL_TEXTURE_RED_SIZE, &red);
    glGetTexLevelParameteriv(GL_TEXTURE_2D, 0, GL_TEXTURE_ALPHA_SIZE, &alpha);
    texture->unbind();
    return red == 16 && alpha == 16;
}

// The look a surface had last. A client that quits takes its objects along, and only then does
// Hyprland keep the last picture of the window to fade it out: that is material still
struct SSeen {
    WP<CWLSurfaceResource> surface;
    isola_material_look    look;
};
std::vector<SSeen> g_seen;

bool material(const SP<CWLSurfaceResource>& surface, const SP<Render::ITexture>& texture, isola_material_look& look) {
    if (!g_api || !surface)
        return false;
    auto*      resource = wire(surface);
    const bool now      = resource && g_api->look(resource, &look);
    const auto seen     = std::ranges::find_if(g_seen, [&](const auto& one) { return one.surface == surface; });
    if ((!now && seen == g_seen.end()) || !deep(texture))
        return false;
    if (!now)
        look = seen->look;
    else if (seen != g_seen.end())
        seen->look = look;
    else {
        std::erase_if(g_seen, [](const auto& one) { return one.surface.expired(); });
        g_seen.push_back({surface, look});
    }
    return true;
}

bool prepare(SLight& lights, const Milk::SWallpaper& wall, const Vector2D& frame, float light, float white, float black, bool pieces) {
    if (lights.look && lights.taken == wall.taken && lights.light == light && lights.white == white)
        return true;
    const int width = std::max(static_cast<int>(frame.x) / 8, 1), height = std::max(static_cast<int>(frame.y) / 8, 1);
    if (!allocate(lights.range, 2, 1, DRM_FORMAT_ABGR16161616F))
        return false;
    for (auto* one : {&lights.thin, &lights.calm, &lights.look})
        if (!allocate(*one, width, height, DRM_FORMAT_ABGR16161616F))
            return false;

    scissorOff();
    g_pHyprRenderer->blend(false);
    const auto pass = [&](SProgram& program, const SP<Render::IFramebuffer>& into) {
        auto shader = g_pHyprOpenGL->useShader(program.shader);
        shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, FULLSCREEN);
        glBindVertexArray(shader->getUniformLocation(SHADER_SHADER_VAO));
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(into->m_size.x), static_cast<int>(into->m_size.y));
        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(into));
        glUniform1f(program.at("white"), white);
        glUniform1f(program.at("black"), black);
        glUniform1i(program.at("pieces"), pieces);
        glUniform1f(program.at("light"), light);
        glUniform2f(program.at("frame"), frame.x, frame.y);
        glUniform1i(program.at("wallTex"), 3);
        bindTexture(3, wall.sharp->getTexture(), GL_LINEAR_MIPMAP_LINEAR);
    };
    pass(g_range, lights.range);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    int which = 0;
    for (auto* into : {&lights.thin, &lights.calm, &lights.look}) {
        pass(g_small, *into);
        glUniform1i(g_small.at("rangeTex"), 0);
        glUniform1i(g_small.at("which"), which++);
        bindTexture(0, lights.range->getTexture(), GL_NEAREST);
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    }
    glBindVertexArray(0);
    g_pHyprRenderer->blend(true);
    lights.taken = wall.taken;
    lights.light = light;
    lights.white = white;
    return true;
}

class CCrystalElement : public IPassElement {
  public:
    CCrystalElement(UP<IPassElement> surface, const isola_material_look& look) : m_surface(std::move(surface)), m_look(look) {}

    std::vector<UP<IPassElement>> draw(Render::CRenderContext& ctx) override {
        paint(ctx);
        // As Hyprland does after it has drawn a surface: the client waits for it
        const auto& data = surface().m_data;
        if (const auto monitor = ctx.m_data.pMonitor.lock(); monitor && !ctx.m_blockSurfaceFeedback && data.surface)
            data.surface->presentFeedback(data.when, monitor);
        return {};
    }
    void discard(Render::CRenderContext& ctx) override {
        if (m_surface)
            m_surface->discard(ctx);
    }
    bool                needsLiveBlur(Render::CRenderContext&) override { return false; }
    bool                needsPrecomputeBlur(Render::CRenderContext&) override { return false; }
    std::optional<CBox> boundingBox(Render::CRenderContext& ctx) override { return m_surface->boundingBox(ctx); }
    CRegion             opaqueRegion(Render::CRenderContext&) override {
        const auto& data    = surface().m_data;
        const auto  monitor = data.pMonitor.lock();
        // What lies under it is wanted for the wallpaper, until that is taken
        if (!monitor || data.fadeAlpha < 1.0f || !Milk::wallpaper(monitor->m_id))
            return {};
        CBox box = surface().getTexBox();
        box.expand(-std::ceil(data.dontRound ? 0.0 : data.rounding / monitor->m_scale) - 1.0);
        return box.w > 0 && box.h > 0 ? CRegion(box) : CRegion{};
    }
    const char*      passName() override { return "CGlassCrystalElement"; }
    ePassElementType type() override { return EK_CUSTOM; }

  private:
    UP<IPassElement>    m_surface;
    isola_material_look m_look;

    CSurfacePassElement& surface() { return *static_cast<CSurfacePassElement*>(m_surface.get()); }

    // Whatever happens, never the buffer itself: as a picture it is noise
    void paint(Render::CRenderContext& ctx) {
        const SCheck check("crystal");
        const auto&  data    = surface().m_data;
        const auto   monitor = ctx.m_data.pMonitor.lock();
        const auto   target  = ctx.m_data.currentFB;
        if (!monitor || !target || !data.texture || !compileAll())
            return;
        CBox box = surface().getTexBox();
        box.scale(monitor->m_scale);
        box.round();
        CRegion damage = ctx.m_data.damage.copy().intersect(box);
        if (!data.clipBox.empty())
            damage.intersect(data.clipBox);
        if (damage.empty())
            return;

        Diagnostics::CScopedStageTimer stageTimer(ctx, Diagnostics::EStage::ApplyGlassEffect);
        Diagnostics::recordWindowGlassDraw(monitor->m_id);
        const float light = m_look.light ? 1.0f : 0.0f;
        float       black = 0.0f;
        bool        pieces = false;
        const float white = linearWhite(ctx, &black, &pieces);
        const auto* wall  = Milk::wallpaper(monitor->m_id);
        auto&       lights = g_lights[monitor->m_id];
        const bool  plain = !wall || !wall->sharp || !prepare(lights, *wall, wall->sharp->m_size, light, white, black, pieces);
        const auto  frame = plain ? target->m_size : wall->sharp->m_size;

        // While it is resized its picture has the old size: that stays as it is, from the corner on.
        // Only a picture made for another scale is stretched
        const auto& px = data.texture->m_size;
        Vector2D    stretch{1.0, 1.0};
        if (const auto made = data.surface ? data.surface->m_current.size * monitor->m_scale : box.size(); made.x > 1.0 && made.y > 1.0 &&
            (std::abs(px.x - made.x) > 2.0 || std::abs(px.y - made.y) > 2.0))
            stretch = px / made;

        g_pHyprOpenGL->bindFramebuffer(GL_FRAMEBUFFER, fbId(target));
        g_pHyprOpenGL->setViewport(0, 0, static_cast<int>(target->m_size.x), static_cast<int>(target->m_size.y));
        Mat3x3 matrix = g_pHyprRenderer->projectBoxToTarget(ctx, box);
        matrix.transpose();
        auto shader = g_pHyprOpenGL->useShader(g_draw.shader);
        shader->setUniformMatrix3fv(SHADER_PROJ, 1, GL_FALSE, matrix.getMatrix());

        bindTexture(0, data.texture, GL_NEAREST);
        if (!plain) {
            bindTexture(1, lights.thin->getTexture());
            bindTexture(2, lights.look->getTexture());
            bindTexture(3, wall->sharp->getTexture(), GL_LINEAR_MIPMAP_LINEAR);
            bindTexture(4, lights.range->getTexture(), GL_NEAREST);
            bindTexture(5, lights.calm->getTexture());
        }
        g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0);
        glUniform1i(g_draw.at("tex"), 0);
        glUniform1i(g_draw.at("thinTex"), 1);
        glUniform1i(g_draw.at("lookTex"), 2);
        glUniform1i(g_draw.at("wallTex"), 3);
        glUniform1i(g_draw.at("rangeTex"), 4);
        glUniform1i(g_draw.at("calmTex"), 5);
        glUniform1i(g_draw.at("plain"), plain);

        glUniform2f(g_draw.at("sizePx"), box.w, box.h);
        glUniform2f(g_draw.at("origin"), box.x, box.y);
        glUniform2f(g_draw.at("frame"), frame.x, frame.y);
        glUniform2f(g_draw.at("texPx"), px.x, px.y);
        glUniform2f(g_draw.at("stretch"), stretch.x, stretch.y);
        glUniform1f(g_draw.at("scale"), monitor->m_scale > 0.0f ? monitor->m_scale : 1.0f);
        glUniform1f(g_draw.at("radius"), data.dontRound ? 0.0f : static_cast<float>(data.rounding));
        glUniform1f(g_draw.at("power"), std::max(data.roundingPower, 1.0f));
        glUniform1f(g_draw.at("fade"), std::clamp(data.fadeAlpha, 0.0f, 1.0f));
        // decoration:inactive_opacity: a pane stays a pane, its type steps back a little
        glUniform1f(g_draw.at("quiet"), std::clamp((1.0f - data.alpha) * 10.0f, 0.0f, 1.0f));
        glUniform1f(g_draw.at("white"), white);
        glUniform1f(g_draw.at("black"), black);
        glUniform1i(g_draw.at("pieces"), pieces);
        glUniform1f(g_draw.at("light"), light);
        glUniform1f(g_draw.at("strength"), static_cast<float>(m_look.strength));
        glUniform1f(g_draw.at("thinness"), static_cast<float>(m_look.thinness));
        glUniform3f(g_draw.at("text"), (m_look.text >> 16 & 255) / 255.0f, (m_look.text >> 8 & 255) / 255.0f, (m_look.text & 255) / 255.0f);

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
};

void unavailable(const std::string& why) {
    HyprlandAPI::addNotificationV2(PHANDLE, {{"text", std::format("[{}] isola_material_v1 is not available: {}", PLUGIN_NAME, why)}, {"time", static_cast<uint64_t>(6000)}, {"color", CHyprColor{1.0, 0.8, 0.2, 1.0}}});
}

// In memory, sealed, and never unloaded: see material-helper.c
const struct isola_material_helper_api* load() {
    constexpr const char* NAME = "isola_material_helper_v1";
    if (const auto* there = static_cast<const struct isola_material_helper_api*>(dlsym(RTLD_DEFAULT, NAME)))
        return there;
    const int fd = memfd_create("isola-material-helper", MFD_CLOEXEC | MFD_ALLOW_SEALING);
    if (fd < 0)
        return nullptr;
    for (const auto* from = isolaMaterialHelperStart; from < isolaMaterialHelperEnd;) {
        const auto some = write(fd, from, static_cast<size_t>(isolaMaterialHelperEnd - from));
        if (some <= 0) {
            close(fd);
            return nullptr;
        }
        from += some;
    }
    if (fcntl(fd, F_ADD_SEALS, F_SEAL_WRITE | F_SEAL_GROW | F_SEAL_SHRINK | F_SEAL_SEAL) != 0) {
        close(fd);
        return nullptr;
    }
    void* library = MemfdLoad::loadLibrary(fd, RTLD_NOW | RTLD_GLOBAL | RTLD_NODELETE);
    return library ? static_cast<const struct isola_material_helper_api*>(dlsym(library, NAME)) : nullptr;
}

} // namespace

void init() {
    g_api = load();
    if (g_api && g_api->abi != ISOLA_MATERIAL_HELPER_ABI)
        g_api = nullptr;
    if (!g_api || g_api->start(g_pCompositor->m_wlDisplay) != 0) {
        g_api = nullptr;
        unavailable("its helper could not be loaded");
        return;
    }
    refresh();
    // A look can change without a config reload (hyprctl eval, surfaces.lua), and as long as the
    // terminals paint themselves nothing of theirs comes by here to notice
    g_pGlobalState->listeners.push_back(Event::bus()->m_events.render.stage.listen([](Event::SRenderStageEvent event) {
        if (event.stage == RENDER_PRE)
            refresh();
    }));
}

void exit() {
    if (!g_api)
        return;
    g_api->listen(nullptr, nullptr);
    g_api->stop();
    g_api = nullptr;
    g_seen.clear();
}

void refresh() {
    const auto& config = g_pGlobalState->config;
    if (g_api)
        g_api->drawn(config.enabled && **config.enabled && Milk::enabled() && !g_draw.failed && !g_small.failed && !g_range.failed);
}

bool takes(const PHLWINDOW& window) {
    if (!g_api || !window)
        return false;
    const auto          surface = window->resource();
    isola_material_look look;
    return surface && material(surface, surface->m_current.texture, look);
}

UP<IPassElement> replace(UP<IPassElement>& element) {
    const auto&         data    = static_cast<CSurfacePassElement*>(element.get())->m_data;
    const auto          monitor = data.pMonitor.lock();
    isola_material_look look;
    if (!g_api || !data.mainSurface || data.popup || !data.pWindow || !monitor || !material(data.surface, data.texture, look))
        return nullptr;
    if (Milk::enabled())
        Milk::want(monitor);
    refresh();
    return makeUnique<CCrystalElement>(std::move(element), look);
}

void forget(MONITORID monitor) {
    g_lights.erase(monitor);
}

void destroy() {
    for (auto* program : {&g_draw, &g_small, &g_range}) {
        if (program->shader)
            program->shader->destroy();
        *program = {};
    }
    g_lights.clear();
}

} // namespace Liquid::Crystal
