# Reinos de Pixel 3D (Godot)

Versão 3D do jogo. A lógica é a mesma da pasta `godot/`; o desenho 2D foi trocado por `mundo3d.gd`
(terreno, árvores, casas, heróis, monstros, luzes e sombras em 3D, tudo por primitivas).

Abra esta pasta no Godot 4.x (versão padrão) e aperte F5. Controles: WASD mover; o mouse aponta a direção; botão esquerdo (segure) ataca ou lança magia na direção do mouse;
botão direito (ou Shift) defende com o escudo (metade do dano, +4 de CA, anda mais devagar);
1..9 e 0 = habilidades e itens; E ou clique no NPC para falar; M mapa.

Status: testado no Godot 4.7.2 (vila, herói, NPCs, árvores, água, combate). Monstros 3D de perto ainda sem captura de tela.

## Teclas e recursos extras (Godot 3D)
- **F9** salva · salva sozinho a cada 30 s e ao fechar · no menu, **5** continua o jogo salvo (`user://reinos_save.dat`).
- **K** mostra todos os monstros ao redor da fogueira.
- **F10** hospeda (porta UDP 7777) · **F11** entra; o IP do anfitrião fica em `user://ip.txt` (padrão 127.0.0.1). Posição e animação dos jogadores são sincronizadas.
- **Narrador offline**: as falas ficam em `dados/narracao.json` (geradas por IA antes, sem IA em tempo de jogo). Para expandir, adicione frases ao JSON.
- Sons gerados por código (`som.gd`); ícones dos itens desenhados em `hud.gd`.
- Arte CC0: Quaternius (Medieval Village MegaKit, lobo), OpenGameArt (Campfire - Branches), Mixamo (personagens/animações).

## GitHub Pages
A versão web está em `index.html` na raiz. Em Settings > Pages escolha "Deploy from a branch", branch `main`, pasta `/ (root)`.

## Coleta e acampamento
- **E** perto de árvores, veios de minério, cactos, ervas e ossadas: fique parado até a barra concluir (o personagem golpeia). Os recursos renascem depois de alguns minutos.
- **Kit de Acampamento** (madeira 4, pano 2, couro 2; criado na vila): coloque na barra 0-9 e use fora da vila. Cria uma zona segura (raio ~4,5 tiles) por 4 minutos: monstros ignoram você, a vida volta rápido, os espaços de magia voltam aos poucos e dá para criar itens.
- **Ferramentas** (aba Criar da bolsa; basta tê-las na bolsa): Machado e Picareta *Simples* (madeira + osso) coletam 25% mais rápido; os *de Ferro* coletam 50% mais rápido e rendem +1 por coleta. Veios de minério **exigem picareta**; árvores sem machado levam 60% mais tempo.
- **Itens do deserto:** a *Gema Solar* cai das ossadas antigas, de escorpiões gigantes e de múmias. Com ela: Lâmina Solar (+3 dano), Cajado Solar (+3 dano) e Manto do Nômade (+2 CA) na aba Criar.
- **Teste:** F6 teleporta até um recurso (e dá materiais e um kit); F7 libera a próxima terra e vai até ela.

## Controles (atualizado)
- **W** anda para a frente, **S** recua, **A / D** giram o personagem e a câmera acompanha por trás.
- **Mouse:** clique esquerdo ataca (ou coleta um recurso perto), botão direito/Shift defende, roda = zoom. O mouse não move mais a câmera nem mira: o personagem ataca o inimigo à sua frente.
- A velocidade da animação de caminhar acompanha a velocidade real (ajuste `ANDAR_ESCALA` em `mundo3d.gd` se os pés deslizarem).

## Skills (D&D 5e)
- **Habilidades de classe por nível** (aba *Skills* da bolsa): Guerreiro (Surto de Ação, Segundo Fôlego, Ataque Extra), Mago (Mísseis Mágicos, Escudo Arcano, Raio Relâmpago), Ladino (Esquiva Astuta, Passo Sombrio, Lâmina Envenenada), Clérigo (Chama Sagrada, Bênção, Luz Sagrada). Entram sozinhas na barra 1–0 ao subir de nível; para reposicionar, passe o mouse na habilidade com a bolsa aberta e aperte 1–9/0. Usam espaços de magia e recarga.
- **Perícias** (d20 + atributo + proficiência da classe): Atletismo/Sobrevivência/Percepção (+1 na coleta), Acrobacia (reduz dano à metade), Furtividade e Intimidação (monstros não notam ou hesitam), Medicina/Arcanismo (poções criadas podem render +1).

## Atributos, raridade e skills por classe
- **Ficha** (bolsa > Ficha): 8 atributos (Vigor, Mente, Resistência, Força, Destreza, Inteligência, Fé, Arcano), 1 ponto por nível. Vigor = PV, Mente = espaços de magia, Resistência = carga.
- **Guerreiro/Ladino**: sem magia; as skills vêm da arma e do equipamento que dropam (quanto mais raro, mais forte e único).
- **Clérigo**: magias vêm com o nível, mas exige arma equipada e o dano da arma soma ao da magia.
- **Mago**: só cajados; magias vêm de grimórios dropados (usa a magia do tier que tem grimório).
- Raridades: Comum, Incomum, Raro, Épico, Lendário.

## Magos (escolas) e novas classes
- **Mago**: escolhe a escola na criação (Fogo, Gelo, Raio ou Gravidade): ajusta atributos, magia principal, cor do cajado e quais grimórios dropam. Demais magias vêm de grimórios.
- **Bruxo (necromante)**: Toque Sombrio, Drenar Vida, Erguer Esqueleto (aliados por 25 s, máx. 3), Nuvem Necrótica, Maldição (inimigos causam metade do dano), Explosão de Ossos e Legião dos Mortos. Poucos espaços de magia, mas recupera 1 ao matar um inimigo.
- **Feiticeiro (natureza)**: escolhe 3 de 8 magias de vento, terra e plantas, buffs e debuffs (Rajada de Vento, Tornado, Lança de Pedra, Abalo da Terra, Espinhos, Esporos, Folhas Curativas, Pele de Casca). Só terá essas até o fim, mas ganham dados de dano com o nível; poucos espaços de magia.
- Menu inicial: 1 Guerreiro, 2 Mago, 3 Ladino, 4 Clérigo, 5 Bruxo, 6 Feiticeiro, 7 Continuar.


## Conta e salvamento no servidor
Ao abrir o jogo aparece a tela de conta: **Entrar**, **Criar conta** (e-mail, nome do personagem único, senha de 8+ caracteres) ou **Jogar offline**.
O progresso é salvo no servidor (Supabase, tabela `reinos_personagens`, protegida por RLS: cada jogador só lê/grava o próprio personagem) a cada 30 s e com F9. Ao entrar, o save do servidor vira o save local e "7) Continuar" o carrega. Se o projeto Supabase exigir confirmação de e-mail, confirme pelo link recebido antes de entrar.

Cada conta guarda até 9 personagens (tabela `reinos_personagens`, um save por personagem). Depois de entrar aparece a lista; "N" cria outro sem apagar os antigos, e Esc no menu de classes volta à lista. "Esqueci a senha" envia um código ao e-mail cadastrado (template "Reset password" do Supabase deve conter `{{ .Token }}`).

## Jogadores online
Logado, você vê os outros jogadores logados (nome, classe e nível sobre o boneco) e pode conversar: **Enter** abre o chat, Enter envia, Esc cancela. Usa o canal de tempo real do Supabase (`ao_vivo.gd`), funciona no navegador e no jogo instalado. Cada um ainda joga no próprio mundo (monstros e mapa não são compartilhados).
