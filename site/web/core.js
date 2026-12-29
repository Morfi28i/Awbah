// Renderer, lens, the real phone, and the loop that follows the scroll.
import * as T from 'three';
import { toCreasedNormals } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
export { T };
export const $ = (s, r = document) => r.querySelector(s), $$ = (s) => [...document.querySelectorAll(s)], clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), lerp = (a, b, t) => a + (b - a) * t, ramp = (x, a, b) => clamp((x - a) / (b - a));
export const ease = (t) => ((t = clamp(t)) * t * t * (t * (6 * t - 15) + 10)), out = (t) => 1 - (1 - clamp(t)) ** 3, still = matchMedia('(prefers-reduced-motion: reduce)').matches;
const doc = document.documentElement; export const root = doc.dataset.root, say = JSON.parse($('#say').textContent), num = (n, o) => new Intl.NumberFormat(say.locale, o).format(n);
/** The things stand opposite the words: left of Arabic, right of English. */
export const side = doc.dir === 'rtl' ? -1 : 1;
export const canvas = $('#stage'), gl = new T.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' }); gl.autoClear = false; gl.debug.checkShaderErrors = /[?&]check/.test(location.search); // asking for the log makes the page wait for the graphics driver
export const U = { uT: { value: 0 }, uPx: { value: 1 }, uAsp: { value: 1 } }, view = { w: 1, h: 1, tall: false, half: 1 }, mouse = { x: 0, y: 0 };
export const stageP = new T.Scene(), camP = new T.PerspectiveCamera(24, 1, 0.1, 400); camP.position.z = 10;
await new Promise((ok) => setTimeout(ok));
// pictures are decoded off the main thread, already turned the way the card wants them
const flip = { imageOrientation: 'flipY', premultiplyAlpha: 'none', colorSpaceConversion: 'none' }; // a file that does not arrive is asked for twice more; after that the page gives up the film and is read as an ordinary one
export const get = (f, left = 2) => fetch(root + f).then((r) => { if (!r.ok) throw Error(f); return r; }).catch((e) => { if (!left) throw e; return new Promise((ok) => setTimeout(ok, 900)).then(() => get(f, left - 1)); });
export const tex = (f, srgb = true, t = new T.Texture()) => get('img/' + f).then((r) => r.blob()).then((b) => createImageBitmap(b, flip)).then((i) => { t.image = i; t.flipY = false; t.needsUpdate = true; if (srgb) t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; return t; });
export const PW = 1, PH = 874 / 384, PR = 0.135, rr = (w, h, r) => { const s = new T.Shape(), x = -w / 2, y = -h / 2, q = Math.PI / 2; s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.absarc(x + w - r, y + r, r, -q, 0); s.lineTo(x + w, y + h - r); s.absarc(x + w - r, y + h - r, r, 0, q); s.lineTo(x + r, y + h); s.absarc(x + r, y + h - r, r, q, 2 * q); s.lineTo(x, y + r); s.absarc(x + r, y + r, r, 2 * q, 3 * q); return s; };
/** A flat rounded sheet whose picture fills it. */
export const flat = (w, h, r, uw = w, uh = h) => { const g = new T.ShapeGeometry(rr(w, h, r), 32), p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / uw + 0.5, p.getY(i) / uh + 0.5); return g; };
/* ---------- the phone: one whole object with a back, a metal band and thickness ---------- */
export const map = { value: null }, map2 = { value: null }, su = { uMap: map, uMap2: map2, uK: { value: 0 }, uW: { value: 0 }, uS: { value: 1 }, uDir: { value: side }, uHide: { value: 0 }, uRead: { value: 0 }, uTap: { value: 0 }, uHome: { value: 0 }, uSwipe: { value: 0 }, uHomeT: { value: null }, uHomeW: { value: null }, uSky: { value: null }, uSkyA: { value: 0 }, uFlat: { value: 0 }, uSkyM: { value: new T.Vector4(1, 1, 0, 0) } };
export const solid3 = (w, h, r, d, b, n = 14) => toCreasedNormals(new T.ExtrudeGeometry(rr(w, h, r), { depth: d, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: n, curveSegments: 34 }), 0.16), move = (g, x, y, z) => g.translate(x, y, z);
/** Nobody's real phone: soft sides, one thin even border, the camera a dot in the screen. It is only ever seen from the front, so it has no back. */
const D = 0.06, B = 0.045, RAD_ = 0.15, metal = { color: '#d9cdb8', metalness: 1, roughness: 0.16, envMapIntensity: 1.7 }, ink = { color: '#010202', roughness: 0.05, specularIntensity: 0.5, envMapIntensity: 0.22 }, look = [metal, ink, { color: '#30393a', roughness: 0.6 }];
const shapes = (() => {
  const L = [], add = (g, m, order = 0) => L.push([g, m, order]);
  add(move(solid3(PW + 0.046, PH + 0.046, RAD_ + 0.023, D, B), 0, 0, -D - B - 0.006), 0); add(move(solid3(PW + 0.026, PH + 0.026, RAD_ + 0.013, 0.006, 0.014, 5), 0, 0, -0.021), 1);
  const key = (y, h) => add(move(solid3(h, 0.05, 0.022, 0.014, 0.006, 4).rotateZ(Math.PI / 2).rotateY(Math.PI / 2), PW / 2 + 0.016, y, -D / 2 - B), 0); key(0.28, 0.20); key(0.62, 0.36);
  for (const x of [-1, 1]) add(move(new T.BoxGeometry(0.006, 0.012, D + B * 1.6), x * (PW / 2 + 0.021), -0.93, -D / 2 - B - 0.004), 2);
  add(move(new T.CylinderGeometry(0.021, 0.021, 0.002, 40).rotateX(Math.PI / 2), 0, PH / 2 - 0.062, 0.0025), 1, 4); return L;
})();
const shine = (o) => new T.MeshPhysicalMaterial({ transparent: true, ...o });
const rimCode = (s, u) => { s.uniforms.uRim = u; s.fragmentShader = 'uniform float uRim;\n' + s.fragmentShader.replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>\n{float f=1.-abs(dot(normal,normalize(vViewPosition)));totalEmissiveRadiance+=(vec3(1.,.55,.24)*pow(f,3.)*1.6+vec3(.10,.24,.26)*pow(f,1.4)*.12)*uRim;}`); };
// the interface lights up on the dark glass: the brightest lines first. Screens change inside the glass, the way the app does it
const wake_ = `uniform sampler2D uSky;uniform float uSkyA,uFlat;uniform vec4 uSkyM;uniform sampler2D uMap,uMap2;uniform sampler2D uHomeT,uHomeW;uniform float uHome,uSwipe,uK,uW,uS,uDir,uHide,uRead,uTap;varying vec2 u;
// fifteen lines, read from the right: what has not been recited yet waits in the dark
vec3 mushaf(vec2 u){vec3 c=pow(texture2D(uMap2,u).rgb,vec3(1./2.2));float y=((1.-u.y)-.1965)/.0478,li=floor(y),in_=step(0.,y)*step(y,15.)*smoothstep(.035,.05,u.x)*smoothstep(.965,.95,u.x),at=(li+(1.-u.x))/15.,d=(uRead*1.02-at)*15.,on=smoothstep(-.02,.05,d),h=in_*uHide;
c=mix(c,vec3(.056,.061,.088),h*(1.-on)*.94);return c+vec3(.42,.20,.04)*smoothstep(.2,.6,c.r)*h*on*exp(-max(d,0.)*4.);}
// the home screen: this same sea, and two pages of widgets that slide over it
vec3 home(vec2 u){vec3 c=texture2D(uHomeW,vec2(.06+u.x*.80+uDir*(uSwipe-.5)*.12+.04,.05+u.y*.9)).rgb;float X=u.x+uDir*uSwipe;vec2 at=vec2((clamp(uDir<0.?(X<0.?X+1.:X):(X>1.?X-1.:X),.0,1.)*.994+.003+((uDir<0.?X<0.:X>1.)?1.:0.))*.5,u.y);vec4 w=texture2D(uHomeT,at);float e=fract(at.x*2.);w.a*=smoothstep(.004,.03,e)*smoothstep(.996,.97,e);return mix(c,w.rgb,w.a);}
// closing the app, as the phone does it: the page lifts off the glass, grows small and lands on its own icon
vec3 closing(vec2 u){float k=1.-pow(1.-uHome,3.);vec2 c=mix(vec2(.5),vec2(.5,ICONY),smoothstep(0.,.74,uHome)),s=mix(vec2(1.),vec2(ICONW,ICONW/2.276),k),q=(u-c)/s+.5;vec2 hs=s*vec2(1.,2.276)*.5,p=abs((u-c)*vec2(1.,2.276))-hs+mix(.15,.24*ICONW,k);float d=length(max(p,0.))+min(max(p.x,p.y),0.)-mix(.15,.24*ICONW,k),in_=smoothstep(.004,-.004,d)*(1.-smoothstep(.72,.96,uHome));
 vec3 b=home((u-.5)*mix(1.08,1.,k)+.5)*mix(.35,1.,k);b*=1.-.5*exp(-max(d,0.)*16.)*(1.-smoothstep(.5,.95,uHome));float w=mix(1.,2.276,k);vec2 r=vec2(q.x,1.-(1.-q.y)/w);return mix(b,mushaf(r),in_);}
vec3 page(){if(uHome>=1.)return home(u);if(uHome>0.)return closing(u);float x=uDir<0.?u.x:1.-u.x;if(x<uW){float q=x+1.-uW;return mushaf(vec2(uDir<0.?q:1.-q,u.y));}
 float q=x-uW*.3;vec3 c=pow(texture2D(uMap,vec2(uDir<0.?q:1.-q,u.y)).rgb,vec3(1./2.2))*(1.-.45*uW)*(1.-.4*exp(-(x-uW)*14.)*step(.001,uW));
 vec2 t=(u-vec2(uDir<0.?.845:.155,.0565))*vec2(1.,2.276);float d=length(t),r=uTap*.16;c+=vec3(1.,.72,.42)*(smoothstep(.012,0.,abs(d-r))*.8+smoothstep(r,0.,d)*.35)*(1.-uTap)*step(.001,uTap);return c;}`, U1 = 'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}';
export function makePhone(rim = { value: 0 }) {
  const g = new T.Group(), mats = look.map((o) => { const m = shine(o); m.userData.o = m.opacity; m.onBeforeCompile = (s) => rimCode(s, o === ink ? { value: 0 } : rim); return m; }); for (const [geo, i, order] of shapes) { const m = new T.Mesh(geo, mats[i]); m.renderOrder = order; g.add(m); }
  // uSky: the real sky, held by the glass where the lens first saw it. The app draws itself over it in light, then its own sky takes its place
  const sm = new T.ShaderMaterial({ uniforms: { ...su, uT: U.uT }, transparent: true, vertexShader: U1, fragmentShader: `#define ICONY ${(330 / Math.round(864 * PH)).toFixed(4)}\n#define ICONW ${(150 / 864).toFixed(4)}\nuniform float uT;` + wake_ + `
vec3 sky(vec2 u){vec2 w=u*uSkyM.xy+uSkyM.zw,s=sign(w-.5),o=max(abs(w-.5)-.5,0.);vec2 far=vec2(.10,s.y<0.?.22:.08);w=mix(w,.5+s*(.5-far*(1.-exp(-o/far))),step(1e-5,o));float sea=smoothstep(.50,.30,w.y)*uFlat;w.x+=sea*.0035*sin(w.y*140.+uT*1.7)*sin(w.y*37.-uT*.9);vec2 q=w-.5;
return texture2D(uSky,w).rgb*pow(1.-min(dot(q,q),.5)*.75,-.62*uFlat)*(1.-smoothstep(.0,1.1,o.y*step(s.y,0.))*uFlat);} // uFlat: takes the dark corners of the lens back out
void main(){vec3 c=page();float m=max(c.r,max(c.g,c.b)),a=smoothstep(0.,1.,uK*2.-(1.-smoothstep(.10,.55,m)));if(uSkyA>0.){vec3 y=sky(u);c=mix(c*a,1.-(1.-y)*(1.-c*a*smoothstep(.12,.42,m)*smoothstep(.945,.925,u.y)),uSkyA);a=max(a,uSkyA);c/=max(a,.001);}gl_FragColor=vec4(c,a*uS);}` });
  const screen = new T.Mesh(flat(PW, PH, RAD_), sm); screen.position.z = 0.0002; screen.renderOrder = 2; g.add(screen);
  // one narrow reflection that slides over the glass as it turns; the interface itself stays clear
  const gloss = new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { uA: { value: 1 } }, vertexShader: 'varying vec2 u;varying vec3 n;void main(){u=uv;n=normalize(normalMatrix*normal);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'uniform float uA;varying vec2 u;varying vec3 n;void main(){float x=u.x+u.y*.42-.02+n.x*1.6,s=smoothstep(.16,.13,abs(x))*.055+smoothstep(.035,.02,abs(x+.24))*.04;gl_FragColor=vec4(vec3(.80,.94,1.)*s*(.35+.65*u.y)*uA,1.);}' }), top = new T.Mesh(flat(PW, PH, RAD_), gloss); top.position.z = 0.002; top.renderOrder = 3; g.add(top); gloss.userData.o = 1; mats.push(gloss); return [g, mats, screen];
}
const [phone, phoneMats, screen] = makePhone({ value: 0.3 }); export { phone, screen }; stageP.add(phone);
/** The sun in the glass lights the air around the phone. */
export const halo = { value: 0 }; { const m = new T.Mesh(new T.PlaneGeometry(7, 7), new T.ShaderMaterial({ transparent: true, depthWrite: false, blending: T.AdditiveBlending, uniforms: { uA: halo }, vertexShader: U1, fragmentShader: 'uniform float uA;varying vec2 u;void main(){vec2 p=(u-.5)*7.;float d=length(max(abs(p)-vec2(.36,1.),0.));gl_FragColor=vec4((vec3(.36,.21,.10)*exp(-d*5.5)+vec3(.10,.17,.17)*exp(-d*1.8)*.42)*uA*smoothstep(3.4,1.6,length(p)),1.);}' })); m.position.set(0, 0.2, -0.2); m.renderOrder = -1; phone.add(m); } Object.assign(phone.userData, { eye: phone.children[shapes.length - 1], gloss: phoneMats.at(-1).uniforms.uA });
{ const l = new T.DirectionalLight('#ffd3a2', 5); l.position.set(-side * 6, 2, 0.5); const k = new T.DirectionalLight('#c8eef0', 3.5); k.position.set(side * 6, 2.5, 0.8); stageP.add(l, k); }
export const solidity = (a, leaving) => { su.uS.value = leaving ? a : Math.min(1, a * 5); fade(phoneMats, a); }, fade = (mats, a) => { for (const m of mats) { if (m.uniforms) m.uniforms.uA.value = a; else m.opacity = m.userData.o * a; } };

/* ---------- the lens: glow, soft distance, a little colour at the edges, grain ---------- */
export const quadCam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1), FV = 'varying vec2 u;void main(){u=uv;gl_Position=vec4(position.xy,0.,1.);}'; const quad = new T.Mesh(new T.PlaneGeometry(2, 2)), post = new T.Scene(); quad.frustumCulled = false; post.add(quad);
export const pass = (m, to) => { quad.material = m; gl.setRenderTarget(to); gl.clear(); gl.render(post, quadCam); };
const rt = (s) => new T.WebGLRenderTarget(4, 4, { type: T.HalfFloatType, samples: s, depthBuffer: !!s }), M = [0, 0, 0, 0, 0, 0].map(() => rt(0)), W = M.map(() => rt(0)); /** held: the glass still has its picture of the sky (a new size empties it). */
export const glass = { held: false }; export const A = rt(4); const seen = new T.WebGLRenderTarget(4, 4, { depthBuffer: false, wrapS: T.MirroredRepeatWrapping, wrapT: T.MirroredRepeatWrapping }); su.uSky.value = seen.texture;
const down = new T.ShaderMaterial({ depthTest: false, uniforms: { t: { value: null }, x: { value: new T.Vector2() }, f: { value: 0 } }, vertexShader: FV, fragmentShader: 'uniform sampler2D t;uniform vec2 x;uniform float f;varying vec2 u;vec3 s(float a,float b){vec3 c=min(texture2D(t,u+vec2(a,b)*x).rgb,vec3(30.));return f>.5?c/(1.+max(c.r,max(c.g,c.b))*.5):c;}void main(){vec3 c=s(0.,0.)*.25+(s(-1.,-1.)+s(1.,-1.)+s(-1.,1.)+s(1.,1.))*.125+(s(-2.,0.)+s(2.,0.)+s(0.,2.)+s(0.,-2.))*.0625;gl_FragColor=vec4(c,1.);}' });
const upm = new T.ShaderMaterial({ depthTest: false, uniforms: { t: { value: null }, s: { value: null }, x: { value: new T.Vector2() } }, vertexShader: FV, fragmentShader: 'uniform sampler2D t,s;uniform vec2 x;varying vec2 u;void main(){vec3 c=texture2D(t,u).rgb*.25;for(int i=-1;i<=1;i+=2)for(int j=-1;j<=1;j+=2)c+=texture2D(t,u+vec2(i,j)*x).rgb*.125;c+=(texture2D(t,u+vec2(x.x,0.)).rgb+texture2D(t,u-vec2(x.x,0.)).rgb+texture2D(t,u+vec2(0.,x.y)).rgb+texture2D(t,u-vec2(0.,x.y)).rgb)*.0625;gl_FragColor=vec4(mix(texture2D(s,u).rgb,c,.62),1.);}' });
export const fu = { a: { value: A.texture }, b: { value: W[0].texture }, soft: { value: W[1].texture }, uK: { value: 0 }, uDim: { value: 0 }, uT: U.uT, uFoot: { value: 1 }, uSide: { value: 0 } };
const fin = new T.ShaderMaterial({ depthTest: false, uniforms: fu, vertexShader: FV, fragmentShader: `uniform sampler2D a,b,soft;uniform float uK,uDim,uT,uFoot,uSide;varying vec2 u;
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
void main(){vec2 c=u-.5;float r=dot(c,c);vec2 o=c*r*.006;vec3 s=vec3(texture2D(a,u+o).r,texture2D(a,u).g,texture2D(a,u-o).b),g=texture2D(b,u).rgb;
s=mix(s,texture2D(soft,u).rgb*1.05,uK);s=s+max(g-.06,0.)*.34;s*=1.-r*.75;s*=mix(1.,.42,uDim);s*=1.-uFoot*.52*smoothstep(.58,.20,u.y);bool up=uSide>1.5;float am=up?uSide-2.:abs(uSide),sd=am*(up?smoothstep(.60,.70,u.y):smoothstep(.45,.62,uSide>0.?u.x:1.-u.x));s=mix(s,min(s,texture2D(soft,u).rgb*1.25+.012),sd);s*=1.-.72*am*(up?smoothstep(.55,.85,u.y):smoothstep(.45,.75,uSide>0.?u.x:1.-u.x));
s=pow(aces(s),vec3(1./2.2));s+=(fract(sin(dot(gl_FragCoord.xy+fract(uT)*61.,vec2(12.9898,78.233)))*43758.5453)-.5)*.022;gl_FragColor=vec4(s,1.);}` });
/** keep: also hold on to what the lens sees now, sharp, for the glass of the phone. */
export function lens(keep) {
  let src = A; M.forEach((m, i) => { down.uniforms.t.value = src.texture; down.uniforms.x.value.set(1 / src.width, 1 / src.height); down.uniforms.f.value = +(i === 0); pass(down, m); src = m; });
  let low = M[5]; for (let i = 4; i >= 0; i--) { upm.uniforms.t.value = low.texture; upm.uniforms.s.value = M[i].texture; upm.uniforms.x.value.set(1 / low.width, 1 / low.height); pass(upm, W[i]); low = W[i]; }
  if (keep) { const k = fu.uK.value, d = fu.uDim.value; fu.uK.value = fu.uDim.value = 0; pass(fin, seen); fu.uK.value = k; fu.uDim.value = d; }
  pass(fin, null);
}
/** A frame with little height (a phone on its side, a very small phone): the opening sun makes room for the words. Decided when the width changes, not when a toolbar hides. */
const LOW = matchMedia('(max-height:520px) and (min-aspect-ratio:9/10),(max-height:600px) and (max-aspect-ratio:9/10)');
let q = 1; export function size() { if (innerWidth !== view.w) view.low = LOW.matches; const w = innerWidth, h = canvas.clientHeight, d = Math.min(devicePixelRatio, 2, Math.sqrt(1.9e6 / (w * h))) * q; if (w === view.w && h === view.h && d === view.d) return; Object.assign(view, { w, h, d, tall: w / h < 0.9, half: 10 * Math.tan((camP.fov * Math.PI) / 360) }); gl.setPixelRatio(d); gl.setSize(w, h, false); const W1 = Math.round(w * d), H1 = Math.round(h * d); A.setSize(W1, H1); if (seen.width !== W1 || seen.height !== H1) { seen.setSize(W1, H1); glass.held = false; } M.forEach((m, i) => { const k = 2 ** (i + 1); m.setSize(Math.ceil(W1 / k), Math.ceil(H1 / k)); W[i].setSize(Math.ceil(W1 / k), Math.ceil(H1 / k)); }); camP.aspect = U.uAsp.value = w / h; camP.updateProjectionMatrix(); U.uPx.value = d; }
addEventListener('resize', size); size();

const thumb = matchMedia('(hover:none) and (pointer:coarse)'); let goal = 0, pos = 0, mx = 0, my = 0, rest = 0, back = 0, forced = null, start = 0, last = 0, slow = 16, clock = 0, dirty = 1;
/** How far the page scrolls while the film is on it. Measured on the pinned frame, not on the window: a phone's toolbar comes and goes under the thumb, and the film must not move with it. */
export const filmTop = () => $('#road').offsetHeight - $('.pin').offsetHeight;
/** Follow the scroll. draw(u, seconds, how far the opening has played). */
export function run(draw, LENGTH) {
  const road = $('#road'), read = () => { const h = filmTop(); goal = clamp(scrollY / Math.max(1, h)) * LENGTH; rest = clamp((scrollY - h) / Math.max(1, doc.scrollHeight - innerHeight - h)); dirty = 1; };
  addEventListener('scroll', read, { passive: true }); addEventListener('resize', read); read(); pos = goal; back = rest;
  requestAnimationFrame(function frame(ms) {
    if (!doc.classList.contains('film')) return; requestAnimationFrame(frame); if (document.hidden || (still && !dirty && forced === null)) { last = ms; return; } dirty = 0;
    const raw = ms - last, dt = Math.min(0.05, raw / 1000); last = ms; start ||= ms; clock += still ? 0 : dt;
    // a weak graphics chip gets fewer pixels, never fewer scenes
    if (raw < 200) { slow = slow * 0.96 + raw * 0.04; if (ms - start > 4000 && slow > 18.5 && q > 0.5) { q -= 0.12; slow = 16; size(); } }
    pos = forced ?? (still ? goal : pos + (goal - pos) * (1 - Math.exp(-dt * (thumb.matches ? 16 : 6)))); back = still ? rest : back + (rest - back) * (1 - Math.exp(-dt * 4)); mouse.x += (mx - mouse.x) * (1 - Math.exp(-dt * 3)); mouse.y += (my - mouse.y) * (1 - Math.exp(-dt * 3));
    U.uT.value = clock + 20; draw(pos, clock + 20, still || forced !== null ? film.intro : clamp((ms - start - 500) / 4200), forced === null ? back : 0);
  });
}
export const wake = () => { dirty = 1; };
window.film = { intro: 1, seek: (u) => { forced = u; dirty = 1; }, get q() { return q; }, get pos() { return pos; } };
await new Promise((ok) => setTimeout(ok)); // the browser breathes between the parts of the scene
