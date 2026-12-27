extends Control

var cidades: Array = []
var guias: Array = []

func atualizar(novas: Array, linhas: Array) -> void:
	cidades = novas
	guias = linhas
	queue_redraw()

func _draw() -> void:
	for linha in guias:
		draw_line(linha[0], linha[1], Color("35465b"), 1.2, true)
	var fonte := ThemeDB.fallback_font
	var ocupados: Array[Rect2] = []
	for cidade in cidades:
		var ponto: Vector2 = cidade[0]
		var nome: String = cidade[1]
		var tamanho := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var area := Rect2(ponto + Vector2(6, -tamanho.y / 2), tamanho).grow(2)
		var livre := true
		for ocupado in ocupados:
			if area.intersects(ocupado):
				livre = false
				break
		draw_circle(ponto, 3.5, Color("263449"), true, -1, true)
		draw_circle(ponto, 2, Color.WHITE, true, -1, true)
		if livre:
			ocupados.append(area)
			draw_string_outline(fonte, ponto + Vector2(6, 4), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color("263449"))
			draw_string(fonte, ponto + Vector2(6, 4), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
