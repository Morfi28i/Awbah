// What the light becomes: a tasbih, the Earth, the widgets and tonight's moon.
import { get, T, U, $, pass, stageP, camP, view, mouse, side, root, say, num, tex, flat, solid3, PH, map2, su, lerp, clamp, ramp, ease, still } from './core.js';
import { moon as phaseOf } from '../prayer.mjs';
import CITIES from '../cities.json';
import { STOP } from './time.js';
import { moonForm } from './grains.js';
const VU = 'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', e = new T.Euler(), add = (o) => { o.visible = false; stageP.add(o); return o; };

/* ---------- the tasbih: thirty-three beads, told as the page moves ---------- */
const BEADS = 33, BR = 0.082; export const beads = add(new T.Group()), tally = { n: 0, turn: 0 };
const pearl = new T.MeshPhysicalMaterial({ color: '#ffffff', roughness: 0.18, metalness: 0.1, clearcoat: 1, clearcoatRoughness: 0.08, transparent: true, envMapIntensity: 1.1 }), string = new T.InstancedMesh(new T.SphereGeometry(1, 40, 28), pearl, BEADS), o3 = new T.Object3D(), dark = new T.Color('#2c4043'), gold = new T.Color('#f2b56b'), mixc = new T.Color();
for (let i = 0; i < BEADS; i++) { string.setColorAt(i, dark); } { const cord = new T.Mesh(new T.TorusGeometry(1, 0.007, 8, 160), new T.MeshStandardMaterial({ color: '#b98a4e', roughness: 0.5, transparent: true })); cord.name = 'cord'; beads.add(string, cord); }
const $cord = beads.getObjectByName('cord'), lit = new Float32Array(BEADS); let turned = 0;
string.renderOrder = $cord.renderOrder = -1;
export function drawBeads(a, time) {
  tail.rotation.z = still ? 0 : Math.sin(time * 0.9) * 0.05; tail.userData.m.forEach((m) => { m.opacity = a; });
  turned += (tally.n - turned) * (still ? 1 : 0.12); pearl.opacity = $cord.material.opacity = a;
  for (let i = 0; i < BEADS; i++) { const t = ((i + 0.5) / BEADS) * Math.PI * 2 + Math.PI, on = +(i < (tally.n && ((tally.n - 1) % BEADS) + 1)); lit[i] += (on - lit[i]) * (still ? 1 : 0.14); o3.position.set(Math.sin(t), Math.cos(t), 0); o3.scale.setScalar(BR * (1 + 0.12 * lit[i] * (1 - lit[i]) * 4)); o3.updateMatrix(); string.setMatrixAt(i, o3.matrix); string.setColorAt(i, mixc.copy(dark).lerp(gold, lit[i])); }
  string.instanceMatrix.needsUpdate = string.instanceColor.needsUpdate = true;
}
// where the thirty-three meet: the long bead, and the tassel under it
const tail = new T.Group(); tail.position.y = -1.0; { const body = pearl.clone(); body.color.set('#c99a5c'); body.metalness = 0.55; const long = new T.Mesh(new T.CapsuleGeometry(0.042, 0.11, 10, 24), body), ring = new T.Mesh(new T.SphereGeometry(0.052, 28, 18), pearl.clone()); ring.material.color.set('#2c4043'); long.position.y = -0.10; ring.position.y = -0.225;
  const silk = new T.InstancedMesh(new T.CylinderGeometry(0.0042, 0.0034, 1, 5).translate(0, -0.5, 0), $cord.material, 72); for (let i = 0; i < 72; i++) { const a = i * 2.39996, r = Math.sqrt(i / 72); o3.position.set(Math.cos(a) * r * 0.026, -0.262, Math.sin(a) * r * 0.026); o3.rotation.set(Math.sin(a) * r * -0.13, 0, Math.cos(a) * r * 0.13); o3.scale.set(1, 0.27 + 0.025 * Math.sin(i * 7.1), 1); o3.updateMatrix(); silk.setMatrixAt(i, o3.matrix); } o3.rotation.set(0, 0, 0); tail.add(long, ring, silk); tail.userData.m = [body, ring.material]; beads.add(tail); }

/* ---------- the Earth: the real coastline (Natural Earth) under the app's own 33,809 towns ---------- */
const RAD = Math.PI / 180, MAKKAH = [21.4225, 39.8262], on = (la, lo, r = 1, o = new T.Vector3()) => o.set(Math.cos(la * RAD) * Math.sin(lo * RAD), Math.sin(la * RAD), Math.cos(la * RAD) * Math.cos(lo * RAD)).multiplyScalar(r);
const zone = Intl.DateTimeFormat().resolvedOptions().timeZone, mine = CITIES.find((c) => c.slice(5).includes(zone)), me = !mine || mine[0] === 'Makkah' ? CITIES[0] : mine, HERE = [me[2], me[3]];
const qibla = (() => { const [a, b] = HERE.map((x) => x * RAD), [c, d] = MAKKAH.map((x) => x * RAD), y = Math.sin(d - b), x = Math.cos(a) * Math.tan(c) - Math.sin(a) * Math.cos(d - b), h = Math.sin((c - a) / 2) ** 2 + Math.cos(a) * Math.cos(c) * Math.sin((d - b) / 2) ** 2; return { deg: Math.round((Math.atan2(y, x) / RAD + 360) % 360), km: Math.round(2 * 6371.0088 * Math.asin(Math.sqrt(h))) }; })();
export const earth = add(new T.Group()); const ball = new T.Group(), RINGS = 14, globe = new T.SphereGeometry(1, 256, 160); earth.add(ball);
/* What the map does not have: weather over the sea and relief on the land, painted once on the graphics card. r: cloud, g: mountains. */
const HASH = 'float h3(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}float v3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+1.),f.x),f.y),f.z);}float f3(vec3 p){float a=.5,s=0.;for(int i=0;i<7;i++){s+=a*v3(p);p=p.yzx*2.03+5.1;a*=.52;}return s;}';
const skyMap = new T.WebGLRenderTarget(2048, 1024, { depthBuffer: false, generateMipmaps: true, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, wrapS: T.RepeatWrapping, wrapT: T.MirroredRepeatWrapping, anisotropy: 8 });
const paintSky = () => pass(new T.ShaderMaterial({ depthTest: false, vertexShader: 'varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: `varying vec2 u;${HASH}
void main(){float lo=(u.x-.5)*6.28318,la=(u.y-.5)*3.14159;vec3 q=vec3(cos(la)*sin(lo),sin(la),cos(la)*cos(lo));vec3 w=vec3(f3(q*2.3+1.),f3(q*2.3+7.),f3(q*2.3+13.))-.5;float belt=.09*cos(la*6.)-.05*exp(-pow((la-.42)*4.5,2.));
 float c=f3(q*vec3(3.2,5.4,3.2)+w*3.4)+belt,m=1.-abs(2.*f3(q*7.+w*2.)-1.);gl_FragColor=vec4(clamp((c-.30)/.45,0.,1.),pow(clamp(m,0.,1.),3.),f3(q*3.+20.),1.);}` }), skyMap);
const land = { uLand: { value: null }, uSkyMap: { value: skyMap.texture }, uT: U.uT, uLow: { value: 0 }, uA: { value: 0 }, uFar: { value: 1 }, uDark: { value: 0 }, uAt: { value: Array.from({ length: RINGS }, () => new T.Vector4()) }, uGo: { value: new Float32Array(RINGS) } }, NV = 'varying vec3 n,v,p;void main(){p=position;n=normalize(normalMatrix*normal);vec4 m=modelViewMatrix*vec4(position,1.);v=normalize(-m.xyz);gl_Position=projectionMatrix*m;}';
ball.add(new T.Mesh(globe, new T.ShaderMaterial({ uniforms: land, transparent: true, vertexShader: NV, fragmentShader: `uniform sampler2D uLand,uSkyMap;uniform vec4 uAt[${RINGS}];uniform float uGo[${RINGS}],uA,uT,uLow,uDark;varying vec3 n,v,p;const float PI=3.14159265;
float cloud(vec2 w){float a=texture2D(uSkyMap,w).r,b=texture2D(uSkyMap,w*vec2(6.,5.)+.3).r;return smoothstep(mix(.50,.38,uLow),mix(.96,.84,uLow),a+(b-.45)*mix(.42,.95,uLow));}
void main(){vec3 q=normalize(p),N=normalize(n),V=normalize(v);float la=asin(clamp(q.y,-1.,1.)),lo=atan(q.x,q.z);vec2 uv_=vec2(lo/(2.*PI)+.5,la/PI+.5),cw=uv_+vec2(uT*.00012,0.);float m=texture2D(uLand,uv_).r,w=max(fwidth(q.x)+fwidth(q.y)+fwidth(q.z),.0016)*22.;
 vec3 L=normalize(vec3(${side}.*.5,.62,.62)),W=texture2D(uSkyMap,uv_).rgb;float hill=W.g-texture2D(uSkyMap,uv_+vec2(-.0011*${side}.,.0014)).g;
 float g=smoothstep(.5-w,.5+w,m),coast=exp(-pow((m-.5)/.17,2.)),shelf=smoothstep(.0,.5,m)*(1.-g),f=1.-max(dot(N,V),0.),l=max(dot(N,L),0.),l2=l*l;
 vec3 sea=vec3(.012,.026,.033)+vec3(.022,.046,.055)*l2+vec3(.20,.24,.23)*pow(max(dot(reflect(-V,N),L),0.),14.)*.35,soil=(vec3(.066,.084,.083)+vec3(.135,.150,.138)*l2)*(.62+.75*W.b)*mix(1.,.40,uDark)*(1.+clamp(hill*mix(2.2,.7,uLow),-.55,.7));
 vec3 c=mix(sea,soil,g)+vec3(.02,.042,.046)*shelf*l+vec3(.95,.70,.42)*coast*(.05+.15*l)*(1.-f*f)*(1.-uLow);
 float cl=cloud(cw),far_=mix(.42,.92,uLow);c*=1.-.45*cloud(cw+vec2(-.0016*${side}.,.0022))*far_;c=mix(c,vec3(.050,.070,.078)+vec3(.25,.275,.27)*l2*mix(1.,.8,uLow)*(.5+.8*texture2D(uSkyMap,cw*vec2(6.,5.)+.3).r),cl*far_);
 for(int i=0;i<${RINGS};i++){if(uAt[i].w<.004)continue;float d=acos(clamp(dot(q,uAt[i].xyz),-1.,1.)),amp=uAt[i].w;
  for(int k=0;k<2;k++){float r=fract(uGo[i]+float(k)*.5),R=.016+r*.115*amp;c+=vec3(1.,.78,.48)*smoothstep(.0042,.0012,abs(d-R))*(1.-r)*(1.-r)*amp;}
  c=mix(c,vec3(1.,.90,.72),smoothstep(.0135,.0095,d)*min(1.,amp*1.6));c+=vec3(1.,.66,.32)*exp(-d*d*2600.)*.35*amp;}
 float up=1.-uLow;c+=(vec3(.40,.52,.53)*pow(f,3.2)*.42+vec3(1.,.72,.42)*pow(f,4.5)*l*.6)*up*up;
 // low down, the edge of the world lies in the same air and the same last light as the sea did
 vec3 d=-V;float side_=d.x/max(-d.z,.05);c=mix(c,vec3(.030,.056,.066),smoothstep(.35,1.,f)*uLow*.8)+vec3(.30,.165,.095)*exp(-pow(side_*4.6,2.))*smoothstep(.80,1.,f)*uLow;gl_FragColor=vec4(c,uA);}` })));
const uThin = { value: 1 }, air_ = new T.Mesh(globe, new T.ShaderMaterial({ uniforms: { uA: land.uA, uThin }, transparent: true, depthWrite: false, side: T.BackSide, blending: T.AdditiveBlending, vertexShader: NV, fragmentShader: 'uniform float uA,uThin;varying vec3 n,v;void main(){float f=min(max(-dot(n,v),0.)*uThin,.5);gl_FragColor=vec4(vec3(.62,.72,.7)*pow(f,3.)*1.3*uA,1.);}' })); earth.add(air_); for (const m of [ball.children[0], air_]) m.renderOrder = -3;
/* The layer of cloud between the sea and the open sky. The camera climbs through it, and comes back down through it. */
const bankU = { uA: { value: 0 }, uTop: { value: 0 }, uGo: { value: 0 }, uT: U.uT, uAsp: { value: 1 }, uSkyMap: land.uSkyMap }, bank = add(new T.Mesh(new T.PlaneGeometry(2, 2), new T.ShaderMaterial({ transparent: true, depthTest: false, depthWrite: false, uniforms: bankU, vertexShader: 'varying vec2 s;void main(){s=position.xy;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: `varying vec2 s;uniform float uA,uTop,uGo,uT,uAsp;uniform sampler2D uSkyMap;
float n(vec2 p){return texture2D(uSkyMap,p).r;}
void main(){float y=uTop-s.y,z=1./(.42+max(y,0.));vec2 q=vec2(s.x*uAsp*z*.05,-z*.13+uGo);float a=n(q+uT*.0006),b=n(q*2.7+vec2(.37,uGo*1.4)),c=n(vec2(s.x*uAsp*.06+.2,s.y*.10+uGo*.9)),m=a*.45+b*.3+c*.45;
 float edge=smoothstep(-.06,.12,y+(c-.5)*.14),k=edge*smoothstep(1.-uA*1.25,1.35-uA*1.25,m+uA*.45);
 vec3 col=(vec3(.026,.050,.059)+vec3(.050,.066,.068)*m)+vec3(.36,.19,.10)*exp(-pow(s.x*uAsp*1.9,2.))*exp(-abs(y)*4.5)*(.35+.65*m);gl_FragColor=vec4(col,k);}` }))); bank.frustumCulled = false; bank.renderOrder = -2;
/** a: how thick, top: the horizon on the screen, go: how far through it we have climbed. */
export const drawBank = (a, top, go) => { bank.visible = a > 0.002; bankU.uA.value = a; bankU.uTop.value = top; bankU.uGo.value = go; bankU.uAsp.value = view.w / view.h; };
/** The air over the edge, for an eye `far` radii from the middle: as thin to the eye from low orbit as from the Moon. */
export const airFrom = (far) => { land.uLow.value = Math.exp(-(far - 1) * 1.5); const s = 1 + Math.min(0.13, 0.03 * Math.sqrt(far * far - 1)); air_.scale.setScalar(s); uThin.value = 0.4656 / Math.sqrt(1 - 1 / (s * s)); };
const towns = new T.BufferGeometry(); { const m = new T.Points(towns, new T.ShaderMaterial({ uniforms: { uPx: U.uPx, uA: land.uA, uFar: land.uFar, uDark: land.uDark }, transparent: true, depthWrite: false, blending: T.AdditiveBlending, vertexShader: 'uniform float uPx,uDark;varying float a;void main(){vec4 m=modelViewMatrix*vec4(position*1.001,1.);gl_Position=projectionMatrix*m;a=smoothstep(0.,.35,normalize(normalMatrix*position).z);gl_PointSize=uPx*(1.7+uDark*1.5);}', fragmentShader: 'uniform float uA,uFar;varying float a;void main(){gl_FragColor=vec4(vec3(1.,.76,.48),smoothstep(.5,.15,length(gl_PointCoord-.5))*a*.34*uA*uFar);}' })); m.frustumCulled = false; ball.add(m); }
const a0 = on(...HERE), b0 = on(...MAKKAH), ang = a0.angleTo(b0), way = Array.from({ length: 73 }, (_, i) => { const t = i / 72; return a0.clone().multiplyScalar(Math.sin((1 - t) * ang) / Math.sin(ang)).add(b0.clone().multiplyScalar(Math.sin(t * ang) / Math.sin(ang))).normalize().multiplyScalar(1.004 + Math.sin(t * Math.PI) * clamp(ang * 0.2, 0.012, 0.3)); });
const tube = new T.TubeGeometry(new T.CatmullRomCurve3(way), 144, 0.0052, 8), road = new T.Mesh(tube, new T.MeshBasicMaterial({ color: '#ffd9a4' })), head = new T.Mesh(new T.SphereGeometry(0.014, 20, 14), new T.MeshBasicMaterial({ color: '#fffaf0' })); ball.add(road, head);
// twelve countries on the air (lib/data/quran_radio.dart), as one road from west to east
export const STATIONS = [[36.75, 3.06], [36.81, 10.18], [32.89, 13.19], [30.04, 31.24], [39.93, 32.86], [31.95, 35.93], [24.71, 46.68], [26.23, 50.59], [25.35, 55.42], [23.59, 58.41], [33.68, 73.05], [-6.97, 110.42]].map(([la, lo], i) => [...say.stations[i], la, lo]);
const from = STATIONS.map(([, , la, lo]) => on(la, lo)), glow = new Float32Array(STATIONS.length), middle = a0.clone().add(b0).normalize(), mid = [Math.asin(middle.y) / RAD, Math.atan2(middle.x, middle.z) / RAD];
const tags = { here: $('#here'), makkah: $('#makkah'), air: $('#air') }, tv = new T.Vector3(), live = $('#live');
$('b', tags.here).textContent = say.cities[me[0]]; $('#deg').textContent = num(qibla.deg) + '°'; $('#km').textContent = num(qibla.km, { style: 'unit', unit: 'kilometer' });
const tag = (el, v, a) => { el.style.opacity = a; if (a < 0.01) return; tv.copy(v).multiplyScalar(1.03).applyMatrix4(ball.matrixWorld).project(camP); el.style.transform = `translate(${((tv.x + 1) / 2) * view.w}px,${((1 - tv.y) / 2) * view.h}px)`; };
export const aim = (la, lo) => ball.quaternion.setFromEuler(e.set(la * RAD, -lo * RAD, 0, 'XYZ'));
// the road between one station and the next, drawn in light
const LEG = 72, thread = new T.MeshBasicMaterial({ color: '#ffcf94', transparent: true }), legs = from.slice(1).map((v, i) => { const w = from[i], g = w.angleTo(v), m = new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({ length: 33 }, (_, k) => { const s = k / 32; return w.clone().multiplyScalar(Math.sin((1 - s) * g) / Math.sin(g)).add(v.clone().multiplyScalar(Math.sin(s * g) / Math.sin(g))).normalize().multiplyScalar(1.003 + Math.sin(s * Math.PI) * clamp(g * 0.22, 0.006, 0.16)); })), LEG, 0.0036, 6), thread); m.visible = false; ball.add(m); return m; });
let named = -1, was = 0, at = 0, then = 0; const gaze = [0, 0];
/** near: how much of it is there. there: it has arrived, so its names may show. go: the road to Makkah. air: 0→1 over the radio scene. gone: fading, quit: being left. size: 0 at its surface, 1 held whole. */
export function drawEarth(t, near, there, go, air, gone, quit, size) {
  const a = near * (1 - gone); land.uFar.value = 1; land.uDark.value = 1 - ease(ramp(size, 0.72, 1)); land.uA.value = a; earth.visible = a > 0.002; if (!earth.visible) { if (was) for (const k in tags) tag(tags[k], a0, 0); was = 0; return; }
  const n = STATIONS.length, top = (gap) => 1.1 + Math.max(0, Math.abs(gap) - 1) * 0.9, goal = clamp(ramp(air, STOP, 1) * n, 0, n - 1e-3), dt = clamp(t - then, 0, 0.05); then = t;
  // however fast the page is scrolled, the globe never turns faster than the eye can follow
  at = !was || still ? goal : at + clamp((goal - at) * (1 - Math.exp(-dt * 5)), -dt * top(goal - at), dt * top(goal - at)); const fresh = !was; was = 1;
  const i = Math.min(n - 1, Math.floor(at)), next = Math.min(n - 1, i + 1), go1 = i < n - 1 ? ramp(at - i, 0.4, 1) : 0, k = go1 * go1 * go1 * (go1 * (go1 * 6 - 15) + 10), slow = lerp(k, at - i, i < n - 1 ? 0.16 : 0), here = k < 0.5 ? i : next, s0 = STATIONS[i], s1 = STATIONS[next], er = ease(ramp(air, 0, STOP)), idle = still ? 0 : Math.sin(t * 0.2) * 1.2;
  const far = Math.sin(k * Math.PI) * clamp(from[i].angleTo(from[next]) * 0.16, 0, 0.11); const whole = ramp(size, 0.8, 1); earth.scale.multiplyScalar(1 + (0.10 - far) * er * whole); if (view.h < view.w) earth.position.x += side * 0.05 * er * whole;
  const to = [lerp(mid[0], lerp(s0[2], s1[2], slow) * 0.72 + 4, er), lerp(mid[1], lerp(42, lerp(s0[3], s1[3], slow), 0.78), er)], off = Math.hypot(to[0] - gaze[0], to[1] - gaze[1]), step = fresh || still ? 1 : Math.min(1 - Math.exp(-dt * 7), (dt * 34) / Math.max(off, 1e-6)); gaze[0] += (to[0] - gaze[0]) * step; gaze[1] += (to[1] - gaze[1]) * step;
  aim(gaze[0], gaze[1] + idle * (1 - er * 0.6)); earth.updateMatrixWorld(true);
  const vis = a * (1 - er) * there, on1 = +(air > 0) * (1 - gone), leave = (1 - ramp(k, 0, 0.12) + ramp(k, 0.86, 1)) * (1 - ramp(off * (1 - step), 4, 9)); tube.setDrawRange(0, Math.floor(144 * go) * 48); road.visible = go > 0 && vis > 0.3; head.visible = road.visible || (er > 0.9 && k > 0.004 && k < 0.996); if (road.visible) head.position.copy(way[Math.min(72, Math.round(go * 72))]);
  const held_ = ramp(size, 0.9, 1); thread.opacity = er * on1 * 0.85 * held_; legs.forEach((m, j) => { m.visible = er * on1 * held_ > 0.01 && (j < i || (j === i && k > 0)); m.geometry.setDrawRange(0, j < i ? Infinity : Math.floor(LEG * k) * 36); }); if (head.visible && !road.visible) legs[i].geometry.parameters.path.getPointAt(k, head.position);
  const call = (j, v, amp, g) => { land.uAt.value[j].set(v.x, v.y, v.z, amp * held_); land.uGo.value[j] = still ? 0.4 : g % 1; };
  call(0, a0, 0.8 * vis, t * 0.28); call(1, b0, vis * ramp(go, 0.9, 1), t * 0.28 + 0.25); from.forEach((v, j) => { glow[j] += (+(j === here) * leave - glow[j]) * (still ? 1 : 0.07); call(j + 2, v, er * on1 * (0.22 + glow[j] * 0.78), t * 0.22 + j * 0.13); });
  tag(tags.here, a0, vis); tag(tags.makkah, b0, vis * ramp(go, 0.9, 1)); tag(tags.air, from[here], er * on1 * leave * (1 - quit));
  if (here !== named) { named = here; const s = STATIONS[here]; $('b', tags.air).textContent = s[1]; live.replaceChildren(Object.assign(document.createElement('b'), { textContent: s[0] }), Object.assign(document.createElement('span'), { textContent: s[1] })); } for (const c of live.children) { c.style.opacity = leave; c.style.translate = `0 ${still ? 0 : (k < 0.5 ? -1 : 1) * (1 - leave) * 10}px`; }
}

/* ---------- the widgets, where they really live: the home screen of the phone we have been holding ---------- */
const HW = 864, HH = Math.round(HW * PH), GAP = 30, EDGE = 44, FULL = HW - EDGE * 2, HALF = (FULL - GAP) / 2, TOP = 170, startX = side > 0 ? EDGE : EDGE + HALF + GAP, endX = side > 0 ? EDGE + HALF + GAP : EDGE;
// each one: [name, page, x, y, width, height ÷ width]
const HOME = (() => { const l = []; let y = TOP; const row = (p, ...w) => { let h = 0; for (const [n, x, wide, r] of w) { l.push([n, p, x, y, wide, r]); h = Math.max(h, wide * r); } y += h + GAP; };
  row(0, ['next', EDGE, FULL, 560 / 900]); row(0, ['qibla', startX, HALF, 1], ['tasbih', endX, HALF, 1]); row(0, ['sun', EDGE, FULL, 518 / 1000]); y = TOP; row(1, ['ayah', EDGE, FULL, 462 / 1000]); row(1, ['night', EDGE, FULL, 500 / 1080]); row(1, ['hijri', startX, HALF, 1]); return l; })();
const hj = HOME.at(-1); /** The height of the Hijri day on the glass, 0 the foot, 1 the top. */ export const LAST_AT = 1 - (hj[3] + hj[4] / 2) / HH;
async function home() {
  const c = document.createElement('canvas'), g = c.getContext('2d'); c.width = HW * 2; c.height = HH; g.imageSmoothingQuality = 'high'; const pic = (f) => get(f).then((r) => r.blob()).then(createImageBitmap), pics = await Promise.all(HOME.map(([n]) => pic(`img/${say.lang}/w-${n}.webp`)));
  HOME.forEach(([, p, x, y, w, r], i) => { g.save(); g.beginPath(); g.rect(p * HW + 3, 0, HW - 6, HH); g.clip(); g.globalAlpha = 0.95; g.shadowColor = 'rgba(0,4,6,.5)'; g.shadowBlur = 34; g.shadowOffsetY = 12; g.drawImage(pics[i], p * HW + x, y, w, w * r); g.restore(); });
  const icon = new Image(); icon.src = root + 'icon.svg'; await icon.decode(); const put = (p, cx, cy, s) => { g.drawImage(icon, p * HW + cx - s / 2, cy - s / 2, s, s); g.fillStyle = '#f2f5f5'; g.textAlign = 'center'; g.font = `600 ${s * 0.2}px ${getComputedStyle(document.body).fontFamily}`; g.fillText(say.brand, p * HW + cx, cy + s * 0.79); };
  put(1, endX + HALF / 2, hj[3] + HALF * 0.44, 176); put(0, HW / 2, HH - 330, 150);
  for (const p of [0, 1]) for (const d of [0, 1]) { g.fillStyle = d === p ? '#f2f5f5' : 'rgba(242,245,245,.35)'; g.beginPath(); g.arc(p * HW + HW / 2 + side * (d - 0.5) * 34, HH - 92, 7, 0, 7); g.fill(); }
  const t = new T.CanvasTexture(c); t.colorSpace = T.NoColorSpace; t.anisotropy = 8; su.uHomeT.value = t; return t;
}

/* ---------- the moon, as it is tonight. NASA's own map (LRO), the side that faces us ---------- */
const m0 = phaseOf(Date.now()), x0 = Math.acos(1 - 2 * clamp(m0.lit)), ph = m0.waxing ? x0 : Math.PI * 2 - x0, sun = new T.Vector3(Math.sin(ph), 0.12, -Math.cos(ph)).normalize(), mu = { uMoon: { value: null }, uA: { value: 0 }, uSun: { value: sun } };
$('#tonight').textContent = say.tonight.replace('{p}', num(m0.lit, { style: 'percent' }));
{ const now = new Date(), d = (l) => new Intl.DateTimeFormat(l, { day: 'numeric', month: 'long' }).format(now); $('#date').textContent = `${d(say.hijri)}${say.comma} ${d(say.locale)}`; }
export const luna = add(new T.Mesh(new T.SphereGeometry(1, 96, 64), new T.ShaderMaterial({ uniforms: mu, transparent: true, depthTest: false, vertexShader: 'varying vec3 p,n;void main(){p=position;n=normalize(normalMatrix*normal);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: `uniform sampler2D uMoon;uniform vec3 uSun;uniform float uA;varying vec3 p,n;
float at(vec3 q){q=normalize(q);return textureLod(uMoon,vec2(atan(q.x,q.z)/6.2831853+.5,asin(clamp(q.y,-1.,1.))/3.14159265+.5),0.).r;}
void main(){vec3 N=normalize(n),q=normalize(p),t1=normalize(cross(vec3(0.,1.,0.),q)),t2=cross(q,t1);float e=.0055,b=at(q);vec2 g=vec2(at(q+t1*e)-at(q-t1*e),at(q+t2*e)-at(q-t2*e));
 vec3 m=normalize(N-vec3(g,0.)*.9);float day=dot(N,uSun),l=smoothstep(-.02,.55,mix(day,dot(m,uSun),.75))*smoothstep(-.05,.10,day);
 vec3 c=vec3(1.,.985,.955)*pow(b,1.55)*1.62;c=c*l*.95+vec3(.05,.075,.085)*b*.55;gl_FragColor=vec4(c,uA);}` })) ); luna.renderOrder = -4; export const lunaA = mu.uA;

/** Pictures and shapes that the first screens do not need. */
export async function ready() {
  const [mushaf, sea, moon, screen, behind] = await Promise.all([tex('mushaf.webp'), tex('land.webp', false), tex('moon.webp', false), home(), tex('home.webp', false)]); const rest = () => new Promise((ok) => setTimeout(ok, 30));
  const cities = await get('cities.bin').then((r) => r.arrayBuffer()).then((b) => new Int16Array(b)), p = new Float32Array((cities.length / 2) * 3), v = new T.Vector3(); for (let i = 0; i < p.length / 3; i++) on(cities[i * 2] / 360, cities[i * 2 + 1] / 180, 1, v).toArray(p, i * 3); towns.setAttribute('position', new T.BufferAttribute(p, 3));
  map2.value = mushaf; land.uLand.value = sea; paintSky(); mu.uMoon.value = moon;
  await rest(); moonForm(moon.image, sun); await rest();
  su.uHomeW.value = behind; return [mushaf, sea, moon, screen, behind];
}
await new Promise((ok) => setTimeout(ok)); // the browser breathes between the parts of the scene
