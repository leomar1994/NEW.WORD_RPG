const Rede = (() => {
  const canais = {}, prefixo = "reinospx-", ALFA = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  const OPCOES_PEER = { config: { iceServers: [
    { urls: "stun:stun.l.google.com:19302" }, { urls: "stun:global.stun.twilio.com:3478" },
    { urls: ["turn:openrelay.metered.ca:80", "turn:openrelay.metered.ca:443", "turn:openrelay.metered.ca:443?transport=tcp"], username: "openrelayproject", credential: "openrelayproject" }] } };   // TURN grátis de reserva para redes que bloqueiam conexão direta
  const explicar = e => {
    const t = e?.type || "";
    if (t === "peer-unavailable") return "Sala não encontrada. Confira o código e veja se o anfitrião continua com a aba aberta e a sala criada.";
    if (["network", "server-error", "socket-error", "socket-closed"].includes(t)) return "Não consegui falar com o servidor de salas (PeerJS). Tente de novo em instantes.";
    if (t === "browser-incompatible") return "Este navegador não suporta conexão em tempo real. Use Chrome ou Edge atualizado.";
    if (t === "webrtc") return "A conexão direta falhou. A rede de um dos dois pode estar bloqueando; tente trocar de rede (Wi-Fi ou 4G).";
    return e?.message || t || "erro desconhecido";
  };
  const est = { online: false, sinal: true, mestre: false, mestreSala: false, anfitriao: false, codigo: "", peer: null, conexoes: new Map(), upstream: null, total: 1, aoMudar: () => {} };
  const entregar = (nome, d) => { const c = canais[nome]; if (!c) return; if (typeof c.onmessage === "function") c.onmessage({ data: d }); c.ouvintes.forEach(f => f({ data: d })); };
  const canal = nome => {
    const bc = new BroadcastChannel(nome), c = { onmessage: null, ouvintes: [], addEventListener: (t, f) => { if (t === "message") c.ouvintes.push(f); }, postMessage: d => (est.online ? enviar(nome, d) : bc.postMessage(d)) };
    bc.onmessage = ev => { if (!est.online) entregar(nome, ev.data); };
    return (canais[nome] = c);
  };
  const lan = (msg, exceto) => est.conexoes.forEach((info, conn) => { if (conn !== exceto && conn.open) { try { conn.send(msg); } catch (e) {} } });
  const total = () => { est.total = est.conexoes.size + 1; est.aoMudar(); lan({ c: "_ctl", d: { tipo: "total", n: est.total, mestre: est.mestre } }); };
  function enviar(nome, d) {
    if (est.anfitriao) lan({ c: nome, d });
    else if (est.upstream?.open) { try { est.upstream.send({ c: nome, d }); } catch (e) {} }
  }
  function receber(msg, de) {                                  // de = conexão de origem (só no anfitrião)
    if (!msg || typeof msg.c !== "string") return;
    if (msg.c === "_ctl") { if (msg.d?.tipo === "total") { est.total = Number(msg.d.n) || est.total; est.mestreSala = !!msg.d.mestre; est.aoMudar(); } return; }
    if (!canais[msg.c]) return;
    if (de) {
      const info = est.conexoes.get(de);
      if (msg.c === "px" && msg.d?.t === "p" && msg.d.id && info) info.ids.add(msg.d.id);
      lan(msg, de);
    }
    entregar(msg.c, msg.d);
  }
  const carregarPeer = () => window.Peer ? Promise.resolve() : new Promise((ok, erro) => {
    const urls = ["https://unpkg.com/peerjs@1.5.4/dist/peerjs.min.js", "https://cdn.jsdelivr.net/npm/peerjs@1.5.4/dist/peerjs.min.js", "https://cdnjs.cloudflare.com/ajax/libs/peerjs/1.5.4/peerjs.min.js"];
    let i = 0; const tenta = () => {
      if (i >= urls.length) return erro(new Error("Não consegui carregar o PeerJS. Verifique a internet."));
      const sc = document.createElement("script"); sc.src = urls[i++]; sc.onload = ok; sc.onerror = () => { sc.remove(); tenta(); }; document.head.append(sc);
    }; tenta();
  });
  const novoCodigo = () => Array.from({ length: 6 }, () => ALFA[Math.floor(Math.random() * ALFA.length)]).join("");
  const espera = (peer, ms) => new Promise((ok, erro) => { const t = setTimeout(() => erro(new Error("Tempo esgotado ao conectar.")), ms); peer.on("open", () => { clearTimeout(t); ok(); }); peer.on("error", e => { clearTimeout(t); erro(e); }); });
  function sair() {
    est.online = false; est.anfitriao = false; est.codigo = ""; est.total = 1; est.mestreSala = false;
    try { est.peer?.destroy(); } catch (e) {}
    est.peer = null; est.upstream = null; est.conexoes.clear(); est.aoMudar();
  }
  async function criar() {
    await carregarPeer(); sair();
    for (let t = 0; t < 4; t++) {
      const codigo = novoCodigo(), peer = new window.Peer(prefixo + codigo, OPCOES_PEER);
      try { await espera(peer, 20000); } catch (e) { try { peer.destroy(); } catch (x) {} if (e?.type === "unavailable-id") continue; throw new Error(explicar(e)); }
      est.peer = peer; est.codigo = codigo; est.anfitriao = true; est.online = true;
      peer.on("connection", conn => {
        const info = { ids: new Set() };
        conn.on("open", () => { est.conexoes.set(conn, info); total(); });
        conn.on("data", d => receber(d, conn));
        const fim = () => { if (!est.conexoes.has(conn)) return; const ids = [...est.conexoes.get(conn).ids]; est.conexoes.delete(conn); ids.forEach(id => receber({ c: "px", d: { t: "saiu", id } }, null) || lan({ c: "px", d: { t: "saiu", id } })); total(); };
        conn.on("close", fim); conn.on("error", fim);
      });
      peer.on("error", e => console.warn("PeerJS:", e));
      // o servidor de salas derruba o anfitrião quando fica ocioso ou a aba dorme: reconecta sozinho para a sala continuar visível
      const religar = () => { est.sinal = false; est.aoMudar(); try { if (!peer.destroyed) peer.reconnect(); } catch (e) {} };
      peer.on("disconnected", religar); peer.on("open", () => { est.sinal = true; est.aoMudar(); });
      const vigia = setInterval(() => { if (peer.destroyed || est.peer !== peer) clearInterval(vigia); else if (peer.disconnected) religar(); }, 15000);
      est.aoMudar(); return codigo;
    }
    throw new Error("Não consegui reservar um código de sala. Tente de novo.");
  }
  async function entrar(codigo) {
    codigo = String(codigo || "").trim().toUpperCase();
    if (!/^[A-Z0-9]{6}$/.test(codigo)) throw new Error("O código tem 6 letras/números.");
    await carregarPeer(); sair();
    const peer = new window.Peer(undefined, OPCOES_PEER); await espera(peer, 20000);
    const conn = peer.connect(prefixo + codigo, { reliable: true });
    await new Promise((ok, erro) => {
      const t = setTimeout(() => erro(new Error("Não consegui conectar à sala. O anfitrião pode ter fechado a aba, ou a rede de um dos dois bloqueia a conexão direta.")), 25000);
      conn.on("open", () => { clearTimeout(t); ok(); }); conn.on("error", e => { clearTimeout(t); erro(e); });
      peer.on("error", e => { clearTimeout(t); erro(new Error(explicar(e))); });
    });
    est.peer = peer; est.upstream = conn; est.codigo = codigo; est.anfitriao = false; est.online = true;
    conn.on("data", d => receber(d, null));
    conn.on("close", () => { const q = est.codigo; sair(); est.aoMudar(q + ":caiu"); });
    est.aoMudar(); return codigo;
  }
  return { canal, criar, entrar, sair, estado: est, definirMestre: v => { est.mestre = !!v; if (est.anfitriao) total(); } };
})();
