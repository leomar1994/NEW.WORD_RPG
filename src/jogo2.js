// ============ ESTADO ============
let P=null,proj=[],flo=[],regsLog=[],hora=.3,dialogo=null,mapaGrande=false,parado=true,nota=0,papel="solo",souAnf=true;
const EU={id:Math.random().toString(36).slice(2,8)},outros=new Map(),keys={};let mundoPronto=false;
const prof=()=>2+Math.floor((P.nivel-1)/4),caP=()=>CLASSES[P.cls].ca+(P.casa?1:0),slotsMax=()=>2+Math.floor(P.nivel/2);
const seguro=()=>Math.hypot(P.x-VX*T,P.y-VY*T)<T*3||Math.hypot(P.x-VX*T-T*2,P.y-(VY-6)*T)<T*3.2;
function log(t,c){regsLog.push({t,c:c||"#ddd",ts:performance.now()});if(regsLog.length>8)regsLog.shift()}
function flutuar(x,y,t,c){flo.push({x,y,t,c,v:0})}
// ============ REDE ============
const canal=Rede.canal("px");
function env(m){if(papel==="solo")return;m.de=EU.id;try{canal.postMessage(m)}catch(e){}}
canal.onmessage=ev=>{try{recebe(ev.data||{})}catch(e){console.warn(e)}};
function lerMundoSalvo(){try{return JSON.parse(localStorage.getItem("px-mundo")||"null")}catch(e){return null}}
function salvarMundo(){if(papel==="cli")return;try{localStorage.setItem("px-mundo",JSON.stringify({seed,regs,mis,feitas}))}catch(e){}}
function salvar(){try{localStorage.setItem("px-save",JSON.stringify(P))}catch(e){}}
function pacoteMundo(extra){return{t:"mundo",seed,regs,mis:misPub(),feitas,mons:mons.map(m=>[m.id,m.hx|0,m.hy|0,m.missao,m.boss||0]),...(extra||{})}}
function aplicarMundo(m){seed=m.seed;regs=m.regs||[];gerarMapa(seed);feitas=m.feitas||0;mis=m.mis||null;
 const velho=mons;mons=m.mons.map((a,i)=>{const o=velho[i];return o&&o.id===a[0]?o:novoMon(a[0],a[1],a[2],a[3],a[4])});mundoPronto=true}
// ============ MISSÕES (a IA cria; o mundo cresce a cada missão cumprida) ============
const misPub=()=>mis?{titulo:mis.titulo,fala:mis.fala,alvo:mis.alvo,qtd:mis.qtd,n:mis.n,xp:mis.xp,ouro:mis.ouro,regiao:mis.regiao,epilogo:mis.epilogo,nova:mis.nova,gerando:mis.gerando}:null;
function lerIA(){try{return JSON.parse(localStorage.getItem("px_ia")||"null")}catch(e){return null}}
const PROVS={gemini:{n:"Gemini (Google)",url:"https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",modelo:"gemini-2.5-flash",abrir:"aistudio.google.com/apikey"},
 groq:{n:"Groq",url:"https://api.groq.com/openai/v1/chat/completions",modelo:"llama-3.3-70b-versatile",abrir:"console.groq.com/keys"},
 openrouter:{n:"OpenRouter (modelos grátis)",url:"https://openrouter.ai/api/v1/chat/completions",modelo:"openrouter/free",abrir:"openrouter.ai/keys"},
 anthropic:{n:"Claude Haiku (pago)",url:"https://api.anthropic.com/v1/messages",modelo:"claude-haiku-5-5",abrir:"platform.claude.com/settings/keys"}};
async function chamarIA(sistema,usuario){const c=lerIA();if(!c?.key)throw new Error("sem chave");const p=PROVS[c.prov]||PROVS.gemini,ctl=new AbortController(),to=setTimeout(()=>ctl.abort(),30000);
 try{let r,j;
  if(c.prov==="anthropic"){r=await fetch(p.url,{method:"POST",signal:ctl.signal,headers:{"Content-Type":"application/json","x-api-key":c.key,"anthropic-version":"2023-06-01","anthropic-dangerous-direct-browser-access":"true"},body:JSON.stringify({model:p.modelo,max_tokens:900,system:sistema,messages:[{role:"user",content:usuario}]})});
   j=await r.json();if(!r.ok)throw new Error(j.error?.message||r.status);return j.content?.[0]?.text||""}
  r=await fetch(p.url,{method:"POST",signal:ctl.signal,headers:{"Content-Type":"application/json",Authorization:"Bearer "+c.key},body:JSON.stringify({model:p.modelo,temperature:.95,messages:[{role:"system",content:sistema},{role:"user",content:usuario}]})});
  j=await r.json();if(!r.ok)throw new Error(j.error?.message||j[0]?.error?.message||r.status);return j.choices?.[0]?.message?.content||""}finally{clearTimeout(to)}}
function extrairJson(t){const a=String(t||"").indexOf("{"),b=String(t||"").lastIndexOf("}");if(a<0||b<=a)return null;try{return JSON.parse(t.slice(a,b+1))}catch(e){return null}}
function regsNomes(){return["Vale Inicial",...regs.map(r=>r.nome)]}
function monstrosDisponiveis(){const s=new Set(POOL.vale);regs.forEach(r=>(POOL[r.bioma]||[]).forEach(i=>s.add(i)));return[...s]}
function slotLivre(){for(let k=0;k<8;k++)if(!regs.some(r=>r.k===k))return k;return -1}
function validarMissao(j,nivel){if(!j||typeof j!=="object")return null;const disp=monstrosDisponiveis();let alvo=String(j.alvo||"").toLowerCase().trim();if(!MON[alvo]){alvo=Object.keys(MON).find(k=>MON[k].n.toLowerCase()===alvo)||"";}if(!disp.includes(alvo))alvo=sorte(disp);
 const qtd=clamp(parseInt(j.qtd)||4,2,8),dif=MON[alvo].xp;let reg=regsNomes().find(n=>n.toLowerCase()===String(j.regiao_alvo||"").toLowerCase())||sorte(regsNomes());
 let nova=null;{const b=Object.keys(BIOMAS).includes(j.nova_regiao?.bioma)?j.nova_regiao.bioma:ORDEM_BIOMAS[regs.length%ORDEM_BIOMAS.length];
  nova={bioma:b,nome:String(j.nova_regiao?.nome||sorte(NOMES[b])).slice(0,40),desc:String(j.nova_regiao?.descricao||"").slice(0,220)}}
 return{titulo:String(j.titulo||"Missão da Guilda").slice(0,60),fala:String(j.fala_npc||"Precisamos de você.").slice(0,420),epilogo:String(j.epilogo||"A Guilda agradece.").slice(0,300),alvo,qtd,n:0,xp:Math.round(qtd*dif*.8+60),ouro:Math.round(qtd*(MON[alvo].ouro[1]+3)),regiao:reg,nova,gerando:false}}
function missaoLocal(){const disp=monstrosDisponiveis(),alvo=feitas===0?"goblin":sorte(disp),qtd=feitas===0?4:R(3,6),n=MON[alvo].n;
 const falas=[`Os ${n}s estão incomodando a região. Elimine ${qtd} deles, viajante.`,`Preciso de alguém corajoso: ${qtd} ${n}s ameaçam nossas rotas.`,`A Guilda paga bem por ${qtd} ${n}s derrotados. Aceita?`];
 const b=ORDEM_BIOMAS[regs.length%ORDEM_BIOMAS.length];return validarMissao({titulo:"Caçada: "+n,fala_npc:sorte(falas),alvo,qtd,regiao_alvo:sorte(regsNomes()),epilogo:"Bom trabalho! O caminho para novas terras se abriu.",nova_regiao:{bioma:b,nome:sorte(NOMES[b]),descricao:""}})}
let gerandoMis=false;
async function gerarMissao(){if(papel==="cli"||gerandoMis)return;gerandoMis=true;mis={titulo:"A Guilda prepara uma missão…",fala:"",alvo:"goblin",qtd:1,n:0,xp:0,ouro:0,regiao:"",gerando:true};env({t:"snapmis",mis:misPub()});
 let nova=null;const niv=Math.round([P.nivel,...[...outros.values()].map(o=>o.nivel||1)].reduce((a,b)=>a+b,0)/(1+outros.size));
 if(lerIA()?.key){try{const livres=slotLivre()>=0,bioOrd=ORDEM_BIOMAS[regs.length%ORDEM_BIOMAS.length];
  const sis="Você é o narrador de um RPG de fantasia medieval em pixel art (regras D&D 5e) em português do Brasil. Responda APENAS com um objeto JSON válido, sem texto fora dele.";
  const us=`Crie a PRÓXIMA missão de caça da Guilda da vila para um grupo de nível médio ${niv}.\nRegiões já abertas: ${regsNomes().join(", ")}.\nMonstros que existem (use exatamente um destes ids em "alvo"): ${monstrosDisponiveis().map(i=>i+" ("+MON[i].n+")").join(", ")}.\nMissões já feitas: ${feitas}. Seja criativo e evite repetir o tema de antes: ${mis?.titulo&&!mis.gerando?mis.titulo:"nenhuma"}.\nFormato: {"titulo":"curto","fala_npc":"a Capitã Vera fala ao grupo em 2 ou 3 frases, com um mistério ou motivo","alvo":"id","qtd":3 a 7,"regiao_alvo":"uma das regiões abertas","epilogo":"2 frases narrando o desfecho quando cumprirem"${livres?`,"nova_regiao":{"nome":"nome inventado de uma terra ainda desconhecida que a missão revelará","bioma":"um de: deserto, neve, pantano, sombria, ruinas, vulcao (sugestão: ${bioOrd})","descricao":"2 frases descrevendo a paisagem e um perigo"}`:""}}`;
  nova=validarMissao(extrairJson(await chamarIA(sis,us)),niv)}catch(e){console.warn("IA:",e);log("⚠ A IA não respondeu; missão criada pelo jogo.","#e67e22")}}
 mis=nova||missaoLocal();gerandoMis=false;spawnMissao(mis.alvo,regs.find(r=>r.nome===mis.regiao),mis.qtd);salvarMundo();env(pacoteMundo());env({t:"log",txt:`📜 Nova missão da Guilda: ${mis.titulo}`,cor:"#f1c40f"});log(`📜 Nova missão da Guilda: ${mis.titulo}`,"#f1c40f");}
function concluirMissao(){if(!mis||mis.gerando)return;const m=mis,nm=outros.size+1,bonus=1+.1*(nm-1);env({t:"misok",titulo:m.titulo,xp:m.xp,ouro:m.ouro,epilogo:m.epilogo,bonus});ganharRecompensa(m.titulo,m.xp,m.ouro,m.epilogo,bonus);
 mons.forEach(x=>{x.missao=0});feitas++;mis=null;
 if(m.nova){let k=slotLivre();if(k<0){const v=regs.shift();k=v.k;limparRegiao(k);log(`🗺 ${v.nome} ficou para trás, engolida pela névoa.`,"#999")}const reg={k,nome:m.nova.nome,bioma:m.nova.bioma,desc:m.nova.desc,g:feitas};regs.push(reg);carvarMasm(reg);povoarRegiao(reg);const msg=`🗺 O mundo se expande: ${reg.nome} (${BIOMAS[reg.bioma]}) foi revelada! ${reg.desc}`;log(msg,"#74b9ff");env({t:"log",txt:msg,cor:"#74b9ff"})}
 salvarMundo();env(pacoteMundo());setTimeout(gerarMissao,1200)}
function ganharRecompensa(t,xp,ouro,epi,bonus){const x=Math.round(xp*(bonus||1));P.xp+=x;P.ouro+=ouro;log(`📜 Missão cumprida: ${t} (+${x} XP, +${ouro} 🪙)${bonus>1?" bônus de grupo!":""}`,"#f1c40f");if(epi)log("“"+epi+"”","#c9a24a");subirNivel();salvar()}
function subirNivel(){while(P.nivel<10&&P.xp>=XPN[P.nivel]){P.nivel++;const gg=Math.max(1,R(1,CLASSES[P.cls].pv)+mod(P.a.con));P.pvmax+=gg;P.pv=P.pvmax;P.slots=slotsMax();log(`⭐ Nível ${P.nivel}! PV máx +${gg}, proficiência +${prof()}`,"#f1c40f");flutuar(P.x,P.y-30,"NÍVEL "+P.nivel,"#f1c40f")}}
// ============ COMBATE ============
const livre=(x,y)=>{const r=9;return!(solido(Math.floor((x-r)/T),Math.floor((y-r)/T))||solido(Math.floor((x+r)/T),Math.floor((y-r)/T))||solido(Math.floor((x-r)/T),Math.floor((y+r)/T))||solido(Math.floor((x+r)/T),Math.floor((y+r)/T)))};
function maisPerto(r){let b=null,bd=r*T,bi=-1;mons.forEach((m,i)=>{if(m.morto)return;const dd=Math.hypot(m.x-P.x,m.y-P.y);if(dd<bd){bd=dd;b=m;bi=i}});return b?{m:b,i:bi}:null}
function enviarHit(i,dm,crit){if(papel==="cli")env({t:"hit",i,dm,crit});else aplicarHit(i,dm,crit,EU.id)}
function atacar(alvo,esp){const c=CLASSES[P.cls],m=alvo.m,M=MON[m.id],vant=!!P.oculto||!m.aggro;let dado=R(1,20);if(vant)dado=Math.max(dado,R(1,20));const bonus=prof()+mod(P.a[c.mira]),tot=dado+bonus,crit=dado===20,ok=crit||(dado!==1&&tot>=M.ca);
 if(P.oculto){P.oculto=0;flutuar(P.x,P.y-30,"revelado","#999")}
 if(!ok){flutuar(m.x,m.y-20,"Errou ("+tot+" vs CA "+M.ca+")","#aaa");log(`🎲 ${dado}+${bonus}=${tot} vs CA ${M.ca} — erro`,"#999");enviarHit(alvo.i,0,false);return}
 let dm=d(crit?2:1,c.dado)+(c.mira==="int"?0:mod(P.a[c.mira]));if(esp==="poder")dm+=d(1,c.dado);if(P.cls==="Ladino"){const ali=[...outros.values()].some(o=>Math.hypot(o.x-m.x,o.y-m.y)<T*1.5);if((vant||ali)&&(P.furtCd||0)<=0){const sd=d(Math.ceil(P.nivel/2)*(crit?2:1),6);dm+=sd;P.furtCd=.8;flutuar(m.x,m.y-34,"🗡 Furtivo +"+sd,"#a29bfe")}}
 dm=Math.max(1,dm);flutuar(m.x,m.y-20,"-"+dm,crit?"#f1c40f":"#ff6b6b");log(`🎲 ${dado}+${bonus}=${tot} vs CA ${M.ca} — ${crit?"CRÍTICO! ":""}${dm} de dano`,crit?"#f1c40f":"#fff");enviarHit(alvo.i,dm,crit)}
function aplicarHit(i,dm,crit,por){const m=mons[i];if(!m||m.morto)return;m.aggro=1;if(dm<=0)return;m.hp-=dm;if(por!==EU.id)flutuar(m.x,m.y-20,"-"+dm,crit?"#f1c40f":"#ff6b6b");env({t:"flo",x:m.x|0,y:m.y-20|0,txt:"-"+dm,cor:crit?"#f1c40f":"#ff6b6b",por});
 if(m.hp<=0){m.morto=performance.now()+30000;const M=MON[m.id],o=R(M.ouro[0],M.ouro[1])*(m.boss?3:1);if(m.boss){const rg=regs.find(r=>r.k===m.boss-1);if(rg){rg.limpa=1;salvarMundo();env(pacoteMundo())}const msg=`🏆 O chefe de ${masmNome(m.boss-1)} caiu! Recompensa em dobro.`;log(msg,"#ffd166");env({t:"log",txt:msg,cor:"#ffd166"});if(por===EU.id){P.inv.grande=(P.inv.grande||0)+2;P.inv.energia=(P.inv.energia||0)+1;log("🎁 +2 Poções Maiores e +1 Poção de Energia","#f39c12")}}if(mis&&!mis.gerando&&mis.alvo===m.id&&mis.n<mis.qtd){mis.n++}
  const nm=outros.size+1,bonus=1+.1*(nm-1);env({t:"kill",i,xp:M.xp,ouro:o,por,bonus,nome:M.n});aoMatar(M,o,por===EU.id,bonus*(m.boss?2:1));if(mis&&mis.n>=mis.qtd&&!mis.gerando)concluirMissao()}}
function aoMatar(M,o,fui,bonus){const x=Math.round(M.xp*bonus);P.xp+=x;if(fui)P.ouro+=o;log(`☠ ${M.n} derrotado: +${x} XP${fui?`, +${o} 🪙`:""}${bonus>1?" (bônus de grupo)":""}`,"#7bed9f");subirNivel();salvar()}
// Esconder-se (5e): Furtividade (Des + perícia, dobrada no Ladino) contra a Percepção passiva dos monstros por perto
function esconder(){if(parado||P.pv<=0||P.oculto||(P.escCd||0)>0)return;P.escCd=3;
 if(mons.some(m=>!m.morto&&m.aggro&&Math.hypot(m.x-P.x,m.y-P.y)<T*2)){log("Não dá para se esconder com um inimigo colado em você.","#e74c3c");return}
 const dado=R(1,20),tot=dado+mod(P.a.des)+(P.cls==="Ladino"?prof()*2:0),visto=dado!==20&&mons.some(m=>!m.morto&&Math.hypot(m.x-P.x,m.y-P.y)<T*8&&tot<10+Math.floor(MON[m.id].atq/2));
 log(`🎲 Furtividade: ${tot} vs Percepção passiva — ${visto?"visto":"escondido"}`,visto?"#999":"#9ad8ff");if(visto)return;
 P.oculto=1;P.furtTotal=tot;mons.forEach(m=>{if(!m.morto&&Math.hypot(m.x-P.x,m.y-P.y)<T*12)m.aggro=0});flutuar(P.x,P.y-30,"🥷 escondido","#9ad8ff")}
function usarQ(){if(parado||P.cdA>0||P.pv<=0)return;const c=CLASSES[P.cls],a=maisPerto(c.alc+.4);if(!a)return;P.cdA=.6;P.face=a.m.x>P.x?1:-1;if(c.proj)proj.push({x:P.x,y:P.y,m:a.m,t:0});atacar(a)}
function usarF(){if(parado||P.cdF>0||P.pv<=0)return;const c=CLASSES[P.cls],f=c.f;if(f.slot&&P.slots<f.slot){log("Sem espaços de magia! Descanse na fogueira ou use a Poção de Energia (C).","#e74c3c");return}
 if(P.cls==="Clérigo"){P.slots--;P.cdF=f.cd;const h=d(1,8)+mod(P.a.sab);P.pv=Math.min(P.pvmax,P.pv+h);flutuar(P.x,P.y-20,"+"+h,"#2ecc71");log(`✨ Palavra de Cura: +${h} PV`,"#2ecc71");return}
 if(P.cls==="Mago"){const a=maisPerto(7);if(!a)return;P.slots--;P.cdF=f.cd;log("🔥 Bola de Fogo!","#e67e22");const dc=8+prof()+mod(P.a.int);mons.forEach((o,i)=>{if(o.morto||Math.hypot(o.x-a.m.x,o.y-a.m.y)>T*2.5)return;let dm=d(3,6);if(R(1,20)<dc-1)dm=Math.floor(dm/2);flutuar(o.x,o.y-20,"-"+dm,"#e67e22");enviarHit(i,dm,false)});proj.push({x:P.x,y:P.y,m:a.m,t:0,fogo:1});return}
 const a=maisPerto(c.alc+.4);if(!a)return;P.cdF=f.cd;P.face=a.m.x>P.x?1:-1;atacar(a,P.cls==="Guerreiro"?"poder":"furtivo")}
function pocao(k){if(parado||P.pv<=0)return;const ch={z:"pocao",x:"grande",c:"energia"}[k];if(!P.inv[ch]){log(`Você não tem ${IT[ch].n}.`,"#e74c3c");return}P.inv[ch]--;
 if(ch==="energia"){P.slots=slotsMax();log("🧪 Espaços de magia restaurados.","#74b9ff");return}const h=ch==="pocao"?d(2,4)+2:d(4,4)+4;P.pv=Math.min(P.pvmax,P.pv+h);flutuar(P.x,P.y-20,"+"+h,"#2ecc71");log(`🧪 ${IT[ch].n}: +${h} PV`,"#2ecc71")}
function danoEmJogador(M,m,alvoId,caAlvo){const dado=R(1,20),tot=dado+M.atq,ok=dado===20||(dado!==1&&tot>=caAlvo);if(!ok)return{dm:0,txt:`${M.n} erra (${dado}+${M.atq}=${tot} vs CA ${caAlvo})`};
 let dm=d(M.dano[0],M.dano[1])+M.dano[2];if(dado===20)dm+=d(M.dano[0],M.dano[1]);return{dm,txt:`💥 ${M.n} acerta: ${dado}+${M.atq}=${tot} vs CA ${caAlvo} — ${dm} de dano`}}
function receberDano(dm,txt){if(dm<=0){flutuar(P.x,P.y-20,"Esquivou!","#74b9ff");return}P.pv-=dm;flutuar(P.x,P.y-20,"-"+dm,"#ff4757");log(txt,"#ff7675");if(P.pv<=0)morrer()}
function morrer(){const p=Math.floor(P.ouro*.1);P.ouro-=p;log(`☠ Você caiu! Perdeu ${p} 🪙 e acordou na fogueira.`,"#e74c3c");P.pv=Math.ceil(P.pvmax/2);P.x=VX*T+16;P.y=(VY+1)*T;salvar()}
// ============ NPCs ============
const NPCS=[{id:"mercador",x:VX+5.5,y:VY-1.2,cor:"#9b59b6",n:"Mercadora Lia",loja:1},{id:"sacerdote",x:VX,y:VY-5.2,cor:"#ecf0f1",n:"Sacerdotisa Ana"},{id:"guilda",x:VX,y:VY+4.2,cor:"#e67e22",n:"Capitã Vera (Guilda)"}];
function masmUsar(){const tx=P.x/T,ty=P.y/T;let k=-1;for(const r of regs){const a=masmR(r.k);if(tx>=a.x&&tx<a.x+a.w&&ty>=a.y&&ty<a.y+a.h)k=r.k}
 const pos=(p,dx,dy)=>{P.x=(p[0]+.5+dx)*T;P.y=(p[1]+.5+dy)*T;if(!livre(P.x,P.y)){P.x=(p[0]+.5)*T;P.y=(p[1]+.5)*T}};
 if(k>=0){const s=masmSaida(k);if(Math.hypot((s[0]+.5)*T-P.x,(s[1]+.5)*T-P.y)<T*2.4){pos(masmEntrada(k),0,1);log(`🌅 Você saiu de ${masmNome(k)}.`,"#9ad8ff");return true}return false}
 for(const r of regs){const e=masmEntrada(r.k);if(Math.hypot((e[0]+.5)*T-P.x,(e[1]+.5)*T-P.y)<T*2.4){pos(masmSaida(r.k),2,0);log(`🕯 Você entrou em ${masmNome(r.k)}. O chefe espera na última sala!${r.limpa?" (já derrotado)":""}`,"#c9a0ff");return true}}return false}
function falar(){if(parado)return;if(masmUsar())return;for(const n of NPCS){if(Math.hypot(n.x*T-P.x,n.y*T-P.y)>T*1.9)continue;abrirNpc(n);return}
 if(Math.hypot(P.x-(VX+6)*T,P.y-(VY+4.7)*T)<T*2){P.pv=P.pvmax;P.slots=slotsMax();log("🏠 Você descansou em casa.","#7bed9f");if(!P.casa){P.casa=1;log("🏠 O conforto da casa dá +1 de CA!","#f1c40f")}salvar()}}
function abrirNpc(n){let h=`<b>${n.n}</b><br>`,b="";
 if(n.id==="guilda"){if(!mis)h+="“Estamos sem missões agora…”",b=`<button onclick="pedirMissao()">Pedir missão</button>`;else if(mis.gerando)h+="“Só um instante, estou escolhendo o trabalho certo para o grupo…”";
  else{h+=`<i>${esc(mis.titulo)}</i><br>“${esc(mis.fala)}”<br><small>Alvo: ${MON[mis.alvo].n} ${mis.n}/${mis.qtd} · Onde: ${esc(mis.regiao)} · Recompensa para cada um: ${mis.xp} XP e ${mis.ouro} 🪙. A missão é do grupo todo e, ao cumpri-la, novas terras se abrem.</small>`;if(mis.n===0)b=`<button onclick="pedirMissao(1)">Pedir outra missão</button>`}}
 else if(n.id==="sacerdote"){h+="“Que a luz o proteja. Descanse aqui.”";P.pv=P.pvmax;P.slots=slotsMax();log("✨ A sacerdotisa restaura sua vida e magias.","#7bed9f")}
 else h+=`“Boas compras!” <small>Você tem ${P.ouro} 🪙</small>`;
 if(n.loja)b+=Object.entries(IT).map(([k,v])=>`<button onclick="comprar('${k}')">${v.n} — ${v.pr}🪙</button>`).join("");
 $("dlg").innerHTML=h+"<br>"+b+`<button onclick="fechar()">Fechar</button>`;$("dlg").style.display="block";dialogo=n}
window.fechar=()=>{$("dlg").style.display="none";dialogo=null};
window.pedirMissao=r=>{fechar();if(papel==="cli")env({t:"pedir",r});else{if(r&&mis&&mis.n>0)return;if(r){mons.forEach(x=>{x.missao=0});mis=null}gerarMissao()}};
window.comprar=k=>{if(P.ouro<IT[k].pr){log("Ouro insuficiente.","#e74c3c");return}P.ouro-=IT[k].pr;P.inv[k]++;log(`🛒 Comprou ${IT[k].n}.`,"#7bed9f");abrirNpc(dialogo);salvar()}
