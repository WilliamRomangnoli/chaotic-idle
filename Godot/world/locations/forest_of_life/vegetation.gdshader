shader_type canvas_item;
uniform float phase = 0.0;
uniform float sway = 0.018;
uniform float jaw = 0.0;
uniform float glow = 0.0;
uniform float magic = 0.0;
uniform float crystal = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
 vec2 uv = UV;
 float h = 1.0 - uv.y;
 uv.x -= sin(TIME * 1.15 + phase + uv.y * 2.0) * sway * h * h;
 if (jaw > 0.5) {
   float mask = smoothstep(0.12,0.25,uv.y)*(1.0-smoothstep(0.48,0.68,uv.y));
   float pulse = 0.5+0.5*sin(TIME*1.7+phase);
   uv.y += (uv.y-0.34)*pulse*0.45*mask;
 }
 vec4 c = texture(TEXTURE, clamp(uv,vec2(0.0),vec2(1.0)));
 if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) c.a = 0.0;
 float warm = smoothstep(0.45,0.85,c.r)*smoothstep(0.2,0.55,c.g)*(1.0-smoothstep(0.25,0.65,c.b));
 c.rgb += vec3(0.13,0.08,0.015)*warm*glow*(0.55+0.45*sin(TIME*1.4+phase));
 float pulse2 = 0.55 + 0.45*sin(TIME*1.8+phase);
 float blue = smoothstep(0.25,0.75,c.b)*smoothstep(0.05,0.35,c.b-c.r);
 c.rgb += vec3(0.05,0.16,0.25)*blue*crystal*pulse2;
 c.rgb += vec3(0.07,0.11,0.05)*magic*pulse2*smoothstep(0.2,0.7,c.g);
 COLOR = c * tint;
}
