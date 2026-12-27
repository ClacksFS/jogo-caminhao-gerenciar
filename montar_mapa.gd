extends Node2D

# Baixa os contornos do Natural Earth (domínio público) e salva res://mapa_paises.tscn
const URL := "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/v5.1.1/geojson/ne_110m_admin_0_countries.geojson"
const PAISES := {
	"Portugal": ["Portugal", "2e8b57"], "Spain": ["Espanha", "f2c230"],
	"France": ["Franca", "2f4b8f"], "Belgium": ["Belgica", "5a4a42"],
	"Netherlands": ["Paises_Baixos", "f28c28"], "Germany": ["Alemanha", "e8d44d"],
	"Switzerland": ["Suica", "d9342b"], "Italy": ["Italia", "3fa34d"],
	"Poland": ["Polonia", "c2185b"], "United Kingdom": ["Reino_Unido", "8e3b9e"],
	"Luxembourg": ["Luxemburgo", "ff6fae"],
}

func _ready() -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_montar)
	if http.request(URL) != OK:
		print("MAPA: erro ao pedir os dados")

func _montar(_r: int, codigo: int, _h: PackedStringArray, corpo: PackedByteArray) -> void:
	if codigo != 200:
		print("MAPA: falha no download, codigo ", codigo)
		return
	var mapa := Node2D.new()
	mapa.name = "Mapa"
	var mar := ColorRect.new()
	mar.name = "Mar"
	mar.color = Color("9ccfff")
	mar.size = Vector2(1152, 648)
	_por(mapa, mapa, mar)
	var total := 0
	for f in JSON.parse_string(corpo.get_string_from_utf8())["features"]:
		var nome: String = f["properties"]["NAME"]
		if not PAISES.has(nome):
			continue
		var pais := Node2D.new()
		pais.name = PAISES[nome][0]
		_por(mapa, mapa, pais)
		total += 1
		var g: Dictionary = f["geometry"]
		var partes: Array = [g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]
		for parte in partes:
			var centro := Vector2.ZERO
			var pontos := PackedVector2Array()
			for p in parte[0]:
				centro += Vector2(p[0], p[1])
				# projeção simples, centrada na Europa
				pontos.append(Vector2((p[0] + 10.0) * 0.682 * 24.5 + 160.0, (59.0 - p[1]) * 24.5 + 30.0))
			centro /= parte[0].size()
			# ignora territórios fora da Europa (ex.: Guiana Francesa)
			if centro.x < -12 or centro.x > 25 or centro.y < 35 or centro.y > 60:
				continue
			var forma := Polygon2D.new()
			forma.name = "Forma"
			forma.polygon = pontos
			forma.color = Color(PAISES[nome][1])
			_por(mapa, pais, forma)
			var borda := Line2D.new()
			borda.name = "Borda"
			borda.points = pontos
			borda.width = 1.5
			borda.default_color = Color.WHITE
			_por(mapa, pais, borda)
	var cena := PackedScene.new()
	cena.pack(mapa)
	var erro := ResourceSaver.save(cena, "res://mapa_paises.tscn")
	add_child(mapa)
	print("MAPA: ", total, " paises, salvar=", erro)

func _por(raiz: Node, pai: Node, no: Node) -> void:
	pai.add_child(no, true)
	no.owner = raiz
