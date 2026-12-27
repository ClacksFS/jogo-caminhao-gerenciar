extends Node2D

signal pais_selecionado(nome: String)

const ESCURECIMENTO := Color(0.64, 0.64, 0.64, 1.0)
const BORDA_DESTAQUE := Color(1.0, 0.88, 0.42, 1.0)
const LIMITE_CLIQUE := 6.0

var selecionado: Node2D
var _paises: Array[Node2D] = []
var _bordas_originais: Dictionary = {}
var _pressionado := false
var _arrastou := false
var _inicio := Vector2.ZERO

func _ready() -> void:
	for filho in get_children():
		if filho is Node2D:
			var pais := filho as Node2D
			_paises.append(pais)
			for parte in pais.get_children():
				if parte is Line2D:
					_bordas_originais[parte] = [parte.default_color, parte.width]

	var bandeiras := preload("res://bandeiras_paises.gd").new()
	bandeiras.name = "Bandeiras"
	add_child(bandeiras)
	var detalhe := preload("res://detalhe_mapa.gd").new()
	detalhe.name = "DetalheMapa"
	add_child(detalhe)
	var cidades := preload("res://cidades_mapa.gd").new()
	cidades.name = "CidadesMapa"
	add_child(cidades)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pressionado = true
			_arrastou = false
			_inicio = event.position
		elif _pressionado:
			_pressionado = false
			if not _arrastou and event.position.distance_to(_inicio) <= LIMITE_CLIQUE:
				_selecionar(_pais_no_ponto(preload("res://ponte_mouse.gd").mundo(self)))
	elif event is InputEventMouseMotion and _pressionado:
		if event.position.distance_to(_inicio) > LIMITE_CLIQUE:
			_arrastou = true

func _pais_no_ponto(ponto: Vector2) -> Node2D:
	for i in range(_paises.size() - 1, -1, -1):
		var pais := _paises[i]
		for parte in pais.get_children():
			if parte is Polygon2D and parte.visible:
				var forma := parte as Polygon2D
				if Geometry2D.is_point_in_polygon(forma.to_local(ponto), forma.polygon):
					return pais
	return null

func _selecionar(pais: Node2D) -> void:
	if selecionado == pais:
		return
	selecionado = pais
	for item in _paises:
		item.modulate = Color.WHITE if selecionado == null or item == selecionado else ESCURECIMENTO
		for parte in item.get_children():
			if parte is Line2D and _bordas_originais.has(parte):
				var original: Array = _bordas_originais[parte]
				parte.default_color = BORDA_DESTAQUE if item == selecionado else original[0]
				parte.width = maxf(float(original[1]), 2.5) if item == selecionado else float(original[1])
	var detalhe := get_node_or_null("DetalheMapa")
	if detalhe != null:
		detalhe.call("atualizar_estilo")
	pais_selecionado.emit(String(pais.name) if pais != null else "")
