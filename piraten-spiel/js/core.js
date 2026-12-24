// Grundfunktionen: Mathe, Rauschen, Geometrie-Baukasten, Materialien
const V3=(x=0,y=0,z=0)=>new THREE.Vector3(x,y,z),PI=Math.PI,sin=Math.sin,cos=Math.cos,hyp=Math.hypot;
const clamp=(v,a,b)=>v<a?a:v>b?b:v,lerp=(a,b,t)=>a+(b-a)*t,sstep=(a,b,v)=>{v=clamp((v-a)/(b-a),0,1);return v*v*(3-2*v)};
const damp=(a,b,k,dt)=>b+(a-b)*Math.exp(-k*dt),rnd=(a=1,b)=>b===undefined?Math.random()*a:a+Math.random()*(b-a),pick=a=>a[Math.floor(Math.random()*a.length)];
const angd=(a,b)=>{let d=(b-a)%(2*PI);if(d>PI)d-=2*PI;if(d<-PI)d+=2*PI;return d};
const seeded=s=>()=>{s|=0;s=s+0x6D2B79F5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296};
const hash2=(x,y)=>{let h=Math.imul(x,374761393)+Math.imul(y,668265263)|0;h=Math.imul(h^h>>>13,1274126177);return((h^h>>>16)>>>0)/4294967296};
function noise(x,y){const xi=Math.floor(x),yi=Math.floor(y);let u=x-xi,v=y-yi;u=u*u*(3-2*u);v=v*v*(3-2*v);
  return lerp(lerp(hash2(xi,yi),hash2(xi+1,yi),u),lerp(hash2(xi,yi+1),hash2(xi+1,yi+1),u),v)}
const fbm=(x,y,o=3)=>{let s=0,a=.5,n=0;for(let i=0;i<o;i++){s+=a*noise(x,y);n+=a;a*=.5;x=x*2.03+17;y=y*2.03+31}return s/n};

// Formen (zwischengespeichert)
const GC={},geo=(k,f)=>GC[k]??=f();
const box=(w,h,d)=>geo('b'+[w,h,d],()=>new THREE.BoxGeometry(w,h,d));
const cyl=(a,b,h,s=10,o=false)=>geo('c'+[a,b,h,s,o],()=>new THREE.CylinderGeometry(a,b,h,s,1,o));
const sph=(r,w=12,h=9)=>geo('s'+[r,w,h],()=>new THREE.SphereGeometry(r,w,h));
const cone=(r,h,s=8)=>geo('k'+[r,h,s],()=>new THREE.ConeGeometry(r,h,s));
const ico=(r,d=1)=>geo('i'+[r,d],()=>new THREE.IcosahedronGeometry(r,d));
const tor=(r,t,a=8,b=16,arc=2*PI)=>geo('t'+[r,t,a,b,arc],()=>new THREE.TorusGeometry(r,t,a,b,arc));
// Drehkörper aus [Höhe,Radius]-Punkten, von unten nach oben
const tube=(pts,s=12,ps=0,pl=2*PI)=>geo('l'+pts+[s,ps,pl],()=>new THREE.LatheGeometry(pts.map(p=>new THREE.Vector2(p[1],p[0])),s,ps,pl));

// Sammelt viele Einzelteile zu einem einzigen Netz: wenig Zeichenaufrufe, viele Details
class Builder{
  constructor(){this.p=[];this.n=[];this.c=[];this.i=[];this.si=[];this.sw=[];this.t=[];this.base=null}
  // o: p Position, r Drehung, s Größe, b Knochen oder Funktion(v)->[[Knochen,Gewicht],...], ao dunkler nach unten
  add(g,col,o={}){
    const m=new THREE.Matrix4(),s=o.s??1;
    m.compose(V3(...(o.p||[0,0,0])),new THREE.Quaternion().setFromEuler(o.ry!==undefined?new THREE.Euler(o.r[0],o.ry,0,'YXZ'):new THREE.Euler(...(o.r||[0,0,0]))),Array.isArray(s)?V3(...s):V3(s,s,s));
    if(this.base)m.premultiply(this.base);
    const nm=new THREE.Matrix3().getNormalMatrix(m),P=g.attributes.position,N=g.attributes.normal,st=this.p.length/3,v=V3(),C=new THREE.Color(col);
    let y0=1e9,y1=-1e9;if(o.ao)for(let i=0;i<P.count;i++){const y=P.getY(i);y0=Math.min(y0,y);y1=Math.max(y1,y)}
    for(let i=0;i<P.count;i++){
      v.fromBufferAttribute(P,i);const k=o.ao?lerp(1-o.ao,1,(v.y-y0)/(y1-y0||1)):1;
      if(o.f)o.f(v);v.applyMatrix4(m);this.p.push(v.x,v.y,v.z);
      o.uv?this.t.push(o.uv[0]+g.attributes.uv.getX(i)*o.uv[2],o.uv[1]+g.attributes.uv.getY(i)*o.uv[3]):this.t.push(.008,.008);const w=typeof o.b==='function'?o.b(v):[[o.b||0,1]];this.si.push(w[0][0],w[1]?.[0]||0,0,0);this.sw.push(w[0][1],w[1]?.[1]||0,0,0);
      if(o.n)v.set(this.p[this.p.length-3]-o.n[0],this.p[this.p.length-2]-o.n[1],this.p[this.p.length-1]-o.n[2]).normalize();else v.fromBufferAttribute(N,i).applyMatrix3(nm).normalize();this.n.push(v.x,v.y,v.z);
      this.c.push(C.r*k,C.g*k,C.b*k)}
    const flip=m.determinant()<0;
    const I=g.index?g.index.array:[...Array(P.count).keys()];
    for(let i=0;i<I.length;i+=3)flip?this.i.push(st+I[i],st+I[i+2],st+I[i+1]):this.i.push(st+I[i],st+I[i+1],st+I[i+2]);
    return this}
  at(x,y,z,ry=0,s=1){this.base=new THREE.Matrix4().compose(V3(x,y,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(0,ry,0)),V3(s,s,s));return this}
  build(skin){const g=new THREE.BufferGeometry(),F=(a,n)=>new THREE.Float32BufferAttribute(a,n);
    g.setAttribute('position',F(this.p,3));g.setAttribute('normal',F(this.n,3));g.setAttribute('color',F(this.c,3));g.setAttribute('uv',F(this.t,2));g.setIndex(this.i);
    if(skin){g.setAttribute('skinIndex',new THREE.Uint16BufferAttribute(this.si,4));g.setAttribute('skinWeight',F(this.sw,4))}
    g.computeBoundingSphere();return g}
}
const canvasTex=(w,h,f,rep)=>{const c=document.createElement('canvas');c.width=w;c.height=h;f(c.getContext('2d'),w,h);const t=new THREE.CanvasTexture(c);t.anisotropy=4;if(rep)t.wrapS=t.wrapT=THREE.RepeatWrapping;return t};

// Comic-Schattierung mit Kantenlicht
const gradMap=(()=>{const v=[118,118,124,140,206,232,255,255],d=new Uint8Array(32);v.forEach((q,i)=>d.set([q,q,q,255],i*4));const t=new THREE.DataTexture(d,8,1);t.minFilter=t.magFilter=THREE.LinearFilter;t.needsUpdate=true;return t})();
const uTime={value:0};
const rim=s=>{s.fragmentShader=s.fragmentShader.replace('#include <output_fragment>','float rimv=pow(1.-abs(dot(normal,normalize(vViewPosition))),3.);outgoingLight+=diffuseColor.rgb*rimv*.55;\n#include <output_fragment>')};
const toon=(o={})=>{const m=new THREE.MeshToonMaterial({vertexColors:true,gradientMap:gradMap,...o});m.onBeforeCompile=rim;return m};
const MAT={solid:toon(),both:toon({side:THREE.DoubleSide})};
// Pflanzen wiegen sich im Wind (Stärke wächst mit der Höhe)
const windy=(amt,o={})=>{const m=new THREE.MeshToonMaterial({vertexColors:true,gradientMap:gradMap,side:THREE.DoubleSide,...o});
  m.onBeforeCompile=s=>{s.uniforms.uTime=uTime;s.vertexShader='uniform float uTime;\n'+s.vertexShader.replace('#include <begin_vertex>',`#include <begin_vertex>
  #ifdef USE_INSTANCING
  vec3 ip=vec3(instanceMatrix[3]);float ws=position.y*position.y*${amt.toFixed(4)};
  transformed.x+=sin(uTime*1.7+ip.x*.21+ip.z*.13)*ws;transformed.z+=cos(uTime*1.3+ip.z*.24)*ws*.7;
  #endif`);s.fragmentShader=s.fragmentShader.replace('#include <normal_fragment_begin>','#include <normal_fragment_begin>\nnormal=normalize(vNormal);')};m.customProgramCacheKey=()=>'wind'+amt;return m};
const outlineMat=w=>{const m=new THREE.MeshBasicMaterial({color:0x2a1420,side:THREE.BackSide});
  m.onBeforeCompile=s=>{s.vertexShader=s.vertexShader.replace('#include <begin_vertex>',`vec3 transformed=position+normal*${w.toFixed(4)};`)};m.customProgramCacheKey=()=>'ol'+w;return m};
MAT.line=outlineMat(.0075);

// Blattwerk-Atlas: links unten ein weißer Fleck für Stämme, sonst Laub, Palmwedel, Nadeln
const leafTex=()=>geo('leaf',()=>{const t=canvasTex(1024,1024,(x,W)=>{const R=seeded(11);x.fillStyle='#fff';x.fillRect(0,W-20,20,20);
  const leaf=(a,b,l,w,r,v)=>{x.save();x.translate(a,b);x.rotate(r);x.fillStyle=`rgb(${v},${v},${v})`;x.beginPath();x.moveTo(0,-l);x.quadraticCurveTo(w,-l*.1,0,l);x.quadraticCurveTo(-w,-l*.1,0,-l);x.fill();x.restore()};
  for(let i=0;i<190;i++){const q=i/190,a=R()*6.3,d=Math.sqrt(R())*205*(1-q*.25);leaf(256+cos(a)*d,256+sin(a)*d,rnd2(R,20,34),rnd2(R,13,20),R()*6.3,165+q*90|0)}
  for(let k=0;k<2;k++){const ox=640+k*250;x.strokeStyle='#d8d8d8';x.lineWidth=9;x.beginPath();x.moveTo(ox,505);x.lineTo(ox,14);x.stroke();for(let i=0;i<44;i++){const y=490-i*10.8,L=(k?86:108)*Math.pow(sin((i+3)/47*PI),.6),v=190+R()*65|0;for(const s of[-1,1]){x.strokeStyle=`rgb(${v},${v},${v})`;x.lineWidth=k?6:8.5;x.lineCap='round';x.beginPath();x.moveTo(ox,y);x.quadraticCurveTo(ox+s*L*.55,y-13,ox+s*L,y+(k?16:26));x.stroke()}}}
  for(let i=0;i<150;i++){const a=R()*6.3,d=Math.sqrt(R())*200;x.fillStyle=`rgb(${225+R()*30|0},${225+R()*30|0},${225+R()*30|0})`;x.save();x.translate(256+cos(a)*d,768+sin(a)*d);x.rotate(R()*6);for(let k=0;k<5;k++){x.rotate(1.257);x.beginPath();x.ellipse(0,-11,7.5,12,0,0,7);x.fill()}x.restore()}});return t});
const rnd2=(R,a,b)=>a+R()*(b-a);

// Ton: alles wird live erzeugt
const Snd={on:true,music:true,ac:null,
  init(){if(this.ac)return this.ac.resume();try{const A=this.ac=new(window.AudioContext||webkitAudioContext)();this.out=A.createGain();this.out.gain.value=.8;this.out.connect(A.destination);
    const n=this.nb=A.createBuffer(1,A.sampleRate*2,A.sampleRate),d=n.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;
    const s=A.createBufferSource(),f=A.createBiquadFilter(),g=this.sea=A.createGain(),l=A.createOscillator(),lg=A.createGain();s.buffer=n;s.loop=true;f.type='lowpass';f.frequency.value=480;g.gain.value=.05;l.frequency.value=.13;lg.gain.value=.028;l.connect(lg).connect(g.gain);l.start();s.connect(f).connect(g).connect(this.out);s.start();this.next=A.currentTime+.3;this.bar=0;setInterval(()=>this.tune(),200)}catch{this.ac=null}},
  tone(f,d,type='sine',v=.15,to,when=0){if(!this.on||!this.ac)return;const A=this.ac,o=A.createOscillator(),g=A.createGain(),t=A.currentTime+when;o.type=type;o.frequency.setValueAtTime(f,t);if(to)o.frequency.exponentialRampToValueAtTime(to,t+d);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.0008,t+d);o.connect(g).connect(this.out);o.start(t);o.stop(t+d)},
  hiss(d,v=.2,f=1200,to=200,type='lowpass'){if(!this.on||!this.ac)return;const A=this.ac,s=A.createBufferSource(),q=A.createBiquadFilter(),g=A.createGain(),t=A.currentTime;s.buffer=this.nb;q.type=type;q.frequency.setValueAtTime(f,t);q.frequency.exponentialRampToValueAtTime(to,t+d);g.gain.setValueAtTime(v,t);g.gain.exponentialRampToValueAtTime(.0008,t+d);s.connect(q).connect(g).connect(this.out);s.start(t,rnd(1));s.stop(t+d)},
  hit(h){this.tone(h?120:170,.14,'triangle',.4,50);this.hiss(.1,.25,2600,400)},swing(){this.hiss(.16,.1,900,3000,'bandpass')},
  boom(){this.tone(90,.5,'sine',.55,30);this.hiss(.6,.4,1400,90)},coin(){this.tone(990,.08,'square',.05);this.tone(1480,.22,'square',.05,0,.07)},
  up(){[392,523,659,784].forEach((f,i)=>this.tone(f,.3,'triangle',.16,0,i*.1))},
  // Kleines Seemannslied im 6/8-Takt; im Kampf schneller und dichter
  tune(){if(!this.ac||!this.on||!this.music)return this.next=this.ac?this.ac.currentTime+.2:0;const A=this.ac;
    while(this.next<A.currentTime+.5){const fight=window.G?.fight>0,e=fight?.15:.21,b=this.bar%8,R=[[0,3,7],[0,3,7],[-4,0,3],[-2,2,5],[0,3,7],[-5,-2,2],[-4,0,3],[-5,-1,2]][b],M=[[12,0,15,14,12,10],[7,0,0,12,0,0],[8,0,12,10,8,7],[5,0,10,0,0,0],[12,0,15,19,17,15],[14,0,10,7,0,0],[8,7,8,12,0,15],[14,0,11,7,0,0]][b];
      const h=n=>220*2**(n/12),w=this.next-A.currentTime;
      this.tone(h(R[0]-12),e*2.6,'triangle',.1,0,w);this.tone(h(R[0]-12),e*2,'triangle',.07,0,w+e*3);
      for(const k of[1,2,4,5])for(const n of R)this.tone(h(n),e*.8,'triangle',.018,0,w+k*e);
      if(this.bar%16>3||fight)M.forEach((n,i)=>n&&this.tone(h(n),e*1.6,'sawtooth',.02,0,w+i*e));
      if(fight)for(let i=0;i<6;i+=3)this.tone(70,.12,'sine',.2,40,w+i*e);
      this.next+=e*6;this.bar++}}
};
