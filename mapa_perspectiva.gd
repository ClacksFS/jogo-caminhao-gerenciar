extends Node

const CENA_MAPA := preload("res://mapa_base.tscn")
const FOV := 45.0
const ESCALA := 100.0
const INCLINACAO_MAX := 65.0
const MAR := Color("9ccfff")

var _sub: SubViewport
var _camera: Camera3D
var _placa: MeshInstance3D
var _malha: QuadMesh
var _painel: PanelContainer
var _orbita := 0
var _giro := 0.0
var _inclinacao := 0.0
var _inclinacao_alvo := 0.0
var _tamanho := Vector2.ZERO

func _ready() -> void:
	var ambiente := WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = MAR
	add_child(ambiente)

	_sub = SubViewport.new()
	_sub.name = "Mapa2DViewport"
	_sub.disable_3d = true
	_sub.transparent_bg = true
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sub.set_meta("mouse_mapa", Vector2(-10000, -10000))
	_sub.set_meta("tooltip_externo", true)
	add_child(_sub)
	_redimensionar()
	var fundo := ColorRect.new()
	fundo.name = "FundoMar"
	fundo.color = MAR
	fundo.size = _tamanho
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.add_child(fundo)
	var mapa := CENA_MAPA.instantiate()
	_sub.add_child(mapa)

	_placa = MeshInstance3D.new()
	_placa.name = "SuperficieMapa"
	_malha = QuadMesh.new()
	_malha.size = _tamanho / ESCALA
	_placa.mesh = _malha
	_placa.rotation.x = -PI / 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _sub.get_texture()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_placa.material_override = material
	add_child(_placa)

	var agua := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(200, 200)
	agua.mesh = plano
	agua.position.y = -0.02
	var cor_agua := StandardMaterial3D.new()
	cor_agua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cor_agua.albedo_color = MAR
	agua.material_override = cor_agua
	add_child(agua)

	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.near = 0.05
	_camera.far = 500
	add_child(_camera)
	_camera.current = true
	_atualizar_camera()

	var ui := CanvasLayer.new()
	ui.layer = 30
	add_child(ui)
	var flags := mapa.get_node_or_null("Mapa/Bandeiras")
	if flags != null:
		_painel = flags.get("_painel") as PanelContainer
		if _painel != null:
			_painel.reparent(ui, false)
	var dica := Label.new()
	dica.text = "Segurar a roda + arrastar: inclinar / girar    ·    Roda: zoom    ·    Home: vista superior"
	dica.add_theme_font_size_override("font_size", 13)
	dica.add_theme_color_override("font_color", Color.WHITE)
	dica.add_theme_color_override("font_outline_color", Color("23364d"))
	dica.add_theme_constant_override("outline_size", 4)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(dica)
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	dica.position = Vector2(14, get_viewport().get_visible_rect().size.y - 27)
	get_viewport().size_changed.connect(_redimensionar)

func _redimensionar() -> void:
	_tamanho = get_viewport().get_visible_rect().size
	_tamanho = _tamanho.max(Vector2(2, 2))
	if _sub != null:
		_sub.size = Vector2i(_tamanho)
		var fundo := _sub.get_node_or_null("FundoMar") as ColorRect
		if fundo != null:
			fundo.size = _tamanho
	if _malha != null:
		_malha.size = _tamanho / ESCALA
	if _camera != null:
		_atualizar_camera()

func _atualizar_camera() -> void:
	var base := Basis(Vector3.UP, _giro) * Basis(Vector3.RIGHT, -PI / 2.0 + deg_to_rad(_inclinacao))
	var distancia := (_tamanho.y / ESCALA / 2.0) / tan(deg_to_rad(FOV / 2.0))
	_camera.transform = Transform3D(base, base * Vector3(0, 0, distancia))

func _mapear(ponto: Vector2) -> Vector2:
	var origem := _camera.project_ray_origin(ponto)
	var direcao := _camera.project_ray_normal(ponto)
	var intersecao: Variant = Plane(Vector3.UP, 0).intersects_ray(origem, direcao)
	if intersecao == null:
		return Vector2(-10000, -10000)
	var local: Vector3 = _placa.to_local(intersecao)
	var uv := Vector2(local.x / _malha.size.x + 0.5, 0.5 - local.y / _malha.size.y)
	return uv * _tamanho

func _process(delta: float) -> void:
	if _camera == null:
		return
	if not is_equal_approx(_inclinacao, _inclinacao_alvo):
		_inclinacao = lerpf(_inclinacao, _inclinacao_alvo, 1.0 - exp(-12.0 * delta))
		if absf(_inclinacao - _inclinacao_alvo) < 0.01:
			_inclinacao = _inclinacao_alvo
		_atualizar_camera()
	var mouse := get_viewport().get_mouse_position()
	var mapa_mouse := _mapear(mouse) if _orbita == 0 else Vector2(-10000, -10000)
	_sub.set_meta("mouse_mapa", mapa_mouse)
	if _painel != null and _painel.visible:
		var limite := get_viewport().get_visible_rect().size - _painel.size - Vector2(5, 5)
		_painel.position = (mouse + Vector2(14, 16)).clamp(Vector2.ZERO, limite.max(Vector2.ZERO))

func _input(event: InputEvent) -> void:
	if _camera == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			_inclinacao_alvo = 0.0 if _inclinacao_alvo > 0.0 else 45.0
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_HOME:
			_giro = 0.0
			_inclinacao_alvo = 0.0
			_atualizar_camera()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		if event.pressed and (event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_RIGHT or (event.button_index == MOUSE_BUTTON_LEFT and event.ctrl_pressed)):
			_orbita = event.button_index
			get_viewport().set_input_as_handled()
			return
		if not event.pressed and event.button_index == _orbita:
			_orbita = 0
			get_viewport().set_input_as_handled()
			return
	if _orbita != 0:
		if event is InputEventMouseMotion:
			if _orbita == MOUSE_BUTTON_MIDDLE:
				_inclinacao_alvo = clampf(_inclinacao_alvo + event.relative.y * 0.25, 0.0, INCLINACAO_MAX)
			_giro -= event.relative.x * 0.006
			_atualizar_camera()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		var pos := _mapear(event.position)
		var dentro := Rect2(Vector2.ZERO, _tamanho).has_point(pos)
		_sub.set_meta("mouse_mapa", pos if dentro else Vector2(-10000, -10000))
		var copia := event.duplicate() as InputEventMouse
		copia.position = pos
		copia.global_position = pos
		if copia is InputEventMouseMotion:
			var anterior := _mapear(event.position - event.relative)
			copia.relative = pos - anterior if anterior.x > -9999 and pos.x > -9999 else Vector2.ZERO
		if dentro or (event is InputEventMouseButton and not event.pressed) or (event is InputEventMouseMotion and event.button_mask != 0):
			_sub.push_input(copia, true)
		get_viewport().set_input_as_handled()
