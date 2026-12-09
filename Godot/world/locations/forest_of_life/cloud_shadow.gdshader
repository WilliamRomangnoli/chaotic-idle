shader_type canvas_item;
uniform sampler2D cloud_tex : repeat_enable, filter_linear;
varying vec2 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy; }
void fragment() {
 vec2 p = (world_pos - TIME * vec2(22.0, 8.0)) / 1550.0;
 float n = texture(cloud_tex,p).r * 0.72 + texture(cloud_tex,p*0.57+vec2(0.31,0.19)).r * 0.28;
 float haze = smoothstep(0.76,0.94,n);
 COLOR = vec4(vec3(0.96,0.98,1.0), haze * 0.10);
}
