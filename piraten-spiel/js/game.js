// Spielkern: Zustand, Kampf, Gegner, Seeschlacht, Crew
const EL={
  feuer:{n:'Glutfrucht',t:'Du wirst zu Feuer. Gegner brennen nach.',c:['#ff7a1c','#ffd04a','#ff3a14'],m:'#ff8a2a',sk:['Flammenfaust','Lodersprung','Feuerkreis','Sonnensturz'],fx:'burn'},
  frost:{n:'Reiffrucht',t:'Du gebietest über Eis. Gegner erstarren.',c:['#8fe8ff','#ffffff','#4ab4ff'],m:'#7adcff',sk:['Eislanze','Gleitspur','Frostblüte','Gletscherfall'],fx:'ice'},
  donner:{n:'Donnerfrucht',t:'Du bist der Blitz. Treffer springen über.',c:['#ffe94a','#fffbe0','#b48aff'],m:'#ffe94a',sk:['Blitzspeer','Donnerschritt','Gewitterring','Himmelszorn'],fx:'zap'},
  dehn:{n:'Dehnfrucht',t:'Deine Arme und Beine dehnen sich. Große Reichweite.',c:['#ff8f9a','#ffe0c8','#ff5a6e'],m:'#ff7a88',sk:['Dehnfaust','Katapult','Kreiselhieb','Fausthagel'],fx:'stretch'},
  schatten:{n:'Schattenfrucht',t:'Dunkelheit gehorcht dir. Treffer heilen dich.',c:['#6a3ab8','#2a1450','#b07aff'],m:'#a06aff',sk:['Schattenklaue','Nachtschritt','Finsterkreis','Schwarzer Regen'],fx:'drain'},
  beben:{n:'Bebenfrucht',t:'Du lässt die Luft zerspringen. Gegner sind betäubt.',c:['#ffffff','#d8f4e8','#a8d8c8'],m:'#c8fff0',sk:['Bebenfaust','Erdstoß','Weltenriss','Trümmersturz'],fx:'quake'},
  gift:{n:'Giftfrucht',t:'Gift sammelt sich an, bis zu fünfmal stärker.',c:['#9ae03a','#5aa82a','#c86ae0'],m:'#a8f04a',sk:['Giftkugel','Nebelsprung','Seuchenring','Säureregen'],fx:'poison'},
  schwere:{n:'Schwerefrucht',t:'Du beugst die Schwerkraft. Zieht Gegner zusammen.',c:['#5a6aff','#c0a8ff','#2a2a8a'],m:'#8a8aff',sk:['Schwarze Kugel','Sturzflug','Erdenlast','Sternenfall'],fx:'pull'}};
const HIDE=[8,3,2,9,4,10,5];// Inseln, auf denen die übrigen Früchte liegen
const fruitAt=i=>{const k=HIDE.indexOf(i);if(k<0||!S.start)return null;const f=Object.keys(EL).filter(e=>e!==S.start)[k];return S.fr.includes(f)?null:f};
const SK=[{c:16,cd:1.6,t:'Geschoss, das beim Aufprall explodiert'},{c:14,cd:3,t:'Rast durch Gegner hindurch, unverwundbar'},{c:30,cd:7,t:'Druckwelle rund um dich, schleudert hoch'},{c:52,cd:18,t:'Einschläge auf alle Gegner in der Umgebung'}];
const NEW=()=>({v:1,el:null,fr:[],start:null,step:0,cnt:0,lvl:1,xp:0,gold:0,bounty:0,sp:0,sk:[0,0,0,0],iron:0,sense:0,crew:[],act:[],boss:[],camps:[],chests:[],sunk:0,up:[0,0,0],p:null,ship:null,tod:.08,time:0,kills:0,won:0});
let S=NEW();
const G=window.G={mode:'title',actors:[],ships:[],proj:[],chests:[],t:0,yaw:0,pitch:.32,dist:7.5,shake:0,slow:0,fight:0,inp:{x:0,y:0},look:0,cds:[0,0,0,0],fire:0,boost:0,special:0,spawned:{},ctx:null,talk:null,paused:false,sea:20};
const xpNeed=()=>Math.round(60+58*S.lvl+9*S.lvl*S.lvl),has=c=>S.crew.includes(c);
const atk=()=>(13+3.4*S.lvl)*(has('ryn')?1.15:1),maxHp=()=>Math.round((120+24*S.lvl)*(has('bruno')?1.2:1)),shipMax=()=>Math.round((260+150*S.up[0]+14*S.lvl)*(has('hanka')?1.4:1));
const fmt=n=>Math.round(n).toLocaleString('de-DE');

function mk(o,x,z,x2={}){const a={o,ch:new Char(o),x,z,y:ground(x,z),vy:0,vx:0,vz:0,kx:0,kz:0,yaw:rnd(6.3),hp:100,max:100,f:o.f||'pirate',lv:1,t:rnd(9),stun:0,ice:0,burn:0,inv:0,act:null,speed:0,cd:rnd(1,2.5),r:.42*(o.scale||1),...x2};a.max=a.hp;a.hx=x;a.hz=z;G.scene.add(a.ch.g);a.ch.g.position.set(x,a.y,z);G.actors.push(a);return a}
const remove=a=>{a.ch.dispose();a.gone=1};
function foe(k,x,z,lv,e={}){const o=FOES[k],h=(38+21*lv)*o.hp;return mk(o,x,z,{kind:k,lv,hp:h,dmg:(6+2.6*lv)*o.dmg,sp:o.sp,range:o.range,heavy:o.heavy,ai:1,...e})}
const hostile=(a,b)=>a.f!==b.f&&a.f!=='civil'&&b.f!=='civil'&&!b.dead&&!b.npc&&!a.npc;
const pos=(a,h=1)=>V3(a.x,a.y+h*(a.o?.scale||1),a.z),dist=(a,b)=>hyp(a.x-b.x,a.z-b.z);
const near=(a,R,f=()=>1)=>{let b=null,m=R;for(const e of G.actors)if(hostile(a,e)&&f(e)){const d=dist(a,e)-(e.r-.4);if(d<m){m=d;b=e}}return b};
const act=(a,name,dur,hitAt,fn)=>{a.act={name,t:0,dur,hit:hitAt*dur,fn,p:0};return a.act};

function move(a,dx,dz){// mit Hindernissen, Hängen und tiefem Wasser
  let x=a.x+dx,z=a.z+dz;const I=isleAt(x,z);if(I)for(const c of I.circles){const ex=x-c[0],ez=z-c[1],R=c[2]+a.r,d=ex*ex+ez*ez;if(d<R*R&&d>1e-4){const l=Math.sqrt(d);x=c[0]+ex/l*R;z=c[1]+ez/l*R}}
  const ok=(x,z)=>{const h=ground(x,z),l=hyp(x-a.x,z-a.z);if(h<(a.player?-9:-.5))return false;return h-a.y<Math.max(.55,l*1.25)};
  if(ok(x,z)){a.x=x;a.z=z}else if(ok(x,a.z))a.x=x;else if(ok(a.x,z))a.z=z;else a.blocked=1}
function physics(a,dt){a.blocked=0;const k=Math.exp(-6*dt);move(a,(a.vx+a.kx)*dt,(a.vz+a.kz)*dt);a.kx*=k;a.kz*=k;const h=Math.max(ground(a.x,a.z),a.player?-3:-.6);
  a.vy-=24*dt;a.y+=a.vy*dt;if(a.y<=h||(a.vy<=0&&a.y-h<.35&&!a.air)){if(a.air&&a.vy<-7)FX.burst(V3(a.x,h+.1,a.z),7,['#e8d8b8','#fff'],{v:2.5,s:.35,l:.5,a:.6});a.y=h;a.vy=0;a.air=0}else a.air=1}
function turn(a,yaw,dt,k=12){const d=angd(a.yaw,yaw);a.yaw+=d*(1-Math.exp(-k*dt));a.trn=damp(a.trn||0,clamp(-d*1.4,-1,1),8,dt)}
const face=(a,b)=>a.yaw=Math.atan2(b.x-a.x,b.z-a.z);

function hurt(t,dmg,src,o={}){
  if(t.dead||t.npc||t.gone)return false;const P=G.P;if(G.talk&&t===P)return false;
  if(t.inv>0){if(t===P&&!t.dodged){t.dodged=1;num(pos(t,2),'Ausgewichen','#9ff0ff');G.slow=.28;G.cds=G.cds.map(c=>Math.max(0,c-1))}return false}
  if(t===P){if(Math.random()<S.sense*.07){num(pos(t,2),'Vorausgeahnt','#9ff0ff');return false}dmg*=1-S.iron*.09;G.shake=Math.max(G.shake,.35);UI.hurt();navigator.vibrate?.(25)}
  dmg*=rnd(.9,1.1);const crit=src===P&&Math.random()<.12;if(crit)dmg*=1.6;t.hp-=dmg;t.ch.fl=1;t.seen=G.t;if(src)t.foe=src;
  num(pos(t,2+rnd(.3)),Math.max(1,Math.round(dmg)),t===P?'#ff6a5a':src===P?(crit?'#ffd83a':'#fff'):'#c8d0dc',crit||o.big);
  const c=o.c||['#fff','#ffe9a0'];FX.burst(pos(t,1.1),o.big?14:8,c,{v:6,s:.3,l:.35,add:1});FX.ball(pos(t,1.1),o.big?1.3:.7,c[0],.16);
  if(src){const a=Math.atan2(t.x-src.x,t.z-src.z),k=(o.kn??4)/(t.boss?5:t.heavy?2.5:1);t.kx+=sin(a)*k*2;t.kz+=cos(a)*k*2}
  if(o.up&&!t.boss&&!t.heavy){t.vy=o.up;t.air=1}
  if(src===P||t===P){Snd.hit(o.big);if(src===P){G.slow=Math.max(G.slow,o.big?.07:.035);G.shake=Math.max(G.shake,o.big?.3:.12)}}
  if(o.fx==='burn')t.burn=3;if(o.fx==='poison'){t.psn=Math.min(5,(t.psn||0)+1);t.pt=5}if(o.fx==='pull')t.load=2;
  if(o.fx==='drain'&&src===P&&!P.dead){const h=Math.min(dmg*.14,P.max*.05);P.hp=Math.min(P.max,P.hp+h);for(let i=0;i<4;i++){const a=pos(t,1.1),v=pos(P,1.1).sub(a).multiplyScalar(2.2);FX.p(a,v,{c:'#c08aff',s:.3,l:.45,add:1})}}if(o.fx==='ice')t.ice=t.boss?.5:o.big?2.2:1.2;
  if(o.fx==='zap'&&!o.chain){let n=0;for(const e of G.actors)if(n<2&&e!==t&&src&&hostile(src,e)&&dist(e,t)<6){n++;FX.bolt(pos(t),pos(e),'#fff29a',.09);hurt(e,dmg*.45,src,{fx:'zap',chain:1,kn:1,c:EL.donner.c})}}
  if(t.hp<=0)die(t,src);else if(!t.boss&&!(t.heavy&&!o.big)&&!(t===P&&(t.act?.arm||o.light))){t.stun=t===P?.22:o.fx==='quake'?1.2:.38;act(t,'hit',.4,2)}
  return true}
function die(t,src){const P=G.P;t.hp=0;t.dead=1;t.act=null;t.dt=0;
  if(t===P)return playerDown();if(t.crew){t.down=14;return}
  const mine=src===P||src?.crew||src===G.ship;if(mine){S.kills++;gain((14+8*t.lv)*(t.boss?0:t.heavy?2:1));const g=t.boss?0:Math.round(rnd(6,14)*(1+t.lv*.6));if(g){S.gold+=g;coins(t,g)}S.bounty+=t.boss?0:Math.round(12000*(1+t.lv)*(t.heavy?3:1)/1000)*1000;Story.kill(t)}
  if(t.boss)bossDown(t)}
function coins(t,g){Snd.coin();for(let i=0;i<Math.min(9,g/3);i++)FX.p(pos(t,1),V3(rnd(-3,3),rnd(4,7),rnd(-3,3)),{c:'#ffd23a',s:.24,l:.8,g:15});num(pos(t,1.4),'+'+g+' Gold','#ffd23a')}
function gain(x){S.xp+=x;let up=0;while(S.xp>=xpNeed()){S.xp-=xpNeed();S.lvl++;S.sp++;up=1}if(up){const P=G.P;P.max=maxHp();P.hp=P.max;G.ship&&(G.ship.max=shipMax());Snd.up();FX.pillar(pos(P,0),1.6,9,'#ffe27a',1);FX.ring(pos(P,0),6,'#ffe27a',.8);UI.banner('Stufe '+S.lvl,'Ein Fähigkeitspunkt wartet im Menü')}UI.dirty=1}
function playerDown(){G.downT=2.6;UI.banner('Besiegt','Deine Mannschaft bringt dich in Sicherheit');save()}
function respawn(){const P=G.P;S.gold=Math.floor(S.gold*.9);P.dead=0;P.max=maxHp();P.hp=P.max;P.inv=2;P.stun=P.burn=P.ice=0;for(const a of G.actors)if(a.boss){a.hp=a.max;a.x=a.hx;a.z=a.hz;a.awake=0;a.rage=0}G.boss=null;
  if(G.mode==='sea'||!P.land){const I=nearIsle(P.x,P.z)[0];landAt(I)}else{P.x=P.land[0];P.z=P.land[1]}P.y=ground(P.x,P.z);G.ship.hp=Math.max(G.ship.hp,G.ship.max*.5)}

// ——— Spielfigur ———
const M=(sx,sy)=>{const s=sin(G.yaw),c=cos(G.yaw);return[s*sy-c*sx,c*sy+s*sx]};
function player(dt){
  const P=G.P,I=G.inp,free=!G.talk&&!P.dead&&P.stun<=0&&P.ice<=0;let[mx,mz]=free?M(I.x,I.y):[0,0];const m=Math.min(1,hyp(mx,mz));
  P.en=Math.min(100,(P.en??100)+dt*(P.act?3:9));if(has('bruno')&&P.hp>0)P.hp=Math.min(P.max,P.hp+dt*P.max*.008);if(!G.fight)P.hp=P.dead?0:Math.min(P.max,P.hp+dt*P.max*.02);
  for(let i=0;i<4;i++)G.cds[i]=Math.max(0,G.cds[i]-dt);
  const a=P.act,wade=ground(P.x,P.z)<-.1?.6:1,sp=7.6*wade;
  if(a?.dash){P.vx=sin(P.yaw)*a.dash;P.vz=cos(P.yaw)*a.dash}
  else if(a&&a.name!=='hit'){const f=a.p<.5?a.lunge||0:0;P.vx=damp(P.vx,sin(P.yaw)*f,14,dt);P.vz=damp(P.vz,cos(P.yaw)*f,14,dt)}
  else{const k=P.air?4:13;P.vx=damp(P.vx,mx*sp,k,dt);P.vz=damp(P.vz,mz*sp,k,dt);if(m>.08)turn(P,Math.atan2(mx,mz),dt,14);else P.trn=damp(P.trn||0,0,8,dt)}
  P.speed=hyp(P.vx,P.vz)/7.6;if(m>.3&&!P.air&&!a&&Math.random()<dt*11)FX.p(V3(P.x,P.y+.1,P.z),V3(rnd(-.6,.6),rnd(.4,1),rnd(-.6,.6)),{c:wade<1?'#e8fbff':'#e8d8b4',s:.3,l:.45,grow:.7,a:.6});
  if(free&&G.inp.x&&!a)G.yaw-=G.inp.x*dt*.7;
  const gh=ground(P.x,P.z);if(gh>.3&&!P.air)P.safe=[P.x,P.z];
  if(gh<-1.15&&!P.dead&&P.y<0){FX.splash(V3(P.x,0,P.z),1.3);Snd.hiss(.6,.3,1500,300);[P.x,P.z]=P.safe||P.land;P.y=ground(P.x,P.z);P.vx=P.vz=0;P.hp=Math.max(1,P.hp-P.max*.12);UI.toast('Teufelsfrucht-Nutzer können nicht schwimmen!')}
  if(P.buf&&!P.act&&free){const b=P.buf;P.buf=null;if(G.t-b.t<.35)b.f()}
  if(S.el&&S.el!=='dehn'&&P.fist>0){P.fist-=dt;const E=EL[S.el];for(const h of['foreL','foreR']){const v=V3(0,-.3,0);P.ch.b[h].localToWorld(v);FX.p(v,V3(rnd(-.5,.5),rnd(.5,1.5),rnd(-.5,.5)),{c:pick(E.c),s:.26,l:.28,add:1})}}}
const can=f=>{const P=G.P;if(G.mode!=='land'||G.talk||P.dead||P.stun>0||P.ice>0)return false;if(P.act&&P.act.p<.62&&P.act.name!=='hit'){P.buf={f,t:G.t};return false}return true};
function aim(R=7){const P=G.P,[mx,mz]=M(G.inp.x,G.inp.y),w=hyp(mx,mz)>.3?Math.atan2(mx,mz):null;let b=null,s=1e9;for(const e of G.actors)if(hostile(P,e)){const d=dist(P,e);if(d>R+e.r)continue;const q=d+(w===null?Math.abs(angd(P.yaw,Math.atan2(e.x-P.x,e.z-P.z)))*1.2:Math.abs(angd(w,Math.atan2(e.x-P.x,e.z-P.z)))*4);if(q<s){s=q;b=e}}if(b)face(P,b);else if(w!==null)P.yaw=w;return b}
function attack(){if(!can(attack))return;const P=G.P;P.combo=G.t-(P.last||0)<.75?((P.combo||0)+1)%4:0;P.last=G.t;const lg=S.el==='dehn'?1.75:1,t=aim(6*lg),c=P.combo,E=EL[S.el],col=E?E.c:['#fff','#ffe9a0'],d=[.36,.34,.36,.55][c];P.fist=.5;Snd.swing();
  const q=act(P,['punch','punch2','punch','kick'][c],d,.4,()=>{const big=c===3,R=(big?3.3:2.5)*lg;FX.arc(pos(P,big?.9:1.15),P.yaw,R*.95,E?E.m:'#ffffff',c%2?-1:1,c%2?.35:-.3);let n=0;for(const e of G.actors)if(hostile(P,e)&&dist(P,e)<R+e.r&&Math.abs(e.y-P.y)<2.6&&(big||Math.abs(angd(P.yaw,Math.atan2(e.x-P.x,e.z-P.z)))<1.25)){n++;hurt(e,atk()*[1,1.05,1.15,1.9][c],P,{kn:big?9:2.6,big,c:col,fx:big&&E?E.fx:null,up:big?5:0})}if(n)P.en=Math.min(100,P.en+4+n*2)});
  q.lunge=t&&dist(P,t)>1.9*lg*lg+t.r?13:5}
function dodge(){if(!can(dodge))return;const P=G.P;if((P.dcd||0)>G.t)return;P.dcd=G.t+.55;const[mx,mz]=M(G.inp.x,G.inp.y);if(hyp(mx,mz)>.2)P.yaw=Math.atan2(mx,mz);const q=act(P,'roll',.48,2);q.dash=13.5;P.inv=.36;P.dodged=0;Snd.hiss(.18,.12,700,2200,'bandpass');FX.burst(pos(P,.1),8,['#e8d8b4'],{v:3,s:.4,l:.5,a:.5})}
function jump(){const P=G.P;if(!can(jump)||P.air)return;P.vy=9.6;P.air=1;P.y+=.36;P.act=null;Snd.tone(280,.15,'triangle',.1,480)}
function elHit(p,R,dmg,o={}){const P=G.P,E=EL[S.el];let n=0;for(const e of G.actors)if(hostile(P,e)&&hyp(e.x-p.x,e.z-p.z)<R+e.r&&Math.abs(e.y-p.y)<4){n++;hurt(e,dmg,P,{fx:E.fx,c:E.c,big:1,kn:5,...o,...(E.fx==='pull'?{kn:0,up:0}:{})});if(E.fx==='pull'&&!e.boss&&!e.heavy){e.kx+=(p.x-e.x)*5;e.kz+=(p.z-e.z)*5}}return n}
const dome=(p,r,c,dur)=>{const e=FX.mesh(sph(1,16,12),new THREE.MeshBasicMaterial({color:c,transparent:true,depthWrite:false}),dur,(m,t)=>{m.scale.setScalar(r*Math.min(1,t*5)*(t>.7?1-(t-.7)*2:1)+.01);m.material.opacity=.8*(1-t*t)});e.m.position.copy(p)};
function blast(p,R){const E=EL[S.el],k=S.el;Snd.boom();FX.ring(p,R,E.m,.5);if(k==='feuer')FX.boom(p,R*.42);else if(k==='frost'){FX.ball(p,R*.8,E.m);FX.burst(p,22,E.c,{v:R*3,s:.5,l:.7,g:14});for(let i=0;i<7;i++){const a=i*.9,r=R*rnd(.25,.8),e=FX.mesh(cone(.35,2.2,5),new THREE.MeshToonMaterial({color:'#bdf2ff',transparent:true,opacity:.9,gradientMap:gradMap}),1.1,(m,t)=>{m.scale.setScalar(Math.min(1,t*9)*(t>.75?(1-t)*4:1)*rnd(.98,1.02))});e.m.position.set(p.x+sin(a)*r,p.y+.6,p.z+cos(a)*r);e.m.rotation.set(cos(a)*.4,0,-sin(a)*.4)}}
  else if(k==='dehn'){FX.ball(p,R*.45,'#fff0dc',.2);FX.ring(p,R*.65,'#ffffff',.3);FX.burst(p,16,['#e8d8b4','#fff'],{v:R*2.4,s:.6,l:.55,a:.6,grow:.8})}
  else if(k==='schatten'){dome(p,R*.72,'#1a0a30',.6);FX.ring(p,R*.8,'#8a4aff',.6);for(let i=0;i<24;i++){const a=i*.262,r=R*rnd(.3,1);FX.p(p.clone().add(V3(sin(a)*r,0,cos(a)*r)),V3(sin(a)*2,rnd(3,8),cos(a)*2),{c:pick(['#1a0a30','#3a1a68','#6a3ab8']),s:rnd(.5,1.2),l:.8,a:.85})}}
  else if(k==='beben'){G.shake=Math.max(G.shake,.8);for(let i=0;i<3;i++)later(i*.08,()=>FX.ring(p,R*(1+i*.2),'#ffffff',.35));for(let i=0;i<7;i++){const a=i*.9+rnd(.4);FX.bolt(p.clone().add(V3(0,.25,0)),p.clone().add(V3(sin(a)*R*1.1,.25,cos(a)*R*1.1)),'#eafff8',.13,.4)}FX.burst(p,18,['#8a7a68','#6a5c50','#a89880'],{v:R*2,up:6,s:.5,l:1,g:18})}
  else if(k==='gift'){FX.ball(p,R*.6,E.m);for(let i=0;i<30;i++){const a=rnd(6.3),r=R*Math.sqrt(rnd());FX.p(p.clone().add(V3(sin(a)*r,rnd(.2,.8),cos(a)*r)),V3(rnd(-.4,.4),rnd(.3,1.4),rnd(-.4,.4)),{c:pick(E.c),s:rnd(.6,1.5),l:rnd(1,2),a:.55,grow:.5})}}
  else if(k==='schwere'){dome(p,R*.5,'#0c0a30',.75);FX.mesh(geo('fxr',()=>null),FX.bm(E.m),.55,(m,t)=>{m.scale.setScalar(R*1.2*(1-t)+.01);m.material.opacity=.4+t*.6}).m.position.copy(p).add(V3(0,.3,0));for(let i=0;i<30;i++){const a=rnd(6.3),r=R*rnd(.8,1.3),d=V3(sin(a)*r,rnd(0,3),cos(a)*r);FX.p(p.clone().add(d),d.clone().multiplyScalar(-1.9),{c:pick(E.c),s:.35,l:.5,add:1})}}
  else{for(let i=0;i<4;i++){const a=rnd(6.3);FX.bolt(p,p.clone().add(V3(sin(a)*R,rnd(.2,2),cos(a)*R)),E.m,.1)}FX.ball(p,R*.7,'#fff6b0');FX.burst(p,16,E.c,{v:R*3.4,s:.3,l:.35,add:1,g:2})}}
function cast(i){const P=G.P,E=EL[S.el],r=S.sk[i];if(!E||!r||G.cds[i]>0||P.en<SK[i].c){if(G.mode==='land'&&r&&P.en<SK[i].c)UI.toast('Zu wenig Kraft. Normale Treffer laden sie auf.');return}if(!can(()=>cast(i)))return;
  P.en-=SK[i].c;G.cds[i]=SK[i].cd*(1-.08*(r-1));const pw=atk()*(1+.35*(r-1));P.fist=.9;num(pos(P,2.5),E.sk[i]+'!',E.m,1);
  if(i===0&&S.el==='dehn'){aim(15);const R=11+r;P.reach=R;act(P,'cast',.6,.45,()=>{const f=[sin(P.yaw),cos(P.yaw)],hit=new Set();Snd.hiss(.25,.3,900,3500,'bandpass');G.shake=.3;for(const e of G.actors)if(hostile(P,e)){const dx=e.x-P.x,dz=e.z-P.z,l=dx*f[0]+dz*f[1];if(l>-.5&&l<R+e.r&&Math.abs(dx*f[1]-dz*f[0])<1.2+e.r&&!hit.has(e)){hit.add(e);hurt(e,pw*2.4,P,{c:E.c,big:1,kn:10,fx:E.fx})}}const q=V3(P.x+f[0]*R,P.y+1.2,P.z+f[1]*R);blast(q,2.4)}).arm=1}
  else if(i===0){aim(24);const t=near(P,26,e=>Math.abs(angd(P.yaw,Math.atan2(e.x-P.x,e.z-P.z)))<.5);act(P,'cast',.55,.45,()=>{const d=V3(sin(P.yaw),0,cos(P.yaw)),p=pos(P,1.2).addScaledVector(d,.9);if(t){d.copy(pos(t,.9)).sub(p).normalize()}Snd.hiss(.35,.3,2600,500);G.shake=.2;shot({p,v:d.multiplyScalar({donner:48,schwere:19,beben:38}[S.el]||30),f:'pirate',src:P,r:.75+.1*r,life:1.1,el:1,c:E.c,sz:.38+.07*r,hit:q=>{blast(q,2.6+.4*r);elHit(q,2.6+.4*r,pw*2.1)}})}).arm=1}
  if(i===1){aim(9);const q=act(P,'dash',.32,2),hit=new Set();q.dash=30+3*r;q.arm=1;P.inv=.42;P.dodged=1;Snd.hiss(.35,.35,500,3500,'bandpass');const st=pos(P);q.tick=()=>{for(let k=0;k<4;k++)FX.p(pos(P,rnd(.3,1.7)),V3(rnd(-1,1),rnd(1),rnd(-1,1)),{c:pick(E.c),s:rnd(.4,.9),l:.5,add:1});for(const e of G.actors)if(!hit.has(e)&&hostile(P,e)&&dist(P,e)<1.9+e.r){hit.add(e);hurt(e,pw*1.5,P,{fx:E.fx,c:E.c,big:1,kn:4})}};q.end=()=>{if(S.el==='donner')FX.bolt(st,pos(P),E.m,.3,.35);blast(pos(P,.3),1.9)}}
  if(i===2){const q=act(P,'slam',.62,.52,()=>{const R=5+.9*r,p=pos(P,.1);G.shake=.6;blast(p,R);for(let k=0;k<10;k++){const a=k*.628;FX.pillar(V3(P.x+sin(a)*R*.62,P.y,P.z+cos(a)*R*.62),.3,2.4,E.c[2],.4,.3)}elHit(p,R,pw*2.5,{kn:8,up:8})});q.arm=1;P.inv=.5;P.dodged=1}
  if(i===3){const q=act(P,'up',1.05,.45,()=>{const T=G.actors.filter(e=>hostile(P,e)&&dist(P,e)<20),n=6+2*r;Snd.tone(60,1.4,'sawtooth',.14,140);for(let k=0;k<n;k++){const e=T[k%T.length],a=rnd(6.3),d=e?rnd(1.6):rnd(3,10);const x=(e||P).x+sin(a)*d,z=(e||P).z+cos(a)*d;later(k*.14,()=>{const p=V3(x,ground(x,z)+.1,z);if(e&&!e.dead)p.set(e.x+rnd(-.8,.8),e.y+.1,e.z+rnd(-.8,.8));const h=p.clone().add(V3(5,24,3));if(S.el==='dehn'){const f=FX.mesh(sph(1,14,10),new THREE.MeshToonMaterial({color:'#e9b48a',gradientMap:gradMap}),.22,(m,t)=>{m.position.lerpVectors(h,p,t);m.scale.set(1.1,1.4,1.1)});f.m.castShadow=true}if(S.el==='donner')FX.bolt(h,p,E.m,.42,.3);else for(let j=0;j<9;j++)FX.p(h.clone().lerp(p,j/9),V3(0,-6,0),{c:pick(E.c),s:1.3,l:.35+j*.02,add:1});G.shake=.45;blast(p,3);elHit(p,3,pw*1.5,{kn:2})})}});q.arm=1;P.inv=1.1;P.dodged=1}}
const later=(t,f)=>(G.timers??=[]).push({t:G.t+t,f});

// ——— Geschosse ———
function shot(o){if(!o.el||o.ball){o.m=new THREE.Mesh(sph(1,10,8),o.ball?new THREE.MeshToonMaterial({color:'#26262e',gradientMap:gradMap}):FX.bm(o.c[0]));o.m.scale.setScalar(o.sz||.1);if(!o.ball)o.m.scale.z*=4;G.scene.add(o.m)}G.proj.push({t:0,g:0,dmg:0,r:.4,...o})}
function projectiles(dt){for(const q of G.proj){q.t+=dt;q.v.y-=q.g*dt;q.p.addScaledVector(q.v,dt);let end=q.t>q.life;const h=height(q.p.x,q.p.z);
    if(q.m){q.m.position.copy(q.p);q.m.lookAt(q.p.clone().add(q.v))}if(q.el)for(let i=0;i<3;i++)FX.p(q.p.clone().add(V3(rnd(-.25,.25),rnd(-.25,.25),rnd(-.25,.25))),q.v.clone().multiplyScalar(.12),{c:pick(q.c),s:q.sz*rnd(1.6,3),l:.26,add:1});if(q.ball&&Math.random()<.5)FX.p(q.p,V3(0,.4,0),{c:'#d8d0c8',s:.5,l:.5,grow:.8,a:.4});
    if(q.sea){for(const s of G.ships)if(!s.dead&&s.f!==q.f&&(q.f==='pirate'||s.f!==q.f)&&q.p.y<8&&q.p.y>-1){const dx=q.p.x-s.x,dz=q.p.z-s.z,l=dx*sin(s.yaw)+dz*cos(s.yaw),b=dx*cos(s.yaw)-dz*sin(s.yaw);if(Math.abs(l)<9.5&&Math.abs(b)<3.5+q.r){hurtShip(s,q.dmg,q.src,q);end=1;break}}
      if(!end&&G.king&&q.f==='pirate'&&G.king.hit(q.p,q))end=1;
      if(!end&&q.p.y<.1&&h<0){FX.splash(q.p,1);if(hyp(q.p.x-G.cam.position.x,q.p.z-G.cam.position.z)<90)Snd.hiss(.3,.14,1600,400);end=1}}
    else for(const e of G.actors)if(!end&&hostile(q.src||q,e)&&hyp(e.x-q.p.x,e.z-q.p.z)<e.r+q.r&&q.p.y>e.y-.3&&q.p.y<e.y+2.2*(e.o.scale||1)){if(!q.hit){if(hurt(e,q.dmg,q.src,{c:q.c,kn:2,light:1}))end=1}else end=1}
    if(!end&&q.p.y<h)end=1;
    if(end){q.dead=1;q.hit?.(q.p);if(q.m){G.scene.remove(q.m);q.m.material.dispose()}}}
  G.proj=G.proj.filter(q=>!q.dead)}

// ——— Künstliche Intelligenz an Land ———
function strike(a,t,m=1){const h=a.heavy||a.boss;act(a,a.combo=a.combo==='slash'?'slash2':'slash',h?1.05:.82,.46,()=>{FX.arc(pos(a,1.1),a.yaw,2.1*(a.o.scale||1),a.boss?a.o.el:'#ffffff',a.combo==='slash'?1:-1,.3);Snd.hiss(.12,.07,1000,2500,'bandpass');for(const e of G.actors)if(hostile(a,e)&&dist(a,e)<2.1+a.r+e.r&&Math.abs(angd(a.yaw,Math.atan2(e.x-a.x,e.z-a.z)))<1.1)hurt(e,a.dmg*m,a,{kn:h?8:3,big:h})}).lunge=h?5:4;if(t===G.P){num(pos(a,2.25),'!','#ff5a3a',1)}}
function shootAt(a,t,c=['#ffe9a0'],n=1){face(a,t);act(a,'shoot',.95,.45,()=>{face(a,t);for(let i=0;i<n;i++){const y=a.yaw+(i-(n-1)/2)*.17,p=pos(a,1.25).add(V3(sin(y)*.9,0,cos(y)*.9)),d=V3(sin(y),(t.y+1-p.y)/Math.max(3,dist(a,t)),cos(y));shot({p,v:d.multiplyScalar(n>1?16:24),f:a.f,src:a,dmg:a.dmg,r:.3,life:1.6,c,sz:n>1?.22:.09,el:0});FX.ball(p,.4,'#ffd87a',.12)}Snd.hiss(.14,.2,3200,500)});if(t===G.P)num(pos(a,2.25),'!','#ffb03a',1)}
const MOVES={
  combo(a,t){strike(a,t);later(1.05,()=>{if(!a.dead&&!a.act){face(a,t);strike(a,t,1.1);if(a.rage)later(1.05,()=>!a.dead&&!a.act&&(face(a,t),strike(a,t,1.25)))}});a.cd=2.6},
  slam(a,t){const x=t.x,z=t.z,R=4.4,sx=a.x,sz=a.z,q=act(a,'slam',1.15,2);a.fly=q;q.tick=()=>{const u=clamp((q.p-.12)/.4,0,1);a.x=lerp(sx,x,u);a.z=lerp(sz,z,u);const h=ground(a.x,a.z);a.y=h+sin(u*PI)*5.5};FX.warn(V3(x,ground(x,z),z),R,.6,()=>area(a,x,z,R,1.5));a.cd=2.4},
  quake(a,t){act(a,'slam',1.3,.52);for(let i=0;i<4;i++)later(.5+i*.22,()=>{const d=3+i*3.6;for(let k=0;k<3;k++){const y=a.yaw+(k-1)*.55,x=a.x+sin(y)*d,z=a.z+cos(y)*d;FX.warn(V3(x,ground(x,z),z),2.1,.5,()=>area(a,x,z,2.1,1.1))}});a.cd=3.4},
  charge(a,t){face(a,t);act(a,'slash',.75,2);num(pos(a,2.3),'!!','#ff3a2a',1);later(.7,()=>{if(a.dead)return;face(a,t);const q=act(a,'dash',.62,2),h=new Set();q.dash=24;q.tick=()=>{FX.p(pos(a,.6),V3(rnd(-1,1),1,rnd(-1,1)),{c:a.o.el,s:.9,l:.5,add:1});for(const e of G.actors)if(!h.has(e)&&hostile(a,e)&&dist(a,e)<1.5+a.r+e.r){h.add(e);hurt(e,a.dmg*1.3,a,{kn:11,big:1})}}});a.cd=2.8},
  fan(a,t){shootAt(a,t,[a.o.el,'#fff'],a.rage?7:5);a.cd=2.3},
  blink(a,t){FX.burst(pos(a),16,[a.o.el,'#fff'],{v:4,s:.8,l:.6,add:1});const y=t.yaw+PI+rnd(-.5,.5),x=t.x+sin(y)*2.4,z=t.z+cos(y)*2.4;if(ground(x,z)>0){a.x=x;a.z=z;a.y=ground(x,z)}FX.burst(pos(a),16,[a.o.el,'#fff'],{v:4,s:.8,l:.6,add:1});Snd.tone(900,.2,'sine',.12,300);face(a,t);a.act=null;later(.25,()=>!a.dead&&strike(a,t,1.1));a.cd=2.2},
  rain(a,t){act(a,'up',1.3,.4);for(let i=0;i<(a.rage?11:7);i++)later(.3+i*.24,()=>{if(a.dead)return;const x=t.x+t.vx*.3+rnd(-3,3)*(i%3?1:0),z=t.z+t.vz*.3+rnd(-3,3)*(i%3?1:0);FX.warn(V3(x,ground(x,z),z),2.3,.75,()=>{FX.bolt(V3(x+2,ground(x,z)+22,z),V3(x,ground(x,z),z),a.o.el,.4,.3);area(a,x,z,2.3,1.1)})});a.cd=4}};
function area(a,x,z,R,m){if(a.dead)return;const p=V3(x,ground(x,z)+.1,z);FX.boom(p,R*.4,[a.o.el,'#ffffff','#d8c8a8']);FX.ring(p,R*1.15,a.o.el);Snd.boom();if(G.P&&hyp(G.P.x-x,G.P.z-z)<22)G.shake=Math.max(G.shake,.5);for(const e of G.actors)if(hostile(a,e)&&hyp(e.x-x,e.z-z)<R+e.r*.5)hurt(e,a.dmg*m,a,{kn:9,big:1,up:5})}
function brain(a,dt){const P=G.P;a.cd-=dt;let mx=0,mz=0,sp=a.sp||5;
  if(a.npc){if(a.wander){if((a.wt=(a.wt||0)-dt)<0){a.wt=rnd(2,6);a.wy=Math.random()<.55?rnd(6.3):null;if(hyp(a.x-a.hx,a.z-a.hz)>7)a.wy=Math.atan2(a.hx-a.x,a.hz-a.z)}if(dist(a,P)<3.4){turn(a,Math.atan2(P.x-a.x,P.z-a.z),dt,6)}else if(a.wy!==null&&a.wy!==undefined){mx=sin(a.wy);mz=cos(a.wy);sp=1.7}}else if(dist(a,P)<9)turn(a,Math.atan2(P.x-a.x,P.z-a.z),dt,4)}
  else if(a.crew){const i=S.act.indexOf(a.id),t=near(P,15)||near(a,9),dP=dist(a,P);
    if(dP>32){a.x=P.x-sin(P.yaw)*2;a.z=P.z-cos(P.yaw)*2;a.y=ground(a.x,a.z)}
    a.dmg=atk()*.5;const k=a.o.kind,rg=k==='gun'||k==='mage';
    if(k==='heal'&&a.cd<0&&P.hp<P.max*.72&&!P.dead&&dP<16){a.cd=9;act(a,'up',1,.5,()=>{const h=P.max*.2;P.hp=Math.min(P.max,P.hp+h);num(pos(P,2.2),'+'+Math.round(h),'#7aff9a',1);FX.burst(pos(P),18,['#7aff9a','#fff'],{v:2,up:3,s:.4,l:.9,g:-1,add:1})})}
    else if(t&&!a.act){const d=dist(a,t);if(rg?d<15&&d>3:d<2+t.r){turn(a,Math.atan2(t.x-a.x,t.z-a.z),1,20);if(a.cd<0){a.cd=rg?1.7:1.1;rg?shootAt(a,t,k==='mage'?['#8ff0ff','#fff']:['#ffe9a0'],k==='mage'?3:1):strike(a,t,k==='heavy'?1.5:1)}}else{const s=rg&&d<=3?-1:1;mx=(t.x-a.x)/d*s;mz=(t.z-a.z)/d*s;sp=7}}
    else if(!a.act){const y=P.yaw+PI+(i-.5)*1.1,tx=P.x+sin(y)*2.7,tz=P.z+cos(y)*2.7,d=hyp(tx-a.x,tz-a.z);if(d>1.1){mx=(tx-a.x)/d;mz=(tz-a.z)/d;sp=clamp(d*2.1,1.5,9.5)}}}
  else{const R=a.boss?17:a.foe&&G.t-(a.seen||-99)<8?30:15;let t=a.t2;if((a.rt=(a.rt||0)-dt)<0||!t||t.dead){a.rt=.4;t=a.t2=near(a,R)}
    if(a.boss&&t&&!a.awake&&dist(a,P)<17&&!P.dead){a.awake=1;Story.boss(a);return}
    if(t&&dist(a,{x:a.hx,z:a.hz})<(a.boss?34:46)){const d=dist(a,t)-t.r+.4,ty=Math.atan2(t.x-a.x,t.z-a.z);if(t===P||t.crew)G.fight=2.5;
      if(a.boss){if(!a.rage&&a.hp<a.max*.5){a.rage=1;a.sp*=1.15;a.dmg*=1.12;FX.pillar(pos(a,0),3,14,a.o.el,1.2);FX.ring(pos(a,0),14,a.o.el,.9);G.shake=.8;Snd.boom();UI.banner(a.o.n.split(' ').pop()+' tobt!','');act(a,'up',1.1,2);a.cd=1.2;for(let i=0;i<2;i++){const y=i*PI+a.yaw;foe('marine',a.x+sin(y)*5,a.z+cos(y)*5,Math.max(1,a.lv-1),{f:a.f,add:1})}}
        if(!a.act){turn(a,ty,dt,7);if(a.cd<0){let L=a.o.moves.filter(m=>m!==a.lm&&(d<4.5||m!=='combo')&&(d>4||m!=='charge'));a.lm=pick(L);MOVES[a.lm](a,t);if(a.rage)a.cd*=.78}else if(d>2.6+a.r){mx=sin(ty);mz=cos(ty)}}}
      else if(!a.act){turn(a,ty,dt,9);const busy=t===P&&G.actors.filter(e=>e!==a&&e.act&&e.act.t<.6&&e.t2===P&&e.ai).length>1;
        if(a.range){if(d<a.range&&d>4&&a.cd<0&&!busy){a.cd=rnd(2,3.4);shootAt(a,t)}else if(d>a.range*.8){mx=sin(ty);mz=cos(ty)}else if(d<5){mx=-sin(ty);mz=-cos(ty);sp*=.6}}
        else if(d<1.9+a.r){if(a.cd<0&&!busy){a.cd=rnd(1.3,2.6);strike(a,t)}else{const s=a.t%4>2?1:-1;mx=cos(ty)*s;mz=-sin(ty)*s;sp*=.28}}else{const s=sin(a.t*.7+a.hx)*.35;mx=sin(ty+s);mz=cos(ty+s)}}}
    else{const d=hyp(a.hx-a.x,a.hz-a.z);if(d>2.5){mx=(a.hx-a.x)/d;mz=(a.hz-a.z)/d;sp*=.55}else if(a.boss&&a.awake&&P.dead)a.awake=0;if(!t)a.hp=Math.min(a.max,a.hp+a.max*.04*dt)}}
  const q=a.act;if(q?.dash){a.vx=sin(a.yaw)*q.dash;a.vz=cos(a.yaw)*q.dash}else if(q){const f=q.p<.55&&q.p>.25?q.lunge||0:0;a.vx=sin(a.yaw)*f;a.vz=cos(a.yaw)*f}
  else{const slow=a.ice>0?0:a.load>0?.4:a.pt>0?.75:1;a.vx=damp(a.vx,mx*sp*slow,9,dt);a.vz=damp(a.vz,mz*sp*slow,9,dt);if(hyp(mx,mz)>.1&&!(a.t2&&!a.crew&&!a.npc))turn(a,Math.atan2(mx,mz),dt,10);if(a.blocked&&mx){a.vx+=cos(a.t)*3;a.vz+=sin(a.t)*3}}}
function actors(dt){const P=G.P;
  for(const a of G.actors){a.t+=dt;const d=a===P?0:dist(a,P);a.ch.g.visible=d<115&&!(a===P&&G.mode==='sea');if(d>80&&!a.crew)continue;
    a.stun-=dt;a.inv-=dt;a.ice-=dt;if(a.load>0)a.load-=dt;if(a.pt>0&&!a.dead){a.pt-=dt;if((a.qt=(a.qt||0)-dt)<0){a.qt=.6;const d=atk()*.075*a.psn;a.hp-=d;num(pos(a,1.9),Math.max(1,Math.round(d)),'#a8f04a');if(a.hp<=0)die(a,P)}if(Math.random()<.35)FX.p(pos(a,rnd(.4,1.7)),V3(rnd(-.3,.3),1.2,0),{c:pick(EL.gift.c),s:.4,l:.7,a:.7});if(a.pt<=0)a.psn=0}if(a.burn>0){a.burn-=dt;if((a.bt=(a.bt||0)-dt)<0&&!a.dead){a.bt=.5;a.hp-=atk()*.16;num(pos(a,1.9),Math.round(atk()*.16),'#ff9a3a');if(a.hp<=0)die(a,P)}if(Math.random()<.5)FX.p(pos(a,rnd(.4,1.7)),V3(0,2,0),{c:pick(EL.feuer.c),s:.5,l:.4,add:1})}
    if(a.dead){a.dt+=dt;if(a.crew){a.down-=dt;if(a.down<0){a.dead=0;a.hp=a.max}}else if(a!==P&&a.dt>3.4&&!a.boss){FX.burst(pos(a,.3),12,['#fff','#d8d8e0'],{v:2,s:.8,l:.7,g:-1,a:.6});remove(a);continue}a.vx=a.vz=0;physics(a,dt)}
    else{const q=a.act;if(q&&a.ice<=0){q.t+=dt*(a.boss&&a.rage?1.12:1);q.p=q.t/q.dur;if(q.t>=q.hit&&!q.done){q.done=1;q.fn?.()}q.tick?.();if(q.t>=q.dur&&a.act===q){q.end?.();a.act=null}}
      if(G.mode==='land'||a.npc){if(a===P)player(dt);else if(a.stun<=0&&a.ice<=0&&!G.talk)brain(a,dt);else if(a.act?.name==='hit'||a.ice>0||G.talk){a.vx=damp(a.vx,0,8,dt);a.vz=damp(a.vz,0,8,dt)}
        if(!(a.act&&a.fly===a.act))physics(a,dt);if(a!==P)a.speed=hyp(a.vx,a.vz)/7}}
    // Abstand halten
    if(!a.dead&&!a.npc&&a!==P)for(const b of G.actors)if(b!==a&&!b.dead&&Math.abs(b.x-a.x)<2){const dx=a.x-b.x,dz=a.z-b.z,l=hyp(dx,dz),m=(a.r+b.r)*.95;if(l<m&&l>.001)move(a,dx/l*(m-l)*.5,dz/l*(m-l)*.5)}
    const g=a.ch.g;g.position.set(a.x,a.y,a.z);g.rotation.y=a.yaw;if(g.visible&&a!==P){const c=G.cam,v=c.matrixWorld.elements,dx=a.x-c.position.x,dz=a.z-c.position.z,q=hyp(dx,dz);if(q>9&&-(dx*v[8]+dz*v[10])<q*.2)g.visible=false;a.ch.ol.visible=q<19;a.ch.mesh.castShadow=q<26}if(g.visible)a.ch.pose(a.ice>0?0:dt,{speed:a.speed,air:a.air&&(a.vy>1||a.y-ground(a.x,a.z)>.5),vy:a.vy,act:a.act,dead:a.dead,fight:!a.npc&&(a===P||a.crew?G.fight>0:!!a.t2),turn:a.trn,ice:a.ice>0,burn:a.burn>0});if(a===P)stretch(P)}
  G.actors=G.actors.filter(a=>!a.gone)}

// ——— Meer ———
function mkShip(k,x,z,e={}){const m=new ShipModel(k),s={m,x,z,y:0,yaw:rnd(6.3),sp:0,roll:0,hp:100,max:100,f:k,cd:rnd(2,4),lv:1,...e};s.max=s.hp;G.scene.add(m.g);G.ships.push(s);return s}
function shipBody(s,dt){const f=[sin(s.yaw),cos(s.yaw)],nx=s.x+f[0]*s.sp*dt,nz=s.z+f[1]*s.sp*dt,ok=(x,z)=>height(x+f[0]*7,z+f[1]*7)<-1.7&&height(x-f[0]*6,z-f[1]*6)<-1.4;
  if(ok(nx,nz)&&Math.abs(nx)<WORLD/2-15&&Math.abs(nz)<WORLD/2-15){s.x=nx;s.z=nz}else{s.sp*=Math.exp(-6*dt);const I=nearIsle(s.x,s.z)[0],a=Math.atan2(s.x-I.x,s.z-I.z);if(height(s.x+f[0]*7,s.z+f[1]*7)>-1.7||height(s.x-f[0]*6,s.z-f[1]*6)>-1.4){s.x+=sin(a)*3*dt;s.z+=cos(a)*3*dt}s.x=clamp(s.x,-WORLD/2+15,WORLD/2-15);s.z=clamp(s.z,-WORLD/2+15,WORLD/2-15)}
  const T=G.t,F=waveH(s.x+f[0]*6.5,s.z+f[1]*6.5,T),B=waveH(s.x-f[0]*6.5,s.z-f[1]*6.5,T),L=waveH(s.x+f[1]*3,s.z-f[0]*3,T),R=waveH(s.x-f[1]*3,s.z+f[0]*3,T);
  s.y=damp(s.y,(F+B+L+R)/4+.1-(s.dead?s.dt*1.6:0),6,dt);const g=s.m.g;g.position.set(s.x,s.y,s.z);g.rotation.y=s.yaw;g.rotation.x=damp(g.rotation.x,Math.atan2(B-F,13)*1.2-s.sp*.0016-(s.dead?s.dt*.12:0),5,dt);s.roll=damp(s.roll,(s.trn||0)*.13,2.5,dt);g.rotation.z=damp(g.rotation.z,Math.atan2(L-R,6)*.75+s.roll+(s.dead?s.dt*.1:0),5,dt);
  if(s.sp>4&&hyp(s.x-G.cam.position.x,s.z-G.cam.position.z)<130){for(const q of[-1,1])if(Math.random()<s.sp/26)FX.p(V3(s.x+f[0]*7.6+f[1]*q*1.5,s.y+.4,s.z+f[1]*7.6-f[0]*q*1.5),V3(f[1]*q*4+f[0]*s.sp*.5,rnd(1.6,3.6),-f[0]*q*4+f[1]*s.sp*.5),{c:pick(['#fff','#d8f6ff']),s:rnd(.5,1.1),l:.8,g:8,a:.85});if(Math.random()<s.sp/18)FX.p(V3(s.x-f[0]*8.6+rnd(-1.8,1.8),.25,s.z-f[1]*8.6+rnd(-1.8,1.8)),V3(0,0,0),{c:'#eafcff',s:1.5,l:2.4,grow:1.2,a:.34})}}
function salvo(s,side,t){const n=s===G.ship?3+S.up[1]:3+(s.lv>6?1:0),fx=sin(s.yaw),fz=cos(s.yaw),px=fz*side,pz=-fx*side,v=46;let ang=0,T=1.1;if(t){const d=hyp(t.x-s.x,t.z-s.z);T=d/v;const ax=t.x+sin(t.yaw||0)*(t.sp||0)*T-s.x,az=t.z+cos(t.yaw||0)*(t.sp||0)*T-s.z;ang=clamp(angd(Math.atan2(px,pz),Math.atan2(ax,az)),-.75,.75)}
  const y0=Math.atan2(px,pz)+ang,sp=s===G.ship?.025:.06;for(let i=0;i<n;i++)later(i*.08,()=>{if(s.dead)return;const o=(i-(n-1)/2)*2.3,p=V3(s.x+fx*o+px*3.8,s.y+1.9,s.z+fz*o+pz*3.8),a=y0+rnd(-sp,sp),el=s===G.ship&&0;shot({p,v:V3(sin(a)*v,clamp(T,.4,2.4)*4.9-.9/Math.max(.4,T),cos(a)*v),g:9.8,f:s.f,src:s,sea:1,ball:1,sz:.32,r:.5,life:5,dmg:s.dmg});FX.boom(p,.55);if(hyp(s.x-G.ship.x,s.z-G.ship.z)<130){Snd.boom()}});if(s===G.ship)G.shake=.4}
function hurtShip(s,d,src,q){if(s.dead||s.inv>0)return;d*=rnd(.9,1.1);if(s===G.ship){G.shake=.8;UI.hurt();G.sea2=G.t}s.hp-=d;s.seen=G.t;s.foe=src;FX.boom(q.p?q.p.clone():V3(s.x,3,s.z),1.1);FX.burst(q.p||V3(s.x,3,s.z),12,['#8a5232','#5a3420','#c98f58'],{v:8,up:5,s:.5,l:1.1,g:14});num(V3(s.x+rnd(-2,2),8,s.z),Math.round(d),s===G.ship?'#ff6a5a':'#fff',1);Snd.boom();
  if(s.hp<=0){s.hp=0;s.dead=1;s.dt=0;for(let i=0;i<7;i++)later(i*.22,()=>FX.boom(V3(s.x+rnd(-3,3),rnd(1,6),s.z+rnd(-7,7)),rnd(1,2)));
    if(s===G.ship){G.downT=3.2;UI.banner('Schiffbruch','Die Trümmer treiben an Land')}
    else if(src===G.ship){const g=Math.round(70+42*s.lv);S.gold+=g;S.sunk++;S.bounty+=250000*(1+s.lv);gain(55+26*s.lv);UI.toast(`${s.f==='marine'?'Marineschiff':'Jägerschiff'} versenkt: +${g} Gold`);Snd.coin();Story.kill({ship:1})}}}
const foeShip=(R=95)=>{const p=G.ship;let b=null,m=R;for(const s of G.ships)if(s!==p&&!s.dead){const d=hyp(s.x-p.x,s.z-p.z);if(d<m){m=d;b=s}}if(G.king&&!G.king.dead){const d=hyp(G.king.x-p.x,G.king.z-p.z);if(d<m){m=d;b=G.king}}return b};
function sailor(dt){const s=G.ship,I=G.inp,busy=G.talk||s.dead;let[mx,mz]=busy?[0,0]:M(I.x,I.y);const m=Math.min(1,hyp(mx,mz));G.boost=Math.max(0,G.boost-dt);G.bcd=Math.max(0,(G.bcd||0)-dt);G.fire=Math.max(0,G.fire-dt);G.special=Math.max(0,G.special-dt);s.inv=(s.inv||0)-dt;
  const top=(15.5+2.6*S.up[2])*(has('mira')?1.25:1)*(G.boost>0?1.9:1);let trn=0;if(m>.12){const d=angd(s.yaw,Math.atan2(mx,mz));trn=clamp(d*1.6,-1,1);s.yaw+=trn*dt*(.55+.4*clamp(s.sp/10,0,1));s.sp=damp(s.sp,top*m*(1-.35*Math.abs(trn)),G.boost>0?2.6:.75,dt)}else s.sp=damp(s.sp,0,.42,dt);s.trn=damp(s.trn||0,trn,3,dt);
  shipBody(s,dt);const P=G.P;P.x=s.x;P.z=s.z;if(G.t-(G.sea2||-9)>12&&!s.dead)s.hp=Math.min(s.max,s.hp+s.max*.012*dt);
  if(!G.look&&G.t-(G.lookT||0)>1.6&&m>.1)G.yaw+=angd(G.yaw,s.yaw)*(1-Math.exp(-.9*dt));
  if(S.step<5||S.boss.length<5){const E=ISL[7],d=hyp(s.x-E.x,s.z-E.z);if(d<E.r*2.1){const a=Math.atan2(s.x-E.x,s.z-E.z);s.x+=sin(a)*(E.r*2.1-d)*dt*3;s.z+=cos(a)*(E.r*2.1-d)*dt*3;s.sp*=.96;if(G.t>(G.wt||0)){G.wt=G.t+7;UI.toast(`Ein ewiger Sturm hält dich fern. Dir fehlen ${5-S.boss.length} Kartenstücke.`)}}}
  // Begegnungen auf hoher See
  G.enc=(G.enc??18)-dt;if(G.enc<0&&!G.talk){G.enc=rnd(20,36);const n=G.ships.filter(q=>q!==s&&!q.dead).length;if(n<3)for(let k=0;k<20;k++){const a=s.yaw+rnd(-1.4,1.4),x=s.x+sin(a)*170,z=s.z+cos(a)*170;if(Math.abs(x)<WORLD/2-40&&Math.abs(z)<WORLD/2-40&&nearIsle(x,z)[1]>75){const lv=Math.max(1,Math.min(S.lvl+1,nearIsle(x,z)[0].lv+1)),f=Math.random()<.6?'marine':'hunter';mkShip(f,x,z,{lv,hp:85+42*lv,dmg:7+2.6*lv});UI.toast(f==='marine'?'Marineschiff in Sicht!':'Piratenjäger am Horizont!');break}}
    if(!G.king&&S.lvl>=4&&Math.random()<.3&&nearIsle(s.x,s.z)[1]>90)King()}}
function pilot(s,dt){// gegnerisches Schiff
  if(s.dead){s.dt+=dt;s.sp*=.98;shipBody(s,dt);if(s.dt>6){G.scene.remove(s.m.g);s.gone=1}return}const p=G.ship;let t=null,m=125;for(const q of G.ships)if(q!==s&&!q.dead&&q.f!==s.f){let d=hyp(q.x-s.x,q.z-s.z);if(q===p)d*=G.mode==='sea'?.8:9;if(d<m){m=d;t=q}}
  let want=s.yaw+sin(G.t*.2+s.lv)*.3,sp=7;if(t){const a=Math.atan2(t.x-s.x,t.z-s.z),d=hyp(t.x-s.x,t.z-s.z);want=d>58?a:a+(angd(s.yaw,a)>0?-1:1)*(d<26?2.1:1.35);sp=d>58?15:11;s.cd-=dt;const side=angd(s.yaw,a);if(t===p)G.fight=3;if(s.cd<0&&d<72&&Math.abs(Math.abs(side)-PI/2)<.62){s.cd=rnd(3,4.6);salvo(s,side>0?1:-1,t)}}
  for(const k of[14,30]){if(height(s.x+sin(s.yaw)*k,s.z+cos(s.yaw)*k)>-5){const I=nearIsle(s.x,s.z)[0];want=Math.atan2(s.x-I.x,s.z-I.z);sp=6;break}}
  const d=clamp(angd(s.yaw,want)*1.4,-1,1);s.trn=damp(s.trn||0,d,2,dt);s.yaw+=d*dt*.62;s.sp=damp(s.sp,sp,.7,dt);shipBody(s,dt);if(hyp(s.x-p.x,s.z-p.z)>330){G.scene.remove(s.m.g);s.gone=1}}
function King(){const q=serpent(),s=G.ship,a=s.yaw+rnd(-.6,.6),lv=S.lvl,k=G.king={x:s.x+sin(a)*60,z:s.z+cos(a)*60,yaw:0,sp:0,hp:260+110*lv,max:260+110*lv,t:0,st:'swim',cd:4,king:1,trail:[]};G.scene.add(q.g);UI.banner('Seekönig!','Ein Ungeheuer steigt aus der Tiefe');Snd.tone(70,1.8,'sawtooth',.25,40);
  k.hit=(p,o)=>{if(k.dead||!q.segs.some(m=>m.position.y>-1.5&&m.position.distanceTo(p)<3.2))return false;const d=o.dmg*rnd(.9,1.1);k.hp-=d;num(p.clone().add(V3(0,3,0)),Math.round(d),'#fff',1);FX.boom(p.clone(),1);Snd.boom();if(k.hp<=0){k.dead=1;k.t=0;const g=400+90*lv;S.gold+=g;S.bounty+=2e6;gain(180+60*lv);UI.banner('Seekönig besiegt','+'+fmt(g)+' Gold')}return true};
  k.update=dt=>{k.t+=dt;const p=G.ship,d=hyp(p.x-k.x,p.z-k.z),a=Math.atan2(p.x-k.x,p.z-k.z);if(k.dead){k.sink=(k.sink||0)+dt*4;if(k.t>5){G.scene.remove(q.g);G.king=null;return}}else if(G.mode!=='sea'||d>220){G.scene.remove(q.g);G.king=null;return}
    G.fight=3;k.cd-=dt;if(!k.dead){if(k.st==='swim'){const w=d>34?a:a+1.45;k.yaw+=clamp(angd(k.yaw,w)*2,-1,1)*dt*1.1;k.sp=damp(k.sp,d>34?19:13,1,dt);if(k.cd<0&&d<46){k.st='rear';k.t=0;k.cd=6;const x=p.x+sin(p.yaw)*p.sp*1.2,z=p.z+cos(p.yaw)*p.sp*1.2;k.tx=x;k.tz=z;FX.warn(V3(x,.6,z),9,1.7,()=>{if(k.dead)return;FX.splash(V3(x,0,z),3.5);Snd.boom();G.shake=.8;if(hyp(p.x-x,p.z-z)<10.5)hurtShip(p,18+7.5*lv,k,{p:V3(p.x,3,p.z)})})}}
      else{k.sp*=.94;k.yaw+=angd(k.yaw,Math.atan2(k.tx-k.x,k.tz-k.z))*dt*3;if(k.t>1.45)k.sp=34;if(k.t>2.1){k.st='swim';k.t=0}}}
    k.x+=sin(k.yaw)*k.sp*dt;k.z+=cos(k.yaw)*k.sp*dt;k.trail.unshift([k.x,k.z,k.yaw]);k.trail.length=Math.min(k.trail.length,400);const rr=k.st==='rear'?sin(clamp(k.t/2.1,0,1)*PI):0;let acc=0,ti=0;q.segs.forEach((m,i)=>{const want=i*2.9;while(ti<k.trail.length-1&&acc<want){acc+=hyp(k.trail[ti][0]-k.trail[ti+1][0],k.trail[ti][1]-k.trail[ti+1][1]);ti++}const w=k.trail[Math.min(ti,k.trail.length-1)],back=Math.max(0,want-acc),up=i<4?rr*(10-i*2.8):0;m.position.set(w[0]-sin(w[2])*back,(i?sin(G.t*2.2-i*.85)*1.7-.5:1.3+sin(G.t*2)*.5)+up-(k.sink||0),w[1]-cos(w[2])*back);m.rotation.set(i?-cos(G.t*2.2-i*.85)*.45-rr*(i<4?.9:0):rr*.35,w[2],0,'YXZ');if(Math.abs(m.position.y)<1.5&&Math.random()<.25)FX.p(V3(m.position.x+rnd(-2,2),.3,m.position.z+rnd(-2,2)),V3(0,1.5,0),{c:'#eafcff',s:1.1,l:1,g:3,a:.7})})}}
function fireGuns(){const s=G.ship;if(G.mode!=='sea'||G.fire>0||s.dead||G.talk)return;G.fire=2.3*(has('toko')?.7:1);s.dmg=(13+2.2*S.lvl)*(1+.18*S.up[1]);const t=foeShip();let side=1;if(t)side=angd(s.yaw,Math.atan2(t.x-s.x,t.z-s.z))>0?1:-1;salvo(s,side,t);if(!t)salvo(s,-1,null)}
function shipSpecial(){const s=G.ship,E=EL[S.el];if(G.mode!=='sea'||G.special>0||s.dead||G.talk)return;const t=foeShip(130);if(!t)return UI.toast('Kein Ziel in Reichweite');G.special=11;const r=S.sk[0],p=V3(s.x+sin(s.yaw)*4,s.y+7,s.z+cos(s.yaw)*4),T=hyp(t.x-s.x,t.z-s.z)/55,d=V3(t.x+sin(t.yaw)*t.sp*T,2,t.z+cos(t.yaw)*t.sp*T).sub(p).normalize().multiplyScalar(55);num(p,E.sk[0]+'!',E.m,1);Snd.hiss(.6,.4,3000,300);shot({p,v:d,f:'pirate',src:s,sea:1,el:1,c:E.c,sz:1.6,r:2,life:3,dmg:(13+2.2*S.lvl)*(4.2+r*.6),hit:q=>blast(q.clone(),6)})}
const boost=()=>{if(G.mode==='sea'&&!(G.bcd>0)&&!G.talk){G.boost=2.6;G.bcd=9;Snd.hiss(1,.3,600,2600,'bandpass');UI.toast('Rückenwind!')}};

// ——— An Bord und an Land ———
function landSpot(){const s=G.ship;for(let r=6;r<30;r+=1.5)for(let i=0;i<28;i++){const a=s.yaw+i*PI/14,x=s.x+sin(a)*r,z=s.z+cos(a)*r;if(ground(x,z)>.75)return[x,z]}return null}
function landAt(I){const a=I.dock?I.dock.a:.6;let d=I.r*1.45,x,z;do{d-=1;x=I.x+sin(a)*d;z=I.z+cos(a)*d}while(islandH(I,x,z)<1);const P=G.P;[P.x,P.z]=I.dock?[I.dock.px,I.dock.pz]:[x,z];P.land=[P.x,P.z];moor(I);G.mode='land';disembark()}
function moor(I){const s=G.ship;let x,z,yaw;if(I.dock){({x,z}=I.dock);yaw=I.dock.a}else{let d=I.r*.9;do{d+=1;x=I.x+sin(.6)*d;z=I.z+cos(.6)*d}while(islandH(I,x,z)>-3.4);yaw=.6+PI/2}Object.assign(s,{x,z,yaw,sp:0,dead:0,dt:0});s.m.g.rotation.set(0,yaw,0)}
function disembark(){const P=G.P,s=G.ship;s.sp=0;P.y=ground(P.x,P.z);P.yaw=s.yaw;G.dist=7.5;G.pitch=.3;P.ch.g.removeFromParent();G.scene.add(P.ch.g);P.ch.g.scale.setScalar(1);crewSpawn();spawnIsle(isleAt(P.x,P.z,2)||nearIsle(P.x,P.z)[0]);UI.mode();UI.banner((isleAt(P.x,P.z,2)||{}).n||'','');save()}
function goAshore(){const q=landSpot();if(!q)return;const P=G.P;[P.x,P.z]=q;P.land=q;P.safe=q;G.mode='land';disembark();P.y+=4;P.air=1;P.vy=2}
function goAboard(){G.mode='sea';G.dist=27;G.pitch=.3;G.yaw=G.ship.yaw;G.enc=Math.max(G.enc||0,9);G.ship.inv=3;if(S.step===3)S.step=4;for(const a of G.actors)if(a.crew)remove(a);UI.mode();deck();if(!S.sailed){S.sailed=1;UI.toast('Lenke dorthin, wo der Stick hinzeigt. Folge der goldenen Markierung.')}save()}
function deck(){// Mannschaft sichtbar an Deck
  for(const c of G.deck||[])c.dispose();G.deck=[];const at=[[1.2,1.36,-3.4],[-1.4,1.36,.4],[1.6,1.36,3],[-1.1,1.36,5],[-1.5,3.36,-7],[1.4,3.36,-7]];
  const put=(o,p,y,st)=>{const c=new Char(o);c.g.position.set(...p);c.g.rotation.y=y;c.st=st;G.ship.m.g.add(c.g);c.g.visible=G.mode==='sea';c.ol.visible=false;G.deck.push(c)};put(HERO,[0,3.36,-5.7],0,{steer:.01});S.crew.forEach((id,i)=>put(CREW[id],at[i],rnd(-1,1),{}))}
function crewSpawn(){for(const a of G.actors)if(a.crew)remove(a);S.act.forEach((id,i)=>{const P=G.P,a=mk(CREW[id],P.x-sin(P.yaw)*1.5+i,P.z-cos(P.yaw)*1.5,{crew:1,id,hp:maxHp()*.8});a.cd=1})}
function spawnIsle(I){if(!I||G.spawned[I.id])return;G.spawned[I.id]=1;const lv=I.lv,A=(k,f,a,r,e)=>foe(k,f.x+sin(a)*f.r*r,f.z+cos(a)*f.r*r,lv,{home:I.id,...e});
  if(I.f){const f=I.f,g=f.gate,done=S.boss.includes(BOSS.findIndex(b=>b.isl===I.id));const n=done?3:4+Math.min(4,lv/3|0);for(let i=0;i<n;i++)A('marine',f,g+(i-n/2)*.5,.5);A('rifle',f,g+1.6,.45);A('rifle',f,g-1.6,.45);if(lv>3)A('brute',f,g+.1,.25);if(lv>8)A('rifle',f,g+2.2,.5),A('brute',f,g+1.2,.3);A('marine',f,g+.15,1.08);A('marine',f,g-.15,1.08);
    const b=BOSS.find(b=>b.isl===I.id);if(!done){const hp=(38+19*lv)*b.hp*1.4;mk(b,f.x-sin(g)*f.r*.12,f.z-cos(g)*f.r*.12,{boss:1,bi:b.id,hp,lv,dmg:(7+2.5*lv)*b.dmg,sp:b.sp,ai:1,yaw:g,home:I.id})}}
  if(I.c&&!S.camps.includes(I.id)){for(let i=0;i<3+Math.min(3,lv/3|0);i++)A('hunter',I.c,i*1.3,.5,{camp:I.id});A('bounty',I.c,2.8,.55,{camp:I.id});if(lv>3)A('bounty',I.c,5,.55,{camp:I.id})}
  if(I.r>50&&I.t!=='star'){// Streifen, die sich gegenseitig bekämpfen
    const R=I.r*.62,a=I.id*1.7+2.2;for(let i=0;i<2;i++){const x=I.x+sin(a)*R+i*2,z=I.z+cos(a)*R;if(height(x,z)>1&&I.id)foe('marine',x,z,lv,{home:I.id}),foe('hunter',x+5,z+3,lv,{home:I.id})}}
  if(I.v){const v=I.v,L=TALK[I.id]||[],lo=[['bob','#6a4a30','#e8a03a','#6a5a3a'],['long','#2a2220','#c85a7a','#e8dcc4'],['curly','#c86a30','#5a9a6a','#4a4a5a']];L.forEach((t,i)=>{const q=lo[i%3],a=v.a+[.3,2.2,-1.9][i%3];mk({hair:q[0],hc:q[1],skin:pick(['#e8b890','#c98f64','#8f5e3e']),top:q[2],legs:q[3],boot:'#5a3a28',sash:'#f4ead8',eye:'#3a2a1a',fem:i%3===1?1:0,scale:i%3===2?.8:1},v.x+sin(a)*v.r*.42,v.z+cos(a)*v.r*.42,{f:'civil',npc:1,wander:1,name:['Fischer','Händlerin','Kind'][i%3],talk:[t],home:I.id})});
    const s=v.shop;mk({hair:'bald',hc:'#4a3426',beard:1,skin:'#dca078',top:'#7a4a8a',legs:'#3a3430',boot:'#2a1c14',sash:'#f2b632',eye:'#2a2a2a',bulk:1.3},...s,{f:'civil',npc:1,name:'Hafenmeister',shop:1,home:I.id})}
  Story.spawn(I);chests(I);fruitChest(I)}
// Dehnfrucht: Oberarm oder Bein wird lang, Faust und Fuß behalten ihre Form
function stretch(P){const q=P.act,on=S.el==='dehn'&&q&&!P.dead&&G.mode==='land',T=on&&{punch:['foreR',3.1],punch2:['foreL',3.1],kick:['shinR',3],cast:['foreR',P.reach]}[q.name],k=T?Math.exp(-(((q.p-.48)/.13)**2)):0;let m=G.arm;
  if(!m){m=G.arm=new THREE.Group();const add=(g,c)=>{const M=new THREE.MeshToonMaterial({color:c,gradientMap:gradMap}),x=new THREE.Mesh(g,M),o=new THREE.Mesh(g,new THREE.MeshBasicMaterial({color:0x2a1420,side:THREE.BackSide}));x.castShadow=true;x.frustumCulled=o.frustumCulled=false;m.add(x,o);return[x,o]};m.tube=add(cyl(1,1,1,12),HERO.skin);m.fist=add(sph(1,16,12),HERO.skin);G.scene.add(m)}
  m.visible=k>.06;if(!m.visible)return;const leg=T[0]==='shinR',big=q.name==='cast',b=P.ch.b[T[0]];P.ch.g.updateWorldMatrix(true,true);const A=V3(0,leg?-.4:-.24,0).applyMatrix4(b.matrixWorld),B=V3(P.x+sin(P.yaw)*T[1],P.y+(leg?.95:1.2),P.z+cos(P.yaw)*T[1]).sub(A).multiplyScalar(k).add(A),d=B.clone().sub(A),l=Math.max(d.length(),.01),r=leg?.085:big?.075:.055,f=(big?.5:leg?.17:.15)*(.35+.65*k),Q=new THREE.Quaternion().setFromUnitVectors(V3(0,1,0),d.normalize());
  m.tube.forEach((x,i)=>{const w=r+i*.014;x.position.lerpVectors(A,B,.5);x.quaternion.copy(Q);x.scale.set(w,l,w)});m.fist.forEach((x,i)=>{const w=f+i*.018;x.material.color.set(i?0x2a1420:leg?HERO.boot:HERO.skin);x.position.copy(B);x.quaternion.copy(Q);x.scale.set(w,w*1.15,w)})}
function setFruit(k){if(k===S.el||!S.fr.includes(k))return;S.el=k;const P=G.P,E=EL[k];G.cds=G.cds.map(c=>Math.max(c,1.2));if(G.mode==='land'){blast(pos(P,.1),2.6);P.fist=1.2}num(pos(P,2.6),E.n,E.m,1);UI.mode();save()}
function nextFruit(){if(S.fr.length<2||G.talk||G.P.dead||G.t<(G.swap||0))return;G.swap=G.t+1;setFruit(S.fr[(S.fr.indexOf(S.el)+1)%S.fr.length])}
function fruitChest(I){const k=fruitAt(I.id);if(!k||G.chests.some(c=>c.fruit===k&&!c.gone))return;const R=seeded(I.id*97+11),E=EL[k];for(let j=0;j<400;j++){const a=R()*6.3,d=I.r*(.15+R()*.6),x=I.x+sin(a)*d,z=I.z+cos(a)*d,h=islandH(I,x,z);if(h<1.2||h>16||hyp(islandH(I,x+1,z)-h,islandH(I,x,z+1)-h)>.42||I.circles.some(c=>hyp(c[0]-x,c[1]-z)<c[2]+1.6)||I.flats.some(f=>hyp(f.x-x,f.z-z)<f.r))continue;
    addChest(x,z,{special:1,fruit:k,isl:I.id,fn:()=>{S.fr.push(k);const f=fruitModel(E.c[0]);f.position.set(x,ground(x,z)+1.3,z);G.scene.add(f);FX.pillar(V3(x,ground(x,z),z),1.4,14,E.m,1.6);later(2.4,()=>G.scene.remove(f));Snd.up();talk([{w:{n:'',o:null},t:'Eine weitere Teufelsfrucht: die '+E.n+'! '+E.t},{w:{n:'Du',o:HERO},t:S.fr.length===2?'Man sagt, wer zwei davon isst, zerspringt in tausend Stücke … Mampf. Hm. Schmeckt genauso scheußlich!':'Bäh. An den Geschmack gewöhne ich mich nie.'}],()=>{setFruit(k);UI.banner(E.n,'Tippe auf die Frucht-Taste, um zu wechseln');save()})}});
    for(let i=0;i<3;i++){const y=i*2.1+1,gx=x+sin(y)*4,gz=z+cos(y)*4;if(ground(gx,gz)>.8)foe(i?'hunter':'bounty',gx,gz,I.lv,{home:I.id})}return}}
function chests(I){const R=seeded(I.id*31+7),n=I.r>50?3:2;for(let i=0;i<n;i++){const id=I.id*10+i;if(S.chests.includes(id))continue;for(let k=0;k<60;k++){const a=R()*6.3,d=I.r*(.3+R()*.55),x=I.x+sin(a)*d,z=I.z+cos(a)*d,h=islandH(I,x,z);if(h<1||h>20||hyp(islandH(I,x+1,z)-h,islandH(I,x,z+1)-h)>.5||I.circles.some(c=>hyp(c[0]-x,c[1]-z)<c[2]+1.2)||I.flats.some(f=>hyp(f.x-x,f.z-z)<f.r))continue;addChest(x,z,{id,gold:Math.round(60+45*I.lv),isl:I.id});break}}}
function addChest(x,z,o){const m=chestModel(o.special);m.position.set(x,ground(x,z),z);m.rotation.y=rnd(6);if(o.special)m.scale.setScalar(o.s||1.2);G.scene.add(m);const c={x,z,m,...o};G.chests.push(c);return c}
function openChest(c){c.open=1;later(6,()=>{G.scene.remove(c.m);c.gone=1});Snd.up();FX.burst(pos({...c,y:c.m.position.y},.8),22,['#ffd23a','#fff2a8'],{v:3,up:5,s:.3,l:1,add:1});if(c.special)return c.fn();S.chests.push(c.id);S.gold+=c.gold;gain(20+10*ISL[c.isl].lv);UI.toast('+'+c.gold+' Gold aus der Truhe');save()}
function leaveCheck(){const P=G.P;for(const k in G.spawned){const I=ISL[k];if(hyp(P.x-I.x,P.z-I.z)>I.r*2.3){delete G.spawned[k];for(const a of G.actors)if(a.home===I.id)remove(a);for(const c of G.chests)if(c.isl===I.id){G.scene.remove(c.m);c.gone=1}}}
  const I=isleAt(P.x,P.z,1.9);if(I)spawnIsle(I);G.chests=G.chests.filter(c=>!c.gone)}
function context(){const P=G.P;if(G.talk||P.dead)return null;
  if(G.mode==='sea'){if(G.ship.dead)return null;const q=G.ship.sp<9&&landSpot();return q?{l:'An Land',f:goAshore}:null}
  let b=null,m=3.2;for(const a of G.actors)if(a.npc&&!a.dead){const d=dist(a,P);if(d<m){m=d;b={l:a.shop?'Handeln':'Reden',f:()=>Story.talk(a)}}}
  for(const c of G.chests)if(!c.open){const d=hyp(c.x-P.x,c.z-P.z);if(d<m){m=d;b={l:'Öffnen',f:()=>openChest(c)}}}
  if(!b&&S.step>=3&&hyp(G.ship.x-P.x,G.ship.z-P.z)<14)b={l:'An Bord',f:goAboard};return b}
