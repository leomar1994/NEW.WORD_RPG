// ============ MENSAGENS DE REDE ============
function recebe(m){if(m.de===EU.id)return;
 if(m.t==="oi"){if(papel!=="cli"&&mundoPronto)env(pacoteMundo())}
 else if(m.t==="mundo"){if(papel==="cli"){const nova=!mundoPronto;aplicarMundo(m);if(nova&&P&&parado)entrarNoMundo();else if(m.regs&&!nova)desenharMundoNovo()}}
 else if(m.t==="p"){outros.set(m.id,{...m,ts:performance.now()})}
 else if(m.t==="saiu"){const o=outros.get(m.id);if(o)log(`👋 ${o.nome} saiu da sala.`,"#aaa");outros.delete(m.id)}
 else if(m.t==="snap"&&papel==="cli"){m.m.forEach((a,i)=>{const o=mons[i];if(!o)return;o.tx=a[0];o.ty=a[1];o.hp=a[2];o.morto=a[3];o.aggro=a[4]});if(m.mis!==undefined)mis=m.mis}
 else if(m.t==="snapmis"&&papel==="cli")mis=m.mis;
 else if(m.t==="hit"&&papel!=="cli")aplicarHit(m.i,m.dm,m.crit,m.de);
 else if(m.t==="flo"){if(m.por!==EU.id)flutuar(m.x,m.y,m.txt,m.cor)}
 else if(m.t==="kill"){if(papel==="cli"){const o=mons[m.i];if(o){o.morto=1;o.hp=0}aoMatar({xp:m.xp,n:m.nome},m.ouro,m.por===EU.id,m.bonus)}}
 else if(m.t==="atq"){if(m.para===EU.id)receberDano(m.dm,m.txt)}
 else if(m.t==="log")log(m.txt,m.cor);
 else if(m.t==="misok"&&papel==="cli")ganharRecompensa(m.titulo,m.xp,m.ouro,m.epilogo,m.bonus);
 else if(m.t==="pedir"&&papel!=="cli"){if(m.r&&mis&&mis.n>0)return;if(m.r){mons.forEach(x=>{x.missao=0});mis=null}gerarMissao()}}
function desenharMundoNovo(){}
// ============ LOOP ============
let tickRede=0,tickSnap=0;
function atualizar(dt){if(parado||!mundoPronto)return;hora=(Date.now()/240000)%1;P.cdA=Math.max(0,P.cdA-dt);P.cdF=Math.max(0,P.cdF-dt);P.furtCd=Math.max(0,(P.furtCd||0)-dt);P.escCd=Math.max(0,(P.escCd||0)-dt);if(P.oculto)for(const m of mons)if(!m.morto&&Math.hypot(m.x-P.x,m.y-P.y)<T*1.5&&10+Math.floor(MON[m.id].atq/2)>=P.furtTotal){P.oculto=0;flutuar(m.x,m.y-24,"❗ notou você","#e74c3c");break}
 if(!dialogo&&P.pv>0){let dx=(keys.d||keys.arrowright?1:0)-(keys.a||keys.arrowleft?1:0),dy=(keys.s||keys.arrowdown?1:0)-(keys.w||keys.arrowup?1:0);
  if(dx||dy){const l=Math.hypot(dx,dy),v=110*dt;dx=dx/l*v;dy=dy/l*v;if(livre(P.x+dx,P.y))P.x+=dx;if(livre(P.x,P.y+dy))P.y+=dy;if(dx)P.face=dx>0?1:-1}}
 if(seguro()&&P.pv<P.pvmax){nota+=dt;if(nota>.5){nota=0;P.pv=Math.min(P.pvmax,P.pv+1)}}
 if(Math.hypot(P.x-VX*T,P.y-VY*T)<T*2&&P.slots<slotsMax())P.slots=slotsMax();
 const now=performance.now();
 tickRede+=dt;if(tickRede>.1){tickRede=0;env({t:"p",id:EU.id,nome:P.nome,cls:P.cls,x:P.x|0,y:P.y|0,face:P.face,pv:P.pv,pvmax:P.pvmax,ca:caP(),nivel:P.nivel,s:(seguro()||P.oculto)?1:0})}
 for(const[id,o]of outros)if(now-o.ts>4000)outros.delete(id);
 if(papel==="cli"){for(const m of mons){m.x+=(m.tx-m.x)*Math.min(1,dt*12);m.y+=(m.ty-m.y)*Math.min(1,dt*12)}}
 else{ // anfitrião: simula os monstros para todos
  const alvos=[{id:EU.id,x:P.x,y:P.y,pv:P.pv,ca:caP(),s:seguro()||!!P.oculto},...[...outros.values()].map(o=>({id:o.id,x:o.x,y:o.y,pv:o.pv,ca:o.ca||12,s:o.s}))].filter(a=>a.pv>0);
  for(const m of mons){const M=MON[m.id];if(m.morto){if(now>m.morto&&!m.boss){m.morto=0;m.hp=M.hp;m.x=m.hx;m.y=m.hy;m.aggro=0}continue}
   m.cd=Math.max(0,m.cd-dt);let al=null,dd=1e9;for(const a of alvos){if(a.s)continue;const q=Math.hypot(a.x-m.x,a.y-m.y);if(q<dd){dd=q;al=a}}
   if(al&&(dd<T*5||m.aggro&&dd<T*10)){m.aggro=1;const sz=M.g||1,reach=T*(.9+(sz-1)*.5);
    if(dd>reach){const v=M.v*22*dt,nx=m.x+(al.x-m.x)/dd*v,ny=m.y+(al.y-m.y)/dd*v;if(!solido(Math.floor(nx/T),Math.floor(m.y/T)))m.x=nx;if(!solido(Math.floor(m.x/T),Math.floor(ny/T)))m.y=ny}
    else if(m.cd<=0){m.cd=1.4;const r=danoEmJogador(M,m,al.id,al.ca);if(al.id===EU.id)receberDano(r.dm,r.txt);else env({t:"atq",para:al.id,dm:r.dm,txt:r.txt})}}
   else{const hd=Math.hypot(m.hx-m.x,m.hy-m.y);if(hd>4){const v=M.v*18*dt;m.x+=(m.hx-m.x)/hd*v;m.y+=(m.hy-m.y)/hd*v;if(hd<40)m.aggro=0}}}
  tickSnap+=dt;if(tickSnap>.1){tickSnap=0;env({t:"snap",m:mons.map(m=>[m.x|0,m.y|0,m.hp,m.morto?1:0,m.aggro?1:0]),mis:misPub()})}}
 for(const p of proj)p.t+=dt;proj=proj.filter(p=>p.t<.25);for(const f of flo){f.y-=24*dt;f.v+=dt}flo=flo.filter(f=>f.v<1.1);
 if(Math.floor(now/5000)!==atualizar.s){atualizar.s=Math.floor(now/5000);salvar();salvarMundo()}}
// ============ DESENHO ============
function pessoa(x,y,cor,face,nome){x=Math.round(x);y=Math.round(y);g.fillStyle="#0005";g.fillRect(x-8,y+8,16,4);g.fillStyle=cor;g.fillRect(x-6,y-4,12,14);g.fillStyle="#f0c8a0";g.fillRect(x-5,y-12,10,8);g.fillStyle="#000";g.fillRect(x+(face>0?1:-4),y-9,2,2);if(nome){g.fillStyle="#fff";g.font="10px sans-serif";g.textAlign="center";g.fillText(nome,x,y-16)}}
function desenhar(){const cx=clamp(P.x-W/2,0,MW*T-W),cy=clamp(P.y-H/2,0,MH*T-H);g.fillStyle="#000";g.fillRect(0,0,W,H);const x0=Math.floor(cx/T),y0=Math.floor(cy/T),tt=Math.floor(performance.now()/600);
 for(let y=y0;y<=y0+H/T+1&&y<MH;y++)for(let x=x0;x<=x0+W/T+1&&x<MW;x++){const px=x*T-cx,py=y*T-cy;if(!acessivel(x,y)){g.fillStyle="#0a0814";g.fillRect(px,py,T,T);if((x+y)%2===0){g.fillStyle="#120e22";g.fillRect(px+4,py+4,T-8,T-8)}continue}
  const t=map[y][x],bm=biomaEm(x,y),pal=PAL[bm]||PAL.vale;if(t>=7){g.fillStyle=t===7?((x+y)&1?"#4a4650":"#43404b"):"#15111c";g.fillRect(px,py,T,T);if(t===8){g.fillStyle="#241d2e";g.fillRect(px+2,py+2,T-4,T-10)}continue}g.fillStyle=t===1?pal[0]:pal[t];g.fillRect(px,py,T,T);
  if(t===0&&(x*7+y*13)%5===0){g.fillStyle=pal[1];g.fillRect(px+8,py+10,2,6)}
  if(t===1){if(bm==="deserto"){g.fillStyle="#3b7a32";g.fillRect(px+13,py+6,6,22);g.fillRect(px+7,py+12,6,4);g.fillRect(px+19,py+9,6,4)}else{g.fillStyle="#5b3a1e";g.fillRect(px+13,py+18,6,12);g.fillStyle=pal[1];g.fillRect(px+3,py+2,26,18);g.fillStyle=bm==="neve"?"#fff":"#3b7a32";g.fillRect(px+7,py+5,18,8)}}
  if(t===2&&(x+y+tt)%3===0){g.fillStyle=bm==="vulcao"?"#ffa04a":"#5a9bd5";g.fillRect(px+6,py+14,10,2)}
  if(t===6){g.fillStyle="#8b2e2e";g.fillRect(px,py,T,T);g.fillStyle="#5c1d1d";g.fillRect(px,py+T-4,T,4)}}
 casas.forEach(([x,y,w,h,n])=>{const px=x*T-cx,py=y*T-cy;g.fillStyle=n==="Templo"?"#d8d0c0":n==="Guilda"?"#8a5a1e":"#7a2525";g.fillRect(px,py,w*T,h*T);g.fillStyle="#2b1a10";g.fillRect(px+w*T/2-8,py+h*T-22,16,22);g.fillStyle="#fff";g.font="11px sans-serif";g.textAlign="center";g.fillText(n,px+w*T/2,py+12)});
 {const fx=VX*T-cx,fy=VY*T-cy;g.fillStyle="#5b3a1e";g.fillRect(fx-10,fy+4,20,6);const f=Math.sin(performance.now()/90)*2;g.fillStyle="#e67e22";g.fillRect(fx-7,fy-8+f,14,14);g.fillStyle="#f1c40f";g.fillRect(fx-3,fy-4+f,6,8)}
 for(const r of regs){for(const lado of[0,1]){const p=lado?masmSaida(r.k):masmEntrada(r.k),px=(p[0]+.5)*T-cx,py=(p[1]+.5)*T-cy;if(px<-40||px>W+40||py<-40||py>H+40)continue;const cor=lado?"#5cc8ff":"#a35cff",pu=1+Math.sin(performance.now()/300)*.12;g.strokeStyle=cor;g.lineWidth=4;g.beginPath();g.ellipse(px,py,11*pu,15*pu,0,0,6.283);g.stroke();g.fillStyle=cor+"55";g.fill();g.fillStyle="#fff";g.font="10px sans-serif";g.textAlign="center";g.fillText(lado?"Saída (E)":masmNome(r.k)+" (E)",px,py-22)}}
 for(const n of NPCS){const px=n.x*T-cx,py=n.y*T-cy;pessoa(px,py,n.cor,1,"");if(n.id==="guilda"&&mis&&!mis.gerando&&mis.n<mis.qtd){g.fillStyle="#f1c40f";g.font="bold 18px sans-serif";g.textAlign="center";g.fillText(mis.n===0?"!":"…",px,py-18)}}
 mons.forEach(m=>{if(m.morto)return;const M=MON[m.id],px=m.x-cx,py=m.y-cy;if(px<-40||px>W+40||py<-40||py>H+40)return;const s=(M.g||1)*(m.boss?1.5:1);
  g.fillStyle="#0005";g.fillRect(px-9*s,py+7*s,18*s,4);g.fillStyle=M.cor;g.fillRect(px-8*s,py-7*s,16*s,15*s);g.fillStyle="#fff";g.fillRect(px-5*s,py-4*s,3*s,3*s);g.fillRect(px+2*s,py-4*s,3*s,3*s);g.fillStyle="#000";g.fillRect(px-4*s,py-3*s,1.5*s,1.5*s);g.fillRect(px+3*s,py-3*s,1.5*s,1.5*s);
  g.fillStyle="#400";g.fillRect(px-10*s,py-12*s,20*s,3);g.fillStyle="#e74c3c";g.fillRect(px-10*s,py-12*s,20*s*Math.max(0,m.hp)/(m.hpm||M.hp),3);if(m.missao||(mis&&mis.alvo===m.id&&!mis.gerando)){g.fillStyle="#f1c40f";g.fillRect(px-2,py-18*s,4,4)}});
 for(const o of outros.values())pessoa(o.x-cx,o.y-cy,CLASSES[o.cls]?.cor||"#ccc",o.face,`${o.nome} (${o.nivel})`);
 if(P.oculto)g.globalAlpha=.4;pessoa(P.x-cx,P.y-cy,CLASSES[P.cls].cor,P.face,P.nome||"Você");g.globalAlpha=1;
 for(const p of proj){const k=p.t/.25,px=(p.x+(p.m.x-p.x)*k)-cx,py=(p.y+(p.m.y-p.y)*k)-cy;g.fillStyle=p.fogo?"#e67e22":"#f39c12";g.fillRect(px-4,py-4,8,8);g.fillStyle="#fff";g.fillRect(px-1,py-1,2,2)}
 for(const f of flo){g.fillStyle=f.c;g.font="bold 12px sans-serif";g.textAlign="center";g.fillText(f.t,f.x-cx,f.y-cy)}
 const esc2=Math.max(0,Math.sin((hora-.25)*Math.PI*2+Math.PI))*.55;if(esc2>.02){g.fillStyle=`rgba(5,5,30,${esc2})`;g.fillRect(0,0,W,H);const gr=g.createRadialGradient(VX*T-cx,VY*T-cy,4,VX*T-cx,VY*T-cy,150*Math.min(1,esc2*2.2));gr.addColorStop(0,"rgba(255,170,60,.45)");gr.addColorStop(1,"rgba(255,170,60,0)");g.fillStyle=gr;g.fillRect(0,0,W,H)}
 // mapa
 const ms=mapaGrande?Math.min(5,(H-30)/MH):1.4,ox=mapaGrande?(W-MW*ms)/2:W-MW*ms-8,oy=mapaGrande?(H-MH*ms)/2+8:H-MH*ms-8;if(mapaGrande){g.fillStyle="#000d";g.fillRect(0,0,W,H)}g.globalAlpha=mapaGrande?1:.85;
 for(let y=0;y<MH;y+=1)for(let x=0;x<MW;x+=1){if(!acessivel(x,y)){if(mapaGrande){g.fillStyle="#0a0814";g.fillRect(ox+x*ms,oy+y*ms,ms,ms)}continue}const t=map[y][x],pal=PAL[biomaEm(x,y)]||PAL.vale;g.fillStyle=t>=7?(t===7?"#6b6572":"#15111c"):t===1?pal[1]:pal[t];g.fillRect(ox+x*ms,oy+y*ms,Math.ceil(ms),Math.ceil(ms))}
 g.fillStyle="#fff";g.fillRect(ox+P.x/T*ms-2,oy+P.y/T*ms-2,5,5);g.fillStyle="#74b9ff";for(const o of outros.values())g.fillRect(ox+o.x/T*ms-2,oy+o.y/T*ms-2,4,4);g.fillStyle="#f1c40f";g.fillRect(ox+VX*ms-2,oy+VY*ms-2,5,5);
 if(mis&&!mis.gerando){const r=regs.find(r=>r.nome===mis.regiao),[dx,dy]=r?SLOTS[r.k]:[0,-20];g.fillStyle="#f1c40f";g.font="bold "+(mapaGrande?16:11)+"px sans-serif";g.textAlign="center";g.fillText("?",ox+(VX+dx)*ms,oy+(VY+dy)*ms+4)}
 if(mapaGrande){g.fillStyle="#fff";g.font="12px sans-serif";g.textAlign="center";regs.forEach(r=>{const[dx,dy]=SLOTS[r.k];g.fillText(r.nome,ox+(VX+dx)*ms,oy+(VY+dy)*ms-8)});g.fillText("Vila",ox+VX*ms,oy+VY*ms-8);g.fillText("Mapa · branco = você · azul = aliados · ? = missão · M fecha",W/2,16)}
 g.globalAlpha=1;
 const c=CLASSES[P.cls],hp=P.pv/P.pvmax,xi=XPN[P.nivel-1],xpp=P.nivel>=10?1:(P.xp-xi)/(XPN[P.nivel]-xi),rg=regiaoEm(P.x/T,P.y/T);
 $("hud").innerHTML=`<b>${esc(P.nome||"")} · ${P.cls} nv ${P.nivel}</b> · CA ${caP()} · 🪙 ${P.ouro}<div class="bar"><i style="width:${hp*100}%;background:#e74c3c"></i><span>PV ${P.pv}/${P.pvmax}</span></div><div class="bar"><i style="width:${xpp*100}%;background:#9b59b6"></i><span>XP ${P.xp}</span></div>${c.f.slot?`<div>✨ Espaços: ${P.slots}/${slotsMax()}</div>`:""}<div>Q ${c.arma.split(" ").slice(0,2).join(" ")} · F ${c.f.nome}${P.cdF>0?" ("+P.cdF.toFixed(1)+"s)":""}</div><div>Z 🧪${P.inv.pocao} · X 🧪+${P.inv.grande} · C ⚡${P.inv.energia} · H 🥷${P.oculto?" escondido":""}</div><div>📍 ${rg?esc(rg.nome):"Vale Inicial"}${papel!=="solo"?` · 👥 ${outros.size+1}`:""}${papel!=="solo"&&Rede.estado.codigo?` · sala ${Rede.estado.codigo}`:""}</div>${seguro()?"<div style='color:#7bed9f'>⛺ Local seguro</div>":""}`;
 $("quest").innerHTML=mis?(mis.gerando?"📜 A Guilda prepara uma missão…":`<b>📜 ${esc(mis.titulo)}</b><br>${MON[mis.alvo].n}: ${mis.n}/${mis.qtd}<br><small>Onde: ${esc(mis.regiao)} · ${mis.xp} XP${outros.size?" (+10% por aliado)":""}</small>`):"📜 Fale com a Capitã Vera na Guilda (porta de baixo da vila).";
 const now=performance.now();$("log").innerHTML=regsLog.filter(r=>now-r.ts<10000).map(r=>`<div style="color:${r.c}">${esc(r.t)}</div>`).join("");if(P.pv<=0){g.fillStyle="#400a";g.fillRect(0,0,W,H)}}
let ult=performance.now();function loop(t){const dt=Math.min(.05,(t-ult)/1000);ult=t;if(P&&mundoPronto){atualizar(dt);desenhar()}requestAnimationFrame(loop)}
addEventListener("keydown",e=>{const k=e.key.toLowerCase();keys[k]=1;if(!P||parado)return;if(k==="q")usarQ();else if(k==="f")usarF();else if(k.length===1&&"zxc".includes(k))pocao(k);else if(k==="e")falar();else if(k==="h")esconder();else if(k==="m")mapaGrande=!mapaGrande;if(["arrowup","arrowdown","arrowleft","arrowright"," "].includes(k))e.preventDefault()});
addEventListener("keyup",e=>{keys[e.key.toLowerCase()]=0});addEventListener("blur",()=>{for(const k in keys)keys[k]=0});
addEventListener("pagehide",()=>{try{salvar();salvarMundo();env({t:"saiu",id:EU.id});Rede.sair()}catch(e){}});
