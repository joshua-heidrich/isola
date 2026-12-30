#include "Kit.hpp"
#include "../Globals.hpp"

#include <hyprland/src/render/OpenGL.hpp>
#include <hyprland/src/render/gl/GLFramebuffer.hpp>

namespace Liquid::Kit {

GLuint fbId(const SP<Render::IFramebuffer>& framebuffer) {
    return dynamic_cast<Render::GL::CGLFramebuffer*>(framebuffer.get())->getFBID();
}

bool compile(SProgram& program, std::string source, const char* define, const char* vertex) {
    if (program.shader)
        return !program.failed;

    if (define) {
        const auto line = source.find('\n', source.find("#version"));
        source.insert(line + 1, std::string("#define ") + define + " 1\n");
    }

    program.shader = makeShared<CShader>();
    // dynamic: a program the driver rejects comes back false instead of aborting the compositor
    program.failed = !program.shader->createProgram(vertex ? std::string(vertex) : g_pHyprOpenGL->m_shaders->TEXVERTSRC, source, true, true);
    if (program.failed) {
        Log::logger->log(Log::ERR, "[{}] The liquid glass shader failed to compile", PLUGIN_NAME);
        HyprlandAPI::addNotification(PHANDLE, std::format("[{}] The liquid glass shader failed to compile, drawing the classic glass", PLUGIN_NAME),
                                     CHyprColor{1.0, 0.6, 0.2, 1.0}, 8000);
    }
    return !program.failed;
}

// The value of SDR white where Hyprland composites in linear light (HDR), 0 where it does not
float linearWhite(Render::CRenderContext& ctx, float* black, bool* pieces) {
    if (black)
        *black = 0.0f;
    if (pieces)
        *pieces = false;
    const auto monitor = ctx.m_data.pMonitor.lock();
    const auto space   = g_pHyprRenderer->workBufferImageDescription(ctx);
    if (!monitor || !space || space->value().transferFunction != NColorManagement::CM_TRANSFER_FUNCTION_EXT_LINEAR)
        return 0.0f;
    // (what a surface is taken for that says nothing itself: render:cm_sdr_eotf, whatever the monitor has)
    const auto sdr = g_pHyprRenderer->getCMSettings(ctx, NColorManagement::getDefaultImageDescription(), space, nullptr, true, monitor->m_sdrMinLuminance,
                                                    monitor->m_sdrMaxLuminance, false);
    if (pieces)
        *pieces = sdr.sourceTF == NColorManagement::CM_TRANSFER_FUNCTION_SRGB;
    if (black)
        *black = std::max((sdr.srcTFRange.min - sdr.dstTFRange.min) * sdr.sdrBrightnessMultiplier / std::max(sdr.dstTFRange.max - sdr.dstTFRange.min, 1.0f), 0.0f);
    return std::max(sdr.srcTFRange.max * sdr.sdrBrightnessMultiplier / std::max(sdr.dstTFRange.max, 1.0f), 0.1f);
}

void scissorOff() {
    g_pHyprOpenGL->setCapStatus(GL_SCISSOR_TEST, false);
    if (glIsEnabled(GL_SCISSOR_TEST))
        glDisable(GL_SCISSOR_TEST);
    g_pHyprOpenGL->setCapStatus(GL_STENCIL_TEST, false);
    if (glIsEnabled(GL_STENCIL_TEST))
        glDisable(GL_STENCIL_TEST);
}

void bindTexture(int unit, const SP<Render::ITexture>& texture, GLint minFilter) {
    g_pHyprOpenGL->setActiveTexture(GL_TEXTURE0 + unit);
    texture->bind();
    texture->setTexParameter(GL_TEXTURE_MIN_FILTER, minFilter);
    texture->setTexParameter(GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    texture->setTexParameter(GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    texture->setTexParameter(GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
}

bool allocate(SP<Render::IFramebuffer>& framebuffer, int width, int height, DRMFormat format) {
    if (!framebuffer)
        framebuffer = g_pHyprRenderer->createFB("isola-glass");
    if (framebuffer->m_size.x == width && framebuffer->m_size.y == height && framebuffer->m_drmFormat == format && framebuffer->isAllocated())
        return true;
    framebuffer->alloc(width, height, format);
    if (!framebuffer->isAllocated() || !framebuffer->getTexture())
        return false;
    glBindFramebuffer(GL_FRAMEBUFFER, fbId(framebuffer));
    glClearColor(0.0f, 0.0f, 0.0f, 0.0f);
    glClear(GL_COLOR_BUFFER_BIT);
    return true;
}

#ifdef ISOLA_GL_CHECK
static void drain(const char* where, const char* when) {
    for (GLenum error = glGetError(); error != GL_NO_ERROR; error = glGetError())
        Log::logger->log(Log::ERR, std::format("[hyprglass] GLCHECK {} {}: 0x{:x}", when, where, static_cast<unsigned>(error)));
}
SCheck::SCheck(const char* name) : where(name) { drain(where, "before"); }
SCheck::~SCheck() { drain(where, "in"); }
#endif

} // namespace Liquid::Kit
