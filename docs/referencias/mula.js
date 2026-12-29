// La mula y su carreta, con las mismas medidas y ejes del juego:
// Y arriba, -Z adelante, el piso de la caja en Y = -2. Studs = unidades.
// Todo son bloques, bolas, cilindros y cuñas, como las Parts de Roblox.
import * as T from 'https://cdn.jsdelivr.net/npm/three@0.170.0/build/three.module.js';
const rad=g=>g*Math.PI/180,sen=Math.sin,PI=Math.PI,cl=(x,a,b)=>Math.min(b,Math.max(a,x)),mez=(a,b,k)=>a+(b-a)*k;
const mat=(c,r=.8)=>new T.MeshStandardMaterial({color:c,roughness:r});
const caja=new T.BoxGeometry(1,1,1),bola=new T.SphereGeometry(.5,20,14),cil=new T.CylinderGeometry(.5,.5,1,20);
// Cuña simétrica: base ancha abajo, punta arriba (2 WedgeParts en Roblox).
const punta=(()=>{const g=new T.CylinderGeometry(.02,.7071,1,4);g.rotateY(PI/4);return g})();
const G={caja,bola,cil,punta};
function pieza(p,f,[w,h,d],[x,y,z],m,[a,b,c]=[0,0,0]){const o=new T.Mesh(G[f],m.isMaterial?m:mat(m));o.scale.set(w,h,d);o.position.set(x,y,z);o.rotation.set(rad(a),rad(b),rad(c));o.castShadow=o.receiveShadow=true;p.add(o);return o}
const nudo=(p,x,y,z)=>{const g=new T.Group();g.position.set(x,y,z);p.add(g);return g};
export const nuevoEstado=()=>({fase:0,ruta:0,accion:null,t:0,reloj:0,nombre:'',pisada:[],muelle:{oreja:0,vOreja:0,cola:0,vCola:0},aire:0});

// Largo de las orejas: 26 % más cortas que la primera versión, pedido por Acano.
const LARGO_OREJA=.74;

export function crearMula(nueva){
 const raiz=new T.Group(),cu=nudo(raiz,0,0,0),m={raiz,cu,patas:[],orejas:[],ojos:[],nueva};
 const piel=mat(nueva?'#9a5f34':'#7d5232'),crin=mat(nueva?'#2e1b14':'#372416'),cana=mat(nueva?'#6b3f24':'#553823'),hoc=mat(nueva?'#f0cfa6':'#c8aa8c'),casco=mat('#2d2620'),manta=mat('#e3061b'),blanco=mat('#ffffff',.4),negro=mat('#141214',.3);
 pieza(cu,'cil',[1.9,3.2,1.9],[0,.3,.2],piel,[90,0,0]);
 pieza(cu,'bola',nueva?[2.05,2.15,2.05]:[1.95,1.95,1.95],[0,.35,-1.35],piel);pieza(cu,'bola',nueva?[2.15,2.1,2.1]:[2,2,2],[0,.45,1.75],piel);
 // Cuello con bisagra en la base; la cabeza cuelga del cuello.
 const cue=m.cuello=nudo(cu,0,.6,-1.5);cue.rotation.x=rad(-30);
 pieza(cue,'caja',nueva?[.95,2.1,1.1]:[.85,2,1],[0,.85,0],piel);
 if(nueva)for(let i=0;i<4;i++)pieza(cue,'punta',[.34,.75,.62],[0,.15+i*.5,.62],crin,[62,0,0]);else pieza(cue,'caja',[.26,1.9,.45],[0,.9,.65],crin);
 const cab=m.cabeza=nudo(cue,0,1.75,-.1);
 if(!nueva){
  pieza(cab,'caja',[.9,.9,1.7],[0,.05,-.55],piel);pieza(cab,'caja',[.95,.8,.5],[0,0,-1.3],hoc);pieza(cab,'caja',[.3,.3,.45],[0,.5,-.2],crin);
  for(const s of[-1,1]){pieza(cab,'bola',[.26,.26,.26],[.45*s,.2,-.65],negro);const o=nudo(cab,.27*s,.4,0);o.rotation.set(rad(45),0,rad(-15*s));pieza(o,'caja',[.34,2.2,.14],[0,1.1,0],piel);pieza(o,'caja',[.19,1.6,.05],[0,1,-.08],hoc)}
 }else{
  pieza(cab,'caja',[1.15,1.15,1.35],[0,.1,-.45],piel);pieza(cab,'caja',[1.05,.72,.95],[0,.02,-1.4],hoc);
  m.quijada=nudo(cab,0,-.3,-.75);pieza(m.quijada,'caja',[.9,.26,1.15],[0,-.13,-.5],hoc);m.dientes=pieza(m.quijada,'caja',[.7,.16,.12],[0,.07,-1.02],blanco);
  pieza(cab,'punta',[.55,.8,.5],[0,.75,-.55],crin,[-48,0,0]);
  for(const s of[-1,1]){pieza(cab,'bola',[.14,.18,.12],[.28*s,.18,-1.87],negro);
   const o=nudo(cab,.58*s,.28,-.62);const b=pieza(o,'bola',[.24,.62,.56],[0,0,0],blanco),p=pieza(o,'bola',[.12,.32,.28],[.1*s,0,-.08],negro),l=nudo(o,0,.02,0);pieza(l,'caja',[.34,.3,.66],[.02*s,.3,0],piel);m.ojos.push({b,p,l,s});
   const e=nudo(cab,.36*s,.6,.02),k=LARGO_OREJA;pieza(e,'caja',[.52,1.15*k,.2],[0,.55*k,0],piel);const q=nudo(e,0,1.1*k,0);pieza(q,'punta',[.52,1.05*k,.2],[0,.5*k,0],piel);pieza(e,'caja',[.3,k,.06],[0,.6*k,-.11],hoc);pieza(q,'punta',[.3,.75*k,.06],[0,.36*k,-.11],hoc);m.orejas.push({e,q,s})}
 }
 // Patas en orden: atrás izq., atrás der., adelante izq., adelante der.
 for(const[z,del]of[[1.7,0],[-1.3,1]])for(const x of[-.62,.62]){const h=nudo(cu,x,-.1,z);pieza(h,'caja',nueva?[.72,1,.82]:[.6,.9,.65],[0,-.4,0],piel);const r=nudo(h,0,-.85,0);pieza(r,'caja',nueva?[.48,.85,.5]:[.42,.9,.42],[0,-.38,0],cana);pieza(r,'caja',nueva?[.66,.36,.74]:[.52,.3,.58],[0,nueva?-.87:-.9,0],casco);m.patas.push({h,r,del})}
 const col=m.cola=nudo(cu,0,1,2.6);col.rotation.x=rad(35);pieza(col,'caja',nueva?[.28,.28,1.1]:[.28,.28,1.8],[0,0,nueva?.5:.9],crin);m.cola2=nudo(col,0,0,nueva?.95:1.6);nueva?pieza(m.cola2,'punta',[.6,1,.6],[0,0,.35],crin,[90,0,0]):pieza(m.cola2,'bola',[.6,.6,.6],[0,0,.2],crin);
 pieza(cu,'caja',[2.15,.14,1.6],[0,1.3,-.2],manta);for(const s of[-1,1]){pieza(cu,'caja',[.14,1,1.6],[1.05*s,.8,-.2],manta);pieza(cu,'caja',[.16,.16,1.62],[1.05*s,.36,-.2],nueva?'#ffd60a':'#fafaf5')}
 pieza(cu,'caja',nueva?[2.25,2.2,.24]:[2.02,1.9,.2],[0,.35,-1.2],nueva?'#ffd60a':'#d8b43a');
 return m}

export function crearCarreta(nueva){
 const raiz=new T.Group(),t=nudo(raiz,0,0,2.4),c={raiz,t,ruedas:[]};
 const mad=mat(nueva?'#d9984f':'#7a4a2c'),pinta=mat(nueva?'#0e8f86':'#6b4026'),borde=mat(nueva?'#ffd60a':'#6b4026'),oscuro=mat('#201d22'),aro=mat(nueva?'#e3061b':'#8790a0');
 pieza(t,'caja',[2.5,.22,4],[0,-.45,3],mad);
 for(const s of[-1,1]){pieza(t,'caja',[.16,.42,3],[1.25*s,-.05,3.5],pinta);pieza(t,'caja',[.16,.42,3],[1.25*s,.45,3.5],pinta);for(const z of[2.1,3.5,4.9])pieza(t,'caja',[.24,1.25,.2],[1.3*s,.2,z],borde);
  pieza(t,'cil',[.18,5.2,.18],[1.2*s,-.15,-.8],borde,[88,0,0]);
  const g=nudo(t,1.62*s,-.95,3.7);pieza(g,'cil',[2.1,.42,2.1],[0,0,0],oscuro,[0,0,90]);pieza(g,'cil',[1.25,.48,1.25],[0,0,0],aro,[0,0,90]);for(const a of nueva?[0,60,120]:[0])pieza(g,'caja',[.54,1.2,.16],[0,0,0],nueva?'#ffffff':'#3a3f48',[a,0,0]);c.ruedas.push(g)}
 pieza(t,'caja',[2.5,.9,.16],[0,.2,5],pinta);
 if(nueva){for(let i=0;i<16;i++)pieza(t,'caja',[.2,.2,.75],[-.8+(i%4)*.52,-.1+(i>>2)%2*.22,2.9+(i>>3)*.95],i%5?'#8fc23a':'#ffd60a',[0,i*37,0]);
  c.flecos=[];for(let i=0;i<5;i++){const f=nudo(t,-1+i*.5,-.25,5.12);pieza(f,'punta',[.36,.5,.06],[0,-.25,0],['#ffd60a','#ffffff','#e3061b'][i%3],[180,0,0]);c.flecos.push(f)}}
 const a=c.con=nudo(t,0,-.2,1.6);pieza(a,'caja',[1.1,1.1,.6],[0,.85,0],nueva?'#ffffff':'#7f94b5');const h=c.cab=nudo(a,0,1.45,0);pieza(h,'caja',[.68,.66,.66],[0,.35,0],'#e8b98a');const so=c.som=nudo(h,0,.68,0);pieza(so,'cil',[1.6,.12,1.6],[0,0,0],nueva?'#fff3cf':'#d9b765');pieza(so,'cil',[.8,.42,.8],[0,.22,0],nueva?'#fff3cf':'#d9b765');if(nueva)pieza(so,'cil',[.84,.13,.84],[0,.1,0],'#0b0a0c');
 for(const s of[-1,1]){pieza(a,'caja',[.42,.42,1.2],[.3*s,.2,-.5],'#24407d');pieza(a,'caja',[.4,.85,.4],[.3*s,-.2,-1.05],'#24407d');const b=nudo(a,.72*s,1.2,0);pieza(b,'caja',[.34,.34,1.15],[0,-.1,-.5],'#e8b98a');(c.brazos??=[]).push(b)}
 return c}

// ── Ritmos ──────────────────────────────────────────────────────────────────
// Fases: en qué parte del ciclo pisa cada pata (atrás izq., atrás der.,
// adelante izq., adelante der.). apoyo = parte del ciclo con la pata en el piso.
const RITMOS={
 paso:{fases:[0,.5,.25,.75],apoyo:.62,giro:20,dobla:38,sube:.05,cabeceo:1.5,cuello:4},
 trote:{fases:[0,.5,.5,0],apoyo:.45,giro:28,dobla:62,sube:.2,cabeceo:1.5,cuello:3},
 galope:{fases:[0,.12,.42,.54],apoyo:.28,giro:44,dobla:85,sube:.42,cabeceo:7,cuello:11}};
const ritmo=v=>{const p=cl((v-8)/8,0,1),g=cl((v-26)/12,0,1),r={fases:[]};for(const k of['apoyo','giro','dobla','sube','cabeceo','cuello'])r[k]=mez(mez(RITMOS.paso[k],RITMOS.trote[k],p),RITMOS.galope[k],g);
 const a=v<12?RITMOS.paso:v<32?RITMOS.trote:RITMOS.galope;r.fases=a.fases;r.nombre=v<1?'Quieta: respira y mueve una oreja':v<12?'Paso':v<32?'Trote':v<75?'Galope':'Galope con turbo';return r};
export const ciclosPorSegundo=v=>v<1?0:Math.min(3.1,.9+v*.034);
const pico=(t,a,b)=>t<a||t>b?0:sen((t-a)/(b-a)*PI);

export function posar(m,c,st,v,dt,nueva){
 st.t+=dt;st.reloj+=dt;const D={salto:1,golpe:1.1,susto:1.2,fiesta:2.4}[st.accion]||0;if(st.accion&&st.t>D){st.accion=null}
 const a=st.accion,t=st.t,q=st.reloj,mov=cl(v/14,0,1),turbo=cl((v-70)/20,0,1);
 let alto=0,cab=0,gz=0,aire=0,girar=0;
 if(a=='salto'){const u=t/D;alto=2.3*4*u*(1-u);cab=mez(18,-16,u);aire=cl(alto/.6,0,1)}
 if(a=='golpe'){const k=1-t/D;gz=22*k*sen(t*2.5*2*PI);const u=cl(t/.6,0,1);girar=360*(1-(1-u)**2);alto=1.2*sen(u*PI)+(u<1?.8*sen(u*PI):0)}
 st.aire=aire;c.raiz.position.y=alto*.8;
 for(const g of c.ruedas)g.rotation.x-=v*dt/1.05;
 if(!nueva){ // Lo que hace hoy el juego: solo rebota y se inclina el cuerpo entero.
  st.ruta+=v*dt;m.cu.position.y=alto+Math.abs(sen(st.ruta*.11*PI))*.12*mov;m.cu.rotation.set(rad(cab*.8),0,rad(gz+girar));c.t.rotation.set(rad(-cab*.4),0,rad(gz*.4));c.t.position.y=Math.abs(sen(st.ruta*.2*PI))*.06*mov;st.nombre='';st.pisada=[];return}
 const r=ritmo(v),f0=st.fase;st.fase=(st.fase+ciclosPorSegundo(v)*dt)%1;st.pisada=[];
 const f=st.fase,w=2*PI*f;
 m.patas.forEach((p,i)=>{const u=(f-r.fases[i]+1)%1,u0=(f0-r.fases[i]+1)%1;if(u<u0&&mov>.4&&!aire)st.pisada.push(i);
  let g,d=0;
  if(u<r.apoyo)g=mez(r.giro,-r.giro,u/r.apoyo); // en el piso: va hacia atrás parejo
  else{const s=(u-r.apoyo)/(1-r.apoyo),e=s*s*(3-2*s);g=mez(-r.giro,r.giro,e);d=r.dobla*sen(PI*Math.min(1,s*1.08))} // en el aire: se dobla y vuelve adelante
  g*=mov;d*=mov;
  if(aire){g=mez(g,p.del?48:-42,aire);d=mez(d,p.del?70:22,aire)}
  if(a=='fiesta'&&p.del){const k=pico(t,.1,1.5);g=mez(g,50+18*sen(t*14+i*PI),k);d=mez(d,75,k)}
  if(a=='susto'){const k=pico(t,0,1);g=mez(g,p.del?26:-24,k);d*=1-k}
  if(v<1&&i==3&&!a){const k=pico(q%5,3.6,4.5);g=30*k*Math.abs(sen(q*7));d=60*k} // rasca el piso
  p.h.rotation.x=rad(g);p.r.rotation.x=rad(p.del?-d:d*.62)});
 // Cuerpo: sube cuando las cuatro patas están en el aire (fase ~0,9) y cabecea.
 const sube=r.sube*mov*(.5+.5*Math.cos(w-2*PI*.92)),cb=r.cabeceo*mov*sen(w+.7);
 const resp=v<1?.04*sen(q*2.2):0,fi=a=='fiesta'?34*pico(t,.05,1.7):0;
 const cae=a=='salto'?-.4*pico(t,.94,1):0,brinco=a=='susto'?.9*pico(t,0,.4):0;
 m.cu.position.y=alto+sube-.12*mov+resp+cae+brinco+fi*.028;m.cu.position.z=fi*.02;
 m.cu.rotation.set(rad(cb+cab+fi),0,rad(gz+girar));
 const est=1+.05*sen(w)*mov*cl((v-26)/12,0,1);m.cu.scale.set(1,1/est,est);
 // Cuello y cabeza compensan el cabeceo: la mirada casi no se mueve.
 m.cuello.rotation.x=rad(-30-16*turbo-8*mov*cl(v/60,0,1)-cb*.9+r.cuello*mov*sen(w+2.2)*.5+(a=='susto'?22*pico(t,0,1):0)-fi*.3);
 m.cabeza.rotation.x=rad(-6-cb*.3+14*turbo+(a=='fiesta'?14*sen(t*16)*pico(t,.1,2.2):0)+(v<1?3*sen(q*1.1):0));
 m.cabeza.rotation.z=rad(a=='golpe'?16*sen(t*11)*(1-t/D):0);
 // Orejas y cola con resorte: llegan tarde y se pasan un poco.
 const K=st.muelle,quieren=a=='susto'?-14:28+46*cl(v/70,0,1)+cb*2-(a=='fiesta'?35:0),qc=mez(70,42,cl(v/60,0,1))-(a=='susto'?25:0)+cb*2;
 for(const[x,y,z,h]of[['oreja','vOreja',quieren,160],['cola','vCola',qc,90]]){if(st.fijo&&!dt){K[x]=z;continue}const n=4;for(let i=0;i<n;i++){K[y]+=((z-K[x])*h-K[y]*9)*dt/n;K[x]+=K[y]*dt/n}}
 m.orejas.forEach(({e,q:pu,s})=>{const tic=v<1&&s>0?28*pico(q%3.2,1.2,1.5):0;e.rotation.set(rad(K.oreja+tic),0,rad(-s*(a=='susto'?8:20)+s*(a=='golpe'?10*sen(t*13):0)));pu.rotation.x=rad((K.oreja-28)*.35-K.vOreja*.02)});
 m.cola.rotation.x=rad(K.cola);m.cola.rotation.y=rad(16*sen(w-1)*mov+(v<1?22*sen(q*1.7):0)+(a=='fiesta'?30*sen(t*15):0));m.cola2.rotation.y=rad(20*sen(w-2)*mov);m.cola2.rotation.x=rad(-10+12*sen(w-1.8)*mov);
 // Cara: párpado (0 abierto, 1 cerrado), inclinación de ceja y boca.
 let par=0,ceja=0,ojo=1,boca=3;if(v>40){par=.3;ceja=16;boca=7}if(turbo>.3){par=.42;ceja=24;boca=20}
 if(!a&&q%3.4<.13)par=1;if(a=='susto'||a=='salto'){par=-.3;ceja=-8;ojo=1.25;boca=22}if(a=='fiesta'){par=.5;ceja=-14;boca=16+12*sen(t*16)}if(a=='golpe'){par=0;ojo=1.2;boca=16}
 m.quijada.rotation.x=rad(-boca);
 for(const{b,p,l,s}of m.ojos){b.scale.set(.24,.62*ojo,.56*ojo);l.position.y=.02-.42*par+(par<0?.12:0);l.rotation.x=rad(-ceja);const gi=a=='golpe'?t*13:0;p.position.set(.1*s,a=='golpe'?.13*sen(gi):0,a=='golpe'?.13*Math.cos(gi):-.08);p.scale.set(.12,.32*(a=='susto'?.6:1),.28*(a=='susto'?.6:1))}
 // Carreta: responde un poco después que la mula. Conductor y sombrero también.
 c.t.rotation.set(rad(-cb*.22-cab*.5),0,rad(gz*.45+1.3*sen(w*.5+q)*mov));c.t.position.y=.07*Math.abs(sen(w+1))*mov;
 c.con.rotation.x=rad(-12*cl(v/60,0,1)-10*turbo+cb*.8+(aire?14*aire:0));c.con.position.y=-.2+.12*Math.abs(sen(w+1.6))*mov+.5*aire;c.cab.rotation.x=rad(8*mov-cb*.6);c.som.position.y=.68+.1*Math.max(0,sen(w+2.4))*mov+.45*aire;c.som.rotation.x=rad(6*aire);
 c.brazos.forEach((b,i)=>b.rotation.x=rad(7*sen(w+1)*mov+(a=='fiesta'?95*pico(t,.1,2.3):0)+(a=='golpe'?40*sen(t*12+i*PI)*(1-t/D):0)));
 c.flecos.forEach((g,i)=>g.rotation.x=rad(-26*mov-14*turbo+10*sen(q*13+i)*mov));
 st.nombre=a?{salto:'Salto: recoge las patas y cae agachada',golpe:'Golpe: ojos mareados y vuelta',susto:'Susto: ojos grandes y orejas arriba',fiesta:'Ganó: se para en dos patas'}[a]:r.nombre}
