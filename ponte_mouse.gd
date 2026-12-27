extends RefCounted

static func tela(no: CanvasItem) -> Vector2:
	var viewport := no.get_viewport()
	if viewport.has_meta("mouse_mapa"):
		return viewport.get_meta("mouse_mapa")
	return viewport.get_mouse_position()

static func mundo(no: CanvasItem) -> Vector2:
	return no.get_canvas_transform().affine_inverse() * tela(no)
