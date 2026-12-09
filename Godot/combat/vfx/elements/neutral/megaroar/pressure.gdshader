shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float progress = 0.0;
uniform float strength = 0.0;
void fragment(){
 vec2 p = UV * 2.0 - 1.0;
 float r = length(p);
 float band = exp(-pow((r-progress)*28.0,2.0)) * strength;
 vec2 shift = normalize(p+vec2(0.0001)) * SCREEN_PIXEL_SIZE * band * 3.0;
 COLOR = vec4(texture(screen_tex, SCREEN_UV+shift).rgb, clamp(band*0.8,0.0,1.0));
}