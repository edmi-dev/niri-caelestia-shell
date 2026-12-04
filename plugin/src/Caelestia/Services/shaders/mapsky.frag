#version 440

// NIRI-PORT(F22): the weather over the map wallpaper (fork-only file), after the manga page of amo-launcher-pixel.
// Screentone clouds drifting with the wind (cov: how much of the sky, 0 none; wv: their way, units a second), fog
// in bands, rain in slanted streaks (rain: 1 drizzle to 6 downpour), snow in flakes (snow: 1 light, 2 heavy), speed
// lines in a strong wind (gusts: how many) and a thunderstorm that strikes now and then. Clear where there is none
// of it, so the map shows through. ink and paper are the map's two colours, light and dark the same two by tone.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 ink;
    vec4 paper;
    vec4 light;
    vec4 dark;
    vec2 res;
    // The picture's width in the map's own units (2.5 of its pixels)
    float dpw;
    float tm;
    // Clouds
    float cov;
    vec2 wv;
    float seed;
    // Fog: 1 when there is some; drift: how fast it and the gusts cross the map
    float fog;
    float drift;
    // Rain and snow lean with the wind
    float rain;
    float snow;
    float lean;
    // Speed lines: how many, and which way they fly (1 or -1)
    float gusts;
    float side;
    float thunder;
};

float h1(float n) {
    return fract(sin(n * 12.9898) * 43758.5453);
}

float h2(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vn(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), u.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * vn(p);
        p = p * 2.03 + vec2(17.0, 9.0);
        a *= 0.5;
    }
    return v;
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

float seg(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a;
    vec2 ba = b - a;
    float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * t);
}

float cover(float d, float w, float aa) {
    return 1.0 - smoothstep(w - aa, w + aa, d);
}

// One more layer over what is there, premultiplied.
vec4 over(vec4 under, vec3 col, float a) {
    a = clamp(a, 0.0, 1.0);
    return vec4(col * a + under.rgb * (1.0 - a), a + under.a * (1.0 - a));
}

void main() {
    float s = res.x / dpw;
    vec2 q = qt_TexCoord0 * res / s;
    float aa = 0.7 / s;
    float W = dpw;
    float H = res.y / s;
    vec4 o = vec4(0.0);

    // Clouds: soft shapes, solid in the middle and breaking up into dots toward the edge, a darker tone underneath.
    if (cov > 0.0) {
        vec2 c = (q - wv * tm) * vec2(0.0072, 0.0158) + vec2(seed * 3.1, seed * 1.7);
        float n = fbm(c);
        float d = n - mix(0.69, 0.615, cov) - 0.07 * q.y / H;
        if (d >= -0.03) {
            float body = dots(q, smoothstep(-0.03, 0.06, d), 3.0, aa);
            float under = clamp((fbm(c - vec2(0.0, 0.11)) - n) * 9.0 + 0.1, 0.0, 0.55) * smoothstep(0.02, 0.08, d);
            float k = dots(q + vec2(1.5, 0.0), under, 3.0, aa);
            o = over(o, mix(light.rgb, dark.rgb, k), body);
        }
    }

    // Fog: six pale bands sliding across.
    if (fog > 0.5) {
        float span = W + 200.0;
        for (int i = 0; i < 6; i++) {
            float fi = float(i);
            float fw = W * (0.5 + h2(vec2(fi, 31.0)) * 0.5);
            float fh = 8.0 + h2(vec2(fi, 34.0)) * 10.0;
            float period = span + fw;
            float x = mod(mod(h2(vec2(fi, 32.0)) * period + tm * drift * (0.5 + h2(vec2(fi, 33.0))), period) + period, period) - fw - 100.0;
            float y = H * (0.12 + fi * 0.14);
            vec2 e = abs(q - vec2(x + fw * 0.5, y + fh * 0.5)) - vec2(fw * 0.5, fh * 0.5) + fh * 0.5;
            float sd = length(max(e, vec2(0.0))) + min(max(e.x, e.y), 0.0) - fh * 0.5;
            o = over(o, light.rgb, cover(sd, 0.0, aa) * 0.4);
        }
    }

    // Rain: streaks leaning with the wind, one to a cell at most; the harder it rains, the more cells have one,
    // the longer it is and the faster it falls.
    if (rain > 0.5) {
        float lv = rain;
        float count = lv < 1.5 ? 12.0 : lv < 2.5 ? 16.0 : lv < 3.5 ? 26.0 : lv < 4.5 ? 44.0 : lv < 5.5 ? 70.0 : 100.0;
        float len = lv < 1.5 ? 5.0 : lv < 2.5 ? 7.0 : lv < 3.5 ? 10.0 : lv < 4.5 ? 13.0 : lv < 5.5 ? 18.0 : 24.0;
        float fall = (lv < 1.5 ? 0.45 : lv < 2.5 ? 0.6 : lv < 3.5 ? 0.7 : lv < 4.5 ? 0.8 : lv < 5.5 ? 0.95 : 1.1) * 406.0;
        vec2 cell = vec2(9.0, 60.0);
        // As many to a patch of the map as the phone's page has over its own, 412 by 406
        float chance = count * cell.x * cell.y / (412.0 * 406.0);
        float u = q.x - lean * q.y;
        float col = floor(u / cell.x);
        float yy = q.y - tm * fall * (0.8 + 0.4 * h1(col));
        float row = floor(yy / cell.y);
        if (h2(vec2(col, row)) < chance) {
            float fy = yy - row * cell.y;
            float top = h2(vec2(col + 7.0, row)) * (cell.y - len);
            float cx = (0.2 + 0.6 * h2(vec2(col, row + 3.0))) * cell.x;
            float dist = abs(u - col * cell.x - cx) / sqrt(1.0 + lean * lean);
            float a = cover(dist, lv < 2.5 ? 0.5 : lv < 4.5 ? 0.6 : 0.75, aa) * smoothstep(top - aa, top + aa, fy) * (1.0 - smoothstep(top + len - aa, top + len + aa, fy));
            o = over(o, ink.rgb, a * (lv < 2.5 ? 0.45 : 0.6));
        }
    }

    // Snow: flakes swaying down, a rim of paper round a dot of ink.
    if (snow > 0.5) {
        float cell = 40.0;
        float chance = (snow > 1.5 ? 60.0 : 28.0) * cell * cell / (412.0 * 386.0);
        float u = q.x - lean * 0.6 * q.y;
        float col = floor(u / cell);
        float yy = q.y - tm * (27.0 + 23.0 * h1(col + 41.0));
        float row = floor(yy / cell);
        float hh = h2(vec2(col, row) + 43.0);
        if (hh < chance) {
            float big = h2(vec2(col, row) + 44.0) * 1.6;
            vec2 at = vec2((0.5 + (h2(vec2(col + 5.0, row)) - 0.5) * 0.4) * cell + sin(tm * 1.3 + hh * 60.0) * 7.0, (0.5 + (h2(vec2(col, row + 5.0)) - 0.5) * 0.4) * cell);
            float dist = length(vec2(u - col * cell, yy - row * cell) - at);
            o = over(o, paper.rgb, cover(dist, 2.6 + big, aa));
            o = over(o, ink.rgb, cover(dist, 1.4 + big, aa));
        }
    }

    // A wind that bends trees: speed lines flying across, a long one and a shorter one under it.
    if (gusts > 0.5) {
        for (int i = 0; i < 5; i++) {
            if (float(i) >= gusts)
                break;
            float fi = float(i);
            float turn = tm / (2.2 + h2(vec2(fi, 51.0)) * 2.0) + h2(vec2(fi, 52.0));
            float w = fract(turn) / 0.3;
            if (w < 1.0) {
                float ll = 50.0 + h2(vec2(fi, 53.0)) * 70.0;
                float hx = side > 0.0 ? w * (W + ll) : W - w * (W + ll);
                float hy = 12.0 + h2(vec2(fi, floor(turn))) * H * 0.85;
                o = over(o, ink.rgb, cover(seg(q, vec2(hx, hy), vec2(hx - side * ll, hy - lean * 4.0)), 0.8, aa) * 0.8);
                o = over(o, ink.rgb, cover(seg(q, vec2(hx - side * ll * 0.2, hy + 5.0), vec2(hx - side * ll * 0.75, hy + 5.0 - lean * 2.0)), 0.5, aa) * 0.6);
            }
        }
    }

    // Thunder: every seven seconds or so the sky flashes twice and a bolt comes down.
    if (thunder > 0.5) {
        float k = floor(tm / 7.0);
        float ph = tm - k * 7.0;
        if (h2(vec2(k, 60.0)) > 0.3 && ph < 0.5) {
            if (ph < 0.14 || ph > 0.3)
                o = over(o, light.rgb, 0.25);
            float bx = (0.15 + h2(vec2(k, 61.0)) * 0.7) * W;
            float dist = 100000.0;
            vec2 a = vec2(bx, 0.0);
            for (int j = 1; j < 8; j++) {
                float fj = float(j);
                vec2 b = vec2(bx + (h2(vec2(k, 62.0 + fj)) - 0.5) * 46.0 + fj * 5.0, fj * H * 0.075);
                dist = min(dist, seg(q, a, b));
                a = b;
            }
            o = over(o, dark.rgb, cover(dist, 3.5, aa));
            o = over(o, light.rgb, cover(dist, 1.25, aa));
        }
    }

    fragColor = o * qt_Opacity;
}
