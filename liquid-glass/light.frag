#version 300 es
precision highp float;

// Five texels about a wallpaper: where its light comes from (UV, and how much it stands
// out), its mean color, and the part that makes the best picture: UV of its middle, and
// from how dark to how bright it goes. Then the two colors that picture
// is made of, for a headline.

uniform sampler2D tex;   // blurred
uniform vec4  map;       // screen UV -> its UV: offset, scale
uniform float white;     // see milk.frag

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
const int  W = 32, H = 18;

vec3 look(int x, int y) {
    vec2 at = (vec2(float(x), float(y)) + 0.5) / vec2(float(W), float(H));
    vec3 c  = texture(tex, at * map.zw + map.xy).rgb;
    return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c;
}

// What is worth looking at: light and dark, warm and cool, and rather bright than black
vec4 best() {
    vec4  sum = vec4(0.0);
    float weight = 1e-20;
    for (int cy = 3; cy <= 14; cy++)
        for (int cx = 7; cx <= 24; cx++) {
            vec3  mean = vec3(0.0), square = vec3(0.0);
            float l = 0.0, ll = 0.0, rough = 0.0;
            for (int y = -3; y <= 3; y++)
                for (int x = -6; x <= 6; x += 2) {
                    vec3  c = look(cx + x, cy + y);
                    float b = dot(c, LUMA);
                    mean += c; square += (c - b) * (c - b); l += b; ll += b * b;
                    rough += distance(c, look(cx + x + 1, cy + y + 1));
                }
            mean /= 49.0; l /= 49.0;
            vec3  own   = mean - l;
            float tones = sqrt(max(ll / 49.0 - l * l, 0.0));
            float hues  = sqrt(max(dot(square / 49.0 - own * own, vec3(1.0)), 0.0));
            // large shapes, not leaves: those are only noise in a small figure
            float all   = tones + 1.4 * hues, calm = all / (all + 0.9 * rough / 49.0 + 0.01);
            // sky and water rather than leaves, when there are both
            float leaves = smoothstep(0.0, 0.10, mean.g - max(mean.b, 0.96 * mean.r));
            float w     = pow((1.0 - 0.45 * leaves) * all * calm * calm * pow(0.05 + l, 1.7) * (0.25 + smoothstep(-0.05, 0.40, l - 1.5 * tones)), 10.0) * 1e14;
            sum += w * vec4((float(cx) + 0.5) / float(W), (float(cy) + 0.5) / float(H), l - 1.5 * tones, l + 1.7 * tones);
            weight += w;
        }
    sum /= weight;
    return weight < 1e-18 ? vec4(0.5, 0.5, 0.3, 0.7) : sum;
}

// The two colors that part of the wallpaper is made of: the one there is most of, and of the
// others the one that differs most
void pair(vec2 middle, out vec3 one, out vec3 two) {
    vec3 cells[63];
    ivec2 at = ivec2(clamp(middle * vec2(float(W), float(H)), vec2(4.0, 3.0), vec2(float(W) - 5.0, float(H) - 4.0)));
    vec3  sum = vec3(0.0);
    float weight = 1e-4;
    for (int i = 0; i < 63; i++) {
        vec3 c = look(at.x + i % 9 - 4, at.y + i / 9 - 3);
        cells[i] = c;
        float w = 0.02 + pow(dot(c, LUMA), 1.5);
        sum += w * c; weight += w;
    }
    one = sum / weight;
    two = one;
    // (two means, a few rounds)
    float far = 0.0;
    for (int i = 0; i < 63; i++) {
        float d = distance(cells[i], one) * (0.15 + dot(cells[i], LUMA));
        if (d > far) { far = d; two = cells[i]; }
    }
    for (int turn = 0; turn < 5; turn++) {
        vec4 a = vec4(0.0, 0.0, 0.0, 1e-4), b = a;
        for (int i = 0; i < 63; i++) {
            vec3  c = cells[i];
            float w = 0.02 + pow(dot(c, LUMA), 1.5);
            if (distance(c, one) < distance(c, two)) a += w * vec4(c, 1.0); else b += w * vec4(c, 1.0);
        }
        if (a.w > 0.001) one = a.rgb / a.w;
        if (b.w > 0.001) two = b.rgb / b.w;
    }
}

void main() {
    vec4 told;
    if (gl_FragCoord.x > 3.0) {
        vec3 one, two;
        pair(best().xy, one, two);
        told = vec4(gl_FragCoord.x < 4.0 ? one : two, 1.0);
    } else if (gl_FragCoord.x > 2.0) told = best();
    else {
        vec3  mean = vec3(0.0);
        vec2  source = vec2(0.0);
        float weight = 1e-5, high = 0.0;
        for (int y = 0; y < H; y++)
            for (int x = 0; x < W; x++) {
                vec2  at = (vec2(float(x), float(y)) + 0.5) / vec2(float(W), float(H));
                vec3  c  = look(x, y);
                float l  = dot(c, LUMA), w = pow(l, 6.0);
                mean += c; source += at * w; weight += w; high = max(high, l);
            }
        mean /= float(W * H);
        // an even picture has no such place: then the light comes from above
        float strength = smoothstep(0.05, 0.30, high - dot(mean, LUMA));
        source = mix(vec2(0.35, -0.4), source / weight, strength);
        told = gl_FragCoord.x < 1.0 ? vec4(source, strength, 1.0) : vec4(mean, 1.0);
    }
    fragColor = told;
}
