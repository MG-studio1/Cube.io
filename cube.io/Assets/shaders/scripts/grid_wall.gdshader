shader_type spatial;
render_mode unshaded;

uniform vec4 line_color : source_color = vec4(0.2, 0.2, 0.2,1.0);
uniform vec4 bg_color : source_color = vec4(0.067, 0.067, 0.067,1.0);
uniform float cell_size = 0.05;

void fragment() {
    vec2 uv = UV / cell_size;
    vec2 grid = abs(fract(uv - 0.5) - 0.5) / fwidth(uv);
    float line = min(grid.x, grid.y);
    float mask = 1.0 - min(line, 1.0);
    ALBEDO = mix(bg_color.rgb, line_color.rgb, mask);
    EMISSION = mix(vec3(0.0), line_color.rgb, mask) * 2.0;
}