shader_type canvas_item;
uniform sampler2D water_mask : filter_nearest, repeat_disable;
void fragment() {
 vec4 base = COLOR;
 vec3 mask = texture(water_mask, UV).rgb;
 vec2 p = floor(UV * vec2(256.0,206.0));
 float stream = smoothstep(0.15,0.90,sin(p.y*0.72+p.x*0.23-TIME*15.0));
 float fine = smoothstep(0.45,0.98,sin(p.y*1.5-p.x*0.75-TIME*23.0));
 float ripple = smoothstep(0.78,0.99,sin(length((p-vec2(95.0,126.0))*vec2(0.65,1.0))*0.55-TIME*5.0));
 float glint = smoothstep(0.84,0.99,sin(p.x*0.27+p.y*0.85-TIME*2.5)*sin(p.x*0.41-p.y*0.12+TIME*1.3));
 float foam = 0.5+0.5*sin(p.x*1.1+p.y*0.8+TIME*8.0);
 vec3 rgb = mix(base.rgb,vec3(0.82,0.96,1.0),clamp(mask.r*(stream*0.40+fine*0.18)+mask.g*(ripple*0.16+glint*0.23)+mask.b*(0.28+foam*0.32),0.0,0.85));
 COLOR = vec4(rgb,base.a);
}
