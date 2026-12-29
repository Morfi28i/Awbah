// The last scene only: tonight's moon comes apart into light and becomes the dome.
import { T, U, PH, lerp } from './core.js';
const N = innerWidth < 700 ? 60000 : 95000;
export const far = new T.Scene(), u = { ...U, uK: { value: 0 }, uA: { value: 0 }, uFrom: { value: new T.Matrix4() }, uTo: { value: new T.Matrix4() }, uM: { value: new T.Vector2(9, 9) }, uSpin: { value: 0 }, uDome: { value: 0 }, uHi: { value: 1 } };
const mat = new T.ShaderMaterial({ uniforms: u, transparent: true, depthTest: false, depthWrite: false, blending: T.AdditiveBlending, vertexShader: `attribute vec3 aTo,aC,aD;attribute vec4 aS;uniform float uT,uK,uPx,uSpin,uAsp,uDome,uHi;uniform mat4 uFrom,uTo;uniform vec2 uM;varying vec3 vC;varying float vA;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
vec3 flow(vec3 p){return vec3(sin(p.y*1.7+uT*.31)+cos(p.z*2.3),sin(p.z*1.9+uT*.27)+cos(p.x*2.1),sin(p.x*1.6)+cos(p.y*2.2+uT*.23));}
void main(){vec3 a=(uFrom*vec4(position,1.)).xyz,to=aTo;
 if(uDome>.5){float d=length(to.xy),ring=step(.52,d)+step(1.,d)+step(1.5,d)+step(2.05,d)+step(2.65,d);to.xy=rot(uSpin*(1.-2.*mod(ring,2.))*(.6+.4/(.4+d)))*to.xy;to+=flow(to*1.4+aS.x*2.)*.012;}
 vec3 b=(uTo*vec4(to,1.)).xyz;
 // it peels off from the top down, rises in one stream, and lands the same way
 float k=clamp(uK*1.8-aS.x*.38-clamp(.5-a.y/uHi*.5,0.,1.)*.42,0.,1.);k=k*k*k*(k*(6.*k-15.)+10.);
 vec3 p=mix(a,b,k);float air=sin(k*3.14159);vec2 mid=mix(a.xy,b.xy,.5);p.xy=mid+rot(air*(.35+aS.x*.5)*(1.-k))*(p.xy-mid);
 p+=flow(p*.8+aS.x*2.4)*air*.24;p.y+=air*(.35+aS.w*.5);p.z+=air*(aS.w-.3)*2.6;
 vec4 m=viewMatrix*vec4(p,1.);gl_Position=projectionMatrix*m;vec2 s=gl_Position.xy/gl_Position.w,q=(s-uM)*vec2(uAsp,1.);float push=exp(-dot(q,q)*26.)*max(air,uDome*k);gl_Position.xy+=normalize(q+1e-4)/vec2(uAsp,1.)*push*.07*gl_Position.w;
 float z=-m.z,blur=abs(z-10.)*.12*max(air,uDome*k*.6),big=mix((1.5+aS.w*1.7)*(10./max(z,1.))+blur*1.5,1.75,(1.-air)*(1.-uDome*k));gl_PointSize=uPx*min(6.,big);if(z<1.2)gl_Position=vec4(2.,2.,2.,1.);
 vC=mix(aC,aD,k)*(1.1+air*.5)+vec3(.30,.15,.05)*air;vA=mix(1.,.65+.35*sin(uT*(.6+aS.w*2.)+aS.x*60.),max(air,uDome*k))/(1.+blur*blur*2.2)*smoothstep(1.2,3.5,z);}`,
fragmentShader: 'uniform float uA;varying vec3 vC;varying float vA;void main(){float d=length(gl_PointCoord-.5);gl_FragColor=vec4(vC*smoothstep(.5,.12,d)*vA*uA,1.);}' });
const geo = new T.BufferGeometry(), sd = new Float32Array(N * 4); for (let i = 0; i < N * 4; i++) sd[i] = Math.random(); geo.setAttribute('aS', new T.BufferAttribute(sd, 4));
const pts = new T.Points(geo, mat); pts.frustumCulled = false; far.add(pts);
const form = (fill) => { const p = new Float32Array(N * 3), c = new Float32Array(N * 3); fill((i, x, y, z, r, g, b) => { p[i * 3] = x; p[i * 3 + 1] = y; p[i * 3 + 2] = z; c[i * 3] = r; c[i * 3 + 1] = g; c[i * 3 + 2] = b; }); return [new T.BufferAttribute(p, 3), new T.BufferAttribute(c, 3)]; };
export const forms = {}; const R = Math.random;
let a = '', b = ''; export function between(from, to) { if (from === a && to === b) return; a = from; b = to; geo.setAttribute('position', forms[from][0]); geo.setAttribute('aC', forms[from][1]); geo.setAttribute('aTo', forms[to][0]); geo.setAttribute('aD', forms[to][1]); u.uDome.value = +(to === 'dome'); }
const v = new T.Vector3();
export function moonForm(img, sun) { const cv = Object.assign(document.createElement('canvas'), { width: 512, height: 256 }), x = cv.getContext('2d', { willReadFrequently: true }); x.setTransform(1, 0, 0, -1, 0, 256); x.drawImage(img, 0, 0, 512, 256); const d = x.getImageData(0, 0, 512, 256).data; forms.moon = form((put) => { for (let i = 0; i < N; i++) { v.randomDirection(); v.z = Math.abs(v.z); const g = d[(((0.5 - Math.asin(v.y) / Math.PI) * 255) | 0) * 2048 + (((Math.atan2(v.x, v.z) / 6.2832 + 0.5) * 511) | 0) * 4] / 255, l = Math.max(0.03, v.dot(sun)) * g * 1.1; put(i, v.x, v.y, v.z, l, l * 0.97, l * 0.9); } }); }
/** The dome: strapwork of eight and sixteen-fold stars, ring over ring, rising away from the eye. */
export function domeForm() {
  const seg = [], TAU = Math.PI * 2, P = (r, th) => [r * Math.cos(th), r * Math.sin(th), -Math.sqrt(Math.max(0, 1 - (r / 3.6) ** 2)) * 5.2 + 3.4];
  const star = (n, r0, r1, off) => { for (let i = 0; i < n * 2; i++) seg.push([i % 2 ? r1 : r0, (i / (n * 2)) * TAU + off, i % 2 ? r0 : r1, ((i + 1) / (n * 2)) * TAU + off]); }, circ = (r) => { for (let i = 0; i < 48; i++) seg.push([r, (i / 48) * TAU, r, ((i + 1) / 48) * TAU]); };
  star(8, 0.3, 0.12, 0); star(8, 0.3, 0.2, 0); circ(0.12); star(8, 0.42, 0.24, 0); star(8, 0.42, 0.24, TAU / 16); circ(0.52);
  for (const [r0, r1, n] of [[0.55, 1.0, 16], [0.95, 1.5, 16], [1.42, 2.05, 16], [1.95, 2.65, 32], [2.55, 3.3, 32]]) { for (let k = 0; k < n; k++) { const t0 = (k / n) * TAU, st = TAU / n; for (const m of [1, 2, 3]) seg.push([r0, t0, r1, t0 + st * m * 0.5], [r0, t0, r1, t0 - st * m * 0.5]); } circ(r1); circ(r1 + 0.035); }
  const len = seg.map(([r0, t0, r1, t1]) => { const p = P(r0, t0), q = P(r1, t1); return Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]); }), sum = len.reduce((x, y) => x + y); let s = 0, acc = 0;
  forms.dome = form((put) => { for (let i = 0; i < N; i++) { const want = (i / N) * sum; while (acc + len[s] < want && s < seg.length - 1) acc += len[s++]; const f = R(), [r0, t0, r1, t1] = seg[s], p = P(r0, t0), q = P(r1, t1), j = 0.006 + 0.03 * R() ** 6, m = R() ** 3; put(i, lerp(p[0], q[0], f) + (R() - 0.5) * j, lerp(p[1], q[1], f) + (R() - 0.5) * j, lerp(p[2], q[2], f), lerp(1, 0.45, m) * 0.9, lerp(0.5, 0.86, m) * 0.9, lerp(0.17, 0.9, m) * 0.9); } });
}
await new Promise((ok) => setTimeout(ok)); // the browser breathes between the parts of the scene
