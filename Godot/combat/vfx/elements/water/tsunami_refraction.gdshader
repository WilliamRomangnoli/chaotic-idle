shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
void fragment(){
 vec2 p = UV*2.0-1.0;
 float mask = 1.0-smoothstep(0.35,1.0,length(p));
 vec2 flow = vec2(sin(p.y*13.0+TIME*7.0),cos(p.x*12.0-TIME*5.0));
 vec3 scene = texture(screen_tex,SCREEN_UV+flow*SCREEN_PIXEL_SIZE*1.5*mask).rgb;
 COLOR = vec4(scene,mask*0.32);
}
