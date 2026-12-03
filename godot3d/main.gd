extends Node2D
# Reinos de Pixel (Godot) - etapa 1: mundo, combate D&D, missões da Guilda e mundo em expansão.
# Controles: WASD (ou setas) mover; o mouse aponta a direção; botão esquerdo (segure) ataca/lança magia na direção do mouse; botão direito (ou Shift) defende com o escudo; I abre o inventário (equipamentos e itens); B abre criar/skills/ficha; E perto do baú da vila abre o baú; roda do mouse (ou + e -) afasta/aproxima a câmera;
# 1..9 e 0 = barra de habilidades/itens (também usam a mira); E ou clique no NPC para falar; M mapa.

const T := Data.T
const MW := Data.MW
const MH := Data.MH
const VX := Data.VX
const VY := Data.VY

var wseed := 1
var mapa: Array = []
var regs_v := 0   # muda quando as regiões mudam (refaz mapa 3D e minimapa)
var regs: Array = []          # regiões liberadas: {k, nome, bioma, desc}
var mons: Array = []
var nos: Array = []          # recursos coletáveis
var colh = null              # coleta em andamento
var camp = null              # acampamento temporário {x,y,fim,aviso}
var t_camp := 0.0
var mis = null                # missão atual
var tut := 99                  # etapa do tutorial (>= tamanho da lista = concluído)
var alvo_sel = null            # monstro selecionado com o clique (ataque automático)
var feitas := 0

# jogador
var P := {}
var flo: Array = []           # textos flutuantes
var logs: Array = []
var dlg := ""                 # id do NPC com diálogo aberto
var parado := true
var tela := "menu"
var mundo: Node3D
var som: Node
var narr: Node
var rede: Node
var noite_v := 0.0
var hud: Label
var logl: Label
var dlgl: Label
var minimapa: Control
var fonte: Font
var nota := 0.0
var parts: Array = []          # partículas (sangue, faíscas)
var shake := 0.0
var flash_dano: ColorRect
var hudc: Control
var alvo_atual = null
var cam_rumo := PI              # direção da câmera (arrastar com o botão direito); o boneco vira para onde anda
var mira := Vector2.ZERO        # posição do mouse no chão (em pixels do jogo)
var ignora_clique := 0
# segurar o botão direito e arrastar gira a câmera (defesa fica no Shift)
var arr_ativo := false
var inclina := 50.0          # ângulo da câmera (graus): arrastar para cima/baixo com o botão direito
var ajuste_on := false          # Q: modo de ajuste da pose do braço da espada
var aj := {"ra": -0.9, "rf": -1.5, "rz": 0.0, "ry": 1.5}
var mouse_livre := false         # Esc solta o mouse da janela (para alcançar o editor ou outros programas)
var bolsa := false              # inventário aberto
var zoom := 13.0                # distância da câmera (roda do mouse, + e -)
var ABAS := ["Criar", "Skills", "Ficha"]      # janela B (personagem)
const ABA_COD := [2, 4, 5]
var aba := 2
var inv := false                 # janela do inventário (I): equipamento + itens
var bau_aberto := false          # janela do baú (separada do inventário)
var inv_rol := 0                 # rolagem da grade de itens
var bau_rol := 0
const SLOTS_EQ := ["capacete", "amuleto", "anel", "arma", "corpo", "escudo", "luvas", "ombreira", "mochila", "grevas", "botas"]
const SLOT_NOME := {"capacete": "Elmo", "amuleto": "Amuleto", "anel": "Anel", "arma": "Arma", "corpo": "Armadura", "escudo": "Escudo", "luvas": "Luvas", "botas": "Botas", "mochila": "Mochila", "ombreira": "Ombros", "grevas": "Pernas"}
const ZOOM_MAX := 17.0
const INCL_MAX := 58.0
var bscroll := 0
var bau := {}
var bau_pos := Vector2((VX + 2.2) * T, (VY + 1.6) * T)

func _ready() -> void:
	randomize()
	fonte = ThemeDB.fallback_font
	rede = Node.new()
	rede.set_script(load("res://rede.gd"))
	rede.set("jogo", self)
	rede.name = "Rede"
	add_child(rede)
	narr = Node.new()
	narr.set_script(load("res://narrador.gd"))
	narr.set("jogo", self)
	add_child(narr)
	som = Node.new()
	som.set_script(load("res://som.gd"))
	add_child(som)
	mundo = Node3D.new()
	mundo.set_script(load("res://mundo3d.gd"))
	mundo.set("jogo", self)
	add_child(mundo)
	var cl := CanvasLayer.new()
	add_child(cl)
	var vig := TextureRect.new()
	vig.texture = _tex_vinheta()
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(vig)
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_dano = ColorRect.new()
	flash_dano.color = Color(0.7, 0.0, 0.0, 0.0)
	flash_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(flash_dano)
	flash_dano.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hudc = Control.new()
	hudc.set_script(load("res://hud.gd"))
	hudc.set("jogo", self)
	hudc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(hudc)
	hudc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = _rotulo(cl, Vector2(8, 6), 14)
	hud.visible = false
	logl = _rotulo(cl, Vector2(8, 340), 13)
	dlgl = _rotulo(cl, Vector2(60, 330), 15)
	dlgl.size = Vector2(840, 250)
	dlgl.add_theme_color_override("font_color", Color("#ffe9a8"))
	minimapa = Control.new()
	minimapa.set_script(load("res://minimap.gd"))
	minimapa.set("jogo", self)
	cl.add_child(minimapa)
	minimapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conta = Node.new()
	conta.set_script(load("res://conta.gd"))
	add_child(conta)
	ao_vivo = Node.new()
	ao_vivo.set_script(load("res://ao_vivo.gd"))
	ao_vivo.set("jogo", self)
	ao_vivo.set("conta", conta)
	ao_vivo.name = "AoVivo"
	add_child(ao_vivo)
	if "--servidor" in OS.get_cmdline_user_args():
		_iniciar_servidor(OS.get_cmdline_user_args())
		return
	conta_ui = Control.new()
	conta_ui.set_script(load("res://conta_ui.gd"))
	conta_ui.set("conta", conta)
	conta_ui.connect("pronto", _conta_pronta)
	cl.add_child(conta_ui)
	tela = "conta"
	parado = true
	dlgl.text = ""

func _tex_radial(a0: float, a1: float, tam: int, cor_c: Color, cor_e: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([cor_c, cor_e])
	g.offsets = PackedFloat32Array([a0, a1])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = tam
	t.height = tam
	return t

func _tex_vinheta() -> GradientTexture2D:
	return _tex_radial(0.45, 1.0, 512, Color(0, 0, 0, 0), Color(0, 0, 0, 0.88))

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
var conta: Node
var ao_vivo: Node
var servidor := false
var digitando := false
var chat_le: LineEdit = null
var conta_ui: Control
var online := false
var menu_aviso := ""
var menu_etapa := ""
var menu_cls := ""
var menu_fei: Array = []

# Servidor dedicado: godot --headless --path . -- --servidor [--porta 7777]
# Um herói fixo e invulnerável fica dentro da vila só para o mundo funcionar; os jogadores entram pela rede.
func _iniciar_servidor(args: PackedStringArray) -> void:
	servidor = true
	var porta := 7777
	for i in args.size():
		if args[i] == "--porta" and i + 1 < args.size():
			porta = int(args[i + 1])
	arq_save = "user://reinos_servidor.dat"
	if _tem_save():
		_carregar()
	else:
		_novo_jogo("Guerreiro")
	tut = 99
	if str(mis.get("tipo", "cacada")) != "cacada" or not bool(mis.get("aceita", true)):
		for mo in mons:
			mo["missao"] = false
		mis = _missao_local()
		mis["aceita"] = true
		_spawn_missao(mis)
	P["x"] = VX * T * 1.0
	P["y"] = VY * T * 1.0
	P["pv"] = 9999
	P["pvmax"] = 9999
	rede.servir(porta)

func _conta_pronta(on: bool) -> void:
	online = on
	if conta_ui != null:
		conta_ui.queue_free()
		conta_ui = null
	menu_aviso = ""
	if not on:
		arq_save = "user://reinos_save.dat"
		menu_etapa = ""
		_mostrar_menu()
		return
	tela = "menu"
	dlgl.text = "Carregando personagens..."
	var bl: Dictionary = await conta.baixar_lista()
	if not bl.get("ok", false):
		menu_aviso = "⚠ " + str(bl.get("erro", "Falha ao carregar."))
	var alvo: Dictionary = {}
	for p in conta.lista:
		if conta.pid != "" and p["id"] == conta.pid and str(p["classe"]) == "":
			alvo = p
	if alvo.is_empty() and conta.lista.size() == 1 and str(conta.lista[0]["classe"]) == "":
		alvo = conta.lista[0]
	if not alvo.is_empty():
		_escolher_pers(alvo)
		return
	menu_etapa = "pers"
	_mostrar_menu()

func _escolher_pers(p: Dictionary) -> void:
	conta.pid = str(p["id"])
	conta.nome = str(p["nome"])
	arq_save = "user://reinos_%s.dat" % conta.pid.left(8)
	menu_aviso = ""
	if str(p["classe"]) != "":
		dlgl.text = "Baixando o personagem %s..." % conta.nome
		var b: Dictionary = await conta.baixar_dados(conta.pid)
		if b.get("ok", false) and str(b["dados"]) != "":
			var parsed = JSON.parse_string(str(b["dados"]))
			if parsed != null:
				var d = JSON.to_native(parsed)
				if d is Dictionary and d.has("P"):
					var f := FileAccess.open(arq_save, FileAccess.WRITE)
					if f != null:
						f.store_var(d)
						f.close()
						menu_etapa = ""
						_carregar()
						return
		menu_aviso = "⚠ Não consegui baixar o save de %s. Tente de novo." % conta.nome
		menu_etapa = "pers"
		_mostrar_menu()
		return
	menu_etapa = ""
	_mostrar_menu()

func _novo_personagem_ui() -> void:
	conta_ui = Control.new()
	conta_ui.set_script(load("res://conta_ui.gd"))
	conta_ui.set("conta", conta)
	conta_ui.set("so_nome", true)
	conta_ui.connect("pronto", _conta_pronta)
	conta_ui.connect("voltar", _voltar_pers)
	dlgl.get_parent().add_child(conta_ui)
	tela = "conta"
	dlgl.text = ""

func _voltar_pers() -> void:
	if conta_ui != null:
		conta_ui.queue_free()
		conta_ui = null
	menu_etapa = "pers"
	_mostrar_menu()

func _mostrar_menu() -> void:
	tela = "menu"
	parado = true
	var cab := "⚔  REINOS DE PIXEL  (Godot)\nRPG de ação com regras de D&D 5e. Cada missão cumprida abre novas terras.\n" + (("Conta: %s · progresso salvo no servidor%s\n\n" % [conta.email, (" · Personagem: " + conta.nome) if (menu_etapa != "pers" and conta.nome != "") else ""]) if online else "Modo offline (salvo só neste computador)\n\n")
	if menu_aviso != "":
		cab += menu_aviso + "\n"
	if menu_etapa == "pers":
		var t := "Seus personagens (a conta guarda todos):\n"
		var n := 0
		for p in conta.lista:
			n += 1
			t += "  %d) %s — %s\n" % [n, p["nome"], ("%s nv %d" % [p["classe"], p["nivel"]]) if str(p["classe"]) != "" else "novo (escolher classe)"]
		if conta.lista.size() < 9:
			t += "\n  N) Criar novo personagem"
		dlgl.text = cab + t
	elif menu_etapa == "escola":
		dlgl.text = cab + "Escola de magia do Mago:\n  1) Fogo (+INT +VIG)   2) Gelo (+INT +FÉ +RES)\n  3) Raio (+INT +DES)   4) Gravidade (+INT +MENTE)\n\n  Esc) voltar"
	elif menu_etapa == "fei":
		var nomes := ""
		for n in menu_fei:
			nomes += Data.HAB[n]["n"] + "  "
		dlgl.text = cab + "Feiticeiro da natureza: escolha 3 magias. Só terá essas até o fim\ndo jogo, mas elas ficam mais fortes a cada nível (poucos espaços).\n  1) Rajada de Vento   2) Tornado   3) Lança de Pedra   4) Abalo da Terra\n  5) Espinhos (prende)   6) Esporos (debuff)   7) Folhas Curativas   8) Pele de Casca (buff)\n\nEscolhidas (%d/3): %s\n  Esc) voltar" % [menu_fei.size(), nomes]
	else:
		dlgl.text = cab + "Escolha a classe:\n  1) Guerreiro   2) Mago   3) Ladino   4) Clérigo\n  5) Bruxo (necromante)   6) Feiticeiro (natureza)" + ("\n\n  7) Continuar jogo salvo (%s nv %d)" % [_info_save()[0], _info_save()[1]] if (_tem_save() and not online) else "") + ("\n  Esc) trocar de personagem" if online else "")

func _menu_tecla(k: int) -> void:
	if k == KEY_ESCAPE and menu_etapa != "":
		menu_etapa = ""
		menu_fei = []
		_mostrar_menu()
		return
	if k == KEY_ESCAPE and menu_etapa == "" and online:
		menu_etapa = "pers"
		_mostrar_menu()
		return
	if menu_etapa == "pers":
		if k == KEY_N and conta.lista.size() < 9:
			_novo_personagem_ui()
		elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < conta.lista.size():
			_escolher_pers(conta.lista[k - KEY_1])
		return
	if menu_etapa == "escola":
		var esc := {KEY_1: "fogo", KEY_2: "gelo", KEY_3: "raio", KEY_4: "gravidade"}
		if esc.has(k):
			menu_etapa = ""
			_novo_jogo("Mago", {"escola": esc[k]})
		return
	if menu_etapa == "fei":
		var fk := {KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_5: 4, KEY_6: 5, KEY_7: 6, KEY_8: 7}
		if fk.has(k):
			var id: String = Data.FEI_POOL[fk[k]]
			if menu_fei.has(id):
				menu_fei.erase(id)
			else:
				menu_fei.append(id)
			if menu_fei.size() >= 3:
				var esc2 := menu_fei.duplicate()
				menu_fei = []
				menu_etapa = ""
				_novo_jogo("Feiticeiro", {"fei": esc2})
			else:
				_mostrar_menu()
		return
	if k == KEY_1: _novo_jogo("Guerreiro")
	elif k == KEY_2:
		menu_etapa = "escola"
		_mostrar_menu()
	elif k == KEY_3: _novo_jogo("Ladino")
	elif k == KEY_4: _novo_jogo("Clérigo")
	elif k == KEY_5: _novo_jogo("Bruxo")
	elif k == KEY_6:
		menu_etapa = "fei"
		menu_fei = []
		_mostrar_menu()
	elif k == KEY_7 and _tem_save() and not online:
		_carregar()

func _chat_abrir() -> void:
	if chat_le == null:
		chat_le = LineEdit.new()
		chat_le.position = Vector2(8, 308)
		chat_le.custom_minimum_size = Vector2(440, 28)
		chat_le.size = Vector2(440, 28)
		chat_le.max_length = 120
		chat_le.placeholder_text = "Chat: digite e aperte Enter (Esc cancela)"
		chat_le.text_submitted.connect(_chat_enviar)
		chat_le.gui_input.connect(func(ev):
			if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
				_chat_fechar())
		dlgl.get_parent().add_child(chat_le)
	chat_le.text = ""
	chat_le.visible = true
	digitando = true
	chat_le.grab_focus()

func _chat_enviar(t: String) -> void:
	ao_vivo.enviar_chat(t)
	_chat_fechar()

func _chat_fechar() -> void:
	digitando = false
	if chat_le != null:
		chat_le.visible = false
		chat_le.release_focus()

func _novo_jogo(cls: String, opt := {}) -> void:
	var tn := Time.get_ticks_msec()
	var c: Dictionary = Data.CLASSES[cls]
	var a: Dictionary = c["atr"].duplicate()
	for ek in Data.CLASSE_EXTRA[cls]:
		a[ek] = Data.CLASSE_EXTRA[cls][ek]
	if opt.has("escola"):
		for ek in Data.ESCOLAS[opt["escola"]]["atr"]:
			a[ek] = int(a[ek]) + int(Data.ESCOLAS[opt["escola"]]["atr"][ek])
	var pv: int = int(c["pv"]) + Data.modv(int(a["con"]))
	P = {"cls": cls, "nivel": 1, "xp": 0, "ouro": 20, "x": VX * T + 16.0, "y": (VY + 1) * T * 1.0, "a": a, "pts": 0,
		"pvmax": pv, "pv": pv, "cdA": 0.0, "cdF": 0.0, "slots": 2, "face": 1,
		"inv": _inv_inicial(), "eq": {"arma": "", "corpo": "", "mochila": "", "capacete": "", "luvas": "", "botas": "", "escudo": "", "amuleto": "", "anel": "", "ombreira": "", "grevas": ""}, "barra": ["hab", "pocao", "grande", "energia", "", "", "", "", "", ""], "casa": false, "anim": 0.0, "mov": false, "atq_t": 0.0, "dano_t": 0.0, "def": false, "rumo": PI, "vel": 0.0, "cds": {}, "gri": [], "regen": 0.0, "sangria": 0.0, "surto": 0.0, "escudo": 0.0, "esq": 0.0, "bencao": 0.0, "veneno": 0, "furt_prox": false}
	P["nome"] = conta.nome if online else ""
	cam_rumo = float(P["rumo"])
	var arma_ini := {"Guerreiro": "espada_ferro", "Mago": "cajado_runico", "Ladino": "adaga_aco", "Clérigo": "maca_ferro", "Bruxo": "cajado_runico", "Feiticeiro": "cajado_runico"}
	P["eq"]["arma"] = arma_ini[cls]
	for ok in opt:
		P[ok] = opt[ok]
	P["regen"] = 0.0
	aliados = []
	P["slots"] = _slots_max()
	bau = {}
	aba = 2
	bscroll = 0
	wseed = randi()
	regs = []
	feitas = 0
	_gerar_mapa()
	_povoar_inicial()
	_povoar_recursos_inicial()
	_hab_auto()
	tut = 0
	mis = _missao_local()
	alvo_sel = null
	tela = "jogo"
	parado = false
	dlgl.text = ""
	print("[tempo] novo jogo (gerar mapa e monstros): ", Time.get_ticks_msec() - tn, " ms")
	_log("Bem-vindo! Fale com a Capitã Vera na Guilda (porta de baixo da vila): ela ensina o básico com as primeiras missões. Chegue perto dela e aperte E.", "#f1c40f")
	_salvar()
	_log("Controles: W anda, S recua, A/D andam de lado. Segure o botão direito do mouse e arraste para girar a câmera livremente; o boneco vira para onde anda. Mouse: clique em um monstro para selecioná-lo e atacar automaticamente (clique nele de novo para soltar), roda dá zoom. Dica: aperte E perto de árvores, minérios e ervas para coletar. Crie um Kit de Acampamento (tecla B > Criar) para descansar em terras distantes.", "#c9a24a")

# ===================== SALVAR / CARREGAR =====================
var arq_save := "user://reinos_save.dat"
var t_autosave := 0.0

func _tem_save() -> bool:
	return FileAccess.file_exists(arq_save)

func _info_save() -> Array:
	var f := FileAccess.open(arq_save, FileAccess.READ)
	if f == null:
		return ["", 0]
	var d = f.get_var()
	if d is Dictionary and d.has("P"):
		return [str(d["P"]["cls"]), int(d["P"]["nivel"])]
	return ["", 0]

func _salvar(aviso := false) -> void:
	if tela != "jogo" or P.is_empty():
		return
	var d := {"v": 1, "mapa_v": Data.MAPA_V, "wseed": wseed, "regs": regs, "feitas": feitas, "mis": mis, "tut": tut, "bau": bau, "P": P.duplicate(true)}
	var f := FileAccess.open(arq_save, FileAccess.WRITE)
	if f == null:
		return
	f.store_var(d)
	f.close()
	if online and conta.logado():
		var js := JSON.stringify(JSON.from_native(d))
		var ok: bool = await conta.enviar(str(P["cls"]), int(P["nivel"]), js)
		if aviso:
			_log("☁ Salvo no servidor." if ok else "⚠ Não foi possível salvar no servidor (salvo só no computador).", "#7bed9f" if ok else "#ffb36b")
	elif aviso:
		_log("💾 Jogo salvo.", "#7bed9f")

func _carregar() -> void:
	var f := FileAccess.open(arq_save, FileAccess.READ)
	if f == null:
		return
	var d = f.get_var()
	f.close()
	if not (d is Dictionary) or not d.has("P"):
		return
	wseed = int(d["wseed"])
	regs = d["regs"]
	feitas = int(d["feitas"])
	mis = d["mis"]
	tut = int(d.get("tut", Data.TUTORIAL.size()))
	alvo_sel = null
	bau = d["bau"]
	P = d["P"]
	P["nome"] = conta.nome if online else str(P.get("nome", ""))
	P["cdA"] = 0.0
	P["cdF"] = 0.0
	P["atq_t"] = 0.0
	P["dano_t"] = 0.0
	P["def"] = false
	P["rumo"] = float(P.get("rumo", PI))
	cam_rumo = float(P["rumo"])
	P["vel"] = 0.0
	if not P.has("pts"):
		P["pts"] = 0
	for sq in ["capacete", "luvas", "botas", "escudo", "amuleto", "anel", "ombreira", "grevas"]:
		if not P["eq"].has(sq):
			P["eq"][sq] = ""
	if int(d.get("mapa_v", 1)) != Data.MAPA_V:
		# o mapa ficou maior: leva o personagem de volta à vila
		P["x"] = VX * T + 16.0
		P["y"] = (VY + 1) * T * 1.0
	for ek in Data.CLASSE_EXTRA[P["cls"]]:
		if not P["a"].has(ek):
			P["a"][ek] = Data.CLASSE_EXTRA[P["cls"]][ek]
	for kk in ["cds"]:
		P[kk] = {}
	for kk in ["surto", "escudo", "esq", "bencao", "sangria"]:
		P[kk] = 0.0
	if not P.has("gri"):
		P["gri"] = []
	aliados = []
	if P["cls"] == "Mago" and not P.has("escola"):
		P["escola"] = "fogo"
	P["regen"] = 0.0
	P["veneno"] = 0
	P["furt_prox"] = false
	P["oculto"] = false
	if int(P["pv"]) <= 0:
		P["pv"] = int(P["pvmax"])
	aba = 2
	bscroll = 0
	_gerar_mapa()
	_povoar_inicial()
	_povoar_recursos_inicial()
	for r in regs:
		_povoar_regiao(r)
	combo = 0
	skill_mult = 1.0
	for src in [P["inv"], bau, P["eq"]]:
		for gk in src.keys():
			var gid: String = gk if src != P["eq"] else String(P["eq"][gk])
			if gid.begins_with("g|"):
				Data.garantir(gid)
	for k in Data.OBJ:
		if not P["inv"].has(k):
			P["inv"][k] = 0
	_hab_auto()
	if mis != null:
		_spawn_missao(mis)
	tela = "jogo"
	parado = false
	dlgl.text = ""
	_log("💾 Jogo carregado. Bem-vindo de volta!", "#7bed9f")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_salvar()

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
			if dist < 24:
				t = 5 if dist < 19 else 0
			linha[x] = t
		mapa.append(linha)
	for s in Data.SLOTS:
		_rua(Vector2(VX, VY), Vector2(VX, VY) + s)
	for c in Data.CASAS:
		for j in int(c[3]):
			for i in int(c[2]):
				mapa[int(c[1]) + j][int(c[0]) + i] = 6
	masm_salas = {}
	for r in regs:
		_carvar_masm(int(r["k"]))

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
		if masm_rect(int(r["k"])).has_point(Vector2i(x, y)):
			return true
	return false

# ===================== MASMORRAS (covis) =====================
var masm_salas := {}

func _reg_k(k: int) -> Dictionary:
	for r in regs:
		if int(r["k"]) == k:
			return r
	return {}

func masm_rect(k: int) -> Rect2i:
	return Rect2i(Data.DUNG[k], Vector2i(Data.DUNG_TAM, Data.DUNG_TAM))

# vaga da masmorra que contém o tile (ou -1)
func masm_de(x: int, y: int) -> int:
	for r in regs:
		if masm_rect(int(r["k"])).has_point(Vector2i(x, y)):
			return int(r["k"])
	return -1

func _piso(s: Rect2i) -> void:
	for y in range(s.position.y, s.end.y):
		for x in range(s.position.x, s.end.x):
			if x > 0 and y > 0 and x < MW - 1 and y < MH - 1:
				mapa[y][x] = 7

# gera (sempre igual para a mesma semente) as salas e corredores da masmorra da vaga k
func _carvar_masm(k: int) -> void:
	var r := _reg_k(k)
	if r.is_empty():
		return
	var rc := masm_rect(k)
	var rng := RandomNumberGenerator.new()
	rng.seed = wseed * 31 + k * 977 + int(r.get("g", 0)) * 13
	for y in range(rc.position.y, rc.end.y):
		for x in range(rc.position.x, rc.end.x):
			mapa[y][x] = 8
	var salas: Array = []
	var tent := 0
	while salas.size() < 7 and tent < 300:
		tent += 1
		var w := rng.randi_range(6, 10)
		var h := rng.randi_range(6, 10)
		var s := Rect2i(rc.position + Vector2i(rng.randi_range(2, rc.size.x - w - 2), rng.randi_range(2, rc.size.y - h - 2)), Vector2i(w, h))
		var ok := true
		for o in salas:
			if s.grow(2).intersects(o):
				ok = false
		if ok:
			salas.append(s)
	for s in salas:
		_piso(s)
	for i in range(1, salas.size()):
		var a: Vector2i = salas[i - 1].get_center()
		var b: Vector2i = salas[i].get_center()
		for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
			_piso(Rect2i(x, a.y, 1, 2))
		for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
			_piso(Rect2i(b.x, y, 2, 1))
	masm_salas[k] = salas

func masm_saida(k: int) -> Vector2i:
	var s: Array = masm_salas.get(k, [])
	return (s[0] as Rect2i).get_center() if not s.is_empty() else masm_rect(k).get_center()

# onde fica a entrada no mundo aberto (perto do centro da terra)
func masm_entrada(k: int) -> Vector2i:
	var c := Vector2i(Vector2(VX, VY) + Data.SLOTS[k])
	for d in range(0, 14):
		for dy in range(-d, d + 1):
			for dx in range(-d, d + 1):
				if maxi(absi(dx), absi(dy)) != d:
					continue
				var tx := c.x + dx
				var ty := c.y + dy
				if tx < 2 or ty < 2 or tx >= MW - 2 or ty >= MH - 2:
					continue
				var t: int = mapa[ty][tx]
				if (t == 0 or t == 3) and not solido(tx, ty):
					return Vector2i(tx, ty)
	return c

func masm_nome(k: int) -> String:
	var r := _reg_k(k)
	return String(Data.DUNG_NOME.get(String(r.get("bioma", "")), "Masmorra"))

func _povoar_masm(k: int) -> void:
	var r := _reg_k(k)
	var salas: Array = masm_salas.get(k, [])
	if r.is_empty() or salas.size() < 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = wseed + k * 131 + int(r.get("g", 0))
	var pool: Array = Data.POOL[r["bioma"]].duplicate()
	pool.append("esqueleto")
	pool.append("zumbi")
	var chefe := ""
	var xmax := -1
	for id in Data.POOL[r["bioma"]]:
		if int(Data.MON[id]["xp"]) > xmax:
			xmax = int(Data.MON[id]["xp"])
			chefe = id
	for i in range(1, salas.size()):
		var s: Rect2i = salas[i]
		if i == salas.size() - 1:
			if not bool(r.get("limpa", false)):
				var mb := _novo_mon(chefe, Vector2(s.get_center()))
				mb["boss"] = k
				mb["hp"] = int(mb["hp"]) * 3
				mons.append(mb)
			continue
		for q in rng.randi_range(2, 4):
			var p := Vector2(rng.randi_range(s.position.x + 1, s.end.x - 2), rng.randi_range(s.position.y + 1, s.end.y - 2))
			if not solido(int(p.x), int(p.y)):
				mons.append(_novo_mon(pool[rng.randi() % pool.size()], p))

func _boss_morto(m: Dictionary) -> void:
	var k := int(m["boss"])
	var M: Dictionary = Data.MON[m["id"]]
	var r := _reg_k(k)
	if not r.is_empty():
		r["limpa"] = true
	P["xp"] += int(M["xp"]) * 2
	_log("🏆 O chefe de %s caiu! Recompensa em dobro." % masm_nome(k), "#ffd166")
	_drop_arma(M, 3 if randf() < 0.7 else 4)
	_drop_arma(M, 2)
	_subir_nivel()
	_salvar()

# E perto do portal: entra na masmorra ou volta ao mundo
func _masm_usar() -> bool:
	var pp := Vector2(P["x"], P["y"])
	var k := masm_de(int(pp.x / T), int(pp.y / T))
	if k >= 0:
		var sp := Vector2(masm_saida(k)) + Vector2(0.5, 0.5)
		if pp.distance_to(sp * T) < T * 2.4:
			var e := Vector2(masm_entrada(k)) + Vector2(0.5, 1.5)
			P["x"] = e.x * T
			P["y"] = e.y * T
			alvo_sel = null
			_log("🌅 Você saiu de %s." % masm_nome(k), "#9ad8ff")
			return true
		return false
	for r in regs:
		var k2 := int(r["k"])
		var e2 := Vector2(masm_entrada(k2)) + Vector2(0.5, 0.5)
		if pp.distance_to(e2 * T) < T * 2.4:
			var sa := Vector2(masm_saida(k2)) + Vector2(2.5, 0.5)
			P["x"] = sa.x * T
			P["y"] = sa.y * T
			alvo_sel = null
			_log("🕯 Você entrou em %s. O chefe espera na última sala!%s" % [masm_nome(k2), " (já derrotado)" if bool(r.get("limpa", false)) else ""], "#c9a0ff")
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
	return t == 1 or t == 2 or t == 6 or t == 8 or not acessivel(tx, ty)

func _ponto_livre(cx: float, cy: float, r: float, dmin := 27.0, sep := 0.0):
	for i in 500:
		var a := randf() * TAU
		var d := sqrt(randf()) * r
		var x := int(round(cx + cos(a) * d))
		var y := int(round(cy + sin(a) * d))
		if x > 1 and y > 1 and x < MW - 2 and y < MH - 2 and not solido(x, y) and mapa[y][x] != 4 and Vector2(x - VX, y - VY).length() > dmin:
			if sep > 0.0 and not _longe_de_monstros(Vector2(x, y), sep):
				continue
			return Vector2(x, y)
	return null

# true se nenhum monstro está a menos de "sep" tiles do ponto
func _longe_de_monstros(p: Vector2, sep: float) -> bool:
	var lim := sep * sep
	for m in mons:
		var dx := float(m["hx"]) / float(T) - p.x
		var dy := float(m["hy"]) / float(T) - p.y
		if dx * dx + dy * dy < lim:
			return false
	return true

func _novo_mon(id: String, p: Vector2, da_missao := false) -> Dictionary:
	var m: Dictionary = Data.MON[id]
	var pos := p * T + Vector2(16, 16)
	return {"id": id, "x": pos.x, "y": pos.y, "hx": pos.x, "hy": pos.y, "hp": int(m["hp"]), "morto": 0, "cd": 0.0, "aggro": false, "missao": da_missao}

func _povoar_inicial() -> void:
	mons = []
	var n := 0
	var t := 0
	while n < 80 and t < 8000:
		t += 1
		var p = _ponto_livre(VX, VY, Data.R_INI - 2, 27.0, Data.SEP_MON)
		if p == null:
			continue
		var dist: float = (p as Vector2).distance_to(Vector2(VX, VY))
		if dist < 28:
			continue
		var pool: Array = Data.POOL["vale"]
		if dist < 36:
			pool = pool.slice(0, 2)
		mons.append(_novo_mon(pool.pick_random(), p))
		n += 1

func _povoar_recursos(cx: float, cy: float, r: float, bioma: String, n: int, dmin: float) -> void:
	var lista: Array = Data.BIOMA_REC[bioma]
	for i in n:
		var p = _ponto_livre(cx, cy, r, dmin)
		if p == null:
			continue
		var tp: String = lista[randi() % lista.size()]
		var pos := (p as Vector2) * T + Vector2(16, 16)
		nos.append({"tipo": tp, "bioma": bioma, "x": pos.x, "y": pos.y, "vivo": true, "resp": 0, "shake": 0.0})

func _povoar_recursos_inicial() -> void:
	nos = []
	colh = null
	_povoar_recursos(VX, VY, Data.R_INI - 2, "vale", 170, 22.0)
	for r in regs:
		_povoar_recursos_reg(r)

func _povoar_recursos_reg(reg: Dictionary) -> void:
	var c: Vector2 = Vector2(VX, VY) + Data.SLOTS[int(reg["k"])]
	_povoar_recursos(c.x, c.y, Data.R_REG - 3, String(reg["bioma"]), 44, 0.0)

func _povoar_regiao(reg: Dictionary) -> void:
	var c: Vector2 = Vector2(VX, VY) + Data.SLOTS[int(reg["k"])]
	var pool: Array = Data.POOL[reg["bioma"]]
	for i in 18:
		var p = _ponto_livre(c.x, c.y, Data.R_REG - 3, 27.0, Data.SEP_MON)
		if p != null:
			mons.append(_novo_mon(pool.pick_random(), p))
	_povoar_masm(int(reg["k"]))

func _spawn_missao(m: Dictionary) -> void:
	# só missões de caçada já aceitas têm monstros próprios (as do tutorial pedem coleta/criação)
	if str(m.get("tipo", "cacada")) != "cacada" or not bool(m.get("aceita", true)):
		return
	var c := Vector2(VX, VY - 40)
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

func _limpar_regiao(k: int) -> void:
	var c: Vector2 = (Vector2(VX, VY) + Data.SLOTS[k]) * T
	var raio := Data.R_REG * T
	mons = mons.filter(func(o): return Vector2(o["x"], o["y"]).distance_to(c) > raio or o.get("missao", false))
	nos = nos.filter(func(o): return Vector2(o["x"], o["y"]).distance_to(c) > raio)
	var mr := masm_rect(k)
	mons = mons.filter(func(o): return not mr.has_point(Vector2i(int(o["x"] / T), int(o["y"] / T))))
	alvo_sel = null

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
	if tut < Data.TUTORIAL.size():
		var tm: Dictionary = Data.TUTORIAL[tut].duplicate(true)
		tm["n"] = 0
		tm["aceita"] = false
		tm["tut"] = tut
		tm["regiao"] = "Vila"
		tm["epilogo"] = "Muito bem! Cada missão cumprida te deixa mais perto de virar um herói."
		tm["nova"] = null
		return tm
	var disp := _monstros_disponiveis()
	var alvo: String = "goblin" if feitas == Data.TUTORIAL.size() else String(disp.pick_random())
	var qtd := 4 if feitas == Data.TUTORIAL.size() else randi_range(3, 6)
	var nome: String = Data.MON[alvo]["n"]
	var falas := ["Os %ss estão incomodando a região. Elimine %d deles, viajante." % [nome, qtd],
		"Preciso de alguém corajoso: %d %ss ameaçam nossas rotas." % [qtd, nome],
		"A Guilda paga bem por %d %ss derrotados. Aceita?" % [qtd, nome]]
	var m := {"titulo": "Caçada: " + nome, "fala": falas.pick_random(), "tipo": "cacada", "aceita": false, "alvo": alvo, "qtd": qtd, "n": 0,
		"xp": int(qtd * int(Data.MON[alvo]["xp"]) * 0.8 + 60),
		"ouro": qtd * (int(Data.MON[alvo]["ouro"][1]) + 3),
		"regiao": "Vale Inicial", "epilogo": "Bom trabalho! O caminho para novas terras se abriu.", "nova": null}
	if regs.size() > 0 and randf() < 0.7:
		m["regiao"] = String(regs.pick_random()["nome"])
	# sempre há uma nova terra: com as 8 vagas cheias, a mais antiga é substituída por outra
	var b: String = Data.ORDEM_BIOMAS[(regs.size() + feitas) % Data.ORDEM_BIOMAS.size()]
	m["nova"] = {"bioma": b, "nome": String(Data.NOMES[b].pick_random()), "desc": ""}
	return m

func _mis_objetivo(m: Dictionary) -> String:
	var t := str(m.get("tipo", "cacada"))
	if t == "coleta":
		return "Coletar %s %d/%d" % [Data.OBJ[m["alvo"]]["n"], m["n"], m["qtd"]]
	if t == "ter":
		return "Ter na bolsa: %s %d/%d" % [Data.OBJ[m["alvo"]]["n"], m["n"], m["qtd"]]
	if t == "criar":
		return "Fabricar: %s %d/%d" % [Data.OBJ[m["alvo"]]["n"], m["n"], m["qtd"]]
	return "%s %d/%d · Onde: %s" % [Data.MON[m["alvo"]]["n"], m["n"], m["qtd"], m["regiao"]]

func _mis_resumo() -> String:
	if mis == null:
		return ""
	var pronta := int(mis["n"]) >= int(mis["qtd"])
	if not bool(mis.get("aceita", true)):
		return "%s — fale com a Capitã Vera (Guilda) para aceitar" % mis["titulo"]
	if pronta:
		return "%s — cumprida! Volte à Capitã Vera para receber a recompensa" % mis["titulo"]
	return "%s — %s" % [mis["titulo"], _mis_objetivo(mis)]

# progresso de missões que não são caçadas (coletar, ter, fabricar)
func _mis_evento(tipo: String, id: String, q := 1) -> void:
	if mis == null or not bool(mis.get("aceita", true)) or rede.modo == "cliente":
		return
	if int(mis["n"]) >= int(mis["qtd"]):
		return
	var t := str(mis.get("tipo", "cacada"))
	if t == "coleta" and tipo == "item" and mis["alvo"] == id:
		mis["n"] = mini(int(mis["qtd"]), int(mis["n"]) + q)
	elif t == "criar" and tipo == "criar" and mis["alvo"] == id:
		mis["n"] = int(mis["n"]) + q
	elif t == "ter" and (tipo == "item" or tipo == "criar"):
		mis["n"] = mini(int(mis["qtd"]), int(P["inv"].get(mis["alvo"], 0)))
	else:
		return
	if int(mis["n"]) >= int(mis["qtd"]):
		_mis_pronta()

func _mis_pronta() -> void:
	if servidor:
		_concluir_missao()
		return
	_log("✅ Missão cumprida: %s! Volte à Capitã Vera (Guilda) para receber a recompensa." % mis["titulo"], "#f1c40f")
	som.tocar("nivel")

func _aceitar_missao() -> void:
	mis["aceita"] = true
	if str(mis.get("tipo", "cacada")) == "cacada":
		_spawn_missao(mis)
	else:
		_mis_evento("item", "")   # já tem o item pedido?
	_log("📜 Missão aceita: %s" % mis["titulo"], "#f1c40f")
	rede.sincronizar_mundo()

func _concluir_missao() -> void:
	var m: Dictionary = mis
	P["xp"] += int(m["xp"])
	P["ouro"] += int(m["ouro"])
	_log("📜 Missão cumprida: %s (+%d XP, +%d ouro)" % [m["titulo"], m["xp"], m["ouro"]], "#f1c40f")
	_log("“%s”" % m["epilogo"], "#c9a24a")
	var terra: String = String(m["nova"]["nome"]) if m["nova"] != null else "o vale"
	if not m.has("tut"):
		narr.narrar("missao", "%s|O herói (%s nível %d) acabou de cumprir a missão '%s'. Epílogo: %s. Uma nova terra foi revelada: %s." % [terra, P["cls"], P["nivel"], m["titulo"], m["epilogo"], terra])
	if m.has("dar"):
		for ik in m["dar"]:
			if _dar(str(ik), int(m["dar"][ik])):
				_log("🎁 Recebeu: %s ×%d" % [Data.OBJ[ik]["n"], int(m["dar"][ik])], "#f39c12")
	if m.has("tut"):
		tut = int(m["tut"]) + 1
	for mo in mons:
		mo["missao"] = false
	feitas += 1
	_subir_nivel()
	if rede.modo == "host":
		rede.missao_concluida.rpc(int(m["xp"]), int(m["ouro"]), String(m["titulo"]))
	if m["nova"] != null:
		var k := _slot_livre()
		if k < 0:
			var velha: Dictionary = regs.pop_front()
			k = int(velha["k"])
			_limpar_regiao(k)
			_log("🗺 %s ficou para trás, engolida pela névoa." % velha["nome"], "#999999")
		var reg := {"k": k, "nome": m["nova"]["nome"], "bioma": m["nova"]["bioma"], "desc": m["nova"]["desc"], "g": feitas}
		regs.append(reg)
		_carvar_masm(k)
		regs_v += 1
		_povoar_regiao(reg)
		_povoar_recursos_reg(reg)
		_log("🗺 O mundo se expande: %s (%s) foi revelada!" % [reg["nome"], Data.BIOMAS[reg["bioma"]]], "#74b9ff")
		_salvar()
	mis = _missao_local()
	if servidor:
		mis["aceita"] = true
		_spawn_missao(mis)
	else:
		_log("📜 A Capitã Vera tem uma nova missão para você: %s" % mis["titulo"], "#f1c40f")
	rede.sincronizar_mundo()

func _subir_nivel() -> void:
	som.tocar("nivel")
	while int(P["nivel"]) < 10 and int(P["xp"]) >= int(Data.XPN[int(P["nivel"])]):
		P["nivel"] += 1
		var c: Dictionary = Data.CLASSES[P["cls"]]
		var g: int = max(1, randi_range(1, int(c["pv"])) + Data.modv(int(P["a"]["con"])))
		P["pvmax"] += g
		P["pv"] = P["pvmax"]
		P["slots"] = _slots_max()
		P["pts"] = int(P.get("pts", 0)) + 1
		_log("⭐ Nível %d! PV máx +%d · +1 ponto de atributo (tecla B > Ficha)" % [P["nivel"], g], "#f1c40f")
		narr.narrar("nivel", "O herói (%s) alcançou o nível %d." % [P["cls"], P["nivel"]])
		_flutuar(Vector2(P["x"], P["y"] - 30), "NÍVEL %d" % P["nivel"], "#f1c40f")
		_hab_auto(true)

func _slots_max() -> int:
	var ar: String = P["eq"]["arma"] if P.has("eq") else ""
	var extra_s := int(Data.OBJ[ar].get("slots", 0)) if ar != "" else 0
	var base := 2 + floori(int(P["nivel"]) / 2.0)
	if P["cls"] == "Feiticeiro":
		base = 1 + floori(int(P["nivel"]) / 3.0)
	elif P["cls"] == "Bruxo":
		base = 1 + floori(int(P["nivel"]) / 4.0)
	return base + maxi(0, floori((int(P["a"]["men"]) - 10) / 2.0)) + extra_s

func _prof() -> int:
	return 2 + floori((int(P["nivel"]) - 1) / 4.0)

func _ca() -> int:
	return int(Data.CLASSES[P["cls"]]["ca"]) + (1 if P["casa"] else 0) + _bonus_ca() + (5 if float(P.get("escudo", 0.0)) > 0.0 else 0)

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
	var estava_alerta: bool = m["aggro"]
	# D&D 5e: escondido ou contra alvo desprevenido = vantagem (2d20, vale o maior)
	var vant: bool = bool(P.get("oculto", false)) or not estava_alerta
	var dado := randi_range(1, 20)
	if vant:
		dado = maxi(dado, randi_range(1, 20))
	var bonus: int = _prof() + Data.modv(int(P["a"][c["mira"]]))
	if float(P.get("bencao", 0.0)) > 0.0:
		bonus += Data.dados(1, 4)
	var tot := dado + bonus
	var crit := dado == 20
	var ok := crit or (dado != 1 and tot >= int(M["ca"]))
	# atacar revela o atacante (acertando ou errando)
	if bool(P.get("oculto", false)):
		P["oculto"] = false
		_flutuar(Vector2(P["x"], P["y"] - 36), "revelado", "#999999")
	P["atq_t"] = 0.4
	m["aggro"] = true
	if not ok:
		som.tocar("errou", -4.0)
		_flutuar(Vector2(m["x"], m["y"] - 20), "Errou (%d vs CA %d)" % [tot, M["ca"]], "#aaaaaa")
		_log("🎲 %d+%d=%d vs CA %d — erro" % [dado, bonus, tot, M["ca"]], "#999999")
		return
	_combo_up()
	var dm: int = Data.dados(2 if crit else 1, int(c["dado"]))
	if not c.get("ranged", false):
		dm += Data.modv(int(P["a"][c["mira"]]))
	if esp == "poder":
		dm += Data.dados(1, int(c["dado"]))
	if P["cls"] == "Ladino":
		# Ataque Furtivo (5e): 1x por turno, ceil(nível/2)d6, com vantagem ou aliado colado no alvo
		var aliado_perto := false
		for al in aliados:
			if Vector2(al["x"] - m["x"], al["y"] - m["y"]).length() < T * 1.5:
				aliado_perto = true
		if (vant or P.get("furt_prox", false) or aliado_perto) and float(P.get("furt_cd", 0.0)) <= 0.0:
			var nd := ceili(float(P["nivel"]) / 2.0)
			var sd := Data.dados(nd * (2 if crit else 1), 6)
			dm += sd
			P["furt_cd"] = 0.8
			_flutuar(Vector2(m["x"], m["y"] - 40), "🗡 Furtivo +%d" % sd, "#a29bfe")
		P["furt_prox"] = false
	if int(P.get("veneno", 0)) > 0:
		P["veneno"] -= 1
		dm += Data.dados(1, 6)
	dm += _bonus_dano()
	dm = max(1, dm)
	if float(P.get("sangria", 0.0)) > 0.0:
		P["pv"] = mini(int(P["pvmax"]), int(P["pv"]) + maxi(1, dm / 2))
	_log("🎲 %d+%d=%d vs CA %d — %s%d de dano" % [dado, bonus, tot, M["ca"], "CRÍTICO! " if crit else "", dm], "#f1c40f" if crit else "#ffffff")
	_ferir(m, dm, crit)

# Esconder-se (5e): teste de Furtividade contra a Percepção passiva dos monstros por perto
func _esconder() -> void:
	if parado or P["pv"] <= 0:
		return
	if bool(P.get("oculto", false)):
		return
	if float(P.get("esc_cd", 0.0)) > 0.0:
		return
	P["esc_cd"] = 3.0
	for o in mons:
		if o["morto"] == 0 and o["aggro"] and Vector2(o["x"] - P["x"], o["y"] - P["y"]).length() < T * 2.0:
			_log("Não dá para se esconder com um inimigo colado em você.", "#e74c3c")
			return
	var rt := _teste("furtividade", 0, false)
	var total: int = int(rt["tot"])
	var visto := false
	for o in mons:
		if o["morto"] != 0 or Vector2(o["x"] - P["x"], o["y"] - P["y"]).length() > T * 8.0:
			continue
		if total < 10 + int(Data.MON[o["id"]]["atq"]) / 2 and rt["dado"] != 20:
			visto = true
	_log("🎲 Furtividade: %d vs Percepção passiva — %s" % [total, "visto" if visto else "escondido"], "#9ad8ff" if not visto else "#999999")
	if visto:
		return
	P["oculto"] = true
	P["furt_total"] = total
	for o in mons:
		if o["morto"] == 0 and Vector2(o["x"] - P["x"], o["y"] - P["y"]).length() < T * 12.0:
			o["aggro"] = false
	_flutuar(Vector2(P["x"], P["y"] - 30), "🥷 escondido", "#9ad8ff")

func _sangue(pos: Vector2, n: int, c: Color) -> void:
	for i in n:
		var a := randf() * TAU
		parts.append({"p": pos, "v": Vector2(cos(a), sin(a) - 0.6) * randf_range(30.0, 90.0), "life": randf_range(0.3, 0.7), "c": c})

var skill_mult := 1.0
var combo := 0
var combo_t := 0.0

func _ferir(m: Dictionary, dm: int, crit := false) -> void:
	if skill_mult != 1.0:
		dm = maxi(1, roundi(float(dm) * skill_mult))
	som.tocar("golpe", -6.0)
	som.tocar("acerto", 0.0 if not crit else 3.0)
	m["hp"] -= dm
	m["flash"] = 0.12
	_sangue(Vector2(m["x"], m["y"]), 8 if crit else 4, Color(0.55, 0.03, 0.03))
	m["aggro"] = true
	_flutuar(Vector2(m["x"], m["y"] - 20), "-%d" % dm, "#f1c40f" if crit else "#ff6b6b")
	if rede.modo == "cliente":
		# o anfitrião decide o dano real; aqui é só retorno visual
		rede.golpe.rpc_id(1, mons.find(m), dm)
		return
	if m["hp"] <= 0:
		m["morto"] = Time.get_ticks_msec() + 30000
		if rede.modo == "host":
			rede.morreu.rpc(mons.find(m))
		_recompensa_morte(m)

# golpe vindo de um cliente (já validado pelo rede.gd)
func _golpe_remoto(m: Dictionary, dm: int) -> void:
	m["hp"] -= dm
	m["flash"] = 0.12
	m["aggro"] = true
	_sangue(Vector2(m["x"], m["y"]), 4, Color(0.55, 0.03, 0.03))
	_flutuar(Vector2(m["x"], m["y"] - 20), "-%d" % dm, "#ff6b6b")
	if m["hp"] <= 0 and m["morto"] == 0:
		m["morto"] = Time.get_ticks_msec() + 30000
		rede.morreu.rpc(mons.find(m))
		_recompensa_morte(m)

func _recompensa_morte(m: Dictionary) -> void:
	if true:
		var M: Dictionary = Data.MON[m["id"]]
		var o := randi_range(int(M["ouro"][0]), int(M["ouro"][1]))
		P["xp"] += int(M["xp"])
		P["ouro"] += o
		som.tocar("monstro", -2.0)
		som.tocar("moeda", -4.0)
		_log("☠ %s derrotado: +%d XP, +%d ouro" % [M["n"], M["xp"], o], "#7bed9f")
		var sorte := randf()
		var drop := ""
		if sorte < 0.18:
			drop = "pocao"
		elif sorte < 0.24:
			drop = "grande"
		elif sorte < 0.30:
			drop = "energia"
		if drop != "":
			if _dar(drop):
				_log("🎒 Achou: %s (guardado na bolsa)" % Data.OBJ[drop]["n"], "#f39c12")
			else:
				_log("Bolsa cheia! Deixou %s para trás." % Data.OBJ[drop]["n"], "#e74c3c")
		if (m["id"] == "escorpiao" or m["id"] == "mumia") and randf() < 0.3 and _dar("gema_solar", 1):
			_log("✨ Achou: Gema Solar!", "#ffd166")
		_drop_equip(M)
		if randf() < 0.55:
			var mats := ["erva", "couro", "pano", "ferro", "madeira", "osso", "carne", "couro", "erva", "osso", "carne"]
			var mk: String = mats[randi() % mats.size()]
			var mq := 2 if randf() < 0.3 else 1
			if _dar(mk, mq):
				_log("🎒 Coletou: %s ×%d" % [Data.OBJ[mk]["n"], mq], "#f39c12")
			else:
				_log("Bolsa cheia! Deixou %s para trás." % Data.OBJ[mk]["n"], "#e74c3c")
		if rede.modo != "cliente" and mis != null and str(mis.get("tipo", "cacada")) == "cacada" and bool(mis.get("aceita", true)) and mis["alvo"] == m["id"] and int(mis["n"]) < int(mis["qtd"]):
			mis["n"] += 1
			if int(mis["n"]) >= int(mis["qtd"]):
				_mis_pronta()
		if P["cls"] == "Bruxo":
			P["slots"] = mini(_slots_max(), int(P["slots"]) + 1)   # colhe a alma do inimigo
		_subir_nivel()
		if int(m.get("boss", -1)) >= 0:
			_boss_morto(m)

# Raridade: quanto mais forte o monstro, maior a chance de peças raras (skills únicas).
func _drop_equip(M: Dictionary) -> void:
	var forca := clampf(float(M["xp"]) / 200.0, 0.0, 1.0)
	if randf() > 0.10 + 0.12 * forca:
		return
	var r := randf()
	var rar := 0
	if r < 0.005 + 0.03 * forca:
		rar = 4
	elif r < 0.03 + 0.08 * forca:
		rar = 3
	elif r < 0.12 + 0.12 * forca:
		rar = 2
	elif r < 0.35 + 0.1 * forca:
		rar = 1
	var gr := randf() < 0.30
	if not gr and randf() < 0.55:
		_drop_arma(M, rar)
		return
	var pool: Array = []
	for k in Data.OBJ:
		var o: Dictionary = Data.OBJ[k]
		if int(o.get("rar", -1)) != rar:
			continue
		var t: String = o["t"]
		if gr:
			var hm: Dictionary = Data.HAB.get(o.get("magia", ""), {})
			if t == "grimorio" and P["cls"] == "Mago" and not P["gri"].has(o["magia"]) and (hm.get("esc", "todas") == "todas" or hm.get("esc", "") == P.get("escola", "")):
				pool.append(k)
		elif t == "armadura" or t in ["elmo", "luvas", "botas", "escudo", "amuleto", "anel", "ombreira", "grevas"]:
			pool.append(k)
	if pool.is_empty():
		return
	var dk: String = pool[randi() % pool.size()]
	if _dar(dk):
		_log("✨ Drop %s: %s!" % [Data.RAR_NOME[rar], Data.OBJ[dk]["n"]], Data.RAR_COR[rar])
		_flutuar(Vector2(P["x"], P["y"] - 40), Data.OBJ[dk]["n"], Data.RAR_COR[rar])
	else:
		_log("Bolsa cheia! Deixou %s para trás." % Data.OBJ[dk]["n"], "#e74c3c")

# arma gerada: nível pelo monstro, skill aleatória que só vale empunhada
func _drop_arma(M: Dictionary, rar: int) -> void:
	var nv := clampi(Data.nv_mon(int(M["xp"])) + randi_range(-1, 1), 1, 10)
	var bases: Array = []
	for k in Data.OBJ:
		var o: Dictionary = Data.OBJ[k]
		if o["t"] == "arma" and not String(k).begins_with("g|") and (String(o.get("tipo", "")) == "cajado") == _conj():
			if int(o.get("rar", 0)) <= rar + 1:
				bases.append(k)
	if bases.is_empty():
		return
	var base: String = bases[randi() % bases.size()]
	var sk: String = Data.SKILLS_ARMA[randi() % Data.SKILLS_ARMA.size()]
	var id := Data.gerar_arma(base, nv, sk, rar)
	if not P["inv"].has(id):
		P["inv"][id] = 0
	if _dar(id):
		_log("⚔ Drop %s: %s!" % [Data.RAR_NOME[rar], Data.OBJ[id]["n"]], Data.RAR_COR[rar])
		_flutuar(Vector2(P["x"], P["y"] - 40), Data.OBJ[id]["n"], Data.RAR_COR[rar])
	else:
		_log("Bolsa cheia! Deixou %s para trás." % Data.OBJ[id]["n"], "#e74c3c")

func _usar_q(alvo = null) -> void:
	if parado or P["cdA"] > 0 or P["pv"] <= 0 or P.get("def", false):
		return
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var m = alvo if alvo != null else _perto_mira(float(c["alc"]) + 0.4)
	P["cdA"] = 0.2 if float(P.get("surto", 0.0)) > 0.0 else 0.6
	if m == null and _no_perto() != null:
		P["cdA"] = 0.0
		_iniciar_coleta()
		return
	if m == null:
		P["atq_t"] = 0.4    # golpe no ar
		if c.get("ranged", false):
			var d := (mira - Vector2(P["x"], P["y"]))
			if d.length() > 1.0:
				_projetil(Vector2(P["x"], P["y"]), Vector2(P["x"], P["y"]) + d.normalized() * T * 4.0, Color("#ff9a3a"))
		return
	P["face"] = 1 if m["x"] > P["x"] else -1
	if c.get("ranged", false):
		_projetil(Vector2(P["x"], P["y"]), Vector2(m["x"], m["y"]), _cor_conj())
	_atacar(m)
	if _arma_dupla() and m["hp"] > 0 and m["morto"] == 0:
		_atacar(m)

func _conj() -> bool:
	return Data.CONJURADORES.has(P["cls"])

func _cor_conj() -> Color:
	if P["cls"] == "Mago":
		return Color(Data.ESCOLAS[P.get("escola", "fogo")]["cor"])
	if P["cls"] == "Bruxo":
		return Color("#7dff9a")
	return Color("#ff9a3a")

# magia do botão principal (Mago: da escola; Bruxo: Toque Sombrio; Feiticeiro: a 1ª escolhida)
func _basico() -> String:
	match P["cls"]:
		"Mago": return String(Data.ESCOLAS[P.get("escola", "fogo")]["basico"])
		"Bruxo": return "n_toque"
		"Feiticeiro": return String(P["fei"][0]) if P.get("fei", []).size() > 0 else ""
	return ""

func _dados_extra() -> int:
	if P["cls"] == "Feiticeiro":
		return floori(int(P["nivel"]) / 3.0)
	if P["cls"] == "Bruxo":
		return floori(int(P["nivel"]) / 5.0)
	return 0

func _skill_equip(slot: String) -> String:
	var k: String = P["eq"][slot]
	if k == "":
		return ""
	if slot == "arma" and k.begins_with("g|"):
		return String(Data.OBJ[k].get("skill", ""))
	if not (P["cls"] in ["Guerreiro", "Ladino"]):
		return ""
	return String(Data.OBJ[k].get("skill", ""))

# skill da arma empunhada (V): grau estilo Metin2 + combo estilo Cabal
func _usar_skill_arma() -> void:
	var sk := _skill_equip("arma")
	if sk == "":
		_log("Esta arma não tem skill. Armas que caem dos monstros têm skill própria.", "#999999")
		return
	var o: Dictionary = Data.OBJ[P["eq"][("arma")]]
	var g := int(o.get("grau", 1))
	skill_mult = Data.mult_grau(g) * (1.0 + 0.06 * float(combo))
	_usar_hab(sk, true)
	skill_mult = 1.0
	if float(P["cds"].get(sk, 0.0)) > 0.0:
		_combo_up(2)

func _combo_up(n := 1) -> void:
	combo = mini(combo + n, 10)
	combo_t = 4.0
	if combo >= 3:
		_flutuar(Vector2(P["x"], P["y"] - 56), "Combo x%d" % combo, "#ffd166")

func _arma_dupla() -> bool:
	var k: String = P["eq"]["arma"]
	return k != "" and bool(Data.OBJ[k].get("dupla", false)) and (P["cls"] in ["Guerreiro", "Ladino"])

func _usar_f() -> void:
	if parado or P["cdF"] > 0 or P["pv"] <= 0:
		return
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var ska := _skill_equip("arma")
	if ska != "" and (P["cls"] in ["Guerreiro", "Ladino"]):
		_usar_skill_arma()
		return
	if P["cls"] == "Clérigo" and P["eq"]["arma"] == "":
		_log("Equipe uma arma: o Clérigo canaliza a fé através dela.", "#e74c3c")
		return
	if int(c["slot"]) > 0 and int(P["slots"]) < int(c["slot"]) and not _conj():
		_log("Sem espaços de magia! Descanse na fogueira ou use a Poção de Energia (4).", "#e74c3c")
		return
	if P["cls"] == "Clérigo":
		P["slots"] -= 1
		P["cdF"] = c["cd"]
		var h := Data.dados(1, 8) + Data.modv(int(P["a"]["sab"]))
		P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + h)
		_flutuar(Vector2(P["x"], P["y"] - 20), "+%d" % h, "#2ecc71")
		_log("✨ Palavra de Cura: +%d PV" % h, "#2ecc71")
		return
	if _conj():
		var bs := _basico()
		if bs != "":
			_usar_hab(bs, true)
		return
	var m = _perto_mira(float(c["alc"]) + 0.4)
	if m == null:
		return
	P["cdF"] = c["cd"]
	P["face"] = 1 if m["x"] > P["x"] else -1
	_atacar(m, "poder" if P["cls"] == "Guerreiro" else "furtivo")

func _usar_slot(i: int) -> void:
	if parado or P["pv"] <= 0:
		return
	if inv:
		var hv := inv_em(get_viewport().get_mouse_position())
		if hv.has("k") and not hv.has("slot") and not bool(hv.get("bau", true)) and Data.OBJ[hv["k"]]["t"] == "consumo":
			P["barra"][i] = hv["k"]
			_log("Colocou %s no atalho %d." % [_nome_slot(hv["k"]), (i + 1) % 10], "#f1c40f")
		return
	if bolsa:
		var it := _bolsa_item_em(get_viewport().get_mouse_position())
		if it != "":
			P["barra"][i] = it
			_log("Colocou %s no atalho %d." % [_nome_slot(it), (i + 1) % 10], "#f1c40f")
		return
	var b: Array = P["barra"]
	var e: String = b[i]
	if e == "hab":
		_usar_f()
	elif e == "sk:corpo":
		var skc := _skill_equip("corpo")
		if skc == "":
			_log("Sem skill no equipamento.", "#999999")
		else:
			_usar_hab(skc, true)
	elif e.begins_with("hab:"):
		_usar_hab(e.substr(4))
	elif e != "":
		_pocao(e)

# ===================== BOLSA, EQUIPAMENTO, CRIAÇÃO E BAÚ =====================
func _inv_inicial() -> Dictionary:
	var d := {}
	for k in Data.OBJ:
		d[k] = 0
	d["pocao"] = 2
	d["energia"] = 1
	return d

func _red() -> float:
	var mo: String = P["eq"]["mochila"]
	return float(Data.OBJ[mo]["red"]) if mo != "" else 0.0

func carga() -> float:
	var s := 0.0
	for k in Data.OBJ:
		s += float(P["inv"][k]) * float(Data.OBJ[k]["p"])
	return s * (1.0 - _red())

func capacidade() -> float:
	var mo: String = P["eq"]["mochila"]
	var extra := float(Data.OBJ[mo]["cap"]) if mo != "" else 0.0
	return maxf(10.0, 20.0 + 3.0 * float(Data.modv(int(P["a"]["for"]))) + 1.5 * float(maxi(0, int(P["a"]["res"]) - 10)) + extra)

func _cabe(k: String, q: int) -> bool:
	return carga() + float(Data.OBJ[k]["p"]) * float(q) * (1.0 - _red()) <= capacidade() + 0.001

func _dar(k: String, q := 1) -> bool:
	if not _cabe(k, q):
		return false
	P["inv"][k] = int(P["inv"].get(k, 0)) + q
	_mis_evento("item", k, q)
	return true

func _eq_soma(campo: String) -> float:
	var t := 0.0
	for sl in P["eq"]:
		var k: String = P["eq"][sl]
		if k != "" and Data.OBJ.has(k):
			t += float(Data.OBJ[k].get(campo, 0))
	return t

func _bonus_dano() -> int:
	return int(_eq_soma("dano"))

func _bonus_ca() -> int:
	return int(_eq_soma("ca"))

func _bonus_vel() -> float:
	return _eq_soma("vel")

func _slot_de(k: String) -> String:
	var t: String = Data.OBJ[k]["t"]
	if t == "arma":
		return "arma"
	if t == "armadura":
		return "corpo"
	if t == "mochila":
		return "mochila"
	return {"elmo": "capacete", "luvas": "luvas", "botas": "botas", "escudo": "escudo", "amuleto": "amuleto", "anel": "anel", "ombreira": "ombreira", "grevas": "grevas"}.get(t, "")

func _equipar(k: String) -> void:
	var s := _slot_de(k)
	if s == "" or int(P["inv"][k]) <= 0:
		return
	if int(Data.OBJ[k].get("nv", 0)) > int(P["nivel"]):
		_log("Precisa de nível %d para equipar." % int(Data.OBJ[k]["nv"]), "#e74c3c")
		return
	if s == "arma":
		var tipo := String(Data.OBJ[k].get("tipo", "lamina"))
		if _conj() and tipo != "cajado":
			_log("Conjuradores só empunham cajados.", "#e74c3c")
			return
		if not _conj() and tipo == "cajado":
			_log("Cajados são só para Magos, Bruxos e Feiticeiros.", "#e74c3c")
			return
	P["inv"][k] -= 1
	var antigo: String = P["eq"][s]
	if antigo != "":
		_pv_eq(antigo, -1)
	P["eq"][s] = k
	_pv_eq(k, 1)
	if antigo != "":
		P["inv"][antigo] += 1
	_log("Equipou %s." % Data.OBJ[k]["n"], "#f1c40f")
	if s == "corpo" and _skill_equip("corpo") != "":
		if not P["barra"].has("sk:corpo"):
			for bi in P["barra"].size():
				if P["barra"][bi] == "":
					P["barra"][bi] = "sk:corpo"
					_log("Skill do equipamento no atalho %d." % ((bi + 1) % 10), "#ffd166")
					break

# bônus de PV de equipamento entra/sai do PV máximo
func _pv_eq(k: String, sinal: int) -> void:
	var b := int(Data.OBJ[k].get("pv", 0))
	if b == 0:
		return
	P["pvmax"] = maxi(1, int(P["pvmax"]) + b * sinal)
	if sinal > 0:
		P["pv"] = int(P["pv"]) + b
	P["pv"] = clampi(int(P["pv"]), 1, int(P["pvmax"]))

func _desequipar(s: String) -> void:
	var k: String = P["eq"][s]
	if k == "":
		return
	P["eq"][s] = ""
	_pv_eq(k, -1)
	P["inv"][k] += 1
	_log("Guardou %s na bolsa." % Data.OBJ[k]["n"], "#dddddd")

func _pode_criar(r: Dictionary) -> bool:
	for k in r["i"]:
		if int(P["inv"][k]) < int(r["i"][k]):
			return false
	return true

func _criar(i: int) -> void:
	var r: Dictionary = Data.RECEITAS[i]
	if not seguro():
		_log("Para criar, fique na vila ou dentro de um acampamento.", "#e74c3c")
		return
	if not _pode_criar(r):
		_log("Faltam materiais.", "#e74c3c")
		return
	var antes := carga()
	for k in r["i"]:
		P["inv"][k] -= int(r["i"][k])
	P["inv"][r["r"]] += 1
	var per_c := "medicina" if r["r"] in ["pocao", "grande"] else ("arcanismo" if r["r"] == "energia" else "")
	if per_c != "" and _teste(per_c, 12)["ok"]:
		P["inv"][r["r"]] += 1
	if carga() > capacidade() and carga() > antes:
		P["inv"][r["r"]] = max(0, int(P["inv"][r["r"]]) - (2 if per_c != "" and P["inv"][r["r"]] > 1 else 1))
		for k in r["i"]:
			P["inv"][k] += int(r["i"][k])
		_log("Sem espaço na bolsa para o item criado.", "#e74c3c")
		return
	_log("Criou %s." % Data.OBJ[r["r"]]["n"], "#7bed9f")
	_mis_evento("criar", str(r["r"]))

func bau_perto() -> bool:
	return Vector2(P["x"], P["y"]).distance_to(bau_pos) < T * 2.4

func _bau_mover(k: String, para_bau: bool, tudo: bool) -> void:
	if not bau_perto():
		_log("Chegue perto do baú da vila.", "#f1c40f")
		return
	var n := 1
	if para_bau:
		var tem: int = int(P["inv"][k])
		if tem <= 0:
			return
		if tudo:
			n = tem
		P["inv"][k] -= n
		bau[k] = int(bau.get(k, 0)) + n
	else:
		var no_bau: int = int(bau.get(k, 0))
		if no_bau <= 0:
			return
		if tudo:
			n = no_bau
		while n > 0 and not _cabe(k, n):
			n -= 1
		if n <= 0:
			_log("Bolsa cheia.", "#e74c3c")
			return
		bau[k] = no_bau - n
		P["inv"][k] += n

func _desc(k: String) -> String:
	var o: Dictionary = Data.OBJ[k]
	var t: String = o["t"]
	if t == "consumo":
		return "%s · %.1f kg" % [o["d"], float(o["p"])]
	var rr := ("[%s] " % Data.RAR_NOME[int(o.get("rar", 0))]) if o.has("rar") else ""
	if t == "arma":
		var ex := ""
		if o.has("skill"):
			ex += " · skill: %s" % Data.HAB[o["skill"]]["n"]
		if o.get("dupla", false):
			ex += " · ataque duplo"
		if o.has("slots"):
			ex += " · +%d espaço(s) de magia" % int(o["slots"])
		if o.has("nv"):
			ex += " · Nv.%d · skill grau %s (+%d%% dano)" % [int(o["nv"]), Data.GRAU_NOME[int(o["grau"]) - 1], int(round((Data.mult_grau(int(o["grau"])) - 1.0) * 100.0))]
			if o.has("vel"):
				ex += " · +%d%% vel." % int(float(o["vel"]) * 100.0)
			if o.has("pv"):
				ex += " · +%d PV" % int(o["pv"])
			ex += " · tecla V"
		return "%s+%d dano%s · %s · %.1f kg" % [rr, int(o["dano"]), ex, "cajado" if o.get("tipo", "") == "cajado" else "arma", float(o["p"])]
	if t == "armadura":
		return "%s+%d CA%s · %.1f kg" % [rr, int(o["ca"]), (" · skill: %s" % Data.HAB[o["skill"]]["n"]) if o.has("skill") else "", float(o["p"])]
	if t in ["elmo", "luvas", "botas", "escudo", "amuleto", "anel", "ombreira", "grevas"]:
		var ex2 := ""
		if o.has("ca"):
			ex2 += " +%d CA" % int(o["ca"])
		if o.has("dano"):
			ex2 += " +%d dano" % int(o["dano"])
		if o.has("pv"):
			ex2 += " +%d PV" % int(o["pv"])
		if o.has("vel"):
			ex2 += " +%d%% velocidade" % int(float(o["vel"]) * 100.0)
		return "%s%s · %.1f kg" % [rr, ex2.strip_edges(), float(o["p"])]
	if t == "grimorio":
		return "%sMago: aprende %s (nv %d) · clique para ler" % [rr, Data.HAB[o["magia"]]["n"], int(Data.HAB[o["magia"]]["nv"])]
	if t == "ferramenta":
		return "%s: coleta %d%% mais rápida%s · %.1f kg" % [String(o["ferr"]).capitalize(), int((1.0 - float(o["mult"])) * 100.0), (", +%d por coleta" % int(o["bonus"])) if int(o["bonus"]) > 0 else "", float(o["p"])]
	if t == "mochila":
		return "+%d capacidade, -%d%% peso · %.1f kg" % [int(o["cap"]), int(float(o["red"]) * 100.0), float(o["p"])]
	return "Material · %.1f kg" % float(o["p"])

# ================= Inventário (I): equipamento + itens; baú em janela separada =================
const CEL := 46.0
const CEL_G := 4.0
const INV_COLS := 6

func inv_rect() -> Rect2:
	var tam := get_viewport().get_visible_rect().size
	var h := minf(640.0, tam.y - 110.0)
	return Rect2(tam.x - 392.0, 50.0, 372.0, maxf(420.0, h))

func bau_rect() -> Rect2:
	var r := inv_rect()
	return Rect2(r.position.x - 340.0, r.position.y, 330.0, minf(r.size.y, 420.0))

# posição (centro relativo) dos espaços do boneco, em células de 58 px
func inv_slot_rect(slot: String) -> Rect2:
	var r := inv_rect()
	var cx := r.position.x + r.size.x * 0.5
	var y0 := r.position.y + 52.0
	var pos := {
		"capacete": Vector2(0, 0), "amuleto": Vector2(-1.15, 0.0), "anel": Vector2(1.15, 0.0),
		"arma": Vector2(-1.15, 1.15), "corpo": Vector2(0, 1.15), "escudo": Vector2(1.15, 1.15),
		"luvas": Vector2(-1.15, 2.3), "ombreira": Vector2(0, 2.3), "mochila": Vector2(1.15, 2.3),
		"grevas": Vector2(-0.575, 3.45), "botas": Vector2(0.575, 3.45)}
	var p: Vector2 = pos[slot]
	var w := 54.0
	var h := 54.0
	return Rect2(cx + p.x * 62.0 - w * 0.5, y0 + p.y * 62.0, w, h)

func inv_itens() -> Array:
	var out: Array = []
	for k in Data.OBJ:
		if int(P["inv"][k]) > 0:
			out.append(k)
	return out

func bau_itens() -> Array:
	var out: Array = []
	for k in Data.OBJ:
		if int(bau.get(k, 0)) > 0:
			out.append(k)
	return out

func inv_grade_y() -> float:
	return inv_rect().position.y + 52.0 + 62.0 * 4.0 + 62.0

func inv_celula(i: int) -> Rect2:
	var r := inv_rect()
	var col := i % INV_COLS
	var lin := i / INV_COLS
	var x0 := r.position.x + (r.size.x - (CEL + CEL_G) * INV_COLS + CEL_G) * 0.5
	return Rect2(x0 + col * (CEL + CEL_G), inv_grade_y() + lin * (CEL + CEL_G), CEL, CEL)

# abas de página (I, II, III, IV) como no Metin2/Cabal
func inv_pag_rect(i: int) -> Rect2:
	var c := inv_celula(0)
	return Rect2(c.position.x + i * 44.0, inv_grade_y() - 24.0, 40.0, 20.0)

func inv_paginas() -> int:
	return 4

func inv_linhas_vis() -> int:
	return maxi(1, int((inv_rect().end.y - inv_grade_y() - 34.0) / (CEL + CEL_G)))

func bau_celula(i: int) -> Rect2:
	var r := bau_rect()
	var col := i % INV_COLS
	var lin := i / INV_COLS
	var x0 := r.position.x + (r.size.x - (CEL + CEL_G) * INV_COLS + CEL_G) * 0.5
	return Rect2(x0 + col * (CEL + CEL_G), r.position.y + 60.0 + lin * (CEL + CEL_G), CEL, CEL)

func bau_linhas_vis() -> int:
	return maxi(1, int((bau_rect().size.y - 100.0) / (CEL + CEL_G)))

# item de grade sob o mouse: {"k": chave, "bau": bool}; slot do boneco: {"slot": nome}
func inv_em(pos: Vector2) -> Dictionary:
	if inv:
		for sl in SLOTS_EQ:
			if inv_slot_rect(sl).has_point(pos):
				return {"slot": sl, "k": P["eq"][sl]}
		for pi in 4:
			if inv_pag_rect(pi).has_point(pos):
				return {"pag": pi}
		var its := inv_itens()
		for i in inv_linhas_vis() * INV_COLS:
			var idx := inv_rol * inv_linhas_vis() * INV_COLS + i
			if idx >= its.size():
				break
			if inv_celula(i).has_point(pos):
				return {"k": its[idx], "bau": false}
	if bau_aberto:
		var bi := bau_itens()
		for i in bau_linhas_vis() * INV_COLS:
			var idx2 := bau_rol * INV_COLS + i
			if idx2 >= bi.size():
				break
			if bau_celula(i).has_point(pos):
				return {"k": bi[idx2], "bau": true}
	return {}

func ui_sobre(pos: Vector2) -> bool:
	return (bolsa and bolsa_rect().has_point(pos)) or (inv and inv_rect().has_point(pos)) or (bau_aberto and bau_rect().has_point(pos))

func _inv_clique(pos: Vector2, btn: int, shift: bool) -> void:
	var h := inv_em(pos)
	if h.is_empty():
		return
	if h.has("pag"):
		inv_rol = int(h["pag"])
		return
	if h.has("slot"):
		if String(h["k"]) != "":
			_desequipar(String(h["slot"]))
		return
	var k: String = h["k"]
	if h["bau"]:
		_bau_mover(k, false, shift)
		return
	if bau_aberto:
		_bau_mover(k, true, shift)
		return
	var t: String = Data.OBJ[k]["t"]
	if t == "consumo":
		_pocao(k)
	elif t == "grimorio":
		_ler_grimorio(k)
	elif _slot_de(k) != "":
		_equipar(k)

func _abrir_bau() -> void:
	bau_aberto = true
	inv = true
	bau_rol = 0

func bolsa_rect() -> Rect2:
	var tam := get_viewport().get_visible_rect().size
	return Rect2(tam.x - 420.0, 60.0, 400.0, maxf(260.0, tam.y - 180.0))

func aba_rect(i: int) -> Rect2:
	var r := bolsa_rect()
	var w := (r.size.x - 24.0) / float(ABAS.size())
	return Rect2(r.position.x + 12.0 + w * i, r.position.y + 62.0, w - 4.0, 26.0)

func bolsa_visiveis() -> int:
	return maxi(1, int((bolsa_rect().size.y - 140.0) / 40.0))

func bolsa_linha(i: int) -> Rect2:
	var r := bolsa_rect()
	return Rect2(r.position.x + 12.0, r.position.y + 96.0 + 40.0 * i, r.size.x - 24.0, 36.0)

func bolsa_linhas() -> Array:
	var out: Array = []
	if aba == 0:
		for k in Data.OBJ:
			var q: int = int(P["inv"][k])
			if q > 0:
				out.append({"k": k, "id": k, "t": Data.OBJ[k]["n"], "s": _desc(k), "r": "×%d" % q, "ok": true, "cor": Data.RAR_COR[int(Data.OBJ[k].get("rar", 0))] if Data.OBJ[k].has("rar") else ""})
	elif aba == 4:
		out = _linhas_skills()
	elif aba == 5:
		out = _linhas_ficha()
	elif aba == 1:
		var nomes := {"arma": "Arma", "corpo": "Armadura", "mochila": "Mochila"}
		for s in ["arma", "corpo", "mochila"]:
			var k: String = P["eq"][s]
			var titulo: String = "%s: —" % nomes[s]
			var sub := "vazio — equipe pela aba Bolsa"
			if k != "":
				titulo = "%s: %s" % [nomes[s], Data.OBJ[k]["n"]]
				sub = _desc(k) + " · clique para guardar"
			out.append({"k": s, "id": k, "t": titulo, "s": sub, "r": "", "ok": k != "", "cor": Data.RAR_COR[int(Data.OBJ[k].get("rar", 0))] if k != "" and Data.OBJ[k].has("rar") else ""})
	elif aba == 2:
		for i in Data.RECEITAS.size():
			var r: Dictionary = Data.RECEITAS[i]
			var sm := ""
			for k in r["i"]:
				sm += "%s %d/%d   " % [Data.OBJ[k]["n"], mini(int(P["inv"][k]), int(r["i"][k])), int(r["i"][k])]
			out.append({"k": str(i), "id": r["r"], "t": Data.OBJ[r["r"]]["n"], "s": sm, "r": "Criar", "ok": _pode_criar(r)})
	else:
		for k in Data.OBJ:
			var a: int = int(P["inv"][k])
			var b: int = int(bau.get(k, 0))
			if a > 0 or b > 0:
				out.append({"k": k, "id": k, "t": Data.OBJ[k]["n"], "s": "Bolsa ×%d  ·  Baú ×%d" % [a, b], "r": "", "ok": true})
	return out

# Consumível sob o mouse na aba Bolsa (para pôr no atalho 1–9/0).
func _bolsa_item_em(pos: Vector2) -> String:
	if aba != 0 and aba != 4:
		return ""
	var ls := bolsa_linhas()
	for i in bolsa_visiveis():
		var idx := bscroll + i
		if idx >= ls.size():
			break
		if bolsa_linha(i).has_point(pos):
			var k: String = ls[idx]["k"]
			if aba == 4:
				if (k.begins_with("hab") or k == "sk:corpo") and ls[idx]["ok"]:
					return k
				return ""
			if Data.OBJ[k]["t"] == "consumo":
				return k
	return ""

func _bolsa_clique(pos: Vector2, btn: int, shift: bool) -> void:
	for i in ABAS.size():
		if aba_rect(i).has_point(pos):
			aba = ABA_COD[i]
			bscroll = 0
			return
	var ls := bolsa_linhas()
	for i in bolsa_visiveis():
		var idx := bscroll + i
		if idx >= ls.size():
			break
		if not bolsa_linha(i).has_point(pos):
			continue
		var l: Dictionary = ls[idx]
		if aba == 0:
			var t: String = Data.OBJ[l["k"]]["t"]
			if t == "consumo":
				_pocao(l["k"])
			elif t == "grimorio":
				_ler_grimorio(l["k"])
			elif _slot_de(l["k"]) != "":
				_equipar(l["k"])
		elif aba == 1:
			_desequipar(l["k"])
		elif aba == 2:
			_criar(int(l["k"]))
		elif aba == 5:
			if String(l["k"]).begins_with("atr:"):
				_gastar_ponto(String(l["k"]).substr(4))
		elif aba == 4:
			if String(l["k"]).begins_with("hab:"):
				_usar_hab(String(l["k"]).substr(4))
			elif l["k"] == "hab":
				_usar_f()
			elif l["k"] == "sk:corpo" and l["ok"]:
				_usar_slot_corpo()
		else:
			_bau_mover(l["k"], btn == MOUSE_BUTTON_LEFT, shift)
		return

func _ler_grimorio(k: String) -> void:
	if int(P["inv"][k]) <= 0:
		return
	if P["cls"] != "Mago":
		_log("Só Magos conseguem decifrar grimórios.", "#e74c3c")
		return
	var mg: String = Data.OBJ[k]["magia"]
	if P["gri"].has(mg):
		_log("Você já conhece %s." % Data.HAB[mg]["n"], "#999999")
		return
	P["inv"][k] -= 1
	P["gri"].append(mg)
	_log("📖 Aprendeu %s! (disponível no nível %d)" % [Data.HAB[mg]["n"], int(Data.HAB[mg]["nv"])], "#c9a0ff")
	_hab_auto(int(P["nivel"]) >= int(Data.HAB[mg]["nv"]))

func _pocao(chave: String) -> void:
	if parado or P["pv"] <= 0:
		return
	if int(P["inv"][chave]) <= 0:
		_log("Você não tem %s." % Data.OBJ[chave]["n"], "#e74c3c")
		return
	if chave == "acampamento":
		_montar_acampamento()
		return
	P["inv"][chave] -= 1
	if chave == "energia":
		P["slots"] = _slots_max()
		som.tocar("pocao")
		_log("🧪 Espaços de magia restaurados.", "#74b9ff")
		return
	var h: int = Data.dados(2, 4) + 2
	if chave == "grande":
		h = Data.dados(4, 4) + 4
	elif chave == "carne_assada":
		h = Data.dados(2, 6) + 2
	som.tocar("pocao")
	P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + h)
	_flutuar(Vector2(P["x"], P["y"] - 20), "+%d" % h, "#2ecc71")
	_log("🧪 %s: +%d PV" % [Data.OBJ[chave]["n"], h], "#2ecc71")

# ===================== FICHA / ATRIBUTOS =====================
func _linhas_ficha() -> Array:
	var out: Array = []
	var pts := int(P.get("pts", 0))
	out.append({"k": "ficha:cab", "id": "", "t": "Pontos de atributo: %d" % pts, "s": "Nível %d · %s · clique num atributo para gastar 1 ponto (1 por nível)" % [P["nivel"], P["cls"]], "r": "", "ok": pts > 0})
	for ak in Data.ATR_ORDEM:
		var v := int(P["a"][ak])
		out.append({"k": "atr:" + String(ak), "id": "", "t": "%s   %d" % [Data.ATR_NOME[ak], v], "s": Data.ATR_DESC[ak], "r": "+" if pts > 0 else "mod %+d" % Data.modv(v), "ok": pts > 0})
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var der := [
		["PV", "%d / %d" % [P["pv"], P["pvmax"]]],
		["Espaços de magia", "%d / %d" % [P["slots"], _slots_max()]],
		["Classe de Armadura", str(_ca())],
		["Bônus de proficiência", "+%d" % _prof()],
		["Carga", "%.1f / %.1f kg" % [carga(), capacidade()]],
		["Acerto de ataque", "%+d" % (_prof() + Data.modv(int(P["a"][c["mira"]])))],
	]
	for dv in der:
		out.append({"k": "der", "id": "", "t": dv[0], "s": "", "r": dv[1], "ok": true})
	return out

func _gastar_ponto(ak: String) -> void:
	if int(P.get("pts", 0)) <= 0 or not P["a"].has(ak) or int(P["a"][ak]) >= 40:
		return
	P["pts"] -= 1
	P["a"][ak] += 1
	if ak == "con":
		var g := floori(int(Data.CLASSES[P["cls"]]["pv"]) / 2.0) + 1 + (1 if int(P["a"]["con"]) % 2 == 0 else 0)
		P["pvmax"] += g
		P["pv"] += g
	elif ak == "men":
		P["slots"] = mini(_slots_max(), int(P["slots"]) + (1 if int(P["a"]["men"]) % 2 == 0 else 0))
	som.tocar("nivel", -6.0)
	_log("%s agora é %d. Pontos restantes: %d" % [Data.ATR_NOME[ak], P["a"][ak], P["pts"]], "#ffd166")

# ===================== HABILIDADES DE CLASSE E PERÍCIAS =====================
func _usar_slot_corpo() -> void:
	var skc := _skill_equip("corpo")
	if skc != "":
		_usar_hab(skc, true)

func _nome_slot(k: String) -> String:
	if k == "sk:corpo":
		var sc := _skill_equip("corpo")
		return String(Data.HAB[sc]["n"]) if sc != "" else "Skill do equipamento"
	if k == "hab":
		var sa := _skill_equip("arma")
		if sa != "":
			return String(Data.HAB[sa]["n"])
		if _conj() and _basico() != "":
			return String(Data.HAB[_basico()]["n"])
		return String(Data.CLASSES[P["cls"]]["f"]).split(" (")[0]
	if k.begins_with("hab:"):
		return String(Data.HAB[k.substr(4)]["n"])
	return String(Data.OBJ[k]["n"])

func _habs_da_classe() -> Array:
	var r: Array = []
	var bs := _basico()
	for id in Data.HAB:
		var H: Dictionary = Data.HAB[id]
		if H["cls"] != P["cls"] or H.get("basico", false) or id == bs:
			continue
		if H.has("esc") and H["esc"] != "todas" and H["esc"] != P.get("escola", ""):
			continue
		if H.get("fei", false) and not P.get("fei", []).has(id):
			continue
		r.append(id)
	r.sort_custom(func(a, b): return int(Data.HAB[a]["nv"]) < int(Data.HAB[b]["nv"]))
	return r

# põe habilidades novas em espaços vazios da barra
func _hab_auto(avisar := false) -> void:
	var b: Array = P["barra"]
	for bi in b.size():
		var eb: String = b[bi]
		if eb.begins_with("hab:"):
			var hh: Dictionary = Data.HAB.get(eb.substr(4), {})
			if hh.is_empty() or not _habs_da_classe().has(eb.substr(4)) or (hh.get("gri", false) and not P["gri"].has(eb.substr(4))):
				b[bi] = ""
	for id in _habs_da_classe():
		var H: Dictionary = Data.HAB[id]
		if int(H["nv"]) > int(P["nivel"]) or H.get("passiva", false):
			continue
		if H.get("gri", false) and not P["gri"].has(id):
			continue
		var chave := "hab:" + String(id)
		if b.has(chave):
			continue
		for i in b.size():
			if b[i] == "":
				b[i] = chave
				if avisar:
					_log("✨ Nova habilidade: %s (atalho %d). %s" % [H["n"], (i + 1) % 10, H["d"]], "#ffd166")
				break
		if avisar and not b.has(chave):
			_log("✨ Nova habilidade: %s (aperte B > Skills para pôr na barra)." % H["n"], "#ffd166")
	if avisar:
		for id in _habs_da_classe():
			var H2: Dictionary = Data.HAB[id]
			if H2.get("passiva", false) and int(H2["nv"]) == int(P["nivel"]):
				_log("✨ Habilidade passiva: %s. %s" % [H2["n"], H2["d"]], "#ffd166")

func _linhas_skills() -> Array:
	var out: Array = []
	var c: Dictionary = Data.CLASSES[P["cls"]]
	var marcial: bool = P["cls"] in ["Guerreiro", "Ladino"]
	var sa := _skill_equip("arma")
	if sa != "":
		out.append({"k": "hab", "id": "hab", "t": "%s (arma)" % Data.HAB[sa]["n"], "s": "%s · recarga %ds" % [Data.HAB[sa]["d"], int(Data.HAB[sa]["cd"])], "r": "ok", "ok": true, "cor": Data.RAR_COR[int(Data.OBJ[P["eq"]["arma"]].get("rar", 0))]})
	elif _conj() and _basico() != "":
		var hb: Dictionary = Data.HAB[_basico()]
		out.append({"k": "hab", "id": "hab", "t": "%s (principal)" % hb["n"], "s": "%s · 1 espaço · recarga %.1fs" % [hb["d"], float(hb["cd"])], "r": "ok", "ok": true, "cor": hb.get("cor", "")})
	else:
		out.append({"k": "hab", "id": "hab", "t": String(c["f"]).split(" (")[0] + (" (básica)" if marcial else " (classe)"), "s": String(c["f"]) + (" · equipe uma arma rara para ganhar uma skill própria" if marcial else ""), "r": "ok", "ok": true})
	if marcial:
		var sc := _skill_equip("corpo")
		if sc != "":
			out.append({"k": "sk:corpo", "id": "hab", "t": "%s (equipamento)" % Data.HAB[sc]["n"], "s": "%s · recarga %ds" % [Data.HAB[sc]["d"], int(Data.HAB[sc]["cd"])], "r": "ok", "ok": true, "cor": Data.RAR_COR[int(Data.OBJ[P["eq"]["corpo"]].get("rar", 0))]})
		else:
			out.append({"k": "sk:corpo", "id": "", "t": "Skill do equipamento", "s": "Armaduras raras (Manto Sombrio, Cota Vital, Armadura do Dragão) dão skills", "r": "—", "ok": false})
	for id in _habs_da_classe():
		var H: Dictionary = Data.HAB[id]
		var nivel_ok: bool = int(P["nivel"]) >= int(H["nv"])
		var sabe: bool = (not H.get("gri", false)) or P["gri"].has(id)
		var ok: bool = nivel_ok and sabe
		var custo := ""
		if int(H["slots"]) > 0:
			custo = " · %d espaço%s" % [H["slots"], "s" if int(H["slots"]) > 1 else ""]
		var r := "ok"
		if not sabe:
			r = "grimório"
		elif not nivel_ok:
			r = "Nv %d" % int(H["nv"])
		out.append({"k": "hab:" + String(id), "id": "hab", "t": H["n"], "s": "%s%s · recarga %ds" % [H["d"], custo, int(H["cd"])], "r": r, "ok": ok})
	out.append({"k": "per:cab", "id": "", "t": "— Perícias (d20 + atributo + proficiência) —", "s": "● = proficiente · bônus de proficiência +%d" % _prof(), "r": "", "ok": true})
	for pid in Data.PERICIAS:
		var Pe: Array = Data.PERICIAS[pid]
		var b := _pericia_bonus(pid)
		out.append({"k": "per:" + String(pid), "id": "", "t": "%s (%s)%s" % [Pe[0], String(Pe[1]).to_upper(), " ●" if _proficiente(pid) else ""], "s": Pe[2], "r": "%+d" % b, "ok": true})
	return out

func _proficiente(pid: String) -> bool:
	return Data.CLASSE_PER[P["cls"]].has(pid)

func _pericia_bonus(pid: String) -> int:
	return Data.modv(int(P["a"][Data.PERICIAS[pid][1]])) + (_prof() if _proficiente(pid) else 0)

# teste de perícia: d20 + bônus contra a CD. Devolve {ok, dado, tot}
func _teste(pid: String, cd: int, anunciar := true) -> Dictionary:
	var dado := randi_range(1, 20)
	var tot := dado + _pericia_bonus(pid)
	var ok := dado == 20 or (dado != 1 and tot >= cd)
	if anunciar:
		_log("🎲 %s: %d%+d=%d vs CD %d — %s" % [Data.PERICIAS[pid][0], dado, _pericia_bonus(pid), tot, cd, "sucesso" if ok else "falha"], "#9ad8ff" if ok else "#999999")
	return {"ok": ok, "dado": dado, "tot": tot}

func _alvo_perto(raio: float):
	var m = _perto_mira(raio)
	if m != null:
		return m
	var melhor = null
	var bd := raio * T
	for o in mons:
		if o["morto"] != 0:
			continue
		var d := Vector2(o["x"] - P["x"], o["y"] - P["y"]).length()
		if d < bd:
			bd = d
			melhor = o
	return melhor

func _aoe(centro: Vector2, raio: float, n: int, faces: int, extra := 0, atordoa := 0.0) -> int:
	var hit := 0
	for o in mons:
		if o["morto"] != 0 or Vector2(o["x"] - centro.x, o["y"] - centro.y).length() > T * raio:
			continue
		_ferir(o, maxi(1, Data.dados(n, faces) + extra))
		if atordoa > 0.0:
			o["cd"] = atordoa
		hit += 1
	return hit

# aplica empurrão, veneno e enfraquecimento aos monstros vivos num raio
func _efeitos_area(centro: Vector2, raio: float, H: Dictionary, origem: Vector2) -> void:
	for o in mons:
		if o["morto"] != 0 or Vector2(o["x"] - centro.x, o["y"] - centro.y).length() > T * raio:
			continue
		if H.get("dot", null) != null:
			o["dot_t"] = float(H["dot"][1])
			o["dot_d"] = int(H["dot"][0]) + floori(int(P["nivel"]) / 3.0)
			o["dot_acc"] = 0.0
		if H.get("fraco", false):
			o["fraco"] = 12.0
		if H.get("empurra", false):
			var dv := Vector2(o["x"] - origem.x, o["y"] - origem.y)
			if dv.length() > 1.0:
				var np := Vector2(o["x"], o["y"]) + dv.normalized() * T * 2.0
				if _livre(np.x, np.y):
					o["x"] = np.x
					o["y"] = np.y

func _cast_generico(id: String, H: Dictionary) -> bool:
	var pos := Vector2(P["x"], P["y"])
	var cor := Color(String(H.get("cor", "#ffffff")))
	var est: String = "int" if P["cls"] == "Mago" else "car"
	var n := int(H["dados"][0]) + (_dados_extra() if int(H["dados"][0]) > 0 else 0)
	var fc := int(H["dados"][1])
	var mod := Data.modv(int(P["a"][est]))
	var raio := float(H.get("raio", 0.0))
	var stun := float(H.get("stun", 0.0))
	var tipo: String = H["tipo"]
	var alc := float(H.get("alc", 7.0))
	var total := 0
	if tipo == "buff":
		P["escudo"] = float(H.get("dur", 8.0))
		_log("🛡 %s: +5 de CA por %d s." % [H["n"], int(P["escudo"])], "#74b9ff")
		return true
	if tipo == "cura":
		var cu0 := Data.dados(n, fc) + mod
		P["pv"] = mini(int(P["pvmax"]), int(P["pv"]) + cu0)
		_flutuar(pos + Vector2(0, -20), "+%d" % cu0, "#2ecc71")
		_sangue(pos, 30, cor)
		_log("🌿 %s: +%d PV" % [H["n"], cu0], "#7bed9f")
		return true
	if tipo == "invoca":
		_invocar(int(H.get("qtd", 1)))
		_sangue(pos, 40, cor)
		_log("💀 %s!" % H["n"], "#9be0b0")
		return true
	var alvo_pos := pos
	if tipo == "self":
		P["atq_t"] = 0.4
		_sangue(pos, 40, cor)
		if n > 0:
			total = _aoe(pos, raio, n, fc, mod, stun)
		_efeitos_area(pos, raio, H, pos)
	else:
		var al = _alvo_perto(alc)
		if al == null:
			return false
		var ap := Vector2(al["x"], al["y"])
		alvo_pos = ap
		P["atq_t"] = 0.4
		_projetil(pos, ap, cor)
		_sangue(ap, 26, cor)
		if tipo == "alvo":
			var dmg := maxi(1, Data.dados(n, fc) + mod)
			_ferir(al, dmg)
			if stun > 0.0:
				al["cd"] = stun
			if H.get("drena", false):
				var cu := maxi(1, dmg / 2)
				P["pv"] = mini(int(P["pvmax"]), int(P["pv"]) + cu)
				_flutuar(pos + Vector2(0, -20), "+%d" % cu, "#2ecc71")
			total = 1
		elif tipo == "multi":
			for i in 3 + floori(_dados_extra() / 2.0):
				_projetil(pos, ap, cor)
				_ferir(al, Data.dados(n, fc) + 1)
			total = 1
		else:
			if H.get("puxa", false):
				for o in mons:
					if o["morto"] != 0:
						continue
					var dv := Vector2(o["x"], o["y"]) - ap
					if dv.length() < T * (raio + 1.5) and dv.length() > 4.0:
						var np := ap + dv * 0.25
						if _livre(np.x, np.y):
							o["x"] = np.x
							o["y"] = np.y
			if n > 0:
				total = _aoe(ap, raio, n, fc, mod, stun)
			elif stun > 0.0:
				for o in mons:
					if o["morto"] == 0 and Vector2(o["x"] - ap.x, o["y"] - ap.y).length() <= T * raio:
						o["cd"] = stun
			_efeitos_area(ap, raio, H, pos)
		if tipo == "alvo":
			_efeitos_area(ap, 0.6, H, pos)
	_log("✨ %s: %d alvo(s) atingidos." % [H["n"], total] if n > 0 or tipo == "alvo" else "✨ %s lançada." % H["n"], "#c9a0ff")
	return true

# ----- esqueletos aliados (Bruxo/necromante)
var aliados: Array = []

func _invocar(q: int) -> void:
	for i in q:
		if aliados.size() >= 3:
			aliados.pop_front()
		var ang := randf() * TAU
		aliados.append({"x": float(P["x"]) + cos(ang) * T * 1.2, "y": float(P["y"]) + sin(ang) * T * 1.2, "dur": 25.0, "cd": 0.0, "yaw": float(P["rumo"]), "mov": false})

func _aliados_tick(dt: float) -> void:
	if aliados.is_empty():
		return
	for al in aliados:
		al["dur"] = float(al["dur"]) - dt
		al["cd"] = maxf(0.0, float(al["cd"]) - dt)
	aliados = aliados.filter(func(a): return float(a["dur"]) > 0.0)
	for al in aliados:
		var p := Vector2(al["x"], al["y"])
		var alvo = null
		var bd := T * 10.0
		for m in mons:
			if m["morto"] != 0:
				continue
			var dd := p.distance_to(Vector2(m["x"], m["y"]))
			if dd < bd:
				bd = dd
				alvo = m
		al["mov"] = false
		if alvo != null and bd <= T * 1.1:
			var dv := Vector2(alvo["x"], alvo["y"]) - p
			al["yaw"] = atan2(dv.x, dv.y)
			if float(al["cd"]) <= 0.0:
				al["cd"] = 1.0
				_ferir(alvo, Data.dados(1, 6) + int(P["nivel"]))
			continue
		var meta := Vector2(alvo["x"], alvo["y"]) if alvo != null else Vector2(P["x"], P["y"])
		if alvo == null and p.distance_to(meta) < T * 2.2:
			continue
		var dir := (meta - p).normalized()
		var np := p + dir * 85.0 * dt
		if _livre(np.x, np.y):
			al["x"] = np.x
			al["y"] = np.y
			al["yaw"] = atan2(dir.x, dir.y)
			al["mov"] = true

func _usar_hab(id: String, ext := false) -> void:
	if parado or P["pv"] <= 0 or not Data.HAB.has(id):
		return
	var H: Dictionary = Data.HAB[id]
	if H.get("passiva", false):
		return
	if not ext:
		if H["cls"] != P["cls"] or int(P["nivel"]) < int(H["nv"]):
			_log("Você ainda não aprendeu %s." % H["n"], "#e74c3c")
			return
		if H.get("gri", false) and not P["gri"].has(id):
			_log("Você precisa encontrar o grimório de %s." % H["n"], "#e74c3c")
			return
		if P["cls"] == "Clérigo" and P["eq"]["arma"] == "":
			_log("Equipe uma arma: o Clérigo canaliza a fé através dela.", "#e74c3c")
			return
	if float(P["cds"].get(id, 0.0)) > 0.0:
		return
	if int(H["slots"]) > 0 and int(P["slots"]) < int(H["slots"]):
		_log("Sem espaços de magia! Descanse ou use a Poção de Energia.", "#e74c3c")
		return
	var pos := Vector2(P["x"], P["y"])
	var ang_h := cam_rumo
	if alvo_sel != null and alvo_sel["morto"] == 0:
		ang_h = atan2(float(alvo_sel["x"]) - float(P["x"]), float(alvo_sel["y"]) - float(P["y"]))
	P["rumo"] = ang_h
	var fr := Vector2(sin(ang_h), cos(ang_h))
	match id:
		"surto":
			P["surto"] = 6.0
			_log("⚡ Surto de Ação: ataques 3x mais rápidos por 6 s!", "#f39c12")
		"segundo_folego":
			var h := Data.dados(1, 10) + int(P["nivel"])
			P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + h)
			_flutuar(pos + Vector2(0, -20), "+%d" % h, "#2ecc71")
			_log("💨 Segundo Fôlego: +%d PV" % h, "#2ecc71")
		"misseis":
			var al = _alvo_perto(8.0)
			if al == null:
				return
			var tot := 0
			for i in 3:
				var dm := Data.dados(1, 4) + 1
				tot += dm
				_projetil(pos, Vector2(al["x"], al["y"]), Color("#c9a0ff"))
				_ferir(al, dm)
			P["atq_t"] = 0.4
			_log("✨ Mísseis Mágicos: %d de dano" % tot, "#c9a0ff")
		"escudo_arcano":
			P["escudo"] = 8.0
			_log("🛡 Escudo Arcano: +5 de CA por 8 s.", "#74b9ff")
		"relampago":
			var fim := pos + fr * T * 7.0
			_projetil(pos, fim, Color("#9ad8ff"))
			P["atq_t"] = 0.4
			var dc := 8 + _prof() + Data.modv(int(P["a"]["int"]))
			var n := 0
			for o in mons:
				if o["morto"] != 0:
					continue
				var v := Vector2(o["x"], o["y"]) - pos
				var proj := v.dot(fr)
				if proj < 0.0 or proj > T * 7.0 or absf(v.cross(fr)) > T * 1.2:
					continue
				var dm := Data.dados(3, 8)
				if randi_range(1, 20) < dc - 1:
					dm = floori(dm / 2.0)
				_ferir(o, dm)
				n += 1
			_log("🌩 Raio Relâmpago atingiu %d alvo(s)." % n, "#9ad8ff")
		"esquiva":
			P["esq"] = 5.0
			_log("🌀 Esquiva Astuta: 5 s de vantagem de defesa.", "#7bed9f")
		"passo_sombrio":
			var np := pos
			for i in 10:
				var tp := np + fr * T * 0.5
				if _livre(tp.x, tp.y):
					np = tp
				else:
					break
			P["x"] = np.x
			P["y"] = np.y
			P["furt_prox"] = true
			P["esc_cd"] = 0.0
			_esconder()
			_log("👣 Passo Sombrio: ação bônus de Esconder-se (vantagem no próximo golpe).", "#a29bfe")
		"lamina_veneno":
			P["veneno"] = 5
			_log("☠ Lâmina Envenenada: os próximos 5 golpes causam +1d6.", "#7bed9f")
		"chama_sagrada":
			var al2 = _alvo_perto(7.0)
			if al2 == null:
				return
			var dm2 := Data.dados(1, 8) + _bonus_dano()
			_projetil(pos, Vector2(al2["x"], al2["y"]), Color("#ffe29a"))
			P["atq_t"] = 0.4
			_log("🔥 Chama Sagrada: %d de dano radiante" % dm2, "#ffd166")
			_ferir(al2, dm2)
		"bencao":
			P["bencao"] = 15.0
			_log("🙏 Bênção: +1d4 nas jogadas de ataque por 15 s.", "#ffd166")
		"luz_sagrada":
			P["atq_t"] = 0.4
			var n2 := 0
			for o in mons:
				if o["morto"] != 0 or Vector2(o["x"] - pos.x, o["y"] - pos.y).length() > T * 3.0:
					continue
				_ferir(o, Data.dados(2, 8) + _bonus_dano())
				n2 += 1
			var cura := Data.dados(1, 6)
			P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + cura)
			_sangue(pos, 30, Color("#ffe29a"))
			_log("☀ Luz Sagrada: %d alvo(s) e +%d PV." % [n2, cura], "#ffd166")
		"investida":
			var np2 := pos
			for i in 8:
				var tp2 := np2 + fr * T * 0.5
				if _livre(tp2.x, tp2.y):
					np2 = tp2
				else:
					break
			_projetil(pos, np2, Color("#cfe8ff"))
			P["x"] = np2.x
			P["y"] = np2.y
			P["atq_t"] = 0.4
			var n3 := _aoe(np2, 1.8, 2, 8, Data.modv(int(P["a"]["for"])))
			_log("💨 Investida do Vento: %d alvo(s)." % n3, "#cfe8ff")
		"giro":
			P["atq_t"] = 0.4
			_sangue(pos, 24, Color("#dddddd"))
			var n4 := _aoe(pos, 2.0, 2, 6, Data.modv(int(P["a"]["for"])))
			_log("🌪 Golpe Giratório: %d alvo(s)." % n4, "#dddddd")
		"sangria":
			P["sangria"] = 8.0
			_log("🩸 Sede de Sangue: cura metade do dano causado por 8 s.", "#e74c3c")
		"terremoto":
			P["atq_t"] = 0.4
			_sangue(pos, 40, Color("#8a6a3a"))
			var n5 := _aoe(pos, 3.0, 4, 8, 0, 2.5)
			_log("🌋 Terremoto: %d alvo(s) atordoados." % n5, "#d4a373")
		"lua":
			P["atq_t"] = 0.4
			_sangue(pos, 40, Color("#c9d6ff"))
			var n6 := _aoe(pos, 3.5, 6, 6)
			var cl := Data.dados(1, 10)
			P["pv"] = mini(int(P["pvmax"]), int(P["pv"]) + cl)
			_log("🌙 Tempestade Lunar: %d alvo(s) e +%d PV." % [n6, cl], "#c9d6ff")
		"raio_solar":
			var fim2 := pos + fr * T * 7.0
			_projetil(pos, fim2, Color("#ffe29a"))
			P["atq_t"] = 0.4
			var n7 := 0
			for o in mons:
				if o["morto"] != 0:
					continue
				var v2 := Vector2(o["x"], o["y"]) - pos
				if v2.dot(fr) < 0.0 or v2.dot(fr) > T * 7.0 or absf(v2.cross(fr)) > T * 1.2:
					continue
				_ferir(o, Data.dados(4, 8))
				n7 += 1
			_log("☀ Raio Solar atingiu %d alvo(s)." % n7, "#ffe29a")
		"bastiao":
			P["escudo"] = 10.0
			_log("🐉 Bastião do Dragão: +5 de CA por 10 s.", "#ff9a2a")
		"nova_gelo":
			P["atq_t"] = 0.4
			_sangue(pos, 40, Color("#9ad8ff"))
			var n8 := _aoe(pos, 3.0, 4, 6, 0, 2.0)
			_log("❄ Nova de Gelo: %d alvo(s) congelados." % n8, "#9ad8ff")
		"meteoro":
			var alvo_m := pos + fr * T * 6.0
			_projetil(pos + Vector2(0, -T * 5.0), alvo_m, Color("#ff7a2a"))
			_sangue(alvo_m, 60, Color("#ff5a1a"))
			P["atq_t"] = 0.4
			var n9 := _aoe(alvo_m, 3.0, 8, 6)
			_log("☄ Meteoro: %d alvo(s) atingidos." % n9, "#ff7a2a")
		_:
			if not _cast_generico(id, H):
				return
	P["slots"] -= int(H["slots"])
	P["cds"][id] = float(H["cd"])

# ===================== COLETA E ACAMPAMENTO =====================
func _no_perto():
	var melhor = null
	var bd := T * 2.0
	for n in nos:
		if not n["vivo"]:
			continue
		var d := Vector2(n["x"] - P["x"], n["y"] - P["y"]).length()
		if d < bd:
			bd = d
			melhor = n
	return melhor

# melhor ferramenta do tipo ("machado"/"picareta") na bolsa; {} se não houver
func melhor_ferramenta(tp: String) -> Dictionary:
	var melhor := {}
	for k in Data.OBJ:
		var o: Dictionary = Data.OBJ[k]
		if o["t"] == "ferramenta" and o["ferr"] == tp and int(P["inv"][k]) > 0:
			if melhor.is_empty() or float(o["mult"]) < float(melhor["mult"]):
				melhor = o
	return melhor

func _iniciar_coleta() -> bool:
	if colh != null:
		return true
	var n = _no_perto()
	if n == null:
		return false
	var R: Dictionary = Data.RECURSOS[n["tipo"]]
	var f: Dictionary = {}
	if R.has("ferr"):
		f = melhor_ferramenta(R["ferr"])
	if f.is_empty() and R.get("exige", false):
		_log("⛏ Você precisa de uma %s (tecla B > Criar)." % R["ferr"], "#e74c3c")
		return true
	var dur := float(R["t"]) * (float(f["mult"]) if not f.is_empty() else (1.6 if R.has("ferr") else 1.0))
	colh = {"no": n, "t": 0.0, "dur": dur, "golpe": 0.0, "bonus": int(f["bonus"]) if not f.is_empty() else 0}
	P["face"] = 1 if n["x"] > P["x"] else -1
	_log("⛏ %s: %s... (fique parado)" % [R["verbo"], R["n"]], "#f39c12")
	return true

func _coleta_tick(dt: float) -> void:
	if colh == null:
		return
	var n: Dictionary = colh["no"]
	if P["mov"] or P["dano_t"] > 0.0 or P["pv"] <= 0 or not n["vivo"] or dlg != "" or bolsa or inv:
		colh = null
		return
	colh["t"] += dt
	colh["golpe"] -= dt
	if colh["golpe"] <= 0.0:
		colh["golpe"] = 0.5
		P["atq_t"] = 0.4
		n["shake"] = 0.3
		som.tocar("golpe", -9.0)
		var cc := Color(0.45, 0.3, 0.15) if n["tipo"] == "arvore" else Color(0.6, 0.6, 0.62)
		_sangue(Vector2(n["x"], n["y"]), 3, cc)
	if colh["t"] >= colh["dur"]:
		var R: Dictionary = Data.RECURSOS[n["tipo"]]
		var q := randi_range(int(R["q"][0]), int(R["q"][1])) + int(colh["bonus"])
		var it: String = R["item"]
		var per := "atletismo" if n["tipo"] in ["arvore", "minerio"] else ("percepcao" if n["tipo"] == "tesouro" else "sobrevivencia")
		if _teste(per, 12 if per != "sobrevivencia" else 10)["ok"]:
			q += 1
		if _dar(it, q):
			_log("🎒 Coletou: %s ×%d" % [Data.OBJ[it]["n"], q], "#f39c12")
			_flutuar(Vector2(n["x"], n["y"] - 24), "+%d %s" % [q, Data.OBJ[it]["n"]], "#f1c40f")
		else:
			_log("Bolsa cheia! Não coube %s." % Data.OBJ[it]["n"], "#e74c3c")
		if R.has("ouro"):
			var o := randi_range(int(R["ouro"][0]), int(R["ouro"][1]))
			P["ouro"] += o
			_log("💰 Achou %d de ouro entre os restos." % o, "#f1c40f")
			if randf() < 0.5 and _dar("pano", 1):
				_log("🎒 Coletou: Pano ×1", "#f39c12")
		if R.has("extra") and randf() < float(R["extra"][1]):
			var ex: String = R["extra"][0]
			if _dar(ex, 1):
				_log("✨ Achou: %s!" % Data.OBJ[ex]["n"], "#ffd166")
		som.tocar("moeda", -6.0)
		n["vivo"] = false
		n["resp"] = Time.get_ticks_msec() + int(float(R["resp"]) * 1000.0)
		colh = null

func _montar_acampamento() -> void:
	if Vector2(P["x"] - VX * T, P["y"] - VY * T).length() < T * (Data.R_VILA + 2.0):
		_log("Dentro da vila já é seguro: o acampamento serve para terras distantes.", "#f39c12")
		return
	P["inv"]["acampamento"] -= 1
	camp = {"x": float(P["x"]), "y": float(P["y"] + T * 0.6), "fim": Time.get_ticks_msec() + int(Data.T_CAMP * 1000.0), "aviso": false}
	for m in mons:
		m["aggro"] = false
	som.tocar("pocao")
	_log("⛺ Acampamento montado! Você está a salvo por %d minutos. Descanse, crie itens e se recupere." % int(Data.T_CAMP / 60.0), "#7bed9f")

func _camp_tick(dt: float) -> void:
	if camp == null:
		return
	var agora := Time.get_ticks_msec()
	if agora > int(camp["fim"]):
		camp = null
		_log("⛺ O acampamento desmontou. Fique atento!", "#e67e22")
		return
	if not camp["aviso"] and int(camp["fim"]) - agora < 30000:
		camp["aviso"] = true
		_log("⛺ O acampamento some em 30 segundos.", "#e67e22")
	if seguro() and Vector2(P["x"] - camp["x"], P["y"] - camp["y"]).length() < T * Data.R_CAMP:
		t_camp += dt
		if t_camp > 6.0:
			t_camp = 0.0
			if int(P["slots"]) < _slots_max():
				P["slots"] += 1

func _monstro_ataca(m: Dictionary) -> void:
	if bool(P.get("oculto", false)):
		return
	var M: Dictionary = Data.MON[m["id"]]
	m["atq_t"] = 0.22
	var dado := randi_range(1, 20)
	if float(P.get("esq", 0.0)) > 0.0:
		dado = mini(dado, randi_range(1, 20))
	var tot: int = dado + int(M["atq"])
	var bloq: bool = P.get("def", false)
	if not (dado == 20 or (dado != 1 and tot >= _ca() + (4 if bloq else 0))):
		if bloq:
			som.tocar("bloqueio")
		else:
			som.tocar("errou", -6.0)
		_flutuar(Vector2(P["x"], P["y"] - 20), "🛡 Bloqueou!" if bloq else "Esquivou!", "#74b9ff")
		return
	var dm: int = Data.dados(int(M["dano"][0]), int(M["dano"][1])) + int(M["dano"][2])
	if dado == 20:
		dm += Data.dados(int(M["dano"][0]), int(M["dano"][1]))
	if float(m.get("fraco", 0.0)) > 0.0:
		dm = maxi(1, dm / 2)
	if bloq:
		dm = maxi(1, dm / 2)
	elif _teste("acrobacia", 18, false)["ok"]:
		dm = maxi(1, dm / 2)
		_flutuar(Vector2(P["x"], P["y"] - 36), "🤸 Acrobacia!", "#9ad8ff")
	P["pv"] -= dm
	som.tocar("dano")
	shake = 0.25
	P["dano_t"] = 0.3
	_sangue(Vector2(P["x"], P["y"]), 6, Color(0.6, 0.02, 0.02))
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
		som.tocar("morte")
		narr.narrar("morte", "O herói (%s nível %d) caiu em combate contra %s, mas acordou junto à fogueira da vila." % [P["cls"], P["nivel"], M["n"]])
		_log("☠ Você caiu! Perdeu %d ouro e acordou na fogueira." % perda, "#e74c3c")

# ===================== NPCs =====================
func _npcs() -> Array:
	return [
		{"id": "mercador", "x": VX + 10.5, "y": VY - 4.2, "cor": "#9b59b6", "n": "Mercadora Lia"},
		{"id": "sacerdote", "x": VX, "y": VY - 10.2, "cor": "#ecf0f1", "n": "Sacerdotisa Ana"},
		{"id": "guilda", "x": VX, "y": VY + 10.2, "cor": "#e67e22", "n": "Capitã Vera (Guilda)"},
	]

# Ponto do chão (em pixels do jogo) sob o mouse; devolve Vector2.INF se não der para calcular.
func _chao(pos: Vector2) -> Vector2:
	if mundo == null:
		return Vector2.INF
	var cam3: Camera3D = mundo.get("cam")
	if cam3 == null:
		return Vector2.INF
	var o := cam3.project_ray_origin(pos)
	var d := cam3.project_ray_normal(pos)
	if absf(d.y) < 0.0001:
		return Vector2.INF
	var t := -o.y / d.y
	if t < 0.0:
		return Vector2.INF
	var hit := o + d * t
	return Vector2(hit.x, hit.z) * float(T)

# Clique do mouse: se acertar um NPC, fala com ele (precisa estar perto). Devolve true se tratou o clique.
func _clicar(pos: Vector2) -> bool:
	if tela != "jogo" or parado or dlg != "":
		return false
	var h := _chao(pos)
	if h == Vector2.INF:
		return false
	for n in _npcs():
		if (h / float(T) - Vector2(float(n["x"]), float(n["y"]))).length() < 1.3:
			ignora_clique = Time.get_ticks_msec() + 300
			if Vector2(n["x"] * T - P["x"], n["y"] * T - P["y"]).length() < T * 2.6:
				dlg = n["id"]
				_texto_dialogo()
			else:
				_log("Chegue mais perto de %s." % n["n"], "#f1c40f")
			return true
	return false

# Tab: seleciona o monstro vivo mais próximo (aperte de novo para o próximo da fila)
func _alvo_proximo() -> void:
	if tela != "jogo" or parado or dlg != "":
		return
	var pos := Vector2(P["x"], P["y"])
	var melhor = null
	var bd := T * 10.0
	for m in mons:
		if m["morto"] != 0 or m == alvo_sel:
			continue
		var d := Vector2(m["x"], m["y"]).distance_to(pos)
		if d < bd:
			bd = d
			melhor = m
	if melhor != null:
		alvo_sel = melhor
		_log("🎯 Alvo: %s." % Data.MON[melhor["id"]]["n"], "#ff9f80")

# Clique em um monstro: seleciona como alvo (ataque automático). Clicar de novo no mesmo solta o alvo.
func _selecionar(pos: Vector2) -> bool:
	if tela != "jogo" or parado or dlg != "":
		return false
	var h := _chao(pos)
	if h == Vector2.INF:
		return false
	var melhor = null
	var bd := T * 1.7
	for m in mons:
		if m["morto"] != 0:
			continue
		var d := Vector2(m["x"], m["y"]).distance_to(h)
		if d < bd:
			bd = d
			melhor = m
	if melhor == null:
		return false
	ignora_clique = Time.get_ticks_msec() + 300
	if alvo_sel == melhor:
		alvo_sel = null
		_log("Alvo solto.", "#aaaaaa")
	else:
		alvo_sel = melhor
		_log("🎯 Alvo: %s. Ataque automático ligado (chegue perto para atacar)." % Data.MON[melhor["id"]]["n"], "#ff9f80")
	return true

# Monstro vivo dentro do alcance (em tiles) mais alinhado com a direção do mouse (até ~60 graus).
func _perto_mira(raio: float):
	var melhor = null
	var pos := Vector2(P["x"], P["y"])
	var dir := (mira - pos)
	var tem_mira := dir.length() > 4.0
	var bs := 99999.0
	for m in mons:
		if m["morto"] != 0:
			continue
		var v := Vector2(m["x"], m["y"]) - pos
		var d := v.length()
		if d > raio * T:
			continue
		var ang := 0.0
		if tem_mira and d > 0.001:
			ang = absf(dir.angle_to(v))
			if ang > 1.25:
				continue
		var sc := d * (1.0 + ang * 2.0)
		if sc < bs:
			bs = sc
			melhor = m
	return melhor

# Faísca de magia do jogador até o alvo.
func _projetil(de: Vector2, para: Vector2, c: Color) -> void:
	for i in 14:
		var f := float(i) / 13.0
		parts.append({"p": de.lerp(para, f), "v": Vector2.ZERO, "life": randf_range(0.18, 0.45), "c": c})

func _falar() -> void:
	if parado:
		return
	for n in _npcs():
		if Vector2(n["x"] * T - P["x"], n["y"] * T - P["y"]).length() < T * 1.9:
			dlg = n["id"]
			_texto_dialogo()
			return
	if _masm_usar():
		return
	if bau_perto():
		_abrir_bau()
		return
	if _iniciar_coleta():
		return
	if Vector2(P["x"] - (VX + 11) * T, P["y"] - (VY + 7.7) * T).length() < T * 2:
		P["pv"] = P["pvmax"]
		P["slots"] = _slots_max()
		P["casa"] = true
		_log("🏠 Você descansou em casa (+1 de CA pelo conforto).", "#7bed9f")

func _texto_dialogo() -> void:
	var t := ""
	if dlg == "guilda":
		var aceita := bool(mis.get("aceita", true))
		var pronta := int(mis["n"]) >= int(mis["qtd"])
		var extra := ""
		if mis.has("dar") and (mis["dar"] as Dictionary).size() > 0:
			extra = " + itens"
		t = "Capitã Vera (Guilda)\n"
		if pronta and aceita:
			t += "“Você conseguiu! Aqui está o que lhe prometi.”\n%s\nRecompensa: %d XP e %d ouro%s.\n\n[1] Receber recompensa   [2] Fechar" % [mis["titulo"], mis["xp"], mis["ouro"], extra]
		else:
			t += "“%s”\n%s — %s\nRecompensa: %d XP e %d ouro%s.\n\n" % [mis["fala"], mis["titulo"], _mis_objetivo(mis), mis["xp"], mis["ouro"], extra]
			if rede.modo == "cliente":
				t += "(missão do grupo, controlada pelo servidor)   [2] Fechar"
			elif not aceita:
				t += "[1] Aceitar missão   [2] Fechar"
				if not mis.has("tut"):
					t += "   [3] Outra missão"
			else:
				t += "[2] Fechar"
				if not mis.has("tut") and int(mis["n"]) == 0:
					t += "   [3] Abandonar e pedir outra"
	elif dlg == "sacerdote":
		P["pv"] = P["pvmax"]
		P["slots"] = _slots_max()
		t = "Sacerdotisa Ana\n“Que a luz o proteja.” Vida e magias restauradas.\n\n[2] Fechar"
	elif dlg == "mercador":
		t = "Mercadora Lia — você tem %d ouro\n[1] Poção de Cura (25)   [3] Poção de Cura Maior (70)   [4] Poção de Energia (40)\n[5] Picareta Simples (35)   [6] Machado Simples (30)\n\n[2] Fechar" % P["ouro"]
	dlgl.text = t

func _dialogo_tecla(k: int) -> void:
	if k == KEY_2 or k == KEY_ESCAPE:
		dlg = ""
		dlgl.text = ""
		return
	if dlg == "guilda":
		if rede.modo == "cliente":
			return
		var aceita := bool(mis.get("aceita", true))
		var pronta := int(mis["n"]) >= int(mis["qtd"])
		if k == KEY_1 and pronta and aceita:
			_concluir_missao()
			_texto_dialogo()
		elif k == KEY_1 and not aceita:
			_aceitar_missao()
			_texto_dialogo()
		elif k == KEY_3 and not mis.has("tut") and (not aceita or int(mis["n"]) == 0):
			for mo in mons:
				mo["missao"] = false
			mis = _missao_local()
			rede.sincronizar_mundo()
			_texto_dialogo()
	elif dlg == "mercador":
		var chave := ""
		if k == KEY_1:
			chave = "pocao"
		elif k == KEY_3:
			chave = "grande"
		elif k == KEY_4:
			chave = "energia"
		elif k == KEY_5:
			chave = "picareta_simples"
		elif k == KEY_6:
			chave = "machado_simples"
		if chave != "":
			var preco: int = Data.ITENS[chave][1]
			if int(P["ouro"]) >= preco:
				if _dar(chave):
					P["ouro"] -= preco
					_log("🛒 Comprou %s." % Data.OBJ[chave]["n"], "#7bed9f")
				else:
					_log("Bolsa cheia (%.1f/%.1f kg)." % [carga(), capacidade()], "#e74c3c")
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
	if camp != null and p.distance_to(Vector2(camp["x"], camp["y"])) < T * Data.R_CAMP:
		return true
	return p.distance_to(Vector2(VX * T, VY * T)) < T * Data.R_VILA

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and tela == "jogo":
		var mp: Vector2 = ev.position
		if (inv and inv_rect().has_point(mp)) or (bau_aberto and bau_rect().has_point(mp)):
			var no_bau: bool = bau_aberto and bau_rect().has_point(mp)
			if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				if no_bau:
					bau_rol = maxi(0, bau_rol - 1)
				else:
					inv_rol = maxi(0, inv_rol - 1)
			elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if no_bau:
					bau_rol = mini(bau_rol + 1, maxi(0, int(ceil(bau_itens().size() / float(INV_COLS))) - bau_linhas_vis()))
				else:
					inv_rol = mini(inv_rol + 1, maxi(0, inv_paginas() - 1))
			elif ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_RIGHT:
				_inv_clique(mp, ev.button_index, ev.shift_pressed)
				ignora_clique = Time.get_ticks_msec() + 300
			return
		if bolsa and bolsa_rect().has_point(mp):
			if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				bscroll = maxi(0, bscroll - 1)
			elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				bscroll = mini(bscroll + 1, maxi(0, bolsa_linhas().size() - bolsa_visiveis()))
			elif ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_RIGHT:
				_bolsa_clique(mp, ev.button_index, ev.shift_pressed)
				ignora_clique = Time.get_ticks_msec() + 300
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom - 1.2, 6.0, ZOOM_MAX)
			return
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + 1.2, 6.0, ZOOM_MAX)
			return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT and tela == "jogo":
		var sb: bool = ui_sobre(ev.position)
		if ev.pressed and not sb and dlg == "" and not parado:
			arr_ativo = true
		elif not ev.pressed:
			arr_ativo = false
		return
	if ev is InputEventMouseMotion and arr_ativo and tela == "jogo":
		cam_rumo = wrapf(cam_rumo - ev.relative.x * 0.006, -PI, PI)
		inclina = clampf(inclina + ev.relative.y * 0.25, 12.0, INCL_MAX)
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if not _clicar(ev.position):
			_selecionar(ev.position)
		return
	if not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if tela == "conta":
		return
	if tela == "menu":
		_menu_tecla(k)
		return
	if (k == KEY_ENTER or k == KEY_KP_ENTER) and tela == "jogo" and dlg == "" and ao_vivo.estado == "ok":
		_chat_abrir()
		return
	if dlg != "":
		_dialogo_tecla(k)
		return
	match k:
		KEY_1: _usar_slot(0)
		KEY_2: _usar_slot(1)
		KEY_3: _usar_slot(2)
		KEY_4: _usar_slot(3)
		KEY_5: _usar_slot(4)
		KEY_6: _usar_slot(5)
		KEY_7: _usar_slot(6)
		KEY_8: _usar_slot(7)
		KEY_9: _usar_slot(8)
		KEY_0: _usar_slot(9)
		KEY_E: _falar()
		KEY_V: _usar_skill_arma()
		KEY_X: _esconder()
		KEY_F12:
			# atalho de teste: encolhe a janela e alterna entre esquerda/direita (teste com 2 instâncias)
			var jan := get_window()
			jan.mode = Window.MODE_WINDOWED
			jan.size = Vector2i(700, 460)
			jan.position = Vector2i(20 if jan.position.x > 400 else 740, 60)
		KEY_F7:
			# atalho de teste: libera a próxima terra e teleporta até ela
			var slotn := _slot_livre()
			if slotn >= 0:
				var b: String = Data.ORDEM_BIOMAS[regs.size() % Data.ORDEM_BIOMAS.size()]
				var reg := {"k": slotn, "nome": String(Data.NOMES[b].pick_random()), "bioma": b, "desc": ""}
				regs.append(reg)
				_povoar_regiao(reg)
				_povoar_recursos_reg(reg)
				_log("🧪 Teste: %s (%s) liberada." % [reg["nome"], Data.BIOMAS[b]], "#a29bfe")
				rede.sincronizar_mundo()
			if not regs.is_empty():
				var rr: Dictionary = regs[regs.size() - 1]
				var cc: Vector2 = (Vector2(VX, VY) + Data.SLOTS[int(rr["k"])]) * T
				P["x"] = cc.x
				P["y"] = cc.y
		KEY_F6:
			# atalho de teste: vai até o recurso vivo mais próximo (ciclando) e ganha um Kit de Acampamento
			var alvos: Array = nos.filter(func(n): return n["vivo"])
			if not alvos.is_empty():
				var n2: Dictionary = alvos[randi() % alvos.size()]
				P["x"] = float(n2["x"]) - T * 1.2
				P["y"] = float(n2["y"])
				P["inv"]["acampamento"] += 1
				P["barra"][4] = "acampamento"
				for mk in {"madeira": 6, "osso": 3, "ferro": 3, "couro": 1}:
					P["inv"][mk] += {"madeira": 6, "osso": 3, "ferro": 3, "couro": 1}[mk]
				_log("🧪 Teste: teleportado até %s." % Data.RECURSOS[n2["tipo"]]["n"], "#a29bfe")
		KEY_Q: ajuste_on = not ajuste_on
		KEY_R:
			if ajuste_on:
				aj["ra"] = float(aj["ra"]) - 0.1
		KEY_F:
			if ajuste_on:
				aj["ra"] = float(aj["ra"]) + 0.1
		KEY_T:
			if ajuste_on:
				aj["rf"] = float(aj["rf"]) - 0.1
		KEY_G:
			if ajuste_on:
				aj["rf"] = float(aj["rf"]) + 0.1
		KEY_Y:
			if ajuste_on:
				aj["rz"] = float(aj["rz"]) - 0.1
		KEY_H:
			if ajuste_on:
				aj["rz"] = float(aj["rz"]) + 0.1
		KEY_U:
			if ajuste_on:
				aj["ry"] = float(aj["ry"]) - 0.3
		KEY_J:
			if ajuste_on:
				aj["ry"] = float(aj["ry"]) + 0.3
		KEY_I:
			inv = not inv
			if not inv:
				bau_aberto = false
		KEY_B: bolsa = not bolsa
		KEY_ESCAPE:
			if inv or bolsa or bau_aberto:
				inv = false
				bolsa = false
				bau_aberto = false
			else:
				mouse_livre = not mouse_livre
				_log("Mouse solto da janela (Esc de novo para prender)." if mouse_livre else "Mouse preso na janela.", "#f1c40f")
		KEY_MINUS, KEY_KP_SUBTRACT: zoom = clampf(zoom + 1.5, 6.0, ZOOM_MAX)
		KEY_EQUAL, KEY_KP_ADD: zoom = clampf(zoom - 1.5, 6.0, ZOOM_MAX)
		KEY_F9: _salvar(true)
		KEY_TAB: _alvo_proximo()
		KEY_F10: rede.hospedar()
		KEY_F11: rede.entrar()
		KEY_K: mundo.call("alternar_vitrine")
		KEY_M: minimapa.set("grande", not minimapa.get("grande"))

func _process(dt: float) -> void:
	# mantém o mouse dentro da janela durante o jogo (senão o clique cai fora e o ataque falha)
	var quer := Input.MOUSE_MODE_CONFINED if (tela == "jogo" and get_window().has_focus() and not mouse_livre) else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != quer:
		Input.mouse_mode = quer
	if tela != "jogo":
		queue_redraw()
		return
	t_autosave += dt
	if t_autosave > 30.0:
		t_autosave = 0.0
		_salvar()
	som.fogo_dist(Vector2(float(P["x"]) / Data.T - VX, float(P["y"]) / Data.T - VY).length())
	# a mira é sempre à frente do personagem (WASD move e gira; o mouse só ataca/coleta/zoom)
	var fr := Vector2(sin(cam_rumo), cos(cam_rumo))
	mira = Vector2(P["x"], P["y"]) + fr * T * 3.0
	if alvo_sel != null and alvo_sel["morto"] == 0:
		mira = Vector2(alvo_sel["x"], alvo_sel["y"])
	var sobre_bolsa: bool = ui_sobre(get_viewport().get_mouse_position())
	if arr_ativo and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		arr_ativo = false
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and dlg == "" and not sobre_bolsa and Time.get_ticks_msec() > ignora_clique:
		_usar_q()
	if bau_aberto and not bau_perto():
		bau_aberto = false
	P["cdA"] = max(0.0, P["cdA"] - dt)
	P["cdF"] = max(0.0, P["cdF"] - dt)
	P["furt_cd"] = maxf(0.0, float(P.get("furt_cd", 0.0)) - dt)
	P["esc_cd"] = maxf(0.0, float(P.get("esc_cd", 0.0)) - dt)
	if combo > 0:
		combo_t -= dt
		if combo_t <= 0.0:
			combo = 0
	P["atq_t"] = max(0.0, P["atq_t"] - dt)
	P["dano_t"] = max(0.0, P["dano_t"] - dt)
	for tk in ["surto", "escudo", "esq", "bencao", "sangria"]:
		P[tk] = maxf(0.0, float(P.get(tk, 0.0)) - dt)
	_aliados_tick(dt)
	if P["cls"] == "Bruxo":
		P["regen"] = float(P.get("regen", 0.0)) + dt
		if P["regen"] >= 30.0:
			P["regen"] = 0.0
			P["slots"] = mini(_slots_max(), int(P["slots"]) + 1)
	for ck in P["cds"].keys():
		P["cds"][ck] = maxf(0.0, float(P["cds"][ck]) - dt)
	P["def"] = dlg == "" and P["pv"] > 0 and not sobre_bolsa and Input.is_key_pressed(KEY_SHIFT)
	P["mov"] = false
	P["vel"] = 0.0
	if dlg == "" and P["pv"] > 0 and not digitando:
		# W anda, S recua, A/D andam de lado. A câmera só gira arrastando com o botão direito do mouse.
		var gira := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): gira += 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): gira -= 1.0
		var fw := 0.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): fw += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): fw -= 1.0
		if fw != 0.0 or gira != 0.0:
			var base := (60.0 if P.get("def", false) else 110.0) * (0.65 if carga() > capacidade() else 1.0) * (1.0 + _bonus_vel())
			var vel := base if fw > 0.0 else (base * 0.6 if fw < 0.0 else base * 0.8)
			P["mov"] = true
			P["vel"] = vel
			P["anim"] += dt * 10.0 * (vel / 110.0)
			var rr := cam_rumo
			var dir := Vector2(sin(rr), cos(rr)) * fw + Vector2(cos(rr), -sin(rr)) * gira
			var v := dir.normalized() * vel * dt
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				P["rumo"] = lerp_angle(float(P["rumo"]), atan2(dir.x, dir.y), minf(1.0, 14.0 * dt))
			if _livre(P["x"] + v.x, P["y"]):
				P["x"] += v.x
			if _livre(P["x"], P["y"] + v.y):
				P["y"] += v.y
	if alvo_sel != null:
		var dsel := Vector2(float(alvo_sel["x"]) - float(P["x"]), float(alvo_sel["y"]) - float(P["y"]))
		if alvo_sel["morto"] != 0 or dsel.length() > T * 24.0 or P["pv"] <= 0:
			alvo_sel = null
		elif dlg == "" and not parado and not digitando and colh == null and not P.get("def", false) and float(P["cdA"]) <= 0.0:
			var cc: Dictionary = Data.CLASSES[P["cls"]]
			var alc := (float(cc["alc"]) + 0.4) * T
			if dsel.length() <= alc:
				_usar_q(alvo_sel)
		if alvo_sel != null and dlg == "" and not parado and not digitando and colh == null and not P["mov"] and P["pv"] > 0 and not P.get("def", false):
			# anda sozinho até o alvo (se você não estiver mexendo o personagem)
			var alc2 := (float(Data.CLASSES[P["cls"]]["alc"]) + 0.4) * T
			if dsel.length() > alc2 * 0.8:
				var vb := 110.0 * (0.65 if carga() > capacidade() else 1.0) * (1.0 + _bonus_vel())
				var vv := dsel.normalized() * vb * dt
				P["mov"] = true
				P["vel"] = vb
				P["anim"] += dt * 10.0 * (vb / 110.0)
				if _livre(P["x"] + vv.x, P["y"]):
					P["x"] += vv.x
				if _livre(P["x"], P["y"] + vv.y):
					P["y"] += vv.y
	if dlg == "" and P["pv"] > 0 and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or float(P["atq_t"]) > 0.0):
		var ang_f := cam_rumo
		if alvo_sel != null:
			ang_f = atan2(float(alvo_sel["x"]) - float(P["x"]), float(alvo_sel["y"]) - float(P["y"]))
		P["rumo"] = lerp_angle(float(P["rumo"]), ang_f, minf(1.0, 18.0 * dt))
	if seguro() and P["pv"] < P["pvmax"]:
		nota += dt
		if nota > 0.5:
			nota = 0.0
			P["pv"] = min(int(P["pvmax"]), int(P["pv"]) + 1)
	if Vector2(P["x"] - VX * T, P["y"] - VY * T).length() < T * 2 and int(P["slots"]) < _slots_max():
		P["slots"] = _slots_max()
	var agora := Time.get_ticks_msec()
	var pp := Vector2(P["x"], P["y"])
	_coleta_tick(dt)
	_camp_tick(dt)
	for rn in nos:
		rn["shake"] = maxf(0.0, float(rn["shake"]) - dt)
		if not rn["vivo"] and agora > int(rn["resp"]):
			rn["vivo"] = true
	if rede.modo == "cliente":
		for m in mons:
			m["flash"] = max(0.0, float(m.get("flash", 0.0)) - dt)
			m["atq_t"] = max(0.0, float(m.get("atq_t", 0.0)) - dt)
	for m in (mons if rede.modo != "cliente" else []):
		var M: Dictionary = Data.MON[m["id"]]
		if m["morto"] != 0:
			if agora > m["morto"] and not m.has("boss"):
				m["morto"] = 0
				m["hp"] = M["hp"]
				m["x"] = m["hx"]
				m["y"] = m["hy"]
				m["aggro"] = false
			continue
		m["cd"] = max(0.0, m["cd"] - dt)
		m["flash"] = max(0.0, float(m.get("flash", 0.0)) - dt)
		m["atq_t"] = max(0.0, float(m.get("atq_t", 0.0)) - dt)
		m["fraco"] = maxf(0.0, float(m.get("fraco", 0.0)) - dt)
		if float(m.get("dot_t", 0.0)) > 0.0:
			m["dot_t"] = float(m["dot_t"]) - dt
			m["dot_acc"] = float(m.get("dot_acc", 0.0)) + dt
			if m["dot_acc"] >= 1.0:
				m["dot_acc"] = float(m["dot_acc"]) - 1.0
				_ferir(m, int(m.get("dot_d", 2)))
				if m["morto"] != 0:
					continue
		var mp := Vector2(m["x"], m["y"])
		# alvo: o jogador mais próximo (anfitrião ou remoto)
		var alvo_pos := pp
		var alvo_id := 0
		var d := mp.distance_to(pp)
		var alvo_ok: bool = not seguro() and P["pv"] > 0
		if not alvo_ok:
			d = 99999.0
		for rid in rede.jogadores:
			var rj: Dictionary = rede.jogadores[rid]
			if int(rj["pv"]) <= 0:
				continue
			var rp := Vector2(rj["x"], rj["y"])
			if bool(rj.get("seg", false)):
				continue
			var rd := mp.distance_to(rp)
			if rd < d:
				d = rd
				alvo_pos = rp
				alvo_id = int(rid)
				alvo_ok = true
		var g: float = M["g"]
		m["furt_cd"] = maxf(0.0, float(m.get("furt_cd", 0.0)) - dt)
		var ve: bool = alvo_ok and (d < T * 5 or (m["aggro"] and d < T * 10))
		if ve and alvo_id == 0 and bool(P.get("oculto", false)):
			# escondido: o monstro só percebe com Percepção passiva >= Furtividade, e só de perto
			ve = false
			m["aggro"] = false
			if d < T * 1.5 and 10 + int(M["atq"]) / 2 >= int(P.get("furt_total", 0)):
				P["oculto"] = false
				ve = true
				_flutuar(Vector2(m["x"], m["y"] - 24), "❗ notou você", "#e74c3c")
		if ve and not m["aggro"] and alvo_id == 0:
			if float(m["furt_cd"]) > 0.0:
				ve = false
			else:
				var furt := _teste("furtividade", 8 + int(M["atq"]) + 2, false)
				if furt["ok"]:
					m["furt_cd"] = 5.0
					_flutuar(Vector2(m["x"], m["y"] - 24), "🥷 despercebido", "#9ad8ff")
					ve = false
				elif _teste("intimidacao", 12, false)["ok"]:
					m["cd"] = 2.5
					_flutuar(Vector2(m["x"], m["y"] - 24), "😨 hesita", "#f1c40f")
		if ve:
			m["aggro"] = true
			var alcance: float = T * (0.9 + (g - 1.0) * 0.5)
			if d > alcance:
				m["anim"] = float(m.get("anim", 0.0)) + dt * 9.0
				var step: Vector2 = (alvo_pos - mp) / d * float(M["v"]) * 22.0 * dt
				if not solido(int((mp.x + step.x) / T), int(mp.y / T)):
					m["x"] += step.x
				if not solido(int(m["x"] / T), int((mp.y + step.y) / T)):
					m["y"] += step.y
			elif m["cd"] <= 0.0:
				m["cd"] = 1.4
				if alvo_id == 0:
					_monstro_ataca(m)
				else:
					m["atq_t"] = 0.22
					rede.monstro_ataca.rpc_id(alvo_id, mons.find(m))
		else:
			var home := Vector2(m["hx"], m["hy"])
			var hd := mp.distance_to(home)
			if hd > 4.0:
				var s2: Vector2 = (home - mp) / hd * float(M["v"]) * 18.0 * dt
				m["anim"] = float(m.get("anim", 0.0)) + dt * 7.0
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
	for pt in parts:
		pt["p"] += pt["v"] * dt
		pt["v"] = pt["v"] + Vector2(0, 160.0) * dt
		pt["life"] -= dt
	parts = parts.filter(func(pt): return pt["life"] > 0.0)
	shake = max(0.0, shake - dt)
	var tn := fmod(Time.get_ticks_msec() / 240000.0 + 0.3, 1.0)
	var noite: float = (sin((tn - 0.25) * TAU + PI) + 1.0) * 0.5
	noite_v = noite
	var tk := Time.get_ticks_msec() / 1000.0
	flash_dano.color.a = float(P["dano_t"]) * 0.9
	alvo_atual = null
	var melhor := 9999.0
	if alvo_sel != null:
		alvo_atual = alvo_sel
		melhor = -1.0
	for m in mons:
		if m["morto"] != 0:
			continue
		var dd := Vector2(m["x"], m["y"]).distance_to(pp)
		if dd < T * 4.0 and dd < melhor:
			melhor = dd
			alvo_atual = m
	_atualizar_hud()
	queue_redraw()

func _atualizar_hud() -> void:
	var agora := Time.get_ticks_msec()
	var ls := ""
	for l in logs:
		if agora - int(l["ts"]) < 10000:
			ls += String(l["t"]) + "\n"
	logl.text = "" if dlg != "" else ls
