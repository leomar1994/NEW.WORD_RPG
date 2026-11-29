extends Control
# Tela de conta: Entrar / Criar conta / Jogar offline. Sinal "pronto" quando o jogador segue para o menu.

signal pronto(online: bool)
signal voltar

var conta: Node
var modo := "entrar"   # entrar | criar | nome
var em: LineEdit
var nm: LineEdit
var s1: LineEdit
var s2: LineEdit
var msg: Label
var tit: Label
var b_ok: Button
var b_troca: Button
var b_off: Button
var linha_nm: Control
var linha_s2: Control
var linha_em: Control
var linha_s1: Control
var envio := false
var so_nome := false
var b_esq: Button
var linha_cod: Control
var cod: LineEdit
var b_voltar: Button
const ARQ_EMAIL := "user://reinos_email.txt"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.03, 0.07, 0.96)
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cen := CenterContainer.new()
	add_child(cen)
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(430, 0)
	vb.add_theme_constant_override("separation", 8)
	cen.add_child(vb)
	var t0 := Label.new()
	t0.text = "⚔  REINOS DE PIXEL"
	t0.add_theme_font_size_override("font_size", 26)
	t0.add_theme_color_override("font_color", Color("#ffe9a8"))
	t0.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t0)
	tit = Label.new()
	tit.add_theme_font_size_override("font_size", 17)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tit)
	linha_em = _campo(vb, "E-mail")
	em = linha_em.get_meta("le")
	em.placeholder_text = "voce@exemplo.com"
	linha_nm = _campo(vb, "Nome do personagem")
	nm = linha_nm.get_meta("le")
	nm.placeholder_text = "3 a 16 letras/números"
	nm.max_length = 16
	linha_cod = _campo(vb, "Código do e-mail")
	cod = linha_cod.get_meta("le")
	cod.placeholder_text = "código recebido por e-mail"
	linha_s1 = _campo(vb, "Senha")
	s1 = linha_s1.get_meta("le")
	s1.secret = true
	s1.placeholder_text = "mínimo 8 caracteres"
	linha_s2 = _campo(vb, "Repetir senha")
	s2 = linha_s2.get_meta("le")
	s2.secret = true
	msg = Label.new()
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(430, 44)
	msg.add_theme_color_override("font_color", Color("#ff9f80"))
	vb.add_child(msg)
	b_ok = Button.new()
	b_ok.custom_minimum_size = Vector2(0, 38)
	b_ok.pressed.connect(_enviar)
	vb.add_child(b_ok)
	b_troca = Button.new()
	b_troca.pressed.connect(_trocar)
	vb.add_child(b_troca)
	b_esq = Button.new()
	b_esq.text = "Esqueci a senha"
	b_esq.pressed.connect(func(): _modo("recuperar"))
	vb.add_child(b_esq)
	b_voltar = Button.new()
	b_voltar.text = "Voltar"
	b_voltar.pressed.connect(_voltar)
	vb.add_child(b_voltar)
	b_off = Button.new()
	b_off.text = "Jogar offline (sem conta, salva só neste computador)"
	b_off.pressed.connect(func(): pronto.emit(false))
	vb.add_child(b_off)
	# Enter envia; Tab já anda entre campos
	for le in [em, nm, s1, s2, cod]:
		le.text_submitted.connect(func(_t): _enviar())
	if FileAccess.file_exists(ARQ_EMAIL):
		var f := FileAccess.open(ARQ_EMAIL, FileAccess.READ)
		if f != null:
			em.text = f.get_as_text().strip_edges()
	if so_nome:
		_modo("nome")
	else:
		_modo("entrar")

func _voltar() -> void:
	if so_nome or modo == "nome":
		if so_nome:
			voltar.emit()
			return
	_modo("entrar")

func _campo(pai: Node, rot: String) -> Control:
	var hb := HBoxContainer.new()
	var l := Label.new()
	l.text = rot
	l.custom_minimum_size = Vector2(150, 0)
	hb.add_child(l)
	var le := LineEdit.new()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.custom_minimum_size = Vector2(0, 30)
	hb.add_child(le)
	hb.set_meta("le", le)
	pai.add_child(hb)
	return hb

func _modo(m: String) -> void:
	modo = m
	linha_em.visible = m in ["entrar", "criar", "recuperar", "codigo"]
	linha_s1.visible = m in ["entrar", "criar", "codigo"]
	linha_nm.visible = m in ["criar", "nome"]
	linha_s2.visible = m in ["criar", "codigo"]
	linha_cod.visible = m == "codigo"
	b_troca.visible = m in ["entrar", "criar"]
	b_esq.visible = m == "entrar"
	b_off.visible = m in ["entrar", "criar"] and not so_nome
	b_voltar.visible = (m in ["recuperar", "codigo"]) or so_nome
	s1.placeholder_text = "mínimo 8 caracteres" if m != "codigo" else "nova senha (mínimo 8)"
	if m == "entrar":
		tit.text = "Entrar na sua conta"
		b_ok.text = "Entrar"
		b_troca.text = "Não tenho conta → Criar conta"
	elif m == "criar":
		tit.text = "Criar conta nova"
		b_ok.text = "Criar conta e personagem"
		b_troca.text = "Já tenho conta → Entrar"
	elif m == "recuperar":
		tit.text = "Recuperar senha"
		b_ok.text = "Enviar código para o e-mail"
	elif m == "codigo":
		tit.text = "Digite o código e a nova senha"
		b_ok.text = "Trocar senha e entrar"
	else:
		tit.text = "Nome do novo personagem"
		b_ok.text = "Criar personagem"
	msg.text = ""
	if m in ["nome"]:
		nm.grab_focus()
	elif m == "codigo":
		cod.grab_focus()
	else:
		em.grab_focus()

func _trocar() -> void:
	_modo("criar" if modo == "entrar" else "entrar")

func _ocupar(v: bool) -> void:
	envio = v
	b_ok.disabled = v
	b_troca.disabled = v
	b_off.disabled = v
	b_esq.disabled = v
	b_voltar.disabled = v

func _erro(t: String) -> void:
	msg.add_theme_color_override("font_color", Color("#ff9f80"))
	msg.text = t

func _info(t: String) -> void:
	msg.add_theme_color_override("font_color", Color("#9fe6a0"))
	msg.text = t

func _nome_ok(n: String) -> bool:
	var rx := RegEx.new()
	rx.compile("^[A-Za-zÀ-ÿ0-9_ ]{3,16}$")
	return rx.search(n) != null

func _enviar() -> void:
	if envio:
		return
	var e := em.text.strip_edges()
	var n := nm.text.strip_edges()
	if modo == "nome":
		if not _nome_ok(n):
			_erro("Nome inválido: use 3 a 16 letras, números, espaço ou _.")
			return
		_ocupar(true)
		_info("Verificando nome...")
		var lv: Dictionary = await conta.nome_livre(n)
		if not lv["ok"] or not lv["livre"]:
			_ocupar(false)
			_erro(lv["erro"] if not lv["ok"] else "Esse nome de personagem já está em uso.")
			return
		var cp: Dictionary = await conta.criar_personagem(n)
		_ocupar(false)
		if not cp["ok"]:
			_erro(cp["erro"])
			return
		pronto.emit(true)
		return
	if not ("@" in e and "." in e):
		_erro("Digite um e-mail válido.")
		return
	if modo == "recuperar":
		_ocupar(true)
		_info("Enviando...")
		var rc: Dictionary = await conta.recuperar(e)
		_ocupar(false)
		if not rc["ok"]:
			_erro(rc["erro"])
			return
		_modo("codigo")
		_info("Se esse e-mail tiver conta, enviamos um código. Digite-o abaixo com a nova senha (pode levar 1 minuto; veja o spam).")
		return
	if modo == "codigo":
		if cod.text.strip_edges().length() < 4:
			_erro("Digite o código recebido por e-mail.")
			return
		if s1.text.length() < 8:
			_erro("A nova senha precisa ter pelo menos 8 caracteres.")
			return
		if s1.text != s2.text:
			_erro("As senhas não são iguais.")
			return
		_ocupar(true)
		_info("Trocando a senha...")
		var rn: Dictionary = await conta.nova_senha(e, cod.text.strip_edges(), s1.text)
		if not rn["ok"]:
			_ocupar(false)
			_erro(rn["erro"])
			return
		_lembrar(e)
		var bl: Dictionary = await conta.baixar_lista()
		_ocupar(false)
		if not bl["ok"]:
			_erro(bl["erro"])
			return
		if (bl["lista"] as Array).is_empty():
			_modo("nome")
			_info("Senha trocada! Escolha o nome do seu primeiro personagem.")
			return
		pronto.emit(true)
		return
	if s1.text.length() < 8:
		_erro("A senha precisa ter pelo menos 8 caracteres.")
		return
	if modo == "criar":
		if not _nome_ok(n):
			_erro("Nome inválido: use 3 a 16 letras, números, espaço ou _.")
			return
		if s1.text != s2.text:
			_erro("As senhas não são iguais.")
			return
		_ocupar(true)
		_info("Verificando nome...")
		var lv2: Dictionary = await conta.nome_livre(n)
		if not lv2["ok"] or not lv2["livre"]:
			_ocupar(false)
			_erro(lv2["erro"] if not lv2["ok"] else "Esse nome de personagem já está em uso.")
			return
		_info("Criando conta...")
		var r: Dictionary = await conta.criar(e, s1.text, n)
		_ocupar(false)
		if not r["ok"]:
			_erro(r["erro"])
			return
		_lembrar(e)
		if r["confirmar"]:
			s1.text = ""
			s2.text = ""
			_modo("entrar")
			_info("Conta criada! Enviamos um e-mail de confirmação para %s. Clique no link e depois entre aqui." % e)
			return
		pronto.emit(true)
		return
	# entrar
	_ocupar(true)
	_info("Entrando...")
	var r2: Dictionary = await conta.entrar(e, s1.text)
	if not r2["ok"]:
		_ocupar(false)
		_erro(r2["erro"])
		return
	_lembrar(e)
	var b: Dictionary = await conta.baixar_lista()
	_ocupar(false)
	if not b["ok"]:
		_erro(b["erro"])
		return
	if (b["lista"] as Array).is_empty():
		_modo("nome")
		_info("Conta sem personagem. Escolha um nome para ele.")
		return
	pronto.emit(true)

func _lembrar(e: String) -> void:
	var f := FileAccess.open(ARQ_EMAIL, FileAccess.WRITE)
	if f != null:
		f.store_string(e)
		f.close()
