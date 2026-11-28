"use strict";
const $=id=>document.getElementById(id),cv=$("c"),g=cv.getContext("2d"),W=960,H=600,T=32;
const R=(a,b)=>a+Math.floor(Math.random()*(b-a+1)),d=(n,l)=>{let s=0;for(let i=0;i<n;i++)s+=R(1,l);return s},mod=v=>Math.floor((v-10)/2);
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),esc=s=>String(s??"").replace(/[&<>"]/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;"}[c]));
const sorte=a=>a[Math.floor(Math.random()*a.length)];
// ============ REDE (a mesma do RPG: PeerJS em estrela + BroadcastChannel local) ============
/*REDE*/
// ============ DADOS ============
const MW=170,MH=130,VX=85,VY=65,R_INI=30,R_REG=24;
const SLOTS=[[0,-44],[44,0],[0,44],[-44,0],[31,-31],[31,31],[-31,31],[-31,-31]];            // N L S O NL SL SO NO
const CLASSES={
 Guerreiro:{cor:"#c0392b",pv:10,atr:{for:15,des:12,con:14,int:8,sab:10,car:10},arma:"Espada longa 1d8",dado:8,mira:"for",alc:1.7,ca:16,f:{nome:"Golpe Poderoso",txt:"+1 dado de dano, recarga 5s",cd:5}},
 Mago:{cor:"#6c5ce7",pv:6,atr:{for:8,des:14,con:12,int:15,sab:12,car:10},arma:"Raio de Fogo 1d10 (truque)",dado:10,mira:"int",alc:6,ca:12,proj:true,f:{nome:"Bola de Fogo",txt:"3d6 em área, gasta 1 espaço de magia",cd:2,slot:1}},
 Ladino:{cor:"#27ae60",pv:8,atr:{for:10,des:15,con:12,int:12,sab:10,car:13},arma:"Adaga 1d6 + furtivo",dado:6,mira:"des",alc:1.6,ca:14,f:{nome:"Ataque Furtivo",txt:"+3d6 de dano, recarga 6s",cd:6}},
 Clérigo:{cor:"#f1c40f",pv:8,atr:{for:14,des:10,con:13,int:10,sab:15,car:12},arma:"Maça 1d6+FOR",dado:6,mira:"for",alc:1.7,ca:17,f:{nome:"Palavra de Cura",txt:"cura 1d8+SAB (em você), gasta 1 espaço",cd:1,slot:1}}};
const MON={
 goblin:{n:"Goblin",hp:7,ca:15,atq:4,dano:[1,6,2],xp:25,cor:"#6ab04c",v:2.2,ouro:[1,6]},lobo:{n:"Lobo",hp:11,ca:13,atq:4,dano:[2,4,2],xp:30,cor:"#95a5a6",v:3,ouro:[0,2]},
 esqueleto:{n:"Esqueleto",hp:13,ca:13,atq:4,dano:[1,6,2],xp:40,cor:"#ecf0f1",v:2,ouro:[2,8]},orc:{n:"Orc",hp:15,ca:13,atq:5,dano:[1,12,3],xp:60,cor:"#3d8b37",v:2.2,ouro:[4,12]},
 escorpiao:{n:"Escorpião Gigante",hp:20,ca:14,atq:5,dano:[1,8,2],xp:70,cor:"#d35400",v:2.4,ouro:[3,10]},mumia:{n:"Múmia",hp:58,ca:11,atq:5,dano:[2,6,3],xp:200,cor:"#c9b37a",v:1.6,ouro:[10,30],g:1.4},
 lobo_gelo:{n:"Lobo do Gelo",hp:22,ca:13,atq:5,dano:[2,4,2],xp:75,cor:"#aee6ff",v:3,ouro:[2,8]},yeti:{n:"Yeti",hp:51,ca:12,atq:7,dano:[1,6,4],xp:250,cor:"#dfe6e9",v:2,ouro:[10,30],g:1.5},
 lagarto:{n:"Lagarto-Pântano",hp:19,ca:12,atq:4,dano:[1,6,2],xp:60,cor:"#4b7f52",v:2.2,ouro:[2,8]},tronco:{n:"Tronco Vivo",hp:59,ca:12,atq:6,dano:[2,6,4],xp:220,cor:"#6e4b2a",v:1.6,ouro:[8,25],g:1.5},
 aranha:{n:"Aranha Gigante",hp:26,ca:14,atq:5,dano:[1,8,3],xp:90,cor:"#2d1f3d",v:2.6,ouro:[3,12]},ogro:{n:"Ogro",hp:59,ca:11,atq:6,dano:[2,8,4],xp:140,cor:"#b8860b",v:1.7,ouro:[10,30],g:1.5},
 espectro:{n:"Espectro",hp:22,ca:12,atq:6,dano:[2,6,3],xp:150,cor:"#a29bfe",v:2.4,ouro:[5,15]},golem:{n:"Golem de Pedra",hp:93,ca:17,atq:8,dano:[3,8,4],xp:450,cor:"#7f8c8d",v:1.4,ouro:[25,60],g:1.7},
 elemental:{n:"Elemental de Fogo",hp:90,ca:15,atq:7,dano:[3,6,4],xp:400,cor:"#e74c3c",v:2,ouro:[20,50],g:1.6},troll:{n:"Troll",hp:84,ca:15,atq:7,dano:[2,6,4],xp:300,cor:"#16a085",v:2,ouro:[20,50],g:1.5}};
const POOL={vale:["goblin","lobo","esqueleto","orc"],deserto:["escorpiao","mumia","esqueleto"],neve:["lobo_gelo","yeti","orc"],pantano:["lagarto","tronco","goblin"],sombria:["aranha","ogro","lobo"],ruinas:["espectro","golem","esqueleto"],vulcao:["elemental","troll","ogro"]};
const BIOMAS={deserto:"Deserto",neve:"Terras Geladas",pantano:"Pântano",sombria:"Floresta Sombria",ruinas:"Ruínas Antigas",vulcao:"Terras Vulcânicas"};
const NOMES={deserto:["Dunas de Ahmar","Sertão de Cobre","Mar de Areia Rubra"],neve:["Cumes de Vidro","Planície Branca","Geleira de Skald"],pantano:["Brejo das Névoas","Charco Podre","Lamaçal de Morwen"],sombria:["Mata dos Sussurros","Bosque Eterno","Selva de Ébano"],ruinas:["Ruínas de Aurelion","Cidade Esquecida","Templos Partidos"],vulcao:["Cinzal de Karth","Forja do Dragão","Vale de Brasas"]};
const ORDEM_BIOMAS=["deserto","pantano","neve","sombria","ruinas","vulcao","deserto","neve"];
const PAL={vale:["#4a8f3c","#2d5a27","#2f6bb5","#d9c58a","#a98b5a","#8c7f6a","#6b4c3a"],deserto:["#d8b46a","#a98b3c","#3a86b5","#ecd9a0","#b4915a","#8c7f6a","#6b4c3a"],neve:["#e8f1f5","#8fb3c4","#5a8fbf","#f4f9fb","#b9c4cc","#8c7f6a","#6b4c3a"],
 pantano:["#4c6b3a","#2b4a2a","#3d5f4a","#8a8a52","#7a6a45","#8c7f6a","#6b4c3a"],sombria:["#2f5a3a","#14301f","#234a6a","#6b6a4a","#5a4a3a","#8c7f6a","#6b4c3a"],ruinas:["#8a8a7a","#5a6a5a","#3a6a8a","#b0a890","#9a9080","#8c7f6a","#6b4c3a"],vulcao:["#4a3a3a","#2a1f1f","#e2571e","#6a5a52","#7a4a3a","#8c7f6a","#6b4c3a"]};
const XPN=[0,100,250,500,900,1400,2100,3000,4200,5600,99999];
const IT={pocao:{n:"Poção de Cura",pr:25},grande:{n:"Poção de Cura Maior",pr:70},energia:{n:"Poção de Energia (espaços)",pr:40}};
// ============ MUNDO (determinístico pela semente) ============
let seed=1,regs=[],map=[],mons=[],mis=null,feitas=0;
function mulberry(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
const casas=[[VX-7,VY-5,4,3,"Ferreiro"],[VX+4,VY-5,4,3,"Mercador"],[VX-7,VY+3,4,3,"Casa"],[VX+4,VY+3,4,3,"Sua casa"],[VX-2,VY-8,5,3,"Templo"],[VX-2,VY+5,5,3,"Guilda"]];
function gerarMapa(sd){const rr=mulberry(sd),gw=Math.ceil(MW/6)+2,gh=Math.ceil(MH/6)+2,gs=[];for(let i=0;i<gw*gh;i++)gs.push(rr());
 const noise=(x,y)=>{const X=x/6,Y=y/6,x0=Math.floor(X),y0=Math.floor(Y),fx=X-x0,fy=Y-y0,s=t=>t*t*(3-2*t),a=gs[y0*gw+x0],b=gs[y0*gw+x0+1],c=gs[(y0+1)*gw+x0],e=gs[(y0+1)*gw+x0+1];return a+(b-a)*s(fx)+(c-a)*s(fy)+(a-b-c+e)*s(fx)*s(fy)};
 map=[];for(let y=0;y<MH;y++){map.push([]);for(let x=0;x<MW;x++){const n=noise(x,y),dist=Math.hypot(x-VX,y-VY);let t=0;
  if(x<2||y<2||x>=MW-2||y>=MH-2)t=2;else if(n<.28)t=2;else if(n<.33)t=3;else if(n>.62)t=1;if(dist<12)t=dist<9?5:0;map[y].push(t)}}
 const rua=(x0,y0,x1,y1)=>{const n=Math.ceil(Math.hypot(x1-x0,y1-y0));for(let i=0;i<=n;i++){const x=Math.round(x0+(x1-x0)*i/n),y=Math.round(y0+(y1-y0)*i/n);for(let a=-1;a<=1;a++)for(let b=-1;b<=1;b++){const X=x+a,Y=y+b;if(X>1&&Y>1&&X<MW-2&&Y<MH-2&&map[Y][X]!==5&&map[Y][X]!==6)map[Y][X]=4}}};
 SLOTS.forEach(([dx,dy])=>rua(VX,VY,VX+dx,VY+dy));
 casas.forEach(([x,y,w,h])=>{for(let j=0;j<h;j++)for(let i=0;i<w;i++)map[y+j][x+i]=6})}
function acessivel(x,y){if(Math.hypot(x-VX,y-VY)<R_INI)return true;for(const r of regs){const[dx,dy]=SLOTS[r.k];if(Math.hypot(x-(VX+dx),y-(VY+dy))<R_REG)return true}return false}
function regiaoEm(x,y){for(const r of regs){const[dx,dy]=SLOTS[r.k];if(Math.hypot(x-(VX+dx),y-(VY+dy))<R_REG&&Math.hypot(x-VX,y-VY)>=R_INI-4)return r}return null}
const biomaEm=(x,y)=>regiaoEm(x,y)?.bioma||"vale";
const solido=(tx,ty)=>tx<0||ty<0||tx>=MW||ty>=MH||map[ty][tx]===1||map[ty][tx]===2||map[ty][tx]===6||!acessivel(tx,ty);
function novoMon(id,x,y,missao){const m=MON[id];return{id,x,y,hx:x,hy:y,tx:x,ty:y,hp:m.hp,morto:0,cd:0,aggro:0,missao:missao?1:0}}
function pontoLivre(cx,cy,r,rr){for(let i=0;i<400;i++){const a=rr()*6.283,dd=Math.sqrt(rr())*r,x=Math.round(cx+Math.cos(a)*dd),y=Math.round(cy+Math.sin(a)*dd);if(!solido(x,y)&&map[y][x]!==4&&Math.hypot(x-VX,y-VY)>14)return[x,y]}return null}
function povoarInicial(){const rr=mulberry(seed+7);mons=[];let n=0,t=0;while(n<48&&t++<3000){const p=pontoLivre(VX,VY,R_INI-2,rr);if(!p)continue;const dist=Math.hypot(p[0]-VX,p[1]-VY);if(dist<16)continue;const pool=dist<24?POOL.vale.slice(0,2):POOL.vale;mons.push(novoMon(pool[Math.floor(rr()*pool.length)],p[0]*T+16,p[1]*T+16));n++}}
function povoarRegiao(reg){const rr=mulberry(seed+31*(reg.k+1)),[dx,dy]=SLOTS[reg.k],pool=POOL[reg.bioma]||POOL.vale;for(let i=0;i<18;i++){const p=pontoLivre(VX+dx,VY+dy,R_REG-3,rr);if(!p)continue;mons.push(novoMon(pool[Math.floor(rr()*pool.length)],p[0]*T+16,p[1]*T+16))}}
function spawnMissao(id,reg,qtd){const rr=Math.random,k=reg?.k,[dx,dy]=k!=null?SLOTS[k]:[0,-20];let c=0;for(let i=0;i<qtd+2;i++){const p=pontoLivre(VX+dx,VY+dy,R_REG-4,rr);if(!p)continue;mons.push(novoMon(id,p[0]*T+16,p[1]*T+16,true));c++}return c}
