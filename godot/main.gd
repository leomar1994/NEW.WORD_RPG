extends Node2D
# Reinos de Pixel (Godot) - etapa 1: mundo, combate D&D, missões da Guilda e mundo em expansão.
# Tudo é desenhado por código (sem arte externa). Controles: WASD mover, Q atacar, F habilidade,
# Z/X/C poções, E falar, M mapa, 1/2/3 escolhas nos diálogos.

const T := Data.T
const MW := Data.MW
const MH := Data.MH
const VX := Data.VX
const VY := Data.VY

var wseed := 1
var mapa: Array = []
var regs: Array = []          # regiões liberadas: {k, nome, bioma, desc}
var mons: Array = []
var mis = null                # missão atual
var feitas := 0

# jogador
var P := {}
var flo: Array = []           # textos flutuantes
var logs: Array = []
var dlg := ""                 # id do NPC com diálogo aberto
var parado := true
var tela := "menu"
var cam: Camera2D
var hud: Label
var logl: Label
var dlgl: Label
var minimapa: Control
var fonte: Font
var nota := 0.0

func _ready() -> void:
	randomize()
	fonte = ThemeDB.fallback_font
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = MW * T
	cam.limit_bottom = MH * T
	var cl := CanvasLayer.new()
	add_child(cl)
	hud = _rotulo(cl, Vector2(8, 6), 14)
	logl = _rotulo(cl, Vector2(8, 430), 13)
	dlgl = _rotulo(cl, Vector2(60, 330), 15)
	dlgl.size = Vector2(840, 250)
	dlgl.add_theme_color_override("font_color", Color("#ffe9a8"))
	minimapa = Control.new()
	minimapa.set_script(load("res://minimap.gd"))
	minimapa.set("jogo", self)
	cl.add_child(minimapa)
	minimapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mostrar_menu()

func _rotulo(pai: Node, pos: Vector2, tam: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(540, 0)
	pai.add_child(l)
	return l

func cor(h: String) -> Color:
	return Color(h)

# ===================== MENU =====================
func _mostrar_menu() -> void:
	tela = "menu"
	parado = true
	dlgl.text = "⚔  REINOS DE PIXEL  (Godot)\nRPG de ação com regras de D&D 5e. Cada missão cumprida abre novas terras.\n\nEscolha a classe:\n  1) Guerreiro   2) Mago   3) Ladino   4) Clérigo"

func _novo_jogo(cls: String) -> void:
	var c: Dictionary = Data.CLASSES[cls]
	var a: Dictionary = c["atr"].duplicate()
	var pv: int = int(c["pv"]) + Data.modv(int(a["con"]))
	P = {"cls": cls, "nivel": 1, "xp": 0, "ouro": 20, "x": VX * T + 16.0, "y": (VY + 1) * T * 1.0, "a": a,
		"pvmax": pv, "pv": pv, "cdA": 0.0, "cdF": 0.0, "slots": 2, "face": 1,
		"inv": {"pocao": 2, "grande": 0, "energia": 1}, "casa": false}
	wseed = randi()
	regs = []
	feitas = 0
	_gerar_mapa()
	_povoar_inicial()
	mis = _missao_local()
	_spawn_missao(mis)
	tela = "jogo"
	parado = false
	dlgl.text = ""
	_log("Bem-vindo! A Guilda (porta de baixo da vila) tem uma missão. Cada missão cumprida abre novas terras.", "#f1c40f")

# ===================== MUNDO =====================
func _gerar_mapa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = wseed
	var n := FastNoiseLite.new()
	n.seed = wseed
	n.frequency = 0.055
	mapa = []
	for y in MH:
		var linha: Array = []
		linha.resize(MW)
		for x in MW:
			var v: float = (n.get_noise_2d(x, y) + 1.0) * 0.5
			var dist := Vector2(x - VX, y - VY).length()
			var t := 0
			if x < 2 or y < 2 or x >= MW - 2 or y >= MH - 2:
				t = 2
			elif v < 0.36:
				t = 2
			elif v < 0.41:
				t = 3
			elif v > 0.64:
				t = 1
			if dist < 12:
				t = 5 if dist < 9 else 0
			linha[x] = t
		mapa.append(linha)
	for s in Data.SLOTS:
		_rua(Vector2(VX, VY), Vector2(VX, VY) + s)
	for c in Data.CASAS:
		for j in int(c[3]):
			for i in int(c[2]):
				mapa[int(c[1]) + j][int(c[0]) + i] = 6

func _rua(a: Vector2, b: Vector2) -> void:
	var passos := int(ceil(a.distance_to(b)))
	for i in passos + 1:
		var p := a.lerp(b, float(i) / max(1, passos))
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var x := int(round(p.x)) + dx
				var y := int(round(p.y)) + dy
				if x > 1 and y > 1 and x < MW - 2 and y < MH - 2 and mapa[y][x] != 5 and mapa[y][x] != 6:
					mapa[y][x] = 4

func acessivel(x: int, y: int) -> bool:
	if Vector2(x - VX, y - VY).length() < Data.R_INI:
		return true
	for r in regs:
		var c: Vector2 = Vector2(VX, VY) + Data.SLOTS[int(r["k"])]
		if Vector2(x - c.x, y - c.y).length() < Data.R_REG:
			return true
	return false

func regiao_em(x: float, y: float) -> Dictionary:
	for r in regs:
		var c: Vector2 = Vector2(VX, VY) + Data.SLOTS[int(r["k"])]
		if Vector2(x - c.x, y - c.y).length() < Data.R_REG and Vector2(x - VX, y - VY).length() >= Data.R_INI - 4:
			return r
	return {}

func bioma_em(x: int, y: int) -> String:
	var r: Dictionary = regiao_em(x, y)
	return String(r["bioma"]) if not r.is_empty() else "vale"

func solido(tx: int, ty: int) -> bool:
	if tx < 0 or ty < 0 or tx >= MW or ty >= MH:
		return true
	var t: int = mapa[ty][tx]
	return t == 1 or t == 2 or t == 6 or not acessivel(tx, ty)

func _ponto_livre(cx: float, cy: float, r: float):
	for i in 400:
		var a := randf() * TAU
		var d := sqrt(randf()) * r
		var x := int(round(cx + cos(a) * d))
		var y := int(round(cy + sin(a) * d))
		if x > 1 and y > 1 and x < MW - 2 and y < MH - 2 and not solido(x, y) and mapa[y][x] != 4 and Vector2(x - VX, y - VY).length() > 14:
			return Vector2(x, y)
	return null

func _novo_mon(id: String, p: Vector2, da_missao := false) -> Dictionary:
	var m: Dictionary = Data.MON[id]
	var pos := p * T + Vector2(16, 16)
	return {"id": id, "x": pos.x, "y": pos.y, "hx": pos.x, "hy": pos.y, "hp": int(m["hp"]), "morto": 0, "cd": 0.0, "aggro": false, "missao": da_missao}

func _povoar_inicial() -> void:
	mons = []
	var n := 0
	var t := 0
	while n < 48 and t < 3000:
		t += 1
		var p = _ponto_livre(VX, VY, Data.R_INI - 2)
		if p == null:
			continue
		var dist: float = (p as Vector2).distance_to(Vector2(VX, VY))
		if dist < 16:
			continue
		var pool: Array = Data.POOL["vale"]
		if dist < 24:
			pool = pool.slice(0, 2)
		mons.append(_novo_mon(pool.pick_random(), p))
		n += 1

func _povoar_regiao(reg: Dictionary) -> void:
	var c: Vector2 = Vector2(VX, VY) + Data.SLOTS[int(reg["k"])]
	var pool: Array = Data.POOL[reg["bioma"]]
	for i in 18:
		var p = _ponto_livre(c.x, c.y, Data.R_REG - 3)
		if p != null:
			mons.append(_novo_mon(pool.pick_random(), p))

func _spawn_missao(m: Dictionary) -> void:
	var c := Vector2(VX, VY - 20)
	for r in regs:
		if r["nome"] == m["regiao"]:
			c = Vector2(VX, VY) + Data.SLOTS[int(r["k"])]
	for i in int(m["qtd"]) + 2:
		var p = _ponto_livre(c.x, c.y, Data.R_REG - 4)
		if p != null:
			mons.append(_novo_mon(m["alvo"], p, true))

# ===================== MISSÕES =====================
func _monstros_disponiveis() -> Array:
	var s: Array = Data.POOL["vale"].duplicate()
	for r in regs:
		for id in Data.POOL[r["bioma"]]:
			if not s.has(id):
				s.append(id)
	return s

func _slot_livre() -> int:
	for k in 8:
		var usado := false
		for r in regs:
			if int(r["k"]) == k:
				usado = true
		if not usado:
			return k
	return -1

func _missao_local() -> Dictionary:
	var disp := _monstros_disponiveis()
	var alvo: String = "goblin" if feitas == 0 else String(disp.pick_random())
	var qtd := 4 if feitas == 0 else randi_range(3, 6)
	var nome: String = Data.MON[alvo]["n"]
	var falas := ["Os %ss estão incomodando a região. Elimine %d deles, viajante." % [nome, qtd],
		"Preciso de alguém corajoso: %d %ss ameaçam nossas rotas." % [qtd, nome],
		"A Guilda paga bem por %d %ss derrotados. Aceita?" % [qtd, nome]]
	var m := {"titulo": "Caçada: " + nome, "fala": falas.pick_random(), "alvo": alvo, "qtd": qtd, "n": 0,
		"xp": int(qtd * int(Data.MON[alvo]["xp"]) * 0.8 + 60),
		"ouro": qtd * (int(Data.MON[alvo]["ouro"][1]) + 3),
		"regiao": "Vale Inicial", "epilogo": "Bom trabalho! O caminho para novas terras se abriu.", "nova": null}
	if regs.size() > 0 and randf() < 0.7:
		m["regiao"] = String(regs.pick_random()["nome"])
	if _slot_livre() >= 0:
		var b: String = Data.ORDEM_BIOMAS[regs.size() % Data.ORDEM_BIOMAS.size()]
		m["nova"] = {"bioma": b, "nome": String(Data.NOMES[b].pick_random()), "desc": ""}
	return m

func _concluir_missao() -> void:
	var m: Dictionary = mis
	P["xp"] += int(m["xp"])
	P["ouro"] += int(m["ouro"])
	_log("📜 Missão cumprida: %s (+%d XP, +%d ouro)" % [m["titulo"], m["xp"], m["ouro"]], "#f1c40f")
	_log("“%s”" % m["epilogo"], "#c9a24a")
	for mo in mons:
		mo["missao"] = false
	feitas += 1
	_subir_nivel()
	if m["nova"] != null and _slot_livre() >= 0:
		var reg := {"k": _slot_livre(), "nome": m["nova"]["nome"], "bioma": m["nova"]["bioma"], "desc": m["nova"]["desc"]}
		regs.append(reg)
		_povoar_regiao(reg)
		_log("🗺 O mundo se expande: %s (%s) foi revelada!" % [reg["nome"], Data.BIOMAS[reg["bioma"]]], "#74b9ff")
	mis = _missao_local()
	_spawn_missao(mis)
	_log("📜 Nova missão da Guilda: " + String(mis["titulo"]), "#f1c40f")

func _subir_nivel() -> void:
	while int(P["nivel"]) < 10 and int(P["xp"]) >= int(Data.XPN[int(P["nivel"])]):
		P["nivel"] += 1
		var c: Dictionary = Data.CLASSES[P["cls"]]
		var g: int = max(1, randi_range(1, int(c["pv"])) + Data.modv(int(P["a"]["con"])))
		P["pvmax"] += g
		P["pv"] = P["pvmax"]
		P["slots"] = _slots_max()
		_log("⭐ Nível %d! PV máx +%d" % [P["nivel"], g], "#f1c40f")
		_flutuar(Vector2(P["x"], P["y"] - 30), "NÍVEL %d" % P["nivel"], "#f1c40f")

func _slots_max() -> int:
	return 2 + floori(int(P["nivel"]) / 2.0)

func _prof() -> int:
	return 2 + floori((int(P["nivel"]) - 1) / 4.0)

func _ca() -> int:
	return int(Data.CLASSES[P["cls"]]["ca"]) + (1 if P["casa"] else 0)

# ===================== COMBATE =====================
func _perto(raio: float):
	var melhor = null
	var bd := raio * T
	for m in mons:
		if m["morto"] != 0:
			continue
		var d := Vector2(m["x"] - P["x"], m["y"] - P["y"]).length()
		if d < bd:
			bd = d
			melhor = m
	return melhor

func _atacar(m: Dictionary, esp := "") -> void:
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var M: Dictionary = Data.MON[m["id"]]
	var dado := randi_range(1, 20)
	var bonus: int = _prof() + Data.modv(int(P["a"][c["mira"]]))
	var tot := dado + bonus
	var crit := dado == 20
	var ok := crit or (dado != 1 and tot >= int(M["ca"]))
	var estava_alerta: bool = m["aggro"]
	m["aggro"] = true
	if not ok:
		_flutuar(Vector2(m["x"], m["y"] - 20), "Errou (%d vs CA %d)" % [tot, M["ca"]], "#aaaaaa")
		_log("🎲 %d+%d=%d vs CA %d — erro" % [dado, bonus, tot, M["ca"]], "#999999")
		return
	var dm: int = Data.dados(2 if crit else 1, int(c["dado"]))
	if c["mira"] != "int":
		dm += Data.modv(int(P["a"][c["mira"]]))
	if esp == "poder":
		dm += Data.dados(1, int(c["dado"]))
	if P["cls"] == "Ladino":
		if esp == "furtivo":
			dm += Data.dados(3, 6)
		elif not estava_alerta:
			dm += Data.dados(1, 6)
	dm = max(1, dm)
	_log("🎲 %d+%d=%d vs CA %d — %s%d de dano" % [dado, bonus, tot, M["ca"], "CRÍTICO! " if crit else "", dm], "#f1c40f" if crit else "#ffffff")
	_ferir(m, dm, crit)

func _ferir(m: Dictionary, dm: int, crit := false) -> void:
	m["hp"] -= dm
	m["aggro"] = true
	_flutuar(Vector2(m["x"], m["y"] - 20), "-%d" % dm, "#f1c40f" if crit else "#ff6b6b")
	if m["hp"] <= 0:
		var M: Dictionary = Data.MON[m["id"]]
		m["morto"] = Time.get_ticks_msec() + 30000
		var o := randi_range(int(M["ouro"][0]), int(M["ouro"][1]))
		P["xp"] += int(M["xp"])
		P["ouro"] += o
		_log("☠ %s derrotado: +%d XP, +%d ouro" % [M["n"], M["xp"], o], "#7bed9f")
		if mis != null and mis["alvo"] == m["id"] and int(mis["n"]) < int(mis["qtd"]):
			mis["n"] += 1
			if int(mis["n"]) >= int(mis["qtd"]):
				_concluir_missao()
		_subir_nivel()

func _usar_q() -> void:
	if parado or P["cdA"] > 0 or P["pv"] <= 0:
		return
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var m = _perto(float(c["alc"]) + 0.4)
	if m == null:
		return
	P["cdA"] = 0.6
	P["face"] = 1 if m["x"] > P["x"] else -1
	_atacar(m)

func _usar_f() -> void:
	if parado or P["cdF"] > 0 or P["pv"] <= 0:
		return
	var c: Dictionary = Data.CLASSES[P["cls"]]
	if int(c["slot"]) > 0 and int(P["slots"]) < int(c["slot"]):
		_log("Sem espaços de magia! Descanse na fogueira ou use a Poção de Energia (C).", "#e74c3c")
		return
	if P["cls"] == "Clérigo":
		P["slots"] -= 1
		P["cdF"] = c["cd"]
		var h := Data.dados(1, 8) + Data.modv(int(P["a"]["sab"]))
		P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + h)
		_flutuar(Vector2(P["x"], P["y"] - 20), "+%d" % h, "#2ecc71")
		_log("✨ Palavra de Cura: +%d PV" % h, "#2ecc71")
		return
	if P["cls"] == "Mago":
		var alvo = _perto(7.0)
		if alvo == null:
			return
		P["slots"] -= 1
		P["cdF"] = c["cd"]
		_log("🔥 Bola de Fogo!", "#e67e22")
		var dc := 8 + _prof() + Data.modv(int(P["a"]["int"]))
		for o in mons:
			if o["morto"] != 0 or Vector2(o["x"] - alvo["x"], o["y"] - alvo["y"]).length() > T * 2.5:
				continue
			var dm := Data.dados(3, 6)
			if randi_range(1, 20) < dc - 1:
				dm = floori(dm / 2.0)
			_ferir(o, dm)
		return
	var m = _perto(float(c["alc"]) + 0.4)
	if m == null:
		return
	P["cdF"] = c["cd"]
	P["face"] = 1 if m["x"] > P["x"] else -1
	_atacar(m, "poder" if P["cls"] == "Guerreiro" else "furtivo")

func _pocao(k: String) -> void:
	if parado or P["pv"] <= 0:
		return
	var chave: String = {"z": "pocao", "x": "grande", "c": "energia"}[k]
	if int(P["inv"][chave]) <= 0:
		_log("Você não tem %s." % Data.ITENS[chave][0], "#e74c3c")
		return
	P["inv"][chave] -= 1
	if chave == "energia":
		P["slots"] = _slots_max()
		_log("🧪 Espaços de magia restaurados.", "#74b9ff")
		return
	var h: int = Data.dados(2, 4) + 2 if chave == "pocao" else Data.dados(4, 4) + 4
	P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + h)
	_flutuar(Vector2(P["x"], P["y"] - 20), "+%d" % h, "#2ecc71")
	_log("🧪 %s: +%d PV" % [Data.ITENS[chave][0], h], "#2ecc71")

func _monstro_ataca(m: Dictionary) -> void:
	var M: Dictionary = Data.MON[m["id"]]
	var dado := randi_range(1, 20)
	var tot: int = dado + int(M["atq"])
	if not (dado == 20 or (dado != 1 and tot >= _ca())):
		_flutuar(Vector2(P["x"], P["y"] - 20), "Esquivou!", "#74b9ff")
		return
	var dm: int = Data.dados(int(M["dano"][0]), int(M["dano"][1])) + int(M["dano"][2])
	if dado == 20:
		dm += Data.dados(int(M["dano"][0]), int(M["dano"][1]))
	P["pv"] -= dm
	_flutuar(Vector2(P["x"], P["y"] - 20), "-%d" % dm, "#ff4757")
	_log("💥 %s acerta: %d+%d=%d vs sua CA %d — %d de dano" % [M["n"], dado, M["atq"], tot, _ca(), dm], "#ff7675")
	if P["pv"] <= 0:
		var perda := int(int(P["ouro"]) * 0.1)
		P["ouro"] -= perda
		P["pv"] = int(ceil(int(P["pvmax"]) / 2.0))
		P["x"] = VX * T + 16.0
		P["y"] = (VY + 1) * T * 1.0
		for mo in mons:
			mo["aggro"] = false
		_log("☠ Você caiu! Perdeu %d ouro e acordou na fogueira." % perda, "#e74c3c")

# ===================== NPCs =====================
func _npcs() -> Array:
	return [
		{"id": "mercador", "x": VX + 5.5, "y": VY - 1.2, "cor": "#9b59b6", "n": "Mercadora Lia"},
		{"id": "sacerdote", "x": VX, "y": VY - 5.2, "cor": "#ecf0f1", "n": "Sacerdotisa Ana"},
		{"id": "guilda", "x": VX, "y": VY + 4.2, "cor": "#e67e22", "n": "Capitã Vera (Guilda)"},
	]

func _falar() -> void:
	if parado:
		return
	for n in _npcs():
		if Vector2(n["x"] * T - P["x"], n["y"] * T - P["y"]).length() < T * 1.9:
			dlg = n["id"]
			_texto_dialogo()
			return
	if Vector2(P["x"] - (VX + 6) * T, P["y"] - (VY + 4.7) * T).length() < T * 2:
		P["pv"] = P["pvmax"]
		P["slots"] = _slots_max()
		P["casa"] = true
		_log("🏠 Você descansou em casa (+1 de CA pelo conforto).", "#7bed9f")

func _texto_dialogo() -> void:
	var t := ""
	if dlg == "guilda":
		t = "Capitã Vera (Guilda)\n“%s”\n%s: %s %d/%d · Onde: %s\nRecompensa: %d XP e %d ouro. Ao cumprir, novas terras se abrem.\n\n[2] Fechar" % [mis["fala"], mis["titulo"], Data.MON[mis["alvo"]]["n"], mis["n"], mis["qtd"], mis["regiao"], mis["xp"], mis["ouro"]]
		if int(mis["n"]) == 0:
			t += "   [1] Pedir outra missão"
	elif dlg == "sacerdote":
		P["pv"] = P["pvmax"]
		P["slots"] = _slots_max()
		t = "Sacerdotisa Ana\n“Que a luz o proteja.” Vida e magias restauradas.\n\n[2] Fechar"
	elif dlg == "mercador":
		t = "Mercadora Lia — você tem %d ouro\n[1] Poção de Cura (25)   [3] Poção de Cura Maior (70)   [4] Poção de Energia (40)\n\n[2] Fechar" % P["ouro"]
	dlgl.text = t

func _dialogo_tecla(k: int) -> void:
	if k == KEY_2 or k == KEY_ESCAPE:
		dlg = ""
		dlgl.text = ""
		return
	if dlg == "guilda" and k == KEY_1 and int(mis["n"]) == 0:
		for mo in mons:
			mo["missao"] = false
		mis = _missao_local()
		_spawn_missao(mis)
		_texto_dialogo()
	elif dlg == "mercador":
		var chave := ""
		if k == KEY_1:
			chave = "pocao"
		elif k == KEY_3:
			chave = "grande"
		elif k == KEY_4:
			chave = "energia"
		if chave != "":
			var preco: int = Data.ITENS[chave][1]
			if int(P["ouro"]) >= preco:
				P["ouro"] -= preco
				P["inv"][chave] += 1
				_log("🛒 Comprou %s." % Data.ITENS[chave][0], "#7bed9f")
			else:
				_log("Ouro insuficiente.", "#e74c3c")
			_texto_dialogo()

# ===================== LOOP =====================
func _log(t: String, c := "#dddddd") -> void:
	logs.append({"t": t, "c": c, "ts": Time.get_ticks_msec()})
	if logs.size() > 8:
		logs.pop_front()

func _flutuar(pos: Vector2, t: String, c: String) -> void:
	flo.append({"p": pos, "t": t, "c": c, "v": 0.0})

func _livre(x: float, y: float) -> bool:
	var r := 9.0
	return not (solido(int((x - r) / T), int((y - r) / T)) or solido(int((x + r) / T), int((y - r) / T)) or solido(int((x - r) / T), int((y + r) / T)) or solido(int((x + r) / T), int((y + r) / T)))

func seguro() -> bool:
	var p := Vector2(P["x"], P["y"])
	return p.distance_to(Vector2(VX * T, VY * T)) < T * 3 or p.distance_to(Vector2(VX * T + T * 2, (VY - 6) * T)) < T * 3.2

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if tela == "menu":
		var cl := {KEY_1: "Guerreiro", KEY_2: "Mago", KEY_3: "Ladino", KEY_4: "Clérigo"}
		if cl.has(k):
			_novo_jogo(cl[k])
		return
	if dlg != "":
		_dialogo_tecla(k)
		return
	match k:
		KEY_Q: _usar_q()
		KEY_F: _usar_f()
		KEY_Z: _pocao("z")
		KEY_X: _pocao("x")
		KEY_C: _pocao("c")
		KEY_E: _falar()
		KEY_M: minimapa.set("grande", not minimapa.get("grande"))

func _process(dt: float) -> void:
	if tela != "jogo":
		queue_redraw()
		return
	P["cdA"] = max(0.0, P["cdA"] - dt)
	P["cdF"] = max(0.0, P["cdF"] - dt)
	if dlg == "" and P["pv"] > 0:
		var v := Vector2.ZERO
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1
		if v != Vector2.ZERO:
			v = v.normalized() * 110.0 * dt
			if _livre(P["x"] + v.x, P["y"]):
				P["x"] += v.x
			if _livre(P["x"], P["y"] + v.y):
				P["y"] += v.y
			if v.x != 0:
				P["face"] = 1 if v.x > 0 else -1
	if seguro() and P["pv"] < P["pvmax"]:
		nota += dt
		if nota > 0.5:
			nota = 0.0
			P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + 1)
	if Vector2(P["x"] - VX * T, P["y"] - VY * T).length() < T * 2 and int(P["slots"]) < _slots_max():
		P["slots"] = _slots_max()
	var agora := Time.get_ticks_msec()
	var pp := Vector2(P["x"], P["y"])
	for m in mons:
		var M: Dictionary = Data.MON[m["id"]]
		if m["morto"] != 0:
			if agora > m["morto"]:
				m["morto"] = 0
				m["hp"] = M["hp"]
				m["x"] = m["hx"]
				m["y"] = m["hy"]
				m["aggro"] = false
			continue
		m["cd"] = max(0.0, m["cd"] - dt)
		var mp := Vector2(m["x"], m["y"])
		var d := mp.distance_to(pp)
		var g: float = M["g"]
		if not seguro() and P["pv"] > 0 and (d < T * 5 or (m["aggro"] and d < T * 10)):
			m["aggro"] = true
			var alcance: float = T * (0.9 + (g - 1.0) * 0.5)
			if d > alcance:
				var step: Vector2 = (pp - mp) / d * float(M["v"]) * 22.0 * dt
				if not solido(int((mp.x + step.x) / T), int(mp.y / T)):
					m["x"] += step.x
				if not solido(int(m["x"] / T), int((mp.y + step.y) / T)):
					m["y"] += step.y
			elif m["cd"] <= 0.0:
				m["cd"] = 1.4
				_monstro_ataca(m)
		else:
			var home := Vector2(m["hx"], m["hy"])
			var hd := mp.distance_to(home)
			if hd > 4.0:
				var s2: Vector2 = (home - mp) / hd * float(M["v"]) * 18.0 * dt
				m["x"] += s2.x
				m["y"] += s2.y
				if hd < 40.0:
					m["aggro"] = false
	for f in flo:
		var fp: Vector2 = f["p"]
		fp.y -= 24.0 * dt
		f["p"] = fp
		f["v"] += dt
	flo = flo.filter(func(f): return f["v"] < 1.1)
	cam.position = pp
	_atualizar_hud()
	queue_redraw()

func _atualizar_hud() -> void:
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var rg: Dictionary = regiao_em(P["x"] / T, P["y"] / T)
	var t := "%s nv %d · CA %d · ouro %d\nPV %d/%d · XP %d" % [P["cls"], P["nivel"], _ca(), P["ouro"], P["pv"], P["pvmax"], P["xp"]]
	if int(c["slot"]) > 0:
		t += " · espaços %d/%d" % [P["slots"], _slots_max()]
	t += "\nQ %s · F %s%s\nZ cura %d · X cura+ %d · C energia %d\n📍 %s" % [c["arma"], c["f"], (" (%.1fs)" % P["cdF"]) if P["cdF"] > 0 else "", P["inv"]["pocao"], P["inv"]["grande"], P["inv"]["energia"], rg["nome"] if not rg.is_empty() else "Vale Inicial"]
	if seguro():
		t += "\n⛺ Local seguro"
	if mis != null:
		t += "\n\n📜 %s — %s %d/%d" % [mis["titulo"], Data.MON[mis["alvo"]]["n"], mis["n"], mis["qtd"]]
	hud.text = t
	var agora := Time.get_ticks_msec()
	var ls := ""
	for l in logs:
		if agora - int(l["ts"]) < 10000:
			ls += String(l["t"]) + "\n"
	logl.text = "" if dlg != "" else ls

# ===================== DESENHO =====================
func _pessoa(pos: Vector2, c: Color, face: int) -> void:
	draw_rect(Rect2(pos.x - 8, pos.y + 8, 16, 4), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(pos.x - 6, pos.y - 4, 12, 14), c)
	draw_rect(Rect2(pos.x - 5, pos.y - 12, 10, 8), Color("#f0c8a0"))
	draw_rect(Rect2(pos.x + (1 if face > 0 else -4), pos.y - 9, 2, 2), Color.BLACK)

func _draw() -> void:
	if tela != "jogo":
		return
	var tam := get_viewport_rect().size
	var ini := cam.get_screen_center_position() - tam / 2.0
	var x0: int = max(0, int(ini.x / T))
	var y0: int = max(0, int(ini.y / T))
	var x1: int = min(MW - 1, x0 + int(tam.x / T) + 2)
	var y1: int = min(MH - 1, y0 + int(tam.y / T) + 2)
	var tt := floori(Time.get_ticks_msec() / 600.0)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var r := Rect2(x * T, y * T, T, T)
			if not acessivel(x, y):
				draw_rect(r, Color("#0a0814"))
				if (x + y) % 2 == 0:
					draw_rect(Rect2(x * T + 4, y * T + 4, T - 8, T - 8), Color("#120e22"))
				continue
			var t: int = mapa[y][x]
			var bm := bioma_em(x, y)
			var pal: Array = Data.PAL[bm]
			draw_rect(r, Color(pal[0] if t == 1 else pal[t]))
			if t == 0 and (x * 7 + y * 13) % 5 == 0:
				draw_rect(Rect2(x * T + 8, y * T + 10, 2, 6), Color(pal[1]))
			elif t == 1:
				if bm == "deserto":
					draw_rect(Rect2(x * T + 13, y * T + 6, 6, 22), Color("#3b7a32"))
					draw_rect(Rect2(x * T + 7, y * T + 12, 6, 4), Color("#3b7a32"))
				else:
					draw_rect(Rect2(x * T + 13, y * T + 18, 6, 12), Color("#5b3a1e"))
					draw_rect(Rect2(x * T + 3, y * T + 2, 26, 18), Color(pal[1]))
					draw_rect(Rect2(x * T + 7, y * T + 5, 18, 8), Color("#ffffff") if bm == "neve" else Color("#3b7a32"))
			elif t == 2 and (x + y + tt) % 3 == 0:
				draw_rect(Rect2(x * T + 6, y * T + 14, 10, 2), Color("#ffa04a") if bm == "vulcao" else Color("#5a9bd5"))
			elif t == 6:
				draw_rect(r, Color("#8b2e2e"))
				draw_rect(Rect2(x * T, y * T + T - 4, T, 4), Color("#5c1d1d"))
	for c in Data.CASAS:
		var px: float = float(c[0]) * T
		var py: float = float(c[1]) * T
		var w: float = float(c[2]) * T
		var h: float = float(c[3]) * T
		var nome: String = c[4]
		draw_rect(Rect2(px, py, w, h), Color("#d8d0c0") if nome == "Templo" else (Color("#8a5a1e") if nome == "Guilda" else Color("#7a2525")))
		draw_rect(Rect2(px + w / 2 - 8, py + h - 22, 16, 22), Color("#2b1a10"))
		draw_string(fonte, Vector2(px, py + 14), nome, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color.WHITE)
	# fogueira
	var fx := float(VX * T)
	var fy := float(VY * T)
	var fl := sin(Time.get_ticks_msec() / 90.0) * 2.0
	draw_rect(Rect2(fx - 10, fy + 4, 20, 6), Color("#5b3a1e"))
	draw_rect(Rect2(fx - 7, fy - 8 + fl, 14, 14), Color("#e67e22"))
	draw_rect(Rect2(fx - 3, fy - 4 + fl, 6, 8), Color("#f1c40f"))
	for n in _npcs():
		var np := Vector2(n["x"] * T, n["y"] * T)
		_pessoa(np, Color(n["cor"]), 1)
		if n["id"] == "guilda" and mis != null and int(mis["n"]) < int(mis["qtd"]):
			draw_string(fonte, np + Vector2(-10, -18), "!" if int(mis["n"]) == 0 else "…", HORIZONTAL_ALIGNMENT_CENTER, 20, 20, Color("#f1c40f"))
	for m in mons:
		if m["morto"] != 0:
			continue
		var mp := Vector2(m["x"], m["y"])
		if mp.x < ini.x - 60 or mp.x > ini.x + tam.x + 60 or mp.y < ini.y - 60 or mp.y > ini.y + tam.y + 60:
			continue
		var M: Dictionary = Data.MON[m["id"]]
		var s: float = M["g"]
		draw_rect(Rect2(mp.x - 9 * s, mp.y + 7 * s, 18 * s, 4), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(mp.x - 8 * s, mp.y - 7 * s, 16 * s, 15 * s), Color(M["cor"]))
		draw_rect(Rect2(mp.x - 5 * s, mp.y - 4 * s, 3 * s, 3 * s), Color.WHITE)
		draw_rect(Rect2(mp.x + 2 * s, mp.y - 4 * s, 3 * s, 3 * s), Color.WHITE)
		draw_rect(Rect2(mp.x - 10 * s, mp.y - 12 * s, 20 * s, 3), Color("#440000"))
		draw_rect(Rect2(mp.x - 10 * s, mp.y - 12 * s, 20 * s * max(0.0, float(m["hp"])) / float(M["hp"]), 3), Color("#e74c3c"))
		if mis != null and mis["alvo"] == m["id"]:
			draw_rect(Rect2(mp.x - 2, mp.y - 18 * s, 4, 4), Color("#f1c40f"))
	_pessoa(Vector2(P["x"], P["y"]), Color(Data.CLASSES[P["cls"]]["cor"]), P["face"])
	draw_string(fonte, Vector2(P["x"] - 30, P["y"] - 16), "Você", HORIZONTAL_ALIGNMENT_CENTER, 60, 10, Color.WHITE)
	for f in flo:
		draw_string(fonte, f["p"] + Vector2(-40, 0), f["t"], HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color(f["c"]))
	# noite
	var h2 := fmod(Time.get_ticks_msec() / 240000.0 + 0.3, 1.0)
	var esc: float = max(0.0, sin((h2 - 0.25) * TAU + PI)) * 0.55
	if esc > 0.02:
		draw_rect(Rect2(ini, tam), Color(0.02, 0.02, 0.12, esc))
