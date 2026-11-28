shader_type spatial;
render_mode unshaded;

uniform vec3 center_color : source_color = vec3(0.970, 0.970, 1.0);
uniform vec3 edge_color : source_color = vec3(0.8, 0.8, 0.8);
uniform float falloff : hint_range(0.1, 5.0) = 3.5;

void fragment() {
	vec2 center_dist = abs(UV - vec2(0.5)) * 2.0; 
	float edge_gradient = pow(max(center_dist.x, center_dist.y), falloff);
	ALBEDO = mix(center_color, edge_color, edge_gradient);
	ALBEDO *= COLOR.rgb;
}