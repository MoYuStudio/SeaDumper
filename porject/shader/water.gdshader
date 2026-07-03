shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;

// Godot 4.x 深度纹理声明
uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;

// Water color
uniform vec4 out_color: source_color = vec4(0.0, 0.2, 1.0, 1.0);
// Amount of height for each triangle
uniform float amount: hint_range(0.2, 5.0, 0.1) = 0.8;
// The speed of the trangles height change
uniform float speed: hint_range(0.1, 5.0, 0.1) = 1.0;
// Beer factor
uniform float beer_factor = 0.2;
uniform float metallic = 0.6;
uniform float specular = 0.5;
uniform float roughness = 0.2;

float generateOffset(float x, float z, float val1, float val2, float time) {
	float radiansX = ((mod(x + z * x * val1, amount) / amount) + (time * speed) * mod(x * 0.8 + z, 1.5)) * 2.0 * 3.14159265359;
	float radiansZ = ((mod(val2 * (z * x + x * z), amount) / amount) + (time * speed) * 2.0 * mod(x, 2.0)) * 2.0 * 3.14159265359;
	return amount * 0.5 * (sin(radiansZ) * cos(radiansX));
}

vec3 applyDistortion(vec3 vertex, float time) {
	float xd = generateOffset(vertex.x, vertex.z, 0.2, 0.1, time);
	float yd = generateOffset(vertex.x, vertex.z, 0.1, 0.3, time);
	float zd = generateOffset(vertex.x, vertex.z, 0.15, 0.2, time);
	return vertex + vec3(xd, yd, zd);
}

void vertex() {
	VERTEX = applyDistortion(VERTEX, TIME * 0.1);
}

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	METALLIC = metallic;
	SPECULAR = specular;
	ROUGHNESS = roughness;
	ALBEDO = out_color.rgb;
	
	if (beer_factor > 0.0) {
		// Godot 4.x 深度采样
		float depth = textureLod(depth_texture, SCREEN_UV, 0.0).r;
		
		// 将深度转换为线性深度
		depth = depth * 2.0 - 1.0;
		
		// 使用逆投影矩阵获取视图空间位置
		vec4 view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
		view_pos.xyz /= view_pos.w;
		
		// 计算水面到水底的距离
		float surface_depth = -VERTEX.z;
		float bottom_depth = -view_pos.z;
		float water_depth = bottom_depth - surface_depth;
		
		// Beer-Lambert 定律
		float alpha = exp(-water_depth * beer_factor);
		ALPHA = clamp(alpha, 0.0, 1.0) * out_color.a;
	} else {
		ALPHA = out_color.a;
	}
}