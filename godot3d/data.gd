class_name Data
# Dados do jogo (regras de D&D 5e simplificadas), iguais à versão web.

const T := 32
const MW := 320
const MH := 320
const VX := 160
const VY := 160
const R_INI := 90.0
const R_REG := 40.0
const SLOTS := [Vector2(0,-100), Vector2(100,0), Vector2(0,100), Vector2(-100,0), Vector2(70,-70), Vector2(70,70), Vector2(-70,70), Vector2(-70,-70)]
const MAPA_V := 2            # muda quando o tamanho do mapa muda (saves antigos voltam para a vila)
# Masmorras: uma por vaga de terra (k), esculpida num canto livre do mapa (blocos 36x36)
const DUNG := [Vector2i(224, 3), Vector2i(281, 281), Vector2i(60, 281), Vector2i(3, 3), Vector2i(281, 3), Vector2i(3, 281), Vector2i(60, 3), Vector2i(224, 281)]
const DUNG_TAM := 36
const DUNG_NOME := {"deserto": "Cripta do Faraó", "neve": "Caverna Gélida", "pantano": "Covil do Brejo", "sombria": "Antro Sombrio", "ruinas": "Catacumbas Antigas", "vulcao": "Forja Infernal"}
const SEP_MON := 12.0        # distância mínima (tiles) entre monstros ao nascer

const CLASSES := {
	"Guerreiro": {"cor": "#c0392b", "pv": 10, "atr": {"for": 15, "des": 12, "con": 14, "int": 8, "sab": 10, "car": 10}, "mira": "for", "dado": 8, "alc": 1.7, "ca": 16, "arma": "Espada longa 1d8", "f": "Golpe Poderoso (+1 dado, recarga 5s)", "cd": 5.0, "slot": 0},
	"Mago": {"cor": "#6c5ce7", "pv": 6, "atr": {"for": 8, "des": 14, "con": 12, "int": 15, "sab": 12, "car": 10}, "mira": "int", "dado": 10, "alc": 6.0, "ca": 12, "arma": "Raio de Fogo 1d10", "f": "Bola de Fogo (3d6 em área, 1 espaço)", "cd": 2.0, "slot": 1, "ranged": true},
	"Ladino": {"cor": "#27ae60", "pv": 8, "atr": {"for": 10, "des": 15, "con": 12, "int": 12, "sab": 10, "car": 13}, "mira": "des", "dado": 6, "alc": 1.6, "ca": 14, "arma": "Adaga 1d6 + furtivo", "f": "Ataque Furtivo (+3d6, recarga 6s)", "cd": 6.0, "slot": 0},
	"Clérigo": {"cor": "#f1c40f", "pv": 8, "atr": {"for": 14, "des": 10, "con": 13, "int": 10, "sab": 15, "car": 12}, "mira": "for", "dado": 6, "alc": 1.7, "ca": 17, "arma": "Maça 1d6+FOR", "f": "Palavra de Cura (1d8+SAB, 1 espaço)", "cd": 1.0, "slot": 1},
	"Bruxo": {"cor": "#5aa87a", "pv": 7, "atr": {"for": 8, "des": 12, "con": 13, "int": 12, "sab": 10, "car": 15}, "mira": "car", "dado": 8, "alc": 6.0, "ca": 12, "arma": "Toque Sombrio 1d8", "f": "Toque Sombrio (necrótico, 1 espaço)", "cd": 1.5, "slot": 1, "ranged": true},
	"Feiticeiro": {"cor": "#7bb342", "pv": 6, "atr": {"for": 8, "des": 14, "con": 13, "int": 10, "sab": 10, "car": 15}, "mira": "car", "dado": 8, "alc": 6.0, "ca": 12, "arma": "Magia da natureza 1d8", "f": "Magia da Natureza (a primeira escolhida, 1 espaço)", "cd": 1.5, "slot": 1, "ranged": true},
}

# hp, ca, atq (bônus), dano [n, faces, fixo], xp, cor, vel, ouro [min,max], g (tamanho)
const MON := {
	"goblin": {"n": "Goblin", "hp": 7, "ca": 15, "atq": 4, "dano": [1,6,2], "xp": 25, "cor": "#6ab04c", "v": 2.2, "ouro": [1,6], "g": 1.0},
	"lobo": {"n": "Lobo", "hp": 11, "ca": 13, "atq": 4, "dano": [2,4,2], "xp": 30, "cor": "#95a5a6", "v": 3.0, "ouro": [0,2], "g": 1.0},
	"esqueleto": {"n": "Esqueleto", "hp": 13, "ca": 13, "atq": 4, "dano": [1,6,2], "xp": 40, "cor": "#ecf0f1", "v": 2.0, "ouro": [2,8], "g": 1.0},
	"zumbi": {"n": "Zumbi", "hp": 22, "ca": 8, "atq": 3, "dano": [1,6,1], "xp": 45, "cor": "#7a8f5a", "v": 1.5, "ouro": [1,6], "g": 1.0},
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
	"vale": ["goblin", "lobo", "zumbi", "aranha", "orc"],
	"deserto": ["escorpiao", "mumia", "esqueleto"],
	"neve": ["lobo_gelo", "yeti", "orc"],
	"pantano": ["lagarto", "tronco", "goblin"],
	"sombria": ["aranha", "ogro", "zumbi", "lobo"],
	"ruinas": ["espectro", "golem", "esqueleto", "zumbi"],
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
const ITENS := {"pocao": ["Poção de Cura", 25], "grande": ["Poção de Cura Maior", 70], "energia": ["Poção de Energia (espaços)", 40], "picareta_simples": ["Picareta Simples", 35], "machado_simples": ["Machado Simples", 30]}

# Missões de tutorial da Guilda (em ordem). tipo: coleta (juntar item), ter (ter o item na bolsa), criar (fabricar item)
const TUTORIAL := [
	{"titulo": "Primeiros passos: Madeira", "tipo": "coleta", "alvo": "madeira", "qtd": 5, "xp": 40, "ouro": 10, "dar": {"osso": 2},
		"fala": "Bem-vindo, viajante! Todo aventureiro começa colhendo recursos. Vá até uma árvore, chegue perto e aperte E: fique parado até terminar de cortar. Traga 5 Madeiras."},
	{"titulo": "Ferramentas: Picareta", "tipo": "ter", "alvo": "picareta_simples", "qtd": 1, "xp": 50, "ouro": 0, "dar": {},
		"fala": "Para minerar você precisa de uma picareta. Abra a bolsa (I), aba Criar, e fabrique uma Picareta Simples (3 madeiras + 2 ossos) na vila. Ou, se preferir, compre uma da mercadora Lia (aperte E perto dela)."},
	{"titulo": "Mineração", "tipo": "coleta", "alvo": "ferro", "qtd": 3, "xp": 70, "ouro": 20, "dar": {"erva": 2},
		"fala": "Agora, com a picareta na bolsa, procure um Veio de Minério pelo vale, chegue perto e aperte E. Traga 3 Barras de Ferro."},
	{"titulo": "Alquimia básica", "tipo": "criar", "alvo": "pocao", "qtd": 1, "xp": 60, "ouro": 15, "dar": {"pocao": 1},
		"fala": "Colha ervas nas moitas (E perto delas) e fabrique uma Poção de Cura: bolsa (I) > aba Criar, estando na vila."},
]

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
static var OBJ := {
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
	"espada_ferro": {"n": "Espada de Ferro", "t": "arma", "tipo": "lamina", "rar": 0, "p": 4.0, "dano": 2},
	"adaga_aco": {"n": "Adaga de Aço", "t": "arma", "tipo": "lamina", "rar": 0, "p": 1.2, "dano": 2},
	"maca_ferro": {"n": "Maça de Ferro", "t": "arma", "tipo": "lamina", "rar": 0, "p": 5.0, "dano": 2},
	"cajado_runico": {"n": "Cajado Rúnico", "t": "arma", "tipo": "cajado", "rar": 0, "p": 2.5, "dano": 2},
	"gibao_couro": {"n": "Gibão de Couro", "t": "armadura", "rar": 0, "p": 3.0, "ca": 1},
	"cota_malha": {"n": "Cota de Malha", "t": "armadura", "rar": 0, "p": 8.0, "ca": 2},
	"armadura_placas": {"n": "Armadura de Placas", "t": "armadura", "rar": 0, "p": 14.0, "ca": 3},
	"capuz_couro": {"n": "Capuz de Couro", "t": "elmo", "rar": 0, "p": 0.8, "ca": 1},
	"elmo_ferro": {"n": "Elmo de Ferro", "t": "elmo", "rar": 0, "p": 3.0, "ca": 1, "pv": 3},
	"elmo_alado": {"n": "Elmo Alado", "t": "elmo", "rar": 2, "p": 2.5, "ca": 2, "pv": 5},
	"luvas_couro": {"n": "Luvas de Couro", "t": "luvas", "rar": 0, "p": 0.5, "dano": 1},
	"manoplas_ferro": {"n": "Manoplas de Ferro", "t": "luvas", "rar": 1, "p": 2.0, "dano": 1, "ca": 1},
	"botas_couro": {"n": "Botas de Couro", "t": "botas", "rar": 0, "p": 1.0, "vel": 0.06},
	"botas_ligeiras": {"n": "Botas Ligeiras", "t": "botas", "rar": 2, "p": 1.0, "vel": 0.14, "ca": 1},
	"escudo_madeira": {"n": "Escudo de Madeira", "t": "escudo", "rar": 0, "p": 3.0, "ca": 1},
	"escudo_ferro": {"n": "Escudo de Ferro", "t": "escudo", "rar": 1, "p": 6.0, "ca": 2},
	"amuleto_vida": {"n": "Amuleto da Vida", "t": "amuleto", "rar": 1, "p": 0.2, "pv": 8},
	"amuleto_dragao": {"n": "Amuleto do Dragão", "t": "amuleto", "rar": 3, "p": 0.2, "pv": 16, "ca": 1},
	"anel_forca": {"n": "Anel da Força", "t": "anel", "rar": 1, "p": 0.1, "dano": 1},
	"anel_sombras": {"n": "Anel das Sombras", "t": "anel", "rar": 3, "p": 0.1, "dano": 2, "vel": 0.05},
	"ombreira_couro": {"n": "Ombreiras de Couro", "t": "ombreira", "rar": 0, "p": 1.5, "ca": 1},
	"ombreira_aco": {"n": "Ombreiras de Aço", "t": "ombreira", "rar": 1, "p": 3.5, "ca": 1},
	"ombreira_real": {"n": "Ombreiras Reais", "t": "ombreira", "rar": 3, "p": 3.0, "ca": 2},
	"calca_couro": {"n": "Calças de Couro", "t": "grevas", "rar": 0, "p": 1.5, "ca": 0},
	"grevas_aco": {"n": "Grevas de Aço", "t": "grevas", "rar": 1, "p": 4.0, "ca": 1},
	"grevas_reais": {"n": "Grevas Reais", "t": "grevas", "rar": 3, "p": 3.5, "ca": 2},
	"machado_simples": {"n": "Machado Simples", "t": "ferramenta", "p": 2.0, "ferr": "machado", "mult": 0.75, "bonus": 0},
	"machado_ferro": {"n": "Machado de Ferro", "t": "ferramenta", "p": 3.0, "ferr": "machado", "mult": 0.5, "bonus": 1},
	"picareta_simples": {"n": "Picareta Simples", "t": "ferramenta", "p": 2.0, "ferr": "picareta", "mult": 0.75, "bonus": 0},
	"picareta_ferro": {"n": "Picareta de Ferro", "t": "ferramenta", "p": 3.0, "ferr": "picareta", "mult": 0.5, "bonus": 1},
	"gema_solar": {"n": "Gema Solar", "t": "material", "p": 0.2},
	"lamina_solar": {"n": "Lâmina Solar", "t": "arma", "tipo": "lamina", "rar": 2, "p": 3.5, "dano": 3, "skill": "raio_solar"},
	"cajado_solar": {"n": "Cajado Solar", "t": "arma", "tipo": "cajado", "rar": 2, "p": 2.5, "dano": 3, "slots": 1},
	"manto_nomade": {"n": "Manto do Nômade", "t": "armadura", "rar": 1, "p": 2.0, "ca": 2},
	"acampamento": {"n": "Kit de Acampamento", "t": "consumo", "p": 2.0, "d": "Monta um acampamento seguro por 4 min (fora da vila)"},
	"espada_vento": {"n": "Espada do Vento", "t": "arma", "tipo": "lamina", "rar": 1, "p": 3.5, "dano": 3, "skill": "investida"},
	"machado_guerra": {"n": "Machado de Guerra", "t": "arma", "tipo": "lamina", "rar": 1, "p": 6.0, "dano": 3, "skill": "giro"},
	"adaga_viper": {"n": "Adaga da Víbora", "t": "arma", "tipo": "lamina", "rar": 2, "p": 1.0, "dano": 3, "skill": "lamina_veneno"},
	"adaga_sombra": {"n": "Adaga das Sombras", "t": "arma", "tipo": "lamina", "rar": 2, "p": 1.0, "dano": 3, "skill": "passo_sombrio"},
	"espada_sangue": {"n": "Lâmina Sanguinária", "t": "arma", "tipo": "lamina", "rar": 3, "p": 4.0, "dano": 4, "skill": "sangria"},
	"montante_furia": {"n": "Montante da Fúria", "t": "arma", "tipo": "lamina", "rar": 3, "p": 8.0, "dano": 5, "skill": "surto", "dupla": true},
	"martelo_aurora": {"n": "Martelo da Aurora", "t": "arma", "tipo": "lamina", "rar": 3, "p": 7.0, "dano": 5, "skill": "terremoto"},
	"ceifadora_lua": {"n": "Ceifadora da Lua", "t": "arma", "tipo": "lamina", "rar": 4, "p": 5.0, "dano": 7, "skill": "lua", "dupla": true},
	"cajado_gelo": {"n": "Cajado Gélido", "t": "arma", "tipo": "cajado", "rar": 1, "p": 2.5, "dano": 3},
	"cajado_tempestade": {"n": "Cajado da Tempestade", "t": "arma", "tipo": "cajado", "rar": 3, "p": 3.0, "dano": 5, "slots": 2},
	"cajado_arquimago": {"n": "Cajado do Arquimago", "t": "arma", "tipo": "cajado", "rar": 4, "p": 3.0, "dano": 7, "slots": 3},
	"manto_sombrio": {"n": "Manto Sombrio", "t": "armadura", "rar": 2, "p": 2.0, "ca": 2, "skill": "esquiva"},
	"cota_vital": {"n": "Cota Vital", "t": "armadura", "rar": 2, "p": 8.0, "ca": 3, "skill": "segundo_folego"},
	"armadura_dragao": {"n": "Armadura do Dragão", "t": "armadura", "rar": 4, "p": 12.0, "ca": 6, "skill": "bastiao"},
	"gri_misseis": {"n": "Grimório: Mísseis Mágicos", "t": "grimorio", "rar": 1, "p": 0.5, "magia": "misseis"},
	"gri_escudo_arcano": {"n": "Grimório: Escudo Arcano", "t": "grimorio", "rar": 1, "p": 0.5, "magia": "escudo_arcano"},
	"gri_relampago": {"n": "Grimório: Raio Relâmpago", "t": "grimorio", "rar": 2, "p": 0.5, "magia": "relampago"},
	"gri_nova_gelo": {"n": "Grimório: Nova de Gelo", "t": "grimorio", "rar": 3, "p": 0.5, "magia": "nova_gelo"},
	"gri_meteoro": {"n": "Grimório: Meteoro", "t": "grimorio", "rar": 4, "p": 0.5, "magia": "meteoro"},
	"gri_dardo_fogo": {"n": "Grimório: Dardo de Fogo", "t": "grimorio", "rar": 1, "p": 0.5, "magia": "dardo_fogo"},
	"gri_rajada_chamas": {"n": "Grimório: Rajada de Chamas", "t": "grimorio", "rar": 2, "p": 0.5, "magia": "rajada_chamas"},
	"gri_lanca_gelo": {"n": "Grimório: Lança de Gelo", "t": "grimorio", "rar": 1, "p": 0.5, "magia": "lanca_gelo"},
	"gri_nevasca": {"n": "Grimório: Nevasca", "t": "grimorio", "rar": 2, "p": 0.5, "magia": "nevasca"},
	"gri_descarga": {"n": "Grimório: Descarga", "t": "grimorio", "rar": 1, "p": 0.5, "magia": "descarga"},
	"gri_corrente_raios": {"n": "Grimório: Corrente de Raios", "t": "grimorio", "rar": 3, "p": 0.5, "magia": "corrente_raios"},
	"gri_tempestade": {"n": "Grimório: Tempestade", "t": "grimorio", "rar": 4, "p": 0.5, "magia": "tempestade"},
	"gri_peso_esmagador": {"n": "Grimório: Peso Esmagador", "t": "grimorio", "rar": 1, "p": 0.5, "magia": "peso_esmagador"},
	"gri_poco_gravitacional": {"n": "Grimório: Poço Gravitacional", "t": "grimorio", "rar": 2, "p": 0.5, "magia": "poco_gravitacional"},
	"gri_singularidade": {"n": "Grimório: Singularidade", "t": "grimorio", "rar": 4, "p": 0.5, "magia": "singularidade"},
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
	{"r": "ombreira_couro", "i": {"couro": 2, "pano": 1}},
	{"r": "ombreira_aco", "i": {"ferro": 4, "couro": 1}},
	{"r": "calca_couro", "i": {"couro": 3, "pano": 1}},
	{"r": "grevas_aco", "i": {"ferro": 5, "couro": 2}},
	{"r": "capuz_couro", "i": {"couro": 3, "pano": 1}},
	{"r": "elmo_ferro", "i": {"ferro": 4, "couro": 1}},
	{"r": "luvas_couro", "i": {"couro": 2, "pano": 1}},
	{"r": "botas_couro", "i": {"couro": 3, "pano": 1}},
	{"r": "escudo_madeira", "i": {"madeira": 4, "couro": 1}},
	{"r": "escudo_ferro", "i": {"ferro": 6, "madeira": 2}},
	{"r": "amuleto_vida", "i": {"gema_solar": 1, "osso": 3, "erva": 3}},
	{"r": "anel_forca", "i": {"gema_solar": 1, "ferro": 2}},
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
	# --- skills vindas de armas/equipamentos (Guerreiro e Ladino) ---
	"surto": {"n": "Surto de Ação", "cls": "arma", "nv": 1, "slots": 0, "cd": 30.0, "d": "6 s atacando 3x mais rápido."},
	"segundo_folego": {"n": "Segundo Fôlego", "cls": "arma", "nv": 1, "slots": 0, "cd": 40.0, "d": "Cura 1d10 + nível."},
	"esquiva": {"n": "Esquiva Astuta", "cls": "arma", "nv": 1, "slots": 0, "cd": 20.0, "d": "5 s: ataques contra você rolam 2x (pior resultado)."},
	"passo_sombrio": {"n": "Passo Sombrio", "cls": "arma", "nv": 1, "slots": 0, "cd": 10.0, "d": "Salta 5 tiles à frente; o próximo golpe é furtivo."},
	"lamina_veneno": {"n": "Lâmina Envenenada", "cls": "arma", "nv": 1, "slots": 0, "cd": 25.0, "d": "Os próximos 5 golpes causam +1d6."},
	"investida": {"n": "Investida do Vento", "cls": "arma", "nv": 1, "slots": 0, "cd": 9.0, "d": "Avança 4 tiles e fere quem estiver no fim (2d8)."},
	"giro": {"n": "Golpe Giratório", "cls": "arma", "nv": 1, "slots": 0, "cd": 8.0, "d": "2d6 + FOR em todos a 2 tiles."},
	"sangria": {"n": "Sede de Sangue", "cls": "arma", "nv": 1, "slots": 0, "cd": 30.0, "d": "8 s: cura metade do dano que causar."},
	"terremoto": {"n": "Terremoto", "cls": "arma", "nv": 1, "slots": 0, "cd": 20.0, "d": "4d8 a 3 tiles e atordoa por 2,5 s."},
	"lua": {"n": "Tempestade Lunar", "cls": "arma", "nv": 1, "slots": 0, "cd": 30.0, "d": "6d6 a 3,5 tiles e cura 1d10."},
	"raio_solar": {"n": "Raio Solar", "cls": "arma", "nv": 1, "slots": 0, "cd": 10.0, "d": "4d8 radiante em linha (7 tiles)."},
	"bastiao": {"n": "Bastião do Dragão", "cls": "arma", "nv": 1, "slots": 0, "cd": 25.0, "d": "10 s: +5 de CA."},
	# --- magias do Mago (precisam do grimório correspondente) ---
	"misseis": {"n": "Mísseis Mágicos", "cls": "Mago", "esc": "todas", "gri": true, "nv": 2, "slots": 1, "cd": 1.5, "d": "3 dardos que sempre acertam (1d4+1 cada)."},
	"escudo_arcano": {"n": "Escudo Arcano", "cls": "Mago", "esc": "todas", "gri": true, "nv": 3, "slots": 1, "cd": 12.0, "d": "+5 de CA por 8 s."},
	"relampago": {"n": "Raio Relâmpago", "cls": "Mago", "esc": "raio", "gri": true, "nv": 5, "slots": 2, "cd": 6.0, "d": "3d8 em linha (7 tiles) à frente."},
	"nova_gelo": {"n": "Nova de Gelo", "cls": "Mago", "esc": "gelo", "gri": true, "nv": 7, "slots": 3, "cd": 12.0, "d": "4d6 a 3 tiles e congela por 2 s."},
	"meteoro": {"n": "Meteoro", "cls": "Mago", "esc": "fogo", "gri": true, "nv": 9, "slots": 4, "cd": 20.0, "d": "8d6 em área (3 tiles) 6 tiles à frente."},
	"b_fogo": {"n": "Bola de Fogo", "cls": "Mago", "nv": 1, "slots": 1, "cd": 2.0, "d": "3d6 em área (2,5 tiles) no alvo.", "tipo": "ponto_alvo", "dados": [3, 6], "alc": 7.0, "raio": 2.5, "cor": "#ff7a2a", "esc": "fogo", "basico": true},
	"b_gelo": {"n": "Estilhaço de Gelo", "cls": "Mago", "nv": 1, "slots": 1, "cd": 1.8, "d": "3d6 e congela o alvo por 1 s.", "tipo": "ponto_alvo", "dados": [3, 6], "alc": 7.0, "raio": 1.3, "stun": 1.0, "cor": "#9ad8ff", "esc": "gelo", "basico": true},
	"b_raio": {"n": "Choque Arcano", "cls": "Mago", "nv": 1, "slots": 1, "cd": 1.5, "d": "3d8 de raio em um alvo.", "tipo": "alvo", "dados": [3, 8], "alc": 8.0, "cor": "#f9ec7a", "esc": "raio", "basico": true},
	"b_grav": {"n": "Pulso Gravitacional", "cls": "Mago", "nv": 1, "slots": 1, "cd": 2.0, "d": "3d6 e puxa os inimigos para o centro.", "tipo": "ponto_alvo", "dados": [3, 6], "alc": 7.0, "raio": 2.5, "puxa": true, "cor": "#b388ff", "esc": "gravidade", "basico": true},
	"dardo_fogo": {"n": "Dardo de Fogo", "cls": "Mago", "nv": 3, "slots": 1, "cd": 2.5, "d": "4d6 de fogo em um alvo.", "tipo": "alvo", "dados": [4, 6], "alc": 8.0, "cor": "#ff7a2a", "esc": "fogo", "gri": true},
	"rajada_chamas": {"n": "Rajada de Chamas", "cls": "Mago", "nv": 5, "slots": 2, "cd": 6.0, "d": "5d6 de fogo em área (2,5 tiles).", "tipo": "ponto_alvo", "dados": [5, 6], "alc": 7.0, "raio": 2.5, "cor": "#ff5a1a", "esc": "fogo", "gri": true},
	"lanca_gelo": {"n": "Lança de Gelo", "cls": "Mago", "nv": 3, "slots": 1, "cd": 2.5, "d": "4d6 e congela por 1,5 s.", "tipo": "alvo", "dados": [4, 6], "alc": 8.0, "stun": 1.5, "cor": "#9ad8ff", "esc": "gelo", "gri": true},
	"nevasca": {"n": "Nevasca", "cls": "Mago", "nv": 5, "slots": 2, "cd": 8.0, "d": "4d6 em área (3 tiles) e congela por 2 s.", "tipo": "ponto_alvo", "dados": [4, 6], "alc": 7.0, "raio": 3.0, "stun": 2.0, "cor": "#cfefff", "esc": "gelo", "gri": true},
	"descarga": {"n": "Descarga", "cls": "Mago", "nv": 3, "slots": 1, "cd": 2.0, "d": "4d8 de raio em um alvo.", "tipo": "alvo", "dados": [4, 8], "alc": 9.0, "cor": "#f9ec7a", "esc": "raio", "gri": true},
	"corrente_raios": {"n": "Corrente de Raios", "cls": "Mago", "nv": 7, "slots": 3, "cd": 9.0, "d": "5d6 em até 4 alvos próximos ao ponto.", "tipo": "ponto_alvo", "dados": [5, 6], "alc": 8.0, "raio": 4.0, "cor": "#f9ec7a", "esc": "raio", "gri": true},
	"tempestade": {"n": "Tempestade", "cls": "Mago", "nv": 9, "slots": 4, "cd": 18.0, "d": "9d6 de raios em área (4 tiles).", "tipo": "ponto_alvo", "dados": [9, 6], "alc": 7.0, "raio": 4.0, "cor": "#fff3a0", "esc": "raio", "gri": true},
	"peso_esmagador": {"n": "Peso Esmagador", "cls": "Mago", "nv": 3, "slots": 1, "cd": 3.0, "d": "4d6 e prende o alvo por 2 s.", "tipo": "alvo", "dados": [4, 6], "alc": 8.0, "stun": 2.0, "cor": "#b388ff", "esc": "gravidade", "gri": true},
	"poco_gravitacional": {"n": "Poço Gravitacional", "cls": "Mago", "nv": 5, "slots": 2, "cd": 9.0, "d": "4d6, puxa e prende por 2 s (3 tiles).", "tipo": "ponto_alvo", "dados": [4, 6], "alc": 7.0, "raio": 3.0, "puxa": true, "stun": 2.0, "cor": "#9b6bff", "esc": "gravidade", "gri": true},
	"singularidade": {"n": "Singularidade", "cls": "Mago", "nv": 9, "slots": 4, "cd": 20.0, "d": "8d6 em área (4 tiles), puxa e prende por 3 s.", "tipo": "ponto_alvo", "dados": [8, 6], "alc": 7.0, "raio": 4.0, "puxa": true, "stun": 3.0, "cor": "#6c3bdd", "esc": "gravidade", "gri": true},
	"n_toque": {"n": "Toque Sombrio", "cls": "Bruxo", "nv": 1, "slots": 1, "cd": 1.5, "d": "3d6 de dano necrótico em um alvo.", "tipo": "alvo", "dados": [3, 6], "alc": 8.0, "cor": "#7dff9a", "basico": true},
	"n_drenar": {"n": "Drenar Vida", "cls": "Bruxo", "nv": 2, "slots": 1, "cd": 4.0, "d": "3d8 necrótico; você recupera metade do dano.", "tipo": "alvo", "dados": [3, 8], "alc": 8.0, "drena": true, "cor": "#9be0b0"},
	"n_esqueleto": {"n": "Erguer Esqueleto", "cls": "Bruxo", "nv": 3, "slots": 1, "cd": 8.0, "d": "Ergue 1 esqueleto aliado por 25 s (máx. 3).", "tipo": "invoca", "dados": [0, 0], "qtd": 1, "cor": "#e8e4d0"},
	"n_nuvem": {"n": "Nuvem Necrótica", "cls": "Bruxo", "nv": 4, "slots": 2, "cd": 9.0, "d": "2d6 e veneno de 5 s em área (3 tiles).", "tipo": "ponto_alvo", "dados": [2, 6], "alc": 7.0, "raio": 3.0, "dot": [3, 5.0], "cor": "#6ab07a"},
	"n_maldicao": {"n": "Maldição", "cls": "Bruxo", "nv": 5, "slots": 1, "cd": 10.0, "d": "Enfraquece inimigos (3,5 tiles): causam metade do dano por 12 s.", "tipo": "ponto_alvo", "dados": [0, 0], "alc": 7.0, "raio": 3.5, "fraco": true, "cor": "#8a4aa8"},
	"n_ossos": {"n": "Explosão de Ossos", "cls": "Bruxo", "nv": 6, "slots": 2, "cd": 12.0, "d": "6d6 em volta de você (3,5 tiles).", "tipo": "self", "dados": [6, 6], "raio": 3.5, "cor": "#e8e4d0"},
	"n_legiao": {"n": "Legião dos Mortos", "cls": "Bruxo", "nv": 8, "slots": 3, "cd": 30.0, "d": "Ergue 3 esqueletos aliados por 25 s.", "tipo": "invoca", "dados": [0, 0], "qtd": 3, "cor": "#e8e4d0"},
	"f_vento": {"n": "Rajada de Vento", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 3.0, "d": "3d6 em volta de você (3 tiles) e empurra os inimigos.", "tipo": "self", "dados": [3, 6], "raio": 3.0, "empurra": true, "cor": "#c8f0e8", "fei": true},
	"f_tornado": {"n": "Tornado", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 6.0, "d": "4d6 em área, puxa e prende por 1,5 s.", "tipo": "ponto_alvo", "dados": [4, 6], "alc": 7.0, "raio": 2.5, "puxa": true, "stun": 1.5, "cor": "#b8e6dc", "fei": true},
	"f_pedra": {"n": "Lança de Pedra", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 2.5, "d": "4d8 de dano de terra em um alvo.", "tipo": "alvo", "dados": [4, 8], "alc": 8.0, "cor": "#a8895a", "fei": true},
	"f_abalo": {"n": "Abalo da Terra", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 8.0, "d": "4d6 em volta (3,5 tiles) e atordoa por 2 s.", "tipo": "self", "dados": [4, 6], "raio": 3.5, "stun": 2.0, "cor": "#8a6a3a", "fei": true},
	"f_espinhos": {"n": "Espinhos Prendentes", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 6.0, "d": "3d6 em área e prende os inimigos por 2,5 s.", "tipo": "ponto_alvo", "dados": [3, 6], "alc": 7.0, "raio": 2.5, "stun": 2.5, "cor": "#5ab04a", "fei": true},
	"f_esporos": {"n": "Esporos Venenosos", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 8.0, "d": "Debuff: veneno por 6 s e inimigos causam metade do dano.", "tipo": "ponto_alvo", "dados": [0, 0], "alc": 7.0, "raio": 3.0, "dot": [4, 6.0], "fraco": true, "cor": "#9acd32", "fei": true},
	"f_folhas": {"n": "Folhas Curativas", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 10.0, "d": "Cura 3d8 + modificador.", "tipo": "cura", "dados": [3, 8], "cor": "#7bed9f", "fei": true},
	"f_casca": {"n": "Pele de Casca", "cls": "Feiticeiro", "nv": 1, "slots": 1, "cd": 14.0, "d": "+5 de CA por 10 s.", "tipo": "buff", "dados": [0, 0], "dur": 10.0, "cor": "#8b5a2b", "fei": true},
	# --- magias do Clérigo (vêm com o nível; exigem arma equipada) ---
	"chama_sagrada": {"n": "Chama Sagrada", "cls": "Clérigo", "nv": 2, "slots": 0, "cd": 1.5, "d": "Truque: 1d8 radiante + dano da arma (alcance 7)."},
	"bencao": {"n": "Bênção", "cls": "Clérigo", "nv": 3, "slots": 1, "cd": 20.0, "d": "15 s: +1d4 nas jogadas de ataque."},
	"luz_sagrada": {"n": "Luz Sagrada", "cls": "Clérigo", "nv": 5, "slots": 2, "cd": 8.0, "d": "2d8 + arma a 3 tiles; cura 1d6."},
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
	"Bruxo": ["arcanismo", "intimidacao", "percepcao"],
	"Feiticeiro": ["arcanismo", "intimidacao", "medicina"],
}

# ===== atributos estilo Elden Ring (chave interna -> nome) =====
const ATR_ORDEM := ["con", "men", "res", "for", "des", "int", "sab", "car"]
const ATR_NOME := {"con": "Vigor", "men": "Mente", "res": "Resistência", "for": "Força", "des": "Destreza", "int": "Inteligência", "sab": "Fé", "car": "Arcano"}
const ATR_DESC := {
	"con": "+PV máximos a cada ponto (e CON do D&D)",
	"men": "+espaços de magia (1 a cada 2 pontos acima de 10)",
	"res": "+capacidade de carga (+1,5 kg por ponto acima de 10)",
	"for": "Dano e acerto corpo a corpo, Atletismo, carga",
	"des": "Acerto de Ladino/Mago, Acrobacia, Furtividade",
	"int": "Magias do Mago, Arcanismo",
	"sab": "Magias do Clérigo, cura, Percepção, Medicina",
	"car": "Intimidação e poder arcano",
}
const CLASSE_EXTRA := {
	"Guerreiro": {"men": 9, "res": 14},
	"Mago": {"men": 15, "res": 9},
	"Ladino": {"men": 10, "res": 12},
	"Clérigo": {"men": 13, "res": 11},
	"Bruxo": {"men": 13, "res": 9},
	"Feiticeiro": {"men": 14, "res": 9},
}

const RAR_NOME := ["Comum", "Incomum", "Raro", "Épico", "Lendário"]
const RAR_COR := ["#cfcfcf", "#6fe08a", "#4aa8ff", "#b062ff", "#ff9a2a"]

# ---------- armas geradas (drop): o id carrega tudo: g|base|nivel|skill|raridade ----------
const SKILLS_ARMA := ["surto", "segundo_folego", "esquiva", "passo_sombrio", "lamina_veneno", "investida", "giro", "sangria", "terremoto", "lua", "raio_solar", "bastiao"]
const GRAU_NOME := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "G"]

# nível da arma pelo monstro (xp 25 -> nv 2 ... xp 450 -> nv 10 (nível máximo do jogador))
static func nv_mon(xp: int) -> int:
	return clampi(roundi(float(xp) / 45.0) + 1, 1, 10)

# grau da skill (Metin2: M1..G) cresce com nível e raridade
static func grau(nv: int, rar: int) -> int:
	return clampi(1 + nv / 2 + rar, 1, 10)

# multiplicador de dano da skill pelo grau
static func mult_grau(g: int) -> float:
	return 1.0 + 0.12 * float(g - 1)

static func gerar_arma(base: String, nv: int, skill: String, rar: int) -> String:
	var id := "g|%s|%d|%s|%d" % [base, nv, skill, rar]
	garantir(id)
	return id

# registra no OBJ um id gerado (também ao carregar um save)
static func garantir(id: String) -> bool:
	if OBJ.has(id):
		return true
	if not id.begins_with("g|"):
		return false
	var pt := id.split("|")
	if pt.size() != 5 or not OBJ.has(pt[1]) or not HAB.has(pt[3]):
		return false
	var b: Dictionary = OBJ[pt[1]]
	var nv := int(pt[2])
	var rar := int(pt[4])
	var o: Dictionary = b.duplicate(true)
	o["n"] = "%s «%s» Nv.%d" % [b["n"], HAB[pt[3]]["n"], nv]
	o["base"] = pt[1]
	o["nv"] = nv
	o["rar"] = rar
	o["skill"] = pt[3]
	o["dano"] = int(b["dano"]) + nv / 2 + rar
	o["grau"] = grau(nv, rar)
	if rar < 3:
		o.erase("dupla")
	# bônus aleatório fixo por arma (determinístico pelo id)
	var h := id.hash()
	if rar >= 2:
		if h % 2 == 0:
			o["vel"] = 0.02 * float(rar - 1)
		else:
			o["pv"] = nv * 2 + rar * 2
	OBJ[id] = o
	return true

const CONJURADORES := ["Mago", "Bruxo", "Feiticeiro"]
# escolas do Mago: nome, cor e ajuste de atributos
const ESCOLAS := {
	"fogo": {"n": "Fogo", "cor": "#ff7a2a", "atr": {"int": 1, "con": 1}, "basico": "b_fogo"},
	"gelo": {"n": "Gelo", "cor": "#9ad8ff", "atr": {"int": 1, "sab": 1, "res": 1}, "basico": "b_gelo"},
	"raio": {"n": "Raio", "cor": "#f9ec7a", "atr": {"int": 1, "des": 2}, "basico": "b_raio"},
	"gravidade": {"n": "Gravidade", "cor": "#b388ff", "atr": {"int": 2, "men": 1, "res": -1}, "basico": "b_grav"},
}
const FEI_POOL := ["f_vento", "f_tornado", "f_pedra", "f_abalo", "f_espinhos", "f_esporos", "f_folhas", "f_casca"]
