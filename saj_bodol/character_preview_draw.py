import utils.http_session
import utils.transport
import utils.session
import sys,math
HEAD="M270 168 C362 168 398 250 392 335 C389 408 350 474 270 494 C190 474 151 408 148 335 C142 250 178 168 270 168 Z"
TORSO="M40 960 L40 720 Q50 640 170 606 L226 584 Q270 618 314 584 L370 606 Q490 640 500 720 L500 960 Z"
defs=f'''<defs>
<radialGradient id="bg" cx="50%" cy="38%" r="75%"><stop offset="0" stop-color="#2a1d12"/><stop offset=".6" stop-color="#0b0807"/><stop offset="1" stop-color="#000"/></radialGradient>
<radialGradient id="skin" cx="42%" cy="34%" r="72%"><stop offset="0" stop-color="#9a5a30"/><stop offset=".55" stop-color="#6f3d1e"/><stop offset="1" stop-color="#452310"/></radialGradient>
<linearGradient id="neck" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3a1d0d"/><stop offset=".5" stop-color="#64361a"/><stop offset="1" stop-color="#74401f"/></linearGradient>
<radialGradient id="iris" cx="50%" cy="60%" r="60%"><stop offset="0" stop-color="#ffd35a"/><stop offset=".7" stop-color="#e08a1c"/><stop offset="1" stop-color="#8a4a0c"/></radialGradient>
<linearGradient id="gold" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffe27a"/><stop offset=".5" stop-color="#e9a820"/><stop offset="1" stop-color="#a86a08"/></linearGradient>
<filter id="blur"><feGaussianBlur stdDeviation="7"/></filter><filter id="soft"><feGaussianBlur stdDeviation="3"/></filter>
<clipPath id="headc"><path d="{HEAD}"/></clipPath><clipPath id="pan"><rect width="540" height="960"/></clipPath>
<clipPath id="low"><rect x="0" y="588" width="540" height="400"/></clipPath><clipPath id="torsoc"><path d="{TORSO}"/></clipPath>
<pattern id="chk" width="46" height="46" patternUnits="userSpaceOnUse" patternTransform="rotate(-18)"><rect width="46" height="46" fill="#d3171e"/><rect y="17" width="46" height="12" fill="#1b2f86"/><rect x="17" width="12" height="46" fill="#1b2f86"/><rect y="22" width="46" height="2" fill="#fff" opacity=".8"/><rect x="22" width="2" height="46" fill="#fff" opacity=".8"/></pattern>
<pattern id="nem" width="26" height="26" patternUnits="userSpaceOnUse"><rect width="26" height="26" fill="#f0b724"/><rect width="26" height="12" fill="#1650c4"/></pattern>
<pattern id="nemv" width="26" height="26" patternUnits="userSpaceOnUse" patternTransform="rotate(78)"><rect width="26" height="26" fill="#f0b724"/><rect width="26" height="12" fill="#1650c4"/></pattern>
</defs>'''
def mir(s): return s+f'<g transform="translate(540 0) scale(-1 1)">{s}</g>'
def face(lips=("#4b1d1c","#7a322c"),liner=""):
  eye='''<path d="M186 338 Q220 304 254 336 Q220 360 186 338 Z" fill="#fff6e6"/>
<circle cx="221" cy="335" r="16.5" fill="url(#iris)"/><circle cx="221" cy="335" r="7" fill="#150a04"/><circle cx="227" cy="329" r="4.2" fill="#fff"/>
<path d="M184 339 Q220 300 256 336" fill="none" stroke="#140803" stroke-width="6.5" stroke-linecap="round"/>
<path d="M190 342 Q220 361 252 339" fill="none" stroke="#2a1208" stroke-width="2.5" stroke-linecap="round"/>
<path d="M176 300 Q214 278 258 303 L256 318 Q214 297 180 313 Z" fill="#120704"/>
<ellipse cx="196" cy="392" rx="30" ry="15" fill="#c27a45" opacity=".28" transform="rotate(-18 196 392)"/>
<ellipse cx="249" cy="411" rx="12.5" ry="9" fill="#4a2410"/><ellipse cx="252" cy="414" rx="6" ry="4" fill="#1e0c05"/>'''
  s=mir(eye)+mir(liner)
  s+='''<path d="M262 345 Q256 388 246 402" fill="none" stroke="#4a2410" stroke-width="3" opacity=".7"/>
<ellipse cx="270" cy="404" rx="15" ry="11" fill="#8a4f29"/><ellipse cx="266" cy="398" rx="6" ry="4" fill="#c98a55" opacity=".7"/>
<path d="M273 250 Q277 300 273 372" fill="none" stroke="#b9774a" stroke-width="5" opacity=".35" stroke-linecap="round"/>'''
  s+=f'''<path d="M224 446 Q248 432 270 441 Q292 432 316 446 Q270 458 224 446 Z" fill="{lips[0]}"/>
<path d="M228 449 Q270 486 312 449 Q270 461 228 449 Z" fill="{lips[1]}"/><path d="M252 463 Q270 471 288 463" fill="none" stroke="#fff" stroke-width="3" opacity=".25" stroke-linecap="round"/>
<path d="M220 445 Q216 441 214 436 M320 445 Q324 441 326 436" fill="none" stroke="#2a1208" stroke-width="3" stroke-linecap="round"/>
<path d="M236 505 Q270 516 304 505" fill="none" stroke="#2c1408" stroke-width="2" opacity=".5"/>'''
  return s
def body(torso_fill="#161616",stroke="#3a2a18"):
  return f'''<path d="{TORSO}" transform="translate(7 -3)" fill="#f2b44a" opacity=".55" filter="url(#soft)"/>
<path d="{TORSO}" fill="{torso_fill}" stroke="{stroke}" stroke-width="2"/>
<path d="M222 450 L222 588 Q270 622 318 588 L318 450 Z" fill="url(#neck)"/><path d="M222 588 Q270 622 318 588" fill="none" stroke="#2c1408" stroke-width="2" opacity=".6"/>'''
def head(art="",hair=True,**k):
  s=f'''<path d="{HEAD}" transform="translate(8 -2)" fill="#ffc35a" opacity=".8" filter="url(#soft)"/>
<ellipse cx="146" cy="345" rx="17" ry="31" fill="#5a2f16"/><ellipse cx="394" cy="345" rx="17" ry="31" fill="#6a3a1c" stroke="#f2b44a" stroke-width="1.5"/>
<path d="{HEAD}" fill="url(#skin)"/><g clip-path="url(#headc)"><ellipse cx="270" cy="505" rx="110" ry="30" fill="#2c1408" opacity=".35" filter="url(#soft)"/><ellipse cx="250" cy="240" rx="70" ry="34" fill="#c98a55" opacity=".22" filter="url(#soft)"/>{art}</g>'''
  s+=face(**k)
  if hair: s+='<path d="M150 300 C136 196 196 146 270 146 C344 146 404 196 390 300 C382 246 346 212 270 208 C194 212 158 246 150 300 Z" fill="#0d0b0a"/><path d="M160 262 C176 226 220 212 270 210 C320 212 364 226 380 262" fill="none" stroke="#2a2420" stroke-width="2" opacity=".8"/>'
  return s
def label(t,sub=""):
  s=f'<text x="270" y="872" text-anchor="middle" font-family="Arial Black,Arial" font-weight="900" font-size="58" fill="#fff" stroke="#000" stroke-width="9" paint-order="stroke" stroke-linejoin="round">{t}</text>'
  if sub: s+=f'<text x="270" y="922" text-anchor="middle" font-family="Arial" font-weight="700" font-size="24" fill="#ffd978" stroke="#000" stroke-width="6" paint-order="stroke" stroke-linejoin="round">{sub}</text>'
  return s
def rings(cols,cy=600,rx0=96,ry0=30,step=21,w=19,dash="7 3"):
  s='<g clip-path="url(#low)">'
  for i,c in reversed(list(enumerate(cols))):
    s+=f'<ellipse cx="270" cy="{cy}" rx="{rx0+i*step}" ry="{ry0+i*step*.62}" fill="none" stroke="#1a0d06" stroke-width="{w+3}"/><ellipse cx="270" cy="{cy}" rx="{rx0+i*step}" ry="{ry0+i*step*.62}" fill="none" stroke="{c}" stroke-width="{w}" stroke-dasharray="{dash}"/>'
  return s+'</g>'
def panel(i,inner): return f'<g transform="translate({i*540} 0)" clip-path="url(#pan)"><rect width="540" height="960" fill="url(#bg)"/>{inner}</g>'
# 1 base
p1=body()+'<path d="M226 584 Q270 618 314 584" fill="none" stroke="#2e2e2e" stroke-width="7"/>'+head()+label("TOBI","মূল চেহারা · কালো টি-শার্ট")
# 2 Kenya
och="#b8421c"
back="".join(f'<path d="M{150+j*24} 230 Q{120+j*26} 420 {96+j*34} 640" fill="none" stroke="{och if j%2 else "#8f2f12"}" stroke-width="7" stroke-linecap="round"/>' for j in range(11))
art=mir('<path d="M186 372 L204 404" stroke="#fff" stroke-width="7" stroke-linecap="round"/><path d="M200 368 L218 400" stroke="#ff2a1f" stroke-width="7" stroke-linecap="round"/><path d="M214 364 L232 396" stroke="#fff" stroke-width="7" stroke-linecap="round"/>')
hairk=f'<path d="M150 300 C136 196 196 146 270 146 C344 146 404 196 390 300 C382 246 346 212 270 208 C194 212 158 246 150 300 Z" fill="{och}"/>'+"".join(f'<path d="M{170+j*20} {250-abs(5-j)*-6 if 0 else 222+abs(5-j)*7} Q{176+j*19} 180 {190+j*16} 150" fill="none" stroke="#7d2a10" stroke-width="2.5"/>' for j in range(11))
hairk+=mir(f'<path d="M158 262 Q138 400 150 560" fill="none" stroke="{och}" stroke-width="8" stroke-linecap="round"/><path d="M168 250 Q160 380 176 540" fill="none" stroke="#8f2f12" stroke-width="6" stroke-linecap="round"/><circle cx="150" cy="560" r="7" fill="#fff"/><circle cx="176" cy="540" r="6" fill="#1b5fd0"/>')
chain="".join(f'<circle cx="270" cy="{214+j*13}" r="5.5" fill="{["#fff","#ff2a1f","#1b5fd0","#ffd21f"][j%4]}" stroke="#1a0d06"/>' for j in range(6))+'<circle cx="270" cy="298" r="10" fill="url(#gold)" stroke="#1a0d06" stroke-width="2"/>'
hoop=mir('<circle cx="142" cy="392" r="20" fill="none" stroke="url(#gold)" stroke-width="5"/>')
p2=back+body("#74401f")+f'<g clip-path="url(#torsoc)"><path d="M40 960 L40 640 L200 596 L270 660 L500 960 Z" fill="url(#chk)"/><path d="M200 596 L270 660 L500 960" fill="none" stroke="#7a0c10" stroke-width="5"/></g>'+rings(["#ff2a1f","#fff","#1b5fd0","#ff8a1f","#19a84a","#ffd21f","#ff2a1f"])+head(art,hair=False)+hairk+chain+hoop+label("Kenya","মাসাই বেণি · পুঁতির কলার · লাল শুকা")
# 3 Egypt
nb='<path d="M270 122 C172 122 112 200 110 322 L78 548 L146 730 L214 730 L214 560 L326 560 L326 730 L394 730 L462 548 L430 322 C428 200 368 122 270 122 Z" fill="url(#nem)" stroke="#8a5a06" stroke-width="3"/><path d="M270 122 C172 122 112 200 110 322 L78 548 L146 730 L214 730 L214 560 Z" fill="url(#nemv)" opacity=".0"/>'
nf='<path d="M148 268 C136 180 198 122 270 122 C342 122 404 180 392 268 Q270 214 148 268 Z" fill="url(#nem)" stroke="#8a5a06" stroke-width="2"/><path d="M146 272 Q270 214 394 272 L394 246 Q270 188 146 246 Z" fill="url(#gold)" stroke="#6b4204" stroke-width="2"/><path d="M270 168 C254 190 258 214 270 226 C282 214 286 190 270 168 Z" fill="url(#gold)" stroke="#6b4204" stroke-width="2"/><circle cx="270" cy="196" r="5" fill="#d3171e"/>'
liner='<path d="M190 338 L150 322" stroke="#0a0503" stroke-width="7" stroke-linecap="round"/><path d="M192 346 L154 336" stroke="#f0b724" stroke-width="4" stroke-linecap="round"/><path d="M186 338 Q220 302 258 338" fill="none" stroke="#0a0503" stroke-width="8" stroke-linecap="round"/>'
art=mir("".join(f'<circle cx="{192+j*17}" cy="{370+abs(1.5-j)*-5+8}" r="5.5" fill="#18d6c8"/>' for j in range(4)))+'<path d="M270 462 L270 492" stroke="#f0b724" stroke-width="6"/>'
p3=nb+body("#74401f")+'<g clip-path="url(#torsoc)"><path d="M40 760 Q270 700 500 760 L500 960 L40 960 Z" fill="#f6f0e0"/><path d="M40 800 L500 720 L500 760 L40 840 Z" fill="url(#gold)"/></g>'+rings(["#1650c4","#f0b724","#18d6c8","#d3171e","#f0b724","#1650c4"],dash="14 3",w=20)+head(art,hair=False,liner=liner)+nf+label("Egypt","ফারাও মাথার কাপড় · সোনা-নীল কলার")
# 4 Niger (Wodaabe)
plume='<path d="M270 244 C236 190 232 110 270 44 C308 110 304 190 270 244 Z" fill="#fff" stroke="#cfcfcf" stroke-width="2"/>'+"".join(f'<path d="M270 {70+j*16} L{246-j%3*3} {84+j*16} M270 {70+j*16} L{294+j%3*3} {84+j*16}" stroke="#c9c9c9" stroke-width="2"/>' for j in range(10))+'<path d="M270 50 L270 244" stroke="#bdbdbd" stroke-width="2"/>'
art='<rect x="120" y="150" width="300" height="360" fill="#ffc91a" opacity=".93"/><ellipse cx="200" cy="395" rx="26" ry="16" fill="#ff5a1f" opacity=".55"/><ellipse cx="340" cy="395" rx="26" ry="16" fill="#ff5a1f" opacity=".55"/>'+"".join(f'<circle cx="270" cy="{262+j*15}" r="4.6" fill="#fff"/>' for j in range(9))+mir("".join(f'<circle cx="{186+j*14}" cy="{418+j*9}" r="4" fill="#fff"/>' for j in range(4)))
band='<path d="M150 262 Q270 212 390 262 L390 238 Q270 188 150 238 Z" fill="#1a0d06"/>'+"".join(f'<circle cx="{162+j*18}" cy="{252-math.sin(j/12*math.pi)*38}" r="6" fill="{["#fff","#ff2a1f","#18d6c8","#ffd21f"][j%4]}"/>' for j in range(13))
braid=mir('<path d="M156 270 Q140 400 152 590" fill="none" stroke="#0d0b0a" stroke-width="8" stroke-linecap="round"/>'+"".join(f'<circle cx="{150+ (2 if j%2 else -2)}" cy="{330+j*42}" r="5" fill="{"#ffd21f" if j%2 else "#fff"}"/>' for j in range(7)))
emb="".join(f'<path d="M{200+j*14} 640 l7 -14 l7 14" fill="none" stroke="{["#ff2a1f","#1650c4","#19a84a"][j%3]}" stroke-width="4"/>' for j in range(10))+'<path d="M226 584 Q270 640 314 584" fill="none" stroke="#ff2a1f" stroke-width="6"/><path d="M214 590 Q270 662 326 590" fill="none" stroke="#1650c4" stroke-width="4"/><path d="M270 640 L270 900" stroke="#19a84a" stroke-width="4" stroke-dasharray="10 6"/>'
neckl='<g clip-path="url(#low)"><ellipse cx="270" cy="600" rx="78" ry="80" fill="none" stroke="#fff" stroke-width="6" stroke-dasharray="6 4"/><ellipse cx="270" cy="600" rx="96" ry="130" fill="none" stroke="#ff8a1f" stroke-width="6" stroke-dasharray="6 4"/></g>'
p4=plume+body("#f4efe2","#bfb8a4")+emb+neckl+head(art,lips=("#0c0808","#1c1414"),liner='<path d="M184 340 Q220 298 258 338 Q220 366 184 340 Z" fill="none" stroke="#0a0503" stroke-width="5"/>')+band+braid+label("Niger","হলুদ মুখ · সাদা পালক · কালো ঠোঁট")
svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="2160" height="960" viewBox="0 0 2160 960">{defs}{panel(0,p1)}{panel(1,p2)}{panel(2,p3)}{panel(3,p4)}'+"".join(f'<rect x="{k*540-1}" width="2" height="960" fill="#3a2a18"/>' for k in (1,2,3))+'</svg>'
open(sys.argv[1]+'/sheet.html','w').write(f'<!doctype html><meta charset="utf-8"><style>html,body{{margin:0;background:#000}}svg{{display:block}}</style>{svg}')
