#version 440
// Majesty digit rain, fully on the GPU.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    vec2 res;
};
layout(binding = 1) uniform sampler2D atlas;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void main() {
    const float colW = 22.0;
    const float rowH = 20.0;
    vec2 px = qt_TexCoord0 * res;
    float c = floor(px.x / colW);

    float speed = (1.2 + hash(vec2(c, 1.0)) * 3.2) * 30.0;          // px per second
    float len = 6.0 + floor(hash(vec2(c, 2.0)) * 18.0);              // glyphs per trail
    float cycle = res.y + len * rowH + 60.0 + hash(vec2(c, 3.0)) * 300.0;
    float t = time * speed + hash(vec2(c, 4.0)) * cycle;
    float drop = floor(t / cycle);                                    // which pass of the column
    float headY = mod(t, cycle) - 20.0;

    float dy = headY - px.y + rowH * 0.5;                             // distance behind the head
    vec4 col = vec4(0.0);
    if (dy >= 0.0) {
        float k = floor(dy / rowH);
        if (k < len) {
            float cy = 1.0 - fract(dy / rowH);
            float cx = (px.x - c * colW - (colW - 16.0) * 0.5) / 16.0;
            if (cx >= 0.0 && cx <= 1.0) {
                float flick = floor(time * (0.4 + hash(vec2(c, k + drop * 31.0)) * 1.6));
                float g = floor(hash(vec2(c * 7.0 + k, drop * 13.0 + flick)) * 10.0);
                float a = texture(atlas, vec2((g + cx) / 10.0, cy)).a;
                if (k < 1.0)
                    col = vec4(1.0, 0.745, 0.706, 1.0) * (a * 0.55);
                else
                    col = vec4(1.0, 0.176, 0.176, 1.0) * (a * (1.0 - k / len) * 0.22);
            }
        }
    }
    fragColor = col * qt_Opacity;
}
