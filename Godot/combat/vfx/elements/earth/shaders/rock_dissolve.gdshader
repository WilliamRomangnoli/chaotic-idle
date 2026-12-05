shader_type canvas_item;
render_mode unshaded;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
void fragment() {
    vec4 base = COLOR;
    vec2 cell = floor(UV / TEXTURE_PIXEL_SIZE / 3.0);
    float noise = fract(sin(dot(cell, vec2(12.9898, 78.233)) + seed) * 43758.5453);
    float keep = step(progress, noise);
    float edge = step(noise, progress + 0.07) * keep * step(0.001, progress);
    COLOR = vec4(mix(base.rgb, base.rgb * 0.65, edge), base.a * keep);
}
