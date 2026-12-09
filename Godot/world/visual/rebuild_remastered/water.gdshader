shader_type canvas_item;
uniform float speed = 0.7;
void fragment() {
 vec4 c = COLOR;
 float mask = smoothstep(0.015,0.18,c.b-c.r);
 float wave = sin(floor(UV.x*24.0)*1.7+floor(UV.y*70.0-TIME*speed*20.0)*0.7);
 c.rgb = clamp(c.rgb + vec3(0.035,0.065,0.085)*wave*mask,vec3(0.0),vec3(1.0));
 COLOR = c;
}
