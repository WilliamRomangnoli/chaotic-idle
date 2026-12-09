shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float strength = 0.0;
void fragment() {
 float mask = sin(UV.x * 3.14159) * sin(UV.y * 3.14159);
 vec2 shift = vec2(sin(UV.x * 37.0 + TIME * 12.0), cos(UV.x * 24.0 - TIME * 9.0)) * SCREEN_PIXEL_SIZE * 1.4 * mask * strength;
 COLOR = vec4(texture(screen_tex, SCREEN_UV + shift).rgb, mask * strength * 0.36);
}
