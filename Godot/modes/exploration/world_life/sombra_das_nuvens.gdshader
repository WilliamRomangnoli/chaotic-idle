shader_type canvas_item;
// Sombra de nuvens passando no chão (Floresta da Vida, opção 3 "com luz"):
// manchas escuras e macias que andam com o vento e, entre elas, um pouco
// mais de sol. A forma vem de uma textura de ruído que se repete (nuvens.png).
// É um retângulo só, do tamanho da tela, desenhado por cima do mapa.

uniform sampler2D nuvens : repeat_enable, filter_linear;
uniform vec2 vento = vec2(21.0, 9.0);      // pontos por segundo
uniform float tamanho = 1600.0;            // pontos do mapa por volta da textura
uniform float limiar = 0.45;
uniform float maciez = 0.6;
uniform float forca = 0.24;
uniform float luz = 0.10;

varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float c = texture(nuvens, (mundo - vento * TIME) / tamanho).r * 6.0 - 3.0;
	float sombra = clamp((c - limiar) / maciez, 0.0, 1.0) * forca;
	float sol = clamp((-c - 0.9) / 0.6, 0.0, 1.0) * luz;
	if (sombra > 0.0) {
		COLOR = vec4(0.0, 0.0, 0.03, sombra);
	} else {
		COLOR = vec4(1.0, 1.0, 0.9, sol);
	}
}
