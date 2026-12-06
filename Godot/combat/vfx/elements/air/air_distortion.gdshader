shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float heat : hint_range(0.0,1.0) = 1.0;
void fragment(){
 vec2 p = UV - vec2(0.5,0.5);
 float mask = (1.0-smoothstep(0.15,0.5,length(p)));
 float wave = sin(p.y*45.0-TIME*12.0)+heat*0.5*sin(p.y*80.0+TIME*18.0);
 vec2 offset = vec2(wave,cos(p.x*32.0+TIME*9.0))*SCREEN_PIXEL_SIZE*1.8*mask;
 COLOR = vec4(texture(screen_tex,SCREEN_UV+offset).rgb,mask*0.7);
}
