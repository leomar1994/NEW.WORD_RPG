# ⚔ Reinos de Pixel

RPG de ação em tempo real, em pixel art, com regras de D&D 5e, multijogador e **mundo que se expande** a cada missão.

Jogo de fã inspirado no estilo de Claudeland; o código é original.

## Como jogar
Abra o `index.html` (ou a página do GitHub Pages). Controles: **WASD/setas** mover · **Q** atacar · **F** habilidade da classe · **Z X C** poções · **E** falar · **M** mapa.

- **Regras D&D 5e:** ataque = d20 + proficiência + atributo contra a CA; dano em dados; críticos no 20; monstros também rolam contra a sua CA.
- **Classes:** Guerreiro, Mago, Ladino, Clérigo (atributos, arma e habilidade própria).
- **Guilda:** a Capitã Vera passa uma missão de caça para o **grupo todo**. Ao cumprir, todos ganham XP e ouro (+10% por aliado) e uma **nova região** do mapa é revelada (deserto, pântano, terras geladas, floresta sombria, ruínas, vulcão), com monstros mais fortes.
- **IA narradora (opcional):** no menu, ⚙ IA narradora, cole uma chave (Gemini, Groq, OpenRouter ou Claude). A IA inventa missões, falas, epílogos e o nome/descrição da próxima região. Sem chave, o jogo cria as missões sozinho. A chave fica só no navegador do anfitrião.

## Multijogador (até 5 pessoas)
- **Sala online:** um jogador escolhe *Criar sala online* e passa o código de 6 caracteres; os outros escolhem *Entrar em sala online*. Usa PeerJS (conexão direta entre navegadores).
- **Sala local:** *anfitrião* numa aba e *entrar* em outras abas do mesmo navegador (bom para testar).
- O anfitrião simula monstros, missões e mundo; o mundo fica salvo no navegador dele.

## Desenvolvimento
O jogo é um único `index.html` montado por `./build.sh` a partir de `src/`.
