extends Node3D

const FONTE := preload("res://mapa_paises.tscn")
const MEDIO := preload("res://contornos_50.gd")
const ALTO := preload("res://contornos_10.gd")
const FLAGS := preload("res://bandeiras_paises.gd")
const CIDADES := preload("res://dados_cidades.gd")
const ROTULOS := preload("res://rotulos_terreno.gd")
const CENTRO := Vector2(450, 320)
const ESCALA := 0.01
const DISTANCIA_BASE := 8.3
const MAR := Color("9ccfff")
const MAX_INCLINACAO := 65.0

var _camera: Camera3D
var _alvo := Vector3.ZERO
var _distancia := DISTANCIA_BASE
var _giro := 0.0
var _inclinacao := 0.0
var _inclinacao_alvo := 0.0
var _paises: Dictionary = {}
var _baixo: Dictionary = {}
var _formas: Dictionary = {}
var _selecionado := ""
var _nivel := -1
var _faixa_borda := -1
var _flags: Dictionary = {}
var _rotulos: Control
var _painel: PanelContainer
var _titulo: Label
var _linhas: Array[Label] = []
var _hover := ""
var _botao := 0
var _inicio := Vector2.ZERO
var _ancora := Vector3.ZERO
var _arrastou := false
var _ultima_camera := Transform3D.IDENTITY
var _ultimo_tamanho := Vector2.ZERO

func _ready() -> void:
	_criar_agua()
	_camera = Camera3D.new()
	_camera.near = 0.005
	_camera.far = 500.0
	_camera.fov = 45.0
	add_child(_camera)
	_camera.current = true
	_atualizar_camera()
	_ler_paises()
	_atualizar_nivel()
	_criar_interface()
	_atualizar_rotulos()
	_distancia = DISTANCIA_BASE / 20.0
	_atualizar_camera()
	_atualizar_nivel()

func _criar_agua() -> void:
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = MAR
	add_child(ambiente)
	var agua := MeshInstance3D.new()
	agua.name = "Oceano"
	var plano := PlaneMesh.new()
	plano.size = Vector2(2000, 2000)
	agua.mesh = plano
	agua.position.y = -0.03
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = MAR
	agua.material_override = material
	add_child(agua)

func _ponto(p: Vector2, altura: float = 0.0) -> Vector3:
	return Vector3((p.x - CENTRO.x) * ESCALA, altura, (p.y - CENTRO.y) * ESCALA)

func _mapa(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) / ESCALA + CENTRO

func _material(cor: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = cor
	return mat

func _ler_paises() -> void:
	var fonte := FONTE.instantiate()
	for filho in fonte.get_children():
		if not filho is Node2D:
			continue
		var nome := String(filho.name)
		var formas: Array = []
		var cor := Color.WHITE
		for parte in filho.get_children():
			if parte is Polygon2D:
				cor = parte.color
				var pontos := PackedVector2Array()
				var transformacao: Transform2D = filho.transform * parte.transform
				for p in parte.polygon:
					pontos.append(transformacao * p)
				if pontos.size() >= 3:
					formas.append(pontos)
		if formas.is_empty():
			continue
		_baixo[nome] = formas
		var grupo := Node3D.new()
		grupo.name = nome
		add_child(grupo)
		var face := MeshInstance3D.new()
		face.name = "Territorio"
		face.material_override = _material(cor)
		grupo.add_child(face)
		var borda := MeshInstance3D.new()
		borda.name = "Fronteira"
		borda.material_override = _material(Color.WHITE)
		grupo.add_child(borda)
		_paises[nome] = {"face": face, "borda": borda, "cor": cor}
	fonte.free()

func _malha(vertices: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
	var result := ArrayMesh.new()
	if vertices.is_empty() or indices.is_empty():
		return result
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

func _formas_nivel(nome: String, nivel: int) -> Array:
	if nivel == 0:
		return _baixo[nome]
	var dados: Dictionary = MEDIO.DADOS if nivel == 1 else ALTO.DADOS
	var resultado: Array = []
	for anel in dados.get(nome, []):
		var pontos := PackedVector2Array()
		for p in anel:
			pontos.append(Vector2(p[0], p[1]))
		if pontos.size() >= 3:
			resultado.append(pontos)
	return resultado if not resultado.is_empty() else _baixo[nome]

func _criar_face(formas: Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for anel in formas:
		var pontos: PackedVector2Array = anel
		var tri := Geometry2D.triangulate_polygon(pontos)
		if tri.is_empty():
			continue
		var inicio := vertices.size()
		for p in pontos:
			vertices.append(_ponto(p))
		for i in tri:
			indices.append(inicio + i)
	return _malha(vertices, indices)

func _criar_borda(formas: Array, largura: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for anel in formas:
		var pontos: PackedVector2Array = anel
		for i in pontos.size():
			var a := pontos[i]
			var b := pontos[(i + 1) % pontos.size()]
			var direcao := b - a
			if direcao.length_squared() < 0.000001:
				continue
			var normal := direcao.normalized().orthogonal() * largura * 0.5
			var n := vertices.size()
			vertices.append(_ponto(a + normal, 0.002))
			vertices.append(_ponto(a - normal, 0.002))
			vertices.append(_ponto(b - normal, 0.002))
			vertices.append(_ponto(b + normal, 0.002))
			indices.append_array(PackedInt32Array([n, n+1, n+2, n, n+2, n+3]))
	return _malha(vertices, indices)

func _atualizar_nivel() -> void:
	var zoom := DISTANCIA_BASE / _distancia
	var nivel := 2 if zoom >= 12.0 else (1 if zoom >= 2.5 else 0)
	var faixa := maxi(0, int(floor(log(maxf(zoom, 1.0)) / log(2.0))))
	var mudou := nivel != _nivel
	if mudou:
		_nivel = nivel
		_formas.clear()
		for nome in _paises:
			var formas := _formas_nivel(nome, nivel)
			_formas[nome] = formas
			var face: MeshInstance3D = _paises[nome]["face"]
			face.mesh = _criar_face(formas)
	if mudou or faixa != _faixa_borda:
		_faixa_borda = faixa
		_atualizar_bordas()

func _atualizar_bordas() -> void:
	var zoom := pow(2.0, maxi(_faixa_borda, 0))
	for nome in _paises:
		var borda: MeshInstance3D = _paises[nome]["borda"]
		var largura := (2.5 if nome == _selecionado else 1.5) / zoom
		borda.mesh = _criar_borda(_formas[nome], largura)

func _selecionar(nome: String) -> void:
	if nome == _selecionado:
		return
	_selecionado = nome
	for item in _paises:
		var dados: Dictionary = _paises[item]
		var face: MeshInstance3D = dados["face"]
		var borda: MeshInstance3D = dados["borda"]
		var cor: Color = dados["cor"]
		(face.material_override as StandardMaterial3D).albedo_color = cor.darkened(0.4) if not nome.is_empty() and item != nome else cor
		(borda.material_override as StandardMaterial3D).albedo_color = Color("ffe071") if item == nome else Color.WHITE
	_atualizar_bordas()

func _atualizar_camera() -> void:
	var base := Basis(Vector3.UP, _giro) * Basis(Vector3.RIGHT, -PI / 2.0 + deg_to_rad(_inclinacao))
	_camera.transform = Transform3D(base, _alvo + base * Vector3(0, 0, _distancia))

func _intersecao(pos: Vector2) -> Variant:
	var origem := _camera.project_ray_origin(pos)
	var direcao := _camera.project_ray_normal(pos)
	return Plane(Vector3.UP, 0.0).intersects_ray(origem, direcao)

func _pais_no_ponto(pos: Vector2) -> String:
	for nome in _flags:
		var flag: TextureRect = _flags[nome]["rect"]
		if flag.visible and flag.get_global_rect().has_point(pos):
			return nome
	var hit: Variant = _intersecao(pos)
	if hit == null:
		return ""
	var ponto := _mapa(hit)
	for nome in _paises:
		for anel in _formas[nome]:
			if Geometry2D.is_point_in_polygon(ponto, anel):
				return nome
	return ""

func _process(delta: float) -> void:
	if _camera == null:
		return
	var mudou := false
	if not is_equal_approx(_inclinacao, _inclinacao_alvo):
		_inclinacao = lerpf(_inclinacao, _inclinacao_alvo, 1.0 - exp(-12.0 * delta))
		if absf(_inclinacao - _inclinacao_alvo) < 0.01:
			_inclinacao = _inclinacao_alvo
		mudou = true
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir != Vector2.ZERO:
		var base := Basis(Vector3.UP, _giro)
		_alvo += base * Vector3(dir.x, 0, dir.y) * _distancia * delta * 0.6
		mudou = true
	if mudou:
		_atualizar_camera()
	_atualizar_nivel()
	var tamanho := get_viewport().get_visible_rect().size
	if _camera.global_transform != _ultima_camera or tamanho != _ultimo_tamanho:
		_ultima_camera = _camera.global_transform
		_ultimo_tamanho = tamanho
		_atualizar_rotulos()
	_atualizar_hover()

func _zoom(fator: float, pos: Vector2) -> void:
	var antes: Variant = _intersecao(pos)
	_distancia = clampf(_distancia * fator, DISTANCIA_BASE / 120.0, 12.0)
	_atualizar_camera()
	var depois: Variant = _intersecao(pos)
	if antes != null and depois != null:
		var ajuste: Vector3 = antes - depois
		if ajuste.length() < _distancia * 2.0:
			_alvo += ajuste
			_atualizar_camera()

func _input(event: InputEvent) -> void:
	if _camera == null or _paises.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_HOME:
			_giro = 0
			_inclinacao_alvo = 0
			_atualizar_camera()
		elif event.keycode == KEY_T:
			_inclinacao_alvo = 0 if _inclinacao_alvo > 0 else 45
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				var fator := 1.0 / 1.3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.3
				_zoom(fator, event.position)
			return
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				_botao = event.button_index
				_inicio = event.position
				_arrastou = false
				var hit: Variant = _intersecao(event.position)
				_ancora = hit if hit != null else _alvo
			elif _botao == event.button_index:
				if _botao == MOUSE_BUTTON_LEFT and not _arrastou:
					_selecionar(_pais_no_ponto(event.position))
				_botao = 0
			return
	if event is InputEventMouseMotion and _botao != 0:
		if event.position.distance_to(_inicio) > 6.0:
			_arrastou = true
		if not _arrastou:
			return
		if _botao == MOUSE_BUTTON_LEFT:
			var hit: Variant = _intersecao(event.position)
			if hit != null:
				var ajuste: Vector3 = _ancora - hit
				if ajuste.length() < _distancia * 2.0:
					_alvo += ajuste
		else:
			_giro -= event.relative.x * 0.006
			if _botao == MOUSE_BUTTON_MIDDLE:
				_inclinacao_alvo = clampf(_inclinacao_alvo + event.relative.y * 0.25, 0, MAX_INCLINACAO)
		_atualizar_camera()

func _criar_interface() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	_rotulos = ROTULOS.new()
	_rotulos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_rotulos)
	_rotulos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for nome in FLAGS.POSICOES:
		var textura := SubViewport.new()
		textura.size = Vector2i(32, 22)
		textura.transparent_bg = true
		textura.disable_3d = true
		textura.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(textura)
		var desenho = FLAGS.Bandeira.new()
		desenho.pais = nome
		desenho.position = Vector2.ONE
		textura.add_child(desenho)
		var flag := TextureRect.new()
		flag.texture = textura.get_texture()
		flag.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flag.size = Vector2(32, 22)
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		camada.add_child(flag)
		var ancora: Vector2 = FLAGS.POSICOES[nome]
		if nome == "Luxemburgo":
			ancora = Vector2(426.4, 259.4)
		_flags[nome] = {"rect": flag, "ancora": ancora}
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
	coluna.custom_minimum_size.x = 155
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var dica := Label.new()
	dica.text = "Roda: zoom    ·    Segurar a roda + arrastar: inclinar / girar    ·    Home: vista superior"
	dica.add_theme_color_override("font_outline_color", Color("23364d"))
	dica.add_theme_constant_override("outline_size", 4)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(dica)
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	dica.position = Vector2(14, get_viewport().get_visible_rect().size.y - 27)

func _atualizar_rotulos() -> void:
	if _rotulos == null:
		return
	var tela := get_viewport().get_visible_rect()
	var guias: Array = []
	for nome in _flags:
		var dados: Dictionary = _flags[nome]
		var flag: TextureRect = dados["rect"]
		var mundo := _ponto(dados["ancora"], 0.01)
		if _camera.is_position_behind(mundo):
			flag.hide()
			continue
		var pos := _camera.unproject_position(mundo)
		flag.visible = tela.grow(20).has_point(pos)
		var deslocamento := Vector2.ZERO
		if nome == "Luxemburgo" and _distancia > 3.3:
			deslocamento = Vector2(23, -12)
		flag.position = pos + deslocamento - flag.size / 2.0
		if flag.visible and deslocamento != Vector2.ZERO:
			guias.append([pos, pos + deslocamento])
	var cidades: Array = []
	var zoom := DISTANCIA_BASE / _distancia
	var nivel := 3 if zoom >= 35.0 else (2 if zoom >= 12.0 else (1 if zoom >= 2.5 else 0))
	if nivel > 0:
		for cidade in CIDADES.DADOS:
			if int(cidade[3]) > nivel:
				continue
			var mundo := _ponto(Vector2(cidade[1], cidade[2]), 0.01)
			if _camera.is_position_behind(mundo):
				continue
			var pos := _camera.unproject_position(mundo)
			if tela.grow(20).has_point(pos):
				cidades.append([pos, cidade[0]])
	_rotulos.call("atualizar", cidades, guias)

func _atualizar_hover() -> void:
	if _painel == null:
		return
	var mouse := get_viewport().get_mouse_position()
	var nome := ""
	if _botao == 0:
		for item in _flags:
			var flag: TextureRect = _flags[item]["rect"]
			if flag.visible and flag.get_global_rect().has_point(mouse):
				nome = item
				break
	if nome != _hover:
		_hover = nome
		if nome.is_empty():
			_painel.hide()
		else:
			_titulo.text = FLAGS.NOMES[nome]
			for i in 4:
				_linhas[i].text = FLAGS.INFORMACOES[nome][i]
			_painel.show()
			_painel.reset_size()
	if not nome.is_empty():
		var limite := get_viewport().get_visible_rect().size - _painel.size - Vector2(5, 5)
		_painel.position = (mouse + Vector2(14, 16)).clamp(Vector2.ZERO, limite.max(Vector2.ZERO))
