// Inselwelt: Gelände, Meer, Himmel, Pflanzen, Gebäude
const WORLD=1700,SUN=V3(.5,.8,.35).normalize();
// v Dorf, f Marinefestung, c Lager der Piratenjäger: [x,z,Radius] relativ zur Insel; m Berg: [x,z,Radius,Höhe]
const ISL=[
  {n:'Morgenhafen',x:-560,z:520,r:100,t:'palm',lv:1,v:[38,34,25],c:[-52,28,13],m:[-18,-38,50,34]},
  {n:'Muschelbucht',x:-170,z:600,r:100,t:'palm',lv:2,f:[24,20,33],c:[-50,30,12],m:[-30,-38,45,26]},
  {n:'Nebelkliff',x:-520,z:60,r:112,t:'pine',lv:4,f:[30,-26,33],v:[-34,46,20],c:[46,50,13],m:[-36,-34,48,52]},
  {n:'Hanamori',x:-90,z:170,r:102,t:'cherry',lv:5,v:[28,34,25],c:[-48,36,14],m:[0,-40,52,40]},
  {n:'Glutfels',x:360,z:460,r:116,t:'fire',lv:7,f:[-36,34,33],v:[48,40,20],c:[60,-30,13],m:[6,-34,62,62]},
  {n:'Frostkap',x:330,z:-40,r:114,t:'snow',lv:9,f:[36,24,33],v:[-44,42,20],c:[-60,-24,13],m:[6,-46,58,58]},
  {n:'Die Bastion',x:-170,z:-420,r:118,t:'stone',lv:12,f:[0,22,38],c:[-66,-26,12],m:[8,-62,42,46]},
  {n:'Sternenende',x:520,z:-540,r:92,t:'star',lv:14,p:[4,34,15],m:[0,-30,46,54]},
  {n:'Krähenriff',x:110,z:390,r:36,t:'palm',lv:4,m:[-6,-8,18,10]},
  {n:'Totenkopfeiland',x:-330,z:-190,r:38,t:'pine',lv:7,m:[4,-8,20,13]},
  {n:'Einsamer Zahn',x:610,z:170,r:38,t:'fire',lv:8,m:[0,-6,22,24]}];
ISL.forEach((I,i)=>{I.id=i;I.circles=[];I.plat=[];I.flats=[];for(const k of['v','f','c','p'])if(I[k]){const q=I[k];I[k]={x:I.x+q[0],z:I.z+q[1],r:q[2],h:k==='f'?4:3};I.flats.push(I[k])}});

function islandH(I,x,z){
  const D=hyp(x-I.x,z-I.z);if(D>I.r*1.5)return-14;
  const n=fbm(x/40+I.id*7,z/40),d=D/I.r+(n-.5)*.5;
  let h=d>.93?lerp(.5,-14,sstep(.93,1.36,d)):lerp(3,.5,sstep(.68,.93,d));
  const inl=sstep(.9,.62,d);
  const md=hyp(x-I.x-I.m[0],z-I.z-I.m[1])/I.m[2];
  if(md<1.2){const q=Math.max(0,1-md-(fbm(x/11,z/11)-.5)*.28);let k=Math.pow(q,1.45)*I.m[3];if(I.t==='fire'&&I.m[3]>30&&k>I.m[3]*.66)k=I.m[3]*.66-(k-I.m[3]*.66)*1.4;h+=k*inl}
  h+=(fbm(x/13+5,z/13)-.5)*2.6*inl;
  for(const f of I.flats){const q=hyp(x-f.x,z-f.z);if(q<f.r*1.5)h=lerp(h,f.h,sstep(f.r*1.5,f.r,q))}
  return h}
const isleAt=(x,z,m=1.5)=>ISL.find(I=>hyp(x-I.x,z-I.z)<I.r*m);
const height=(x,z)=>{const I=isleAt(x,z);return I?islandH(I,x,z):-14};
const nearIsle=(x,z)=>ISL.reduce((b,I)=>{const d=hyp(x-I.x,z-I.z)-I.r;return d<b[1]?[I,d]:b},[null,1e9]);
// Boden inklusive Stege
function ground(x,z){const I=isleAt(x,z);if(!I)return-14;let h=islandH(I,x,z);
  for(const p of I.plat){const dx=x-p.x,dz=z-p.z,a=dx*p.s+dz*p.c,b=dx*p.c-dz*p.s;if(a>-1&&a<p.l&&Math.abs(b)<p.w)h=Math.max(h,p.h)}return h}

const WAVES=[[.9,.4,.055,.42,1.0],[-.5,.85,.083,.3,1.25],[.2,-.97,.13,.16,1.7],[-.95,-.3,.21,.08,2.3]];
function waveH(x,z,t){const a=sstep(-.5,-8,height(x,z));let h=0;for(const w of WAVES)h+=w[3]*sin((x*w[0]+z*w[1])*w[2]+t*w[4]);return h*lerp(.12,1,a)}

const skyU={top:{value:new THREE.Color()},hor:{value:new THREE.Color()},sunC:{value:new THREE.Color()},sun:{value:SUN.clone()},night:{value:0},uTime,hmap:{value:null}};
const World={veg:[],group:new THREE.Group(),flags:[],
  heightTex(){const N=768,d=new Uint8Array(N*N*4);this.map=document.createElement('canvas');this.map.width=this.map.height=N;const g=this.map.getContext('2d'),im=g.createImageData(N,N);
    for(let j=0;j<N;j++)for(let i=0;i<N;i++){const x=((i+.5)/N-.5)*WORLD,z=((j+.5)/N-.5)*WORLD,h=height(x,z),k=(j*N+i)*4,v=clamp((h+14)/28,0,1)*255;d[k]=d[k+1]=d[k+2]=v;d[k+3]=255;
      const s=height(x+2.4,z+2.4)-h,I=h>-14&&isleAt(x,z),W=(noise(x/60,z/60)-.5)*10;let c=[222+W,199+W,152+W];
      if(h>-14&&h<0){const q=sstep(-12,0,h)*26;c=[c[0]-q*1.6,c[1]-q*.7,c[2]-q*.1]}
      if(h>=0){const b=I.t==='snow'?[238,238,228]:I.t==='fire'?[176,112,84]:I.t==='cherry'?[214,160,160]:I.t==='stone'?[176,170,156]:I.t==='star'?[216,184,96]:I.t==='pine'?[128,144,96]:[164,168,92];const q=clamp(1-s*.12,.55,1.2);c=h<.5?[96,62,40]:b.map(y=>y*q)}
      im.data.set([...c,255],k)}
    g.putImageData(im,0,0);const t=new THREE.DataTexture(d,N,N);t.minFilter=t.magFilter=THREE.LinearFilter;t.needsUpdate=true;skyU.hmap.value=t},
  sky(scene){
    const m=new THREE.ShaderMaterial({side:THREE.BackSide,depthWrite:false,uniforms:skyU,vertexShader:'varying vec3 d;void main(){d=position;vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.);gl_Position=p.xyww;}',
      fragmentShader:`varying vec3 d;uniform vec3 top,hor,sunC,sun;uniform float uTime,night;
      float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
      float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
      float fb(vec2 p){return n(p)*.5+n(p*2.1+3.)*.25+n(p*4.3+9.)*.14+n(p*8.7)*.08;}
      void main(){vec3 v=normalize(d);float y=max(v.y,0.);vec3 c=mix(hor,top,pow(clamp(y*1.5,0.,1.),.62));float s=max(dot(v,sun),0.);
      c+=sunC*(pow(s,9.)*.28+pow(s,90.)*.5);c=mix(c,vec3(1.,.98,.9),smoothstep(.9988,.9992,s)*(1.-night*.2));
      if(night>.05&&v.y>0.){vec2 q=v.xz/(v.y+.35)*70.;float st=h(floor(q));vec2 f=fract(q)-.5;c+=vec3(.9,.95,1.)*step(.985,st)*smoothstep(.22,.0,length(f))*night*(.6+.4*sin(uTime*2.+st*400.));}
      if(v.y>.01){vec2 p=v.xz/(v.y+.34)*2.1+uTime*.006;float a=fb(p),b=fb(p+sun.xz*.16);float k=smoothstep(.47,.56,a)*smoothstep(.01,.13,v.y);
      vec3 lit=mix(hor,vec3(1.),.72)*mix(1.,.34,night)+sunC*.16;vec3 sh=mix(top,hor,.6)*.92;c=mix(c,mix(lit,sh,smoothstep(.0,.13,b-.47)*.75),k*.92);}
      gl_FragColor=vec4(c,1.);}`});
    const s=new THREE.Mesh(new THREE.SphereGeometry(10,32,20),m);s.frustumCulled=false;s.renderOrder=-10;scene.add(s)},
  water(scene){
    const g=new THREE.PlaneGeometry(2,2,170,170);g.rotateX(-PI/2);const P=g.attributes.position;
    for(let i=0;i<P.count;i++){const f=v=>Math.sign(v)*(Math.abs(v)*70+Math.pow(Math.abs(v),4)*1100);P.setXYZ(i,f(P.getX(i)),0,f(P.getZ(i)))}
    const W=WAVES.map(w=>`h+=${w[3].toFixed(3)}*sin(dot(p,vec2(${w[0].toFixed(3)},${w[1].toFixed(3)}))*${w[2].toFixed(3)}+uTime*${w[4].toFixed(3)});`).join('');
    const D=WAVES.map(w=>`{vec2 k=vec2(${w[0].toFixed(3)},${w[1].toFixed(3)})*${w[2].toFixed(3)};g+=k*${w[3].toFixed(3)}*cos(dot(p,k)+uTime*${w[4].toFixed(3)});}`).join('');
    const m=new THREE.ShaderMaterial({transparent:true,uniforms:{...skyU,fogD:{value:.00125}},
      vertexShader:`varying vec3 w;varying float dep;uniform float uTime;uniform sampler2D hmap;
      void main(){vec4 q=modelMatrix*vec4(position,1.);vec2 p=q.xz;float ht=texture2D(hmap,p/${WORLD.toFixed(1)}+.5).r*28.-14.;dep=-ht;float h=0.;${W}
      q.y+=h*mix(.12,1.,smoothstep(.5,8.,dep));w=q.xyz;gl_Position=projectionMatrix*viewMatrix*q;}`,
      fragmentShader:`varying vec3 w;varying float dep;uniform float uTime,night,fogD;uniform vec3 top,hor,sunC,sun;uniform sampler2D hmap;
      vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5);}
      float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
      float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
      float vor(vec2 p){vec2 i=floor(p),f=fract(p);float a=8.,b=8.;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(x,y),o=h2(i+g);o=.5+.42*sin(uTime*.9+6.28*o);float d=length(g+o-f);if(d<a){b=a;a=d;}else if(d<b)b=d;}return b-a;}
      void main(){vec2 p=w.xz;float dist=length(cameraPosition-w);float d=-(texture2D(hmap,p/${WORLD.toFixed(1)}+.5).r*28.-14.);
      vec2 g=vec2(0.);${D}
      float nx=n(p*.55+uTime*.55)*.6+n(p*1.7-uTime*.8)*.4-.5,nz=n(p*.55-uTime*.45+40.)*.6+n(p*1.7+uTime*.7+9.)*.4-.5;float nf=1./(1.+dist*.012);vec3 N=normalize(vec3(-g.x*1.3-nx*.5*nf,1.,-g.y*1.3-nz*.5*nf));
      vec3 V=normalize(cameraPosition-w);float day=1.-night*.78;
      vec3 deep=vec3(.018,.2,.4),mid=vec3(.02,.42,.62),shal=vec3(.2,.82,.78);
      vec3 c=mix(shal,mid,smoothstep(.4,4.5,d));c=mix(c,deep,smoothstep(3.5,13.5,d));c+=vec3(.0,.085,.095)*(w.y+.3)+vec3(.02,.16,.14)*smoothstep(.2,1.,w.y)*pow(max(dot(-V,sun)*.5+.5,0.),2.);c*=day*(.72+.28*max(dot(N,sun),0.));
      float fr=pow(1.-max(dot(N,V),0.),4.);c=mix(c,mix(hor,top,.35),fr*.62);
      float near=smoothstep(170.,20.,dist);
      if(near>.01){float v=vor(p*.31+vec2(nx,nz)*.5);float l=smoothstep(.07,.0,v);c+=vec3(.5,.9,1.)*l*near*.075*day*(1.-smoothstep(.0,.7,fr));}
      float crest=smoothstep(.5,.85,w.y+nx*.5)*smoothstep(4.,9.,d);c=mix(c,vec3(.93,.98,1.)*day,crest*.32);
      float sn=n(p*.35+uTime*.2);float band=sin(d*2.6-uTime*1.5+sn*5.);float fo=smoothstep(.62,.8,band)*smoothstep(3.4,.5,d)+smoothstep(.55,.15,d+sn*.4-.1);
      c=mix(c,vec3(.97,1.,1.)*day,clamp(fo,0.,1.)*(.55+.45*smoothstep(.3,.62,n(p*2.4+uTime*.3)))*.9);
      vec3 H=normalize(V+sun);float sp=pow(max(dot(N,H),0.),260.);{vec2 gq=p*2.6+vec2(nx,nz)*3.;float gl=smoothstep(.72,.95,n(gq+uTime*.9)*n(gq*1.7-uTime*1.1)*1.9);float sw=pow(max(dot(N,H),0.),60.);c+=sunC*(sw*.22+gl*sw*2.2*smoothstep(300.,30.,dist)+sp*.35);}
      float f=1.-exp(-pow(dist*fogD,1.6));c=mix(c,hor,f);
      gl_FragColor=vec4(c,mix(.62,.985,max(smoothstep(.2,4.,d),max(f,fo*.8))));}`});
    this.sea=new THREE.Mesh(g,m);this.sea.frustumCulled=false;this.sea.renderOrder=1;scene.add(this.sea)},
  // Tageszeiten: [Zeit, Himmel oben, Horizont, Licht, Lichtstärke, Umgebung, Nacht]
  TOD:[[0,'#2f7fd6','#bfe6f5','#fff0d0',.8,.5,0],[.45,'#2a78d0','#c6e8f2','#ffeecc',.8,.5,0],[.6,'#5a5cae','#ffb070','#ffb060',.78,.46,.08],[.68,'#2b2a66','#d8647a','#ff8a66',.5,.42,.4],[.76,'#0d1640','#27407c','#9fc0ff',.5,.46,1],[.9,'#0d1640','#2b447e','#9fc0ff',.5,.46,1],[.96,'#4a6cc0','#ffc9a0','#ffcf98',.8,.52,.2],[1,'#2f7fd6','#bfe6f5','#fff0d0',.8,.5,0]],
  light(tod){const L=this.TOD;let i=0;while(L[i+1][0]<tod)i++;const a=L[i],b=L[i+1],k=(tod-a[0])/(b[0]-a[0]),q=new THREE.Color();
    skyU.top.value.set(a[1]).lerp(q.set(b[1]),k);skyU.hor.value.set(a[2]).lerp(q.set(b[2]),k);skyU.sunC.value.set(a[3]).lerp(q.set(b[3]),k);
    const nt=skyU.night.value=lerp(a[6],b[6],k),low=tod>.45&&tod<.76?sstep(.45,.68,tod):tod>.9?sstep(1,.92,tod):0;
    SUN.set(lerp(.5,.9,low),lerp(.8,.2,low),.35).normalize();if(nt>.9)SUN.set(-.4,.75,-.45).normalize();skyU.sun.value.copy(SUN);
    this.sun.color.copy(skyU.sunC.value);this.sun.intensity=lerp(a[4],b[4],k);this.hemi.intensity=lerp(a[5],b[5],k);this.hemi.color.copy(skyU.hor.value).lerp(q.set('#fff'),.45);this.fog.color.copy(skyU.hor.value)},
  terrain(I){
    const S=I.r*2.7,N=I.r>50?130:56,g=new THREE.PlaneGeometry(S,S,N,N);g.rotateX(-PI/2);const P=g.attributes.position,c=[],C=new THREE.Color(),q=new THREE.Color(),uv=g.attributes.uv;
    const pal={palm:['#f3dda0','#6fbf4a','#4a9d3f','#a08468'],pine:['#cdbf98','#5c9150','#3d7448','#7f7f80'],cherry:['#f3e0b8','#86c25a','#64a850','#a8928c'],fire:['#6a5a58','#8a7a4c','#6b5a44','#5a4448'],snow:['#d8dfe6','#f4f9ff','#e6f0fb','#8d9db4'],stone:['#d6cbb0','#9aa87c','#83946c','#9b958c'],star:['#fbe9b8','#6fc9a0','#4fae96','#8f7fb0']}[I.t];
    for(let i=0;i<P.count;i++){const x=P.getX(i)+I.x,z=P.getZ(i)+I.z,h=islandH(I,x,z);P.setY(i,h);uv.setXY(i,x/9,z/9);
      const sl=hyp(islandH(I,x+1,z)-h,islandH(I,x,z+1)-h),n=fbm(x/9,z/9);
      C.set(pal[0]);C.lerp(q.set(pal[1]),sstep(1.2,2,h+n));C.lerp(q.set(pal[2]),sstep(.42,.62,fbm(x/22+3,z/22))*sstep(1.5,2.4,h));C.lerp(q.set(pal[3]),sstep(.62,1.05,sl+n*.2));
      if(I.t!=='fire'&&h>30)C.lerp(q.set('#f7fbff'),sstep(33,40,h+n*6)*sstep(2,1,sl));
      if(I.t==='fire'&&hyp(x-I.x-I.m[0],z-I.z-I.m[1])<I.m[2]*.24&&I.r>50)C.lerp(q.set('#2c1c22'),.8);
      for(const f of I.flats){const d=hyp(x-f.x,z-f.z)/f.r;if(d<1.15)C.lerp(q.set(I.t==='snow'?'#dfe7ee':f===I.f?'#c9b48c':'#d3b27c'),sstep(1.1,.7,d+(n-.5)*.6)*.8)}
      if(h<0)C.lerp(q.set('#2f8f94'),sstep(0,-6,h)*.7);C.multiplyScalar(.93+n*.14);c.push(C.r,C.g,C.b)}
    g.setAttribute('color',new THREE.Float32BufferAttribute(c,3));g.computeVertexNormals();
    this.tmat??=new THREE.MeshLambertMaterial({vertexColors:true,map:canvasTex(256,256,(x,w)=>{x.fillStyle='#f2f2f2';x.fillRect(0,0,w,w);for(let i=0;i<1500;i++){const v=rnd(205,255)|0;x.fillStyle=`rgba(${v},${v},${v},.5)`;const a=rnd(w),b=rnd(w),l=rnd(3,11);for(const ox of[0,-w,w])x.fillRect(a+ox,b,l,rnd(1,3))}for(let i=0;i<70;i++){x.fillStyle='#00000012';x.beginPath();x.arc(rnd(12,w-12),rnd(12,w-12),rnd(2,9),0,7);x.fill()}},true)});
    if(!this.tmat.pat){this.tmat.pat=1;this.tmat.onBeforeCompile=q=>{q.vertexShader='varying vec3 wp;varying vec3 wn;\n'+q.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nwp=(modelMatrix*vec4(position,1.)).xyz;wn=normal;');
      q.fragmentShader=`varying vec3 wp;varying vec3 wn;float th(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}float tn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(th(i),th(i+vec2(1,0)),f.x),mix(th(i+vec2(0,1)),th(i+1.),f.x),f.y);}\n`+q.fragmentShader.replace('#include <color_fragment>',`#include <color_fragment>
      {float st=smoothstep(.82,.6,wn.y),far=1./(1.+length(vViewPosition)*.02);float a=tn(wp.xz*.55)*.55+tn(wp.xz*2.3)*.3+tn(wp.xz*8.)*.15;
      float gr=smoothstep(.03,.12,diffuseColor.g-max(diffuseColor.r,diffuseColor.b));diffuseColor.rgb*=1.+(a-.5)*mix(.16,.42,gr);diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(1.16,1.06,.72),gr*smoothstep(.5,.75,tn(wp.xz*.13)));
      vec2 rk=vec2((wp.x+wp.z)*.35,wp.y*1.5+tn(wp.xz*.4)*2.6);float b=tn(rk)*.6+tn(rk*vec2(2.6,2.2))*.4;float cr=smoothstep(.08,.0,abs(b-.48));diffuseColor.rgb*=mix(1.,.72+b*.62-cr*.24,st);
      float sand=(1.-gr)*(1.-st)*smoothstep(3.2,1.,wp.y);diffuseColor.rgb*=1.+sand*sin(wp.x*2.1+wp.z*1.4+tn(wp.xz*.5)*7.)*.045*far;
      diffuseColor.rgb*=mix(1.,.74,smoothstep(.75,.15,wp.y)*step(0.,wp.y)*(1.-gr));}`)}}
    const m=new THREE.Mesh(g,this.tmat);m.position.set(I.x,0,I.z);m.receiveShadow=true;m.updateMatrix();m.matrixAutoUpdate=false;this.group.add(m)},
  plants(){
    if(this.PG)return this.PG;const R=seeded(5),G={};
    let b=new Builder();for(let i=0;i<7;i++){const t=i/7;b.add(cyl(.17-.012*i,.22-.012*i,1.05,7),i%2?'#9a7448':'#87633d',{p:[t*t*1.5,.5+i*.92,0],r:[0,0,-t*.38]})}
    for(let i=0;i<13;i++){const a=i*2.4,up=i>8?.55:0,l=3.4+(i%3)*.35,F=new THREE.PlaneGeometry(1.75,l,2,7);F.translate(0,l/2,0);const p=F.attributes.position;for(let k=0;k<p.count;k++){const y=p.getY(k)/l,x=p.getX(k);p.setXYZ(k,x,sin(y*2.2)*(.75+up)-y*y*(1.55-up)-Math.abs(x)*.28,y*l*(.9-up*.4))}F.computeVertexNormals();b.add(F,['#5cb84a','#47a544','#74c455'][i%3],{p:[1.5,6.6,0],r:[0,a,0],uv:[.515,.5,.22,.5]})}
    for(let i=0;i<4;i++)b.add(sph(.17,7,5),'#6b4326',{p:[1.5+cos(i*1.6)*.25,6.4,sin(i*1.6)*.25]});G.palm=b.build();
const pine=(tr,cs,snow)=>{const b=new Builder();b.add(cyl(.05,.3,8,7),tr,{p:[0,4,0]});for(let r=0;r<10;r++){const y=1.5+r*.72,L=2.35*(1-r/11.5),n=r>7?5:8;for(let i=0;i<n;i++){const a=i/n*2*PI+r*.7,F=new THREE.PlaneGeometry(L*.95,L*1.15,1,2);F.translate(0,L*.56,0);b.add(F,snow&&i%2?'#f4faff':cs[(i+r)%cs.length],{p:[0,y+(snow&&i%2?.06:0),0],r:[1.95,0,0],uv:[.755,.5,.22,.5],n:[0,y-1.6,0],f:null,ry:a})}}b.add(cone(.3,1.2,7),snow?'#f4faff':cs[0],{p:[0,8.6,0]});return b.build()};
    G.pine=pine('#6a4a34',['#2f7048','#3d8452','#27613f']);G.snow=pine('#5c4334',['#33685a','#2c5c50'],1);
    const blob=(c1,c2,tr,fl)=>{const b=new Builder();b.add(cyl(.2,.42,2.8,7),tr,{p:[0,1.3,0],r:[0,0,.08]});b.add(cyl(.1,.18,1.8,6),tr,{p:[.6,2.9,0],r:[0,0,-.7]});b.add(cyl(.1,.18,1.8,6),tr,{p:[-.6,2.9,.2],r:[.2,0,.7]});
      for(let i=0;i<7;i++){const a=i*2.4,r=i<1?0:1.25;b.add(ico(.95,1),new THREE.Color(c2).multiplyScalar(.72),{p:[cos(a)*r,4.1+R()*.9+(i<1?.6:0),sin(a)*r],n:[0,3.2,0]})}
      for(let i=0;i<62;i++){const y=1-2*(i+.5)/62,q=Math.sqrt(1-y*y),a=i*2.4,rr=.8+R()*.32,s=1.5+R()*.7,p=[cos(a)*q*2.25*rr,4.5+y*1.6*rr,sin(a)*q*2.25*rr];b.add(new THREE.PlaneGeometry(s,s),new THREE.Color(i%3?c1:c2).multiplyScalar(.8+.2*(y+1)/1.6),{p,r:[R()*6,R()*6,R()*6],uv:[0.02,fl?.02:.52,.46,.46],n:[0,3.6,0]})}return b.build()};
    G.cherry=blob('#ffc4d8','#ff9cbe','#5a3a3a',1);G.star=blob('#a4ecff','#ffe28a','#7a6aa8',1);G.stone=blob('#6f9a52','#86ae5e','#6a5140');
    b=new Builder();b.add(cyl(.12,.3,3.6,6),'#3a2a2c',{p:[0,1.7,0],r:[0,0,.1]});for(let i=0;i<5;i++)b.add(cyl(.04,.11,1.8,5),'#3a2a2c',{p:[cos(i*2.4)*.55,2.4+i*.35,sin(i*2.4)*.55],r:[sin(i*2.4)*.9,0,-cos(i*2.4)*.9]});G.fire=b.build();
    b=new Builder();b.add(ico(1,1),'#fff',{ao:.35,f:v=>{v.multiplyScalar(.75+noise(v.x*2.3+9,v.y*2+v.z*3)*.5);v.y*=.72}});G.rock=b.build();
    b=new Builder();for(let i=0;i<7;i++){const a=i*.9,F=new THREE.BufferGeometry();F.setAttribute('position',new THREE.Float32BufferAttribute([-.05,0,0,.05,0,0,-.03,.32,.06,.03,.32,.06,0,.62,.2],3));F.setIndex([0,1,2,2,1,3,2,3,4]);F.setAttribute('normal',new THREE.Float32BufferAttribute([0,1,.2,0,1,.2,0,1,.2,0,1,.2,0,1,.2],3));b.add(F,'#fff',{r:[0,a,0],p:[cos(a)*.13,0,sin(a)*.13],s:.7+R()*.6,ao:.38})}G.grass=b.build();
    b=new Builder();b.add(cyl(.018,.018,.4,4),'#4f9a44',{p:[0,.2,0]});for(let i=0;i<5;i++)b.add(sph(.075,5,4),'#fff',{p:[cos(i*1.26)*.09,.42,sin(i*1.26)*.09],s:[1,.5,1]});b.add(sph(.05,5,4),'#ffd23f',{p:[0,.44,0]});G.flower=b.build();
    b=new Builder();b.add(ico(.55,1),'#8f8f8f',{p:[0,.35,0],n:[0,-.3,0]});for(let i=0;i<20;i++){const a=i*2.4,y=R(),q=Math.sqrt(1-y*y*.8);b.add(new THREE.PlaneGeometry(.95,.95),i%2?'#fff':'#dcdcdc',{p:[cos(a)*q*.62,.25+y*.6,sin(a)*q*.62],r:[R()*6,R()*6,R()*6],uv:[.02,.52,.46,.46],n:[0,-.3,0]})}G.bush=b.build();
    return this.PG=G},
  vegetation(I){
    const G=this.plants(),R=seeded(I.id*77+3),grp=new THREE.Group(),M=new THREE.Matrix4(),Q=new THREE.Quaternion(),E=new THREE.Euler(),C=new THREE.Color();
    this.wm??={tree:windy(.0035,{map:leafTex(),alphaTest:.45}),bush:windy(.05,{map:leafTex(),alphaTest:.45}),grass:windy(.35),rock:MAT.solid};
    const put=(g,mat,n,test,sc,cols,solid,cast)=>{const o=new THREE.InstancedMesh(g,mat,n);let k=0;
      for(let t=0;t<n*14&&k<n;t++){const a=R()*2*PI,d=Math.sqrt(R())*I.r*1.05,x=I.x+cos(a)*d,z=I.z+sin(a)*d,h=islandH(I,x,z),sl=hyp(islandH(I,x+1,z)-h,islandH(I,x,z+1)-h);
        if(!test(h,sl,x,z))continue;const s=lerp(sc[0],sc[1],R());E.set(0,R()*6.3,0);M.compose(V3(x,h-.06,z),Q.setFromEuler(E),V3(s,s*lerp(.9,1.15,R()),s));o.setMatrixAt(k,M);
        o.setColorAt(k,C.set(cols[Math.floor(R()*cols.length)]).multiplyScalar(.9+R()*.18));if(solid)I.circles.push([x,z,solid*s]);k++}
      o.count=k;o.frustumCulled=false;o.castShadow=!!cast;o.receiveShadow=true;grp.add(o)};
    const free=(x,z,m=1)=>I.flats.every(f=>hyp(x-f.x,z-f.z)>f.r*m)&&hyp(x-I.x,z-I.z)>0,q=I.r*I.r/10000,small=I.r<50;
    const tg=I.t;put(G[tg],this.wm.tree,(tg==='fire'?30:tg==='stone'?40:75)*q+(small?6:0)|0,(h,s,x,z)=>h>(tg==='palm'?.9:1.9)&&h<26&&s<.75&&free(x,z,1.02),[.85,1.4],['#fff','#f4ffe8','#fff4e4'],.4,1);
    put(G.rock,this.wm.rock,46*q+4|0,(h,s,x,z)=>h>-1.5&&free(x,z,1.05),[.4,2.1],tg==='fire'?['#5c4a50','#4a3c44']:tg==='snow'?['#a8b8cc','#dce8f4']:tg==='star'?['#a898cc','#8fb8d0']:['#a49a92','#8e8c90'],.8,1);
    const gr={palm:['#7fd050','#66bd48'],pine:['#6aa258','#557f4a'],cherry:['#9ad464','#7cc258'],snow:['#cfe0ee','#b4d0de'],stone:['#a4b67c','#8ea56c'],star:['#7ce0c0','#b0f0c8'],fire:['#a08850','#86703e']}[tg];
    put(G.grass,this.wm.grass,(World.low?2200:5600)*q|0,(h,s,x,z)=>h>1.8&&h<24&&s<.7&&free(x,z,.98)&&fbm(x/10,z/10)>.36,[.75,1.75],gr);
    if(tg!=='fire')put(G.flower,this.wm.grass,420*q|0,(h,s,x,z)=>h>1.9&&h<20&&s<.6&&free(x,z)&&fbm(x/8+9,z/8)>.55,[.8,1.4],['#fff','#ff9ab4','#ffe066','#b8a0ff']);
    put(G.bush,this.wm.bush,85*q|0,(h,s,x,z)=>h>2&&h<24&&s<.7&&free(x,z,1.03),[.7,1.5],gr,0,1);
    this.group.add(grp);I.veg=grp},
  house(B,I,x,z,ry,wall,roof,snow){const y=ground(x,z)-.1;B.at(x,y,z,ry);
    B.add(box(6.4,.6,5.4),'#8b8078',{p:[0,.2,0]}).add(box(6,3.2,5),wall,{p:[0,2,0],ao:.22});
    for(const a of[-3,3])for(const b of[-2.5,2.5])B.add(box(.28,3.3,.28),'#6b4630',{p:[a,2,b]});
    for(const b of[-2.52,2.52])B.add(box(6.2,.22,.2),'#6b4630',{p:[0,3.5,b]}).add(box(6.2,.2,.18),'#6b4630',{p:[0,1.9,b*1.002]});
    const F=geo('gable',()=>{const s=new THREE.Shape([[-2.5,0],[2.5,0],[0,2.1]].map(p=>new THREE.Vector2(...p)));const g=new THREE.ExtrudeGeometry(s,{depth:6,bevelEnabled:false});g.translate(0,0,-3);g.rotateY(PI/2);return g});B.add(F,wall,{p:[0,3.55,0]});
    for(const s of[1,-1]){B.add(box(7.1,.2,3.75),roof,{p:[0,4.52,s*1.42],r:[s*.7,0,0]});for(let i=0;i<5;i++)B.add(box(7.16,.09,.12),snow?'#fff':'#5a343a',{p:[0,3.55+i*.5,s*(2.72-i*.59)],r:[s*.7,0,0]})}
    B.add(box(7.2,.24,.34),snow?'#fff':'#7a3528',{p:[0,5.68,0]}).add(box(.75,1.7,.75),'#9a8478',{p:[1.9,5.4,-.9]}).add(box(.95,.2,.95),'#6f5f58',{p:[1.9,6.25,-.9]});
    B.add(box(1.25,2.15,.14),'#70452c',{p:[0,1.45,2.55]}).add(box(1.5,.18,.24),'#50301e',{p:[0,2.6,2.58]}).add(sph(.07,6,5),'#ffcf4a',{p:[.4,1.45,2.66]}).add(box(1.6,.2,.8),'#8b8078',{p:[0,.35,3]});
    for(const a of[-1.95,1.95]){B.add(box(1,1.05,.1),'#ffe9a0',{p:[a,2.3,2.53]}).add(box(1.15,.12,.16),'#6b4630',{p:[a,2.86,2.56]}).add(box(.08,1.05,.14),'#6b4630',{p:[a,2.3,2.56]}).add(box(1.05,.08,.14),'#6b4630',{p:[a,2.3,2.56]});
      for(const s of[-1,1])B.add(box(.34,1.1,.09),roof,{p:[a+s*.72,2.3,2.57]});B.add(box(1.15,.24,.3),'#6b4630',{p:[a,1.62,2.66]});for(let i=0;i<4;i++)B.add(ico(.13,0),['#ff6a7a','#ffd84a','#fff'][i%3],{p:[a-.4+i*.27,1.82,2.68]})}
    I.circles.push([x,z,3.3],[x+cos(ry)*1.7,z-sin(ry)*1.7,2.7],[x-cos(ry)*1.7,z+sin(ry)*1.7,2.7])},
  prop(B,I,k,x,z,ry=0){const y=ground(x,z);B.at(x,y,z,ry);
    if(k==='barrel'){B.add(tube([[0,.3],[.45,.4],[.9,.3],[.9,0]],12),'#9a6438',{ao:.3});for(const h of[.2,.7])B.add(cyl(.39,.39,.07,12),'#4a4448',{p:[0,h,0]});I.circles.push([x,z,.45])}
    if(k==='crate'){B.add(box(1,1,1),'#b98850',{p:[0,.5,0],ao:.25});for(const a of[-.46,.46])for(const b of[-.51,.51]){B.add(box(.12,1.02,.06),'#7c5432',{p:[a,.5,b]});B.add(box(1.02,.12,.06),'#7c5432',{p:[0,.5+a,b]});B.add(box(.06,1.02,.12),'#7c5432',{p:[b,.5,a]})}I.circles.push([x,z,.75])}
    if(k==='tent'){B.add(cone(2.5,3.1,6),'#6d6a42',{p:[0,1.55,0],ao:.35}).add(cone(1.1,2.3,3),'#2a2420',{p:[0,1.05,1.32],r:[.2,PI,0]}).add(cyl(.06,.06,3.7,5),'#5a3c26',{p:[0,1.85,0]}).add(cone(.3,.5,4),'#c23a2c',{p:[.2,3.5,0],r:[0,0,-1.5]});I.circles.push([x,z,2.1])}
    if(k==='fire'){for(let i=0;i<8;i++)B.add(ico(.22,0),'#8a8580',{p:[cos(i*.785)*.8,.1,sin(i*.785)*.8]});for(let i=0;i<3;i++)B.add(cyl(.1,.12,1.2,6),'#50301e',{p:[0,.2,0],r:[1.35,i*1.05,0]});(I.fires??=[]).push(V3(x,y+.3,z));I.circles.push([x,z,.8])}
    if(k==='lamp'){B.add(cyl(.07,.1,3,6),'#3a3440',{p:[0,1.5,0]}).add(box(.4,.5,.4),'#ffe49a',{p:[0,3.1,0]}).add(cone(.38,.3,4),'#3a3440',{p:[0,3.5,0],r:[0,.78,0]});I.circles.push([x,z,.25])}
    if(k==='stall'){B.add(box(3.4,1,1.2),'#a3683a',{p:[0,.5,0],ao:.3});for(const a of[-1.6,1.6])B.add(cyl(.07,.07,2.9,6),'#6b4630',{p:[a,1.45,.5]}).add(cyl(.07,.07,3.3,6),'#6b4630',{p:[a,1.6,-1]});for(let i=0;i<7;i++)B.add(box(.53,.08,2.3),i%2?'#fff4e0':'#d8412f',{p:[-1.59+i*.53,3,-.1],r:[.24,0,0]});for(let i=0;i<14;i++)B.add(sph(.15,7,6),['#ff9a2e','#e33b3b','#8ccf3e','#b56be0'][i%4],{p:[-1.4+(i%7)*.45,1.1+(i>6?.06:0),-.2+(i>6?.35:0)]});I.circles.push([x-1,z,1],[x+1,z,1])}
    if(k==='gun'){B.add(cyl(.2,.3,1.9,10),'#3a3a44',{p:[0,.8,.3],r:[1.45,0,0]}).add(cyl(.3,.3,.14,10),'#55555f',{p:[0,.92,1.2],r:[1.45,0,0]}).add(box(.7,.5,1.2),'#7c5432',{p:[0,.45,0]});for(const a of[-.45,.45])B.add(cyl(.36,.36,.12,10),'#5a3c26',{p:[a,.36,.1],r:[0,0,PI/2]});I.circles.push([x,z,.8])}},
  fort(B,I){const f=I.f,R=f.r*.74,big=f.r>35,wc=big?'#dcd6cc':'#cfc8bc',gate=Math.atan2(f.x-I.x-I.m[0],f.z-I.z-I.m[1]);f.gate=gate;const n=16;
    for(let i=0;i<n;i++){const a=gate+(i+.5)/n*2*PI,g=i===0||i===n-1,x=f.x+sin(a)*R,z=f.z+cos(a)*R;if(g)continue;const w=2*R*Math.tan(PI/n)+.35;
      B.at(x,f.h-.6,z,a).add(box(w,5.4,1.7),wc,{p:[0,2.6,0],ao:.28}).add(box(w,.4,2.1),'#8e98a8',{p:[0,5.3,0]}).add(box(w,.5,1.9),'#9a948c',{p:[0,.3,0]});
      for(let k=0;k<4;k++)B.add(box(w/6,.8,.5),wc,{p:[(k-1.5)*w/4,5.85,.75]});for(let k=0;k<7;k++)B.add(box(.9,.38,.06),'#bdb5a8',{p:[(hash2(i,k)-.5)*w*.8,1+hash2(k,i)*3.6,.87*(k%2?1:-1)]});
      if(i%3===1)B.add(box(1.8,2.6,.08),'#2f5fae',{p:[0,3.4,.9]}).add(tor(.42,.08,5,12),'#fff',{p:[0,3.2,.95]}).add(box(.12,1.3,.06),'#fff',{p:[0,3.6,.96]});
      for(let k=-2;k<3;k++)I.circles.push([x+cos(a)*k*w/5,z-sin(a)*k*w/5,1.25])}
    for(const s of[-1,1]){const a=gate+s*2/n*PI*1.02,x=f.x+sin(a)*R,z=f.z+cos(a)*R;B.at(x,f.h-.6,z,a).add(tube([[0,2.5],[.6,2.1],[8,1.9],[8.2,2.4],[9.2,2.4],[9.2,0]],14),wc,{ao:.25}).add(cone(2.7,3,14),'#2f5fae',{p:[0,10.6,0]}).add(sph(.25,8,6),'#ffd04a',{p:[0,12.2,0]}).add(box(.6,1.3,.1),'#28324a',{p:[0,5.6,1.98]});I.circles.push([x,z,2.5])}
    const ka=gate+PI,kx=f.x+sin(ka)*R*.62,kz=f.z+cos(ka)*R*.62,s=big?1.35:1;B.at(kx,f.h-.3,kz,gate,s);f.keep=[kx,kz];
    B.add(box(11,1,7.5),'#a49c90',{p:[0,.4,0]}).add(box(10,7,6.5),'#f0ebe0',{p:[0,4,0],ao:.2}).add(box(10.8,.5,7.3),'#2f5fae',{p:[0,7.6,0]}).add(box(6.4,3.6,4.6),'#f0ebe0',{p:[0,9.4,0],ao:.12}).add(cyl(.2,4.6,2.8,4),'#2f5fae',{p:[0,12.6,0],r:[0,PI/4,0],s:[1,1,.78]});
    B.add(box(2.2,3.4,.2),'#5a3c2a',{p:[0,2.4,3.3]}).add(tor(1.15,.16,6,12,PI),'#ffd04a',{p:[0,4,3.36]});for(const a of[-3.4,3.4])for(const h of[2.6,5.5])B.add(box(1.1,1.5,.12),'#38507c',{p:[a,h,3.28]}).add(box(1.3,.16,.2),'#ffd04a',{p:[a,h+.84,3.3]});
    for(const a of[-1.7,1.7])B.add(cyl(.32,.38,5.2,10),'#fff',{p:[a,3.3,3.9]});B.add(box(4.8,.5,1.5),'#2f5fae',{p:[0,6,3.9]}).add(cyl(.9,.9,.14,20),'#2f5fae',{p:[0,9.6,2.36],r:[PI/2,0,0]}).add(tor(.38,.08,5,14),'#fff',{p:[0,9.3,2.46]}).add(box(.12,1.1,.08),'#fff',{p:[0,9.7,2.46]});
    B.add(cyl(.09,.12,6,6),'#e8e2d8',{p:[0,16,0]});for(const a of[-3.6,-1.3,1.3,3.6])I.circles.push([kx+cos(gate)*a*s,kz-sin(gate)*a*s,4*s]);
    this.flag(kx,f.h-.3+17.8*s,kz,'marine',1.5*s);const at=(r,a)=>[f.x+sin(gate+a)*R*r,f.z+cos(gate+a)*R*r];
    [[.78,1.2,'crate'],[.72,1.33,'crate'],[.78,-1.2,'barrel'],[.72,-1.3,'barrel'],[.78,-1.42,'barrel'],[.8,.75,'gun'],[.8,-.75,'gun'],[.8,1.9,'crate'],[1.25,.3,'gun'],[1.25,-.3,'gun'],[.85,2.2,'lamp'],[.85,-2.2,'lamp']].forEach(([r,a,k])=>this.prop(B,I,k,...at(r,a),gate+a*(k==='gun'?1:0)))},
  flag(x,y,z,k,s){const g=new THREE.PlaneGeometry(3,1.9,10,4);g.translate(1.5,0,0);const m=new THREE.Mesh(g,flagMat(k));m.position.set(x,y,z);m.scale.setScalar(s);this.group.add(m)},
  village(B,I){const v=I.v,a0=Math.atan2(v.x-I.x,v.z-I.z),W={palm:['#fff0d2','#f7d8b0','#d8efe4'],pine:['#d8cbb4','#c4b8a4'],cherry:['#fff6ea','#ffe4e0'],fire:['#d8b090','#c89c80'],snow:['#c9a888','#b89878']}[I.t],F={palm:['#e0573c','#3a86b8','#e8963a'],pine:['#4a6470','#7a4a3c'],cherry:['#5a4a78','#a83c50'],fire:['#5c3a3c','#8a3a2c'],snow:['#dfeaf6','#eef5ff']}[I.t];
    v.a=a0;const n=v.r>22?6:4;
    for(let i=0;i<n;i++){const a=a0+PI*.42+(i/(n-1))*PI*1.16,x=v.x+sin(a)*v.r*.72,z=v.z+cos(a)*v.r*.72;this.house(B,I,x,z,a+PI,W[i%W.length],F[i%F.length],I.t==='snow')}
    B.at(v.x,v.h-.1,v.z);B.add(cyl(1.5,1.6,1,14),'#a49a90',{p:[0,.5,0],ao:.3}).add(cyl(1.2,1.2,.1,14),'#3aa8c8',{p:[0,.97,0]});for(const s of[-1.3,1.3])B.add(box(.2,2.6,.2),'#6b4630',{p:[s,1.8,0]});B.add(cone(2.1,1.1,4),F[0],{p:[0,3.5,0],r:[0,PI/4,0]});I.circles.push([v.x,v.z,1.8]);
    const at=(r,a)=>[v.x+sin(a0+a)*v.r*r,v.z+cos(a0+a)*v.r*r];v.shop=at(.5,.95);this.prop(B,I,'stall',...at(.55,1.05),a0+1.05+PI);
    [[.75,.5,'lamp'],[.75,-.5,'lamp'],[.6,-1.1,'barrel'],[.66,-1.02,'barrel'],[.6,-.95,'crate'],[.42,2.6,'lamp']].forEach(([r,a,k])=>this.prop(B,I,k,...at(r,a)));
    this.dock(B,I,a0,v)},
  // Steg vom Ufer ins Wasser
  dock(B,I,a,from){let d=0,x,z;do{d+=.5;x=from.x+sin(a)*d;z=from.z+cos(a)*d}while(islandH(I,x,z)>.9&&d<150);const l=24;x-=sin(a)*4;z-=cos(a)*4;B.at(x,0,z,a);
    for(let i=0;i<l/.62;i++)B.add(box(3.4+hash2(i,1)*.3,.16,.54),['#b0855a','#a27a52','#bd9164'][i%3],{p:[0,1.5,i*.62],r:[0,(hash2(i,4)-.5)*.05,0]});
    for(let i=0;i<7;i++)for(const s of[-1.75,1.75])B.add(cyl(.17,.2,6.5,7),'#6b4a34',{p:[s,-.9,i*3.9]}).add(cyl(.22,.22,.12,7),'#e8dcc4',{p:[s,2.35,i*3.9]});
    for(const s of[-1.75,1.75])B.add(box(.09,.09,l),'#d9c49a',{p:[s,2.15,l/2-.3]});
    I.plat.push({x,z,s:sin(a),c:cos(a),l,w:1.8,h:1.58});I.dock={x:x+sin(a)*(l-3)+cos(a)*6.2,z:z+cos(a)*(l-3)-sin(a)*6.2,a,px:x+sin(a)*(l-5),pz:z+cos(a)*(l-5)}},
  camp(B,I){const c=I.c;[[0,0,'fire'],[.7,.6,'tent'],[.75,2.4,'tent'],[.7,4.1,'tent'],[.5,3.2,'crate'],[.62,5.2,'barrel'],[.68,1.5,'barrel']].forEach(([r,a,k])=>this.prop(B,I,k,c.x+sin(a)*c.r*r,c.z+cos(a)*c.r*r,k==='tent'?a+PI:a))},
  special(B,I){
    if(I.t==='star'){// Tempel mit dem Erbe des Piratenkönigs
      let{x,z}=I.p;const y=I.temple=islandH(I,x,z)+.2;I.flat=[x,z];B.at(x,y,z);for(let i=0;i<3;i++)B.add(cyl(11-i*1.6,11.5-i*1.6,.5,20),i%2?'#b8a8d8':'#d8ccec',{p:[0,-.5+i*.4-.4,0]});
      for(let i=0;i<8;i++){const a=i*PI/4+.39;B.add(cyl(.55,.7,7,10),'#efe6ff',{p:[sin(a)*7,3.2,cos(a)*7],ao:.25}).add(box(1.7,.5,1.7),'#ffd86a',{p:[sin(a)*7,6.9,cos(a)*7]});I.circles.push([x+sin(a)*7,z+cos(a)*7,.9])}
      B.add(tor(7,.45,6,32),'#ffd86a',{p:[0,7.4,0],r:[PI/2,0,0]});for(let i=0;i<46;i++)B.add(i%5?cyl(.13,.13,.04,8):ico(.2,0),i%5?'#ffcf3f':['#ff4a6a','#4ad0ff','#6aff9a'][i%3],{p:[cos(i*2.4)*(1.2+i*.045),.18+hash2(i,2)*.1,sin(i*2.4)*(1.2+i*.045)],r:[hash2(i,3),0,hash2(i,5)]});
      I.plat.push({x,z:z-9,s:0,c:1,l:18,w:8.5,h:y+.12})}
    if(I.t==='fire'&&I.r>50){const x=I.x+I.m[0],z=I.z+I.m[1],m=new THREE.Mesh(new THREE.CircleGeometry(13,24),new THREE.MeshBasicMaterial({color:'#ff6a1c'}));m.rotation.x=-PI/2;m.position.set(x,I.m[3]*.56,z);this.group.add(m);I.crater=m.position}
    if(I.t==='cherry'){const a=I.v.a,x=I.v.x+sin(a)*I.v.r*.95,z=I.v.z+cos(a)*I.v.r*.95;B.at(x,ground(x,z)-.2,z,a);for(const s of[-2.4,2.4])B.add(cyl(.26,.32,5.4,10),'#d8412f',{p:[s,2.7,0]});B.add(box(7.4,.42,.6),'#d8412f',{p:[0,5.5,0]}).add(box(8,.25,.8),'#3a2a34',{p:[0,5.8,0]}).add(box(5.4,.3,.4),'#d8412f',{p:[0,4.4,0]});for(const s of[-2.4,2.4])I.circles.push([x+cos(a)*s,z-sin(a)*s,.4])}},
  build(I){this.terrain(I);const B=new Builder();if(I.v)this.village(B,I);if(I.f){this.fort(B,I);if(!I.v){const a=I.f.gate;this.dock(B,I,a,{x:I.f.x+sin(a)*I.f.r,z:I.f.z+cos(a)*I.f.r})}}if(I.c)this.camp(B,I);this.special(B,I);this.vegetation(I);
    if(B.p.length){const m=new THREE.Mesh(B.build(),MAT.solid);m.castShadow=m.receiveShadow=true;this.group.add(m);I.built=m}},
  update(p,cam){this.sea.position.set(p.x,0,p.z);for(const I of ISL){const d=hyp(cam.x-I.x,cam.z-I.z)-I.r;I.veg.visible=d<230;if(I.built)I.built.visible=d<700;
      if(d<120){if(I.fires&&Math.random()<.6)for(const f of I.fires)FX.p(f,V3(rnd(-.4,.4),rnd(1.4,2.8),rnd(-.4,.4)),{c:pick(['#ff7a1c','#ffc03a','#ff4a1c']),s:rnd(.4,.9),l:.6,add:1});
        const amb={cherry:['#ffc2d8',.35],snow:['#ffffff',.6],star:['#ffe89a',.3],fire:['#ff8a3a',.25]}[I.t];if(amb&&Math.random()<amb[1]*1.4)FX.p(V3(p.x+rnd(-24,24),p.y+rnd(2,13),p.z+rnd(-24,24)),V3(rnd(-1.4,.2),I.t==='fire'||I.t==='star'?.7:-1.3,rnd(-.6,.6)),{c:amb[0],s:.17,l:5,add:I.t==='star'||I.t==='fire'?1:0})}
      if(I.crater&&d<420&&Math.random()<.16)FX.p(I.crater.clone().add(V3(rnd(-6,6),3,rnd(-6,6))),V3(1.5,rnd(4,7),0),{c:pick(['#4a3a42','#6a525a']),s:11,l:6,grow:1.6,a:.5})}}
};
