shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_opaque;

uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float scroll_speed = 1.5;
uniform float line_thickness : hint_range(0.01, 0.2) = 0.04;
uniform float lateral_edge_thickness : hint_range(0.01, 0.2) = 0.05;
uniform float wave_frequency : hint_range(1.0, 10.0) = 6.0;

// UV.y：0=船尾（新），1=轨迹末端（旧）
uniform float tail_fade_start : hint_range(0.0, 0.95) = 0.15;
uniform float tail_fade_length : hint_range(0.05, 1.0) = 0.8;
uniform float tail_fade_power : hint_range(0.3, 3.0) = 1.4;

void fragment() {
	float time_offset = TIME * scroll_speed * 0.2;

	float vertical_loop = UV.y - time_offset;
	float arch_curve = abs(cos(UV.x * 3.14159265));
	float repeating_wave_grid = fract(vertical_loop * wave_frequency + arch_curve * 0.6);

	float arch_lines = step(0.5 - line_thickness, repeating_wave_grid)
		* step(repeating_wave_grid, 0.5 + line_thickness);

	float left_edge = step(0.0, UV.x) * step(UV.x, lateral_edge_thickness);
	float right_edge = step(1.0 - lateral_edge_thickness, UV.x) * step(UV.x, 1.0);
	float lateral_borders = max(left_edge, right_edge);

	float fade_end = min(tail_fade_start + tail_fade_length, 1.0);
	float tail_fade = 1.0 - smoothstep(tail_fade_start, fade_end, UV.y);
	tail_fade = pow(tail_fade, tail_fade_power);

	float pattern = max(arch_lines, lateral_borders);
	ALBEDO = foam_color.rgb;
	ALPHA = pattern * tail_fade * foam_color.a;
}
