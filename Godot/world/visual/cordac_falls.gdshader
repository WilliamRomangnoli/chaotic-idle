shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec4 c = COLOR;
    float water = smoothstep(0.015, 0.18, c.b - c.r) * smoothstep(0.15, 0.55, c.g);
    float stripe = sin(floor(UV.x * 24.0) * 1.7 + floor(UV.y * 45.0 - TIME * 14.0) * 0.7);
    c.rgb = clamp(c.rgb + vec3(0.035, 0.065, 0.085) * stripe * water, vec3(0.0), vec3(1.0));
    COLOR = c;
}
