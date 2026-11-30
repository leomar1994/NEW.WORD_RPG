extends Control
# HUD estilo ARPG sombrio: orbes de vida e magia, cinto de poções, barra de XP e alvo.

var jogo = null

func _process(_dt: float) -> void:
	queue_redraw()

func _orbe(c: Vector2, r: float, frac: float, cor: Color, cor_fundo: Color) -> void:
	draw_circle(c, r + 4, Color("#3a2a14"))
	draw_circle(c, r, cor_fundo)
	frac = clampf(frac, 0.0, 1.0)
	if frac > 0.02:
		var nivel := c.y + r - 2.0 * r * frac
		var pts := PackedVector2Array()
		for i in 32:
			var a := float(i) / 32.0 * TAU
			var p := c + Vector2(cos(a), sin(a)) * r
			p.y = max(p.y, nivel)
			pts.append(p)
		draw_colored_polygon(pts, cor)
		draw_circle(c + Vector2(-r * 0.3, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.12))
	draw_arc(c, r + 2, 0, TAU, 40, Color("#b8923a"), 2.5)

func _slot(r: Rect2, tecla: String, rot: String, cd: float, cdmax: float, ativo: bool) -> void:
	draw_rect(r, Color("#14100a"))
	draw_rect(r, Color("#6a5226"), false, 2.0)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(r.position.x, r.position.y + 28), rot, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Color("#e8d9a8") if ativo else Color("#6a6a6a"))
	draw_string(f, Vector2(r.position.x + 3, r.position.y + 12), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#b8923a"))
	if cd > 0.0 and cdmax > 0.0:
		var h: float = r.size.y * clampf(cd / cdmax, 0.0, 1.0)
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y - h, r.size.x, h), Color(0, 0, 0, 0.65))


# ---- ícones desenhados por código (sem arquivos de imagem) para os itens ----
func _poli(pts: Array, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), cor)

func _icone(id: String, r: Rect2) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	var P := func(x: float, y: float) -> Vector2: return Vector2(p.x + w * x, p.y + h * y)
	var contorno := Color(0, 0, 0, 0.7)
	match id:
		"hab", "per":
			draw_circle(P.call(0.5, 0.5), w * 0.42, Color("#3a2a5a"))
			draw_arc(P.call(0.5, 0.5), w * 0.42, 0, TAU, 24, Color("#b8923a"), 2.0)
		"pocao", "grande", "energia":
			var liq := Color("#d02a2a")
			if id == "grande":
				liq = Color("#a010a0")
			elif id == "energia":
				liq = Color("#2a7ae0")
			var raio := w * (0.30 if id != "grande" else 0.34)
			draw_circle(P.call(0.5, 0.66), raio + 1.5, contorno)
			draw_circle(P.call(0.5, 0.66), raio, liq)
			draw_circle(P.call(0.42, 0.58), raio * 0.3, Color(1, 1, 1, 0.45))
			draw_rect(Rect2(P.call(0.41, 0.22), Vector2(w * 0.18, h * 0.22)), Color("#cfe4ee"))
			draw_rect(Rect2(P.call(0.41, 0.22), Vector2(w * 0.18, h * 0.22)), contorno, false, 1.0)
			draw_rect(Rect2(P.call(0.38, 0.12), Vector2(w * 0.24, h * 0.1)), Color("#8a5a2a"))
			if id == "grande":
				draw_arc(P.call(0.5, 0.66), raio, 0, TAU, 20, Color("#f1c40f"), 2.0)
		"carne_assada", "carne":
			var cor := Color("#8a4a1a") if id == "carne_assada" else Color("#e07a8a")
			draw_circle(P.call(0.55, 0.45), w * 0.28, contorno)
			draw_circle(P.call(0.55, 0.45), w * 0.26, cor)
			draw_line(P.call(0.38, 0.62), P.call(0.18, 0.84), Color("#f0e6d0"), 4.0)
			draw_circle(P.call(0.16, 0.86), 3.5, Color("#f0e6d0"))
		"erva":
			draw_line(P.call(0.5, 0.9), P.call(0.5, 0.35), Color("#2a8a2a"), 2.5)
			_poli([P.call(0.5, 0.45), P.call(0.18, 0.3), P.call(0.3, 0.6)], Color("#3fb83f"))
			_poli([P.call(0.5, 0.45), P.call(0.82, 0.3), P.call(0.7, 0.6)], Color("#3fb83f"))
			_poli([P.call(0.5, 0.35), P.call(0.4, 0.1), P.call(0.6, 0.1)], Color("#5fd85f"))
		"couro":
			draw_rect(Rect2(P.call(0.15, 0.25), Vector2(w * 0.7, h * 0.5)), Color("#8a5a2a"))
			draw_rect(Rect2(P.call(0.15, 0.25), Vector2(w * 0.7, h * 0.5)), Color("#4a2a0a"), false, 2.0)
			draw_line(P.call(0.25, 0.4), P.call(0.75, 0.4), Color("#b07a3a"), 1.5)
		"pano":
			_poli([P.call(0.15, 0.3), P.call(0.85, 0.2), P.call(0.8, 0.75), P.call(0.2, 0.8)], Color("#d8c8a0"))
			draw_line(P.call(0.2, 0.5), P.call(0.8, 0.45), Color("#b8a880"), 1.5)
		"ferro":
			_poli([P.call(0.2, 0.4), P.call(0.8, 0.4), P.call(0.92, 0.7), P.call(0.08, 0.7)], Color("#8a96a0"))
			_poli([P.call(0.2, 0.4), P.call(0.8, 0.4), P.call(0.72, 0.3), P.call(0.28, 0.3)], Color("#b8c4cc"))
		"madeira":
			for k in 3:
				draw_rect(Rect2(P.call(0.12, 0.2 + 0.22 * k), Vector2(w * 0.76, h * 0.17)), Color("#8a5a2a").darkened(0.12 * k))
				draw_circle(P.call(0.84, 0.285 + 0.22 * k), h * 0.085, Color("#d8b070"))
		"osso":
			draw_line(P.call(0.25, 0.75), P.call(0.75, 0.25), Color("#f0ece0"), 5.0)
			for q in [P.call(0.2, 0.7), P.call(0.3, 0.82), P.call(0.7, 0.18), P.call(0.8, 0.3)]:
				draw_circle(q, 4.0, Color("#f0ece0"))
		"gema_solar":
			_poli([P.call(0.5, 0.12), P.call(0.82, 0.45), P.call(0.5, 0.88), P.call(0.18, 0.45)], Color("#ffb347"))
			_poli([P.call(0.5, 0.12), P.call(0.62, 0.45), P.call(0.5, 0.88), P.call(0.38, 0.45)], Color("#ffe29a"))
		"lamina_solar":
			draw_line(P.call(0.2, 0.8), P.call(0.8, 0.2), Color("#ffd166"), 5.0)
			draw_line(P.call(0.3, 0.55), P.call(0.45, 0.7), Color("#c9a24a"), 4.0)
			draw_line(P.call(0.2, 0.8), P.call(0.28, 0.72), Color("#6a3a1a"), 5.0)
		"cajado_solar":
			draw_line(P.call(0.25, 0.9), P.call(0.7, 0.3), Color("#7a4a1a"), 3.5)
			draw_circle(P.call(0.74, 0.24), w * 0.16, Color("#ffb347"))
			draw_circle(P.call(0.74, 0.24), w * 0.07, Color("#fff2c8"))
		"manto_nomade":
			_poli([P.call(0.3, 0.12), P.call(0.7, 0.12), P.call(0.88, 0.9), P.call(0.12, 0.9)], Color("#c9a24a"))
			draw_line(P.call(0.5, 0.12), P.call(0.5, 0.9), Color("#8a6a2a"), 2.0)
		"espada_ferro":
			draw_line(P.call(0.2, 0.8), P.call(0.8, 0.2), Color("#d0d8e0"), 5.0)
			draw_line(P.call(0.3, 0.55), P.call(0.45, 0.7), Color("#c9a24a"), 4.0)
			draw_line(P.call(0.2, 0.8), P.call(0.28, 0.72), Color("#6a3a1a"), 5.0)
		"adaga_aco":
			draw_line(P.call(0.3, 0.7), P.call(0.75, 0.25), Color("#c0c8d0"), 4.0)
			draw_line(P.call(0.32, 0.5), P.call(0.5, 0.68), Color("#c9a24a"), 3.0)
			draw_line(P.call(0.25, 0.78), P.call(0.33, 0.7), Color("#6a3a1a"), 4.0)
		"maca_ferro":
			draw_line(P.call(0.25, 0.8), P.call(0.65, 0.4), Color("#7a4a1a"), 4.0)
			draw_circle(P.call(0.68, 0.34), w * 0.2, Color("#8a96a0"))
			draw_circle(P.call(0.68, 0.34), w * 0.2, contorno, false, 1.5)
		"cajado_runico":
			draw_line(P.call(0.25, 0.9), P.call(0.7, 0.3), Color("#7a4a1a"), 3.5)
			draw_circle(P.call(0.74, 0.24), w * 0.15, Color("#a060ff"))
			draw_circle(P.call(0.74, 0.24), w * 0.07, Color("#e8d0ff"))
		"gibao_couro", "cota_malha", "armadura_placas":
			var cor2 := Color("#8a5a2a")
			if id == "cota_malha":
				cor2 = Color("#8a96a0")
			elif id == "armadura_placas":
				cor2 = Color("#b8c4d0")
			_poli([P.call(0.3, 0.12), P.call(0.7, 0.12), P.call(0.92, 0.28), P.call(0.78, 0.45), P.call(0.74, 0.9), P.call(0.26, 0.9), P.call(0.22, 0.45), P.call(0.08, 0.28)], cor2)
			draw_line(P.call(0.5, 0.2), P.call(0.5, 0.88), cor2.darkened(0.35), 1.5)
			draw_arc(P.call(0.5, 0.12), w * 0.12, 0, PI, 8, cor2.darkened(0.4), 2.0)
		"machado_simples", "machado_ferro":
			var lam := Color("#8a96a0") if id == "machado_ferro" else Color("#9a9a8a")
			draw_line(P.call(0.3, 0.85), P.call(0.65, 0.25), Color("#7a4a1a"), 4.0)
			_poli([P.call(0.55, 0.2), P.call(0.85, 0.3), P.call(0.8, 0.55), P.call(0.62, 0.42)], lam)
		"picareta_simples", "picareta_ferro":
			var lam2 := Color("#8a96a0") if id == "picareta_ferro" else Color("#9a9a8a")
			draw_line(P.call(0.3, 0.9), P.call(0.65, 0.3), Color("#7a4a1a"), 4.0)
			draw_arc(P.call(0.62, 0.45), w * 0.32, PI * 1.1, PI * 1.9, 10, lam2, 4.0)
		"acampamento":
			_poli([P.call(0.5, 0.12), P.call(0.9, 0.85), P.call(0.1, 0.85)], Color("#cdbb8f"))
			_poli([P.call(0.5, 0.45), P.call(0.65, 0.85), P.call(0.35, 0.85)], Color("#2a1c12"))
			draw_line(P.call(0.05, 0.86), P.call(0.95, 0.86), Color("#5a4a3a"), 2.0)
		"mochila_pequena", "mochila_media", "mochila_grande":
			var esc := 0.8 if id == "mochila_pequena" else (0.92 if id == "mochila_media" else 1.0)
			var cor3 := Color("#7a4a2a") if id != "mochila_grande" else Color("#4a6a3a")
			var rr := Rect2(P.call(0.5 - 0.3 * esc, 0.3), Vector2(w * 0.6 * esc, h * 0.58 * esc))
			draw_rect(rr, cor3)
			draw_rect(rr, contorno, false, 2.0)
			draw_arc(P.call(0.5, 0.32), w * 0.2 * esc, PI, TAU, 12, cor3.darkened(0.35), 3.0)
			draw_rect(Rect2(rr.position + Vector2(rr.size.x * 0.2, rr.size.y * 0.5), Vector2(rr.size.x * 0.6, rr.size.y * 0.32)), cor3.lightened(0.15))
		_:
			if Data.OBJ.has(id) and ["elmo", "luvas", "botas", "escudo", "amuleto", "anel", "ombreira", "grevas"].has(String(Data.OBJ[id]["t"])):
				_icone_equip(String(Data.OBJ[id]["t"]), r, Color(Data.RAR_COR[int(Data.OBJ[id].get("rar", 0))]))
			else:
				draw_rect(Rect2(P.call(0.25, 0.25), Vector2(w * 0.5, h * 0.5)), Color("#6a6a6a"))

# Ícones desenhados dos itens de equipamento (por tipo; a cor acompanha a raridade)
func _icone_equip(t: String, r: Rect2, cor: Color) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	var P := func(x: float, y: float) -> Vector2: return Vector2(p.x + w * x, p.y + h * y)
	var metal := Color("#9aa4ae").lerp(cor, 0.35)
	var esc := metal.darkened(0.4)
	match t:
		"elmo":
			draw_arc(P.call(0.5, 0.55), w * 0.3, PI, TAU, 14, esc, 3.0)
			_poli([P.call(0.2, 0.55), P.call(0.2, 0.42), P.call(0.32, 0.22), P.call(0.5, 0.15), P.call(0.68, 0.22), P.call(0.8, 0.42), P.call(0.8, 0.55)], metal)
			draw_rect(Rect2(P.call(0.2, 0.55), Vector2(w * 0.6, h * 0.12)), esc)
			draw_rect(Rect2(P.call(0.42, 0.55), Vector2(w * 0.16, h * 0.3)), esc)
			draw_line(P.call(0.5, 0.15), P.call(0.5, 0.04), cor, 3.0)
		"luvas":
			_poli([P.call(0.28, 0.9), P.call(0.24, 0.5), P.call(0.3, 0.2), P.call(0.42, 0.28), P.call(0.5, 0.12), P.call(0.6, 0.28), P.call(0.72, 0.3), P.call(0.74, 0.55), P.call(0.7, 0.9)], metal)
			draw_rect(Rect2(P.call(0.26, 0.74), Vector2(w * 0.46, h * 0.14)), esc)
		"botas":
			_poli([P.call(0.3, 0.12), P.call(0.58, 0.12), P.call(0.6, 0.58), P.call(0.88, 0.72), P.call(0.9, 0.88), P.call(0.26, 0.88)], metal.darkened(0.15))
			draw_rect(Rect2(P.call(0.3, 0.12), Vector2(w * 0.28, h * 0.1)), cor)
			draw_line(P.call(0.26, 0.88), P.call(0.9, 0.88), esc, 3.0)
		"escudo":
			_poli([P.call(0.18, 0.15), P.call(0.82, 0.15), P.call(0.82, 0.5), P.call(0.5, 0.92), P.call(0.18, 0.5)], metal)
			draw_line(P.call(0.5, 0.15), P.call(0.5, 0.9), esc, 2.0)
			draw_line(P.call(0.18, 0.4), P.call(0.82, 0.4), esc, 2.0)
			draw_circle(P.call(0.5, 0.4), w * 0.09, cor)
		"amuleto":
			draw_arc(P.call(0.5, 0.3), w * 0.28, 0.2, PI - 0.2, 12, Color("#c9a24a"), 2.0)
			draw_line(P.call(0.28, 0.4), P.call(0.45, 0.62), Color("#c9a24a"), 2.0)
			draw_line(P.call(0.72, 0.4), P.call(0.55, 0.62), Color("#c9a24a"), 2.0)
			draw_circle(P.call(0.5, 0.7), w * 0.16, Color("#3a2a1a"))
			draw_circle(P.call(0.5, 0.7), w * 0.12, cor)
		"ombreira":
			_poli([P.call(0.12, 0.62), P.call(0.2, 0.34), P.call(0.5, 0.2), P.call(0.8, 0.34), P.call(0.88, 0.62), P.call(0.5, 0.5)], metal)
			draw_arc(P.call(0.5, 0.62), w * 0.38, PI, TAU, 14, cor, 2.5)
			draw_circle(P.call(0.5, 0.36), w * 0.06, Color("#d4a93a"))
		"grevas":
			_poli([P.call(0.3, 0.1), P.call(0.7, 0.1), P.call(0.64, 0.9), P.call(0.36, 0.9)], metal)
			draw_circle(P.call(0.5, 0.3), w * 0.14, esc)
			draw_line(P.call(0.34, 0.6), P.call(0.66, 0.6), esc, 2.0)
			draw_line(P.call(0.35, 0.75), P.call(0.65, 0.75), esc, 2.0)
		"anel":
			draw_arc(P.call(0.5, 0.58), w * 0.24, 0.0, TAU, 18, Color("#c9a24a"), 4.0)
			draw_circle(P.call(0.5, 0.3), w * 0.1, cor)

func _draw() -> void:
	if jogo == null or jogo.tela != "jogo":
		return
	var P: Dictionary = jogo.P
	var tam := get_viewport_rect().size
	var f := ThemeDB.fallback_font
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var base_y := tam.y - 92.0
	# painel inferior
	draw_rect(Rect2(0, base_y + 20, tam.x, 72), Color(0.05, 0.04, 0.03, 0.92))
	draw_rect(Rect2(0, base_y + 20, tam.x, 2), Color("#6a5226"))
	# XP
	var xi: float = Data.XPN[int(P["nivel"]) - 1]
	var xf: float = 1.0 if int(P["nivel"]) >= 10 else (float(P["xp"]) - xi) / (float(Data.XPN[int(P["nivel"])]) - xi)
	draw_rect(Rect2(150, base_y + 12, tam.x - 300, 6), Color("#1a1410"))
	draw_rect(Rect2(150, base_y + 12, (tam.x - 300) * clampf(xf, 0.0, 1.0), 6), Color("#7a3fa8"))
	# orbes
	var oc := Vector2(78, tam.y - 52)
	_orbe(oc, 46, float(P["pv"]) / float(P["pvmax"]), Color("#a81414"), Color("#2a0606"))
	draw_string(f, Vector2(oc.x - 46, oc.y + 5), "%d/%d" % [P["pv"], P["pvmax"]], HORIZONTAL_ALIGNMENT_CENTER, 92, 13, Color("#ffd0d0"))
	var mc := Vector2(tam.x - 78, tam.y - 52)
	var usa_slot: bool = int(c["slot"]) > 0
	var mf: float = float(P["slots"]) / float(jogo._slots_max()) if usa_slot else 1.0 - float(P["cdF"]) / max(0.1, float(c["cd"]))
	_orbe(mc, 46, mf, Color("#1c4fb8") if usa_slot else Color("#c07a14"), Color("#06102a") if usa_slot else Color("#2a1806"))
	draw_string(f, Vector2(mc.x - 46, mc.y + 5), ("%d/%d" % [P["slots"], jogo._slots_max()]) if usa_slot else "vigor", HORIZONTAL_ALIGNMENT_CENTER, 92, 13, Color("#d0e0ff"))
	# barra: ataque (W) + 10 espaços (1..9, 0)
	var w := 44.0
	var gap := 4.0
	var total := w * 11.0 + gap * 10.0 + 12.0
	var x0 := tam.x / 2.0 - total / 2.0
	var y0 := tam.y - 62.0
	_slot(Rect2(x0, y0, w, w), "Clique", "⚔", float(P["cdA"]), 0.6, true)
	var barra: Array = P["barra"]
	for i in 10:
		var r := Rect2(x0 + (w + gap) * (i + 1) + 12.0, y0, w, w)
		var tecla := str((i + 1) % 10)
		var e: String = barra[i]
		if e == "hab":
			var sk_a: String = jogo._skill_equip("arma")
			if sk_a != "":
				_slot(r, tecla, "", float(P["cds"].get(sk_a, 0.0)), float(Data.HAB[sk_a]["cd"]), true)
				draw_string(f, Vector2(r.position.x, r.position.y + 31), String(Data.HAB[sk_a]["n"]).substr(0, 2).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(Data.RAR_COR[int(Data.OBJ[P["eq"]["arma"]].get("rar", 0))]))
			elif jogo._conj() and jogo._basico() != "":
				var bs: String = jogo._basico()
				_slot(r, tecla, "", float(P["cds"].get(bs, 0.0)), float(Data.HAB[bs]["cd"]), int(P["slots"]) >= 1)
				draw_string(f, Vector2(r.position.x, r.position.y + 31), String(Data.HAB[bs]["n"]).substr(0, 2).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(String(Data.HAB[bs].get("cor", "#ffffff"))))
				draw_string(f, Vector2(r.position.x, r.end.y - 3), "◆1", HORIZONTAL_ALIGNMENT_RIGHT, w - 3, 11, Color("#74b9ff"))
			else:
				_slot(r, tecla, "✦", float(P["cdF"]), float(c["cd"]), true)
		elif e == "sk:corpo":
			var sk_c: String = jogo._skill_equip("corpo")
			_slot(r, tecla, "", float(P["cds"].get(sk_c, 0.0)) if sk_c != "" else 0.0, float(Data.HAB[sk_c]["cd"]) if sk_c != "" else 1.0, sk_c != "")
			if sk_c != "":
				draw_string(f, Vector2(r.position.x, r.position.y + 31), String(Data.HAB[sk_c]["n"]).substr(0, 2).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(Data.RAR_COR[int(Data.OBJ[P["eq"]["corpo"]].get("rar", 0))]))
		elif e.begins_with("hab:"):
			var HB: Dictionary = Data.HAB.get(e.substr(4), {})
			var cdm := float(HB.get("cd", 1.0))
			var cdv := float(P["cds"].get(e.substr(4), 0.0))
			var sl := int(HB.get("slots", 0))
			_slot(r, tecla, "", cdv, cdm, sl == 0 or int(P["slots"]) >= sl)
			_icone("hab", Rect2(r.position + Vector2(6, 8), Vector2(32, 32)))
			var ini := String(HB.get("n", "?")).substr(0, 2).to_upper()
			draw_string(f, Vector2(r.position.x, r.position.y + 31), ini, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color("#ffd166"))
			if sl > 0:
				draw_string(f, Vector2(r.position.x, r.end.y - 3), "◆%d" % sl, HORIZONTAL_ALIGNMENT_RIGHT, w - 3, 11, Color("#74b9ff"))
		elif e != "":
			var q: int = int(P["inv"][e])
			_slot(r, tecla, "", 0.0, 1.0, q > 0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_icone(e, Rect2(r.position + Vector2(6, 8), Vector2(32, 32)))
			if q <= 0:
				draw_rect(r, Color(0, 0, 0, 0.55))
			draw_string_outline(f, Vector2(r.position.x, r.end.y - 3), "×%d" % q, HORIZONTAL_ALIGNMENT_RIGHT, w - 3, 12, 4, Color.BLACK)
			draw_string(f, Vector2(r.position.x, r.end.y - 3), "×%d" % q, HORIZONTAL_ALIGNMENT_RIGHT, w - 3, 12, Color("#f1e6c0") if q > 0 else Color("#8a8a8a"))
		else:
			_slot(r, tecla, "", 0.0, 1.0, false)
	# informações (canto superior esquerdo)
	var rg: Dictionary = jogo.regiao_em(float(P["x"]) / Data.T, float(P["y"]) / Data.T)
	var linhas: Array = ["%s · %s nv %d · ouro %d" % [P["cls"], "", P["nivel"], P["ouro"]], "CA %d · %s" % [jogo._ca(), rg["nome"] if not rg.is_empty() else "Vale Inicial"]]
	linhas[0] = "%s%s nv %d · ouro %d" % [(str(P.get("nome", "")) + " · ") if str(P.get("nome", "")) != "" else "", P["cls"], P["nivel"], P["ouro"]]
	if jogo.seguro():
		linhas.append("⛺ Local seguro (pode criar itens)")
	if jogo.ajuste_on:
		linhas.append("AJUSTE DA ESPADA (Q fecha)  ombro=%.1f  cotovelo=%.1f  lado=%.1f  giro=%.1f" % [jogo.aj["ra"], jogo.aj["rf"], jogo.aj["rz"], jogo.aj["ry"]])
		linhas.append("ombro R/F   cotovelo T/G   lado Y/H   giro da mão U/J")
	if jogo.carga() > jogo.capacidade():
		linhas.append("Sobrecarregado! Abra a bolsa (I)")
	var y := 20.0
	for l in linhas:
		draw_string_outline(f, Vector2(10, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color.BLACK)
		draw_string(f, Vector2(10, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e8d9a8"))
		y += 18.0
	if jogo.mis != null:
		var m: Dictionary = jogo.mis
		var tx: String = jogo._mis_resumo()
		draw_string_outline(f, Vector2(10, y + 6), "Missão", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color.BLACK)
		draw_string(f, Vector2(10, y + 6), "Missão", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#c9a24a"))
		draw_string_outline(f, Vector2(10, y + 22), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
		draw_string(f, Vector2(10, y + 22), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f1e6c0"))
	# alvo (topo, estilo Diablo)
	var al = jogo.alvo_atual
	if al != null:
		var M: Dictionary = Data.MON[al["id"]]
		var cx := tam.x / 2.0
		draw_rect(Rect2(cx - 110, 10, 220, 10), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(cx - 109, 11, 218.0 * max(0.0, float(al["hp"])) / float(M["hp"]), 8), Color("#b81818"))
		draw_rect(Rect2(cx - 110, 10, 220, 10), Color("#6a5226"), false, 1.5)
		draw_string_outline(f, Vector2(cx - 110, 36), "%s  (CA %d)" % [M["n"], M["ca"]], HORIZONTAL_ALIGNMENT_CENTER, 220, 14, 4, Color.BLACK)
		draw_string(f, Vector2(cx - 110, 36), "%s  (CA %d)" % [M["n"], M["ca"]], HORIZONTAL_ALIGNMENT_CENTER, 220, 14, Color("#e8d9a8"))
	if jogo.bolsa:
		_bolsa()
	if jogo.inv:
		_inventario()
	if jogo.bau_aberto:
		_bau_janela()
	if jogo.inv or jogo.bau_aberto:
		_dica_item()

func _bolsa() -> void:
	var P: Dictionary = jogo.P
	var f := ThemeDB.fallback_font
	var r: Rect2 = jogo.bolsa_rect()
	var mouse := get_viewport().get_mouse_position()
	draw_rect(r, Color(0.06, 0.045, 0.03, 0.96))
	draw_rect(r, Color("#b8923a"), false, 2.5)
	draw_string(f, Vector2(r.position.x, r.position.y + 24), "Personagem", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("#f1e6c0"))
	var cg: float = jogo.carga()
	var cp: float = jogo.capacidade()
	var sobre: bool = cg > cp
	draw_string(f, Vector2(r.position.x + 12, r.position.y + 44), "Carga %.1f / %.1f kg%s" % [cg, cp, "  (sobrecarregado: andando devagar)" if sobre else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ff7a6a") if sobre else Color("#cdbb8a"))
	draw_string(f, Vector2(r.position.x, r.position.y + 44), "Ouro %d" % P["ouro"], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, 12, Color("#f1c40f"))
	draw_rect(Rect2(r.position.x + 12, r.position.y + 49, r.size.x - 24, 6), Color("#1a1410"))
	draw_rect(Rect2(r.position.x + 12, r.position.y + 49, (r.size.x - 24) * clampf(cg / maxf(cp, 1.0), 0.0, 1.0), 6), Color("#c0392b") if sobre else Color("#b8923a"))
	for i in jogo.ABAS.size():
		var ar: Rect2 = jogo.aba_rect(i)
		draw_rect(ar, Color("#3a2c16") if jogo.aba == jogo.ABA_COD[i] else Color("#17120c"))
		draw_rect(ar, Color("#b8923a") if jogo.aba == jogo.ABA_COD[i] else Color("#6a5226"), false, 1.5)
		draw_string(f, Vector2(ar.position.x, ar.position.y + 18), jogo.ABAS[i], HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, 13, Color("#f1e6c0") if jogo.aba == jogo.ABA_COD[i] else Color("#9a8a68"))
	var dica := ""
	if jogo.aba == 0:
		dica = "Clique: usar/equipar · sobre um consumível, 1–9/0 põe no atalho · I fecha"
	elif jogo.aba == 1:
		dica = "Clique em um item equipado para guardá-lo na bolsa"
	elif jogo.aba == 2:
		dica = "Criar exige estar na vila ou num acampamento"
	elif jogo.aba == 5:
		dica = "Clique em um atributo para gastar 1 ponto (você ganha 1 por nível)"
	elif jogo.aba == 4:
		dica = "Passe o mouse numa habilidade e aperte 1–9/0 para pôr no atalho"
	else:
		dica = "Clique: guardar 1 · Botão direito: pegar 1 · Shift: tudo"
	if jogo.aba == 3 and not jogo.bau_perto():
		draw_string(f, Vector2(r.position.x, r.position.y + 150), "Chegue perto do baú da vila", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color("#9a8a68"))
		draw_string(f, Vector2(r.position.x, r.position.y + 170), "e aperte E (ele fica ao lado da fogueira).", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color("#7a6a4a"))
	else:
		var ls: Array = jogo.bolsa_linhas()
		var vis: int = jogo.bolsa_visiveis()
		jogo.bscroll = clampi(jogo.bscroll, 0, maxi(0, ls.size() - vis))
		if ls.is_empty():
			draw_string(f, Vector2(r.position.x, r.position.y + 130), "Vazio — derrote monstros para coletar materiais.", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Color("#7a6a4a"))
		for i in vis:
			var idx: int = jogo.bscroll + i
			if idx >= ls.size():
				break
			var l: Dictionary = ls[idx]
			var lr: Rect2 = jogo.bolsa_linha(i)
			var ok: bool = l["ok"]
			draw_rect(lr, Color("#2a2114") if lr.has_point(mouse) else Color("#17120c"))
			draw_rect(lr, Color("#6a5226"), false, 1.5)
			var tem_ic: bool = l.has("id") and str(l["id"]) != ""
			if tem_ic:
				_icone(str(l["id"]), Rect2(lr.position + Vector2(4, 3), Vector2(lr.size.y - 6, lr.size.y - 6)))
			draw_string(f, Vector2(lr.position.x + 10 + (lr.size.y if tem_ic else 0.0), lr.position.y + 16), l["t"], HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 70, 14, (Color(str(l["cor"])) if str(l.get("cor", "")) != "" else Color("#e8d9a8")) if ok else Color("#6a6a6a"))
			draw_string(f, Vector2(lr.position.x + 10 + (lr.size.y if tem_ic else 0.0), lr.position.y + 31), l["s"], HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 20, 11, Color("#9a8a68") if ok else Color("#5a5a5a"))
			draw_string(f, Vector2(lr.position.x, lr.position.y + 20), l["r"], HORIZONTAL_ALIGNMENT_RIGHT, lr.size.x - 10, 15, Color("#f1e6c0") if ok else Color("#6a6a6a"))
		if ls.size() > vis:
			draw_string(f, Vector2(r.position.x, r.end.y - 28), "roda do mouse rola a lista (%d/%d)" % [jogo.bscroll + 1, ls.size()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#7a6a4a"))
	draw_string(f, Vector2(r.position.x, r.end.y - 12), dica, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#8a7a58"))


const _COR_BORDA := Color("#b8923a")

func _slot_caixa(r: Rect2, k: String, mouse: Vector2, qtd: int = 0, vazio_txt: String = "") -> void:
	var f := ThemeDB.fallback_font
	var cor_r := Color("#6a5226")
	if k != "" and Data.OBJ[k].has("rar"):
		cor_r = Color(Data.RAR_COR[int(Data.OBJ[k]["rar"])]) if int(Data.OBJ[k]["rar"]) > 0 else Color("#8a7a58")
	draw_rect(r, Color("#2a2114") if r.has_point(mouse) else Color("#14100a"))
	draw_rect(r, cor_r, false, 1.5)
	if k != "":
		_icone(k, Rect2(r.position + Vector2(5, 5), r.size - Vector2(10, 10)))
		if qtd > 1:
			draw_string_outline(f, Vector2(r.position.x, r.end.y - 3), "×%d" % qtd, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 12, 3, Color.BLACK)
			draw_string(f, Vector2(r.position.x, r.end.y - 3), "×%d" % qtd, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 3, 12, Color("#f1e6c0"))
	elif vazio_txt != "":
		draw_string(f, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + 4), vazio_txt, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#5a4a32"))

func _inventario() -> void:
	var P: Dictionary = jogo.P
	var f := ThemeDB.fallback_font
	var r: Rect2 = jogo.inv_rect()
	var mouse := get_viewport().get_mouse_position()
	draw_rect(r, Color(0.06, 0.045, 0.03, 0.96))
	draw_rect(r, _COR_BORDA, false, 2.5)
	draw_string(f, Vector2(r.position.x, r.position.y + 24), "Inventário", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("#f1e6c0"))
	draw_string(f, Vector2(r.position.x + 12, r.position.y + 24), "%s nv %d" % [P["cls"], P["nivel"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9a8a68"))
	draw_string(f, Vector2(r.position.x, r.position.y + 24), "Ouro %d" % P["ouro"], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, 12, Color("#f1c40f"))
	# silhueta atrás do boneco
	var cx := r.position.x + r.size.x * 0.5
	var sy := r.position.y + 56.0
	draw_circle(Vector2(cx, sy + 18), 16, Color(0.14, 0.11, 0.08))
	draw_rect(Rect2(cx - 22, sy + 36, 44, 70), Color(0.14, 0.11, 0.08))
	draw_rect(Rect2(cx - 16, sy + 106, 14, 60), Color(0.14, 0.11, 0.08))
	draw_rect(Rect2(cx + 2, sy + 106, 14, 60), Color(0.14, 0.11, 0.08))
	for sl in jogo.SLOTS_EQ:
		var sr: Rect2 = jogo.inv_slot_rect(sl)
		_slot_caixa(sr, String(P["eq"][sl]), mouse, 0, String(jogo.SLOT_NOME[sl]))
	# estatísticas
	var yst := r.position.y + 52.0 + 62.0 * 4.0 + 2.0
	var st := "CA %d   Dano +%d   Vel +%d%%" % [jogo._ca(), jogo._bonus_dano(), int(jogo._bonus_vel() * 100.0)]
	draw_string(f, Vector2(r.position.x, yst + 12), st, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color("#cdbb8a"))
	var cg: float = jogo.carga()
	var cp: float = jogo.capacidade()
	var sobre: bool = cg > cp
	draw_string(f, Vector2(r.position.x + 12, yst + 28), "Carga %.1f / %.1f kg%s" % [cg, cp, "  (sobrecarregado)" if sobre else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ff7a6a") if sobre else Color("#cdbb8a"))
	draw_rect(Rect2(r.position.x + 12, yst + 31, r.size.x - 24, 4), Color("#1a1410"))
	draw_rect(Rect2(r.position.x + 12, yst + 31, (r.size.x - 24) * clampf(cg / maxf(cp, 1.0), 0.0, 1.0), 4), Color("#c0392b") if sobre else _COR_BORDA)
	# grade de itens
	var its: Array = jogo.inv_itens()
	var vis: int = jogo.inv_linhas_vis()
	var npag: int = jogo.inv_paginas()
	jogo.inv_rol = clampi(jogo.inv_rol, 0, maxi(npag - 1, 0))
	for pi in 4:
		var pr: Rect2 = jogo.inv_pag_rect(pi)
		var ativo: bool = pi == jogo.inv_rol
		draw_rect(pr, Color("#3a2c16") if ativo else Color("#17120c"))
		draw_rect(pr, _COR_BORDA if ativo else Color("#6a5226"), false, 1.5)
		draw_string(f, Vector2(pr.position.x, pr.position.y + 15), ["I", "II", "III", "IV"][pi], HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 12, Color("#f1e6c0") if ativo else Color("#9a8a68"))
	for i in vis * jogo.INV_COLS:
		var idx: int = jogo.inv_rol * vis * jogo.INV_COLS + i
		var cr: Rect2 = jogo.inv_celula(i)
		if idx < its.size():
			_slot_caixa(cr, String(its[idx]), mouse, int(P["inv"][its[idx]]))
		else:
			draw_rect(cr, Color("#100c08"))
			draw_rect(cr, Color("#2a2114"), false, 1.0)
	var dica := "Clique: usar/equipar · clique no equipado: tirar · 1–9 sobre poção: atalho"
	if jogo.bau_aberto:
		dica = "Baú aberto: clique num item para guardar (Shift = tudo)"
	draw_string(f, Vector2(r.position.x, r.end.y - 10), dica, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#8a7a58"))
	draw_string(f, Vector2(r.position.x, r.end.y - 24), "página %d · roda do mouse troca de página" % (jogo.inv_rol + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#7a6a4a"))

func _bau_janela() -> void:
	var f := ThemeDB.fallback_font
	var r: Rect2 = jogo.bau_rect()
	var mouse := get_viewport().get_mouse_position()
	draw_rect(r, Color(0.06, 0.045, 0.03, 0.96))
	draw_rect(r, _COR_BORDA, false, 2.5)
	draw_string(f, Vector2(r.position.x, r.position.y + 24), "Baú da Vila", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("#f1e6c0"))
	draw_string(f, Vector2(r.position.x, r.position.y + 44), "Guarde aqui o que não precisa carregar", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color("#9a8a68"))
	var its: Array = jogo.bau_itens()
	var vis: int = jogo.bau_linhas_vis()
	var total_lin := int(ceil(its.size() / float(jogo.INV_COLS)))
	jogo.bau_rol = clampi(jogo.bau_rol, 0, maxi(0, total_lin - vis))
	for i in vis * jogo.INV_COLS:
		var idx: int = jogo.bau_rol * jogo.INV_COLS + i
		var cr: Rect2 = jogo.bau_celula(i)
		if idx < its.size():
			_slot_caixa(cr, String(its[idx]), mouse, int(jogo.bau.get(its[idx], 0)))
		else:
			draw_rect(cr, Color("#100c08"))
			draw_rect(cr, Color("#2a2114"), false, 1.0)
	draw_string(f, Vector2(r.position.x, r.end.y - 10), "Clique: pegar (Shift = tudo)", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#8a7a58"))

func _dica_item() -> void:
	var f := ThemeDB.fallback_font
	var mouse := get_viewport().get_mouse_position()
	var hv: Dictionary = jogo.inv_em(mouse)
	if hv.is_empty() or String(hv.get("k", "")) == "":
		return
	var k: String = hv["k"]
	var o: Dictionary = Data.OBJ[k]
	var linhas: Array = [String(o["n"]), jogo._desc(k)]
	if hv.has("slot"):
		linhas.append("Clique para guardar na bolsa")
	var larg := 330.0
	var alt := 20.0 + 17.0 * (linhas.size() - 1) + 8.0
	var pos := mouse + Vector2(-larg - 10, 14)
	var tam := get_viewport_rect().size
	pos.x = clampf(pos.x, 4.0, tam.x - larg - 4.0)
	pos.y = clampf(pos.y, 4.0, tam.y - alt - 4.0)
	draw_rect(Rect2(pos, Vector2(larg, alt + 16.0)), Color(0.04, 0.03, 0.02, 0.97))
	draw_rect(Rect2(pos, Vector2(larg, alt + 16.0)), _COR_BORDA, false, 1.5)
	var cn := Color("#f1e6c0")
	if o.has("rar") and int(o["rar"]) > 0:
		cn = Color(Data.RAR_COR[int(o["rar"])])
	draw_string(f, pos + Vector2(8, 18), String(linhas[0]), HORIZONTAL_ALIGNMENT_LEFT, larg - 16, 15, cn)
	for i in range(1, linhas.size()):
		draw_string(f, pos + Vector2(8, 18 + 17 * i + 2), String(linhas[i]), HORIZONTAL_ALIGNMENT_LEFT, larg - 16, 11, Color("#c9b98a") if i == 1 else Color("#8a7a58"))
