#pragma once

// What the renderers of the glass share: programs, passes, framebuffers.

#include <GLES3/gl32.h>
#include <array>
#include <hyprland/src/render/Framebuffer.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/Shader.hpp>
#include <string>
#include <string_view>
#include <unordered_map>

namespace Liquid::Kit {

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

GLuint fbId(const SP<Render::IFramebuffer>& framebuffer);

// False, with a notice, when the driver rejects the source
// `vertex`: of its own, or that of a plain textured quad
bool compile(SProgram& program, std::string source, const char* define, const char* vertex = nullptr);

// The value of SDR white where Hyprland composites in linear light (HDR), 0 where it does not
// (`black`: that of SDR black, which Hyprland lifts a little. `pieces`: it reads SDR colors by the
// curve of sRGB, which is straight near black, and not as gamma 2.2)
float linearWhite(Render::CRenderContext& ctx, float* black = nullptr, bool* pieces = nullptr);

// Hyprland scissors every element of a pass to its damage, which would cut our own passes
void scissorOff();

// Textures of ours are read filtered, and never past their border
void bindTexture(int unit, const SP<Render::ITexture>& texture, GLint minFilter = GL_LINEAR);

// Makes it that size and format; false when it cannot be had. New ones are empty
bool allocate(SP<Render::IFramebuffer>& framebuffer, int width, int height, DRMFormat format);

// Test builds (-DISOLA_GL_CHECK) log every GL error of the scope it stands in. The driver
// waits for an answer, so ordinary builds have none of it
struct SCheck {
#ifdef ISOLA_GL_CHECK
    const char* where;
    explicit SCheck(const char* name);
    ~SCheck();
#else
    explicit SCheck(const char*) {}
#endif
};

// Projection of a pass over a whole framebuffer
inline constexpr std::array<float, 9> FULLSCREEN = {2.0f, 0.0f, 0.0f, 0.0f, 2.0f, 0.0f, -1.0f, -1.0f, 1.0f};

} // namespace Liquid::Kit
