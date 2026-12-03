// ============ INÍCIO / MENUS ============
function criarP(cls,nome){const c=CLASSES[cls],a={...c.atr};return{nome:nome||cls,cls,nivel:1,xp:0,ouro:20,x:VX*T+16,y:(VY+1)*T,a,pvmax:c.pv+mod(a.con),pv:c.pv+mod(a.con),cdA:0,cdF:0,inv:{pocao:2,grande:0,energia:1},slots:2,face:1,casa:0}}
function entrarNoMundo(){parado=false;mundoPronto=true;$("tela").style.display="none";P.x=VX*T+16;P.y=(VY+1)*T;log("Bem-vindo! A Guilda (porta de baixo da vila) tem uma missão. Cada missão cumprida abre novas terras.","#f1c40f");if(papel!=="solo")log(papel==="host"?`Você é o anfitrião${Rede.estado.codigo?" · código da sala: "+Rede.estado.codigo:" · sala local (abas deste navegador)"}.`:"Você entrou na sala de um anfitrião.","#74b9ff");salvar()}
function montarMundoHost(continuar){const sv=continuar?lerMundoSalvo():null;
 if(sv){seed=sv.seed;regs=sv.regs||[];feitas=sv.feitas||0;mis=sv.mis&&!sv.mis.gerando?sv.mis:null;gerarMapa(seed);povoarInicial();regs.forEach(povoarRegiao);if(mis&&mis.n<mis.qtd)spawnMissao(mis.alvo,regs.find(r=>r.nome===mis.regiao),mis.qtd-mis.n)}
 else{seed=Math.floor(Math.random()*1e9);regs=[];feitas=0;mis=null;gerarMapa(seed);povoarInicial()}
 mundoPronto=true}
async function iniciar(modo,cls,nome,codigo,continuar){const sv=continuar?(()=>{try{return JSON.parse(localStorage.getItem("px-save")||"null")}catch(e){return null}})():null;P=sv||criarP(cls,nome);P.oculto=0;if(nome)P.nome=nome;
 const st=t=>{$("tela").innerHTML=`<h1>⚔ Reinos de Pixel</h1><p>${t}</p>`};
 try{
  if(modo==="solo"){papel="solo";montarMundoHost(continuar);entrarNoMundo();if(!mis)gerarMissao()}
  else if(modo==="host"||modo==="hostlocal"){st("Criando a sala…");if(modo==="host")await Rede.criar();papel="host";montarMundoHost(continuar);entrarNoMundo();if(!mis)gerarMissao();else env(pacoteMundo())}
  else{st("Entrando na sala…");papel="cli";mundoPronto=false;if(modo==="cli")await Rede.entrar(codigo);st(`Procurando o anfitrião… <button id="cancel">Cancelar</button>`);$("cancel").onclick=()=>{Rede.sair();location.reload()};
   const pergunta=()=>{if(mundoPronto)return;env({t:"oi"});setTimeout(pergunta,1500)};pergunta()}
 }catch(e){st("Erro: "+esc(e.message||e)+`<br><button onclick="location.reload()">Voltar</button>`)}}
function menu(){let sv=null,sm=lerMundoSalvo();try{sv=JSON.parse(localStorage.getItem("px-save")||"null")}catch(e){}const ia=lerIA();
 $("tela").innerHTML=`<h1>⚔ Reinos de Pixel</h1><small>RPG de ação em tempo real com regras de D&amp;D 5e · multijogador · a IA cria as missões e o mundo se expande</small>
 <p>Nome: <input id="nome" maxlength="16" placeholder="Seu herói" value="${esc(sv?.nome||"")}"></p>
 <div class="cls">${Object.entries(CLASSES).map(([n,c])=>`<button data-c="${n}"><b style="color:${c.cor}">${n}</b><br><small>PV ${c.pv}+CON · CA ${c.ca}<br>${c.arma}<br>F: ${c.f.nome} — ${c.f.txt}</small></button>`).join("")}</div>
 <p><b>Modo:</b> <select id="modo"><option value="solo">Solo</option><option value="host">Criar sala online (anfitrião)</option><option value="cli">Entrar em sala online (código)</option><option value="hostlocal">Sala local: anfitrião (abas deste navegador)</option><option value="clilocal">Sala local: entrar</option></select> <input id="cod" maxlength="6" placeholder="CÓDIGO" size="8" hidden></p>
 ${sv?`<p><button id="cont">▶ Continuar (${esc(sv.nome||sv.cls)} · ${sv.cls} nível ${sv.nivel}${sm?` · ${sm.regs.length} região(ões)`:""})</button></p>`:""}
 <p><button id="iabtn">⚙ IA narradora ${ia?.key?"(ativa: "+(PROVS[ia.prov]?.n||"")+")":"(opcional)"}</button></p><div id="iap" hidden></div>
 <small>Escolha a classe para começar. O anfitrião guarda o mundo e as missões; quem entra só precisa do código.</small>`;
 const modo=$("modo"),cod=$("cod");modo.onchange=()=>{cod.hidden=modo.value!=="cli"};cod.oninput=()=>{cod.value=cod.value.toUpperCase().replace(/[^A-Z0-9]/g,"")};
 document.querySelectorAll("[data-c]").forEach(b=>b.onclick=()=>{if(modo.value==="cli"&&cod.value.length!==6){alert("Digite o código de 6 letras/números da sala.");return}iniciar(modo.value==="clilocal"?"clilocal":modo.value,b.dataset.c,$("nome").value.trim(),cod.value,false)});
 $("cont")&&($("cont").onclick=()=>{if(modo.value==="cli"&&cod.value.length!==6){alert("Digite o código da sala.");return}iniciar(modo.value,sv.cls,sv.nome,cod.value,true)});
 $("iabtn").onclick=()=>{const p=$("iap");p.hidden=!p.hidden;if(!p.hidden){p.innerHTML=`<p>A IA só roda no anfitrião. Sem chave, o jogo cria as missões sozinho.<br><select id="iaprov">${Object.entries(PROVS).map(([k,v])=>`<option value="${k}" ${ia?.prov===k?"selected":""}>${v.n}</option>`).join("")}</select> <input id="iakey" type="password" placeholder="cole a chave de API" value="${esc(ia?.key||"")}" size="30"><br><small id="iadica"></small><br><button id="iasalvar">Salvar</button> <button id="iatestar">Testar</button> <span id="iast"></span></p>`;
  const dica=()=>{$("iadica").textContent="Chave em "+PROVS[$("iaprov").value].abrir+" · fica só neste navegador."};dica();$("iaprov").onchange=dica;
  $("iasalvar").onclick=()=>{try{localStorage.setItem("px_ia",JSON.stringify({prov:$("iaprov").value,key:$("iakey").value.trim()}))}catch(e){}$("iast").textContent="Salvo.";$("iabtn").textContent="⚙ IA narradora (ativa)"};
  $("iatestar").onclick=async()=>{$("iasalvar").click();$("iast").textContent="Testando…";try{const r=await chamarIA("Responda só com um JSON.",'Responda {"ok":true}');$("iast").textContent=extrairJson(r)?"✅ Funcionou.":"A IA respondeu, mas fora do formato."}catch(e){$("iast").textContent="❌ "+(e.message||e)}}}}}
menu();requestAnimationFrame(loop);
