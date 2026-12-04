#version 440

// NIRI-PORT(F22): the sea under the map wallpaper (fork-only file), after the manga page of amo-launcher-pixel.
// The map server cuts the sea out of its pictures; this is drawn under them: water in the map's own screentone,
// swells rolling onto the shore (s0..s15: its stretches as the camera sees them, "ax ay bx by" as fractions of the
// picture), foam where they break, whitecaps in a wind (gale 0..1, running along wdir), rings in the rain (wet: 1,
// or 2 for a downpour), all of it flattened by fog (haze). In the two colours the map was drawn with.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 ink;
    vec4 paper;
    vec2 res;
    // The picture's width in the map's own units (2.5 of its pixels)
    float dpw;
    float tm;
    float gale;
    vec2 wdir;
    float wet;
    float haze;
    vec4 s0;
    vec4 s1;
    vec4 s2;
    vec4 s3;
    vec4 s4;
    vec4 s5;
    vec4 s6;
    vec4 s7;
    vec4 s8;
    vec4 s9;
    vec4 s10;
    vec4 s11;
    vec4 s12;
    vec4 s13;
    vec4 s14;
    vec4 s15;
};

float h2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float n2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), u.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float dots(vec2 q, float tone, float cell, float aa) {
    if (tone < 0.03)
        return 0.0;
    vec2 r = vec2(q.x + q.y, q.y - q.x) * 0.70710678 / cell;
    float d = length(fract(r) - 0.5);
    float rad = sqrt(clamp(tone, 0.0, 1.0)) * 0.72;
    float w = aa / cell;
    return 1.0 - smoothstep(rad - w, rad + w, d);
}

float cover(float d, float w, float aa) {
    return 1.0 - smoothstep(w - aa, w + aa, d);
}

void main() {
    vec4 shore[16] = vec4[16](s0, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11, s12, s13, s14, s15);

    float s = res.x / dpw;
    vec2 q = qt_TexCoord0 * res / s;
    float aa = 0.7 / s;
    // The map's ground, seen flat: the picture is wider than it's tall by the camera's slant.
    vec2 gs = vec2(1.0 / 1.2247, 1.0 / 0.7071);
    vec2 g = q * gs;
    vec2 sc = vec2(dpw, res.y / s) * gs;

    // How far out from the shore, and how far along it.
    float d = 100000.0;
    float along = 0.0;
    for (int i = 0; i < 16; i++) {
        vec2 a = shore[i].xy * sc;
        vec2 ba = shore[i].zw * sc - a;
        float l2 = dot(ba, ba);
        float t = l2 < 0.0001 ? 0.0 : clamp(dot(g - a, ba) / l2, 0.0, 1.0);
        float dd = length(g - a - ba * t);
        if (dd < d) {
            d = dd;
            along = float(i) + t;
        }
    }

    float len = mix(30.0, 17.0, gale);
    float bend = (n2(vec2(along * 0.9, d * 0.02 - tm * 0.02)) - 0.5) * 10.0;
    float ph = (d + bend) / len + tm * mix(0.09, 0.24, gale);
    float f = fract(ph);
    float id = floor(ph);
    // How strong the swell is along its front: it rises and dies away.
    float str = smoothstep(0.3, 0.75, n2(vec2(along * 1.3 + id * 5.7, id * 1.3 + tm * 0.04)));
    // Still water behind each swell, a slow rise to its crest at the landward edge; taller as it nears the beach.
    float amp = mix(0.28, 0.7, gale) * (1.0 - 0.5 * haze) * (1.0 + 0.35 * (1.0 - smoothstep(8.0, 60.0, d)));
    float tone = 0.05 + amp * pow(1.0 - f, 2.4) * (0.3 + 0.7 * str);
    float k = dots(q, tone, 2.6, aa);

    // Foam on the crest where the swell is strong, a broken line behind it where it's stronger still. Close to the
    // beach every swell breaks: its foam thickens and trails a second line, and it melts away on the sand.
    float front = f * len;
    float surf = 1.0 - smoothstep(5.0, 20.0 + 8.0 * gale, d);
    float th = mix(0.62, 0.22, gale) + 0.3 * haze - 0.9 * surf;
    float land = smoothstep(0.8, 3.5, d);
    k = max(k, cover(abs(front - 1.4 - 0.5 * surf), 0.75 + 0.8 * surf, aa) * smoothstep(th, th + 0.15, str) * land);
    k = max(k, cover(abs(front - 4.6 - surf), 0.5, aa) * smoothstep(th + 0.25, th + 0.4, str) * step(0.5 - 0.2 * surf, n2(vec2(along * 9.0, id * 9.1))) * land);

    // Whitecaps from a fresh breeze up: short strokes across the wind, running with it, each coming and going.
    if (gale > 0.35) {
        vec2 c = vec2(dot(g, wdir) - tm * (4.0 + 8.0 * gale), dot(g, vec2(-wdir.y, wdir.x)));
        vec2 cell = vec2(24.0, 11.0);
        vec2 ci = floor(c / cell);
        vec2 cf = c - (ci + 0.5) * cell;
        float hh = h2(ci);
        if (hh < (gale - 0.35) * 1.3) {
            float life = fract(hh * 37.0 + tm * 0.25);
            float jx = (h2(ci + 4.0) - 0.5) * 12.0;
            k = max(k, cover(abs(cf.x - jx + 0.07 * cf.y * cf.y), 0.6, aa) * (1.0 - smoothstep(2.5, 4.0, abs(cf.y))) * sin(3.14159 * life));
        }
    }

    // Rain: rings that open where drops land and fade, more of them in a downpour.
    if (wet > 0.5) {
        vec2 ci = floor(g / 15.0);
        float cyc = tm / 1.4 + h2(ci + 3.7) * 9.0;
        float n = floor(cyc);
        float t = fract(cyc);
        vec2 o = (vec2(h2(ci + n * 1.3), h2(ci.yx + n * 2.1 + 5.0)) - 0.5) * 3.0;
        if (h2(ci + n * 0.7 + 11.0) < (wet > 1.5 ? 0.85 : 0.45))
            k = max(k, cover(abs(length(g - (ci + 0.5) * 15.0 - o) - t * 5.5), 0.45, aa * 1.4) * (1.0 - t));
    }

    fragColor = vec4(mix(paper.rgb, ink.rgb, clamp(k, 0.0, 1.0)), 1.0) * qt_Opacity;
}
