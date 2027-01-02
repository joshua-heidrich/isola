#version 300 es
precision highp float;

// Two texels per surface. Measure the actual captured wallpaper, never
// the application below the pane. Row 0 holds framebuffer rectangles,
// row 1 the focus level, amount of frost, accent share and local detail.
uniform highp sampler2D drawnTex, wallTex;
uniform float scale, white, sheet, fade;
out vec4 fragColor;
const vec3 LUMA = vec3(.2126, .7152, .0722);

vec4 mark(vec2 p) {
    return texelFetch(drawnTex, ivec2(p * scale), 0) / fade;
}

vec3 sampleAt(vec2 p, float level) {
    vec3 c = textureLod(wallTex, p / vec2(textureSize(wallTex, 0)), level).rgb;
    if (white > 0.) c = pow(max(c, 0.) / white, vec3(1./2.2));
    return clamp(c, 0., 1.);
}

float saturation(vec3 c) {
    float hi = max(max(c.r,c.g),c.b);
    return (hi-min(min(c.r,c.g),c.b))/max(hi,.01);
}

struct Region {
    float mean, fine, span, edge, chroma, saturation, coherence;
};

// Sample both fine texture and changes on the scale of a word. The
// slightly staggered grid avoids locking on to repeating patterns.
Region measure(vec4 box, float unit) {
    vec3 sum = vec3(0.), variance = vec3(0.);
    float coarse = 0., squared = 0., fine = 0., edge = 0., colors = 0.;
    const int W = 24, H = 10;
    const float inv = 1. / float(W*H);
    vec2 stepPx = vec2(3., 0.) * unit;
    vec2 large = vec2(40., 0.) * unit;
    float level = max(0., log2(2.*unit));
    for (int j = 0; j < H; j++)
        for (int i = 0; i < W; i++) {
            vec2 grid = vec2(i,j) + .25 + .5 * fract(vec2(j,i)*.618);
            vec2 p = box.xy + grid / vec2(W,H)*box.zw;
            vec3 c = sampleAt(p,level);
            sum += c;
            vec3 dye = c-dot(c,LUMA);
            variance += dye*dye;
            colors += length(c-dot(c,vec3(1./3.)));
            vec2 dir = (i+j)%2 == 0 ? stepPx : stepPx.yx;
            fine += abs(dot(c-sampleAt(p+dir,level),LUMA));
            dir = (i+j)%2 == 0 ? large : large.yx;
            float y = dot(sampleAt(p,level+3.85),LUMA);
            float next = dot(sampleAt(p+dir*sign(box.xy+.5*box.zw-p),level+3.85),LUMA);
            edge += (next-y)*(next-y);
            coarse += y; squared += y*y;
        }
    vec3 avg = sum*inv;
    float y = dot(avg,LUMA);
    vec3 tint = avg-y;
    float chroma = sqrt(max(0.,dot(variance*inv-tint*tint,vec3(1.))));
    float coherence = length(avg-dot(avg,vec3(1./3.)))/max(.001,colors*inv);
    return Region(y,fine*inv,2.85*sqrt(max(0.,squared*inv-(coarse*inv)*(coarse*inv))),2.1*sqrt(edge*inv),chroma,saturation(avg),coherence);
}

float calm(Region a) {
    return (1.-smoothstep(.065,.19,a.span))*(1.-smoothstep(.008,.028,a.fine));
}

// A colourful shape need not hide its detail unless it crosses the label.
// Measure that strip separately on the active scheme switch.
float labelTexture(vec4 box, float unit) {
    float lo = 1., hi = 0., diff = 0.;
    for (int i=0; i<48; i++) {
        vec2 p = box.xy + box.zw * (vec2(.4,.645)+vec2(.20,.16)*(vec2(i%12,i/12)+.5)/vec2(12.,4.));
        float a = dot(sampleAt(p,0.),LUMA);
        diff += abs(a-dot(sampleAt(p+vec2(unit,0.),0.),LUMA));
        lo = min(lo,a);
        hi = max(hi,a);
    }
    return max(smoothstep(.018,.035,diff/48.),smoothstep(.36,.65,hi-lo));
}

vec4 treatment(vec4 box, int column) {
    bool pair = sheet > .5 && column == 0;
    float unit = scale / 1.25;
    vec4 part = box;
    if (pair) part.w *= .5;
    Region a = measure(part,unit);
    Region b = a;
    if (pair) b = measure(part+vec4(0.,part.w,0.,0.),unit);
    float y = .5*(a.mean+b.mean);
    float frost = min(calm(a),calm(b));
    float tint = 1.-smoothstep(.42,.85,y);
    // The workspace keeps the blurred island background even on a busy scene.
    if (sheet < .5) return vec4(0.,frost,tint,0.);
    float fine = .5*(a.fine+b.fine), chroma = .5*(a.chroma+b.chroma);
    float textureLevel = max(smoothstep(.030,.055,fine),
                             smoothstep(.018,.040,fine)*smoothstep(.105,.20,chroma));
    float bold = smoothstep(.135,.19,.5*(a.edge+b.edge))*smoothstep(.09,.20,chroma);
    float blur = max(3.8*textureLevel,5.37*bold);
    float shine = 0.;
    if (pair) {
        blur = max(blur,3.8*smoothstep(.18,.32,max(a.edge,b.edge)));
        shine = smoothstep(.06,.099,max(a.span,b.span))*(1.-smoothstep(.008,.028,fine))
              * (1.-smoothstep(.2,2.,blur))*(1.-smoothstep(.40,.74,y));
        // Preserve the colour of dark glass with scattered lights.
        float keep = (1.-smoothstep(.15,.26,y))*smoothstep(.15,.39,.5*(a.saturation+b.saturation))
                   * smoothstep(.001,.0035,max(a.fine,b.fine));
        if (frost > 0.) {
            frost *= 1.-keep;
            shine *= 1.-keep;
        }
    } else if (column == 4 && blur > 0.) {
        float color = smoothstep(.91,.97,a.coherence)*smoothstep(.40,.56,a.saturation);
        blur *= 1.-color*(1.-smoothstep(.04,.055,fine))*(1.-labelTexture(box,unit));
    }
    return vec4(blur,frost,tint,shine);
}

void main() {
    fragColor = vec4(0.);
    int column = int(gl_FragCoord.x);
    if ((sheet < .5 && column != 0) || fade < .5) return;
    // GlassRegion.qml. A missing mark (including older shells) is a no-op.
    vec4 key = mark(vec2(1.5,6.5));
    if (key.a < .95 || key.r > .03 || key.g < .97 || key.b < .005) return;
    vec3 coarse = mark(vec2(6.5,1.5)).rgb;
    vec3 fine = mark(vec2(6.5)).rgb;
    vec4 box = vec4(16.*(round(255.*coarse.xy)+fine.xy),765.*coarse.z,255.*fine.z)*scale;
    if (min(box.z,box.w) < 8.*scale) return;
    if (column != 0) {
        // ControlSheet: two 82-unit rows anchor a grid of 84-unit switches.
        float unit = box.w/164., gap = 12.*unit;
        vec2 size = vec2((box.z-gap)*.5,84.*unit);
        box.y += box.w+gap;
        box.xy += vec2((column-1)%2,(column-1)/2)*(size+gap);
        box.zw = size;
    }
    if (gl_FragCoord.y < 1.) {
        fragColor = box;
        return;
    }
    vec4 style = treatment(box,column);
    style.xyw *= clamp(key.b,0.,1.)*smoothstep(.55,1.,fade);
    fragColor = style;
}
