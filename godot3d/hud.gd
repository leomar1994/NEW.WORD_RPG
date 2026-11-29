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
			_slot(r, tecla, "✦", float(P["cdF"]), float(c["cd"]), true)
		elif e != "":
			var q: int = int(P["inv"][e])
			_slot(r, tecla, "×%d" % q, 0.0, 1.0, q > 0)
		else:
			_slot(r, tecla, "", 0.0, 1.0, false)
	# informações (canto superior esquerdo)
	var rg: Dictionary = jogo.regiao_em(float(P["x"]) / Data.T, float(P["y"]) / Data.T)
	var linhas: Array = ["%s · %s nv %d · ouro %d" % [P["cls"], "", P["nivel"], P["ouro"]], "CA %d · %s" % [jogo._ca(), rg["nome"] if not rg.is_empty() else "Vale Inicial"]]
	linhas[0] = "%s nv %d · ouro %d" % [P["cls"], P["nivel"], P["ouro"]]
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
		var tx: String = "%s — %s %d/%d" % [m["titulo"], Data.MON[m["alvo"]]["n"], m["n"], m["qtd"]]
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

func _bolsa() -> void:
	var P: Dictionary = jogo.P
	var f := ThemeDB.fallback_font
	var r: Rect2 = jogo.bolsa_rect()
	var mouse := get_viewport().get_mouse_position()
	draw_rect(r, Color(0.06, 0.045, 0.03, 0.96))
	draw_rect(r, Color("#b8923a"), false, 2.5)
	draw_string(f, Vector2(r.position.x, r.position.y + 24), "Bolsa e Equipamento", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color("#f1e6c0"))
	var cg: float = jogo.carga()
	var cp: float = jogo.capacidade()
	var sobre: bool = cg > cp
	draw_string(f, Vector2(r.position.x + 12, r.position.y + 44), "Carga %.1f / %.1f kg%s" % [cg, cp, "  (sobrecarregado: andando devagar)" if sobre else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ff7a6a") if sobre else Color("#cdbb8a"))
	draw_string(f, Vector2(r.position.x, r.position.y + 44), "Ouro %d" % P["ouro"], HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, 12, Color("#f1c40f"))
	draw_rect(Rect2(r.position.x + 12, r.position.y + 49, r.size.x - 24, 6), Color("#1a1410"))
	draw_rect(Rect2(r.position.x + 12, r.position.y + 49, (r.size.x - 24) * clampf(cg / maxf(cp, 1.0), 0.0, 1.0), 6), Color("#c0392b") if sobre else Color("#b8923a"))
	for i in jogo.ABAS.size():
		var ar: Rect2 = jogo.aba_rect(i)
		draw_rect(ar, Color("#3a2c16") if jogo.aba == i else Color("#17120c"))
		draw_rect(ar, Color("#b8923a") if jogo.aba == i else Color("#6a5226"), false, 1.5)
		draw_string(f, Vector2(ar.position.x, ar.position.y + 18), jogo.ABAS[i], HORIZONTAL_ALIGNMENT_CENTER, ar.size.x, 13, Color("#f1e6c0") if jogo.aba == i else Color("#9a8a68"))
	var dica := ""
	if jogo.aba == 0:
		dica = "Clique: usar/equipar · sobre um consumível, 1–9/0 põe no atalho · I fecha"
	elif jogo.aba == 1:
		dica = "Clique em um item equipado para guardá-lo na bolsa"
	elif jogo.aba == 2:
		dica = "Criar exige estar perto da fogueira da vila"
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
			draw_string(f, Vector2(lr.position.x + 10, lr.position.y + 16), l["t"], HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 70, 14, Color("#e8d9a8") if ok else Color("#6a6a6a"))
			draw_string(f, Vector2(lr.position.x + 10, lr.position.y + 31), l["s"], HORIZONTAL_ALIGNMENT_LEFT, lr.size.x - 20, 11, Color("#9a8a68") if ok else Color("#5a5a5a"))
			draw_string(f, Vector2(lr.position.x, lr.position.y + 20), l["r"], HORIZONTAL_ALIGNMENT_RIGHT, lr.size.x - 10, 15, Color("#f1e6c0") if ok else Color("#6a6a6a"))
		if ls.size() > vis:
			draw_string(f, Vector2(r.position.x, r.end.y - 28), "roda do mouse rola a lista (%d/%d)" % [jogo.bscroll + 1, ls.size()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#7a6a4a"))
	draw_string(f, Vector2(r.position.x, r.end.y - 12), dica, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#8a7a58"))
