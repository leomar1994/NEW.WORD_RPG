extends SceneTree
# Teste de fumaça (sem janela): sobe o jogo, cria personagens, usa inventário, missões, auto-ataque,
# salva/carrega e deixa o motor rodar alguns segundos. Erros de script aparecem no log e o CI falha.

func _initialize() -> void:
	_rodar()

func _quadros(n: int) -> void:
	for i in n:
		await process_frame

func _rodar() -> void:
	var cena: PackedScene = load("res://main.tscn")
	var jogo: Node = cena.instantiate()
	root.add_child(jogo)
	await _quadros(5)
	jogo.call("_conta_pronta", false)
	await _quadros(5)
	print("[fumaca] classes: ", Data.CLASSES.keys())
	for cls in Data.CLASSES.keys():
		var opt := {}
		if cls == "Mago":
			opt = {"escola": "fogo"}
		elif cls == "Feiticeiro":
			opt = {"escola": "natureza"} if Data.ESCOLAS.has("natureza") else {}
		jogo.call("_novo_jogo", cls, opt)
		await _quadros(20)
		print("[fumaca] classe ok: ", cls)
	jogo.call("_novo_jogo", "Guerreiro")
	await _quadros(30)
	# inventário e equipamentos novos
	var P: Dictionary = jogo.get("P")
	for k in ["capuz_couro", "elmo_alado", "luvas_couro", "manoplas_ferro", "botas_couro", "escudo_madeira", "amuleto_vida", "anel_forca", "armadura_placas", "ombreira_real", "grevas_reais"]:
		P["inv"][k] = 1
		jogo.call("_equipar", k)
	print("[fumaca] CA=", jogo.call("_ca"), " dano+", jogo.call("_bonus_dano"), " vel+", jogo.call("_bonus_vel"), " pvmax=", P["pvmax"])
	await _quadros(30)
	for k2 in ["ombreira_couro", "calca_couro", "grevas_aco", "ombreira_aco", "botas_ligeiras", "gibao_couro", "cota_malha"]:
		P["inv"][k2] = 1
		jogo.call("_equipar", k2)
		await _quadros(6)
	print("[fumaca] pecas de armadura: ", (jogo.get("mundo").get("heroi").get_meta("arm_pecas", []) as Array).size() if jogo.get("mundo") != null else -1)
	for k3 in ["espada_ferro", "adaga_aco", "espada_vento", "espada_sangue", "montante_furia", "maca_ferro", "espada_ferro"]:
		P["inv"][k3] = 1
		jogo.call("_equipar", k3)
		await _quadros(8)
		var hr: Node = jogo.get("mundo").get("heroi")
		var sw: Node = hr.find_child("espada", true, false) if hr != null else null
		var alt := -1.0
		if sw != null:
			var pts := PackedVector3Array()
			jogo.get("mundo").call("_pontos_rec", sw, Transform3D.IDENTITY, pts)
			if pts.size() > 0:
				var mnx := 1e9
				var mxx := -1e9
				for pp in pts:
					mnx = minf(mnx, pp.y)
					mxx = maxf(mxx, pp.y)
				alt = mxx - mnx
		print("[fumaca] arma ", k3, " espada3d=", sw != null, " altura_y=", alt)
	jogo.set("inv", true)
	jogo.set("bolsa", true)
	await _quadros(10)
	jogo.call("_abrir_bau")
	await _quadros(10)
	jogo.call("_desequipar", "capacete")
	jogo.set("inv", false)
	jogo.set("bolsa", false)
	jogo.set("bau_aberto", false)
	# missão do tutorial: aceitar e simular coleta
	print("[fumaca] missão: ", jogo.call("_mis_resumo"))
	jogo.call("_aceitar_missao")
	jogo.call("_dar", "madeira", 5)
	await _quadros(10)
	print("[fumaca] missão depois: ", jogo.call("_mis_resumo"))
	# alvo e auto-ataque
	var mons: Array = jogo.get("mons")
	if mons.size() > 0:
		var m: Dictionary = mons[0]
		P["x"] = float(m["x"]) - 30.0
		P["y"] = float(m["y"])
		jogo.set("alvo_sel", m)
	await _quadros(120)
	# armas geradas: drop, nível, skill, equipar, usar skill, salvar/carregar
	P["nivel"] = 10
	var gid: String = Data.gerar_arma("espada_ferro", 9, "terremoto", 2)
	print("[fumaca] arma gerada: ", Data.OBJ[gid]["n"], " dano=", Data.OBJ[gid]["dano"], " grau=", Data.OBJ[gid]["grau"], " | ", jogo.call("_desc", gid))
	P["inv"][gid] = 1
	jogo.call("_equipar", gid)
	print("[fumaca] skill da arma: ", jogo.call("_skill_equip", "arma"), " equipada=", P["eq"]["arma"] == gid)
	jogo.call("_usar_skill_arma")
	for i in 40:
		jogo.call("_drop_arma", {"xp": 150}, randi() % 5)
	await _quadros(10)
	jogo.set("arq_save", "user://fumaca_teste.dat")
	await jogo.call("_salvar", false)
	jogo.call("_carregar")
	print("[fumaca] arma depois de carregar: ", jogo.get("P")["eq"]["arma"])
	# furtividade e ataque furtivo (Ladino) + novas terras
	jogo.call("_novo_jogo", "Ladino")
	for i in 5:
		jogo.call("_esconder")
		jogo.set("alvo_sel", null)
	for i in 12:
		jogo.set("feitas", 20)
		jogo.set("mis", jogo.call("_missao_local"))
		jogo.call("_concluir_missao")
		await _quadros(3)
	print("[fumaca] regiões: ", (jogo.get("regs") as Array).size(), " oculto=", jogo.get("P").get("oculto"))
	# masmorras: entrar, matar o chefe, sair
	var Pm: Dictionary = jogo.get("P")
	for r in (jogo.get("regs") as Array):
		var k: int = int(r["k"])
		var en: Vector2i = jogo.call("masm_entrada", k)
		Pm["x"] = (float(en.x) + 0.5) * 32.0
		Pm["y"] = (float(en.y) + 0.5) * 32.0
		var ok_e: bool = jogo.call("_masm_usar")
		var dentro: int = jogo.call("masm_de", int(Pm["x"] / 32.0), int(Pm["y"] / 32.0))
		var nm := 0
		var chefe = null
		for mo in (jogo.get("mons") as Array):
			if jogo.call("masm_rect", k).has_point(Vector2i(int(mo["x"] / 32.0), int(mo["y"] / 32.0))):
				nm += 1
				if mo.has("boss"):
					chefe = mo
		print("[fumaca] masmorra ", k, " ", jogo.call("masm_nome", k), " entrou=", ok_e, " dentro=", dentro, " salas=", (jogo.get("masm_salas")[k] as Array).size(), " monstros=", nm, " chefe=", chefe != null)
		if chefe != null:
			jogo.call("_ferir", chefe, 99999)
		await _quadros(5)
		var sd: Vector2i = jogo.call("masm_saida", k)
		Pm["x"] = (float(sd.x) + 0.5) * 32.0
		Pm["y"] = (float(sd.y) + 0.5) * 32.0
		print("[fumaca]   saiu=", jogo.call("_masm_usar"), " limpa=", r.get("limpa", false))
	# salvar e carregar
	jogo.set("arq_save", "user://fumaca_teste.dat")
	await jogo.call("_salvar", false)
	jogo.call("_carregar")
	await _quadros(30)
	# deixa o motor rodar um pouco com tudo ligado
	await _quadros(120)
	print("[fumaca] monstros: ", (jogo.get("mons") as Array).size(), " | mapa ", Data.MW, "x", Data.MH)
	print("[fumaca] FIM OK")
	quit(0)
