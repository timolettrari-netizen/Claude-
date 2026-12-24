// Nachbearbeitung: Umgebungsschatten, Leuchten, Sonnenstrahlen, Farbstimmung
const Post={on:true,
  init(R){this.R=R;const v='varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}',M=(f,un)=>new THREE.ShaderMaterial({vertexShader:v,fragmentShader:'varying vec2 u;\n'+f,uniforms:Object.fromEntries(Object.entries(un).map(([k,x])=>[k,{value:x}])),depthTest:false,depthWrite:false});
    this.cam=new THREE.OrthographicCamera(-1,1,1,-1,0,1);this.q=new THREE.Mesh(new THREE.PlaneGeometry(2,2),null);this.q.frustumCulled=false;this.sc=new THREE.Scene();this.sc.add(this.q);
    this.bright=M('uniform sampler2D t;uniform vec2 px;void main(){vec3 c=vec3(0.);for(int i=0;i<4;i++){vec2 o=vec2(i<2?-1.:1.,(i==0||i==2)?-1.:1.);c+=min(texture2D(t,u+o*px).rgb,vec3(4.));}c*=.25;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(.86,1.35,l),1.);}',{t:null,px:new THREE.Vector2()});
    this.blur=M('uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,u).rgb*.227;c+=(texture2D(t,u+d*1.385).rgb+texture2D(t,u-d*1.385).rgb)*.316;c+=(texture2D(t,u+d*3.231).rgb+texture2D(t,u-d*3.231).rgb)*.0703;gl_FragColor=vec4(c,1.);}',{t:null,d:new THREE.Vector2()});
    // Strahlen: nur freier Himmel in Sonnennähe leuchtet, radial verwischt
    this.rays=M('uniform sampler2D dep;uniform vec2 s;uniform float a,asp;void main(){vec2 d=(s-u)/18.*.85;vec2 p=u;float r=0.,w=1.;for(int i=0;i<18;i++){p+=d;float sky=step(.99995,texture2D(dep,p).r);vec2 q=(p-s)*vec2(asp,1.);r+=sky*w*smoothstep(.42,.0,length(q));w*=.94;}gl_FragColor=vec4(vec3(r/11.*a),1.);}',{dep:null,s:new THREE.Vector2(),a:0,asp:1});
    this.fin=M(`uniform sampler2D t,b1,b2,ry,dep;uniform vec2 px;uniform float n,f,night;uniform vec3 sunC;
    float iz(vec2 p){float d=texture2D(dep,p).r;return (f-d*(f-n))/(n*f);}
    void main(){vec3 c=min(texture2D(t,u).rgb,vec3(3.));float a=iz(u),z=1./a,ao=0.;
    if(z<75.){float r=.5236*fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.00584))));for(int i=0;i<6;i++){float g=r+float(i)*.5236,k=(float(i)+1.)/6.;vec2 o=vec2(cos(g),sin(g))*k*vec2(px.x/px.y,1.)*min(.42/z,.05);float dz=z-2./(iz(u+o)+iz(u-o));ao+=smoothstep(.015,.3,dz)*smoothstep(1.9,.7,dz);}ao*=smoothstep(75.,30.,z)/6.;}
    c*=mix(vec3(1.),vec3(.4,.36,.5),clamp(ao*.95,0.,1.));
    c+=texture2D(b1,u).rgb*.3+texture2D(b2,u).rgb*.42;c+=sunC*texture2D(ry,u).r;
    float l=dot(c,vec3(.3,.59,.11));c=mix(vec3(l),c,1.12);c=c*(1.+c*.16)/(1.+c*.27);c=clamp(c*1.1,0.,1.);c=mix(c,c*c*(3.-2.*c),.3);c+=(1.-l)*vec3(.0,.004,.016);
    vec2 q=u-.5;c*=1.-dot(q,q)*.42;gl_FragColor=vec4(clamp(c,0.,1.),1.);}`,{t:null,b1:null,b2:null,ry:null,dep:null,px:new THREE.Vector2(),n:.3,f:2600,night:0,sunC:new THREE.Color()})},
  size(w,h){for(const k of['a','b','c','d','e','r'])this[k]?.dispose();const T=(w,h,o={})=>new THREE.WebGLRenderTarget(Math.max(2,w|0),Math.max(2,h|0),{type:THREE.HalfFloatType,depthBuffer:false,...o});this.a=T(w,h,{depthBuffer:true,samples:4});this.a.depthTexture=new THREE.DepthTexture(w|0,h|0,THREE.UnsignedIntType);this.b=T(w/4,h/4);this.c=T(w/4,h/4);this.d=T(w/10,h/10);this.e=T(w/10,h/10);this.r=T(w/4,h/4);this.w=w;this.h=h},
  pass(m,to){this.q.material=m;this.R.setRenderTarget(to);this.R.render(this.sc,this.cam)},
  render(sc,cam){const R=this.R;if(!this.on){R.setRenderTarget(null);return R.render(sc,cam)}
    R.setRenderTarget(this.a);R.render(sc,cam);const{a,b,c,d,e,r,w,h}=this,B=this.blur.uniforms,bl=(s,t,x,y)=>{B.t.value=s.texture;B.d.value.set(x,y);this.pass(this.blur,t)};
    this.bright.uniforms.t.value=a.texture;this.bright.uniforms.px.value.set(1/w,1/h);this.pass(this.bright,b);bl(b,c,4/w,0);bl(c,b,0,4/h);bl(b,d,10/w,0);bl(d,e,0,10/h);bl(e,d,18/w,0);bl(d,e,0,18/h);
    const v=SUN.clone().multiplyScalar(500).add(cam.position).project(cam),U=this.rays.uniforms,off=Math.max(Math.abs(v.x),Math.abs(v.y));U.dep.value=a.depthTexture;U.s.value.set(v.x*.5+.5,v.y*.5+.5);U.asp.value=w/h;U.a.value=v.z<1?.34*sstep(1.7,.7,off)*(1-skyU.night.value*.6):0;this.pass(this.rays,r);
    const F=this.fin.uniforms;F.t.value=a.texture;F.b1.value=b.texture;F.b2.value=e.texture;F.ry.value=r.texture;F.dep.value=a.depthTexture;F.px.value.set(1/w,1/h);F.n.value=cam.near;F.f.value=cam.far;F.sunC.value.copy(skyU.sunC.value);this.pass(this.fin,null)}};
