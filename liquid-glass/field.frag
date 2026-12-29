#version 300 es
precision highp float;

// From what the shell drew to the body of the glass, in small steps.
//
// `mode` 0  reads the drawing: rgb the color of the glass (premultiplied), a
//           how much glass there is. The alpha of the drawing says what it is:
//             up to 0.06   light: its color glows on the desk
//             up to 0.50   ice, and from there on glass
//             from  0.78   ink: pictures and whatever is not made of glass
//        1  halves its source
//        2  one step of a relaxation: the glass bulges like a drop that is
//           held at its outline (Poisson: curvature is the same everywhere,
//           height 0 outside). The square root of the solution is the surface;
//           a stroke turns into a round rod, a large shape into a cushion
//        3  the light, straight from the drawing to 1/8
//        4  tent blur on the way up the pyramid, on top of what is there
//        5  how massive the glass is: the height, and the height weighted with
//           itself. Blurred, the one divided by the other is the stoutness of a
//           whole letter, whatever its corners and joints are like
//        6  the way to the middle of the figure around, px: the same for all of it,
//           so that a figure is one lens and a line is one, too

uniform sampler2D tex;
uniform sampler2D coverTex;
uniform int   mode;
uniform vec2  texel;      // of `tex`
uniform vec2  uvOffset;   // target -> drawing (mode 0, 3) or nothing
uniform vec2  uvScale;
uniform float fade;       // the layer's own alpha
uniform float white;      // see material.frag
uniform float cell;       // width of a texel in px
uniform float spread;     // how wide the plateau of a large shape sits, px
uniform vec4  mark;       // the mark in the drawing that is no glass (matter.frag), UV

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

vec3 decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }

vec4 drawnAt(sampler2D from, vec2 uv) { return all(greaterThanEqual(uv, mark.xy)) && all(lessThan(uv, mark.zw)) ? vec4(0.0) : texture(from, uv); }

vec4 glassOf(vec4 drawn) {
    float a = drawn.a / fade;
    float ink = smoothstep(0.78, 0.96, a);
    float g = clamp((a - 0.06) / 0.44, 0.0, 1.0);
    vec3  c = clamp(decode(drawn.rgb / max(drawn.a, 1e-4)), 0.0, 1.0);
    return vec4(c, 1.0) * g * (1.0 - ink);
}

void main() {
    if (mode == 0) {
        vec2 uv = v_texcoord * uvScale + uvOffset;
        fragColor = 0.25 * (glassOf(drawnAt(tex, uv + texel * vec2(-0.5, -0.5))) + glassOf(drawnAt(tex, uv + texel * vec2(0.5, -0.5)))
                          + glassOf(drawnAt(tex, uv + texel * vec2(-0.5, 0.5))) + glassOf(drawnAt(tex, uv + texel * vec2(0.5, 0.5))));
    } else if (mode == 1) {
        vec4 sum = texture(tex, v_texcoord) * 4.0;
        sum += texture(tex, v_texcoord + texel * vec2(-1.0, -1.0)) + texture(tex, v_texcoord + texel * vec2(1.0, -1.0));
        sum += texture(tex, v_texcoord + texel * vec2(-1.0, 1.0)) + texture(tex, v_texcoord + texel * vec2(1.0, 1.0));
        fragColor = sum / 8.0;
    } else if (mode == 2) {
        float inside;
        if (cell <= 1.0) inside = glassOf(drawnAt(coverTex, v_texcoord * uvScale + uvOffset)).a;
        else             inside = texture(coverTex, v_texcoord).a;
        // most of the desk is empty
        if (inside <= 0.0) { fragColor = vec4(0.0, 0.0, 0.0, 1.0); return; }
        float h = 0.25 * (texture(tex, v_texcoord + vec2(texel.x, 0.0)).r + texture(tex, v_texcoord - vec2(texel.x, 0.0)).r
                        + texture(tex, v_texcoord + vec2(0.0, texel.y)).r + texture(tex, v_texcoord - vec2(0.0, texel.y)).r);
        h = (h + 0.5 * cell * cell) / (1.0 + cell * cell / (4.0 * spread * spread));
        // ice is as solid as glass, it only lets less through
        inside = min(inside * 2.0, 1.0);
        fragColor = vec4(h * inside * inside, inside, 0.0, 1.0);
    } else if (mode == 3) {
        vec2  uv = v_texcoord * uvScale + uvOffset;
        vec4  sum = vec4(0.0);
        for (int y = 0; y < 4; y++)
            for (int x = 0; x < 4; x++) {
                vec4  drawn = drawnAt(tex, uv + texel * (vec2(float(x), float(y)) * 2.0 - 3.0));
                float a = drawn.a / fade, h = clamp(a / 0.06, 0.0, 1.0);
                // haze that is not next to any glass brings its color: light in fog
                sum += vec4(clamp(decode(drawn.rgb / max(drawn.a, 1e-4)), 0.0, 1.0) * h * (1.0 - smoothstep(0.07, 0.10, a)), h);
            }
        fragColor = sum / 16.0;
    } else if (mode == 6) {
        vec2  way = vec2(0.0);
        float sum = 1e-5;
        for (int y = -9; y <= 9; y++)
            for (int x = -4; x <= 4; x++) {
                vec2  at = vec2(float(x) * 2.2, float(y) * 2.6) * spread;
                float w  = texture(tex, v_texcoord + at / cell * texel).g * exp(-0.014 * float(y * y) - 0.06 * float(x * x));
                way += w * at; sum += w;
            }
        fragColor = vec4(way / sum, 0.0, 1.0);
    } else if (mode == 5) {
        vec2 sum = vec2(0.0);
        for (int i = 0; i < 4; i++) {
            float h = 0.01 * texture(tex, v_texcoord + texel * vec2(i < 2 ? -0.5 : 0.5, (i & 1) == 0 ? -0.5 : 0.5)).r;
            sum += 0.25 * vec2(h * h, h);
        }
        fragColor = vec4(sum, 0.0, 1.0);
    } else {
        vec4 sum = texture(tex, v_texcoord + vec2(-2.0 * texel.x, 0.0)) + texture(tex, v_texcoord + vec2(2.0 * texel.x, 0.0));
        sum += texture(tex, v_texcoord + vec2(0.0, -2.0 * texel.y)) + texture(tex, v_texcoord + vec2(0.0, 2.0 * texel.y));
        sum += 2.0 * (texture(tex, v_texcoord + texel * vec2(-1.0, 1.0)) + texture(tex, v_texcoord + texel));
        sum += 2.0 * (texture(tex, v_texcoord - texel) + texture(tex, v_texcoord + texel * vec2(1.0, -1.0)));
        fragColor = sum / 12.0;
    }
}
