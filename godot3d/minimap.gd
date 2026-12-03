extends Control
# Minimapa (canto) e mapa grande (tecla M).

var jogo = null
var grande := false

var tex: ImageTexture = null
var tex_chave := ""

func _process(_dt: float) -> void:
	queue_redraw()

# O mapa é desenhado uma vez numa textura (e refeito só quando muda), não tile por tile a cada quadro.
func _textura() -> void:
	var ch := "%s_%d_%d" % [str(jogo.wseed), jogo.regs.size(), jogo.regs_v]
	if ch == tex_chave and tex != null:
		return
	tex_chave = ch
	var img := Image.create(Data.MW, Data.MH, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in Data.MH:
		for x in Data.MW:
			if not jogo.acessivel(x, y):
				continue
			var t: int = jogo.mapa[y][x]
			if t >= 7:
				img.set_pixel(x, y, Color(0.42, 0.38, 0.45) if t == 7 else Color(0.1, 0.08, 0.12))
				continue
			var pal: Array = Data.PAL[jogo.bioma_em(x, y)]
			img.set_pixel(x, y, Color(pal[1] if t == 1 else pal[t]))
	tex = ImageTexture.create_from_image(img)

func _draw() -> void:
	if jogo == null or jogo.tela != "jogo":
		return
	if (jogo.bolsa or jogo.inv) and not grande:
		return
	_textura()
	var tam := get_viewport_rect().size
	var ms := (tam.y - 60.0) / float(Data.MH) if grande else 0.6
	var ox := (tam.x - Data.MW * ms) / 2.0 if grande else tam.x - Data.MW * ms - 8.0
	var oy := (tam.y - Data.MH * ms) / 2.0 + 8.0 if grande else 8.0
	if grande:
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0, 0, 0, 0.85))
	else:
		draw_rect(Rect2(ox - 2, oy - 2, Data.MW * ms + 4, Data.MH * ms + 4), Color(0, 0, 0, 0.45))
	draw_texture_rect(tex, Rect2(ox, oy, Data.MW * ms, Data.MH * ms), false)
	var p: Dictionary = jogo.P
	draw_rect(Rect2(ox + p["x"] / Data.T * ms - 2, oy + p["y"] / Data.T * ms - 2, 5, 5), Color.WHITE)
	draw_rect(Rect2(ox + Data.VX * ms - 2, oy + Data.VY * ms - 2, 5, 5), Color("#f1c40f"))
	if grande:
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(0, 20), "Mapa · branco = você · amarelo = vila · M fecha", HORIZONTAL_ALIGNMENT_CENTER, tam.x, 14, Color.WHITE)
		for r in jogo.regs:
			var en: Vector2i = jogo.masm_entrada(int(r["k"]))
			draw_rect(Rect2(ox + en.x * ms - 3, oy + en.y * ms - 3, 7, 7), Color("#a35cff"))
			var c: Vector2 = Vector2(Data.VX, Data.VY) + Data.SLOTS[int(r["k"])]
			draw_string(f, Vector2(ox + c.x * ms - 60, oy + c.y * ms - 8), r["nome"], HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color.WHITE)
