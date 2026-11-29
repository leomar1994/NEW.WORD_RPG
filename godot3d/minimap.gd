extends Control
# Minimapa (canto) e mapa grande (tecla M).

var jogo = null
var grande := false

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if jogo == null or jogo.tela != "jogo":
		return
	if jogo.bolsa and not grande:
		return
	var ms := 4.2 if grande else 1.0
	var tam := get_viewport_rect().size
	var ox := (tam.x - Data.MW * ms) / 2.0 if grande else tam.x - Data.MW * ms - 8.0
	var oy := (tam.y - Data.MH * ms) / 2.0 + 8.0 if grande else 8.0
	if grande:
		draw_rect(Rect2(Vector2.ZERO, tam), Color(0, 0, 0, 0.85))
	for y in Data.MH:
		for x in Data.MW:
			if not jogo.acessivel(x, y):
				continue
			var t: int = jogo.mapa[y][x]
			var pal: Array = Data.PAL[jogo.bioma_em(x, y)]
			draw_rect(Rect2(ox + x * ms, oy + y * ms, ceil(ms), ceil(ms)), Color(pal[1] if t == 1 else pal[t]))
	var p: Dictionary = jogo.P
	draw_rect(Rect2(ox + p["x"] / Data.T * ms - 2, oy + p["y"] / Data.T * ms - 2, 5, 5), Color.WHITE)
	draw_rect(Rect2(ox + Data.VX * ms - 2, oy + Data.VY * ms - 2, 5, 5), Color("#f1c40f"))
	if grande:
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(0, 20), "Mapa · branco = você · amarelo = vila · M fecha", HORIZONTAL_ALIGNMENT_CENTER, tam.x, 14, Color.WHITE)
		for r in jogo.regs:
			var c: Vector2 = Vector2(Data.VX, Data.VY) + Data.SLOTS[int(r["k"])]
			draw_string(f, Vector2(ox + c.x * ms - 60, oy + c.y * ms - 8), r["nome"], HORIZONTAL_ALIGNMENT_CENTER, 120, 12, Color.WHITE)
