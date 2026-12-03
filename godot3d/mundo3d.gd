extends Node3D
# Mundo 3D de Reinos de Pixel. Lê o estado do jogo (main.gd) e mantém os nós 3D.
# Tudo é feito com formas primitivas, luzes e sombras (sem arquivos de arte).
# 1 unidade 3D = 1 tile (= Data.T pixels da lógica do jogo).

const T := Data.T
const MW := Data.MW
const MH := Data.MH
const VX := Data.VX
const VY := Data.VY

var jogo = null
var cam: Camera3D
var sol: DirectionalLight3D
var env: Environment
var tocha: OmniLight3D
var luz_fogo: OmniLight3D
var raiz_mapa: Node3D = null
var chamas: Array = []
var casas: Array = []
var heroi: Node3D = null
var heroi_cls := ""
var heroi_yaw := 0.0
var pant := Vector2.ZERO
var mnos: Dictionary = {}
var npcs: Dictionary = {}
var etiquetas: Array = []
var part_mm: MultiMeshInstance3D
var mats: Dictionary = {}
var mat_flash: StandardMaterial3D
var mat_vc: StandardMaterial3D
var ruido_mapa: FastNoiseLite
var chave_mapa := ""

# ------------------------------------------------------------ preparação
func _ready() -> void:
	if OS.has_feature("web"):
		get_viewport().scaling_3d_scale = 0.75
		Engine.max_fps = 60
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.025, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.42, 0.55)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.1)
	env.fog_density = 0.017
	env.glow_enabled = QUALIDADE_ALTA
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.0
	env.glow_bloom = 0.04
	# Qualidade: por padrão leve (PCs fracos travavam). Troque QUALIDADE_ALTA para true para ligar os efeitos pesados.
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 0.9
	if QUALIDADE_ALTA:
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 2.6
		env.ssao_power = 1.6
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.022
		env.volumetric_fog_albedo = Color(0.55, 0.58, 0.68)
		env.volumetric_fog_emission = Color(0.02, 0.02, 0.035)
		env.volumetric_fog_length = 48.0
		env.volumetric_fog_anisotropy = 0.55
		get_viewport().use_taa = true
	else:
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		get_viewport().scaling_3d_scale = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-58, -35, 0)
	sol.shadow_enabled = not OS.has_feature("web")
	sol.directional_shadow_max_distance = 45.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.shadow_blur = 1.0
	sol.shadow_normal_bias = 1.4
	sol.light_volumetric_fog_energy = 1.3
	add_child(sol)
	_criar_lua()
	tocha = OmniLight3D.new()
	tocha.omni_range = 14.0
	tocha.light_color = Color(1.0, 0.78, 0.5)
	tocha.light_energy = 2.0
	tocha.shadow_enabled = QUALIDADE_ALTA
	add_child(tocha)
	luz_fogo = OmniLight3D.new()
	luz_fogo.omni_range = 9.0
	luz_fogo.light_color = Color(1.0, 0.55, 0.2)
	luz_fogo.light_energy = 2.4
	luz_fogo.position = Vector3(VX, 1.3, VY)
	add_child(luz_fogo)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.far = 92.0
	add_child(cam)
	cam.current = true
	mat_vc = StandardMaterial3D.new()
	mat_vc.vertex_color_use_as_albedo = true
	mat_vc.roughness = 0.92
	mat_flash = StandardMaterial3D.new()
	mat_flash.albedo_color = Color(1, 1, 1, 0.55)
	mat_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_montar_fogueira()
	_montar_bau()
	_montar_particulas()

# Baú da vila (guardar itens). Posição vem de jogo.bau_pos.
func _montar_bau() -> void:
	var b := Node3D.new()
	b.position = Vector3(jogo.bau_pos.x / float(T), 0.0, jogo.bau_pos.y / float(T))
	add_child(b)
	var partes := [
		[Vector3(0.9, 0.5, 0.58), Vector3(0, 0.25, 0), Color("#6b4423"), 0.85],
		[Vector3(0.94, 0.18, 0.62), Vector3(0, 0.59, 0), Color("#7a4e28"), 0.8],
		[Vector3(0.08, 0.72, 0.64), Vector3(-0.28, 0.3, 0), Color("#3a3a3f"), 0.45],
		[Vector3(0.08, 0.72, 0.64), Vector3(0.28, 0.3, 0), Color("#3a3a3f"), 0.45],
		[Vector3(0.12, 0.14, 0.05), Vector3(0, 0.5, 0.31), Color("#c9a24a"), 0.4],
	]
	for p in partes:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = p[0]
		mi.mesh = bm
		mi.position = p[1]
		mi.material_override = _mat(p[2], 0.0, p[3])
		b.add_child(mi)
	var l := _etiqueta("Baú (E)", 40, Color("#f1c40f"))
	l.position = Vector3(0, 1.25, 0)
	b.add_child(l)

# Equipamento visível no herói: mochila nas costas e ombreiras conforme a armadura.
func _equip_visual(P: Dictionary) -> void:
	var eq: Dictionary = P["eq"]
	var mo: MeshInstance3D = heroi.get_node_or_null("mochila_vis")
	if eq["mochila"] == "":
		if mo != null:
			mo.visible = false
	else:
		if mo == null:
			mo = MeshInstance3D.new()
			mo.name = "mochila_vis"
			mo.mesh = BoxMesh.new()
			heroi.add_child(mo)
		var tams := {"mochila_pequena": Vector3(0.36, 0.4, 0.16), "mochila_media": Vector3(0.44, 0.55, 0.2), "mochila_grande": Vector3(0.52, 0.72, 0.26)}
		var cores := {"mochila_pequena": Color("#6b4a2a"), "mochila_media": Color("#4a5a3a"), "mochila_grande": Color("#7a2a22")}
		var tam: Vector3 = tams[eq["mochila"]]
		(mo.mesh as BoxMesh).size = tam
		mo.material_override = _mat(cores[eq["mochila"]])
		mo.position = Vector3(0, 1.28, -0.2 - tam.z * 0.5)
		mo.visible = true
	if heroi.has_meta("glb"):
		for lado0 in [-1, 1]:
			var om0: Node = heroi.get_node_or_null("ombro_%d" % lado0)
			if om0 != null:
				om0.queue_free()
		_arma_vis(P)
		_armadura_vis(P)
		return
	var tier: int = {"gibao_couro": 1, "cota_malha": 2, "armadura_placas": 3}.get(eq["corpo"], 0)
	for lado in [-1, 1]:
		var nome := "ombro_%d" % lado
		var om: MeshInstance3D = heroi.get_node_or_null(nome)
		if tier == 0:
			if om != null:
				om.visible = false
			continue
		if om == null:
			om = MeshInstance3D.new()
			om.name = nome
			om.mesh = SphereMesh.new()
			heroi.add_child(om)
		var rr := 0.09 + 0.04 * tier
		(om.mesh as SphereMesh).radius = rr
		(om.mesh as SphereMesh).height = rr * 2.0
		om.material_override = _mat([Color("#6b4a2a"), Color("#8a929c"), Color("#b4bac2")][tier - 1], 0.0, 0.5 if tier > 1 else 0.85)
		om.position = Vector3(0.3 * lado, 1.48, 0.0)
		om.visible = true



# ------------------------------------------------------------ espadas (pacote CC0 "3D swords lowpol") ligadas às armas do jogo
# arma -> [arquivo, comprimento total em metros]
const ESPADAS := {
	"espada_ferro": ["espada_343", 1.0], "adaga_aco": ["espada_358", 0.5], "adaga_viper": ["espada_374", 0.52],
	"adaga_sombra": ["espada_944", 0.55], "espada_vento": ["espada_289", 1.05], "lamina_solar": ["espada_132", 1.05],
	"espada_sangue": ["espada_488", 1.15], "montante_furia": ["espada_941", 1.4],
}

func _pontos_rec(n: Node, xf: Transform3D, out: PackedVector3Array) -> void:
	for f in n.get_children():
		var xf2 := xf
		if f is Node3D:
			xf2 = xf * (f as Node3D).transform
		if f is MeshInstance3D and (f as MeshInstance3D).mesh != null:
			var ms: Mesh = (f as MeshInstance3D).mesh
			for s in ms.get_surface_count():
				var arr := ms.surface_get_arrays(s)
				var vs = arr[Mesh.ARRAY_VERTEX]
				if vs is PackedVector3Array:
					for v in (vs as PackedVector3Array):
						out.append(xf2 * v)
		_pontos_rec(f, xf2, out)

# Carrega a espada, descobre sozinha qual eixo é o comprimento e qual ponta é o cabo (a ponta com a guarda é mais larga),
# e devolve um nó com o cabo na origem e a lâmina para +Y, com o comprimento pedido.
func _espada_modelo(nome: String, comp: float, cor: Color) -> Node3D:
	var cam := "res://modelos/armas/%s.fbx" % nome
	if not ResourceLoader.exists(cam):
		return null
	var ps = load(cam)
	if not (ps is PackedScene):
		return null
	var inst: Node3D = (ps as PackedScene).instantiate()
	var pts := PackedVector3Array()
	_pontos_rec(inst, Transform3D.IDENTITY, pts)
	if pts.size() < 8:
		inst.queue_free()
		return null
	var mn := pts[0]
	var mx := pts[0]
	for p in pts:
		mn = Vector3(minf(mn.x, p.x), minf(mn.y, p.y), minf(mn.z, p.z))
		mx = Vector3(maxf(mx.x, p.x), maxf(mx.y, p.y), maxf(mx.z, p.z))
	var tam := mx - mn
	var eixo := 0
	if tam.y >= tam.x and tam.y >= tam.z:
		eixo = 1
	elif tam.z >= tam.x and tam.z >= tam.y:
		eixo = 2
	var dir_ax: Vector3 = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][eixo]
	var lo: float = [mn.x, mn.y, mn.z][eixo]
	var comp_m: float = [tam.x, tam.y, tam.z][eixo]
	var largura_lo := 0.0
	var largura_hi := 0.0
	var c_lo: Array = [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	var c_hi: Array = [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	for p in pts:
		var t: float = ([p.x, p.y, p.z][eixo] - lo) / maxf(comp_m, 0.0001)
		if t < 0.22:
			c_lo[0] = Vector3(minf(c_lo[0].x, p.x), minf(c_lo[0].y, p.y), minf(c_lo[0].z, p.z))
			c_lo[1] = Vector3(maxf(c_lo[1].x, p.x), maxf(c_lo[1].y, p.y), maxf(c_lo[1].z, p.z))
		elif t > 0.78:
			c_hi[0] = Vector3(minf(c_hi[0].x, p.x), minf(c_hi[0].y, p.y), minf(c_hi[0].z, p.z))
			c_hi[1] = Vector3(maxf(c_hi[1].x, p.x), maxf(c_hi[1].y, p.y), maxf(c_hi[1].z, p.z))
	var perp := [0, 1, 2]
	perp.erase(eixo)
	for qq in perp:
		largura_lo = maxf(largura_lo, float([c_lo[1].x - c_lo[0].x, c_lo[1].y - c_lo[0].y, c_lo[1].z - c_lo[0].z][qq]))
		largura_hi = maxf(largura_hi, float([c_hi[1].x - c_hi[0].x, c_hi[1].y - c_hi[0].y, c_hi[1].z - c_hi[0].z][qq]))
	# a ponta mais estreita é a lâmina
	var ponta := dir_ax if largura_hi <= largura_lo else -dir_ax
	var cabo_t := 0.0 if largura_hi <= largura_lo else 1.0
	var cabo: Vector3 = mn + tam * 0.5
	cabo[eixo] = lo + comp_m * cabo_t
	var rot := Quaternion(ponta.normalized(), Vector3.UP)
	var k := comp / maxf(comp_m, 0.0001)
	var raiz := Node3D.new()
	raiz.name = "espada"
	inst.transform = Transform3D(Basis(rot) * Basis.from_scale(Vector3(k, k, k)), -(Basis(rot) * cabo) * k)
	raiz.add_child(inst)
	var mt := _mat_metal(cor, 0.3, 0.7)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mt
	return raiz

func _arma_vis(P: Dictionary) -> void:
	var arma: String = P["eq"]["arma"]
	if str(heroi.get_meta("arma_chave", "?")) == arma + str(heroi.get_instance_id()):
		return
	heroi.set_meta("arma_chave", arma + str(heroi.get_instance_id()))
	var velho: Node = heroi.find_child("arma_vis", true, false)
	if velho != null:
		velho.get_parent().remove_child(velho)
		velho.queue_free()
	var def: Array = heroi.get_meta("lamina_def", [])
	var sks := heroi.find_children("*", "Skeleton3D", true, false)
	var abase: String = String(Data.OBJ[arma].get("base", arma)) if arma != "" else ""
	var usar := ESPADAS.has(abase) and not sks.is_empty() and heroi.has_meta("lamina_def")
	var sw: Node3D = null
	if usar:
		var rar := int(Data.OBJ[arma].get("rar", 0))
		var cores := [Color("#c4cad2"), Color("#d8e0ea"), Color("#e6d9a0"), Color("#d9a0a0"), Color("#b9a0e6")]
		sw = _espada_modelo(String(ESPADAS[abase][0]), float(ESPADAS[abase][1]), cores[clampi(rar, 0, 4)])
	for n in def:
		if is_instance_valid(n):
			(n as Node3D).visible = sw == null
	if sw == null:
		return
	var sk: Skeleton3D = sks[0]
	var ib := _osso(sk, "righthand")
	if ib < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "arma_vis"
	ba.bone_name = sk.get_bone_name(ib)
	sk.add_child(ba)
	var u: float = float(heroi.get_meta("u", 100.0))
	sw.scale = Vector3(u, u, u)
	sw.position = Vector3(0, -0.04, 0) * u
	ba.add_child(sw)
# ------------------------------------------------------------ armadura visível (estilo cavaleiro: elmo, ombreiras, túnica, joelheiras, grevas)
const ESTILO_ARM := {
	"gibao_couro": {"tun": "#6b4a2a", "aco": "#8f959c"},
	"cota_malha": {"tun": "#2d4a8c", "aco": "#b9c0c8"},
	"armadura_placas": {"tun": "#2b4584", "aco": "#d7dce2"},
	"manto_nomade": {"tun": "#9a7a44", "aco": "#a8a08a"},
	"manto_sombrio": {"tun": "#2e2342", "aco": "#8a8aa0"},
	"cota_vital": {"tun": "#2d6a4a", "aco": "#cfd6d0"},
	"armadura_dragao": {"tun": "#8a2018", "aco": "#d9c27a"},
}

func _mat_metal(c: Color, rug: float = 0.33, met: float = 0.6) -> StandardMaterial3D:
	var k := "metal_%s_%s_%s" % [c.to_html(true), rug, met]
	if mats.has(k):
		return mats[k]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.metallic = met
	mt.roughness = rug
	mats[k] = mt
	return mt

func _forma(pai: Node3D, mesh: Mesh, pos: Vector3, mat: Material, esc := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = esc
	mi.rotation = rot
	pai.add_child(mi)
	return mi

func _esfera_m(r: float = 0.5) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s

func _cilindro_m(rt: float, rb: float, h: float = 1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 14
	return c

func _caixa_m(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

# peça presa a um osso mantendo a orientação do herói (off: x = para fora, y = cima, z = frente)
func _p_rig(raiz: Node3D, lista: Array, sk: Skeleton3D, osso: int, off: Vector3, ref: int = -1) -> Node3D:
	if osso < 0:
		return null
	var n := Node3D.new()
	raiz.add_child(n)
	lista.append({"tipo": "rig", "no": n, "sk": sk, "b": osso, "off": off, "ref": ref})
	return n

# peça esticada entre dois ossos (f = fração do caminho onde fica o centro; lf = fração do comprimento que cobre)
func _p_seg(raiz: Node3D, lista: Array, sk: Skeleton3D, a: int, b: int, f: float, lf: float, mesh: Mesh, mat: Material) -> void:
	if a < 0 or b < 0:
		return
	var n := Node3D.new()
	raiz.add_child(n)
	var mi := _forma(n, mesh, Vector3.ZERO, mat)
	lista.append({"tipo": "seg", "no": n, "sk": sk, "a": a, "b": b, "f": f, "lf": lf, "mi": mi})

func _armadura_vis(P: Dictionary) -> void:
	var sks := heroi.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var eq: Dictionary = P["eq"]
	var chave := "%s|%s|%s|%s|%s|%s|%d" % [eq["corpo"], eq["capacete"], eq["luvas"], eq["botas"], eq["ombreira"], eq["grevas"], heroi.get_instance_id()]
	if str(heroi.get_meta("arm_chave", "")) == chave:
		return
	heroi.set_meta("arm_chave", chave)
	var velho: Node = heroi.get_node_or_null("armadura_vis")
	if velho != null:
		heroi.remove_child(velho)
		velho.queue_free()
	var raiz := Node3D.new()
	raiz.name = "armadura_vis"
	heroi.add_child(raiz)
	var sk: Skeleton3D = sks[0]
	var L: Array = []
	var cid: String = eq["corpo"]
	var tier := 0
	if cid != "":
		tier = clampi(int(Data.OBJ[cid].get("ca", 1)), 1, 3)
	var est: Dictionary = ESTILO_ARM.get(cid, {})
	var c_tun := Color(String(est.get("tun", "#2d4a8c" if tier >= 2 else "#6b4a2a")))
	var c_aco := Color(String(est.get("aco", "#c9d0d8")))
	var ouro := _mat_metal(Color("#d4a93a"), 0.3, 0.7)
	var aco := _mat_metal(c_aco)
	var aco_b := _mat_metal(c_aco.lightened(0.12), 0.28)
	var couro := _mat(Color("#5e3d22"), 0.0, 0.9)
	var couro_c := _mat(Color("#7a5230"), 0.0, 0.9)
	var tun := _mat(c_tun, 0.0, 0.85)
	var tun_e := _mat(c_tun.darkened(0.25), 0.0, 0.85)
	var calca := _mat(Color("#5b3b22"), 0.0, 0.9)
	var i_hips := _osso(sk, "hips")
	var i_sp := _osso(sk, "spine")
	var i_sp2 := _osso(sk, "spine2")
	var i_head := _osso(sk, "head")
	if tier > 0:
		# túnica do peito, cinto de couro com fivela dourada e saiote
		var t1 := _p_rig(raiz, L, sk, i_sp2, Vector3(0, -0.02, 0))
		if t1 != null:
			_forma(t1, _caixa_m(0.40, 0.36, 0.27), Vector3.ZERO, tun)
			if tier == 2:
				_forma(t1, _caixa_m(0.07, 0.3, 0.015), Vector3(0, -0.01, 0.14), couro_c)
				for k in 4:
					_forma(t1, _caixa_m(0.12, 0.012, 0.012), Vector3(0, 0.11 - k * 0.075, 0.147), couro)
			if tier >= 3:
				_forma(t1, _caixa_m(0.31, 0.21, 0.05), Vector3(0, 0.05, 0.14), aco_b)
				_forma(t1, _caixa_m(0.05, 0.075, 0.02), Vector3(0, 0.05, 0.17), ouro)
				_forma(t1, _caixa_m(0.075, 0.025, 0.02), Vector3(0, 0.035, 0.17), ouro)
		var cinto := _p_rig(raiz, L, sk, i_sp, Vector3(0, -0.03, 0))
		if cinto != null:
			_forma(cinto, _caixa_m(0.41, 0.065, 0.285), Vector3.ZERO, couro)
			_forma(cinto, _caixa_m(0.07, 0.07, 0.03), Vector3(0, 0, 0.148), ouro)
		if tier >= 1:
			var sai := _p_rig(raiz, L, sk, i_hips, Vector3(0, -0.04, 0))
			if sai != null:
				_forma(sai, _caixa_m(0.40, 0.2, 0.27), Vector3.ZERO, tun_e)
				_forma(sai, _caixa_m(0.05, 0.2, 0.02), Vector3(0, -0.0, 0.14), ouro if tier >= 3 else couro_c)
	# ombreiras (peça própria): couro, aço ou reais (prata com borda dourada)
	var omb: String = eq["ombreira"]
	if omb != "":
		var cor_omb := _mat_metal(Color("#cfd5dc") if omb != "ombreira_real" else Color("#e6eaee"))
		for lado in ["left", "right"]:
			var ia := _osso(sk, lado + "arm")
			var om := _p_rig(raiz, L, sk, ia, Vector3(0.015, 0.075, 0.0), i_sp2)
			if om == null:
				continue
			if omb == "ombreira_couro":
				_forma(om, _esfera_m(), Vector3.ZERO, couro_c, Vector3(0.17, 0.09, 0.17))
			elif omb == "ombreira_aco":
				_forma(om, _esfera_m(), Vector3.ZERO, cor_omb, Vector3(0.19, 0.095, 0.19))
				_forma(om, _esfera_m(), Vector3.ZERO, couro, Vector3(0.12, 0.1, 0.12))
			else:
				_forma(om, _esfera_m(), Vector3.ZERO, cor_omb, Vector3(0.22, 0.11, 0.21))
				_forma(om, _esfera_m(), Vector3(0.015, -0.055, 0.0), aco, Vector3(0.19, 0.09, 0.18))
				_forma(om, _cilindro_m(0.5, 0.5, 0.016), Vector3.ZERO, ouro, Vector3(0.23, 1.0, 0.22))
				_forma(om, _caixa_m(0.04, 0.05, 0.02), Vector3(0.05, 0.045, 0.1), ouro)
	# calças e grevas (peça própria)
	var gre: String = eq["grevas"]
	if gre != "":
		var mg2 := _mat_metal(Color("#cfd5dc") if gre != "grevas_reais" else Color("#e6eaee"), 0.3)
		for lado2 in ["left", "right"]:
			var iu := _osso(sk, lado2 + "upleg")
			var il := _osso(sk, lado2 + "leg")
			var ifoot := _osso(sk, lado2 + "foot")
			_p_seg(raiz, L, sk, iu, il, 0.5, 1.0, _cilindro_m(0.1, 0.082), calca)
			if gre == "calca_couro":
				_p_seg(raiz, L, sk, il, ifoot, 0.5, 0.9, _cilindro_m(0.072, 0.06), calca)
			else:
				_p_seg(raiz, L, sk, il, ifoot, 0.5, 0.82, _cilindro_m(0.075, 0.062), mg2)
				var jo := _p_rig(raiz, L, sk, il, Vector3(0, 0.0, 0.055))
				if jo != null:
					_forma(jo, _esfera_m(), Vector3.ZERO, mg2, Vector3(0.17, 0.15, 0.12))
					if gre == "grevas_reais":
						_forma(jo, _esfera_m(), Vector3(0, 0, 0.03), ouro, Vector3(0.05, 0.05, 0.03))
	# braçadeiras vêm com as manoplas
	if eq["luvas"] == "manoplas_ferro":
		for lado5 in ["left", "right"]:
			_p_seg(raiz, L, sk, _osso(sk, lado5 + "forearm"), _osso(sk, lado5 + "hand"), 0.55, 0.62, _cilindro_m(0.062, 0.052), aco)
	# botas (do set ou da armadura completa)
	var botas: String = eq["botas"]
	if botas != "":
		var c_bota := Color("#5e3d22") if botas != "botas_ligeiras" else Color("#8a6a3a")
		var mb := _mat(c_bota, 0.0, 0.88)
		for lado3 in ["left", "right"]:
			var ift := _osso(sk, lado3 + "foot")
			var bt := _p_rig(raiz, L, sk, ift, Vector3(0, -0.035, 0.06))
			if bt != null:
				_forma(bt, _caixa_m(0.115, 0.1, 0.27), Vector3.ZERO, mb)
				_forma(bt, _caixa_m(0.1, 0.07, 0.09), Vector3(0, -0.01, 0.15), aco if tier >= 3 else mb)
			if botas != "":
				_p_seg(raiz, L, sk, _osso(sk, lado3 + "leg"), ift, 0.78, 0.4, _cilindro_m(0.07, 0.066), mb)
	# luvas
	var luvas: String = eq["luvas"]
	if luvas != "":
		var mg := _mat(Color("#2b4584") if tier >= 2 else Color("#5e3d22"), 0.0, 0.85)
		for lado4 in ["left", "right"]:
			var ih := _osso(sk, lado4 + "hand")
			var imid := _osso(sk, lado4 + "handmiddle1")
			if imid >= 0:
				_p_seg(raiz, L, sk, ih, imid, 0.55, 1.5, _esfera_m(), mg)
			else:
				var g := _p_rig(raiz, L, sk, ih, Vector3(0, -0.04, 0))
				if g != null:
					_forma(g, _esfera_m(), Vector3.ZERO, mg, Vector3(0.1, 0.12, 0.09))
	# capacete
	var cap: String = eq["capacete"]
	if cap != "":
		var h := _p_rig(raiz, L, sk, i_head, Vector3(0, 0.1, 0.0))
		if h != null:
			if cap == "capuz_couro":
				_forma(h, _esfera_m(), Vector3(0, 0.005, -0.005), couro_c, Vector3(0.34, 0.3, 0.35))
			else:
				_forma(h, _esfera_m(), Vector3(0, 0.02, -0.005), aco_b, Vector3(0.345, 0.33, 0.36))
				_forma(h, _caixa_m(0.2, 0.15, 0.04), Vector3(0, -0.04, 0.15), couro)
				_forma(h, _caixa_m(0.2, 0.025, 0.045), Vector3(0, 0.035, 0.155), _mat(Color(0.03, 0.03, 0.04)))
				_forma(h, _cilindro_m(0.0, 0.035, 0.2), Vector3(0, 0.2, -0.02), aco_b, Vector3.ONE, Vector3(-0.25, 0, 0))
				if cap == "elmo_alado":
					for sd in [-1.0, 1.0]:
						_forma(h, _caixa_m(0.02, 0.14, 0.15), Vector3(0.18 * sd, 0.09, -0.03), ouro, Vector3.ONE, Vector3(0, 0, -0.5 * sd))
	heroi.set_meta("arm_pecas", L)

func _bone_mundo(sk: Skeleton3D, i: int) -> Vector3:
	return sk.to_global(sk.get_bone_global_pose(i).origin)

func _armadura_tick() -> void:
	if heroi == null or not heroi.has_meta("arm_pecas"):
		return
	var bas: Basis = heroi.global_transform.basis.orthonormalized()
	var zf: Vector3 = bas.z
	for p in (heroi.get_meta("arm_pecas") as Array):
		var no: Node3D = p["no"]
		if not is_instance_valid(no) or not no.is_inside_tree():
			continue
		var sk: Skeleton3D = p["sk"]
		if p["tipo"] == "rig":
			var pos := _bone_mundo(sk, int(p["b"]))
			var off: Vector3 = p["off"]
			var fora := bas.x
			if int(p["ref"]) >= 0:
				var d := pos - _bone_mundo(sk, int(p["ref"]))
				fora = bas.x * (1.0 if bas.x.dot(d) >= 0.0 else -1.0)
			no.global_transform = Transform3D(bas, pos + fora * off.x + bas.y * off.y + bas.z * off.z)
		else:
			var a := _bone_mundo(sk, int(p["a"]))
			var b := _bone_mundo(sk, int(p["b"]))
			var v := b - a
			var ln := v.length()
			if ln < 0.001:
				continue
			var y := v / ln
			var x := y.cross(zf)
			if x.length() < 0.01:
				x = bas.x
			x = x.normalized()
			var z := x.cross(y).normalized()
			no.global_transform = Transform3D(Basis(x, y, z), a + v * float(p["f"]))
			(p["mi"] as Node3D).scale = Vector3(1.0, ln * float(p["lf"]), 1.0)

# ------------------------------------------------------------ materiais e primitivas
func _mat(c: Color, emis: float = 0.0, rug: float = 0.85) -> StandardMaterial3D:
	var k := "%s_%s_%s" % [c.to_html(true), emis, rug]
	if mats.has(k):
		return mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rug
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[k] = m
	return m

func _mi(pai: Node3D, mesh: Mesh, pos: Vector3, c: Color, emis: float = 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.material_override = _mat(c, emis)
	pai.add_child(m)
	return m

func _caixa(pai: Node3D, tam: Vector3, pos: Vector3, c: Color, emis: float = 0.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return _mi(pai, b, pos, c, emis)

func _esf(pai: Node3D, r: float, pos: Vector3, c: Color, emis: float = 0.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	return _mi(pai, s, pos, c, emis)

func _cil(pai: Node3D, rt: float, rb: float, h: float, pos: Vector3, c: Color, emis: float = 0.0) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.top_radius = rt
	s.bottom_radius = rb
	s.height = h
	s.radial_segments = 12
	return _mi(pai, s, pos, c, emis)

func _pivo(pai: Node3D, nome: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	n.position = pos
	pai.add_child(n)
	return n

func _quad(tam: Vector2, c: Color, prio: int) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = tam
	var m := MeshInstance3D.new()
	m.mesh = q
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color = c
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mt.billboard_keep_scale = true
	mt.no_depth_test = true
	mt.render_priority = prio
	if c.a < 1.0:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _barra(larg: float) -> Node3D:
	var b := Node3D.new()
	var f := _quad(Vector2(larg + 0.06, 0.14), Color(0, 0, 0, 0.85), 1)
	f.name = "fundo"
	b.add_child(f)
	var v := _quad(Vector2(larg, 0.09), Color(0.78, 0.1, 0.1), 2)
	v.name = "vida"
	b.add_child(v)
	b.set_meta("larg", larg)
	return b

func _barra_set(b: Node3D, frac: float) -> void:
	var larg: float = b.get_meta("larg")
	frac = clampf(frac, 0.0, 1.0)
	var v: Node3D = b.get_node("vida")
	v.scale = Vector3(maxf(frac, 0.001), 1, 1)
	v.position.x = -larg * (1.0 - frac) / 2.0

func _etiqueta(texto: String, tam: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tam
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = c
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 1)
	return l

func _coletar(no: Node, saida: Array) -> void:
	for f in no.get_children():
		if f is MeshInstance3D:
			saida.append(f)
		_coletar(f, saida)

func _overlay(no: Node3D, ativo: bool) -> void:
	var ms: Array = no.get_meta("meshes", [])
	for m in ms:
		(m as MeshInstance3D).material_overlay = mat_flash if ativo else null

# ------------------------------------------------------------ mapa (terreno, árvores, casas)
const CH_MAPA := 20
const VIS_MAPA := 88.0

# Como _mm, mas separa as instâncias em blocos de 20x20 tiles: o que está fora da tela ou longe demais nem é desenhado.
func _mm_chunks(mesh: Mesh, tfs: Array, cols: Array, sombra: bool, mat: Material = null) -> Node3D:
	var raiz := Node3D.new()
	var grupos := {}
	for i in tfs.size():
		var o: Vector3 = (tfs[i] as Transform3D).origin
		var key := Vector2i(int(maxf(o.x, 0.0)) / CH_MAPA, int(maxf(o.z, 0.0)) / CH_MAPA)
		if not grupos.has(key):
			grupos[key] = []
		(grupos[key] as Array).append(i)
	for key in grupos:
		var idx: Array = grupos[key]
		var ctr := Vector3((key.x + 0.5) * CH_MAPA, 0.0, (key.y + 0.5) * CH_MAPA)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = idx.size()
		for j in idx.size():
			var tf: Transform3D = tfs[idx[j]]
			tf.origin -= ctr
			mm.set_instance_transform(j, tf)
			mm.set_instance_color(j, cols[idx[j]])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.position = ctr
		inst.material_override = mat if mat != null else mat_vc
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.visibility_range_end = VIS_MAPA
		raiz.add_child(inst)
	return raiz

func _mm(mesh: Mesh, tfs: Array, cols: Array, sombra: bool, mat: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = tfs.size()
	for i in tfs.size():
		mm.set_instance_transform(i, tfs[i])
		mm.set_instance_color(i, cols[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat if mat != null else mat_vc
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return inst

# Material do chão: cor por tile + textura de pedra/terra (triplanar no mundo) + relevo, para um aspecto sujo e sombrio.
func _mat_chao() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.96
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.035
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var gr := Gradient.new()
	gr.set_color(0, Color(0.45, 0.45, 0.45))
	gr.set_color(1, Color(1.0, 1.0, 1.0))
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.color_ramp = gr
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.45, 0.45, 0.45)
	var nn := FastNoiseLite.new()
	nn.frequency = 0.05
	var nt := NoiseTexture2D.new()
	nt.noise = nn
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	m.normal_enabled = true
	m.normal_texture = nt
	m.normal_scale = 0.9
	return m

func _checar_mapa() -> void:
	var t0 := Time.get_ticks_msec()
	_checar_mapa_i()
	if Time.get_ticks_msec() - t0 > 50:
		print("[tempo] montar mapa 3D: ", Time.get_ticks_msec() - t0, " ms")

func _checar_mapa_i() -> void:
	var regs: Array = jogo.regs
	var mp: Array = jogo.mapa
	var ch := "%s_%d_%d_%d" % [str(jogo.wseed), regs.size(), mp.size(), jogo.regs_v]
	if ch == chave_mapa:
		return
	chave_mapa = ch
	_montar_mapa()

func _montar_mapa() -> void:
	if raiz_mapa != null:
		raiz_mapa.queue_free()
	raiz_mapa = Node3D.new()
	add_child(raiz_mapa)
	var mapa: Array = jogo.mapa
	var tf: Array = []
	var cores: Array = []
	var arv: Array = []
	var pedras_tf: Array = []
	var pedras_cr: Array = []
	var tufo_tf: Array = []
	var tufo_cr: Array = []
	ruido_mapa = FastNoiseLite.new()
	ruido_mapa.seed = 7
	ruido_mapa.frequency = 0.05
	for y in MH:
		for x in MW:
			var h: int = ((x * 73856093) ^ (y * 19349663)) & 255
			var topo := 0.0
			var c := Color.BLACK
			if not jogo.acessivel(x, y):
				c = Color(0.02, 0.018, 0.035)
				topo = 1.6 + float(h % 5) * 0.2
			else:
				var t: int = mapa[y][x]
				var bm: String = jogo.bioma_em(x, y)
				var pal: Array = Data.PAL[bm]
				c = Color(pal[0] if t == 1 else pal[mini(t, 6)])
				# visual sombrio (estilo Diablo): cores sujas e escuras, manchas grandes de variação
				var mancha: float = ruido_mapa.get_noise_2d(float(x) * 2.0, float(y) * 2.0)
				c = c.darkened(0.38 + float(h) / 255.0 * 0.18 - mancha * 0.25)
				c = c.lerp(Color(0.26, 0.23, 0.2), 0.3)
				if t == 5:
					c = Color(0.34, 0.31, 0.28).darkened(float(h % 48) / 255.0 + 0.05 - mancha * 0.2)
				elif t == 4:
					c = Color(0.3, 0.23, 0.16).darkened(float(h % 40) / 255.0 - mancha * 0.15)
				if t == 2:
					topo = -0.3
				elif t == 4:
					topo = 0.12
				elif t == 5:
					topo = 0.02
				else:
					topo = float(h % 7) * 0.006
				if t >= 7:
					# masmorra: piso de pedra escura (7) e paredes baixas (8)
					c = (Color(0.3, 0.27, 0.3) if t == 7 else Color(0.11, 0.09, 0.13)).darkened(float(h % 40) / 255.0 - mancha * 0.15)
					topo = 0.0 if t == 7 else 1.3
				if t == 0 and h % 3 != 0 and Vector2(x - Data.VX, y - Data.VY).length() > 19.0:
					for q in 2:
						var hq: int = (h * (q + 3)) & 255
						var ts := 0.7 + float(hq % 6) * 0.15
						var tb := Basis.from_scale(Vector3(ts, ts * 1.4, ts)).rotated(Vector3.UP, float(hq) * 0.05)
						tufo_tf.append(Transform3D(tb, Vector3(x + 0.15 + float(hq % 7) * 0.12, topo + 0.1, y + 0.15 + float(hq % 5) * 0.16)))
						var gc := Color(pal[0]).lightened(0.05).lerp(Color(0.2, 0.4, 0.15), 0.5).darkened(0.25 + float(hq % 4) * 0.04)
						if hq % 23 == 0:
							gc = Color(0.7, 0.6, 0.2)
						tufo_cr.append(gc)
				if t == 1:
					arv.append([x, y, h, Color(pal[1]).darkened(0.35)])
				elif (t == 0 or t == 3) and h % 19 == 0 and Vector2(x - Data.VX, y - Data.VY).length() > 25.0:
					var rs := 0.18 + float(h % 7) * 0.05
					pedras_tf.append(Transform3D(Basis.from_scale(Vector3(rs * 1.4, rs, rs * 1.1)).rotated(Vector3.UP, float(h) * 0.1), Vector3(x + 0.5 + float(h % 5) * 0.06, rs * 0.4 + topo, y + 0.5)))
					pedras_cr.append(Color(0.36, 0.34, 0.32).darkened(float(h % 30) / 255.0))
			var alt := topo + 1.0
			tf.append(Transform3D(Basis.from_scale(Vector3(1.0, alt, 1.0)), Vector3(x + 0.5, topo - alt / 2.0, y + 0.5)))
			cores.append(c)
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1, 1, 1)
	raiz_mapa.add_child(_mm_chunks(caixa, tf, cores, false, _mat_chao()))
	var tufo := CylinderMesh.new()
	tufo.top_radius = 0.0
	tufo.bottom_radius = 0.07
	tufo.height = 0.3
	tufo.radial_segments = 4
	raiz_mapa.add_child(_mm_chunks(tufo, tufo_tf, tufo_cr, false))
	var pedra := SphereMesh.new()
	pedra.radius = 0.5
	pedra.height = 1.0
	pedra.radial_segments = 6
	pedra.rings = 3
	raiz_mapa.add_child(_mm_chunks(pedra, pedras_tf, pedras_cr, true))
	# árvores: tronco + duas copas cônicas
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.08
	tronco.bottom_radius = 0.12
	tronco.height = 0.8
	tronco.radial_segments = 8
	var cp := CylinderMesh.new()
	cp.top_radius = 0.0
	cp.bottom_radius = 0.5
	cp.height = 1.0
	cp.radial_segments = 8
	var tf_t: Array = []
	var cr_t: Array = []
	var tf_c: Array = []
	var cr_c: Array = []
	for a in arv:
		var ax: int = a[0]
		var ay: int = a[1]
		var h2: int = a[2]
		var col: Color = a[3]
		var jx := (float(h2 % 13) / 13.0 - 0.5) * 0.3
		var jz := (float(floori(h2 / 3.0) % 11) / 11.0 - 0.5) * 0.3
		var s := 0.8 + float(h2 % 5) * 0.1
		var base := Vector3(ax + 0.5 + jx, 0.0, ay + 0.5 + jz)
		tf_t.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), base + Vector3(0, 0.4 * s, 0)))
		cr_t.append(Color("#4a2f1a"))
		var cc := col.darkened(float(h2 % 4) * 0.06)
		tf_c.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), base + Vector3(0, 1.1 * s, 0)))
		cr_c.append(cc)
		tf_c.append(Transform3D(Basis.from_scale(Vector3(s * 0.7, s * 0.7, s * 0.7)), base + Vector3(0, 1.65 * s, 0)))
		cr_c.append(cc.lightened(0.08))
	raiz_mapa.add_child(_mm_chunks(tronco, tf_t, cr_t, true))
	raiz_mapa.add_child(_mm_chunks(cp, tf_c, cr_c, true))
	_montar_casas()
	_montar_portais()

# portais das masmorras: roxo no mundo (entrada) e azul dentro (saída)
func _montar_portais() -> void:
	for r in jogo.regs:
		var k := int(r["k"])
		for lado in 2:
			var tl: Vector2i = jogo.masm_entrada(k) if lado == 0 else jogo.masm_saida(k)
			var no := Node3D.new()
			no.position = Vector3(tl.x + 0.5, 0.0, tl.y + 0.5)
			var an := MeshInstance3D.new()
			var tor := TorusMesh.new()
			tor.inner_radius = 0.55
			tor.outer_radius = 0.85
			an.mesh = tor
			an.rotation.x = PI / 2.0
			an.position.y = 1.0
			var cor := Color("#a35cff") if lado == 0 else Color("#5cc8ff")
			var mt := StandardMaterial3D.new()
			mt.albedo_color = cor
			mt.emission_enabled = true
			mt.emission = cor
			mt.emission_energy_multiplier = 2.0
			an.material_override = mt
			no.add_child(an)
			var luz := OmniLight3D.new()
			luz.light_color = cor
			luz.omni_range = 4.0
			luz.position.y = 1.0
			no.add_child(luz)
			var et := _etiqueta(("%s — E: entrar" % jogo.masm_nome(k)) if lado == 0 else ("Saída de %s — E" % jogo.masm_nome(k)), 36, cor)
			et.position.y = 2.2
			no.add_child(et)
			raiz_mapa.add_child(no)

func _peca_vila(nome: String) -> Node3D:
	var cam := "res://modelos/vila/%s.gltf" % nome
	if not ResourceLoader.exists(cam):
		return null
	var ps = load(cam)
	if not (ps is PackedScene):
		return null
	return (ps as PackedScene).instantiate() as Node3D

func _fade_mats(no: Node, lista: Array) -> void:
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is StandardMaterial3D:
				var d: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
				d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.set_surface_override_material(i, d)
				lista.append(d)

func _ponha(pai: Node3D, nome: String, pos: Vector3, rot_y: float, esc: Vector3, lista: Array) -> Node3D:
	var n := _peca_vila(nome)
	if n == null:
		return null
	n.position = pos
	n.rotation.y = rot_y
	n.scale = esc
	pai.add_child(n)
	_fade_mats(n, lista)
	return n

func _montar_casas() -> void:
	casas.clear()
	tochas.clear()
	_poco(Vector3(VX - 3.4, 0, VY - 0.6))
	for c in Data.CASAS:
		var cx: float = float(c[0])
		var cy: float = float(c[1])
		var w: float = float(c[2])
		var h: float = float(c[3])
		var nome: String = c[4]
		var no := Node3D.new()
		raiz_mapa.add_child(no)
		var mats_casa: Array = []
		var tijolo: bool = nome == "Templo" or nome == "Ferreiro"
		var reta := "Wall_UnevenBrick_Straight" if tijolo else "Wall_Plaster_Straight"
		var porta := "Wall_UnevenBrick_Door_Round" if tijolo else "Wall_Plaster_Door_Round"
		var janela := "Wall_UnevenBrick_Window_Wide_Round" if tijolo else "Wall_Plaster_Window_Wide_Flat"
		var nx := maxi(2, int(round(w / 1.4)))
		var nz := maxi(2, int(round(h / 1.4)))
		var sx := w / (2.0 * nx)
		var sz := h / (2.0 * nz)
		var sy := 0.62
		var mx := cx + w / 2.0
		var mz := cy + h / 2.0
		# miolo escuro (impede ver o céu pelas janelas)
		var mio := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w - 0.3, 2.0, h - 0.3)
		mio.mesh = bm
		mio.position = Vector3(mx, 1.0, mz)
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color("#2a1c12")
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mio.material_override = mm
		mats_casa.append(mm)
		no.add_child(mio)
		var meio := nx / 2
		for i in nx:
			var px := cx + sx * (2.0 * i + 1.0)
			# frente (sul, +z): porta no meio
			var fr := porta if i == meio else (janela if (nome != "Sua casa" or i != 0) else reta)
			_ponha(no, fr, Vector3(px, 0, cy + h), 0.0, Vector3(sx, sy, sx), mats_casa)
			# fundo (norte)
			_ponha(no, janela if i == meio else reta, Vector3(px, 0, cy), PI, Vector3(sx, sy, sx), mats_casa)
		for j in nz:
			var pz := cy + sz * (2.0 * j + 1.0)
			_ponha(no, janela if j == nz / 2 else reta, Vector3(cx, 0, pz), -PI / 2.0, Vector3(sz, sy, sz), mats_casa)
			_ponha(no, janela if j == nz / 2 else reta, Vector3(cx + w, 0, pz), PI / 2.0, Vector3(sz, sy, sz), mats_casa)
		for k in [Vector2(cx, cy), Vector2(cx + w, cy), Vector2(cx, cy + h), Vector2(cx + w, cy + h)]:
			_ponha(no, "Corner_Exterior_Brick" if tijolo else "Corner_Exterior_Wood", Vector3(k.x, 0, k.y), 0.0, Vector3(1.0, sy, 1.0), mats_casa)
		# telhado: 6x6 tem ~8.2 x 8.0 e começa na altura das paredes
		var tel := _ponha(no, "Roof_RoundTiles_6x6", Vector3(mx, 3.0 * sy, mz), 0.0, Vector3((w + 1.0) / 8.24, 0.42, (h + 1.0) / 8.0), mats_casa)
		if tel != null and tijolo:
			_ponha(no, "Prop_Chimney", Vector3(cx + w * 0.75, 3.0 * sy, cy + h * 0.35), 0.0, Vector3(0.5, 0.6, 0.5), mats_casa)
		var et := _etiqueta(nome, 40, Color("#e8d9a8"))
		et.position = Vector3(mx, 3.4, mz)
		no.add_child(et)
		casas.append({"mats": mats_casa, "x": cx, "y": cy, "w": w, "h": h})
		_tocha(Vector3(cx + w / 2.0 - 1.25, 0, cy + h + 0.25))
		# cerca e carroça
		if nome == "Mercador":
			_ponha(no, "Prop_Wagon", Vector3(cx + w + 1.6, 0, cy + h * 0.5), PI / 2.0 + 0.3, Vector3(0.55, 0.55, 0.55), mats_casa)
		if nome == "Casa" or nome == "Sua casa" or nome == "Ferreiro":
			for fi in 3:
				_ponha(no, "Prop_WoodenFence_Single", Vector3(cx - 0.3 + 1.6 * fi + 0.8, 0, cy + h + 1.4), 0.0, Vector3(0.8, 0.8, 0.8), mats_casa)
		# caixotes
		if nome != "Templo" and nome != "Guilda":
			_ponha(no, "Prop_Crate", Vector3(cx + w - 0.5, 0, cy + h + 0.6), 0.4, Vector3(0.45, 0.45, 0.45), mats_casa)

var vitrine: Node3D = null
var remotos := {}

# Jogadores da rede: aparecem como bonecos com nome e classe.
func _remotos_atualizar() -> void:
	var rd = jogo.rede
	if rd == null:
		return
	var js: Dictionary = rd.jogadores.duplicate()
	if jogo.ao_vivo != null and rd.modo != "cliente":
		for oid in jogo.ao_vivo.outros:
			js["o_" + str(oid)] = jogo.ao_vivo.outros[oid]
	for id in js.keys():
		var j: Dictionary = js[id]
		if not remotos.has(id):
			var no := Node3D.new()
			add_child(no)
			var corpo := _modelo_glb("res://modelos/heroi_%s_mixamo.fbx" % _slug(str(j["cls"])), 1.7) if ResourceLoader.exists("res://modelos/heroi_%s_mixamo.fbx" % _slug(str(j["cls"]))) else null
			if corpo == null:
				corpo = Node3D.new()
				_cil(corpo, 0.22, 0.25, 1.4, Vector3(0, 0.7, 0), Color("#4a90d9"))
				_esf(corpo, 0.2, Vector3(0, 1.55, 0), Color("#d9b48a"))
			no.add_child(corpo)
			var rot := ("%s · %s nv %d" % [str(j["nome"]), str(j["cls"]), int(j["nivel"])]) if j.has("nome") else ("Jogador %s · %s" % [str(id), str(j["cls"])])
			var et := _etiqueta(rot, 32, Color("#9ad8ff"))
			et.position = Vector3(0, 2.2, 0)
			no.add_child(et)
			remotos[id] = {"no": no, "corpo": corpo}
		var r: Dictionary = remotos[id]
		var n3: Node3D = r["no"]
		var alvo := Vector3(float(j["x"]) / Data.T, 0, float(j["y"]) / Data.T)
		var d := alvo - n3.position
		if d.length() > 0.02:
			n3.rotation.y = lerp_angle(n3.rotation.y, atan2(d.x, d.z), 0.3)
		n3.position = n3.position.lerp(alvo, 0.35)
		var c3: Node3D = r["corpo"]
		if c3.has_meta("glb"):
			_anim_glb(c3, "atacar" if float(j["atq"]) > 0.0 else ("defender" if bool(j["def"]) else ("andar" if bool(j["mov"]) else "idle")))
	for id in remotos.keys():
		if not js.has(id):
			(remotos[id]["no"] as Node3D).queue_free()
			remotos.erase(id)
var tochas: Array = []

func _tocha(pos: Vector3) -> void:
	var t := Node3D.new()
	t.position = pos
	raiz_mapa.add_child(t)
	_cil(t, 0.035, 0.05, 1.1, Vector3(0, 0.55, 0), Color("#4a2f1a"))
	var topo := _cil(t, 0.07, 0.04, 0.12, Vector3(0, 1.14, 0), Color("#2a2a2a"))
	topo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fx := Node3D.new()
	fx.position = Vector3(0, 1.0, 0)
	fx.scale = Vector3(0.55, 0.55, 0.55)
	t.add_child(fx)
	_chamas_particulas(fx)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.4, 0.2)
	luz.light_color = Color(1.0, 0.62, 0.28)
	luz.light_energy = 1.4
	luz.omni_range = 4.5
	luz.shadow_enabled = false
	t.add_child(luz)
	tochas.append(luz)

func _poco(pos: Vector3) -> void:
	var w := Node3D.new()
	w.position = pos
	raiz_mapa.add_child(w)
	var anel := _cil(w, 0.62, 0.66, 0.55, Vector3(0, 0.27, 0), Color(0.4, 0.38, 0.36))
	anel.name = "anel"
	_cil(w, 0.5, 0.5, 0.02, Vector3(0, 0.5, 0), Color(0.05, 0.12, 0.2))
	for sx in [-0.55, 0.55]:
		_caixa(w, Vector3(0.09, 1.5, 0.09), Vector3(sx, 1.0, 0), Color("#4a2f1a"))
	_caixa(w, Vector3(1.3, 0.08, 0.08), Vector3(0, 1.62, 0), Color("#4a2f1a"))
	var te := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(1.5, 0.5, 1.1)
	te.mesh = pr
	te.position = Vector3(0, 1.88, 0)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#6b2420")
	mt.roughness = 0.85
	te.material_override = mt
	w.add_child(te)
	_ponha(w, "Prop_Crate", Vector3(0.95, 0, 0.5), 0.5, Vector3(0.35, 0.35, 0.35), [])

func alternar_vitrine() -> void:
	if vitrine != null:
		vitrine.queue_free()
		vitrine = null
		return
	vitrine = Node3D.new()
	add_child(vitrine)
	var ids: Array = Data.MON.keys()
	for i in ids.size():
		var id: String = ids[i]
		var anel := 0 if i < 8 else 1
		var k := i if i < 8 else i - 8
		var n_anel := 8 if anel == 0 else maxi(1, ids.size() - 8)
		var r := 2.3 if anel == 0 else 3.9
		var ang := float(k) / float(n_anel) * TAU + (0.0 if anel == 0 else 0.35)
		var m := _monstro_modelo(id, Data.MON[id])
		if m == null:
			continue
		m.position = Vector3(VX + cos(ang) * r, 0, VY + sin(ang) * r)
		m.rotation.y = -ang - PI / 2.0
		vitrine.add_child(m)
		var et := _etiqueta(str(Data.MON[id]["n"]), 32, Color("#e8d9a8"))
		et.position = m.position + Vector3(0, 2.0, 0)
		vitrine.add_child(et)

func _vitrine_atualizar() -> void:
	var tk := Time.get_ticks_msec() / 1000.0
	for i in tochas.size():
		var l: OmniLight3D = tochas[i]
		l.light_energy = 1.3 + sin(tk * 9.0 + i * 2.1) * 0.18 + sin(tk * 23.0 + i) * 0.1
	if vitrine == null:
		return
	for c in vitrine.get_children():
		if c is Node3D and c.has_meta("glb"):
			_anim_glb(c, "idle")

func _montar_fogueira() -> void:
	var f := Node3D.new()
	f.position = Vector3(VX, 0, VY)
	add_child(f)
	var malha = load("res://modelos/fogueira/campfire.obj") if ResourceLoader.exists("res://modelos/fogueira/campfire.obj") else null
	if malha is Mesh:
		var lenha := MeshInstance3D.new()
		lenha.mesh = malha
		var ml := StandardMaterial3D.new()
		ml.albedo_texture = load("res://modelos/fogueira/texture.jpg")
		ml.roughness = 0.9
		ml.emission_enabled = true
		ml.emission_texture = ml.albedo_texture
		ml.emission_energy_multiplier = 0.5
		lenha.mesh = malha
		lenha.material_override = ml
		lenha.scale = Vector3(0.035, 0.035, 0.035)
		lenha.position = Vector3(0.1, 0.0, -0.05)
		f.add_child(lenha)
	else:
		for i in 3:
			var t := _cil(f, 0.07, 0.07, 0.9, Vector3(0, 0.12, 0), Color("#3a2410"))
			t.rotation = Vector3(PI / 2.0, float(i) * 1.05, 0)
	# anel de pedras
	for i in 10:
		var ang := float(i) / 10.0 * TAU
		var pe := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.24
		pe.mesh = sm
		var mp := StandardMaterial3D.new()
		var tom := 0.34 + 0.07 * float(i % 3)
		mp.albedo_color = Color(tom, tom, tom + 0.03)
		mp.roughness = 1.0
		pe.material_override = mp
		pe.position = Vector3(cos(ang) * 0.62, 0.08, sin(ang) * 0.62)
		pe.scale = Vector3(1.0 + 0.2 * float(i % 2), 0.7, 1.0)
		f.add_child(pe)
	var cores := [Color("#c0481a"), Color("#e67e22"), Color("#f6d35a")]
	for i in 3:
		var ch := _cil(f, 0.0, 0.28 - i * 0.07, 0.9 - i * 0.2, Vector3(0, 0.55 + i * 0.05, 0), cores[i], 2.2)
		ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ch.visible = false
		chamas.append(ch)
	_chamas_particulas(f)

func _chamas_particulas(pai: Node3D) -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.vertex_color_use_as_albedo = true
	mt.albedo_texture = tex
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mt.billboard_keep_scale = true
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32)
	qm.material = mt
	var cores := Gradient.new()
	cores.set_color(0, Color(1.0, 0.9, 0.4, 0.55))
	cores.add_point(0.4, Color(1.0, 0.45, 0.08, 0.4))
	cores.set_color(1, Color(0.4, 0.06, 0.02, 0.0))
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.7))
	curva.add_point(Vector2(0.3, 1.0))
	curva.add_point(Vector2(1, 0.1))
	var chama := CPUParticles3D.new()
	chama.amount = 36
	chama.lifetime = 0.9
	chama.mesh = qm
	chama.position = Vector3(0, 0.18, 0)
	chama.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	chama.emission_sphere_radius = 0.2
	chama.direction = Vector3(0, 1, 0)
	chama.spread = 22.0
	chama.gravity = Vector3(0, 0.6, 0)
	chama.initial_velocity_min = 0.35
	chama.initial_velocity_max = 0.9
	chama.scale_amount_min = 0.6
	chama.scale_amount_max = 1.3
	chama.scale_amount_curve = curva
	chama.color_ramp = cores
	chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(chama)
	var fagulha := CPUParticles3D.new()
	fagulha.amount = 14
	fagulha.lifetime = 1.8
	var bm := BoxMesh.new()
	bm.size = Vector3(0.04, 0.04, 0.04)
	var ms := StandardMaterial3D.new()
	ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ms.albedo_color = Color(1.0, 0.7, 0.2)
	bm.material = ms
	fagulha.mesh = bm
	fagulha.position = Vector3(0, 0.5, 0)
	fagulha.direction = Vector3(0, 1, 0)
	fagulha.spread = 35.0
	fagulha.gravity = Vector3(0, 0.3, 0)
	fagulha.initial_velocity_min = 0.6
	fagulha.initial_velocity_max = 1.4
	fagulha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(fagulha)

func _montar_particulas() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := BoxMesh.new()
	b.size = Vector3(0.09, 0.09, 0.09)
	mm.mesh = b
	mm.instance_count = 300
	part_mm = MultiMeshInstance3D.new()
	part_mm.multimesh = mm
	part_mm.material_override = mat_vc
	part_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part_mm)
	for i in 300:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		mm.set_instance_color(i, Color.WHITE)


# ------------------------------------------------------------ modelos externos (.glb) opcionais
# Se existir res://modelos/heroi_<classe>.glb ou res://modelos/mon_<id>.glb, ele substitui o modelo por primitivas.
func _slug(t: String) -> String:
	return t.to_lower().replace("é", "e").replace("ã", "a").replace("ç", "c").replace("á", "a").replace("í", "i").replace("ó", "o").replace("ú", "u").replace("ê", "e").replace(" ", "_")

func _aabb_rec(n: Node, xf: Transform3D, acc: Array) -> void:
	for f in n.get_children():
		var xf2 := xf
		if f is Node3D:
			xf2 = xf * (f as Node3D).transform
		if f is MeshInstance3D and (f as MeshInstance3D).mesh != null:
			var b: AABB = xf2 * (f as MeshInstance3D).mesh.get_aabb()
			if acc.is_empty():
				acc.append(b)
			else:
				acc[0] = (acc[0] as AABB).merge(b)
		_aabb_rec(f, xf2, acc)

# limites (mín, máx) das posições dos ossos em repouso, no espaço do modelo
func _ossos_rec(n: Node, xf: Transform3D, saida: Array) -> void:
	for f in n.get_children():
		var xf2 := xf
		if f is Node3D:
			xf2 = xf * (f as Node3D).transform
		if f is Skeleton3D:
			var sk := f as Skeleton3D
			for i in sk.get_bone_count():
				var p: Vector3 = xf2 * sk.get_bone_global_rest(i).origin
				if saida.is_empty():
					saida.append(p)
					saida.append(p)
				else:
					saida[0] = Vector3(minf(saida[0].x, p.x), minf(saida[0].y, p.y), minf(saida[0].z, p.z))
					saida[1] = Vector3(maxf(saida[1].x, p.x), maxf(saida[1].y, p.y), maxf(saida[1].z, p.z))
		_ossos_rec(f, xf2, saida)

func _modelo_glb(caminho: String, altura: float, por_ossos: bool = false) -> Node3D:
	if not ResourceLoader.exists(caminho):
		return null
	var ps = load(caminho)
	if not (ps is PackedScene):
		return null
	var inst := (ps as PackedScene).instantiate() as Node3D
	if inst == null:
		return null
	var acc: Array = []
	_aabb_rec(inst, Transform3D.IDENTITY, acc)
	if por_ossos:
		var sb: Array = []
		_ossos_rec(inst, Transform3D.IDENTITY, sb)
		if sb.size() == 2 and (sb[1] as Vector3).y - (sb[0] as Vector3).y > 0.0001:
			# altura medida pelos ossos (patas até a cabeça): o mesh deste modelo vem com a posição do Blender e flutuava
			var mn: Vector3 = sb[0]
			var mx: Vector3 = sb[1]
			var pad := (mx.y - mn.y) * 0.08
			acc = [AABB(mn - Vector3(0, pad * 0.3, 0), (mx - mn) + Vector3(0, pad, 0))]
	var k := 1.0
	var centro := Vector3.ZERO
	var base := 0.0
	if not acc.is_empty():
		var bb: AABB = acc[0]
		if bb.size.y > 0.0001:
			k = altura / bb.size.y
		centro = bb.get_center()
		base = bb.position.y
	inst.scale = Vector3(k, k, k)
	inst.position = Vector3(-centro.x * k, -base * k, -centro.z * k)
	var envo := Node3D.new()
	envo.add_child(inst)
	envo.set_meta("glb", true)
	envo.set_meta("u", 1.0 / maxf(k, 0.0001))
	var aps := inst.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer = null
	if aps.size() > 0:
		ap = aps[0]
	# animações em arquivos separados: <modelo>_andar.glb, _parado, _atacando, _defendendo
	var raiz_nome := caminho.trim_suffix(".glb")
	for tipo in ["parado", "andar", "atacando", "defendendo"]:
		var cam2 := "%s_%s.glb" % [raiz_nome, tipo]
		if not ResourceLoader.exists(cam2):
			continue
		var ps2 = load(cam2)
		if not (ps2 is PackedScene):
			continue
		var tmp := (ps2 as PackedScene).instantiate()
		var aps2 := tmp.find_children("*", "AnimationPlayer", true, false)
		if aps2.size() > 0:
			var ap2: AnimationPlayer = aps2[0]
			var nome_a := ""
			for nm in ap2.get_animation_list():
				if String(nm) != "RESET":
					nome_a = String(nm)
					break
			if nome_a != "":
				if ap == null:
					ap = AnimationPlayer.new()
					inst.add_child(ap)
				var anim: Animation = ap2.get_animation(nome_a).duplicate()
				anim.loop_mode = Animation.LOOP_NONE if tipo == "atacando" or tipo == "defendendo" else Animation.LOOP_LINEAR
				var lib: AnimationLibrary
				if ap.has_animation_library(""):
					lib = ap.get_animation_library("")
				else:
					lib = AnimationLibrary.new()
					ap.add_animation_library("", lib)
				lib.add_animation(tipo, anim)
		tmp.queue_free()
	if caminho.ends_with(".fbx"):
		envo.set_meta("mx", true)
		var ap_fbx := _anim_fbx(inst)
		if ap_fbx != null:
			ap = ap_fbx
	if ap != null:
		envo.set_meta("ap", ap)
	else:
		var sks := inst.find_children("*", "Skeleton3D", true, false)
		if sks.size() > 0:
			var sk: Skeleton3D = sks[0]
			var ossos := {}
			for suf in ["hips", "spine", "spine1", "spine2", "leftupleg", "leftleg", "rightupleg", "rightleg", "leftarm", "leftforearm", "rightarm", "rightforearm", "righthand", "head"]:
				ossos[suf] = _osso(sk, suf)
			if int(ossos["hips"]) >= 0 and int(ossos["leftupleg"]) >= 0:
				envo.set_meta("skel", sk)
				envo.set_meta("ossos", ossos)
	var ms: Array = []
	_coletar(envo, ms)
	envo.set_meta("meshes", ms)
	return envo

# Animações do Mixamo (res://modelos/anim/<nome>.fbx) aplicadas ao esqueleto do herói (só rotações dos ossos).
var _anim_fonte := {}

# Carrega (uma única vez) cada animação do Mixamo e as rotações de repouso do esqueleto dela.
func _anim_fonte_de(tipo: String) -> Dictionary:
	if _anim_fonte.has(tipo):
		return _anim_fonte[tipo]
	var res := {}
	var cam := "res://modelos/anim/%s.fbx" % tipo
	if ResourceLoader.exists(cam):
		var ps = load(cam)
		if ps is PackedScene:
			var tmp := (ps as PackedScene).instantiate()
			var aps := tmp.find_children("*", "AnimationPlayer", true, false)
			var sks2 := tmp.find_children("*", "Skeleton3D", true, false)
			if aps.size() > 0:
				var ap2: AnimationPlayer = aps[0]
				for nm in ap2.get_animation_list():
					if String(nm) != "RESET":
						res["anim"] = ap2.get_animation(nm)
						break
				var rest := {}
				if sks2.size() > 0:
					var sk2: Skeleton3D = sks2[0]
					for i in sk2.get_bone_count():
						rest[String(sk2.get_bone_name(i))] = sk2.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
				res["rest"] = rest
			tmp.queue_free()
	_anim_fonte[tipo] = res
	return res

# Animações do Mixamo (res://modelos/anim/<nome>.fbx) aplicadas ao esqueleto do modelo (só rotações dos ossos).
func _anim_fbx(inst: Node) -> AnimationPlayer:
	var sks := inst.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	var mapa := {}
	for i in sk.get_bone_count():
		mapa[String(sk.get_bone_name(i)).to_lower().replace(":", "_")] = String(sk.get_bone_name(i))
	var sk_path := String(inst.get_path_to(sk))
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	var total := 0
	for tipo in ["parado", "andar", "correr", "atacar", "defender"]:
		var fonte := _anim_fonte_de(tipo)
		if not fonte.has("anim"):
			continue
		var orig: Animation = fonte["anim"]
		var rest_a: Dictionary = fonte.get("rest", {})
		var anim := Animation.new()
		anim.length = orig.length
		anim.loop_mode = Animation.LOOP_NONE if (tipo == "atacar" or tipo == "defender") else Animation.LOOP_LINEAR
		var ok := 0
		for t in orig.get_track_count():
			if orig.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var osso_a := String(orig.track_get_path(t).get_concatenated_subnames())
			var osso := osso_a.to_lower().replace(":", "_")
			if not mapa.has(osso):
				continue
			var nt := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(nt, NodePath("%s:%s" % [sk_path, mapa[osso]]))
			# retarget: troca a pose de repouso do Mixamo pela do modelo (evita partes tortas)
			var dq := Quaternion.IDENTITY
			var i_h := sk.find_bone(mapa[osso])
			if i_h >= 0 and rest_a.has(osso_a):
				var rest_h: Quaternion = sk.get_bone_rest(i_h).basis.orthonormalized().get_rotation_quaternion()
				dq = rest_h * (rest_a[osso_a] as Quaternion).inverse()
			for k in orig.track_get_key_count(t):
				var qk: Quaternion = orig.track_get_key_value(t, k)
				anim.rotation_track_insert_key(nt, orig.track_get_key_time(t, k), (dq * qk).normalized())
			ok += 1
		if ok > 15:
			lib.add_animation(tipo, anim)
			total += 1
	if total < 3:
		ap.queue_free()
		return null
	ap.add_animation_library("", lib)
	inst.add_child(ap)
	return ap

func _peca_escudo(pai: Node3D, malha: Mesh, tam: Vector3, mat: Material, pos: Vector3, rot: Vector3) -> void:
	if malha is BoxMesh:
		(malha as BoxMesh).size = tam
	elif malha is PrismMesh:
		(malha as PrismMesh).size = tam
	elif malha is SphereMesh:
		(malha as SphereMesh).radius = tam.x * 0.5
		(malha as SphereMesh).height = tam.y
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	pai.add_child(mi)

func _armar_mixamo(envo: Node3D) -> void:
	var sks := envo.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk: Skeleton3D = sks[0]
	envo.set_meta("mx", true)
	var u: float = float(envo.get_meta("u", 100.0))
	var aco := StandardMaterial3D.new()
	aco.albedo_color = Color(0.78, 0.8, 0.85)
	aco.metallic = 0.2
	aco.roughness = 0.35
	var couro := StandardMaterial3D.new()
	couro.albedo_color = Color(0.3, 0.18, 0.1)
	couro.roughness = 0.9
	var escudo_m := StandardMaterial3D.new()
	escudo_m.albedo_color = Color(0.45, 0.2, 0.15)
	escudo_m.roughness = 0.7
	var bd := _osso(sk, "righthand")
	if bd >= 0:
		var ba := BoneAttachment3D.new()
		ba.bone_name = sk.get_bone_name(bd)
		sk.add_child(ba)
		var lamina := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.85, 0.012) * u
		lamina.mesh = bm
		lamina.material_override = aco
		lamina.position = Vector3(0, 0.5, 0) * u
		ba.add_child(lamina)
		envo.set_meta("lamina_def", [lamina])
		var guarda := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.2, 0.03, 0.04) * u
		guarda.mesh = gm
		guarda.material_override = couro
		guarda.position = Vector3(0, 0.08, 0) * u
		ba.add_child(guarda)
		envo.set_meta("lamina_def", [lamina, guarda])
	var be := _osso(sk, "leftforearm")
	if be >= 0:
		var bb := BoneAttachment3D.new()
		bb.bone_name = sk.get_bone_name(be)
		sk.add_child(bb)
		# o nó do escudo segue a posição do antebraço, mas a orientação fica presa à do herói (disco sempre em pé)
		var escudo := Node3D.new()
		bb.add_child(escudo)
		var placa := Node3D.new()
		placa.position = Vector3(0, 0, 0.1)
		escudo.add_child(placa)
		var aco_e := StandardMaterial3D.new()
		aco_e.albedo_color = Color(0.62, 0.66, 0.74)
		aco_e.metallic = 0.15
		aco_e.roughness = 0.55
		var borda_m := StandardMaterial3D.new()
		borda_m.albedo_color = Color(0.4, 0.42, 0.48)
		borda_m.metallic = 0.15
		borda_m.roughness = 0.6
		var listra_m := StandardMaterial3D.new()
		listra_m.albedo_color = Color(0.65, 0.12, 0.1)
		listra_m.roughness = 0.6
		var ouro_m := StandardMaterial3D.new()
		ouro_m.albedo_color = Color(0.85, 0.68, 0.2)
		ouro_m.metallic = 0.2
		ouro_m.roughness = 0.35
		# borda de aço (atrás) e corpo do escudo: parte de cima retangular + ponta triangular
		_peca_escudo(placa, BoxMesh.new(), Vector3(0.5, 0.36, 0.05), borda_m, Vector3(0, 0.14, -0.012), Vector3.ZERO)
		_peca_escudo(placa, PrismMesh.new(), Vector3(0.5, 0.36, 0.05), borda_m, Vector3(0, -0.22, -0.012), Vector3(0, 0, PI))
		_peca_escudo(placa, BoxMesh.new(), Vector3(0.44, 0.34, 0.05), aco_e, Vector3(0, 0.14, 0.004), Vector3.ZERO)
		_peca_escudo(placa, PrismMesh.new(), Vector3(0.44, 0.32, 0.05), aco_e, Vector3(0, -0.2, 0.004), Vector3(0, 0, PI))
		# listra vertical vermelha e botão central dourado
		_peca_escudo(placa, BoxMesh.new(), Vector3(0.07, 0.56, 0.012), listra_m, Vector3(0, -0.02, 0.034), Vector3.ZERO)
		_peca_escudo(placa, SphereMesh.new(), Vector3(0.14, 0.14, 0.07), ouro_m, Vector3(0, 0.1, 0.045), Vector3.ZERO)
		# alças de couro atrás do escudo, abraçando o antebraço
		_peca_escudo(placa, BoxMesh.new(), Vector3(0.13, 0.045, 0.1), couro, Vector3(0, 0.1, -0.06), Vector3.ZERO)
		_peca_escudo(placa, BoxMesh.new(), Vector3(0.13, 0.045, 0.1), couro, Vector3(0, -0.08, -0.06), Vector3.ZERO)
		_peca_escudo(placa, BoxMesh.new(), Vector3(0.025, 0.2, 0.025), couro, Vector3(0, 0.01, -0.1), Vector3.ZERO)
		envo.set_meta("escudo", escudo)
		envo.set_meta("esc_sk", sk)
		envo.set_meta("esc_bf", be)
		envo.set_meta("esc_bh", _osso(sk, "lefthand"))

func _osso(sk: Skeleton3D, suf: String) -> int:
	for i in sk.get_bone_count():
		if String(sk.get_bone_name(i)).to_lower().ends_with(suf):
			return i
	return -1

# Gira o osso i em torno de um eixo do modelo (x = lado, y = cima, z = frente), a partir da pose de repouso.
func _girar(no: Node3D, sk: Skeleton3D, i: int, eixo: Vector3, ang: float, eixo2: Vector3 = Vector3.ZERO, ang2: float = 0.0) -> void:
	if i < 0:
		return
	var mundo_eixo: Vector3 = no.global_transform.basis.orthonormalized() * eixo
	var eixo_sk: Vector3 = (sk.global_transform.basis.orthonormalized().inverse() * mundo_eixo).normalized()
	var rest_q: Quaternion = sk.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
	var r := Quaternion(eixo_sk, ang)
	if eixo2 != Vector3.ZERO and absf(ang2) > 0.0001:
		var e2: Vector3 = (sk.global_transform.basis.orthonormalized().inverse() * (no.global_transform.basis.orthonormalized() * eixo2)).normalized()
		r = Quaternion(e2, ang2) * r
	var p := sk.get_bone_parent(i)
	if p < 0:
		sk.set_bone_pose_rotation(i, r * rest_q)
		return
	var gp: Quaternion = sk.get_bone_global_pose(p).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, gp.inverse() * r * gp * rest_q)

# Valor suavizado por chave (evita poses "duras"): aproxima o valor atual do alvo.
func _suave(no: Node3D, chave: String, alvo: float, k: float) -> float:
	var st: Dictionary
	if no.has_meta("st"):
		st = no.get_meta("st")
	else:
		st = {}
		no.set_meta("st", st)
	var v: float = float(st.get(chave, alvo))
	v = lerpf(v, alvo, 1.0 - exp(-k * get_process_delta_time()))
	st[chave] = v
	return v

func _pose_proc(no: Node3D, tipo: String, fase: float, prog: float, anda: bool = false) -> void:
	var sk: Skeleton3D = no.get_meta("skel")
	var b: Dictionary = no.get_meta("ossos")
	var X := Vector3.RIGHT
	var Y := Vector3.UP
	var Z := Vector3.BACK
	var aj: Dictionary = jogo.aj
	var g_ra: float = aj["ra"]
	var g_rf: float = aj["rf"]
	var braco_dz: float = aj["rz"]
	var braco_dy: float = aj["ry"]
	var t := Time.get_ticks_msec() / 1000.0
	var andando := anda or tipo == "andar"
	var s := sin(fase) if andando else 0.0
	var c := cos(fase) if andando else 0.0
	var resp := sin(t * 1.8)
	# pernas e tronco
	_girar(no, sk, b["hips"], Y, _suave(no, "hq", 0.12 * s if andando else 0.0, 12.0))
	_girar(no, sk, b["leftupleg"], X, _suave(no, "lu", 0.75 * s, 16.0))
	_girar(no, sk, b["leftleg"], X, _suave(no, "ll", 0.95 * maxf(0.0, -c * 0.5 + 0.5 * s) if andando else 0.0, 16.0))
	_girar(no, sk, b["rightupleg"], X, _suave(no, "ru", -0.75 * s, 16.0))
	_girar(no, sk, b["rightleg"], X, _suave(no, "rl", 0.95 * maxf(0.0, c * 0.5 - 0.5 * s) if andando else 0.0, 16.0))
	var incl := 0.10 if andando else 0.0
	var tw := 0.0
	var braco_d := 0.0
	var antebr_d := -0.15
	var braco_e := 0.0
	var antebr_e := -0.2
	var k_braco := 14.0
	if tipo == "atacar":
		# 0-0.3 preparar (braço para trás), 0.3-0.6 golpe rápido, 0.6-1 voltar
		if prog < 0.3:
			var e := smoothstep(0.0, 0.3, prog)
			braco_d = lerpf(g_ra, -2.7, e)
			antebr_d = lerpf(g_rf, -1.1, e)
			braco_dz = lerpf(braco_dz, 0.0, e)
			braco_dy = lerpf(braco_dy, 0.0, e)
			tw = lerpf(0.0, -0.6, e)
			incl = -0.05
		elif prog < 0.6:
			var e2 := smoothstep(0.3, 0.6, prog)
			braco_d = lerpf(-2.7, -1.1, e2)
			antebr_d = lerpf(-1.1, -0.4, e2)
			braco_dz = 0.0
			braco_dy = 0.0
			tw = lerpf(-0.6, 0.75, e2)
			incl = lerpf(-0.05, 0.3, e2)
		else:
			var e3 := smoothstep(0.6, 1.0, prog)
			braco_d = lerpf(-1.1, g_ra, e3)
			antebr_d = lerpf(-0.4, g_rf, e3)
			braco_dz = lerpf(0.0, braco_dz, e3)
			braco_dy = lerpf(0.0, braco_dy, e3)
			tw = lerpf(0.75, 0.0, e3)
			incl = lerpf(0.3, 0.08, e3)
		braco_e = -0.5
		antebr_e = -0.6
		k_braco = 34.0
	elif tipo == "defender":
		# escudo (braço esquerdo) levantado na frente do corpo, espada recolhida
		braco_e = -1.35
		antebr_e = -1.5
		braco_d = g_ra
		antebr_d = g_rf
		incl = -0.12
		tw = 0.2
		k_braco = 18.0
	else:
		braco_e = -0.5 * s * 0.8 + 0.05 * resp
		antebr_e = -0.2
		braco_d = g_ra + 0.12 * s + 0.03 * resp
		antebr_d = g_rf - 0.06 * s
	_girar(no, sk, b["spine"], X, _suave(no, "sp", incl + 0.02 * resp, 14.0))
	_girar(no, sk, b["spine1"], Y, _suave(no, "s1", tw + (-0.18 * s if andando and tipo != "atacar" else 0.0), 18.0 if tipo == "atacar" else 12.0))
	_girar(no, sk, b["spine2"], Y, _suave(no, "s2", tw * 0.5, 18.0))
	_girar(no, sk, b["rightarm"], X, _suave(no, "ra", braco_d, k_braco), Z, _suave(no, "rz", braco_dz, k_braco))
	if int(b["righthand"]) >= 0:
		# torção da mão da espada em torno do próprio eixo do osso (ajuste do "pulso invertido")
		var rq: Quaternion = sk.get_bone_rest(int(b["righthand"])).basis.orthonormalized().get_rotation_quaternion()
		sk.set_bone_pose_rotation(int(b["righthand"]), rq * Quaternion(Vector3.UP, _suave(no, "ry", braco_dy, k_braco)))
	_girar(no, sk, b["rightforearm"], X, _suave(no, "rf", antebr_d, k_braco))
	_girar(no, sk, b["leftarm"], X, _suave(no, "la", braco_e, k_braco))
	_girar(no, sk, b["leftforearm"], X, _suave(no, "lf", antebr_e, k_braco))
	_girar(no, sk, b["head"], Y, _suave(no, "hd", -tw * 0.4, 10.0))

# multiplica a velocidade da animação de caminhar (ajuste se os pés deslizarem)
const ANDAR_ESCALA := 2.4
var anda_vel := 110.0

func _anim_glb(no: Node3D, tipo: String, fase: float = 0.0, prog: float = 0.0, anda: bool = false) -> void:
	if no.has_meta("skel"):
		_pose_proc(no, tipo, fase, prog, anda)
		return
	if not no.has_meta("ap"):
		return
	var ap: AnimationPlayer = no.get_meta("ap")
	if ap == null:
		return
	var direto := {"idle": "parado", "andar": "andar", "atacar": "atacar", "defender": "defender"}
	if ap.has_animation(direto[tipo]):
		var nome: String = direto[tipo]
		# um golpe em andamento termina inteiro (não é cortado no meio)
		if ap.current_animation == "atacar" and ap.is_playing() and tipo != "atacar":
			return
		if tipo == "atacar":
			ap.speed_scale = 1.6
			if ap.current_animation != nome or not ap.is_playing():
				ap.play(nome, 0.12)
		else:
			ap.speed_scale = ANDAR_ESCALA * clampf(anda_vel / 110.0, 0.3, 1.2) if tipo == "andar" else 1.0
			if ap.current_animation != nome:
				ap.play(nome, 0.25)
		return
	var chaves := {"idle": ["idle", "stand", "breath", "parado"], "andar": ["walk", "run", "move", "andar"], "atacar": ["attack", "slash", "hit", "punch", "strike", "atacando"], "defender": ["block", "defend", "defender"]}
	var alvo := ""
	for nome in ap.get_animation_list():
		for ch in chaves[tipo]:
			if String(nome).to_lower().contains(ch):
				alvo = String(nome)
				break
		if alvo != "":
			break
	if alvo == "":
		return
	if ap.current_animation != alvo:
		var a := ap.get_animation(alvo)
		if a != null and tipo != "atacar" and a.loop_mode == Animation.LOOP_NONE and not String(alvo).contains("atac"):
			a.loop_mode = Animation.LOOP_LINEAR
		ap.play(alvo, 0.15)

# ------------------------------------------------------------ modelos
func _humano(corpo: Color, pele: Color, perna: Color, comp_robe: bool) -> Node3D:
	var r := Node3D.new()
	var pe := _pivo(r, "pE", Vector3(-0.1, 0.5, 0))
	_caixa(pe, Vector3(0.15, 0.5, 0.15), Vector3(0, -0.25, 0), perna)
	var pd := _pivo(r, "pD", Vector3(0.1, 0.5, 0))
	_caixa(pd, Vector3(0.15, 0.5, 0.15), Vector3(0, -0.25, 0), perna)
	_caixa(r, Vector3(0.42, 0.5, 0.25), Vector3(0, 0.78, 0), corpo)
	_caixa(r, Vector3(0.44, 0.07, 0.27), Vector3(0, 0.56, 0), Color("#3b2a1a"))
	if comp_robe:
		_caixa(r, Vector3(0.46, 0.45, 0.3), Vector3(0, 0.42, 0), corpo.darkened(0.15))
	_esf(r, 0.15, Vector3(0, 1.18, 0), pele)
	var be := _pivo(r, "bE", Vector3(-0.28, 1.0, 0))
	_caixa(be, Vector3(0.11, 0.45, 0.11), Vector3(0, -0.2, 0), corpo.darkened(0.1))
	var bd := _pivo(r, "bD", Vector3(0.28, 1.0, 0))
	_caixa(bd, Vector3(0.11, 0.45, 0.11), Vector3(0, -0.2, 0), corpo.darkened(0.1))
	var arma := _pivo(bd, "arma", Vector3(0, -0.42, 0))
	arma.rotation.x = -1.3
	return r

# Ajusta o material do modelo importado: mantém a textura original e reduz o brilho.
func _tingir(no: Node3D, slug: String, tinte: Color = Color(1, 1, 1)) -> void:
	var base_tex: Texture2D = null
	var norm_tex: Texture2D = null
	var cb := "res://modelos/heroi_%s_base.jpg" % slug
	var cn := "res://modelos/heroi_%s_normal.png" % slug
	if ResourceLoader.exists(cb):
		base_tex = load(cb)
	if ResourceLoader.exists(cn):
		norm_tex = load(cn)
	for mi in no.get_meta("meshes", []):
		var m: MeshInstance3D = mi
		for s in m.mesh.get_surface_count():
			var base: Material = m.get_active_material(s)
			var nm: StandardMaterial3D
			if base is StandardMaterial3D:
				nm = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
			else:
				nm = StandardMaterial3D.new()
			print("Material do heroi: textura do glb=", nm.albedo_texture != null, " | textura de reserva=", base_tex != null)
			if nm.albedo_texture == null and base_tex != null:
				nm.albedo_texture = base_tex
			if nm.normal_texture == null and norm_tex != null:
				nm.normal_enabled = true
				nm.normal_texture = norm_tex
			nm.albedo_color = Color(0.85, 0.85, 0.85)
			nm.metallic = 0.0
			nm.metallic_specular = 0.3
			nm.roughness = 0.85
			nm.emission_enabled = false
			if no.has_meta("mx") and nm.albedo_texture != null:
				nm.albedo_color = Color(1, 1, 1)
				nm.emission_enabled = true
				nm.emission_texture = nm.albedo_texture
				nm.emission_energy_multiplier = 0.45
			if tinte != Color(1, 1, 1) and nm.albedo_texture == null:
				nm.albedo_color = tinte.darkened(0.3)
			nm.rim_enabled = true
			nm.rim = 0.2
			nm.rim_tint = 0.5
			m.set_surface_override_material(s, nm)

func _heroi_modelo(cls: String) -> Node3D:
	# prefere o modelo do Mixamo (compatível com as animações); senão usa o .glb antigo
	var cam_mx := "res://modelos/heroi_%s_mixamo.fbx" % _slug(cls)
	# o Mago usa o modelo montado por código (chapéu pontudo, túnica longa e cajado): o FBX do Mixamo dele é um personagem blindado
	var ext := _modelo_glb(cam_mx, 1.7) if (ResourceLoader.exists(cam_mx) and not Data.CONJURADORES.has(cls)) else null
	if ext != null and _slug(cls) == "guerreiro":
		_armar_mixamo(ext)
	if ext == null and not Data.CONJURADORES.has(cls):
		ext = _modelo_glb("res://modelos/heroi_%s.glb" % _slug(cls), 1.7)
	if ext != null:
		_tingir(ext, _slug(cls))
		return ext
	var c: Dictionary = Data.CLASSES[cls]
	var cor := Color(c["cor"])
	var metal := Color("#9aa3ad")
	var pele := Color("#e0b690")
	var r := _humano(cor, pele, cor.darkened(0.5), Data.CONJURADORES.has(cls) or cls == "Clérigo")
	var bd: Node3D = r.get_node("bD")
	var be: Node3D = r.get_node("bE")
	var arma: Node3D = bd.get_node("arma")
	match cls:
		"Guerreiro":
			_caixa(r, Vector3(0.34, 0.2, 0.34), Vector3(0, 1.3, 0), metal)
			_caixa(r, Vector3(0.05, 0.22, 0.24), Vector3(0, 1.47, 0), Color("#a82020"))
			_caixa(r, Vector3(0.18, 0.1, 0.22), Vector3(-0.3, 1.06, 0), metal)
			_caixa(r, Vector3(0.18, 0.1, 0.22), Vector3(0.3, 1.06, 0), metal)
			_caixa(arma, Vector3(0.07, 0.75, 0.035), Vector3(0, -0.4, 0), Color("#d0d8e0"))
			_caixa(arma, Vector3(0.24, 0.05, 0.08), Vector3(0, -0.04, 0), Color("#d8b24a"))
			_caixa(be, Vector3(0.05, 0.4, 0.34), Vector3(-0.1, -0.25, 0.05), Color("#7a5a3a"))
		"Mago":
			_cil(r, 0.22, 0.38, 1.05, Vector3(0, 0.52, 0), cor.darkened(0.05))      # túnica longa até o chão
			_cil(r, 0.27, 0.27, 0.07, Vector3(0, 0.86, 0), Color("#d8b24a"))        # faixa dourada na cintura
			_cil(r, 0.0, 0.21, 0.6, Vector3(0, 1.6, 0), cor.darkened(0.1))          # chapéu pontudo
			_cil(r, 0.36, 0.36, 0.04, Vector3(0, 1.3, 0), cor.darkened(0.25))       # aba do chapéu
			_caixa(r, Vector3(0.14, 0.24, 0.05), Vector3(0, 1.03, 0.13), Color("#e8e8e8"))  # barba
			arma.rotation.x = 0.0
			_cil(arma, 0.025, 0.025, 1.5, Vector3(0, 0.25, 0), Color("#5a3a1a"))
			var cor_orbe := Color(Data.ESCOLAS[jogo.P.get("escola", "fogo")]["cor"])
			_esf(arma, 0.09, Vector3(0, 1.05, 0), cor_orbe, 3.0)
		"Bruxo":
			var cp := Color("#7dff9a")
			_cil(r, 0.22, 0.38, 1.05, Vector3(0, 0.52, 0), Color("#1d1a24"))        # manto negro até o chão
			_cil(r, 0.27, 0.27, 0.06, Vector3(0, 0.86, 0), Color("#5a4a3a"))        # cinto
			_cil(r, 0.0, 0.2, 0.4, Vector3(0, 1.5, 0), Color("#14111a"))            # capuz pontudo
			_esf(r, 0.155, Vector3(0, 1.18, 0.0), Color("#e8e4d0"))                 # rosto de caveira
			_esf(r, 0.035, Vector3(-0.06, 1.2, 0.13), cp, 4.0)                       # olhos de alma
			_esf(r, 0.035, Vector3(0.06, 1.2, 0.13), cp, 4.0)
			_esf(r, 0.07, Vector3(0.0, 0.98, 0.15), cp, 3.0)                        # alma presa no peito
			arma.rotation.x = 0.0
			_cil(arma, 0.025, 0.025, 1.5, Vector3(0, 0.25, 0), Color("#3a3028"))
			_esf(arma, 0.11, Vector3(0, 1.05, 0), Color("#e8e4d0"))                 # caveira no topo do cajado
			_esf(arma, 0.05, Vector3(0, 1.16, 0.06), cp, 4.0)
		"Feiticeiro":
			_cil(r, 0.2, 0.34, 1.0, Vector3(0, 0.5, 0), Color("#4f7a3a"))           # túnica de musgo
			_cil(r, 0.26, 0.26, 0.06, Vector3(0, 0.84, 0), Color("#7a5a2a"))        # cinto de couro
			for fa in 6:
				var an := TAU * float(fa) / 6.0
				_caixa(r, Vector3(0.09, 0.03, 0.14), Vector3(cos(an) * 0.17, 1.38, sin(an) * 0.17), Color("#7bed4a"), 1.0)  # coroa de folhas
			_esf(r, 0.05, Vector3(-0.4, 1.4, 0.0), Color("#a8e063"), 3.0)           # esporos/folhas flutuando
			_esf(r, 0.05, Vector3(0.4, 1.25, 0.0), Color("#c8f0e8"), 3.0)           # vento
			_esf(r, 0.05, Vector3(0.0, 1.6, -0.3), Color("#a8895a"), 2.0)           # pedra
			arma.rotation.x = 0.0
			_cil(arma, 0.03, 0.025, 1.3, Vector3(0, 0.2, 0), Color("#6a4a2a"))      # galho
			_esf(arma, 0.09, Vector3(0, 0.95, 0), Color("#7bed4a"), 3.0)
		"Ladino":
			_caixa(r, Vector3(0.38, 0.16, 0.38), Vector3(0, 1.3, -0.01), cor.darkened(0.4))
			_caixa(r, Vector3(0.42, 0.75, 0.06), Vector3(0, 0.85, -0.17), cor.darkened(0.5))
			_caixa(r, Vector3(0.3, 0.07, 0.04), Vector3(0, 1.2, 0.14), Color.BLACK)
			_caixa(arma, Vector3(0.04, 0.4, 0.03), Vector3(0, -0.2, 0), Color("#d0d8e0"))
			var ae: Node3D = _pivo(be, "arma", Vector3(0, -0.42, 0))
			ae.rotation.x = -1.3
			_caixa(ae, Vector3(0.04, 0.4, 0.03), Vector3(0, -0.2, 0), Color("#d0d8e0"))
		"Clérigo":
			var tor := TorusMesh.new()
			tor.inner_radius = 0.16
			tor.outer_radius = 0.22
			var halo := _mi(r, tor, Vector3(0, 1.55, 0), Color("#ffd86a"), 3.0)
			halo.name = "halo"
			_caixa(r, Vector3(0.44, 0.1, 0.28), Vector3(0, 0.62, 0), Color("#d8c27a"))
			_cil(arma, 0.03, 0.03, 0.8, Vector3(0, -0.15, 0), Color("#6a4a2a"))
			_esf(arma, 0.1, Vector3(0, -0.6, 0), metal)
	var ms: Array = []
	_coletar(r, ms)
	r.set_meta("meshes", ms)
	return r

func _monstro_modelo(id: String, M: Dictionary) -> Node3D:
	# o arquivo "esqueleto_mixamo" na verdade é um zumbi: serve ao zumbi; o esqueleto é feito à mão
	var arq_id := "esqueleto" if id == "zumbi" else id
	var ext: Node3D = null
	if id != "esqueleto":
		var cam_mx := "res://modelos/mon_%s_mixamo.fbx" % arq_id
		ext = _modelo_glb(cam_mx, 1.3) if ResourceLoader.exists(cam_mx) else null
	var base_id := "lobo" if id.begins_with("lobo") else id
	if id == "esqueleto":
		base_id = "-"
	if ext == null and ResourceLoader.exists("res://modelos/mon_%s.fbx" % base_id):
		ext = _modelo_glb("res://modelos/mon_%s.fbx" % base_id, 1.2 if base_id == "lobo" else 1.3, base_id == "lobo")
	if ext == null and id != "esqueleto":
		ext = _modelo_glb("res://modelos/mon_%s.glb" % id, 1.3)
	if ext != null:
		_tingir(ext, "mon_" + id, Color(M["cor"]) if base_id == "lobo" else Color(1, 1, 1))
		ext.name = "corpo"
		return ext
	var forma: String = Data.FORMA.get(id, "hum")
	var col := Color(M["cor"]).darkened(0.1)
	var olho := Color("#ff3a2a")
	var corpo: Node3D
	if forma == "quad":
		corpo = Node3D.new()
		_caixa(corpo, Vector3(0.5, 0.4, 1.0), Vector3(0, 0.55, 0), col)
		_caixa(corpo, Vector3(0.34, 0.3, 0.36), Vector3(0, 0.7, 0.62), col.lightened(0.05))
		_caixa(corpo, Vector3(0.18, 0.14, 0.22), Vector3(0, 0.62, 0.86), col.darkened(0.1))
		_caixa(corpo, Vector3(0.08, 0.14, 0.06), Vector3(-0.1, 0.9, 0.55), col)
		_caixa(corpo, Vector3(0.08, 0.14, 0.06), Vector3(0.1, 0.9, 0.55), col)
		_caixa(corpo, Vector3(0.1, 0.07, 0.04), Vector3(-0.09, 0.76, 0.8), olho, 3.0)
		_caixa(corpo, Vector3(0.1, 0.07, 0.04), Vector3(0.09, 0.76, 0.8), olho, 3.0)
		var cauda := _pivo(corpo, "cauda", Vector3(0, 0.65, -0.5))
		cauda.rotation.x = 0.7
		_caixa(cauda, Vector3(0.09, 0.09, 0.5), Vector3(0, 0, -0.25), col.darkened(0.1))
		var i := 0
		for sx in [-0.17, 0.17]:
			for sz in [-0.35, 0.35]:
				var p := _pivo(corpo, "l%d" % i, Vector3(sx, 0.36, sz))
				_caixa(p, Vector3(0.1, 0.4, 0.1), Vector3(0, -0.18, 0), col.darkened(0.3))
				i += 1
	elif forma == "aranha":
		corpo = Node3D.new()
		var ab := _esf(corpo, 0.32, Vector3(0, 0.4, -0.1), col)
		ab.scale = Vector3(1.0, 0.75, 1.25)
		_esf(corpo, 0.2, Vector3(0, 0.42, 0.3), col.lightened(0.1))
		_caixa(corpo, Vector3(0.07, 0.07, 0.04), Vector3(-0.07, 0.48, 0.48), olho, 3.0)
		_caixa(corpo, Vector3(0.07, 0.07, 0.04), Vector3(0.07, 0.48, 0.48), olho, 3.0)
		for i in 4:
			for lado in [-1.0, 1.0]:
				var p := _pivo(corpo, "l%d_%d" % [i, int(lado)], Vector3(0.2 * lado, 0.4, 0.3 - i * 0.2))
				p.rotation = Vector3(0, (float(i) - 1.5) * 0.35 * lado, -0.6 * lado)
				_caixa(p, Vector3(0.55, 0.05, 0.05), Vector3(0.27 * lado, 0, 0), col.darkened(0.3))
	elif forma == "fantasma":
		corpo = Node3D.new()
		var fa := Color(col.r, col.g, col.b, 0.62)
		_cil(corpo, 0.2, 0.4, 0.95, Vector3(0, 0.85, 0), fa, 0.6)
		_esf(corpo, 0.23, Vector3(0, 1.4, 0), fa, 0.6)
		_caixa(corpo, Vector3(0.1, 0.12, 0.05), Vector3(-0.09, 1.42, 0.2), Color("#c0f0ff"), 4.0)
		_caixa(corpo, Vector3(0.1, 0.12, 0.05), Vector3(0.09, 1.42, 0.2), Color("#c0f0ff"), 4.0)
	else:
		var osso := forma == "esq"
		if osso:
			corpo = _esqueleto_mon()
			corpo.name = "corpo"
			return corpo
		corpo = _humano(col, col.lightened(0.1) if not osso else Color("#e8e4d4"), col.darkened(0.3), false)
		if osso:
			for k in 3:
				_caixa(corpo, Vector3(0.44, 0.03, 0.27), Vector3(0, 0.66 + k * 0.1, 0), Color(0.1, 0.1, 0.12))
			_caixa(corpo, Vector3(0.07, 0.08, 0.05), Vector3(-0.06, 1.2, 0.13), Color.BLACK)
			_caixa(corpo, Vector3(0.07, 0.08, 0.05), Vector3(0.06, 1.2, 0.13), Color.BLACK)
		_caixa(corpo, Vector3(0.07, 0.06, 0.04), Vector3(-0.06, 1.2, 0.14), olho, 3.0)
		_caixa(corpo, Vector3(0.07, 0.06, 0.04), Vector3(0.06, 1.2, 0.14), olho, 3.0)
		var bd: Node3D = corpo.get_node("bD")
		var ar: Node3D = bd.get_node("arma")
		if id in ["orc", "ogro", "troll", "goblin"]:
			_cil(ar, 0.04, 0.09, 0.7, Vector3(0, -0.3, 0), Color("#6a4a2a"))
		elif osso:
			_caixa(ar, Vector3(0.06, 0.6, 0.03), Vector3(0, -0.3, 0), Color("#8a8a8a"))
	corpo.name = "corpo"
	return corpo

# ------------------------------------------------------------ atualização por quadro
func _process(dt: float) -> void:
	if jogo == null:
		return
	var ativo: bool = jogo.tela == "jogo"
	visible = ativo
	if not ativo:
		return
	_checar_mapa()
	var P: Dictionary = jogo.P
	var pp := Vector2(float(P["x"]), float(P["y"])) / float(T)
	_luzes(pp)
	_camera(pp)
	_heroi_atualizar(pp, dt)
	_monstros_atualizar(pp, dt)
	_aliados_atualizar(dt)
	_recursos_atualizar(pp)
	_camp_atualizar()
	_npcs_atualizar()
	_casas_atualizar(pp, dt)
	_vitrine_atualizar()
	_remotos_atualizar()
	_alvo_anel()
	_efeitos()

# ---------- Lua ----------
var lua_luz: DirectionalLight3D
var lua_no: Node3D
var lua_mat: StandardMaterial3D
var lua_halo_mat: StandardMaterial3D
const LUA_AZ := 2.3     # direção da lua no mundo (radianos)
const LUA_EL := 0.62    # altura no céu (radianos)

func _criar_lua() -> void:
	# luz do luar: azulada e suave, só à noite
	lua_luz = DirectionalLight3D.new()
	lua_luz.rotation_degrees = Vector3(-52, rad_to_deg(LUA_AZ), 0)
	lua_luz.light_color = Color(0.6, 0.7, 1.0)
	lua_luz.light_energy = 0.0
	lua_luz.shadow_enabled = false
	lua_luz.light_volumetric_fog_energy = 0.0
	add_child(lua_luz)
	# disco da lua (sem luz/neblina, sempre visível no céu)
	lua_no = Node3D.new()
	add_child(lua_no)
	lua_mat = StandardMaterial3D.new()
	lua_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lua_mat.disable_fog = true
	lua_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lua_mat.albedo_color = Color(0.93, 0.95, 1.0, 0.0)
	var disco := MeshInstance3D.new()
	var es := SphereMesh.new()
	es.radius = 7.0
	es.height = 14.0
	es.radial_segments = 32
	es.rings = 16
	disco.mesh = es
	disco.material_override = lua_mat
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lua_no.add_child(disco)
	# manchas (crateras) mais escuras na frente do disco
	for c in [[-2.2, 1.6, 1.6], [1.8, -1.2, 1.2], [0.6, 2.8, 0.9], [-1.0, -2.6, 1.0]]:
		var cr := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = float(c[2])
		cm.height = float(c[2]) * 2.0
		cr.mesh = cm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.disable_fog = true
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.albedo_color = Color(0.72, 0.78, 0.9, 0.0)
		cr.material_override = mt
		cr.position = Vector3(float(c[0]), float(c[1]), -5.6)
		cr.scale = Vector3(1, 1, 0.12)
		cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cr.set_meta("mt", mt)
		lua_no.add_child(cr)
	# brilho ao redor
	var halo := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 13.0
	hs.height = 26.0
	halo.mesh = hs
	lua_halo_mat = StandardMaterial3D.new()
	lua_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lua_halo_mat.disable_fog = true
	lua_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lua_halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	lua_halo_mat.albedo_color = Color(0.45, 0.55, 0.95, 0.0)
	halo.material_override = lua_halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lua_no.add_child(halo)

func _lua_atualizar(noite: float) -> void:
	var f := clampf((noite - 0.15) / 0.5, 0.0, 1.0)
	lua_luz.light_energy = 0.55 * f
	lua_mat.albedo_color.a = f
	lua_halo_mat.albedo_color.a = 0.18 * f
	for ch in lua_no.get_children():
		if ch.has_meta("mt"):
			(ch.get_meta("mt") as StandardMaterial3D).albedo_color.a = 0.45 * f
	lua_no.visible = f > 0.01
	var dir := Vector3(sin(LUA_AZ) * cos(LUA_EL), sin(LUA_EL), cos(LUA_AZ) * cos(LUA_EL))
	lua_no.position = cam.position + dir * 112.0
	lua_no.look_at(cam.position, Vector3.UP)

var anel_alvo: MeshInstance3D = null

# anel vermelho no chão sob o monstro selecionado
func _alvo_anel() -> void:
	if anel_alvo == null:
		anel_alvo = MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.62
		tm.outer_radius = 0.78
		anel_alvo.mesh = tm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color(1.0, 0.2, 0.15)
		mt.disable_fog = true
		anel_alvo.material_override = mt
		anel_alvo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(anel_alvo)
	var al = jogo.alvo_sel
	anel_alvo.visible = al != null and al["morto"] == 0
	if anel_alvo.visible:
		var pulso := 1.0 + sin(Time.get_ticks_msec() / 160.0) * 0.06
		anel_alvo.position = Vector3(float(al["x"]) / float(T), 0.06, float(al["y"]) / float(T))
		anel_alvo.scale = Vector3(pulso, 1.0, pulso)

func _luzes(pp: Vector2) -> void:
	var noite: float = jogo.noite_v
	var tk := Time.get_ticks_msec() / 1000.0
	sol.light_energy = lerpf(0.3, 0.07, noite)
	sol.light_color = Color(1.0, 0.93, 0.82).lerp(Color(0.45, 0.55, 1.0), noite)
	env.ambient_light_energy = lerpf(0.24, 0.4, noite)
	env.ambient_light_color = Color(0.5, 0.46, 0.58).lerp(Color(0.2, 0.24, 0.42), noite)
	_lua_atualizar(noite)
	tocha.position = Vector3(pp.x, 4.6, pp.y + 1.6)
	tocha.light_energy = 1.35 + sin(tk * 9.0) * 0.07 + sin(tk * 23.0) * 0.04
	luz_fogo.light_energy = 1.3 + sin(tk * 7.0) * 0.2 + sin(tk * 19.0) * 0.12
	for i in chamas.size():
		var ch: Node3D = chamas[i]
		ch.scale = Vector3(1.0 + sin(tk * 11.0 + i) * 0.12, 1.0 + sin(tk * 8.0 + i * 2.0) * 0.18, 1.0 + sin(tk * 10.0 + i) * 0.12)

var zoom_v := 13.0
const QUALIDADE_ALTA := false

var cam_yaw := PI

var pitch_v := 50.0

func _camera(pp: Vector2) -> void:
	var sh: float = jogo.shake
	var alvo := Vector3(pp.x, 0.6, pp.y)
	pitch_v = lerpf(pitch_v, clampf(float(jogo.inclina), 12.0, float(jogo.INCL_MAX)), 0.2)
	var pitch := deg_to_rad(pitch_v)
	zoom_v = lerpf(zoom_v, clampf(float(jogo.zoom), 6.0, float(jogo.ZOOM_MAX)), 0.18)
	var dist := zoom_v
	cam_yaw = lerp_angle(cam_yaw, float(jogo.cam_rumo), 0.25)
	var off := Vector3(-sin(cam_yaw) * cos(pitch), sin(pitch), -cos(cam_yaw) * cos(pitch)) * dist
	var tre := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * sh * 0.35
	cam.position = alvo + off + tre
	cam.look_at(alvo + tre, Vector3.UP)

func _virar(no: Node3D, yaw_alvo: float, dt: float, vel: float) -> void:
	no.rotation.y = lerp_angle(no.rotation.y, yaw_alvo, clampf(dt * vel, 0.0, 1.0))

var aliado_nos: Array = []

# Esqueleto inimigo: ossos finos, caixa torácica, crânio com mandíbula, espada enferrujada e escudo velho
func _esqueleto_mon() -> Node3D:
	var osso := Color("#e6dfc8")
	var osso_e := Color("#bdb398")
	var r := Node3D.new()
	for lado in [-1.0, 1.0]:
		var p := _pivo(r, "pE" if lado < 0.0 else "pD", Vector3(0.1 * lado, 0.52, 0))
		_caixa(p, Vector3(0.07, 0.26, 0.07), Vector3(0, -0.13, 0), osso)
		var joelho := _pivo(p, "j", Vector3(0, -0.26, 0))
		_esf(joelho, 0.05, Vector3.ZERO, osso_e)
		_caixa(joelho, Vector3(0.06, 0.25, 0.06), Vector3(0, -0.13, 0), osso)
		_caixa(joelho, Vector3(0.1, 0.05, 0.17), Vector3(0, -0.27, 0.04), osso_e)
	# bacia, coluna e costelas
	_caixa(r, Vector3(0.3, 0.1, 0.16), Vector3(0, 0.55, 0), osso_e)
	_caixa(r, Vector3(0.05, 0.42, 0.05), Vector3(0, 0.8, -0.02), osso)
	for k in 5:
		var w := 0.34 - absf(float(k) - 1.5) * 0.03
		_caixa(r, Vector3(w, 0.035, 0.2), Vector3(0, 0.7 + k * 0.085, 0.01), osso)
		_caixa(r, Vector3(0.03, 0.05, 0.19), Vector3(-w * 0.5, 0.7 + k * 0.085, 0.01), osso_e)
		_caixa(r, Vector3(0.03, 0.05, 0.19), Vector3(w * 0.5, 0.7 + k * 0.085, 0.01), osso_e)
	_caixa(r, Vector3(0.06, 0.3, 0.03), Vector3(0, 0.88, 0.12), osso_e)
	# ombros e crânio
	_caixa(r, Vector3(0.5, 0.05, 0.07), Vector3(0, 1.12, 0), osso)
	_caixa(r, Vector3(0.05, 0.09, 0.05), Vector3(0, 1.18, 0), osso)
	var cr := _esf(r, 0.15, Vector3(0, 1.32, 0.01), osso)
	cr.scale = Vector3(0.95, 1.0, 1.05)
	_caixa(r, Vector3(0.14, 0.06, 0.13), Vector3(0, 1.2, 0.07), osso_e)
	for dx in [-0.055, 0.055]:
		_caixa(r, Vector3(0.06, 0.07, 0.05), Vector3(dx, 1.34, 0.13), Color(0.04, 0.04, 0.05))
		_esf(r, 0.016, Vector3(dx, 1.34, 0.145), Color("#ffb347"), 4.0)
	_caixa(r, Vector3(0.025, 0.04, 0.03), Vector3(0, 1.29, 0.15), Color(0.04, 0.04, 0.05))
	for dx in [-0.045, -0.015, 0.015, 0.045]:
		_caixa(r, Vector3(0.016, 0.04, 0.02), Vector3(dx, 1.205, 0.15), Color("#f2ecd8"))
	# braços
	var be := _pivo(r, "bE", Vector3(-0.27, 1.1, 0))
	_caixa(be, Vector3(0.05, 0.26, 0.05), Vector3(0, -0.13, 0), osso)
	_caixa(be, Vector3(0.045, 0.24, 0.045), Vector3(0, -0.38, 0), osso_e)
	_caixa(be, Vector3(0.05, 0.32, 0.26), Vector3(-0.07, -0.34, 0.05), Color("#5a4a34"))
	_caixa(be, Vector3(0.06, 0.06, 0.06), Vector3(-0.1, -0.34, 0.05), Color("#8a7a5a"))
	var bd := _pivo(r, "bD", Vector3(0.27, 1.1, 0))
	_caixa(bd, Vector3(0.05, 0.26, 0.05), Vector3(0, -0.13, 0), osso)
	_caixa(bd, Vector3(0.045, 0.24, 0.045), Vector3(0, -0.38, 0), osso_e)
	var arma := _pivo(bd, "arma", Vector3(0, -0.42, 0))
	arma.rotation.x = -1.3
	_caixa(arma, Vector3(0.05, 0.62, 0.02), Vector3(0, -0.34, 0), Color("#8d7c68"))
	_caixa(arma, Vector3(0.16, 0.035, 0.04), Vector3(0, -0.04, 0), Color("#6a5a40"))
	return r

func _esqueleto_aliado() -> Node3D:
	var osso := Color("#e8e4d0")
	var r := _humano(osso, osso, osso.darkened(0.15), false)
	_esf(r, 0.035, Vector3(-0.06, 1.2, 0.13), Color("#7dff9a"), 4.0)
	_esf(r, 0.035, Vector3(0.06, 1.2, 0.13), Color("#7dff9a"), 4.0)
	var arma: Node3D = r.get_node("bD").get_node("arma")
	_caixa(arma, Vector3(0.05, 0.55, 0.03), Vector3(0, -0.3, 0), Color("#b8b8c0"))
	r.scale = Vector3(0.85, 0.85, 0.85)
	return r

func _aliados_atualizar(dt: float) -> void:
	var lst: Array = jogo.aliados
	while aliado_nos.size() > lst.size():
		var n_velho: Node3D = aliado_nos.pop_back()
		n_velho.queue_free()
	while aliado_nos.size() < lst.size():
		var n_novo := _esqueleto_aliado()
		add_child(n_novo)
		aliado_nos.append(n_novo)
	var t := Time.get_ticks_msec() / 1000.0
	for i in lst.size():
		var al: Dictionary = lst[i]
		var no: Node3D = aliado_nos[i]
		no.position = Vector3(float(al["x"]) / float(T), 0.0, float(al["y"]) / float(T))
		no.rotation.y = lerp_angle(no.rotation.y, float(al["yaw"]), clampf(dt * 12.0, 0.0, 1.0))
		var sw := sin(t * 9.0) * 0.6 if al["mov"] else 0.0
		(no.get_node("pE") as Node3D).rotation.x = sw
		(no.get_node("pD") as Node3D).rotation.x = -sw

func _heroi_atualizar(pp: Vector2, dt: float) -> void:
	var P: Dictionary = jogo.P
	var cls: String = P["cls"]
	var chv_h: String = cls + String(P.get("escola", ""))
	if heroi == null or heroi_cls != chv_h:
		if heroi != null:
			heroi.queue_free()
		var th := Time.get_ticks_msec()
		heroi = _heroi_modelo(cls)
		print("[tempo] carregar modelo do heroi: ", Time.get_ticks_msec() - th, " ms")
		heroi_cls = chv_h
		add_child(heroi)
		pant = pp
	_equip_visual(P)
	heroi_yaw = float(P["rumo"])
	pant = pp
	var atq: float = P["atq_t"]
	var al = jogo.alvo_atual
	if atq > 0.0 and al != null:
		var dv := Vector2(float(al["x"]), float(al["y"])) / float(T) - pp
		heroi_yaw = atan2(dv.x, dv.y)
	if jogo.colh != null:
		var cn: Dictionary = jogo.colh["no"]
		var dc := Vector2(float(cn["x"]), float(cn["y"])) / float(T) - pp
		heroi_yaw = atan2(dc.x, dc.y)
	heroi.position = Vector3(pp.x, 0, pp.y)
	_virar(heroi, heroi_yaw, dt, 14.0)
	var mov: bool = P["mov"]
	var an: float = P["anim"]
	var sw := sin(an) * 0.75 if mov else 0.0
	var respira := sin(Time.get_ticks_msec() / 400.0) * 0.03
	anda_vel = float(P.get("vel", 110.0)) if mov else 110.0
	if heroi.has_meta("glb"):
		var def: bool = P.get("def", false)
		_anim_glb(heroi, "atacar" if atq > 0.0 else ("defender" if def else ("andar" if mov else "idle")), an, 1.0 - atq / 0.4, mov)
		_armadura_tick()
		if heroi.has_meta("ap"):
			var esc: Node3D = heroi.get_meta("escudo") if heroi.has_meta("escudo") else null
			if esc != null and esc.is_inside_tree():
				var esk: Skeleton3D = heroi.get_meta("esc_sk")
				var bf: int = heroi.get_meta("esc_bf")
				var bh: int = heroi.get_meta("esc_bh")
				var pos_esc: Vector3 = esc.global_position
				if bh >= 0:
					# meio do antebraço (entre cotovelo e mão)
					pos_esc = esk.to_global((esk.get_bone_global_pose(bf).origin + esk.get_bone_global_pose(bh).origin) * 0.5)
				esc.global_transform = Transform3D(heroi.global_transform.basis.orthonormalized(), pos_esc)
			heroi.position.y = 0.0
			heroi.rotation.x = 0.0
			heroi.rotation.z = 0.0
			_overlay(heroi, float(P["dano_t"]) > 0.0)
			return
		heroi.position.y = absf(sin(an)) * 0.06 if mov else respira * 0.5
		# peso do corpo: inclina para a frente ao andar, balança de leve parado, "afunda" no golpe
		var lean_alvo := 0.0
		if atq > 0.0:
			var fr2 := 1.0 - atq / 0.4
			lean_alvo = 0.22 * sin(clampf(fr2, 0.0, 1.0) * PI)
		elif mov:
			lean_alvo = 0.12
		heroi.rotation.x = lerpf(heroi.rotation.x, lean_alvo, clampf(dt * 8.0, 0.0, 1.0))
		var roll_alvo := sin(an * 0.5) * 0.04 if mov else sin(Time.get_ticks_msec() / 900.0) * 0.012
		heroi.rotation.z = lerpf(heroi.rotation.z, roll_alvo, clampf(dt * 6.0, 0.0, 1.0))
		_overlay(heroi, float(P["dano_t"]) > 0.0)
		return
	(heroi.get_node("pE") as Node3D).rotation.x = sw
	(heroi.get_node("pD") as Node3D).rotation.x = -sw
	(heroi.get_node("bE") as Node3D).rotation.x = -1.4 if P.get("def", false) else -sw * 0.8
	var bd: Node3D = heroi.get_node("bD")
	if atq > 0.0:
		var fr := 1.0 - atq / 0.4
		bd.rotation.x = lerpf(-2.6, 0.5, smoothstep(0.2, 0.7, fr))
	else:
		bd.rotation.x = sw * 0.8 - 0.35 + respira
	heroi.position.y = absf(sin(an)) * 0.07 if mov else respira * 0.5
	var halo: Node3D = heroi.get_node_or_null("halo")
	if halo != null:
		halo.rotation.y += dt * 2.0
		halo.position.y = 1.55 + sin(Time.get_ticks_msec() / 500.0) * 0.03
	_overlay(heroi, float(P["dano_t"]) > 0.0)

func _monstros_atualizar(pp: Vector2, dt: float) -> void:
	var mons: Array = jogo.mons
	for ki in mnos.keys():
		if int(ki) >= mons.size():
			(mnos[ki]["no"] as Node3D).queue_free()
			mnos.erase(ki)
	for i in mons.size():
		var m: Dictionary = mons[i]
		var mp := Vector2(float(m["x"]), float(m["y"])) / float(T)
		var dist := mp.distance_to(pp)
		var reg = mnos.get(i)
		if reg != null and not is_same(reg["ref"], m):
			(reg["no"] as Node3D).queue_free()
			mnos.erase(i)
			reg = null
		if reg == null:
			if dist > 26.0:
				continue
			reg = _criar_monstro(i, m)
		elif dist > 34.0:
			(reg["no"] as Node3D).queue_free()
			mnos.erase(i)
			continue
		_monstro_pose(reg, m, mp, pp, dt)

func _criar_monstro(i: int, m: Dictionary) -> Dictionary:
	var id: String = m["id"]
	var M: Dictionary = Data.MON[id]
	var g: float = M["g"]
	var raiz := Node3D.new()
	add_child(raiz)
	var corpo := _monstro_modelo(id, M)
	corpo.scale = Vector3(g, g, g)
	raiz.add_child(corpo)
	var ms: Array = []
	_coletar(corpo, ms)
	raiz.set_meta("meshes", ms)
	var poca := _cil(raiz, 0.55 * g, 0.55 * g, 0.01, Vector3(0, 0.02, 0), Color(0.3, 0.02, 0.02))
	poca.name = "poca"
	poca.visible = false
	poca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var barra := _barra(0.9 * g)
	barra.position = Vector3(0, 1.75 * g, 0)
	raiz.add_child(barra)
	var rot := _etiqueta(str(M["n"]), 30, Color("#fff2c8"))
	rot.name = "rot"
	rot.position = Vector3(0, 0.2, 0)
	rot.render_priority = 3
	barra.add_child(rot)
	var marca := _caixa(raiz, Vector3(0.14, 0.14, 0.14), Vector3(0, 2.1 * g, 0), Color("#f1c40f"), 2.5)
	marca.rotation = Vector3(0.6, 0.6, 0)
	marca.visible = false
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reg := {"ref": m, "no": raiz, "corpo": corpo, "barra": barra, "marca": marca, "poca": poca, "yaw": randf() * TAU, "an0": 0.0}
	mnos[i] = reg
	return reg

func _monstro_pose(reg: Dictionary, m: Dictionary, mp: Vector2, pp: Vector2, dt: float) -> void:
	var no: Node3D = reg["no"]
	var corpo: Node3D = reg["corpo"]
	var id: String = m["id"]
	var M: Dictionary = Data.MON[id]
	var g: float = M["g"]
	var forma: String = Data.FORMA.get(id, "hum")
	var morto: bool = int(m["morto"]) != 0
	var barra: Node3D = reg["barra"]
	var poca: Node3D = reg["poca"]
	var marca: Node3D = reg["marca"]
	var tk := Time.get_ticks_msec() / 1000.0
	no.position = Vector3(mp.x, 0, mp.y)
	if morto:
		barra.visible = false
		marca.visible = false
		poca.visible = true
		corpo.rotation.z = 1.45
		corpo.position.y = 0.12 * g
		_overlay(no, false)
		return
	poca.visible = false
	corpo.rotation.z = 0.0
	corpo.position.y = 0.0
	barra.visible = true
	_barra_set(barra, float(m["hp"]) / float(M["hp"]))
	var rot_l: Label3D = barra.get_node("rot")
	rot_l.text = "%s  %d/%d" % [M["n"], maxi(0, int(m["hp"])), int(M["hp"])]
	var mis = jogo.mis
	marca.visible = mis != null and str(mis.get("tipo", "cacada")) == "cacada" and bool(mis.get("aceita", true)) and mis["alvo"] == id
	marca.position.y = 2.1 * g + sin(tk * 3.0) * 0.08
	marca.rotation.y += dt * 2.0
	var dv := pp - mp
	if dv.length() < 10.0:
		reg["yaw"] = atan2(dv.x, dv.y)
	corpo.rotation.y = lerp_angle(corpo.rotation.y, float(reg["yaw"]), clampf(dt * 10.0, 0.0, 1.0))
	var an: float = float(m.get("anim", 0.0))
	var movendo: bool = absf(an - float(reg["an0"])) > 0.001
	reg["an0"] = an
	var sw := sin(an) * 0.7 if movendo else 0.0
	var lung := float(m.get("atq_t", 0.0))
	var frente := Vector3(sin(corpo.rotation.y), 0, cos(corpo.rotation.y))
	corpo.position = frente * sin(lung / 0.22 * PI) * 0.35 * g
	# velocidade real do monstro (tiles/s): a animação de andar acompanha o passo, sem deslizar
	var spd_t := 0.0
	if reg.has("mp0") and dt > 0.0:
		spd_t = mp.distance_to(reg["mp0"]) / dt
	reg["mp0"] = mp
	reg["spd"] = lerpf(float(reg.get("spd", 0.0)), spd_t, clampf(dt * 8.0, 0.0, 1.0))
	if corpo.has_meta("glb"):
		_anim_glb(corpo, "atacar" if lung > 0.0 else ("andar" if movendo else "idle"))
		if lung <= 0.0 and movendo and corpo.has_meta("ap"):
			var apm = corpo.get_meta("ap")
			if apm != null:
				(apm as AnimationPlayer).speed_scale = clampf(float(reg["spd"]) / 1.4, 0.5, 3.5)
		elif not movendo and corpo.has_meta("ap"):
			var api = corpo.get_meta("ap")
			if api != null:
				(api as AnimationPlayer).speed_scale = 1.0
	elif forma == "quad":
		for i in 4:
			var l: Node3D = corpo.get_node("l%d" % i)
			l.rotation.x = sw if i % 2 == 0 else -sw
		(corpo.get_node("cauda") as Node3D).rotation.y = sin(tk * 6.0) * 0.4
	elif forma == "aranha":
		for i in 4:
			for lado in [-1, 1]:
				var l: Node3D = corpo.get_node("l%d_%d" % [i, lado])
				l.rotation.z = -0.6 * lado + sin(an * 1.3 + i) * 0.25 * lado * (1.0 if movendo else 0.3)
	elif forma == "fantasma":
		corpo.position.y = 0.25 + sin(tk * 2.5 + float(m["x"])) * 0.12
	else:
		(corpo.get_node("pE") as Node3D).rotation.x = sw
		(corpo.get_node("pD") as Node3D).rotation.x = -sw
		(corpo.get_node("bE") as Node3D).rotation.x = -sw * 0.8
		var bd: Node3D = corpo.get_node("bD")
		if lung > 0.0:
			bd.rotation.x = lerpf(-2.6, 0.5, 1.0 - lung / 0.22)
		else:
			bd.rotation.x = sw * 0.8 - 0.35
	_overlay(no, float(m.get("flash", 0.0)) > 0.0)

func _npcs_atualizar() -> void:
	var tk := Time.get_ticks_msec() / 1000.0
	var P: Dictionary = jogo.P
	for n in jogo._npcs():
		var id: String = n["id"]
		var pos := Vector3(float(n["x"]), 0, float(n["y"]))
		if not npcs.has(id):
			var c := Color(n["cor"])
			var h: Node3D = null
			var cam_npc := "res://modelos/npc_%s_mixamo.fbx" % id
			if ResourceLoader.exists(cam_npc):
				h = _modelo_glb(cam_npc, 1.7)
				if h != null:
					_tingir(h, "npc_" + id)
			if h == null:
				h = _humano(c.darkened(0.2), Color("#e0b690"), c.darkened(0.5), true)
			h.position = pos
			add_child(h)
			var ex := _etiqueta("!", 70, Color("#f1c40f"))
			ex.name = "exc"
			ex.position = Vector3(0, 1.9, 0)
			h.add_child(ex)
			var nome := _etiqueta(String(n["n"]), 28, Color("#e8d9a8"))
			nome.position = Vector3(0, 1.65, 0)
			h.add_child(nome)
			npcs[id] = h
		var no: Node3D = npcs[id]
		if no.has_meta("glb"):
			_anim_glb(no, "idle")
		var dv := Vector2(float(P["x"]), float(P["y"])) / float(T) - Vector2(pos.x, pos.z)
		if dv.length() < 8.0:
			no.rotation.y = lerp_angle(no.rotation.y, atan2(dv.x, dv.y), 0.1)
		no.position.y = sin(tk * 1.8 + pos.x) * 0.015
		var ex2: Label3D = no.get_node("exc")
		var mis = jogo.mis
		ex2.visible = id == "guilda" and mis != null
		if ex2.visible:
			if not bool(mis.get("aceita", true)):
				ex2.text = "!"
			elif int(mis["n"]) >= int(mis["qtd"]):
				ex2.text = "?"
			else:
				ex2.text = "…"
			ex2.position.y = 1.95 + sin(tk * 4.0) * 0.06

func _casas_atualizar(pp: Vector2, dt: float) -> void:
	for c in casas:
		var x: float = c["x"]
		var y: float = c["y"]
		var w: float = c["w"]
		var h: float = c["h"]
		var tapa := pp.x > x - 1.5 and pp.x < x + w + 1.5 and pp.y < y + h + 0.5 and pp.y > y - 8.0
		var alvo := 0.28 if tapa else 1.0
		var ms: Array = c["mats"]
		for mt in ms:
			var sm: StandardMaterial3D = mt
			var cc := sm.albedo_color
			cc.a = lerpf(cc.a, alvo, clampf(dt * 8.0, 0.0, 1.0))
			sm.albedo_color = cc

func _efeitos() -> void:
	# números de dano flutuantes
	var flo: Array = jogo.flo
	while etiquetas.size() < flo.size():
		var l := _etiqueta("", 56, Color.WHITE)
		l.outline_size = 14
		add_child(l)
		etiquetas.append(l)
	for i in etiquetas.size():
		var l: Label3D = etiquetas[i]
		if i < flo.size():
			var f: Dictionary = flo[i]
			var fp: Vector2 = f["p"]
			var v: float = f["v"]
			l.visible = true
			l.text = str(f["t"])
			l.modulate = Color(f["c"])
			l.position = Vector3(fp.x / float(T), 2.0 + v * 0.9, (fp.y + v * 24.0) / float(T))
		else:
			l.visible = false
	# partículas (sangue / faíscas)
	var parts: Array = jogo.parts
	var mm := part_mm.multimesh
	for i in 300:
		if i < parts.size():
			var pt: Dictionary = parts[i]
			var p: Vector2 = pt["p"]
			var vida: float = pt["life"]
			var alt := 0.1 + vida * 1.1
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x / float(T), alt, p.y / float(T))))
			mm.set_instance_color(i, pt["c"])
		else:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


# ===================== RECURSOS COLETÁVEIS =====================
var rnos: Dictionary = {}

func _recurso_modelo(n: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	var corpo := Node3D.new()
	corpo.name = "corpo"
	raiz.add_child(corpo)
	var h: int = (int(float(n["x"])) * 7 + int(float(n["y"])) * 13) & 255
	var tp: String = n["tipo"]
	var bio: String = n["bioma"]
	if tp == "arvore":
		var folha := Color("#3f8a3a")
		if bio == "neve":
			folha = Color("#dce9ef")
		elif bio == "pantano":
			folha = Color("#4c6b3a")
		elif bio == "sombria":
			folha = Color("#1f4a2a")
		var esc := 0.9 + float(h % 5) * 0.1
		_cil(corpo, 0.14 * esc, 0.2 * esc, 1.3 * esc, Vector3(0, 0.65 * esc, 0), Color("#6b4a2a"))
		_cil(corpo, 0.0, 0.85 * esc, 1.3 * esc, Vector3(0, 1.6 * esc, 0), folha)
		_cil(corpo, 0.0, 0.62 * esc, 1.0 * esc, Vector3(0, 2.2 * esc, 0), folha.lightened(0.1))
	elif tp == "minerio":
		var rocha := Color("#7a7a82") if bio != "vulcao" else Color("#3a2a2a")
		var cris := Color("#ffb347") if bio != "neve" else Color("#9fe3ff")
		var e1 := _esf(corpo, 0.55, Vector3(0, 0.3, 0), rocha)
		e1.scale = Vector3(1.2, 0.8, 1.0)
		var e2 := _esf(corpo, 0.35, Vector3(0.45, 0.2, 0.2), rocha.darkened(0.15))
		e2.scale = Vector3(1, 0.8, 1)
		for q in 3:
			var c := _caixa(corpo, Vector3(0.12, 0.35, 0.12), Vector3(-0.2 + q * 0.22, 0.7, 0.05 * q), cris, 1.6)
			c.rotation = Vector3(0.3 * q - 0.3, 0.5 * q, 0.25)
	elif tp == "cacto":
		var verde := Color("#4f8f4a")
		_cil(corpo, 0.16, 0.18, 1.3, Vector3(0, 0.65, 0), verde)
		var b1 := _cil(corpo, 0.1, 0.1, 0.5, Vector3(0.3, 0.8, 0), verde)
		b1.rotation.z = 0.0
		_cil(corpo, 0.1, 0.1, 0.35, Vector3(0.3, 0.55, 0), verde)
		_cil(corpo, 0.1, 0.1, 0.5, Vector3(-0.28, 0.95, 0), verde)
		_esf(corpo, 0.07, Vector3(0, 1.35, 0), Color("#ff6fa5"), 0.4)
	elif tp == "tesouro":
		var osso := Color("#e8e0c8")
		for q in 5:
			var b := _caixa(corpo, Vector3(0.55, 0.08, 0.1), Vector3(-0.2 + q * 0.1, 0.06 + q * 0.03, -0.2 + q * 0.12), osso)
			b.rotation.y = 0.6 * q
		_esf(corpo, 0.2, Vector3(0.15, 0.2, 0.1), osso)
		_caixa(corpo, Vector3(0.28, 0.2, 0.2), Vector3(-0.35, 0.12, 0.25), Color("#b8860b"), 0.8)
	else:
		for q in 5:
			var g := _esf(corpo, 0.2, Vector3(cos(q * 1.3) * 0.28, 0.15, sin(q * 1.3) * 0.28), Color("#4aa04a"))
			g.scale = Vector3(1, 1.2, 1)
		_esf(corpo, 0.07, Vector3(0.1, 0.35, 0.05), Color("#e84a5f"), 0.5)
		_esf(corpo, 0.07, Vector3(-0.15, 0.3, -0.1), Color("#e84a5f"), 0.5)
	var rot := _etiqueta("", 30, Color("#fff2c8"))
	rot.name = "rot"
	rot.position = Vector3(0, 2.0, 0)
	rot.visible = false
	raiz.add_child(rot)
	return raiz

func _recursos_atualizar(pp: Vector2) -> void:
	var nos: Array = jogo.nos
	var agora := Time.get_ticks_msec() / 1000.0
	for ki in rnos.keys():
		if int(ki) >= nos.size():
			(rnos[ki]["no"] as Node3D).queue_free()
			rnos.erase(ki)
	for i in nos.size():
		var n: Dictionary = nos[i]
		var np := Vector2(float(n["x"]), float(n["y"])) / float(T)
		var dist := np.distance_to(pp)
		var reg = rnos.get(i)
		if reg != null and not is_same(reg["ref"], n):
			(reg["no"] as Node3D).queue_free()
			rnos.erase(i)
			reg = null
		if reg == null:
			if dist > 24.0:
				continue
			var no := _recurso_modelo(n)
			no.position = Vector3(np.x, 0, np.y)
			no.rotation.y = float(i) * 1.7
			add_child(no)
			reg = {"ref": n, "no": no}
			rnos[i] = reg
		elif dist > 30.0:
			(reg["no"] as Node3D).queue_free()
			rnos.erase(i)
			continue
		var no3: Node3D = reg["no"]
		var corpo: Node3D = no3.get_node("corpo")
		var vivo: bool = n["vivo"]
		corpo.visible = vivo
		var sh: float = float(n["shake"])
		corpo.rotation.z = sin(agora * 55.0) * sh * 0.25 if sh > 0.0 else 0.0
		var rot: Label3D = no3.get_node("rot")
		var R: Dictionary = Data.RECURSOS[n["tipo"]]
		var colh = jogo.colh
		if vivo and dist < 2.2:
			rot.visible = true
			if colh != null and is_same(colh["no"], n):
				rot.text = "%s... %d%%" % [R["verbo"], int(float(colh["t"]) / float(colh["dur"]) * 100.0)]
			else:
				var sem: bool = R.get("exige", false) and jogo.melhor_ferramenta(R["ferr"]).is_empty()
				rot.text = "E · %s %s%s" % [R["verbo"], R["n"], " (precisa de %s)" % R["ferr"] if sem else ""]
		else:
			rot.visible = false

# ===================== ACAMPAMENTO =====================
var camp_no: Node3D = null

func _camp_atualizar() -> void:
	var c = jogo.camp
	if c == null:
		if camp_no != null:
			camp_no.queue_free()
			camp_no = null
		return
	if camp_no == null:
		camp_no = Node3D.new()
		camp_no.position = Vector3(float(c["x"]) / float(T), 0, float(c["y"]) / float(T))
		add_child(camp_no)
		var prisma := PrismMesh.new()
		prisma.size = Vector3(2.6, 1.7, 2.4)
		var tenda := _mi(camp_no, prisma, Vector3(-1.4, 0.85, -0.6), Color("#cdbb8f"))
		tenda.rotation.y = 0.5
		var porta := _caixa(camp_no, Vector3(0.7, 0.9, 0.05), Vector3(-1.05, 0.45, 0.45), Color("#2a1c12"))
		porta.rotation.y = 0.5
		_cil(camp_no, 0.35, 0.4, 0.12, Vector3(0.9, 0.06, 0.5), Color("#5a4a3a"))
		for q in 3:
			var tr := _cil(camp_no, 0.05, 0.05, 0.7, Vector3(0.9, 0.2, 0.5), Color("#4a3320"))
			tr.rotation = Vector3(PI / 2.0, q * 1.05, 0.5)
		var fogo := Node3D.new()
		fogo.position = Vector3(0.9, 0, 0.5)
		camp_no.add_child(fogo)
		_chamas_particulas(fogo)
		var luz := OmniLight3D.new()
		luz.omni_range = 7.0
		luz.light_color = Color(1.0, 0.6, 0.25)
		luz.light_energy = 1.8
		luz.position = Vector3(0.9, 1.0, 0.5)
		camp_no.add_child(luz)
		var anel := TorusMesh.new()
		anel.inner_radius = Data.R_CAMP - 0.08
		anel.outer_radius = Data.R_CAMP
		var ar := _mi(camp_no, anel, Vector3(0, 0.05, 0), Color("#7bed9f"), 0.8)
		ar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var resta: float = (float(c["fim"]) - Time.get_ticks_msec()) / 1000.0
	camp_no.visible = resta > 0.0 and (resta > 30.0 or int(resta * 3.0) % 2 == 0)
