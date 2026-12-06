shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength : hint_range(0.0,1.0) = 0.0;
void fragment(){
 vec2 p = UV - vec2(0.5);
 float mask = (1.0-smoothstep(0.12,0.5,length(p)))*strength;
 vec2 d = vec2(sin(p.y*38.0-TIME*9.0),cos(p.x*30.0+TIME*7.0))*SCREEN_PIXEL_SIZE*2.0*mask;
 COLOR = vec4(texture(screen_tex,SCREEN_UV+d).rgb,mask*0.55);
}
