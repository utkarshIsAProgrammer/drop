#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float edge;
};
layout(binding = 1) uniform sampler2D sourceTex;

void main() {
    vec2 p = (qt_TexCoord0 - vec2(0.5)) * 2.0;
    float d = length(p);
    float m = 1.0 - smoothstep(1.0 - edge, 1.0, d);
    fragColor = texture(sourceTex, qt_TexCoord0) * m * qt_Opacity;
}
