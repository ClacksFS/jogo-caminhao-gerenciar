extends Node2D

const NIVEL_MEDIO := preload("res://contornos_50.gd")
const NIVEL_ALTO := preload("res://contornos_10.gd")
const LIMITE_MEDIO := 2.5
const LIMITE_ALTO := 12.0

var _mapa: Node2D
var _originais: Dictionary = {}
var _gerados: Array[Node] = []
var _bordas: Array[Line2D] = []
var _cores: Dictionary = {}
var _nivel := 0
var _ultimo_zoom := 1.0

func _ready() -> void:
	_mapa = get_parent() as Node2D
	for nome in NIVEL_MEDIO.DADOS:
		var pais := _mapa.get_node_or_null(NodePath(nome)) as Node2D
		if pais == null:
			continue
		var partes: Array[CanvasItem] = []
		for filho in pais.get_children():
			if filho is Polygon2D or filho is Line2D:
				partes.append(filho)
				if filho is Polygon2D:
					_cores[nome] = filho.color
		_originais[nome] = partes

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var z := camera.zoom.x
	var nivel := 2 if z >= LIMITE_ALTO else (1 if z >= LIMITE_MEDIO else 0)
	if nivel != _nivel:
		_trocar_nivel(nivel)
	if not is_equal_approx(z, _ultimo_zoom):
		_ultimo_zoom = z
		atualizar_estilo()

func _trocar_nivel(nivel: int) -> void:
	_nivel = nivel
	for no in _gerados:
		if is_instance_valid(no):
			no.get_parent().remove_child(no)
			no.queue_free()
	_gerados.clear()
	_bordas.clear()
	for partes in _originais.values():
		for parte in partes:
			parte.visible = nivel == 0
	if nivel == 0:
		return
	var dados: Dictionary = NIVEL_MEDIO.DADOS if nivel == 1 else NIVEL_ALTO.DADOS
	for nome in _originais:
		var pais := _mapa.get_node(NodePath(nome)) as Node2D
		for anel in dados.get(nome, []):
			var pontos := PackedVector2Array()
			for p in anel:
				pontos.append(Vector2(p[0], p[1]))
			if pontos.size() < 3:
				continue
			var forma := Polygon2D.new()
			forma.name = "FormaDetalhada"
			forma.polygon = pontos
			forma.color = _cores.get(nome, Color.WHITE)
			pais.add_child(forma)
			_gerados.append(forma)
			var borda := Line2D.new()
			borda.name = "BordaDetalhada"
			borda.points = pontos
			borda.closed = true
			borda.antialiased = true
			pais.add_child(borda)
			_gerados.append(borda)
			_bordas.append(borda)
	atualizar_estilo()

func atualizar_estilo() -> void:
	var escolhido: Node = _mapa.get("selecionado")
	var z := maxf(_ultimo_zoom, 1.0)
	for borda in _bordas:
		var ativa := borda.get_parent() == escolhido
		borda.default_color = Color(1.0, 0.88, 0.42) if ativa else Color.WHITE
		borda.width = (2.5 if ativa else 1.5) / z
