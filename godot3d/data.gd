class_name Data
# Dados do jogo (regras de D&D 5e simplificadas), iguais à versão web.

const T := 32
const MW := 180
const MH := 180
const VX := 90
const VY := 90
const R_INI := 46.0
const R_REG := 24.0
const SLOTS := [Vector2(0,-60), Vector2(60,0), Vector2(0,60), Vector2(-60,0), Vector2(42,-42), Vector2(42,42), Vector2(-42,42), Vector2(-42,-42)]

const CLASSES := {
	"Guerreiro": {"cor": "#c0392b", "pv": 10, "atr": {"for": 15, "des": 12, "con": 14, "int": 8, "sab": 10, "car": 10}, "mira": "for", "dado": 8, "alc": 1.7, "ca": 16, "arma": "Espada longa 1d8", "f": "Golpe Poderoso (+1 dado, recarga 5s)", "cd": 5.0, "slot": 0},
	"Mago": {"cor": "#6c5ce7", "pv": 6, "atr": {"for": 8, "des": 14, "con": 12, "int": 15, "sab": 12, "car": 10}, "mira": "int", "dado": 10, "alc": 6.0, "ca": 12, "arma": "Raio de Fogo 1d10", "f": "Bola de Fogo (3d6 em área, 1 espaço)", "cd": 2.0, "slot": 1},
	"Ladino": {"cor": "#27ae60", "pv": 8, "atr": {"for": 10, "des": 15, "con": 12, "int": 12, "sab": 10, "car": 13}, "mira": "des", "dado": 6, "alc": 1.6, "ca": 14, "arma": "Adaga 1d6 + furtivo", "f": "Ataque Furtivo (+3d6, recarga 6s)", "cd": 6.0, "slot": 0},
	"Clérigo": {"cor": "#f1c40f", "pv": 8, "atr": {"for": 14, "des": 10, "con": 13, "int": 10, "sab": 15, "car": 12}, "mira": "for", "dado": 6, "alc": 1.7, "ca": 17, "arma": "Maça 1d6+FOR", "f": "Palavra de Cura (1d8+SAB, 1 espaço)", "cd": 1.0, "slot": 1},
}

# hp, ca, atq (bônus), dano [n, faces, fixo], xp, cor, vel, ouro [min,max], g (tamanho)
const MON := {
	"goblin": {"n": "Goblin", "hp": 7, "ca": 15, "atq": 4, "dano": [1,6,2], "xp": 25, "cor": "#6ab04c", "v": 2.2, "ouro": [1,6], "g": 1.0},
	"lobo": {"n": "Lobo", "hp": 11, "ca": 13, "atq": 4, "dano": [2,4,2], "xp": 30, "cor": "#95a5a6", "v": 3.0, "ouro": [0,2], "g": 1.0},
	"esqueleto": {"n": "Esqueleto", "hp": 13, "ca": 13, "atq": 4, "dano": [1,6,2], "xp": 40, "cor": "#ecf0f1", "v": 2.0, "ouro": [2,8], "g": 1.0},
	"orc": {"n": "Orc", "hp": 15, "ca": 13, "atq": 5, "dano": [1,12,3], "xp": 60, "cor": "#3d8b37", "v": 2.2, "ouro": [4,12], "g": 1.0},
	"escorpiao": {"n": "Escorpião Gigante", "hp": 20, "ca": 14, "atq": 5, "dano": [1,8,2], "xp": 70, "cor": "#d35400", "v": 2.4, "ouro": [3,10], "g": 1.0},
	"mumia": {"n": "Múmia", "hp": 58, "ca": 11, "atq": 5, "dano": [2,6,3], "xp": 200, "cor": "#c9b37a", "v": 1.6, "ouro": [10,30], "g": 1.4},
	"lobo_gelo": {"n": "Lobo do Gelo", "hp": 22, "ca": 13, "atq": 5, "dano": [2,4,2], "xp": 75, "cor": "#aee6ff", "v": 3.0, "ouro": [2,8], "g": 1.0},
	"yeti": {"n": "Yeti", "hp": 51, "ca": 12, "atq": 7, "dano": [1,6,4], "xp": 250, "cor": "#dfe6e9", "v": 2.0, "ouro": [10,30], "g": 1.5},
	"lagarto": {"n": "Lagarto-Pântano", "hp": 19, "ca": 12, "atq": 4, "dano": [1,6,2], "xp": 60, "cor": "#4b7f52", "v": 2.2, "ouro": [2,8], "g": 1.0},
	"tronco": {"n": "Tronco Vivo", "hp": 59, "ca": 12, "atq": 6, "dano": [2,6,4], "xp": 220, "cor": "#6e4b2a", "v": 1.6, "ouro": [8,25], "g": 1.5},
	"aranha": {"n": "Aranha Gigante", "hp": 26, "ca": 14, "atq": 5, "dano": [1,8,3], "xp": 90, "cor": "#2d1f3d", "v": 2.6, "ouro": [3,12], "g": 1.0},
	"ogro": {"n": "Ogro", "hp": 59, "ca": 11, "atq": 6, "dano": [2,8,4], "xp": 140, "cor": "#b8860b", "v": 1.7, "ouro": [10,30], "g": 1.5},
	"espectro": {"n": "Espectro", "hp": 22, "ca": 12, "atq": 6, "dano": [2,6,3], "xp": 150, "cor": "#a29bfe", "v": 2.4, "ouro": [5,15], "g": 1.0},
	"golem": {"n": "Golem de Pedra", "hp": 93, "ca": 17, "atq": 8, "dano": [3,8,4], "xp": 450, "cor": "#7f8c8d", "v": 1.4, "ouro": [25,60], "g": 1.7},
	"elemental": {"n": "Elemental de Fogo", "hp": 90, "ca": 15, "atq": 7, "dano": [3,6,4], "xp": 400, "cor": "#e74c3c", "v": 2.0, "ouro": [20,50], "g": 1.6},
	"troll": {"n": "Troll", "hp": 84, "ca": 15, "atq": 7, "dano": [2,6,4], "xp": 300, "cor": "#16a085", "v": 2.0, "ouro": [20,50], "g": 1.5},
}

const POOL := {
	"vale": ["goblin", "lobo", "esqueleto", "orc"],
	"deserto": ["escorpiao", "mumia", "esqueleto"],
	"neve": ["lobo_gelo", "yeti", "orc"],
	"pantano": ["lagarto", "tronco", "goblin"],
	"sombria": ["aranha", "ogro", "lobo"],
	"ruinas": ["espectro", "golem", "esqueleto"],
	"vulcao": ["elemental", "troll", "ogro"],
}

const BIOMAS := {"deserto": "Deserto", "neve": "Terras Geladas", "pantano": "Pântano", "sombria": "Floresta Sombria", "ruinas": "Ruínas Antigas", "vulcao": "Terras Vulcânicas"}
const NOMES := {
	"deserto": ["Dunas de Ahmar", "Sertão de Cobre", "Mar de Areia Rubra"],
	"neve": ["Cumes de Vidro", "Planície Branca", "Geleira de Skald"],
	"pantano": ["Brejo das Névoas", "Charco Podre", "Lamaçal de Morwen"],
	"sombria": ["Mata dos Sussurros", "Bosque Eterno", "Selva de Ébano"],
	"ruinas": ["Ruínas de Aurelion", "Cidade Esquecida", "Templos Partidos"],
	"vulcao": ["Cinzal de Karth", "Forja do Dragão", "Vale de Brasas"],
}
const ORDEM_BIOMAS := ["deserto", "pantano", "neve", "sombria", "ruinas", "vulcao", "deserto", "neve"]

# tiles: 0 grama, 1 floresta, 2 água, 3 areia, 4 caminho, 5 chão da vila, 6 parede
const PAL := {
	"vale": ["#4a8f3c", "#2d5a27", "#2f6bb5", "#d9c58a", "#a98b5a", "#8c7f6a", "#6b4c3a"],
	"deserto": ["#d8b46a", "#a98b3c", "#3a86b5", "#ecd9a0", "#b4915a", "#8c7f6a", "#6b4c3a"],
	"neve": ["#e8f1f5", "#8fb3c4", "#5a8fbf", "#f4f9fb", "#b9c4cc", "#8c7f6a", "#6b4c3a"],
	"pantano": ["#4c6b3a", "#2b4a2a", "#3d5f4a", "#8a8a52", "#7a6a45", "#8c7f6a", "#6b4c3a"],
	"sombria": ["#2f5a3a", "#14301f", "#234a6a", "#6b6a4a", "#5a4a3a", "#8c7f6a", "#6b4c3a"],
	"ruinas": ["#8a8a7a", "#5a6a5a", "#3a6a8a", "#b0a890", "#9a9080", "#8c7f6a", "#6b4c3a"],
	"vulcao": ["#4a3a3a", "#2a1f1f", "#e2571e", "#6a5a52", "#7a4a3a", "#8c7f6a", "#6b4c3a"],
}

const XPN := [0, 100, 250, 500, 900, 1400, 2100, 3000, 4200, 5600, 99999]
const ITENS := {"pocao": ["Poção de Cura", 25], "grande": ["Poção de Cura Maior", 70], "energia": ["Poção de Energia (espaços)", 40]}

# casas: x, y, largura, altura, nome
const CASAS := [
	[VX - 13, VY - 8, 4, 3, "Ferreiro"], [VX + 9, VY - 8, 4, 3, "Mercador"], [VX - 13, VY + 6, 4, 3, "Casa"],
	[VX + 9, VY + 6, 4, 3, "Sua casa"], [VX - 3, VY - 14, 5, 3, "Templo"], [VX - 3, VY + 11, 5, 3, "Guilda"],
]

static func modv(v: int) -> int:
	return int(floor((v - 10) / 2.0))

static func dados(n: int, faces: int) -> int:
	var s := 0
	for i in n:
		s += randi_range(1, faces)
	return s

# forma do desenho de cada monstro (hum = humanoide)
const FORMA := {"lobo": "quad", "lobo_gelo": "quad", "aranha": "aranha", "escorpiao": "aranha", "esqueleto": "esq", "espectro": "fantasma"}

# Objetos do jogo: t = tipo, p = peso (kg). Consumíveis, materiais, armas, armaduras e mochilas.
const OBJ := {
	"pocao": {"n": "Poção de Cura", "t": "consumo", "p": 0.5, "d": "Cura 2d4+2 PV"},
	"grande": {"n": "Poção de Cura Maior", "t": "consumo", "p": 0.8, "d": "Cura 4d4+4 PV"},
	"energia": {"n": "Poção de Energia", "t": "consumo", "p": 0.5, "d": "Restaura espaços de magia"},
	"carne_assada": {"n": "Carne Assada", "t": "consumo", "p": 0.5, "d": "Cura 2d6+2 PV"},
	"erva": {"n": "Erva Medicinal", "t": "material", "p": 0.1},
	"couro": {"n": "Couro", "t": "material", "p": 0.5},
	"pano": {"n": "Pano", "t": "material", "p": 0.2},
	"ferro": {"n": "Barra de Ferro", "t": "material", "p": 1.0},
	"madeira": {"n": "Madeira", "t": "material", "p": 1.5},
	"osso": {"n": "Osso", "t": "material", "p": 0.3},
	"carne": {"n": "Carne Crua", "t": "material", "p": 0.6},
	"espada_ferro": {"n": "Espada de Ferro", "t": "arma", "p": 4.0, "dano": 2},
	"adaga_aco": {"n": "Adaga de Aço", "t": "arma", "p": 1.2, "dano": 2},
	"maca_ferro": {"n": "Maça de Ferro", "t": "arma", "p": 5.0, "dano": 2},
	"cajado_runico": {"n": "Cajado Rúnico", "t": "arma", "p": 2.5, "dano": 2},
	"gibao_couro": {"n": "Gibão de Couro", "t": "armadura", "p": 3.0, "ca": 1},
	"cota_malha": {"n": "Cota de Malha", "t": "armadura", "p": 8.0, "ca": 2},
	"armadura_placas": {"n": "Armadura de Placas", "t": "armadura", "p": 14.0, "ca": 3},
	"machado_simples": {"n": "Machado Simples", "t": "ferramenta", "p": 2.0, "ferr": "machado", "mult": 0.75, "bonus": 0},
	"machado_ferro": {"n": "Machado de Ferro", "t": "ferramenta", "p": 3.0, "ferr": "machado", "mult": 0.5, "bonus": 1},
	"picareta_simples": {"n": "Picareta Simples", "t": "ferramenta", "p": 2.0, "ferr": "picareta", "mult": 0.75, "bonus": 0},
	"picareta_ferro": {"n": "Picareta de Ferro", "t": "ferramenta", "p": 3.0, "ferr": "picareta", "mult": 0.5, "bonus": 1},
	"gema_solar": {"n": "Gema Solar", "t": "material", "p": 0.2},
	"lamina_solar": {"n": "Lâmina Solar", "t": "arma", "p": 3.5, "dano": 3},
	"cajado_solar": {"n": "Cajado Solar", "t": "arma", "p": 2.5, "dano": 3},
	"manto_nomade": {"n": "Manto do Nômade", "t": "armadura", "p": 2.0, "ca": 2},
	"acampamento": {"n": "Kit de Acampamento", "t": "consumo", "p": 2.0, "d": "Monta um acampamento seguro por 4 min (fora da vila)"},
	"mochila_pequena": {"n": "Mochila Pequena", "t": "mochila", "p": 1.0, "cap": 10, "red": 0.10},
	"mochila_media": {"n": "Mochila Média", "t": "mochila", "p": 2.0, "cap": 20, "red": 0.20},
	"mochila_grande": {"n": "Mochila Grande", "t": "mochila", "p": 3.0, "cap": 35, "red": 0.30},
}

# Receitas (r = item criado, i = materiais). Criar exige estar perto da fogueira da vila.
const RECEITAS := [
	{"r": "pocao", "i": {"erva": 2}},
	{"r": "grande", "i": {"erva": 5, "pano": 1}},
	{"r": "energia", "i": {"erva": 3, "osso": 2}},
	{"r": "carne_assada", "i": {"carne": 1}},
	{"r": "gibao_couro", "i": {"couro": 4, "pano": 2}},
	{"r": "cota_malha", "i": {"ferro": 5, "couro": 2}},
	{"r": "armadura_placas", "i": {"ferro": 10, "couro": 3}},
	{"r": "espada_ferro", "i": {"ferro": 4, "madeira": 1}},
	{"r": "adaga_aco", "i": {"ferro": 2, "couro": 1}},
	{"r": "maca_ferro", "i": {"ferro": 4, "madeira": 2}},
	{"r": "cajado_runico", "i": {"madeira": 3, "osso": 2, "erva": 2}},
	{"r": "machado_simples", "i": {"madeira": 3, "osso": 1}},
	{"r": "picareta_simples", "i": {"madeira": 3, "osso": 2}},
	{"r": "machado_ferro", "i": {"ferro": 3, "madeira": 2}},
	{"r": "picareta_ferro", "i": {"ferro": 3, "madeira": 2, "couro": 1}},
	{"r": "lamina_solar", "i": {"gema_solar": 2, "ferro": 4, "couro": 1}},
	{"r": "cajado_solar", "i": {"gema_solar": 2, "madeira": 3, "osso": 2}},
	{"r": "manto_nomade", "i": {"gema_solar": 1, "pano": 6, "couro": 3}},
	{"r": "acampamento", "i": {"madeira": 4, "pano": 2, "couro": 2}},
	{"r": "mochila_pequena", "i": {"couro": 5, "pano": 2}},
	{"r": "mochila_media", "i": {"couro": 10, "pano": 4}},
	{"r": "mochila_grande", "i": {"couro": 16, "pano": 8, "ferro": 2}},
]

# raio (em tiles) da vila segura
const R_VILA := 20.0

# recursos coletáveis (E perto do recurso): t = segundos para colher, resp = segundos para renascer
const RECURSOS := {
	"arvore": {"n": "Árvore", "verbo": "Cortar", "ferr": "machado", "exige": false, "item": "madeira", "q": [2, 4], "t": 1.8, "resp": 150},
	"minerio": {"n": "Veio de Minério", "verbo": "Minerar", "ferr": "picareta", "exige": true, "item": "ferro", "q": [1, 3], "t": 2.4, "resp": 180},
	"cacto": {"n": "Cacto", "verbo": "Colher", "item": "erva", "q": [2, 3], "t": 1.2, "resp": 120},
	"tesouro": {"n": "Ossada Antiga", "verbo": "Vasculhar", "item": "osso", "q": [1, 2], "t": 1.6, "resp": 240, "ouro": [10, 35], "extra": ["gema_solar", 0.35]},
	"erva": {"n": "Moita de Ervas", "verbo": "Colher", "item": "erva", "q": [2, 4], "t": 1.0, "resp": 100},
}
const BIOMA_REC := {
	"vale": ["arvore", "arvore", "minerio", "erva"],
	"deserto": ["cacto", "cacto", "tesouro", "minerio"],
	"neve": ["arvore", "minerio", "minerio"],
	"pantano": ["arvore", "arvore", "erva"],
	"sombria": ["arvore", "arvore", "minerio", "erva"],
	"ruinas": ["minerio", "tesouro", "tesouro"],
	"vulcao": ["minerio", "minerio", "tesouro"],
}
const R_CAMP := 4.5
const T_CAMP := 240.0

# ===== habilidades de classe (ganhas por nível; vão para a barra 1-9/0) =====
# slots = espaços de magia gastos, cd = recarga (s), passiva = sempre ativa
const HAB := {
	"surto": {"n": "Surto de Ação", "cls": "Guerreiro", "nv": 2, "slots": 0, "cd": 30.0, "ic": "⚡", "d": "6 s atacando 3x mais rápido."},
	"segundo_folego": {"n": "Segundo Fôlego", "cls": "Guerreiro", "nv": 3, "slots": 0, "cd": 40.0, "ic": "💨", "d": "Cura 1d10 + nível."},
	"ataque_extra": {"n": "Ataque Extra", "cls": "Guerreiro", "nv": 5, "slots": 0, "cd": 0.0, "ic": "⚔", "passiva": true, "d": "Passiva: o ataque básico acerta duas vezes."},
	"misseis": {"n": "Mísseis Mágicos", "cls": "Mago", "nv": 2, "slots": 1, "cd": 1.5, "ic": "✨", "d": "3 dardos que sempre acertam (1d4+1 cada)."},
	"escudo_arcano": {"n": "Escudo Arcano", "cls": "Mago", "nv": 3, "slots": 1, "cd": 12.0, "ic": "🛡", "d": "+5 de CA por 8 s."},
	"relampago": {"n": "Raio Relâmpago", "cls": "Mago", "nv": 5, "slots": 2, "cd": 6.0, "ic": "🌩", "d": "3d8 em linha (7 tiles) à frente."},
	"esquiva": {"n": "Esquiva Astuta", "cls": "Ladino", "nv": 2, "slots": 0, "cd": 20.0, "ic": "🌀", "d": "5 s: ataques contra você rolam 2x (pior resultado)."},
	"passo_sombrio": {"n": "Passo Sombrio", "cls": "Ladino", "nv": 3, "slots": 0, "cd": 10.0, "ic": "👣", "d": "Salta 5 tiles à frente; o próximo golpe é furtivo."},
	"lamina_veneno": {"n": "Lâmina Envenenada", "cls": "Ladino", "nv": 5, "slots": 0, "cd": 25.0, "ic": "☠", "d": "Os próximos 5 golpes causam +1d6."},
	"chama_sagrada": {"n": "Chama Sagrada", "cls": "Clérigo", "nv": 2, "slots": 0, "cd": 1.5, "ic": "🔥", "d": "Truque: 1d8 radiante, sem teste de CA (alcance 7)."},
	"bencao": {"n": "Bênção", "cls": "Clérigo", "nv": 3, "slots": 1, "cd": 20.0, "ic": "🙏", "d": "15 s: +1d4 nas jogadas de ataque."},
	"luz_sagrada": {"n": "Luz Sagrada", "cls": "Clérigo", "nv": 5, "slots": 2, "cd": 8.0, "ic": "☀", "d": "2d8 radiante a quem está a 3 tiles; cura 1d6."},
}

# ===== perícias do D&D: d20 + modificador do atributo (+ proficiência) =====
const PERICIAS := {
	"atletismo": ["Atletismo", "for", "Árvores e minérios: pode render +1 (CD 12)."],
	"acrobacia": ["Acrobacia", "des", "Ao ser atingido: pode reduzir o dano à metade (CD 18)."],
	"furtividade": ["Furtividade", "des", "Monstros podem não notar você (vs Percepção deles)."],
	"percepcao": ["Percepção", "sab", "Ossadas e tesouros: +1 e chance de gema (CD 12)."],
	"sobrevivencia": ["Sobrevivência", "sab", "Ervas e cactos: pode render +1 (CD 10)."],
	"intimidacao": ["Intimidação", "car", "Monstros hesitam antes do 1º ataque (CD 12)."],
	"arcanismo": ["Arcanismo", "int", "Criar Poção de Energia: pode render +1 (CD 12)."],
	"medicina": ["Medicina", "sab", "Criar poções de cura: pode render +1 (CD 12)."],
}
const CLASSE_PER := {
	"Guerreiro": ["atletismo", "intimidacao", "sobrevivencia"],
	"Mago": ["arcanismo", "medicina", "percepcao"],
	"Ladino": ["furtividade", "acrobacia", "percepcao", "intimidacao"],
	"Clérigo": ["medicina", "percepcao", "intimidacao"],
}
