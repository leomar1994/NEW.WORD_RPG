# Servidor do mundo compartilhado

O mesmo projeto roda como servidor sem tela. Ele controla o mapa e os monstros; os jogadores (navegador ou instalado) entram sozinhos depois de logar.

## 1. Rodar o servidor (computador ligado sempre)
Abra o PowerShell na pasta do projeto e rode (troque o caminho do Godot):

    & "C:\caminho\Godot_v4.7.2.exe" --headless --path . -- --servidor --porta 7777

O mundo é salvo sozinho (a cada 30 s) e volta igual quando o servidor reinicia.

## 2. Endereço seguro (wss) para o navegador
O jogo no navegador só fala com endereços `wss://`. O jeito grátis é um túnel da Cloudflare:

    cloudflared tunnel --url http://localhost:7777

Ele mostra um endereço `https://alguma-coisa.trycloudflare.com`. O endereço do jogo é o mesmo com `wss://` no começo.
(O endereço do túnel rápido muda toda vez que ele reinicia; para um endereço fixo use um túnel nomeado com domínio próprio.)

## 3. Avisar os jogadores onde o servidor está
Grave o endereço na tabela `reinos_servidor` do Supabase (linha id = 1):

    update public.reinos_servidor set url = 'wss://alguma-coisa.trycloudflare.com', atualizado = now() where id = 1;

Os jogos leem esse endereço depois do login e conectam sozinhos. Se o servidor estiver fora do ar, o jogador joga no próprio mundo e o jogo tenta reconectar a cada 30 s.
