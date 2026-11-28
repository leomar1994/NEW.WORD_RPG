# Modelos 3D (.glb) opcionais

Coloque aqui os arquivos gerados na ferramenta de IA 3D. Se o arquivo existir, o jogo usa o modelo no lugar das formas simples.
O jogo escala o modelo sozinho (herói ~1,7 de altura, monstros ~1,3) e centraliza nos pés.

## Nomes dos arquivos
Heróis: `heroi_guerreiro.glb`, `heroi_mago.glb`, `heroi_ladino.glb`, `heroi_clerigo.glb`
Monstros: `mon_goblin.glb`, `mon_lobo.glb`, `mon_esqueleto.glb` (e os demais ids de `data.gd`, ex.: `mon_orc.glb`)

## Animações (opcional)
Se o .glb tiver animações, o jogo procura pelo nome: `idle` (parado), `walk`/`run` (andar), `attack`/`slash`/`hit` (atacar).
Sem animações, o modelo fica rígido (só balança ao andar). Rigging automático (ex.: Mixamo ou o rig da própria ferramenta) resolve.

## Prompts sugeridos (estilo ARPG sombrio, personagem de corpo inteiro, pose neutra, fundo liso)
- Guerreiro: "dark fantasy armored knight, plate armor, red plume helmet, broadsword and shield, full body, A-pose, stylized game character"
- Mago: "dark fantasy mage, dark purple robes, pointed hat, glowing orb staff, full body, A-pose, stylized game character"
- Ladino: "dark fantasy rogue assassin, hooded dark leather armor, twin daggers, cape, full body, A-pose, stylized game character"
- Clérigo: "dark fantasy cleric priest, white and gold robes, golden halo, heavy mace, full body, A-pose, stylized game character"
- Goblin: "small green goblin warrior, ragged clothes, crude club, full body, game monster"
- Lobo: "dark grey wolf, snarling, four legs, full body, game monster"
- Esqueleto: "skeleton warrior, rusty sword, tattered armor, full body, A-pose, game monster"
