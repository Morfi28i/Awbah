// The one place of the whole film: sky, sun and moon, and the sea under them.
import { T, U, gl, stageP, tex } from './core.js';
export const world = new T.Scene(), cam = new T.PerspectiveCamera(34, 1, 0.1, 400);
const moon = new T.Texture(); export const moonUp = tex('moon.webp', false, moon);
Object.assign(U, { uSun: { value: new T.Vector3(0, 0.05, -1) }, uDay: { value: 0 }, uMoon: { value: moon }, uOff: { value: new T.Vector2() }, uCor: { value: 1 }, uFade: { value: 1 }, uTele: { value: 1 }, uStars: { value: 0 }, uUp: { value: 0 }, uDisc: { value: 1 } });
const NOISE = `
uniform float uT,uDay,uCor,uTele;uniform vec3 uSun;
float h1(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<5;i++){s+=a*vn(p);p=mat2(1.6,1.2,-1.2,1.6)*p+7.3;a*=.5;}return s;}
vec3 sky(vec3 d){
  float up=max(d.y,0.),mu=max(dot(d,uSun),0.),az=max(dot(normalize(d.xz+1e-5),normalize(uSun.xz)),0.);
  vec3 night=mix(vec3(.020,.044,.054),vec3(.003,.007,.012),pow(up,.45)),day=mix(vec3(.050,.128,.142),vec3(.004,.021,.032),pow(up,.42));
  vec3 c=mix(night,day,uDay);
  c+=vec3(1.,.42,.15)*exp(-up*11.)*(.01+.99*pow(az,26.))*mix(.10,.40,uDay)*mix(1.,.20,uTele);
  c+=vec3(1.,.56,.28)*(pow(mu,16.)*.045+pow(mu,90.)*.20+pow(mu,420.)*mix(.8,.35,uTele)+pow(mu,2600.)*.9*uTele)*mix(.25,1.,uDay)*mix(1.,.55,uTele);
  c=mix(c,c*vec3(.60,.92,1.06),uTele*.8);c=mix(c,vec3(.005,.016,.021)+vec3(.010,.022,.024)*exp(-up*14.)+vec3(.15,.065,.03)*exp(-up*60.),uCor*.92);
  return c;
}
`;
/* ---------- sky ---------- */
const skyMat = new T.ShaderMaterial({ side: T.BackSide, depthWrite: false, uniforms: U, vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.);gl_Position.z=gl_Position.w*.99999;}', fragmentShader: `${NOISE}varying vec3 d;uniform float uFade,uStars,uUp,uDisc;uniform vec2 uOff;uniform sampler2D uMoon;
float stars(vec2 s,float den){vec2 i=floor(s);float n=h1(i);return step(den,n)*smoothstep(.27,.0,length(fract(s)-.5-.3*(vec2(h1(i+3.),h1(i+8.))-.5)))*(.6+.4*sin(uT*(.5+n*2.)+n*90.))*(.35+.65*h1(i+5.));}
void main(){vec3 r=normalize(d),c=sky(r);
  if(r.y>.01){vec2 q=r.xz/(r.y+.12);float f=fbm(q*vec2(.55,1.5)+vec2(uT*.006,0.)),g=smoothstep(.46,.86,f)*smoothstep(.02,.16,r.y);float mu=max(dot(r,uSun),0.);c+=g*(vec3(.95,.42,.18)*pow(mu,14.)*.42+vec3(.012,.034,.040))*mix(.15,1.,uDay)*(1.-uCor*.6)*(1.-uUp*.6);
    vec2 s=r.xy/(1.+abs(r.z));float dark=pow(1.-uDay,2.)*smoothstep(.03,.2,r.y)*mix(1.,uCor*uCor,uTele);c+=vec3(.86,.94,1.)*1.5*dark*(stars(s*190.,.972)*(1.-uTele)+(stars(s*820.,.965)+stars(s*430.+9.,.985)*1.4)*uTele)*(.9+uStars);
    if(uUp>.01){vec2 w=vec2(r.x*.8+r.y*.6,r.y*.8-r.x*.6);float band=exp(-pow((w.y-.18)*4.2,2.)),f=fbm(w*7.+3.),g=fbm(w*17.+9.);c+=(vec3(.045,.085,.098)*f+vec3(.12,.07,.035)*pow(g,2.))*band*uUp*.85*smoothstep(.02,.3,r.y);}}
  // one sun, from the eclipse to the phone
  vec2 q=(r.xy/max(-r.z,.01)-uSun.xy/max(-uSun.z,.01))/.03;float R=length(q);float rim=sqrt(max(1.-R*R,0.));vec3 plain=mix(vec3(1.,.30,.07),vec3(1.,.72,.36),pow(rim,.75))*mix(1.05,1.9,uDay)*uDisc*(.94+.10*vn(q*5.+uT*.05));
  if(r.z<0.&&R<16.&&uCor+uFade>.001){vec2 dir=q/max(R,1e-4);float w=max(R-1.,0.);
    if(uCor>.001){float lg=log(1.+w*2.2),tw=uT*.012;vec2 bend=dir+vec2(-dir.y,dir.x)*lg*.40*(fbm(dir*3.+5.)-.5);float a=atan(q.y,q.x),th=.28+.72*(vn(bend*5.+vec2(lg*.5-tw))*.45+fbm(bend*13.+lg*.9)*.40+vn(bend*46.+lg*1.6+tw)*.15),big=.40+1.05*pow(abs(cos(a+.35)),3.)+.45*vn(dir*2.2+4.);
      float cor=exp(-w*(3.1/big))*th*th*1.5+exp(-w*10.)*.9+exp(-w*1.4)*.035;c+=(mix(vec3(1.,.74,.48),vec3(.36,.62,.70),smoothstep(0.,1.6,w))*cor+vec3(1.,.20,.08)*exp(-w*60.)*(.5+1.5*vn(dir*14.)))*step(1.,R)*uCor;}
    
    c=mix(c,plain,smoothstep(1.02,.98,R));
    vec2 m=(q-uOff)/1.035;float in_=smoothstep(1.006,.994,length(m))*uFade*max(smoothstep(1.02,.98,R),smoothstep(.0,.55,uCor));if(in_>0.){vec3 n=vec3(m,sqrt(max(1.-dot(m,m),0.)));float g=textureLod(uMoon,vec2(.5+atan(n.x,n.z)/6.2832,.5+asin(clamp(n.y,-1.,1.))/3.1416),0.).r;
      vec2 ld=normalize(-uOff+1e-4);c=mix(c,vec3(.030,.052,.058)*g*(.5+.8*n.z)*1.5+vec3(1.,.62,.36)*smoothstep(.9,-.5,n.z)*max(dot(n.xy,ld),0.)*g*.10*(1.-uCor*.5),in_);}
  } else c=mix(c,plain,smoothstep(1.05,.95,R)*step(r.z,0.));
  gl_FragColor=vec4(c,1.);}` });
const dome = new T.Mesh(new T.SphereGeometry(10, 48, 32), skyMat); dome.frustumCulled = false; dome.renderOrder = 2; world.add(dome);

/* ---------- the sea: the sky lies on it, and the sun makes one road ---------- */
const NX = 48, NZ = 72, sheet = new T.BufferGeometry();
const PLACE = 'vec2 place(vec2 t){float u=t.x*2.-1.,v=t.y;return vec2(sign(u)*pow(abs(u),1.25)*(13.+130.*pow(v,1.7)),22.-5.*v-165.*pow(v,2.6));}';
{ const p = new Float32Array(NX * NZ * 3), ix = new Uint32Array((NX - 1) * (NZ - 1) * 6); let k = 0;
  for (let j = 0; j < NZ; j++) for (let i = 0; i < NX; i++) { p[(j * NX + i) * 3] = i; p[(j * NX + i) * 3 + 1] = j; if (i < NX - 1 && j < NZ - 1) { const a = j * NX + i; ix.set([a, a + 1, a + NX, a + 1, a + NX + 1, a + NX], k); k += 6; } }
  sheet.setAttribute('position', new T.BufferAttribute(p, 3)); sheet.setIndex(new T.BufferAttribute(ix, 1)); }
const water = new T.ShaderMaterial({ uniforms: U, side: T.DoubleSide, vertexShader: `${PLACE}varying vec3 vP;void main(){vec2 q=place(position.xy/vec2(${NX - 1}.,${NZ - 1}.));vP=vec3(q.x,0.,q.y);gl_Position=projectionMatrix*viewMatrix*vec4(vP,1.);}`, fragmentShader: `${NOISE}varying vec3 vP;
float sw(vec2 p){float t=uT;return vn(p*vec2(.34,.62)+vec2(t*.16,t*.30))*.62+vn(p*vec2(.9,1.7)+vec2(-t*.30,t*.42))*.26+vn(p*vec2(2.6,4.2)+vec2(t*.5,-t*.55))*.085+vn(p*vec2(7.,10.)+vec2(-t*.7,t*.9))*.026;}
void main(){vec3 V=vP-cameraPosition;float D=length(V);V/=D;vec2 q=vP.xz;float e=.012+D*.0022,h=sw(q),k=.55/(1.+D*.035)*mix(1.,.38,uTele);vec2 g=vec2(sw(q+vec2(e,0.))-h,sw(q+vec2(0.,e))-h)/e*k;
 
 vec3 n=normalize(vec3(-g.x,1.,-g.y)),r=reflect(V,n);r.y=abs(r.y)+.004;r=normalize(r);float F=.03+.97*pow(1.-max(dot(-V,n),0.),5.),mu=max(dot(r,uSun),0.);
 vec3 rs=sky(r)+vec3(1.,.55,.24)*(pow(mu,900.)*7.+pow(mu,120.)*.55)*mix(.08,1.,uDay);
 vec3 c=mix(mix(vec3(.004,.016,.021),vec3(.010,.062,.072),uDay),rs,F);c+=vec3(.010,.05,.052)*uDay*smoothstep(.55,.95,h)*(1.-F);
 vec3 fd=normalize(vec3(V.x,max(V.y,.0)+.012,V.z));float fog=1.-exp(-pow(D*mix(.0085,.0048,uTele),1.6)*1.3);c=mix(c,sky(fd),clamp(max(fog,smoothstep(mix(80.,130.,uTele),mix(140.,185.,uTele),D)),0.,1.));gl_FragColor=vec4(c,1.);}` });
const ground = new T.Mesh(sheet, water); ground.frustumCulled = false; world.add(ground);

export function envs() { const s = new T.Scene(), d = new T.Mesh(new T.SphereGeometry(10, 48, 32), new T.ShaderMaterial({ side: T.BackSide, uniforms: { uT: { value: 0 }, uDay: { value: 0.85 }, uSun: { value: new T.Vector3(0.05, 0.12, -1).normalize() } }, vertexShader: 'varying vec3 d;void main(){d=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: `${NOISE}varying vec3 d;void main(){vec3 r=normalize(d),c=r.y>0.?sky(r):mix(sky(vec3(r.x,.02,r.z))*.5,vec3(.05,.055,.055),smoothstep(0.,-.4,r.y));c+=vec3(1.,.97,.92)*2.6*smoothstep(.80,.93,dot(r,normalize(vec3(.75,.55,.55))))+vec3(.75,.95,1.)*1.8*smoothstep(.86,.95,dot(r,normalize(vec3(-.85,.25,.45))));gl_FragColor=vec4(c,1.);}` })); s.add(d); const e = new T.PMREMGenerator(gl).fromScene(s, 0.01).texture; world.environment = stageP.environment = e; }
await new Promise((ok) => setTimeout(ok)); // the browser breathes between the parts of the scene
