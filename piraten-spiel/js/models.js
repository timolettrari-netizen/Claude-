// Figuren (ein Netz mit Skelett), Schiffe, Segel und Flaggen
const BN=['root','hips','chest','head','armL','foreL','armR','foreR','legL','shinL','legR','shinR','coat','tail'],BI=Object.fromEntries(BN.map((n,i)=>[n,i]));
const REST={root:[null,0,.95,0],hips:['root',0,.95,0],chest:['hips',0,1.12,0],head:['chest',0,1.5,0],armL:['chest',.2,1.41,0],foreL:['armL',.23,1.13,0],armR:['chest',-.2,1.41,0],foreR:['armR',-.23,1.13,0],legL:['hips',.095,.93,0],shinL:['legL',.1,.5,0],legR:['hips',-.095,.93,0],shinR:['legR',-.1,.5,0],coat:['hips',0,1.02,-.06],tail:['head',0,1.6,-.14]};
const HERO={hair:'spiky',hc:'#f4f1ec',skin:'#e9b48a',top:'#22283c',coat:'#c9252d',trim:'#f2b632',legs:'#2f3550',boot:'#4b2e22',sash:'#f2b632',hat:'bandana',hatc:'#1c2233',eye:'#d8541f',scar:1,open:1};
const CREW={
  mira:{n:'Mira',role:'Navigatorin',hair:'pony',hc:'#e8703a',skin:'#f0c09a',top:'#2fa8a0',legs:'#f4ead8',boot:'#8a5232',sash:'#e8f0ea',eye:'#2f7a5a',fem:1,w:'staff',perk:'Schiff segelt 25 % schneller',kind:'mage'},
  ryn:{n:'Ryn',role:'Schwertkämpfer',hair:'spiky',hc:'#2e5f8a',skin:'#c98f64',top:'#f0eee6',legs:'#26282e',boot:'#1c1c20',sash:'#7a2430',eye:'#28445c',w:'katana2',bulk:1.12,perk:'Dein Angriff steigt um 15 %',kind:'sword'},
  toko:{n:'Toko',role:'Kanonier',hair:'curly',hc:'#2a1c18',skin:'#8f5e3e',top:'#d8a02f',legs:'#5a6b3a',boot:'#40281c',sash:'#7a4a2a',eye:'#3a2418',goggles:1,w:'gun',perk:'Kanonen laden 30 % schneller',kind:'gun'},
  pelz:{n:'Dr. Pelz',role:'Schiffsarzt',seal:1,hair:'bald',hc:'#8a98a8',skin:'#93a4b6',top:'#f4f4f4',coat:'#f4f4f4',trim:'#e04848',legs:'#5b7fa8',boot:'#7c8c9e',eye:'#1c1c24',hat:'doc',scale:.72,w:'fist',perk:'Heilt die Mannschaft im Kampf',kind:'heal'},
  hanka:{n:'Hanka',role:'Schiffszimmerin',hair:'bob',hc:'#c23a5a',skin:'#d9a27a',top:'#3d5a80',legs:'#8a5a34',boot:'#3a2a22',sash:'#e8b83a',eye:'#7a4a1a',fem:1,bulk:1.15,w:'hammer',perk:'Das Schiff hält 40 % mehr aus',kind:'heavy'},
  bruno:{n:'Bruno',role:'Koch',hair:'bald',hc:'#5a3a24',beard:1,skin:'#efbf9a',top:'#fff',legs:'#32343c',boot:'#1c1c20',sash:'#d8412f',eye:'#3a5a7a',hat:'chef',bulk:1.3,w:'pan',perk:'20 % mehr Leben, stete Erholung',kind:'sword'}};
const FOES={
  marine:{n:'Marinesoldat',f:'marine',hair:'bob',hc:'#6a4a30',skin:'#e8b890',top:'#fbfbf6',legs:'#2f5fae',boot:'#22242c',sash:'#2f5fae',hat:'marine',scarf:'#2f5fae',eye:'#2a3a5a',w:'sword',hp:1,sp:4.7,dmg:1},
  rifle:{n:'Marineschütze',f:'marine',hair:'bob',hc:'#3a2a20',skin:'#d8a47c',top:'#dfe8f4',legs:'#2f5fae',boot:'#22242c',sash:'#f4f4f4',hat:'marine',scarf:'#d8412f',eye:'#2a3a5a',w:'gun',hp:.7,sp:4.2,dmg:.9,range:17},
  brute:{n:'Marinehüne',f:'marine',hair:'bald',hc:'#222',beard:1,skin:'#c98f64',top:'#2f5fae',legs:'#f4f4ee',boot:'#22242c',sash:'#f2b632',hat:'marine',eye:'#2a2a2a',w:'axe',hp:2.8,sp:3.4,dmg:1.8,scale:1.38,bulk:1.4,heavy:1},
  hunter:{n:'Piratenjäger',f:'hunter',hair:'long',hc:'#2a2220',skin:'#c98f64',top:'#4a5238',coat:'#5a4632',trim:'#2f2a20',legs:'#3a3630',boot:'#2a1c14',sash:'#8a2a24',hat:'wide',mask:1,eye:'#c23a1c',w:'dagger2',hp:1.1,sp:5.5,dmg:1.1},
  bounty:{n:'Kopfgeldschütze',f:'hunter',hair:'bob',hc:'#4a3a30',skin:'#e0ac84',top:'#6a3c30',coat:'#3c4234',trim:'#8a6a3a',legs:'#4a4238',boot:'#2a1c14',sash:'#2a2a22',hat:'wide',mask:1,eye:'#333',w:'gun',hp:.8,sp:4.8,dmg:1,range:18}};
const BOSS=[
  {id:0,isl:1,n:'Leutnant Borke',title:'Die Axt der Muschelbucht',f:'marine',hair:'spiky',hc:'#c8862e',beard:1,skin:'#dca078',top:'#3a4a6a',coat:'#f6f6f2',trim:'#f2b632',legs:'#2a3654',boot:'#1c1c20',sash:'#8a2a24',eye:'#2a2a2a',w:'axe',scale:1.45,bulk:1.4,hp:9,sp:4.4,dmg:1.35,el:'#ffc04a',moves:['combo','slam','charge'],b:3e6,
    say:['Ein Grünschnabel mit Fruchtkräften? In MEINER Bucht?','Ich habe Masten gefällt, die dicker waren als du!'],end:'Verdammt … nimm das Kartenstück. Die anderen werden dich zermalmen.'},
  {id:1,isl:2,n:'Kapitänin Nebelklinge',title:'Das Flüstern im Nebel',f:'marine',hair:'long',hc:'#d8dde8',skin:'#f0d0bc',top:'#4a4468',coat:'#eef0f6',trim:'#7a6ab8',legs:'#33304c',boot:'#22202e',sash:'#7a6ab8',eye:'#6a5ab0',fem:1,w:'katana',scale:1.2,hp:9,sp:6.4,dmg:1.25,el:'#b8a4ff',moves:['combo','blink','fan','charge'],b:12e6,
    say:['Du hörst mich erst, wenn es zu spät ist.','Borke war laut. Ich bin es nicht.'],end:'Du siehst durch meinen Nebel … Dann sieh auch, wohin dich diese Karte führt.'},
  {id:2,isl:4,n:'Vizeadmiral Eisenwal',title:'Der unverrückbare Berg',f:'marine',hair:'bald',hc:'#e8e8e8',beard:1,skin:'#a87450',top:'#5a2a2a',coat:'#fafaf6',trim:'#c23a2c',legs:'#2a2a34',boot:'#1c1c20',sash:'#f2b632',eye:'#1a1a1a',hat:'officer',w:'gaunt',scale:1.8,bulk:1.6,hp:13,sp:4,dmg:1.6,el:'#ff7a3a',moves:['slam','combo','quake','charge'],b:48e6,
    say:['Zwanzig Jahre stehe ich hier. Kein Pirat kam je an mir vorbei.','Zeig mir, ob dein Traum schwerer wiegt als meine Fäuste.'],end:'Ha … endlich einer, der nicht zurückweicht. Geh, bevor ich es bereue.'},
  {id:3,isl:5,n:'Admiral Weißglut',title:'Das Licht über dem Eis',f:'marine',hair:'long',hc:'#ffe08a',skin:'#f0c8a4',top:'#f4c44a',coat:'#ffffff',trim:'#f4a82a',legs:'#fff4dc',boot:'#8a5a2a',sash:'#fff',eye:'#e08a1a',w:'rapier',scale:1.35,hp:14,sp:6.2,dmg:1.6,el:'#fff0a0',moves:['fan','rain','blink','combo','slam'],b:150e6,
    say:['Wie rührend. Ein Funke will gegen die Sonne kämpfen.','Ich auch habe von einer Teufelsfrucht gegessen. Nur früher als du.'],end:'Dein Licht … brennt anders. Der Großadmiral wird es löschen müssen.'},
  {id:4,isl:6,n:'Großadmiral Thorwald',title:'Die Faust der Weltmarine',f:'marine',hair:'spiky',hc:'#3a3f4c',beard:1,skin:'#c89070',top:'#1f2a48',coat:'#ffffff',trim:'#d8b04a',legs:'#1f2a48',boot:'#14161e',sash:'#a81f2a',eye:'#7a1f2a',hat:'officer',scar:1,w:'great',scale:1.7,bulk:1.4,hp:19,sp:5.6,dmg:1.8,el:'#ff4a5a',moves:['combo','slam','rain','charge','fan','quake','blink'],b:500e6,
    say:['Vor zwanzig Jahren stand Goran Dray hier in Ketten und lachte.','Ich habe seine Zeit beendet. Deine beende ich, bevor sie beginnt.'],end:'Du lachst … genau wie er damals. Dann geh. Sieh dir an, was am Ende der Karte liegt.'}];

function weapon(B,k,hand=1){// am rechten Unterarm (hand=1) bzw. linken (-1)
  const b=hand>0?BI.foreR:BI.foreL,x=-.235*hand,y=.84,o=(p,r)=>({p:[x+p[0],y+p[1],p[2]],r,b}),st='#dfe8f2',g='#e8b440',R=[PI/2,0,0];
  const blade=(l,w,c=st)=>B.add(box(w,l,.022),c,o([0,0,.12+l/2],R)).add(cone(w*.72,.18,4),c,o([0,0,.2+l],[PI/2,PI/4,0]));
  if(k==='sword')blade(.62,.075).add(box(.2,.05,.07),g,o([0,0,.1],R)).add(cyl(.024,.024,.2,6),'#5a3420',o([0,0,0],R));
  if(k==='katana'||k==='katana2')blade(.86,.05).add(cyl(.075,.075,.025,10),g,o([0,0,.12],R)).add(cyl(.024,.024,.3,6),'#7a2430',o([0,0,-.03],R));
  if(k==='dagger2')blade(.34,.065,'#b8c4c8').add(cyl(.026,.026,.18,6),'#2a1c14',o([0,0,0],R));
  if(k==='rapier')blade(.95,.032,'#fff6c8').add(sph(.085,8,6),g,o([0,0,.08],R));
  if(k==='great')blade(1.25,.17,'#cfd8e4').add(box(.4,.08,.1),g,o([0,0,.12],R)).add(box(.05,1.1,.03),'#a81f2a',o([0,0,.72],R)).add(cyl(.03,.03,.4,6),'#2a1c20',o([0,0,-.08],R));
  if(k==='axe')B.add(cyl(.028,.032,1.15,7),'#6a4630',o([0,0,.3],R)).add(cyl(.27,.27,.05,14,false),st,o([0,.16,.74],[0,0,PI/2])).add(cyl(.27,.27,.05,14),st,o([0,-.16,.74],[0,0,PI/2])).add(sph(.07,7,5),g,o([0,0,.9],R));
  if(k==='hammer')B.add(cyl(.028,.028,1,7),'#7c5432',o([0,0,.28],R)).add(box(.2,.38,.2),'#6c7684',o([0,0,.75],R)).add(box(.22,.08,.22),g,o([0,.17,.75],R));
  if(k==='pan')B.add(cyl(.025,.025,.35,6),'#2a2a2e',o([0,0,.12],R)).add(cyl(.2,.17,.07,14),'#3c3c44',o([0,0,.48],[0,0,PI/2]));
  if(k==='staff')B.add(cyl(.024,.024,1.5,7),'#8ad0e8',o([0,0,.15],R)).add(tor(.12,.025,6,14),g,o([0,0,.98],[0,PI/2,0])).add(sph(.07,8,6),'#8ff0ff',o([0,0,.98],R));
  if(k==='gun')B.add(cyl(.024,.03,.95,8),'#4a4c58',o([0,.05,.46],R)).add(box(.05,.09,.62),'#7a4a2a',o([0,0,.12])).add(box(.05,.16,.22),'#7a4a2a',o([0,-.05,-.24]));
  if(k==='gaunt')for(const h of[1,-1]){const q=h>0?BI.foreR:BI.foreL;B.add(tube([[-.13,.09],[0,.115],[.15,.1]],10),'#4a505c',{p:[-.235*h,.96,0],b:q}).add(sph(.125,10,8),'#6a7280',{p:[-.235*h,.82,0],b:q});for(let i=0;i<3;i++)B.add(cone(.03,.09,5),g,{p:[-.235*h+(i-1)*.06,.8,.11],r:R,b:q})}
  if(hand>0&&k.endsWith('2'))weapon(B,k,-1)}

// Gemaltes Comic-Gesicht: Augen, Brauen, Mund, Narben
function paintCloth(x,R){
  // Stoff: weiche Falten und Webstruktur (links unten), Leder darunter, Haarsträhne rechts unten
  x.save();x.beginPath();x.rect(0,512,512,300);x.clip();x.fillStyle='#ececec';x.fillRect(0,512,512,300);x.lineCap='round';
  for(let i=0;i<34;i++){const a=R()*512,b=512+R()*300,l=60+R()*150,w=7+R()*17,c=(R()-.5)*60;for(const ox of[-512,0,512]){for(const[d,k]of[[0,'rgba(60,40,80,.10)'],[w*.8,'rgba(255,255,255,.34)']]){x.strokeStyle=k;x.lineWidth=w;x.beginPath();x.moveTo(a+ox+d,b);x.quadraticCurveTo(a+ox+c+d,b+l/2,a+ox+d+c*.3,b+l);x.stroke()}}}
  x.globalAlpha=.022;x.fillStyle='#000';for(let i=0;i<512;i+=4)x.fillRect(i,512,1.5,300);for(let i=512;i<812;i+=4)x.fillRect(0,i,512,1.5);x.restore();
  x.save();x.beginPath();x.rect(0,812,512,190);x.clip();x.fillStyle='#e2e2e2';x.fillRect(0,812,512,190);for(let i=0;i<420;i++){x.fillStyle=R()<.5?'rgba(0,0,0,.07)':'rgba(255,255,255,.16)';x.beginPath();x.ellipse(R()*512,812+R()*190,4+R()*22,2+R()*6,R()*3,0,7);x.fill()}x.restore();
  x.save();x.beginPath();x.rect(512,512,512,512);x.clip();const g=x.createLinearGradient(0,1024,0,512);for(const[p,c]of[[0,'#8e8a98'],[.2,'#c8c6cc'],[.36,'#ffffff'],[.44,'#ffffff'],[.56,'#d4d2d8'],[1,'#bcb8c4']])g.addColorStop(p,c);x.fillStyle=g;x.fillRect(512,512,512,512);
  for(let i=0;i<70;i++){const a=512+R()*512;x.strokeStyle=i%3?`rgba(40,20,50,${.05+R()*.12})`:'rgba(255,255,255,.35)';x.lineWidth=1.5+R()*6;x.beginPath();x.moveTo(a,1024);x.quadraticCurveTo(a+(R()-.5)*30,768,a,512);x.stroke()}x.restore()}
const UV={cloth:[.004,.215,.49,.27],leather:[.004,.03,.49,.165],hair:[.51,.01,.48,.47]};
const faceTex=o=>geo('face'+[o.skin,o.eye,o.hc,o.fem,o.f,o.moves?1:0,o.scar,o.mask,o.beard,o.seal],()=>canvasTex(1024,1024,(x)=>{x.fillStyle='#fff';x.fillRect(0,0,1024,1024);const R=seeded(4);paintCloth(x,R);for(const shut of[0,1]){x.save();x.beginPath();x.rect(shut*512,0,512,512);x.clip();x.translate(shut*512,0);x.fillStyle=o.skin;x.fillRect(0,0,512,512);if(o.seal){x.restore();continue}x.translate(41,0);const cx=235,K=new THREE.Color(o.skin),dk=(k,b=K)=>'#'+b.clone().multiplyScalar(k).getHexString(),bad=!!o.f&&o.f!=='civil',H=o.fem?62:bad?40:52,Y=212;x.lineCap='round';x.lineJoin='round';
  for(const s of[-1,1]){const g=x.createRadialGradient(cx+s*112,Y+92,3,cx+s*112,Y+92,42);g.addColorStop(0,bad?'#c8503018':'#ff6a5040');g.addColorStop(1,'#ff6a5000');x.fillStyle=g;x.fillRect(cx+s*112-45,Y+45,90,95);
    x.save();x.translate(cx+s*83,Y);x.scale(s*1.2,1.2);const eye=()=>{x.beginPath();x.moveTo(-39,6);x.bezierCurveTo(-30,-H,24,-H*1.08,46,-12);x.bezierCurveTo(42,H*.72,-22,H*.86,-39,6)};
    if(shut){x.strokeStyle='#1c0e14';x.lineWidth=o.fem?12:9;x.beginPath();x.moveTo(-40,4);x.quadraticCurveTo(4,30,47,0);x.stroke();if(o.fem){x.lineWidth=6;x.beginPath();x.moveTo(40,8);x.lineTo(56,14);x.stroke()}}else{
    x.fillStyle=dk(.8);x.beginPath();x.ellipse(2,-2,50,H+7,0,PI,2*PI);x.fill();x.save();eye();x.fillStyle='#fffdf8';x.fill();x.clip();
    const E=new THREE.Color(o.eye),G=x.createLinearGradient(0,-H*.7,0,H*.62);G.addColorStop(0,dk(.4,E));G.addColorStop(.55,o.eye);G.addColorStop(1,'#'+E.clone().lerp(new THREE.Color('#fff'),.5).getHexString());const ir=bad?21:27;x.fillStyle=G;x.beginPath();x.ellipse(2,-2,ir,ir*1.28,0,0,7);x.fill();x.lineWidth=4;x.strokeStyle=dk(.28,E);x.stroke();x.fillStyle='#140a10';x.beginPath();x.ellipse(2,-1,ir*.42,ir*.62,0,0,7);x.fill();x.fillStyle='#50203028';x.fillRect(-60,-H-10,130,H*.62);
    x.fillStyle='#fff';x.beginPath();x.ellipse(s*-9+2,-15,8.5,10,0,0,7);x.fill();x.beginPath();x.arc(s*10+2,13,4.5,0,7);x.fill();x.restore();
    x.strokeStyle='#1c0e14';x.lineWidth=o.fem?13:10;x.beginPath();x.moveTo(-40,5);x.bezierCurveTo(-30,-H,24,-H*1.08,48,-13);x.stroke();if(o.fem){x.lineWidth=7;x.beginPath();x.moveTo(44,-18);x.lineTo(62,-30);x.moveTo(36,-30);x.lineTo(51,-46);x.stroke()}x.lineWidth=3.5;x.strokeStyle=dk(.42);x.beginPath();x.moveTo(-18,H*.55);x.quadraticCurveTo(14,H*.7,38,H*.24);x.stroke();
    }
    x.strokeStyle=dk(.62,new THREE.Color(o.hc));x.lineWidth=o.fem?10:o.moves?21:15;x.beginPath();if(bad){x.moveTo(-40,-38);x.quadraticCurveTo(10,-68,56,-66)}else{x.moveTo(-34,-70);x.quadraticCurveTo(10,-94,52,-68)}x.stroke();x.restore()}
  x.strokeStyle=dk(.6);x.lineWidth=5;x.beginPath();x.moveTo(cx-9,Y+84);x.quadraticCurveTo(cx+2,Y+93,cx+11,Y+83);x.stroke();
  if(!o.beard){const m=Y+134;x.strokeStyle='#4a1a1c';x.lineWidth=6.5;if(bad){x.beginPath();x.moveTo(cx-34,m+8);x.quadraticCurveTo(cx,m-7,cx+34,m+5);x.stroke()}else if(o.fem){x.strokeStyle='#a83a40';x.beginPath();x.moveTo(cx-27,m-4);x.quadraticCurveTo(cx+3,m+17,cx+31,m-7);x.stroke()}else{x.beginPath();x.moveTo(cx-48,m-13);x.quadraticCurveTo(cx,m+3,cx+50,m-17);x.quadraticCurveTo(cx+32,m+42,cx-4,m+38);x.quadraticCurveTo(cx-36,m+34,cx-48,m-13);x.fillStyle='#7a1f2a';x.fill();x.save();x.clip();x.fillStyle='#fff';x.fillRect(cx-60,m-22,120,28);x.fillStyle='#e8707a';x.beginPath();x.ellipse(cx,m+38,25,13,0,0,7);x.fill();x.restore();x.stroke()}}
  if(o.scar){x.strokeStyle='#a03a30';x.lineWidth=7;x.beginPath();x.moveTo(cx-128,Y-62);x.lineTo(cx-104,Y+72);x.stroke();x.lineWidth=5;for(const q of[-.2,.25,.7]){x.beginPath();x.moveTo(cx-130+q*24,Y+q*90+6);x.lineTo(cx-106+q*24,Y+q*90-6);x.stroke()}}
  x.restore()}
}));
const dark=(c,k)=>new THREE.Color(c).multiplyScalar(k);
const bend=(g,f)=>{const q=g.clone(),p=q.attributes.position,v=V3();for(let i=0;i<p.count;i++){v.fromBufferAttribute(p,i);f(v);p.setXYZ(i,v.x,v.y,v.z)}q.computeVertexNormals();
  // Naht glätten: deckungsgleiche Punkte teilen sich die Normale
  const n=q.attributes.normal,M={};for(let i=0;i<p.count;i++){const k=(p.getX(i)*2e3|0)+','+(p.getY(i)*2e3|0)+','+(p.getZ(i)*2e3|0);(M[k]??=[]).push(i)}for(const L of Object.values(M))if(L.length>1){v.set(0,0,0);for(const i of L)v.add(V3(n.getX(i),n.getY(i),n.getZ(i)));v.normalize();for(const i of L)n.setXYZ(i,v.x,v.y,v.z)}return q};
function lockGeo(p,d,l,w,g){const N=5,D=V3(...d).normalize(),P0=V3(...p),Gv=V3(...g),O=P0.clone().sub(V3(0,1.66,-.01)).normalize(),P=[],U=[],I=[];
  for(let i=0;i<=N;i++){const t=i/N,c=P0.clone().addScaledVector(D,l*t).addScaledVector(Gv,t*t),T=D.clone().multiplyScalar(l).addScaledVector(Gv,2*t).normalize(),S=T.clone().cross(O).normalize(),n=S.clone().cross(T).normalize(),r=w*Math.pow(1-t,.75)*(.72+.75*sin(Math.min(1,t*1.5+.12)*PI*.62));
    for(let j=0;j<5;j++){const a=j/4*2-1,q=c.clone().addScaledVector(S,a*r).addScaledVector(n,(1-a*a)*r*.62-(1-Math.abs(a))*.0);P.push(q.x,q.y,q.z);U.push(j/4*.24+(P0.x*37%1+1)%1*.7,t)}
    if(i<N)for(let j=0;j<4;j++){const k=i*5+j;I.push(k,k+1,k+5,k+1,k+6,k+5)}}
  const q=new THREE.BufferGeometry();q.setAttribute('position',new THREE.Float32BufferAttribute(P,3));q.setAttribute('uv',new THREE.Float32BufferAttribute(U,2));q.setIndex(I);q.computeVertexNormals();return q}
const charCache={};
function charGeo(o){
  const key=JSON.stringify(o);if(charCache[key])return charCache[key];
  const B=new Builder(),k=o.bulk||1,fem=o.fem,S=o.skin;
  const mix2=(a,b,y0,y1)=>v=>{const t=sstep(y0,y1,v.y);return[[BI[b],t],[BI[a],1-t]]};
  const C=(g,c,o2={})=>B.add(g,c,{uv:UV.cloth,...o2}),LE=(g,c,o2={})=>B.add(g,c,{uv:UV.leather,...o2}),q1=Math.sqrt(k);
  // Rumpf: Brustkorb, Schulterlinie und Taille geformt statt rund gedreht
  const wst=fem?.1:.122*k,che=(fem?.138:.165)*k,G2=(a,m,w)=>Math.exp(-(((a-m)/w)**2));
  const torso=v=>{const f=v.z>0;v.x*=1+.3*G2(v.y,1.375,.062);v.z*=.69;if(f){const bx=G2(Math.abs(v.x),fem?.062:.07*k,fem?.045:.055*k);v.z+=fem?.044*bx*G2(v.y,1.295,.058):.017*k*bx*G2(v.y,1.315,.05)}else v.z-=.012*G2(v.y,1.33,.09);if(k>1.25&&f)v.z+=.05*(k-1)*G2(v.y,1.12,.1)};
  const TG=bend(tube([[.855,.02],[.875,.12*k],[.93,(fem?.15:.14)*k],[.98,(fem?.138:.134)*k],[1.05,wst+.006],[1.1,wst],[1.17,wst+.014],[1.25,che*.97],[1.32,che],[1.375,che*.97],[1.415,che*.83],[1.445,.1],[1.468,.062]],26,PI),torso);
  C(TG,o.top,{b:mix2('hips','chest',1.02,1.2),ao:.12});
  B.add(tube([[1.4,.06*q1],[1.45,.05*q1],[1.52,.045*q1],[1.57,.05*q1]],14),S,{p:[0,0,-.004],b:mix2('chest','head',1.45,1.54)});
  for(const s of[-1,1])C(sph(.07,12,8),o.coat||o.top,{p:[s*.105*q1,1.418,-.01],r:[0,0,-s*.36],s:[1.5,.5,.92],b:BI.chest});
  if(o.open){// offenes Hemd mit Brustmuskeln und Kette
    B.add(bend(tube([[1.13,.035],[1.2,.05],[1.3,.066],[1.4,.056],[1.44,.03]],10,-1.1,2.2),v=>{v.z=v.z*.5+che*.69+.004+.012*G2(v.y,1.31,.06)-.03*G2(v.y,1.44,.05)}),S,{b:mix2('hips','chest',1.02,1.2)});
    for(const s of[-1,1])C(box(.02,.31,.012),dark(o.top,1.5),{p:[s*.062,1.285,che*.69+.028],r:[-.05,0,s*.09],b:BI.chest});
    B.add(tor(.066,.0048,5,20),'#e8b440',{p:[0,1.415,.045],r:[PI/2-.62,0,0],s:[1.05,1.25,1],b:BI.chest}).add(cone(.012,.046,6),'#fff6e0',{p:[0,1.34,che*.69+.04],r:[PI,0,0],b:BI.chest})}
  if(o.f==='marine'&&!o.coat){for(let i=0;i<4;i++)B.add(sph(.0095,7,5),'#e8b440',{p:[0,1.13+i*.055,wst*.69+.02+.028*sstep(1.12,1.3,1.13+i*.055)],b:BI.chest});C(box(.23*q1,.15,.012),o.scarf||'#2f5fae',{p:[0,1.36,-.128*k],r:[.12,0,0],b:BI.chest});B.add(box(.23*q1,.01,.014),'#fff',{p:[0,1.302,-.136*k],r:[.12,0,0],b:BI.chest})}
  if(o.kind==='gun'||o.kind==='bounty'||(o.f==='hunter'))LE(bend(tor(.2*q1,.017,5,30),v=>{v.z*=2.2;v.y*=.82}),'#5a3622',{p:[0,1.23,0],r:[PI/2-.0,.0,0],s:[.8,.76,1],b:BI.chest,f:v=>{const x=v.x;v.z+=x*.95}});
  C(tube([[.845,.03],[.862,.1*k],[.9,.142*k],[.95,.15*k],[.985,.14*k],[.99,.1*k]],22,PI),o.legs,{s:[1.02,1,.73],b:BI.hips});
  // Gürtel, Schnalle, Schärpe
  C(tube([[.985,wst+.026],[1.02,wst+.036],[1.06,wst+.03],[1.085,wst+.012]],24,PI),o.sash,{s:[1,1,.74],b:BI.hips});LE(tube([[.95,.139*k+.012],[.958,.142*k+.014],[.988,.139*k+.013],[.995,.13*k]],24,PI),'#4a2c1c',{s:[1,1,.735],b:BI.hips});
  B.add(bend(tor(.027,.007,5,4),v=>v),'#ffd04a',{p:[0,.972,(.14*k+.018)*.735+.004],r:[0,0,PI/4],b:BI.hips}).add(box(.03,.007,.008),'#ffd04a',{p:[.006,.972,(.14*k+.018)*.735+.008],b:BI.hips});
  LE(box(.055,.06,.035),'#6a4228',{p:[-.12*k,.955,.055],r:[0,-.7,0],b:BI.hips});B.add(sph(.007,5,4),'#ffd04a',{p:[-.133*k,.955,.075],b:BI.hips});
  for(const[dx,l,r]of[[.105,.3,.1],[.135,.22,.2]])C(bend(new THREE.PlaneGeometry(.075,l,3,5),v=>{v.z=sin(v.x*70)*.008;v.x*=1+(.5-v.y/l)*.35}),o.sash,{p:[dx*q1,1.0-l/2,.092*q1+.012],r:[-.04,.5,r],b:BI.legL});
  // Arme und Beine: durchgehende Formen, an den Gelenken weich gewichtet
  for(const s of[1,-1]){const L=s>0?'L':'R',a=v=>{const t=sstep(1.19,1.07,v.y),u=sstep(1.37,1.455,v.y)*.55;return t>0?[[BI['fore'+L],t],[BI['arm'+L],1-t]]:[[BI['arm'+L],1-u],[BI.chest,u]]},sl=o.coat||o.top,ak=(fem?.8:.93)+(k-1)*1.1,ax=s*.203*q1,roll=o.open||o.w==='katana2'||o.kind==='heavy',lo=roll?1.12:.93;
    C(tube((roll?[[1.115,.05],[1.13,.062],[1.2,.06],[1.28,.066],[1.36,.073],[1.41,.069],[1.445,.05],[1.462,.016]]:[[.925,.042],[.935,.052],[1.0,.054],[1.06,.056],[1.12,.06],[1.2,.06],[1.28,.066],[1.36,.073],[1.41,.069],[1.445,.05],[1.462,.016]]).map(([y,r])=>[y,r*ak]),14),sl,{p:[ax,0,0],b:a,f:v=>{if(v.y<1.2)v.x+=s*.012*sstep(1.2,.95,v.y);v.x-=s*.05*sstep(1.33,1.46,v.y);v.y-=.012*sstep(1.36,1.46,v.y);v.z*=1.04}});
    C(tube([[lo-.022,.052*ak],[lo-.018,.067*ak],[lo+.03,.066*ak],[lo+.036,.052*ak]],14),o.trim||(o.f?'#2f5fae':o.sash)||'#fff',{p:[ax+s*(roll?.004:.012),0,0],b:a});if(o.moves&&!roll)B.add(tube([[lo+.045,.062*ak],[lo+.057,.062*ak]],14),'#ffd04a',{p:[ax+s*.012,0,0],b:a});
    B.add(tube([[.865,.028],[.9,.031],[.95,.038],[1.02,.0475],[1.075,.049],[1.12,.045],[1.16,.044]].map(([y,r])=>[y,r*ak]),12),S,{p:[ax+s*.012,0,0],b:a,f:v=>{v.z*=1.08}});
    if(roll&&(s>0||o.w==='katana2'))for(let i=0;i<4;i++)C(tube([[0,.0405-i*-.0022],[.012,.044+i*.002],[.024,.0405+i*.0022]].map(([y,r])=>[y+.905+i*.023,r*ak]),12),o.open?'#f4ead4':'#e8e0d0',{p:[ax+s*.012,0,0],r:[0,0,i%2*.06],b:BI['fore'+L]});
    // Hand: Ballen, vier gekrümmte Finger, Daumen
    const hx=ax+s*.014,hk=ak*(o.moves?1.05:1),gl=o.moves&&!o.fem&&o.w!=='gaunt'?'#f6f4ee':o.f==='hunter'?'#3a2a20':S,fb=BI['fore'+L],F=(p,r,l,w)=>B.add(geo('fing'+l,()=>new THREE.CapsuleGeometry(1,l,2,6)),gl,{p,r,s:w,b:fb});
    B.add(sph(.041*hk,11,8),gl,{p:[hx,.838,.002],s:[.62,1.12,.98],b:fb});if(gl!==S)B.add(tube([[.868,.034*ak],[.876,.042*ak],[.9,.041*ak],[.905,.034*ak]],12),gl,{p:[hx,0,0],b:fb});
    for(let i=0;i<4;i++){const z=(1.5-i)*.0185*hk,d=[0,-.005,-.002,.008][i];F([hx-s*.003,.796+d,z],[0,0,-s*.22],2.1,.0098*hk);F([hx-s*.019,.775+d,z],[0,0,-s*1.45],1.5,.0092*hk)}
    F([hx-s*.012,.832,.043*hk],[.55,0,-s*.35],1.5,.0112*hk);F([hx-s*.022,.808,.049*hk],[.15,0,-s*.7],1.1,.0098*hk);
    if(o.open&&s<0)B.add(tube([[.89,.036],[.9,.041],[.915,.036]],12),'#ffd04a',{p:[hx,0,0],b:fb});
    const l=v=>{const t=sstep(.58,.43,v.y);return t>0?[[BI['shin'+L],t],[BI['leg'+L],1-t]]:[[BI['leg'+L],1-sstep(.84,.96,v.y)*.5],[BI.hips,sstep(.84,.96,v.y)*.5]]},lk=(fem?.9:.95)+(k-1)*.7,lx=s*.092*q1;
    C(tube([[.33,.05],[.35,.074],[.385,.084],[.43,.08],[.5,.073],[.58,.078],[.68,.088],[.79,.098],[.88,.102],[.94,.09],[.965,.04]].map(([y,r])=>[y,r*lk]),16),o.legs,{p:[lx,0,0],b:l,f:v=>{if(v.z<0)v.z*=1.05;v.z+=.012*G2(v.y,.52,.06)}});
    // Stiefel mit Stulpe, Riemen, Absatz und geformtem Fuß
    const fb2=BI['shin'+L],bx=s*.096*q1;LE(tube([[.06,.05],[.1,.05],[.16,.05],[.24,.06],[.31,.069],[.35,.074],[.36,.068]].map(([y,r])=>[y,r*(lk+.04)]),14),o.boot,{p:[bx,0,-.004],b:fb2,ao:.2});
    LE(tube([[.3,.071],[.305,.083],[.355,.092],[.372,.09],[.374,.076]].map(([y,r])=>[y,r*(lk+.04)]),14),dark(o.boot,1.35),{p:[bx,0,-.004],b:fb2});
    LE(geo('foot',()=>bend(new THREE.SphereGeometry(1,16,12),v=>{v.y=Math.max(v.y,-.35)*(v.z>0?1-.35*v.z:1);v.x*=1-.18*Math.max(0,-v.z)+.08*Math.max(0,v.z)})),o.boot,{p:[bx,.045,.052],s:[.051,.07,.125],b:fb2});
    B.add(geo('sole',()=>bend(new THREE.CylinderGeometry(1,1,1,16),v=>{v.x*=1-.16*Math.max(0,-v.z)})),'#1e1410',{p:[bx,.013,.052],s:[.056,.024,.131],b:fb2}).add(box(.074,.034,.05),'#1e1410',{p:[bx,.017,-.036],b:fb2});
    LE(tube([[.1,.053],[.103,.058],[.122,.058],[.125,.053]].map(([y,r])=>[y,r*(lk+.04)]),14),'#2c1a12',{p:[bx,0,-.002],r:[.12,0,0],b:fb2});B.add(box(.022,.024,.01),'#ffd04a',{p:[bx+s*.012,.108,.056*lk+.004],b:fb2})}
  // Mantel: offener Schoß mit eigenem Knochen, Kragen und Schulterstücke
  if(o.coat){const w=v=>{const t=sstep(1.02,.62,v.y);return[[BI.coat,.35+t*.65],[BI.hips,.65-t*.65]]},len=o.moves?.24:.36,op=o.moves?.8:.66,fold=v=>{const p=Math.atan2(v.x,v.z),q=sstep(1.02,len,v.y),r=1+sin(p*8+.6)*.075*q+sin(p*17)*.018*q;v.x*=r;v.z*=r*.8;if(v.z<0)v.z*=1+.12*q};
    C(bend(tube([[len,.335*k],[len+.1,.318*k],[.52,.285*k],[.65,.25*k],[.78,.215*k],[.9,.183*k],[.99,wst+.052],[1.07,wst+.038]],54,op,2*PI-2*op),fold),o.coat,{b:w,ao:.2});
    for(const[d,h]of[[0,.03],[.05,.01]])B.add(bend(tube([[len+d-.002,.341*k],[len+d+h,.337*k]],54,op,2*PI-2*op),fold),o.trim,{b:w});
    C(bend(tube([[1.03,wst+.034],[1.1,wst+.03],[1.18,wst+.04],[1.27,che*1.0+.018],[1.34,che+.02],[1.39,che*.95+.02],[1.425,che*.8+.02],[1.45,.108]],28,.52,2*PI-1.04),torso),o.coat,{s:[1.03,1,1.06],b:mix2('hips','chest',1.02,1.2)});
    C(tube([[1.42,.088],[1.47,.112],[1.53,.132],[1.545,.128]],18,.75,2*PI-1.5),o.trim,{s:[1,1,.82],p:[0,0,-.012],r:[-.08,0,0],b:BI.chest});C(tube([[1.42,.08],[1.47,.104],[1.53,.124]],18,.75,2*PI-1.5),dark(o.coat,.7),{s:[1,1,.82],p:[0,0,-.012],r:[-.08,0,0],b:BI.chest});
    for(const s of[1,-1]){const zf=che*.69+.03;C(geo('lap'+s,()=>{const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute([0,.09,-.05,s*.055,.045,-.022,s*.05,.0,-.004,s*.012,-.17,.0,-s*.004,-.17,.004,-s*.006,0,.012],3));g.setAttribute('uv',new THREE.Float32BufferAttribute([0,1,1,.8,1,.6,.4,0,.1,0,0,.6],2));g.setIndex([0,1,5,1,2,5,2,3,5,3,4,5]);g.computeVertexNormals();return g}),o.trim,{p:[s*.082*q1,1.35,zf],b:BI.chest});
      for(let i=0;i<3;i++)B.add(sph(.0105,8,6),'#ffd86a',{p:[s*(.098*q1+.012),1.09+i*.05,che*.6+.026-(2-i)*.007],s:[1,1,.6],b:mix2('hips','chest',1.02,1.2)});
      if(o.moves){const x=s*.205*q1;C(sph(.1*q1,14,8),o.trim,{p:[x+s*.01,1.44,0],r:[0,0,-s*.22],s:[1.1,.34,.92],b:BI.chest});B.add(tor(.098*q1,.012,5,20),'#ffd86a',{p:[x+s*.012,1.436,0],r:[PI/2,s*.22,0],s:[1.12,.95,1],b:BI.chest});for(let i=0;i<11;i++){const u=(i/10-.5)*2.5;B.add(cyl(.0085,.0065,.075,5),'#ffd86a',{p:[x+s*(.012+cos(u)*.107*q1),1.395-cos(u)*.012,sin(u)*.09*q1],b:BI['arm'+(s>0?'L':'R')]})}}}
    if(o.moves)for(let i=0;i<3;i++)B.add(box(.026,.034,.008),['#c8281e','#2f5fae','#3a8a4a'][i],{p:[.085+i*.029,1.31,che*.69+.034-i*.005],r:[0,.35,0],b:BI.chest}).add(cyl(.012,.012,.008,10),'#ffd86a',{p:[.085+i*.029,1.279,che*.69+.034-i*.005],r:[PI/2,0,0],b:BI.chest})}
  if(o.scarf)B.add(tor(.085,.03,6,14),o.scarf,{p:[0,1.44,.01],r:[PI/2-.25,0,0],b:BI.chest}).add(cone(.05,.16,4),o.scarf,{p:[0,1.35,.12],r:[PI+.15,0,0],b:BI.chest});
  // Kopf
  const H=(g,c,p,r,s)=>B.add(g,c,{p,r,s,b:BI.head});
  const hd=v=>{const t=clamp(-v.y/.158,0,1);v.x*=.98-.3*t*t;v.z*=1-.1*t*t;v.y*=v.y<0?1.2:1.08};
  B.add(geo('hdg',()=>new THREE.SphereGeometry(.158,26,20)),S,{p:[0,1.68,0],b:BI.head,f:hd});
  if(!o.seal)B.add(geo('fcg',()=>new THREE.SphereGeometry(.1592,24,20,PI/2-1,2,1,1.42)),'#fff',{p:[0,1.68,0],b:BI.head,f:hd,uv:[.04,.5,.46,.5]});
  if(o.seal){H(sph(.09,12,9),'#c4d0dc',[0,1.62,.13],0,[1.25,.8,.9]);H(sph(.035,8,6),'#22242c',[0,1.655,.21],0,[1.2,.8,.8]);for(const s of[-1,1]){H(sph(.04,10,8),'#14141c',[s*.07,1.71,.135]);H(sph(.013,6,5),'#fff',[s*.06,1.725,.172]);for(let i=0;i<3;i++)H(cyl(.004,.004,.17,3),'#fff',[s*.14,1.6+i*.022,.16],[0,s*.35,PI/2+s*(i-1)*.2])}}
  else{for(const s of[-1,1])H(sph(.03,8,7),S,[s*.152,1.665,-.005],0,[.55,1.15,.9]);H(cone(.013,.034,7),S,[0,1.643,.162],[1.95,0,0])}
  if(o.beard){for(let i=0;i<30;i++){const u=(i%15)/14*2-1,r=i>14?1:0,a=u*1.35;B.add(lockGeo([sin(a)*(.132-r*.02),1.615-Math.cos(u*1.5)*.055-r*.012,cos(a)*.128+.008],[sin(a)*.35,-1,cos(a)*.45],(o.moves&&k>1.5?.23:.14)*(1-.35*Math.abs(u))+r*.02,.036,[-sin(a)*.05,-.02,-.03]),dark(o.hc,.88+hash2(i,2)*.18),{uv:UV.hair,b:BI.head})}for(const q of[-1,1])for(let i=0;i<3;i++)B.add(lockGeo([q*.006,1.628-i*.006,.153],[q,.12-i*.2,-.1],.1-i*.014,.02,[0,-.045+i*.012,-.055]),o.hc,{uv:UV.hair,b:BI.head})}
  if(o.mask)H(tube([[1.52,.1],[1.57,.13],[1.64,.158],[1.65,.15]],14),'#7a2a24',[0,0,.012]);
  const hc=o.hc,cap=()=>B.add(geo('hcap',()=>new THREE.SphereGeometry(.165,22,12,0,2*PI,0,PI*.56)),dark(hc,.9),{p:[0,1.705,-.014],r:[-.62,0,0],s:[1.02,1.07,1.04],uv:[.6,.12,.01,.05],b:BI.head});
  if(o.hair!=='bald')cap();
  const TW=v=>{const t=sstep(1.62,1.32,v.y);return[[BI.tail,t],[BI.head,1-t]]};
  // Strähne: gebogene, spitz zulaufende Form. p Ansatz, d Richtung, l Länge, w Breite, g Biegung
  const lock=(p,d,l,w,g=[0,0,0],b=BI.head,tint=1)=>B.add(lockGeo(p,d,l,w,g),dark(hc,tint),{uv:UV.hair,b,n:null});
  const top=(q,a,r=.158)=>[sin(a)*sin(q)*r,1.7+cos(q)*r*1.1,cos(a)*sin(q)*r-.012];
  const fringe=(n,l,sw=0,w=.034)=>{for(let i=0;i<n;i++){const u=(i/(n-1)-.5)*2,a=u*1.05;lock(top(.62,a*.9,.16),[sin(a)*.75+sw*.3,-.25,.95-Math.abs(u)*.35],l*(1.12-.42*Math.abs(sin(i*2.3+.5)))*(1+Math.abs(u)*.35),w,[sin(a)*.02+sw*.05,-l*.85,-.045],BI.head,i%2?1:.93)}};
  if(o.hair==='spiky'){const wild=o.open?1.12:1;for(let i=0;i<58;i++){const u=i/58,q=.12+Math.pow(u,.75)*1.75,a=i*2.39996,z=cos(a)*sin(q);if(z>.42&&q>.75||o.hat==='officer'&&q<1.1)continue;if(q>1.25&&Math.abs(sin(a))>.93)continue;const P=top(q,a,.15),l=(.15+hash2(i,3)*.09)*wild*(q>1.3?.8:1);lock(P,[sin(a)*sin(q)*1.05,cos(q)*.85+.38,z*.8-.42],l,.036+hash2(i,7)*.012,[sin(a)*.035,-.05-.05*u,-.06],BI.head,.88+hash2(i,9)*.16)}fringe(9,.115,.35);for(const s of[-1,1])for(let i=0;i<3;i++)lock([s*.146,1.72-i*.02,.055-i*.035],[s*.35,-1,.15],.12-i*.012,.026,[s*.012,0,.02])}
  if(o.hair==='curly')for(let i=0;i<120;i++){const q=.1+Math.pow(i/120,.6)*1.85,a=i*2.39996,z=cos(a)*sin(q);if(z>.5&&q>.85)continue;const P=top(q,a,.176+hash2(i,2)*.018);B.add(ico(.036+hash2(i,5)*.016,1),dark(hc,.85+hash2(i,4)*.6),{p:P,b:BI.head,n:[0,1.68,0]})}
  if(o.hair==='bob'){for(let i=0;i<44;i++){const u=i/43,a=.95+u*(2*PI-1.9),r=i%2;lock(top(.55+r*.35,a,.158),[sin(a)*.6,-.6,cos(a)*.55],.21+hash2(i,1)*.03,.04,[-sin(a)*.035,-.1-(fem?.045:0),-cos(a)*.03],BI.head,.88+hash2(i,8)*.16)}fringe(9,.125,-.25)}
  if(o.hair==='long'){for(let i=0;i<54;i++){const u=i/53,a=1.0+u*(2*PI-2.0),r=i%3;lock(top(.5+r*.28,a,.16),[sin(a)*.42,-.7,cos(a)*.45-.1],.5+hash2(i,1)*.16-r*.05,.044,[-sin(a)*.14,-.18,-.02+Math.max(0,cos(a))*.05],TW,.88+hash2(i,8)*.16)}for(const s of[-1,1])lock([s*.138,1.77,.085],[s*.28,-1,.25],.32,.026,[0,0,-.05],TW);fringe(9,.125,.25)}
  if(o.hair==='pony'){for(let i=0;i<34;i++){const a=.8+i/33*(2*PI-1.6);lock(top(1.5,a,.16),[-sin(a)*.35,1,-.35-cos(a)*.35],.17,.036,[-sin(a)*.07,-.02,-.05],BI.head,.92+hash2(i,8)*.12)}B.add(tor(.034,.014,6,14),'#f4ead8',{p:[0,1.835,-.155],r:[.9,0,0],b:BI.head});for(let i=0;i<18;i++){const a=i*2.4,r=.02+.02*(i%3)/2;lock([sin(a)*r,1.83+cos(a)*r,-.165],[sin(a)*.32,.25,-1],.5+hash2(i,3)*.12,.044,[sin(a)*.03,-.52,.2],TW,.88+hash2(i,8)*.18)}fringe(9,.125,-.35);for(const s of[-1,1])lock([s*.142,1.75,.075],[s*.22,-1,.2],.25,.022,[-s*.02,0,.01])}
  if(o.w==='katana2')for(let i=0;i<3;i++)B.add(tor(.009,.0025,4,10),'#ffd04a',{p:[.158,1.632-i*.011,-.002+i*.004],r:[0,.4,0],b:BI.head});if(fem&&o.role)for(const s of[-1,1])B.add(sph(.011,8,6),'#ffd04a',{p:[s*.156,1.628,.004],b:BI.head});
  if(o.goggles){H(tor(.168,.016,5,18),'#4a2e20',[0,1.79,-.005],[PI/2-.18,0,0]);for(const s of[-1,1])H(cyl(.046,.046,.04,12),'#e8b440',[s*.055,1.81,.158],[1.35,0,0]),H(cyl(.036,.036,.045,12),'#6ad0e8',[s*.055,1.812,.162],[1.35,0,0])}
  const h=o.hat,hh=o.hatc;
  if(h==='bandana'){H(tube([[1.735,.171],[1.755,.179],[1.8,.172],[1.81,.16]],18),hh,[0,.01,-.012],[-.06,0,0],[1.02,1,1.05]);H(sph(.034,7,6),hh,[.03,1.775,-.19]);for(const s of[0,1])B.add(box(.055,.26,.012),hh,{p:[.03+s*.05,1.64,-.215],r:[.3,0,.15+s*.25],b:BI.tail})}
  if(h==='marine')H(tube([[1.745,.176],[1.79,.18],[1.795,.165],[1.83,.2],[1.9,.19],[1.925,.1],[1.93,0]],18),'#fff',[0,0,-.012]),H(tube([[1.742,.18],[1.785,.184]],18),'#2f5fae',[0,0,-.012]),H(box(.2,.012,.11),'#2f5fae',[0,1.755,.2],[.28,0,0]),H(tor(.02,.006,4,8),'#fff',[0,1.768,.175]);
  if(h==='officer')H(tube([[1.75,.178],[1.81,.182],[1.86,.235],[1.9,.225],[1.92,.05],[1.92,0]],20),'#fff',[0,.028,-.012],[-.14,0,0]),H(tube([[1.748,.182],[1.805,.186]],18),'#1f2a48',[0,.028,-.012],[-.14,0,0]),H(box(.23,.014,.12),'#14161e',[0,1.805,.2],[.1,0,0]),H(sph(.03,8,6),'#e8b440',[0,1.872,.2]);
  if(h==='wide')H(tube([[1.77,.34],[1.765,.345],[1.785,.18],[1.93,.14],[1.955,.05],[1.955,0]],20),'#33291f',[0,0,-.01],[-.1,0,0]),H(tube([[1.79,.182],[1.83,.17]],18),'#8a2a24',[0,0,-.01],[-.1,0,0]);
  if(h==='chef')H(tube([[1.77,.17],[1.87,.172],[1.88,.2],[1.97,.215],[2.03,.16],[2.04,0]],16),'#fff',[0,0,-.01]);
  if(h==='doc')H(tube([[1.79,.165],[1.87,.18],[1.89,.12],[1.89,0]],16),'#fff',[0,0,-.01]),H(box(.02,.07,.02),'#e04848',[0,1.835,.17]),H(box(.07,.02,.02),'#e04848',[0,1.835,.17]);
  if(o.w&&o.w!=='fist')weapon(B,o.w);
  return charCache[key]=B.build(true)}

class Char{
  constructor(o){this.o=o;this.g=new THREE.Group();const g=charGeo(o);this.b={};const W={};
    for(const n of BN){const b=this.b[n]=new THREE.Bone(),r=REST[n];W[n]=r.slice(1);if(r[0]){const q=W[r[0]];b.position.set(r[1]-q[0],r[2]-q[1],r[3]-q[2]);this.b[r[0]].add(b)}else b.position.set(r[1],r[2],r[3])}
    this.mat=toon({side:THREE.DoubleSide,map:faceTex(o)});const bl=this.blink={value:0};this.mat.onBeforeCompile=q=>{rim(q);q.uniforms.uBlink=bl;q.fragmentShader='uniform float uBlink;\n'+q.fragmentShader.replace('#include <map_fragment>','vec2 fu=vUv;if(uBlink>.5&&fu.y>.5&&fu.x<.5)fu.x+=.5;diffuseColor*=texture2D(map,fu);')};this.mat.customProgramCacheKey=()=>'char';this.bt=rnd(1,4);const m=this.mesh=new THREE.SkinnedMesh(g,this.mat);m.add(this.b.root);this.g.add(m);m.updateMatrixWorld(true);const sk=new THREE.Skeleton(BN.map(n=>this.b[n]));m.bind(sk,new THREE.Matrix4());m.castShadow=true;m.receiveShadow=false;m.frustumCulled=false;
    this.ol=new THREE.SkinnedMesh(g,MAT.line);this.ol.bind(sk,new THREE.Matrix4());this.ol.frustumCulled=false;this.g.add(this.ol);
    this.g.scale.setScalar(o.scale||1);this.ph=rnd(6);this.t=rnd(9);this.fl=0;this.y=0;this.lean=0}
  // st: speed 0..1.4, air, vy, act{name,p}, dead, fight, turn
  pose(dt,st){
    this.t+=dt;this.bt-=dt;if(this.bt<0)this.bt=rnd(1.8,5);this.blink.value=st.dead||this.bt<.12?1:0;const T=this.t,k=clamp(st.speed||0,0,1.5),P={},s0=this.ph+=dt*(4+k*7.5)*(k>.05?1:0),s=sin(s0),c=cos(s0);let y=0,K=16;
    for(const n of BN)P[n]=[0,0,0];const w=clamp(k*3,0,1),br=sin(T*2);
    // Stehen
    P.chest[0]=.02+br*.018;P.armL=[.05+br*.02,0,.13];P.armR=[.05+br*.02,0,-.13];P.foreL[0]=P.foreR[0]=-.22;P.head[1]=sin(T*.5)*.13*(1-w);P.legL[2]=.05;P.legR[2]=-.05;y=-.006-br*.004;
    if(st.fight&&w<1){const f=1-w;P.chest=[.14,-.35*f,0];P.head[1]=.3*f;P.armL=[-.95*f,0,.28];P.foreL[0]=-1.35;P.armR=[-.35*f,0,-.4];P.foreR[0]=-1.5;P.legL=[-.38*f,0,.1];P.shinL[0]=.45*f;P.legR=[.26*f,0,-.12];P.shinR[0]=.4*f;y=-.055+br*.012}
    // Laufen
    if(w>0){const m=(p,q)=>p*(1-w)+q*w,A=.45+k*.5,R=k>.55;P.legL[0]=m(P.legL[0],-s*A-.08);P.legR[0]=m(P.legR[0],s*A-.08);P.shinL[0]=m(P.shinL[0],.18+Math.max(0,c)*(.6+k*.95));P.shinR[0]=m(P.shinR[0],.18+Math.max(0,-c)*(.6+k*.95));
      P.armL[0]=m(P.armL[0],s*A*.95);P.armR[0]=m(P.armR[0],-s*A*.95);P.foreL[0]=m(P.foreL[0],-.45-k*.85);P.foreR[0]=m(P.foreR[0],-.45-k*.85);P.armL[2]=.18;P.armR[2]=-.18;
      P.hips=[k*.1,-s*.1,c*.03];P.chest=[k*.17,s*.24,0];P.head=[-k*.16,-s*.12,0];P.root[2]=(st.turn||0)*.16*k;y=m(y,(R?.03:0)-Math.abs(c)*.055*k)}
    P.coat=[.12+k*.62+sin(T*9)*.07*w+br*.02,0,sin(T*4.3)*.05*(w+.4)];P.tail=[.1+k*.55+sin(T*8)*.1*w,0,sin(T*3)*.06];
    if(st.air){const up=(st.vy||0)>0;P.legL=[up?-1:-.5,0,.08];P.shinL[0]=up?1.3:.7;P.legR=[up?.25:.15,0,-.08];P.shinR[0]=up?.8:.45;P.armL=[-.3,0,up?.7:1.5];P.armR=[-.3,0,up?-.7:-1.5];P.foreL[0]=P.foreR[0]=-.5;P.coat[0]=up?.1:1;P.tail[0]=up?0:1;P.chest[0]=.12}
    if(st.steer){P.armL=[-1.15,0,.3];P.armR=[-1.15,0,-.3];P.foreL[0]=P.foreR[0]=-.35;P.chest[1]=st.steer*.2;P.armL[0]+=st.steer*.25;P.armR[0]-=st.steer*.25}
    const a=st.act;if(a&&ACT[a.name]){K=34;const F=ACT[a.name],p=clamp(a.p,0,1);let i=0;while(i<F.length-2&&F[i+1][0]<=p)i++;const A=F[i],B=F[i+1],u=sstep(A[0],B[0],p);
      for(const n of new Set([...Object.keys(A[1]),...Object.keys(B[1])])){if(n==='y'){y=lerp(A[1].y||0,B[1].y||0,u);continue}if(!P[n])continue;const q=A[1][n]||P[n],r=B[1][n]||P[n];P[n]=[0,1,2].map(j=>lerp(q[j],r[j],u))}
      if(F[0][1].snap)this.b.root.rotation.set(...P.root)}
    P.coat[0]=Math.max(P.coat[0],Math.max(P.legL[0],P.legR[0])*.95+.08);
    if(st.dead){P.root=[-1.45,0,.1];y=-.8;P.armL=[-.3,0,1.2];P.armR=[-.3,0,-1.2];P.legL=[-.2,0,.2];P.legR=[-.5,0,-.2];P.shinR[0]=.8;P.coat[0]=.1;K=9}
    const q=1-Math.exp(-K*dt);for(const n of BN){const r=this.b[n].rotation,t=P[n];r.x+=(t[0]-r.x)*q;r.y+=(t[1]-r.y)*q;r.z+=(t[2]-r.z)*q}
    if(!a&&!st.dead){const r=this.b.root.rotation;if(r.x>4)r.x-=2*PI;if(r.y>4)r.y-=2*PI}
    this.y+=(y-this.y)*q;this.b.root.position.y=.95+this.y;
    this.fl=Math.max(0,this.fl-dt*6);const e=this.mat.emissive;if(st.ice)e.setRGB(.12,.35,.5);else if(st.burn)e.setRGB(.35+sin(T*20)*.1,.1,0);else e.setScalar(this.fl*.75)}
  dispose(){this.g.parent?.remove(this.g);this.mat.dispose()}
}
// Schlüsselposen der Aktionen, p läuft von 0 bis 1
const mir=F=>F.map(([t,p])=>[t,Object.fromEntries(Object.entries(p).map(([n,v])=>n==='y'||n==='snap'?[n,v]:[n.replace(/[LR]$/,c=>c==='L'?'R':'L'),[v[0],-v[1],-v[2]]]))]);
const G0={armL:[-1,0,.3],foreL:[-1.5,0,0],armR:[-.6,0,-.4],foreR:[-1.6,0,0]};
const ACT={
  punch:[[0,G0],[.22,{chest:[.05,-.75,0],armR:[.55,0,-.55],foreR:[-2,0,0],armL:[-1.1,0,.3],foreL:[-1.4,0,0],legL:[-.6,0,.1],shinL:[.5,0,0],legR:[.5,0,-.1],y:-.08}],[.42,{chest:[.24,.85,0],hips:[0,.3,0],armR:[-1.55,-.2,-.05],foreR:[-.02,0,0],armL:[.4,0,.5],foreL:[-1.9,0,0],legL:[-.75,0,.1],shinL:[.75,0,0],legR:[.7,0,-.1],shinR:[.15,0,0],y:-.13}],[.62,{chest:[.2,.7,0],armR:[-1.45,-.1,-.1],foreR:[-.2,0,0],armL:[.2,0,.5],foreL:[-1.8,0,0],legL:[-.6,0,.1],shinL:[.6,0,0],legR:[.5,0,0],y:-.1}],[1,G0]],
  kick:[[0,{snap:1,root:[0,0,0],y:0}],[.2,{root:[0,-.8,0],legR:[.3,0,-.2],shinR:[1.5,0,0],legL:[-.2,0,0],shinL:[.5,0,0],armL:[-.6,0,.8],armR:[-.6,0,-.8],y:-.1}],[.5,{root:[-.25,3.6,0],legR:[-1.55,0,-.5],shinR:[.05,0,0],legL:[.1,0,0],armL:[.3,0,1.3],armR:[.3,0,-1.3],chest:[.1,.3,0],y:.12}],[.7,{root:[-.1,5.6,0],legR:[-1.2,0,-.6],shinR:[.2,0,0],armL:[0,0,1],armR:[0,0,-1],y:.05}],[1,{root:[0,2*PI,0],y:0}]],
  slash:[[0,{armR:[-1,0,-.5]}],[.3,{chest:[-.1,-.8,0],armR:[-2.5,0,-.7],foreR:[-.9,0,0],armL:[-.6,0,.5],legL:[-.5,0,0],shinL:[.4,0,0],legR:[.4,0,0]}],[.5,{chest:[.35,.8,0],armR:[-1,.3,.5],foreR:[-.1,0,0],armL:[.5,0,.6],legL:[-.75,0,0],shinL:[.7,0,0],legR:[.6,0,0],y:-.12}],[.7,{chest:[.3,.9,0],armR:[-.6,.3,.6],foreR:[-.2,0,0],armL:[.4,0,.5],legL:[-.6,0,0],shinL:[.6,0,0],legR:[.5,0,0],y:-.1}],[1,{}]],
  slam:[[0,{y:0}],[.4,{y:.55,chest:[-.35,0,0],armL:[-2.8,0,.2],armR:[-2.8,0,-.2],foreL:[-.6,0,0],foreR:[-.6,0,0],legL:[-.9,0,.1],shinL:[1.4,0,0],legR:[.2,0,-.1],shinR:[1.2,0,0]}],[.52,{y:-.22,chest:[.7,0,0],armL:[-1,0,.1],armR:[-1,0,-.1],foreL:[0,0,0],foreR:[0,0,0],legL:[-1.1,0,.2],shinL:[1.4,0,0],legR:[.1,0,-.2],shinR:[1.1,0,0]}],[.8,{y:-.2,chest:[.6,0,0],armL:[-1,0,.1],armR:[-1,0,-.1],legL:[-1.1,0,.2],shinL:[1.4,0,0],legR:[.1,0,-.2],shinR:[1,0,0]}],[1,{y:0}]],
  cast:[[0,{}],[.3,{chest:[-.1,-.7,0],armR:[.7,0,-.5],foreR:[-1.9,0,0],armL:[-1.3,0,.2],foreL:[-.2,0,0],legL:[-.5,0,0],legR:[.5,0,0],shinL:[.5,0,0],y:-.1}],[.48,{chest:[.2,.7,0],armR:[-1.6,0,0],foreR:[0,0,0],armL:[.5,0,.6],foreL:[-1,0,0],legL:[-.8,0,0],shinL:[.7,0,0],legR:[.7,0,0],y:-.15}],[.8,{chest:[.15,.6,0],armR:[-1.55,0,0],foreR:[0,0,0],armL:[.4,0,.6],legL:[-.7,0,0],shinL:[.6,0,0],legR:[.6,0,0],y:-.12}],[1,{}]],
  up:[[0,{}],[.35,{chest:[.4,0,0],armL:[-.5,0,.2],armR:[-.5,0,-.2],foreL:[-2,0,0],foreR:[-2,0,0],legL:[-.7,0,.2],shinL:[1.1,0,0],legR:[-.7,0,-.2],shinR:[1.1,0,0],y:-.2}],[.5,{chest:[-.25,0,0],head:[-.3,0,0],armL:[-2.7,0,.6],armR:[-2.7,0,-.6],foreL:[0,0,0],foreR:[0,0,0],legL:[0,0,.25],legR:[0,0,-.25],y:.05}],[.85,{chest:[-.2,0,0],head:[-.3,0,0],armL:[-2.6,0,.6],armR:[-2.6,0,-.6],legL:[0,0,.25],legR:[0,0,-.25],y:.03}],[1,{}]],
  dash:[[0,{root:[.2,0,0]}],[.2,{root:[.75,0,0],armL:[1.1,0,.4],armR:[1.1,0,-.4],foreL:[0,0,0],foreR:[0,0,0],legL:[-1,0,0],shinL:[1.2,0,0],legR:[.7,0,0],shinR:[.2,0,0],coat:[.5,0,0]}],[.8,{root:[.7,0,0],armL:[1.1,0,.4],armR:[1.1,0,-.4],legL:[-.9,0,0],shinL:[1.1,0,0],legR:[.7,0,0]}],[1,{root:[0,0,0]}]],
  roll:[[0,{snap:1,root:[0,0,0],y:0}],[.2,{root:[1,0,0],y:-.4,chest:[.7,0,0],head:[.6,0,0],armL:[-1.6,0,.1],armR:[-1.6,0,-.1],foreL:[-1.5,0,0],foreR:[-1.5,0,0],legL:[-1.9,0,0],legR:[-1.9,0,0],shinL:[2.2,0,0],shinR:[2.2,0,0]}],[.75,{root:[5.4,0,0],y:-.42,chest:[.7,0,0],head:[.6,0,0],armL:[-1.6,0,.1],armR:[-1.6,0,-.1],foreL:[-1.5,0,0],foreR:[-1.5,0,0],legL:[-1.9,0,0],legR:[-1.9,0,0],shinL:[2.2,0,0],shinR:[2.2,0,0]}],[1,{root:[2*PI,0,0],y:0}]],
  hit:[[0,{chest:[-.4,.3,0]}],[.35,{chest:[-.5,.4,0],head:[-.4,0,0],armL:[.4,0,.7],armR:[.4,0,-.7],legL:[-.3,0,0],legR:[.3,0,0],y:-.07}],[1,{}]],
  shoot:[[0,{armR:[-1.2,0,0]}],[.4,{chest:[0,-.45,0],head:[0,.4,0],armR:[-1.55,.35,0],foreR:[0,0,0],armL:[-1.5,-.7,0],foreL:[-.5,0,0],legL:[-.3,0,0],legR:[.3,0,0]}],[.5,{chest:[-.15,-.5,0],head:[0,.4,0],armR:[-1.85,.35,0],armL:[-1.75,-.7,0],foreL:[-.5,0,0],legL:[-.3,0,0],legR:[.35,0,0]}],[1,{}]],
  talk:[[0,{}],[.5,{armR:[-.7,0,-.3],foreR:[-1.3,0,0],head:[.08,.1,0]}],[1,{}]],
  cheer:[[0,{}],[.5,{armR:[-2.9,0,-.2],foreR:[-.1,0,0],head:[-.25,0,0],armL:[.2,0,.5],y:.1}],[1,{}]]};
ACT.punch2=mir(ACT.punch);ACT.slash2=mir(ACT.slash).map(([t,p])=>{const q={...p};if(q.armL){q.armR=[-1.3,q.chest?.[1]>0?-.9:.8,-.2];q.foreR=[-.2,0,0];delete q.armL;delete q.foreL}return[t,q]});

// Zeichen für Segel und Flaggen
function emblem(x,k,cx,cy,r){x.save();x.translate(cx,cy);x.scale(r/100,r/100);x.lineCap='round';x.lineJoin='round';
  if(k==='pirate'){x.strokeStyle='#1d1522';x.lineWidth=17;for(const s of[-1,1]){x.beginPath();x.moveTo(-88*s,-62);x.lineTo(88*s,72);x.stroke()}x.fillStyle='#1d1522';for(const s of[-1,1])for(const t of[-1,1])for(const o of[-9,9]){x.beginPath();x.arc(88*s+o*.7,(t<0?-62:72)+o*s*t,13,0,7);x.fill()}
    x.beginPath();for(const s of[-1,1]){x.moveTo(12*s,-52);x.lineTo(62*s,-104);x.lineTo(66*s,-14)}x.fill();x.beginPath();x.arc(0,-10,64,0,7);x.rect(-34,30,68,46);x.fill();x.fillStyle='#fdf6e4';x.beginPath();x.arc(0,-10,54,0,7);x.rect(-26,26,52,40);x.fill();x.fillStyle='#e2502c';for(const s of[-1,1]){x.beginPath();x.moveTo(24*s,-62);x.lineTo(55*s,-88);x.lineTo(56*s,-38);x.fill()}x.fillStyle='#1d1522';for(const s of[-1,1]){x.beginPath();x.ellipse(23*s,-8,15,19,-.2*s,0,7);x.fill();x.fillRect(11*s-3,44,6,22)}x.fillRect(-3,44,6,22);x.beginPath();x.moveTo(0,10);x.lineTo(-8,26);x.lineTo(8,26);x.fill()}
  if(k==='marine'){x.strokeStyle='#2358a8';x.fillStyle='#2358a8';x.lineWidth=17;x.beginPath();x.arc(0,-70,17,0,7);x.moveTo(0,-52);x.lineTo(0,76);x.moveTo(-38,-26);x.lineTo(38,-26);x.moveTo(-72,18);x.quadraticCurveTo(-58,76,0,78);x.quadraticCurveTo(58,76,72,18);x.stroke();for(const s of[-1,1]){x.beginPath();x.moveTo(72*s,-6);x.lineTo(94*s,30);x.lineTo(50*s,30);x.fill()}}
  if(k==='hunter'){x.strokeStyle='#d8b04a';x.lineWidth=11;x.beginPath();x.arc(0,0,64,0,7);for(const a of[0,1,2,3]){x.moveTo(cos(a*PI/2)*40,sin(a*PI/2)*40);x.lineTo(cos(a*PI/2)*96,sin(a*PI/2)*96)}x.stroke();x.fillStyle='#d8b04a';x.beginPath();x.arc(0,0,13,0,7);x.fill()}
  x.restore()}
const SAILC={pirate:['#fbf0d6','#e4cfa6'],marine:['#fdfdfb','#d8e2ee'],hunter:['#3f4a38','#2e372a']};
const sailTex=(k,big)=>geo('sail'+k+big,()=>canvasTex(512,512,(x,w)=>{const[a,b]=SAILC[k];x.fillStyle=a;x.fillRect(0,0,w,w);x.strokeStyle=b;x.lineWidth=5;for(let i=1;i<7;i++){x.beginPath();x.moveTo(i*w/7,0);x.lineTo(i*w/7,w);x.stroke()}if(k==='pirate'){x.fillStyle='#d8412f';x.fillRect(0,w-46,w,46);x.fillRect(0,0,w,30)}if(k==='marine'){x.fillStyle='#2f5fae';x.fillRect(0,w-34,w,16)}for(let i=0;i<260;i++){x.fillStyle=`rgba(80,50,20,${rnd(.05)})`;x.fillRect(rnd(w),rnd(w),rnd(4,60),rnd(1,3))}if(big)emblem(x,k,w/2,w/2,w*.34)}));
const wave=(m,amp)=>{m.onBeforeCompile=s=>{s.uniforms.uTime=uTime;s.vertexShader='uniform float uTime;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>\n${amp}`)};m.customProgramCacheKey=()=>amp;return m};
const flagMats={},flagMat=k=>flagMats[k]??=wave(new THREE.MeshLambertMaterial({side:THREE.DoubleSide,map:canvasTex(192,120,(x,w,h)=>{x.fillStyle={pirate:'#1d1522',marine:'#fff',hunter:'#2e372a'}[k];x.fillRect(0,0,w,h);if(k==='pirate'){x.fillStyle='#c9252d';x.fillRect(0,0,14,h)}emblem(x,k,w/2,h/2+4,46)})}),'transformed.z+=sin(position.x*2.6-uTime*6.)*.16*position.x;transformed.y+=sin(position.x*1.8-uTime*5.)*.05*position.x;');
const sailMats={},sailMat=(k,b)=>sailMats[k+b]??=wave(new THREE.MeshLambertMaterial({side:THREE.DoubleSide,map:sailTex(k,b),emissive:'#fff',emissiveIntensity:.1,emissiveMap:sailTex(k,b)}),'transformed.z+=sin(uTime*1.6+position.y*.7+position.x*.5)*.07;');

const HULL={pirate:['#a5512f','#e8b040','#7c3a26','#c98f58'],marine:['#f2f4f6','#2f5fae','#c4ccd6','#b08a60'],hunter:['#3c3a34','#8a2a24','#2a2824','#8a7050']};
function shipGeo(k){return geo('ship'+k,()=>{
  const B=new Builder(),[c1,c2,c3,dk]=HULL[k],N=22,M=9,L0=-8.4,L1=9.4,wid=t=>2.95*Math.pow(clamp(1-Math.pow(Math.max(0,(t-.42)/.58),2.3),0,1),.62)*lerp(.8,1,sstep(0,.28,t)),dy=t=>2.1+1.5*Math.pow(Math.abs(t-.42)/.58,2.2)*(t<.42?1.15:1),kl=t=>-1.7+Math.pow(Math.max(0,(t-.62)/.38),2)*2.6+Math.pow(Math.max(0,(.12-t)/.12),2)*.8;
  for(let r=0;r<M;r++)for(const s of[1,-1]){const p=[],I=[];for(let i=0;i<=N;i++){const t=i/N,z=lerp(L0,L1,t);for(const q of[r/M,(r+1)/M]){const w=wid(t)*Math.pow(sin(q*PI/2),.55)*(1+.1*q),o=(q===r/M?.05:0);p.push(s*(w+(w>.1?o:0)),lerp(kl(t),dy(t),q),z)}if(i<N){const a=i*2;s>0?I.push(a,a+2,a+1,a+1,a+2,a+3):I.push(a,a+1,a+2,a+1,a+3,a+2)}}
    const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.setIndex(I);g.computeVertexNormals();B.add(g,r===M-1?c2:r===6?c2:r<3?c3:r%2?c1:new THREE.Color(c1).multiplyScalar(.88))}
  // Deck
  {const p=[],I=[];for(let i=0;i<=N;i++){const t=i/N,z=lerp(L0,L1,t),w=wid(t)*1.05;p.push(-w,1.35,z,w,1.35,z);if(i<N){const a=i*2;I.push(a,a+2,a+1,a+1,a+2,a+3)}}const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));g.setIndex(I);g.computeVertexNormals();B.add(g,dk);for(let i=-5;i<6;i++)B.add(box(.05,.02,12.5),'#6b4630',{p:[i*.46,1.365,-1.2]});B.add(box(4.8,2.9,.25),c1,{p:[0,1.6,-8.3]})}
  for(let i=0;i<=N;i++){const t=i/N;if(t>.96)continue;const z=lerp(L0,L1,t),w=wid(t)*1.1;for(const s of[1,-1]){B.add(cyl(.06,.08,.75,6),c2,{p:[s*w,dy(t)+.3,z]});if(i<N){const t2=(i+1)/N,z2=lerp(L0,L1,t2),w2=wid(t2)*1.1,dx=w2-w,h=dy(t2)-dy(t),l=hyp(dx,z2-z,h);B.add(box(.2,.13,l+.06),c3,{p:[s*(w+w2)/2,(dy(t)+dy(t2))/2+.7,(z+z2)/2],r:[-Math.atan2(h,z2-z),s*Math.atan2(dx,z2-z),0]})}}}
  // Achterkajüte
  B.add(box(4.6,1.9,3.6),c1,{p:[0,2.25,-6.4],ao:.2}).add(box(5,.2,4),dk,{p:[0,3.25,-6.4]}).add(box(5.1,.14,4.1),c2,{p:[0,3.12,-6.4]}).add(box(1,1.5,.1),'#5a3420',{p:[0,2.1,-4.57]});for(const x of[-1.5,1.5])B.add(box(.75,.7,.08),'#ffe49a',{p:[x,2.4,-4.57]}).add(box(.9,.1,.12),c2,{p:[x,2.82,-4.56]});
  for(const x of[-1.4,0,1.4])B.add(box(.95,1,.1),'#ffd97a',{p:[x,2.3,-8.44]}).add(box(1.15,.12,.16),c2,{p:[x,2.88,-8.45]}).add(box(.08,1,.14),c2,{p:[x,2.3,-8.45]});B.add(box(5.2,.3,.3),c2,{p:[0,1.6,-8.42]});
  for(const x of[-2.35,2.35])for(let i=0;i<5;i++)B.add(cyl(.05,.07,.7,5),c2,{p:[x,3.6,-8.1+i*.85]});for(const x of[-2.35,2.35])B.add(box(.14,.12,3.7),c3,{p:[x,3.98,-6.4]});B.add(box(4.8,.12,.14),c3,{p:[0,3.98,-8.2]});
  for(let i=0;i<5;i++)B.add(box(1.1,.16,.36),dk,{p:[-1.6,1.5+i*.36,-3.1-i*.3]});
  // Steuerrad
  B.add(cyl(.12,.18,1,8),c3,{p:[0,3.8,-5.1]}).add(tor(.52,.06,6,18),'#8a5232',{p:[0,4.4,-5]});for(let i=0;i<8;i++)B.add(cyl(.03,.03,1.4,5),'#8a5232',{p:[0,4.4,-5],r:[0,0,i*PI/8]});B.add(sph(.1,8,6),'#ffd04a',{p:[0,4.4,-4.95]});
  // Masten, Rahen, Krähennest
  for(const[z,h,w]of MASTS){B.add(cyl(.17,.27,h,10),'#8a5e3c',{p:[0,1.3+h/2,z]});for(const y of[.93,.47])B.add(cyl(.11,.11,w*(y>.9?.8:1.06),8),'#7a4e30',{p:[0,1.3+h*y,z+.25],r:[0,0,PI/2]});B.add(sph(.2,8,6),'#ffd04a',{p:[0,1.4+h,z]});
    for(const s of[-1,1])for(let i=0;i<3;i++){const x0=s*2.8,z0=z-1.4+i*.7,dx=-x0+s*.2,H=h*.8,l=hyp(dx,H);B.add(cyl(.022,.022,l,3),'#3a2a22',{p:[x0+dx/2,2.6+H/2,(z0+z)/2],r:[0,0,-Math.atan2(dx,H)]})}}
  B.add(tube([[0,.35],[.1,.85],[.9,1],[.9,.9]],12),'#8a5232',{p:[0,1.3+MASTS[0][1]*.94,MASTS[0][0]]});
  B.add(cyl(.09,.19,6,8),'#8a5e3c',{p:[0,4.6,11.3],r:[1.22,0,0]});
  // Kanonen
  for(const s of[-1,1])for(const z of[-2.6,-.2,2.2,4.3])B.add(cyl(.17,.24,1.5,10),'#33343e',{p:[s*2.95*(z>4?.93:1),1.72,z],r:[0,0,PI/2]}).add(cyl(.23,.23,.13,10),'#e8b040',{p:[s*3.62*(z>4?.93:1),1.72,z],r:[0,0,PI/2]}).add(box(.6,.62,.75),c2,{p:[s*2.72*(z>4?.93:1),1.7,z]});
  // Laternen, Fässer, Beiboot
  for(const s of[-1,1])B.add(cyl(.05,.05,1,5),'#3a2a22',{p:[s*2.1,4.5,-8.3]}).add(sph(.24,8,6),'#ffe49a',{p:[s*2.1,5.05,-8.3]}).add(cone(.26,.2,8),c2,{p:[s*2.1,5.33,-8.3]});
  B.add(cyl(.33,.33,.8,10),'#9a6438',{p:[1.7,1.75,1]}).add(cyl(.33,.33,.8,10),'#9a6438',{p:[1.9,1.75,1.8]}).add(box(.8,.8,.8),'#b98850',{p:[-1.8,1.75,1.2],r:[0,.3,0]}).add(box(1.9,.18,1.7),'#5a3c2a',{p:[0,1.42,1.5]});
  // Galionsfigur
  if(k==='pirate'){const o='#ea6a2c';B.add(tube([[0,.5],[.7,.62],[1.3,.45],[1.5,.2]],12),o,{p:[0,2.4,9.1],r:[.75,0,0]}).add(sph(.72,14,11),o,{p:[0,4.1,10.1],s:[1.05,.92,1]}).add(cone(.42,1.05,9),'#fff2de',{p:[0,3.92,10.95],r:[1.6,0,0]}).add(sph(.13,8,6),'#1d1522',{p:[0,3.94,11.45]});for(const s of[-1,1])B.add(cone(.3,.85,5),o,{p:[s*.42,4.85,9.95],r:[-.1,0,-s*.25]}).add(cone(.17,.5,5),'#1d1522',{p:[s*.42,4.86,10.06],r:[-.1,0,-s*.25]}).add(sph(.13,9,7),'#fff',{p:[s*.32,4.25,10.68],s:[1,1.2,.6]}).add(sph(.07,7,5),'#1d1522',{p:[s*.31,4.24,10.76]})}
  if(k==='marine')B.add(cyl(.12,.12,1.9,8),'#ffd04a',{p:[0,3.7,9.9],r:[.5,0,0]}).add(tor(.62,.12,7,14,PI),'#ffd04a',{p:[0,3.35,9.9],r:[PI+.5,0,0]}).add(tor(.2,.07,6,12),'#ffd04a',{p:[0,4.7,10.4],r:[.5,0,0]});
  if(k==='hunter')for(const s of[-1,0,1])B.add(cone(.2,1.7,5),'#c8ccd0',{p:[s*.4,3.4+Math.abs(s)*-.3,10.4],r:[1.25,0,-s*.25]});
  return B.build()})}
const MASTS=[[-1.2,12.5,7.4],[4.7,10,5.8]];
class ShipModel{
  constructor(k){this.g=new THREE.Group();const h=new THREE.Mesh(shipGeo(k),MAT.both);h.castShadow=h.receiveShadow=true;this.g.add(h);
    const sail=(w,w2,H)=>geo('sg'+[w,w2,H],()=>{const g=new THREE.PlaneGeometry(1,H,10,10),p=g.attributes.position;for(let i=0;i<p.count;i++){const v=p.getY(i)/H+.5,u=p.getX(i);p.setX(i,u*lerp(w2,w,v));p.setZ(i,sin(clamp(v,0,1)*PI)*1.05*(1-u*u*2.2))}g.computeVertexNormals();return g});
    MASTS.forEach(([z,H,w],i)=>{const a=new THREE.Mesh(sail(w*.78,w,H*.44),sailMat(k,i?0:1));a.position.set(0,1.3+H*.7,z+.4);a.castShadow=true;const b=new THREE.Mesh(sail(w,w*1.02,H*.3),sailMat(k,0));b.position.set(0,1.3+H*.3,z+.4);b.castShadow=true;this.g.add(a,b)});
    const j=new THREE.BufferGeometry();j.setAttribute('position',new THREE.Float32BufferAttribute([0,10.2,5.3,0,3,6,0,5.5,13.6],3));j.setAttribute('uv',new THREE.Float32BufferAttribute([0,1,0,.1,1,.1],2));j.computeVertexNormals();this.g.add(new THREE.Mesh(j,sailMat(k,0)));
    const fg=geo('flg',()=>{const g=new THREE.PlaneGeometry(3,1.9,10,4);g.translate(1.5,0,0);return g}),f=new THREE.Mesh(fg,flagMat(k));f.position.set(0,15,MASTS[0][0]);f.rotation.y=PI/2;f.scale.setScalar(.8);this.g.add(f);this.g.rotation.order='YXZ'}
}
// Seekönig: Schlange aus Segmenten, die sich aus dem Meer hebt
function serpent(){const g=new THREE.Group(),segs=[],c='#2f7f8c',d='#e8d8a0';for(let i=0;i<13;i++){const r=lerp(2.1,.7,i/12),B=new Builder();
    if(i===0){B.add(sph(2.3,18,13),c,{s:[1,.8,1.35]}).add(sph(1.6,14,10),c,{p:[0,-.1,2.6],s:[1,.6,1.2]}).add(sph(1.45,14,9),d,{p:[0,-.95,2.2],s:[1,.5,1.3]});for(const s of[-1,1]){B.add(sph(.55,12,9),'#ffd83a',{p:[s*1.45,.85,1.6]}).add(sph(.28,8,6),'#1a0c14',{p:[s*1.7,.95,1.95],s:[.7,1.4,.9]}).add(cone(.45,2.6,7),d,{p:[s*1.1,2,-.8],r:[-.7,0,-s*.35]}).add(cone(1.1,2.4,4),'#e2603c',{p:[s*2.5,0,-1],r:[0,0,-s*1.9],s:[1,1,.25]});for(let k=0;k<5;k++)B.add(cone(.16,.6,5),'#fff',{p:[s*(1.2-k*.12),-.55,1.6+k*.65],r:[PI,0,0]})}}
    else B.add(sph(r,14,10),i%2?c:'#2a7280',{s:[1,1,1.25]}).add(sph(r*.92,12,8),d,{p:[0,-r*.22,.05],s:[.9,.9,1.2]}).add(cone(r*.55,r*1.5,4),'#e2603c',{p:[0,r*1.2,0],r:[-.4,0,0],s:[.3,1,1]});
    const m=new THREE.Mesh(B.build(),MAT.solid);m.castShadow=true;g.add(m);segs.push(m)}return{g,segs}}
function chestModel(gold){const g=new THREE.Group(),a=new Builder(),b=new Builder(),w=gold?'#7a3a8a':'#8a5232';a.add(box(1.1,.55,.7),w,{p:[0,.28,0],ao:.25});for(const x of[-.45,0,.45])a.add(box(.1,.58,.74),'#e8b440',{p:[x,.28,0]});a.add(box(.2,.24,.08),'#ffd86a',{p:[0,.48,.38]});b.add(cyl(.35,.35,1.1,12),w,{p:[0,0,.35],r:[0,0,PI/2],s:[1,1,1]});for(const x of[-.45,0,.45])b.add(cyl(.375,.375,.1,12),'#e8b440',{p:[x,0,.35],r:[0,0,PI/2]});
  const m=new THREE.Mesh(a.build(),MAT.solid),l=new THREE.Mesh(b.build(),MAT.solid);l.position.set(0,.55,-.35);m.castShadow=l.castShadow=true;g.add(m,l);g.lid=l;return g}
function fruitModel(col){const B=new Builder();B.add(sph(.3,16,12),col,{f:v=>v.multiplyScalar(1+.1*sin(v.y*26+Math.atan2(v.x,v.z)*3))});for(let i=0;i<12;i++)B.add(tor(.07,.018,5,10,4.6),'#fff3d0',{p:[sin(i*2.4)*.3*cos((i/12-.5)*2.4),(i/12-.5)*.5,cos(i*2.4)*.3*cos((i/12-.5)*2.4)],r:[0,i*2.4,i]});B.add(cyl(.02,.035,.25,5),'#4f7a34',{p:[0,.38,0],r:[0,0,.3]}).add(sph(.1,6,4),'#5fae44',{p:[.12,.42,0],s:[1.5,.25,.8]});return new THREE.Mesh(B.build(),MAT.solid)}

// Effekte: ein gemeinsamer Partikelvorrat plus kurzlebige Netze
const FX={N:1100,i:0,list:[],
  init(scene){this.scene=scene;const g=this.geo=new THREE.BufferGeometry(),N=this.N;this.P=new Float32Array(N*3);this.C=new Float32Array(N*4);this.S=new Float32Array(N*2);this.d=Array.from({length:N},()=>({l:0}));
    g.setAttribute('position',new THREE.BufferAttribute(this.P,3));g.setAttribute('col',new THREE.BufferAttribute(this.C,4));g.setAttribute('sz',new THREE.BufferAttribute(this.S,2));
    this.mat=new THREE.ShaderMaterial({transparent:true,depthWrite:false,blending:THREE.CustomBlending,blendSrc:THREE.OneFactor,blendDst:THREE.OneMinusSrcAlphaFactor,uniforms:{H:{value:600}},vertexShader:'attribute vec4 col;attribute vec2 sz;varying vec4 c;varying float ad;uniform float H;void main(){c=col;ad=sz.y;vec4 p=modelViewMatrix*vec4(position,1.);gl_PointSize=clamp(sz.x*H/-p.z,0.,300.);gl_Position=projectionMatrix*p;}',
      fragmentShader:'varying vec4 c;varying float ad;void main(){float d=length(gl_PointCoord-.5)*2.;float a=ad>.5?pow(max(0.,1.-d),1.5)*1.3:smoothstep(1.,.25,d+sin(atan(gl_PointCoord.y-.5,gl_PointCoord.x-.5)*5.+c.a*9.)*.11);a*=c.a;if(a<.01)discard;gl_FragColor=vec4(c.rgb*a,ad>.5?a*.15:a);}'});
    const m=new THREE.Points(g,this.mat);m.frustumCulled=false;m.renderOrder=5;scene.add(m);this.tc=new THREE.Color()},
  p(pos,vel,o){const i=this.i=(this.i+1)%this.N,d=this.d[i];this.tc.set(o.c);Object.assign(d,{x:pos.x,y:pos.y,z:pos.z,vx:vel.x,vy:vel.y,vz:vel.z,l:o.l||.6,m:o.l||.6,s:o.s||.3,g:o.g||0,dr:o.dr||0,gr:o.grow||0,a:o.a??1,ad:o.add?1:0,r:this.tc.r,gn:this.tc.g,b:this.tc.b})},
  burst(p,n,c,o={}){for(let i=0;i<n;i++){const a=rnd(6.3),u=rnd(-.3,1),v=rnd(.4,1)*(o.v||6);this.p(p,V3(cos(a)*v,u*v+(o.up||0),sin(a)*v),{c:pick(c),s:rnd(.5,1.3)*(o.s||.25),l:rnd(.5,1)*(o.l||.6),g:o.g??9,dr:o.dr??2.5,add:o.add,grow:o.grow,a:o.a})}},
  mesh(g,mat,dur,fn){const m=new THREE.Mesh(g,mat);m.renderOrder=4;this.scene.add(m);const e={m,t:0,dur,fn};this.list.push(e);fn(m,0);return e},
  mat:null,bm:(c,o=1)=>new THREE.MeshBasicMaterial({color:c,transparent:true,opacity:o,side:THREE.DoubleSide,depthWrite:false,blending:THREE.AdditiveBlending}),
  ring(p,r,c,dur=.45){const m=this.mesh(geo('fxr',()=>{const g=new THREE.RingGeometry(.8,1,40);g.rotateX(-PI/2);return g}),this.bm(c),dur,(m,t)=>{m.scale.setScalar(r*(.15+.85*(1-(1-t)**3)));m.material.opacity=(1-t)*.65});m.m.position.copy(p);m.m.position.y+=.25},
  arc(p,yaw,r,c,flip=1,tilt=0){const e=this.mesh(geo('fxa',()=>{const s=22,P=[],I=[];for(let i=0;i<=s;i++){const u=i/s,a=(u-.5)*2.6,w=sin(u*PI)*.42;P.push(sin(a)*(1-w),0,cos(a)*(1-w),sin(a),0,cos(a));if(i<s){const k=i*2;I.push(k,k+1,k+2,k+1,k+3,k+2)}}const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setIndex(I);return g}),this.bm(c),.22,(m,t)=>{m.rotation.set(0,yaw+flip*(1-t*1.6)*.9,tilt*flip,'YXZ');m.scale.setScalar(r*(.85+t*.25));m.material.opacity=1-t*t});e.m.position.copy(p)},
  ball(p,r,c,dur=.35){const e=this.mesh(sph(1,16,12),this.bm(c),dur,(m,t)=>{m.scale.setScalar(r*(.3+.7*Math.sqrt(t)));m.material.opacity=(1-t)*.42});e.m.position.copy(p)},
  pillar(p,r,h,c,dur=.6,o=.8){const e=this.mesh(cyl(1,1,1,16,true),this.bm(c),dur,(m,t)=>{m.scale.set(r*(1-t*.6),h,r*(1-t*.6));m.material.opacity=(1-t)*o});e.m.position.copy(p);e.m.position.y+=h/2},
  bolt(a,b,c,w=.16,dur=.22){const n=9,P=[],I=[],d=b.clone().sub(a),q=d.clone().cross(V3(.3,1,.2)).normalize(),u=q.clone().cross(d).normalize(),L=d.length();for(let i=0;i<=n;i++){const p=a.clone().addScaledVector(d,i/n),j=i%n?L*.06:0;p.addScaledVector(q,rnd(-j,j)).addScaledVector(u,rnd(-j,j));for(const s of[-1,1])P.push(p.x+q.x*w*s,p.y+q.y*w*s,p.z+q.z*w*s);if(i<n){const k=i*2;I.push(k,k+1,k+2,k+1,k+3,k+2)}}const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setIndex(I);const e=this.mesh(g,this.bm(c),dur,(m,t)=>m.material.opacity=1-t*t);e.own=1},
  // Warnkreis am Boden: füllt sich, dann schlägt es ein
  warn(p,r,dur,cb,c='#ff3a2a'){const e=this.mesh(geo('fxw',()=>{const g=new THREE.CircleGeometry(1,36);g.rotateX(-PI/2);return g}),new THREE.MeshBasicMaterial({color:c,transparent:true,opacity:.4,depthWrite:false,depthTest:false}),dur,(m,t)=>{m.scale.setScalar(r*t+.01);m.material.opacity=.25+t*.25});e.m.position.copy(p);e.m.position.y+=.15;e.cb=cb;const f=this.mesh(geo('fxo',()=>{const g=new THREE.RingGeometry(.94,1,40);g.rotateX(-PI/2);return g}),new THREE.MeshBasicMaterial({color:c,transparent:true,depthWrite:false,depthTest:false}),dur,m=>m.scale.setScalar(r));f.m.position.copy(e.m.position);return e},
  splash(p,k=1){this.burst(p,14*k,['#fff','#c8f0ff','#8ad8f0'],{v:4*k,up:6*k,g:16,s:.45*k,l:.9});this.ring(V3(p.x,.2,p.z),3*k,'#ffffff',.7)},
  boom(p,k=1,c=['#ffd04a','#ff7a1c','#ff4a1c']){this.ball(p,2.4*k,c[0]);this.burst(p,20*k,c,{v:9*k,s:.8*k,l:.6,add:1,g:3});this.burst(p,8*k,['#4a4048','#6a5a5e'],{v:3*k,s:Math.min(1.5*k,1.7),l:1,g:-1.5,grow:1.1,a:.4})},
  update(dt){const{P,C,S,d}=this;for(let i=0;i<this.N;i++){const q=d[i];if(q.l<=0){S[i*2]=0;continue}q.l-=dt;const k=Math.exp(-q.dr*dt);q.vx*=k;q.vz*=k;q.vy=q.vy*k-q.g*dt;q.x+=q.vx*dt;q.y+=q.vy*dt;q.z+=q.vz*dt;q.s+=q.gr*dt;P[i*3]=q.x;P[i*3+1]=q.y;P[i*3+2]=q.z;const t=clamp(q.l/q.m,0,1);C[i*4]=q.r;C[i*4+1]=q.gn;C[i*4+2]=q.b;C[i*4+3]=Math.min(1,t*2.2)*q.a;S[i*2]=Math.max(0,q.l>0?q.s:0);S[i*2+1]=q.ad}
    for(const n of['position','col','sz'])this.geo.attributes[n].needsUpdate=true;
    const L=this.list,cbs=[];this.list=[];const keep=L.filter(e=>{e.t+=dt;const t=e.t/e.dur;if(t>=1){this.scene.remove(e.m);e.m.material.dispose();if(e.own)e.m.geometry.dispose();if(e.cb)cbs.push(e.cb);return false}e.fn(e.m,t);return true});this.list=keep.concat(this.list);for(const f of cbs)f()}
};
