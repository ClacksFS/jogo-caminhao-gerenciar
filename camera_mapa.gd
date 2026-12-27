extends Camera2D

# Arrastar com o botão do mouse (ou setas) move o mapa; a rodinha dá zoom.
const AREA := Vector2(1152, 648)
const ZOOM_MIN := 1.0
const ZOOM_MAX := 120.0
const PASSO := 1.3
const VELOCIDADE := 500.0
const SUAVIDADE := 14.0

var _zoom_alvo := 1.0
var _mouse_ancora := Vector2.ZERO

func _ready() -> void:


	_zoom_alvo = clampf(zoom.x, ZOOM_MIN, ZOOM_MAX)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_aplicar_zoom(PASSO)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_aplicar_zoom(1.0 / PASSO)
	elif event is InputEventMouseMotion and event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
		position -= event.relative / zoom
		_limitar()

func _process(delta: float) -> void:
	if not is_equal_approx(zoom.x, _zoom_alvo):
		var antigo := zoom.x
		var novo := lerpf(antigo, _zoom_alvo, 1.0 - exp(-SUAVIDADE * delta))
		if absf(novo - _zoom_alvo) < 0.001:
			novo = _zoom_alvo
		position += _mouse_ancora / antigo - _mouse_ancora / novo
		zoom = Vector2.ONE * novo
	var direcao := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direcao != Vector2.ZERO:
		position += direcao * VELOCIDADE * delta / zoom.x
		_limitar()

# Mantém o ponto embaixo do mouse no mesmo lugar ao aproximar ou afastar
func _aplicar_zoom(fator: float) -> void:
	_zoom_alvo = clampf(_zoom_alvo * fator, ZOOM_MIN, ZOOM_MAX)
	_mouse_ancora = preload("res://ponte_mouse.gd").tela(self) - get_viewport_rect().size / 2.0

# Não deixa a câmera sair do mapa
func _limitar() -> void:
	var metade := get_viewport_rect().size / zoom / 2.0
	for i in 2:
		if metade[i] * 2.0 >= AREA[i]:
			position[i] = AREA[i] / 2.0
		else:
			position[i] = clampf(position[i], metade[i], AREA[i] - metade[i])
