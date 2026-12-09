class_name ExploreGeleiraEmVolta
extends Node2D
## A geleira em volta das Planícies Glaciais, no lugar do vazio preto: montanhas de gelo
## atrás do paredão, a parede de gelo descendo da beirada e placas de gelo lá embaixo
## com névoa. É montada com peças pequenas repetidas (leve para baixar), geradas por
## ferramentas/planicies_glaciais/geleira_leve.py. Fica atrás do chão (o vazio das folhas
## do chão é transparente). Tudo é desenhado uma vez; a placa de vídeo só pinta o que
## aparece na tela, nada roda a cada quadro.

const SHADER_FUNDO := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D placas : repeat_enable, filter_nearest;
uniform sampler2D parede : repeat_enable, filter_linear;
uniform sampler2D nevoa : filter_linear;
uniform sampler2D colunas : filter_nearest;
uniform vec2 tamanho;
uniform vec2 tam_parede;
uniform float tam_placas;
uniform float parede_alt;
const vec3 NEVOA = vec3(175.0, 210.0, 240.0) / 255.0;
const vec3 FUNDO = vec3(10.0, 30.0, 70.0) / 255.0;
varying vec2 mundo;

void vertex() { mundo = VERTEX; }

vec3 de_parede(float k, float x) {
	float h = tam_parede.y;
	float r = mod(k, 2.0 * h);
	if (r >= h) { r = 2.0 * h - r - 1.0; }   // repete espelhado (sem linha de corte)
	return texture(parede, vec2(x / tam_parede.x, (r + 0.5) / h)).rgb;
}

vec3 desce(vec3 c, float b) {
	if (b < 0.0 || mundo.y < b || mundo.y >= b + parede_alt) { return c; }
	float k = mundo.y - b;
	vec3 w = mix(de_parede(k, mundo.x), FUNDO, 0.35 * k / parede_alt);
	float bb = clamp((parede_alt - k) / 110.0, 0.0, 1.0);   // some na névoa embaixo
	return w * bb + (c * 0.5 + NEVOA * 0.5) * (1.0 - bb) * 0.6 + c * (1.0 - bb) * 0.4;
}

void fragment() {
	vec4 col = texture(colunas, vec2(mundo.x / tamanho.x, 0.5));
	vec3 c;
	if (mundo.y < col.r) {
		if (mundo.y > col.g) {   // montanhas, mais claras lá no alto (longe)
			float f = clamp(1.0 - (mundo.y - col.g) / max(1.0, col.r - col.g), 0.0, 1.0);
			c = mix(de_parede(mundo.y - col.g, mundo.x), NEVOA, 0.6 * f);
		} else {                 // céu
			c = mix(vec3(120.0, 165.0, 215.0) / 255.0, vec3(185.0, 215.0, 240.0) / 255.0,
				mundo.y / max(1.0, col.r));
		}
	} else {                     // placas de gelo lá embaixo, com névoa ao longe
		float f = texture(nevoa, mundo / tamanho).r;
		c = texture(placas, mundo / tam_placas).rgb * (0.55 + 0.45 * f);
		c = mix(c, NEVOA, 0.55 * f);
		c = desce(desce(c, col.b), col.a);
	}
	COLOR = vec4(c, 1.0);
}
"""

## Os enfeites lá embaixo ficam mais escuros perto e enevoados longe; a névoa
## de cada um vem no vermelho da cor com que é desenhado.
const SHADER_ENFEITES := """
shader_type canvas_item;
const vec3 NEVOA = vec3(175.0, 210.0, 240.0) / 255.0;
varying float f;
void vertex() { f = COLOR.r; COLOR = vec4(1.0); }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 c = t.rgb * (0.55 + 0.45 * f);
	COLOR = vec4(mix(c, NEVOA, 0.55 * f), t.a);
}
"""

var mapa: ExploreMapaTiled
var _trechos: Array = []
var _enfeites: Array = []
var _texturas := {}


static func carregar(m: ExploreMapaTiled) -> ExploreGeleiraEmVolta:
	var arq := m.pasta + "geleira.json"
	if not FileAccess.file_exists(arq):
		return null
	var g := ExploreGeleiraEmVolta.new()
	g.mapa = m
	g._montar(JSON.parse_string(FileAccess.get_file_as_string(arq)))
	return g


func _montar(dados: Dictionary) -> void:
	var cols: Array = dados.colunas
	var img := Image.create(cols.size(), 1, false, Image.FORMAT_RGBAF)
	for i in cols.size():
		var c: Array = cols[i]
		img.set_pixel(i, 0, Color(float(c[0]), float(c[1]), float(c[2]), float(c[3])))
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = SHADER_FUNDO
	mat.set_shader_parameter("placas", ExploreLocalTextures.textura(mapa.pasta + "geleira_placas.webp"))
	mat.set_shader_parameter("parede", ExploreLocalTextures.textura(mapa.pasta + "geleira_parede.webp"))
	mat.set_shader_parameter("nevoa", load(mapa.pasta + "geleira_nevoa.png"))
	mat.set_shader_parameter("colunas", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("tamanho", Vector2(cols.size() * float(dados.passo), mapa.altura))
	mat.set_shader_parameter("tam_parede", Vector2(dados.parede_tamanho[0], dados.parede_tamanho[1]))
	mat.set_shader_parameter("tam_placas", float(dados.placas))
	mat.set_shader_parameter("parede_alt", float(dados.parede))
	material = mat
	_trechos = dados.get("trechos", [])

	var enf := Node2D.new()
	var mat2 := ShaderMaterial.new()
	mat2.shader = Shader.new()
	mat2.shader.code = SHADER_ENFEITES
	enf.material = mat2
	enf.draw.connect(_desenhar_enfeites.bind(enf))
	add_child(enf)
	_enfeites = dados.enfeites
	for e in _enfeites:
		var nome: String = e[0]
		if not _texturas.has(nome):
			var t := ExploreLocalTextures.textura(mapa.pasta + "pecas/%s.webp" % nome)
			_texturas[nome] = t
			if t != null and not ExploreLocalTextures.pronta(t):
				t.changed.connect(enf.queue_redraw)


## Só os trechos com vazio (onde o chão é transparente), para não pintar por baixo do chão.
func _draw() -> void:
	const T := ExploreMapaTiled.T
	for t in _trechos:
		draw_rect(Rect2(float(t[1]) * T, float(t[0]) * T, float(t[2]) * T, T), Color.WHITE)


func _desenhar_enfeites(no: Node2D) -> void:
	for e in _enfeites:
		var t: Texture2D = _texturas[e[0]]
		if not ExploreLocalTextures.pronta(t):
			continue
		var w := float(e[3])
		var h := float(e[4])
		var cor := Color(float(e[6]), 0, 0, 1)
		if e[5]:   # espelhado
			no.draw_set_transform(Vector2(float(e[1]), float(e[2])), 0, Vector2(-1, 1))
		else:
			no.draw_set_transform(Vector2(float(e[1]), float(e[2])), 0, Vector2.ONE)
		no.draw_texture_rect(t, Rect2(-w / 2, -h, w, h), false, cor)
	no.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
