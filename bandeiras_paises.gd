extends Node2D

const POSICOES := {
	"Franca": Vector2(364.4, 313.9),
	"Polonia": Vector2(658.3, 199.1),
	"Alemanha": Vector2(496.2, 204.9),
	"Suica": Vector2(453.2, 330.6),
	"Luxemburgo": Vector2(445, 251),
	"Belgica": Vector2(405.1, 233.9),
	"Paises_Baixos": Vector2(424.5, 187),
	"Portugal": Vector2(187.4, 520.6),
	"Espanha": Vector2(269.1, 492.2),
	"Italia": Vector2(502.9, 369.2),
	"Reino_Unido": Vector2(300.8, 194.9),
}
const NOMES := {"Franca": "França", "Polonia": "Polônia", "Alemanha": "Alemanha", "Suica": "Suíça", "Luxemburgo": "Luxemburgo", "Belgica": "Bélgica", "Paises_Baixos": "Países Baixos", "Portugal": "Portugal", "Espanha": "Espanha", "Italia": "Itália", "Reino_Unido": "Reino Unido"}
# Preencha estas quatro linhas por país conforme o jogo evoluir.
const INFORMACOES := {
	"Franca": ["—", "—", "—", "—"],
	"Polonia": ["—", "—", "—", "—"],
	"Alemanha": ["—", "—", "—", "—"],
	"Suica": ["—", "—", "—", "—"],
	"Luxemburgo": ["—", "—", "—", "—"],
	"Belgica": ["—", "—", "—", "—"],
	"Paises_Baixos": ["—", "—", "—", "—"],
	"Portugal": ["—", "—", "—", "—"],
	"Espanha": ["—", "—", "—", "—"],
	"Italia": ["—", "—", "—", "—"],
	"Reino_Unido": ["—", "—", "—", "—"],
}

class Bandeira extends Node2D:
	var pais: String
	func faixa(c: Color, x: float, y: float, w: float, h: float) -> void:
		draw_rect(Rect2(x, y, w, h), c)
	func _draw() -> void:
		var branco := Color.WHITE
		var vermelho := Color("d82935")
		var azul := Color("16438a")
		match pais:
			"Franca", "Italia", "Belgica":
				var cores: Array = [azul, branco, vermelho]
				if pais == "Italia": cores = [Color("15945b"), branco, vermelho]
				if pais == "Belgica": cores = [Color("181818"), Color("ffdb36"), vermelho]
				for i in 3: faixa(cores[i], i * 10, 0, 10, 20)
			"Polonia":
				faixa(branco, 0, 0, 30, 10)
				faixa(Color("dc143c"), 0, 10, 30, 10)
			"Alemanha", "Paises_Baixos", "Luxemburgo":
				var cores: Array = [Color("171717"), Color("ef2435"), Color("ffcf36")]
				if pais == "Paises_Baixos": cores = [Color("ae1c28"), branco, Color("21468b")]
				if pais == "Luxemburgo": cores = [Color("ed2939"), branco, Color("45a7e5")]
				for i in 3: faixa(cores[i], 0, i * 20.0 / 3.0, 30, 20.0 / 3.0)
			"Suica":
				faixa(vermelho, 0, 0, 30, 20)
				faixa(branco, 12, 3, 6, 14)
				faixa(branco, 8, 7, 14, 6)
			"Espanha":
				faixa(vermelho, 0, 0, 30, 20)
				faixa(Color("ffc83d"), 0, 5, 30, 10)
				faixa(Color("ac2436"), 8, 8, 3, 5)
				faixa(Color("e9d6a0"), 8, 7, 3, 1)
			"Portugal":
				faixa(Color("d42131"), 0, 0, 30, 20)
				faixa(Color("087a43"), 0, 0, 12, 20)
				draw_circle(Vector2(12, 10), 4.5, Color("ffd33d"))
				faixa(branco, 10, 7, 4, 6)
				faixa(azul, 11, 8, 2, 3)
			"Reino_Unido":
				faixa(Color("17346b"), 0, 0, 30, 20)
				draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(4,0),Vector2(30,17),Vector2(30,20),Vector2(26,20),Vector2(0,3)]), branco)
				draw_colored_polygon(PackedVector2Array([Vector2(30,0),Vector2(26,0),Vector2(0,17),Vector2(0,20),Vector2(4,20),Vector2(30,3)]), branco)
				faixa(branco, 11, 0, 8, 20)
				faixa(branco, 0, 7, 30, 6)
				faixa(vermelho, 13, 0, 4, 20)
				faixa(vermelho, 0, 9, 30, 2)
		draw_rect(Rect2(0, 0, 30, 20), Color("273444"), false, 1.2)

var _flags: Dictionary = {}
var _painel: PanelContainer
var _titulo: Label
var _linhas: Array[Label] = []
var _atual := ""

func _ready() -> void:
	z_index = 20
	for pais in POSICOES:
		if pais == "Luxemburgo":
			var guia := Line2D.new()
			guia.points = PackedVector2Array([Vector2(426.4, 259.4), POSICOES[pais]])
			guia.width = 1.3
			guia.default_color = Color("35465b")
			guia.name = "GuiaLuxemburgo"
			add_child(guia)
		var flag := Bandeira.new()
		flag.pais = pais
		flag.scale = Vector2.ONE * 0.72
		flag.position = POSICOES[pais] - Vector2(15, 10) * 0.72
		add_child(flag)
		_flags[pais] = flag
	var camada := CanvasLayer.new()
	camada.layer = 20
	add_child(camada)
	_painel = PanelContainer.new()
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("182638")
	estilo.border_color = Color("60778e")
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(7)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 9
	estilo.content_margin_bottom = 9
	_painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.custom_minimum_size.x = 155
	_painel.add_child(coluna)
	_titulo = Label.new()
	_titulo.add_theme_font_size_override("font_size", 17)
	coluna.add_child(_titulo)
	for i in 4:
		var linha := Label.new()
		linha.add_theme_font_size_override("font_size", 13)
		coluna.add_child(linha)
		_linhas.append(linha)
	_painel.hide()

func pais_na_posicao(ponto: Vector2) -> String:
	for pais in _flags:
		var flag: Node2D = _flags[pais]
		if Rect2(0, 0, 30, 20).has_point(flag.to_local(ponto)):
			return pais
	return ""

var _zoom_anterior := 1.0

func _ajustar_bandeiras() -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var z := maxf(camera.zoom.x, 1.0)
	if is_equal_approx(z, _zoom_anterior):
		return
	_zoom_anterior = z
	for pais in _flags:
		var flag: Node2D = _flags[pais]
		var centro: Vector2 = POSICOES[pais]
		if pais == "Luxemburgo" and z > 2.5:
			centro = Vector2(426.4, 259.4)
		flag.scale = Vector2.ONE * 0.72 / z
		flag.position = centro - Vector2(15, 10) * 0.72 / z
	var guia := get_node_or_null("GuiaLuxemburgo") as Line2D
	if guia != null:
		guia.visible = z <= 2.5
		guia.width = 1.3 / z

func _process(_delta: float) -> void:
	_ajustar_bandeiras()
	var pais := pais_na_posicao(preload("res://ponte_mouse.gd").mundo(self))
	if pais != _atual:
		_atual = pais
		if pais.is_empty():
			_painel.hide()
		else:
			_titulo.text = NOMES[pais]
			for i in 4:
				_linhas[i].text = INFORMACOES[pais][i]
			_painel.show()
			_painel.reset_size()
	if get_viewport().has_meta("tooltip_externo"):
		return
	if not _atual.is_empty():
		var p := get_viewport().get_mouse_position() + Vector2(14, 16)
		var limite := get_viewport_rect().size - _painel.size - Vector2(5, 5)
		_painel.position = p.clamp(Vector2.ZERO, limite.max(Vector2.ZERO))
