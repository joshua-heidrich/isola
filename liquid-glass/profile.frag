#version 300 es
precision highp float;

// The first three rows hold rectangles, material parameters and the local
// colour with its corner radius. The remaining 64 x 36 cells index the
// overlapping surfaces, so even a long list costs a bounded number of
// lookups per pixel in milk.frag.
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

// A colourful shape need not hide its detail unless it crosses the caption.
// Sample across the text band of a short control.
float labelTexture(vec4 box, float unit, bool row) {
    // An icon tile has a centred caption below the icon. A navigation
    // row has two lines of type starting just beyond the leading icon.
    vec4 band = row ? vec4(.16,.24,.34,.52) : vec4(.4,.645,.20,.16);
    float lo = 1., hi = 0., diff = 0.;
    for (int i=0; i<48; i++) {
        vec2 p = box.xy + box.zw * (band.xy+band.zw*(vec2(i%12,i/12)+.5)/vec2(12.,4.));
        float a = dot(sampleAt(p,0.),LUMA);
        diff += abs(a-dot(sampleAt(p+vec2(unit,0.),0.),LUMA));
        lo = min(lo,a);
        hi = max(hi,a);
    }
    return max(smoothstep(.018,.035,diff/48.),smoothstep(.36,.65,hi-lo));
}

// Plate.Content. Apply the same rules across pages and wallpaper changes.
const int CONTROL = 0, PAIRED_ROWS = 1, CAPTION = 2, READING = 3, PLOT = 4, ROW_LABEL = 5, DENSE = 6;
vec4 treatment(vec4 box, int role) {
    bool pair = sheet > .5 && role == PAIRED_ROWS;
    float unit = scale / 1.25;
    vec4 part = box;
    if (pair) part.w *= .5;
    Region a = measure(part,unit);
    Region b = a;
    if (pair) b = measure(part+vec4(0.,part.w,0.,0.),unit);
    float y = .5*(a.mean+b.mean);
    float frost = min(calm(a),calm(b));
    float tint = 1.-smoothstep(.42,.85,y);
    float fine = .5*(a.fine+b.fine), chroma = .5*(a.chroma+b.chroma);
    float textureLevel = max(smoothstep(.030,.055,fine),
                             smoothstep(.018,.040,fine)*smoothstep(.105,.20,chroma));
    float bold = smoothstep(.135,.19,.5*(a.edge+b.edge))*smoothstep(.09,.20,chroma);
    float blur = max(3.8*textureLevel,5.37*bold);
    // Give measurements the same protection on either kind of surface.
    if (role == PLOT) blur = 5.6 + .8*max(smoothstep(.04,.24,a.span),textureLevel);
    if (role == READING) blur = max(blur,3.8*smoothstep(.04,.18,a.span));
    // Many short labels read as one group. Hold a common focus across
    // them and leave enough colour to distinguish an active filter.
    if (role == DENSE) {
        blur = 4.2 + 1.4*max(smoothstep(.08,.30,a.span),textureLevel);
        frost = max(frost,.74);
    }
    // Islands only use this to increase their existing blur. Sharp
    // wallpaper is reserved for lettering and never for an active surface.
    if (sheet < .5) {
        // Compact selections need a clear edge even above a noisy scene.
        float compact = 1.-smoothstep(48.,96.,max(box.z,box.w)/scale);
        frost = max(frost,.94*compact);
        return vec4(blur,frost,tint,0.);
    }
    // A group of small dark branches can cross several lines even with
    // little average colour variation. Keep broad silhouettes intact.
    if (role == CONTROL)
        blur = max(blur, 3.8*smoothstep(.009,.021,fine)*smoothstep(.044,.12,a.span));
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
    } else if (role == CAPTION || role == ROW_LABEL) {
        // One large silhouette can stay visible where a mass of small,
        // competing colours would interfere with a short label.
        blur *= max(smoothstep(.025,.046,fine),smoothstep(.06,.14,chroma));
        float color = smoothstep(.91,.97,a.coherence)*smoothstep(.40,.56,a.saturation);
        float crossing = labelTexture(box,unit,false);
        blur *= 1.-color*(1.-smoothstep(.04,.055,fine))*(1.-crossing);
        // Repeated, differently coloured edges at the scale of the letters
        // can compete with them even if the image has a coherent palette.
        if (role == ROW_LABEL) crossing = max(crossing,labelTexture(box,unit,true));
        float busy = smoothstep(.025,.038,fine)*smoothstep(.06,.10,chroma);
        float interference = role == ROW_LABEL ? crossing : smoothstep(.16,.19,a.edge)*smoothstep(.90,1.,crossing);
        blur = max(blur,3.8*busy*interference);
    }
    return vec4(blur,frost,tint,shine);
}

// GlassMap.qml uses a two-byte position and size, plus radius and role.
vec4 rectangle(int index, out float radius, out int role) {
    float x = 10. + 4.*float(index-1);
    vec3 a = mark(vec2(x,1.)).rgb, b = mark(vec2(x,3.)).rgb;
    vec2 c = mark(vec2(x,5.)).rg, d = mark(vec2(x,7.)).rg;
    radius = a.b * 128. * scale;
    role = int(round(255.*b.b));
    return (32.*(round(255.*vec4(a.r,b.r,c.r,d.r))+vec4(a.g,b.g,c.g,d.g))
            - vec4(1024.,1024.,0.,0.))*scale;
}

void mapped(int column, int row, int count) {
    if (row >= 3) {
        vec2 cell = vec2(textureSize(wallTex,0))/vec2(64.,36.);
        vec2 center = (gl_FragCoord.xy-vec2(0.,3.))*cell;
        vec4 candidates = vec4(0.);
        int n = 0;
        for (int i=1; i<=count; i++) {
            float radius;
            int role;
            vec4 r = rectangle(i,radius,role);
            if (all(lessThanEqual(abs(center-r.xy-.5*r.zw),.5*(cell+r.zw)+2.))) {
                candidates[n++] = float(i);
                if (n == 4) break;
            }
        }
        fragColor = candidates;
        return;
    }
    if (column == 0) { fragColor.w = -1.; return; }
    if (column > count) return;
    float radius;
    int role;
    vec4 box = rectangle(column,radius,role);
    if (min(box.z,box.w) < 4.*scale) return;
    if (row == 0) fragColor = box;
    else if (row == 1) {
        fragColor = treatment(box,role);
        fragColor.xyw *= smoothstep(.55,1.,fade);
    } else {
        vec3 avg = vec3(0.);
        float lod = max(1.,log2(min(box.z,box.w)*.25));
        for (int i=0; i<16; i++)
            avg += sampleAt(box.xy+box.zw*((vec2(i%4,i/4)+.5)*.25),lod);
        fragColor = vec4(avg/16.,radius);
    }
}

void main() {
    fragColor = vec4(0.);
    int column = int(gl_FragCoord.x);
    if (fade < .5) return;
    int row = int(gl_FragCoord.y);
    vec4 key = mark(vec2(1.5,6.5));
    if (key.a < .95 || key.g < .97) return;
    if (abs(key.r-.5) < .03) {
        mapped(column,row,clamp(int(round(255.*key.b)),0,63));
        return;
    }
    if (row > 1 || column >= 5 || (sheet < .5 && column != 0)) return;
    // GlassRegion.qml. A missing mark (including older shells) is a no-op.
    if (key.r > .03 || key.b < .005) return;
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
    vec4 style = treatment(box,column == 0 ? PAIRED_ROWS : CAPTION);
    style.xyw *= clamp(key.b,0.,1.)*smoothstep(.55,1.,fade);
    fragColor = style;
}
