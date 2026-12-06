shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength : hint_range(0.0,1.0) = 0.0;
void fragment() {
    float mask = sin(clamp(UV.x,0.0,1.0)*3.14159)*sin(clamp(UV.y,0.0,1.0)*3.14159);
    vec2 wave = vec2(sin(SCREEN_UV.y*240.0-TIME*16.0),cos(SCREEN_UV.x*190.0+TIME*12.0));
    vec2 offset = wave*SCREEN_PIXEL_SIZE*2.5*mask*strength;
    COLOR = vec4(texture(screen_tex,SCREEN_UV+offset).rgb,mask*strength*0.65);
}
