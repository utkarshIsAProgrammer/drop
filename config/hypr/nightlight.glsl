#version 300 es
precision mediump float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

void main() {
    vec4 c = texture(tex, v_texcoord);
    // Warm ~3800K blue-light filter
    c.rgb *= vec3(1.0, 0.87, 0.70);
    fragColor = c;
}
