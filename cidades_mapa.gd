extends Node2D

const DADOS := preload("res://dados_cidades.gd")
var _transformacao := Transform2D.IDENTITY
var _zoom := 1.0

func _ready() -> void:
	z_index = 10
	queue_redraw()

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var transformacao := get_global_transform_with_canvas()
	if transformacao != _transformacao or not is_equal_approx(_zoom, camera.zoom.x):
		_transformacao = transformacao
		_zoom = camera.zoom.x
		queue_redraw()

func _draw() -> void:
	var nivel := 3 if _zoom >= 35.0 else (2 if _zoom >= 12.0 else (1 if _zoom >= 2.5 else 0))
	if nivel == 0:
		return
	var fonte := ThemeDB.fallback_font
	var tela := get_viewport_rect().grow(20)
	var ocupados: Array[Rect2] = []
	for cidade in DADOS.DADOS:
		if int(cidade[3]) > nivel:
			continue
		var pos := Vector2(cidade[1], cidade[2])
		var tela_pos := _transformacao * pos
		if not tela.has_point(tela_pos):
			continue
		draw_set_transform(pos, 0.0, Vector2.ONE / maxf(_zoom, 1.0))
		draw_circle(Vector2.ZERO, 3.5, Color("263449"), true, -1.0, true)
		draw_circle(Vector2.ZERO, 2.0, Color.WHITE, true, -1.0, true)
		var nome: String = cidade[0]
		var tamanho := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var area := Rect2(tela_pos + Vector2(6, -tamanho.y / 2), tamanho).grow(2)
		var livre := true
		for ocupado in ocupados:
			if area.intersects(ocupado):
				livre = false
				break
		if livre:
			ocupados.append(area)
			draw_string_outline(fonte, Vector2(6, 4), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color("263449"))
			draw_string(fonte, Vector2(6, 4), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_set_transform(Vector2.ZERO)
