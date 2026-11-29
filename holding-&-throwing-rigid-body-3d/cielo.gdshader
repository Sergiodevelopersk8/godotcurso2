shader_type sky;

uniform sampler2D sky_texture : source_color, filter_linear;

void sky() {
	vec3 col = texture(sky_texture, SKY_COORDS).rgb;
	COLOR = col;
}
