"""Draws Shades, the grey placeholder hero, into assets/hero. Run: python3 tools/hero_template.py (needs Pillow).
Frames are 48x48, facing right, with the feet on row 47."""
from PIL import Image, ImageDraw
import math
W=H=48; S=8; G=47.0            # canvas, supersample, ground line
K=.78
UL,LL,UA,FA,TO=6.9*K,6.9*K,4.6,4.5,9.6
C=dict(head=236,face=178,torso=126,pelvis=112,nua=182,nfa=207,nul=158,nll=182,nft=206,fua=84,ffa=100,ful=64,fll=80,fft=96)
HANDS={}   # where each frame's hands are: {image id: {'near': (elbow, hand), 'far': (elbow, hand)}}
def cap(img,a,b,r0,r1,g):
    if g==C['nfa']: HANDS.setdefault(id(img),{})['near']=(a,b)
    if g==C['ffa']: HANDS.setdefault(id(img),{})['far']=(a,b)
    m=Image.new("L",(W*S,H*S)); d=ImageDraw.Draw(m)
    for k in range(41):
        t=k/40; x=a[0]+(b[0]-a[0])*t; y=a[1]+(b[1]-a[1])*t; r=r0+(r1-r0)*t
        d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=255)
    m=m.resize((W,H),Image.BOX).point(lambda v:255 if v>=120 else 0)
    img.paste((g,g,g,255),(0,0),m)
def pol(p,ang,l): t=math.radians(ang); return (p[0]+math.sin(t)*l,p[1]+math.cos(t)*l)   # 0=down, +=forward
def ik(h,f):
    dx,dy=f[0]-h[0],f[1]-h[1]; D=math.hypot(dx,dy); L=min(D,UL+LL-.05); 
    f=(h[0]+dx/D*L,h[1]+dy/D*L); base=math.degrees(math.atan2(dx,dy)); k=math.degrees(math.acos((UL*UL+L*L-LL*LL)/(2*UL*L)))
    return pol(h,base+k,UL),f
def leg(img,h,foot,pitch,n):
    k,a=ik(h,foot); cap(img,h,k,2.3,1.8,C[n+'ul']); cap(img,k,a,1.8,1.35,C[n+'ll'])
    t=math.radians(pitch); cap(img,(a[0]-.4,a[1]+.3),(a[0]+3*math.cos(t),a[1]+.3+3*math.sin(t)),1.2,1.0,C[n+'ft'])
def arm(img,s,ua,el,n):
    e=pol(s,ua,UA); w=pol(e,ua+el,FA); cap(img,s,e,1.75,1.45,C[n+'ua']); cap(img,e,w,1.45,1.5,C[n+'fa'])
# profile facing right: brow, nose, jaw; X skull, f face
HEAD="""..XXXXX....
.XXXXXXXX..
XXXXXXXXXX.
XXXXXXXfff.
XXXXXXffff.
XXXXXXfffff
.XXXXXffff.
..XXXXffff.
...XXffff..
.....fff...""".split("\n")
def head_(i,hd):
    cx,cy=round(hd[0]),round(hd[1])
    for y,row in enumerate(HEAD):
        for x,c in enumerate(row):
            if c!='.': i.putpixel((cx-5+x,cy-5+y),({'X':C['head'],'f':C['face']}[c],)*3+(255,))
def pose(hip,lean,near,far,na,fa,head=0):
    """hip=(x,height above ground); near/far=(foot x offset from canvas centre, ankle height, toe pitch); arms=(upper angle, elbow)"""
    i=Image.new("RGBA",(W,H)); h=(24+hip[0],G-1.2-(hip[1]-1.2)*K); sh=pol(h,180-lean,TO); hd=pol(sh,180-lean-head-16,5.2)
    P=lambda f:(24+f[0]*.78,G-1.2-f[1]*K)
    arm(i,(sh[0]+.9,sh[1]+.6),*fa,'f'); leg(i,(h[0]+.7,h[1]),P(far),far[2],'f')
    cap(i,h,sh,2.7,3.1,C['torso']); cap(i,h,h,2.7,2.7,C['pelvis'])
    head_(i,hd)
    leg(i,(h[0]-.5,h[1]),P(near),near[2],'n'); arm(i,(sh[0]-.6,sh[1]+.6),*na,'n')
    return i
# idle in three-quarter view: chest turned towards the camera, knees soft, hands up and ready
HEAD34="""...XXXXX...
.XXXXXXXXX.
XXXXXXXXXXX
XXXXffffffX
XXXffffffff
XXXfsfffsff
XXXffffffff
.XXffffffff
..Xffffff..
....ffff...""".split("\n")
def idle34(b,a):
    """b = how far the body has sunk, a = arm drift"""
    i=Image.new("RGBA",(W,H)); hy=37.4+b; sy=28.6+b*1.25; k=b*.5
    # far leg, stepped forward to the right
    cap(i,(26,hy),(29.4,41.2+k),2.3,1.9,C['ful']); cap(i,(29.4,41.2+k),(29.6,45.6),1.8,1.4,C['fll']); cap(i,(29.6,45.9),(32.4,46),1.2,1.0,C['fft'])
    # far arm, leading hand
    cap(i,(28.6,sy+.8),(31.4,sy+4.6+a),1.75,1.45,C['fua']); cap(i,(31.4,sy+4.6+a),(34.4,sy+1.8+a),1.45,1.6,C['ffa'])
    # chest wider than the waist
    cap(i,(21.2,sy+.6),(28.2,sy+.6),2.4,2.2,C['torso']); cap(i,(24.4,sy+2),(24,hy-1),4.2,3.1,C['torso']); cap(i,(22.2,hy),(25.8,hy),2.5,2.3,C['pelvis'])
    # near leg, braced behind
    cap(i,(21.8,hy+.2),(18.8,41.6+k),2.5,2.0,C['nul']); cap(i,(18.8,41.6+k),(17.8,45.6),1.9,1.5,C['nll']); cap(i,(17.4,45.9),(20.2,46),1.2,1.1,C['nft'])
    cx,cy=26,round(sy-5.4)
    for y,row in enumerate(HEAD34):
        for x,c in enumerate(row):
            if c!='.': i.putpixel((cx-5+x,cy-5+y),({'X':C['head'],'f':C['face'],'s':138}[c],)*3+(255,))
    # near arm, elbow out, hand guarding the waist
    cap(i,(19.8,sy+.9),(17.2,sy+5.2+a),1.9,1.6,C['nua']); cap(i,(17.2,sy+5.2+a),(21.6,sy+7+a),1.55,1.7,C['nfa'])
    return i
idle=[idle34(b,a) for b,a in((0,0),(.6,.3),(1.1,.9),(.6,.7))]
# sprint, by joint angle: (thigh forward, knee bend, toe pitch) for one leg; the other is half a cycle behind
LEG=[(40,28,-6),    # 0 foot lands just ahead of the hips
     (12,30,0),     # 1 weight passes over it
     (-14,16,6),    # 2 drive back
     (-36,8,48),    # 3 toe-off, leg fully extended
     (-24,82,75),   # 4 heel kicks up
     (28,122,80),   # 5 heel tucks under the hips
     (78,118,40),   # 6 knee drives up
     (98,88,5)]     # 7 highest knee, as the other foot leaves the ground
LIFT=[.6,0,.4,2.4]  # ankle height of the grounded foot
def fk(h,th,kn): k=pol(h,th,UL); return k,pol(k,th-kn,LL)
def fkleg(img,h,p,n):
    k,a=fk(h,p[0],p[1]); cap(img,h,k,2.3,1.8,C[n+'ul']); cap(img,k,a,1.8,1.35,C[n+'ll'])
    t=math.radians(p[2]); cap(img,(a[0]-.4,a[1]+.3),(a[0]+3*math.cos(t),a[1]+.3+3*math.sin(t)),1.2,1.0,C[n+'ft'])
def sprint(n):
    i=Image.new("RGBA",(W,H)); near,far=LEG[n],LEG[(n+4)%8]; st=near if n<4 else far
    drop=fk((0,0),st[0],st[1])[1][1]; h=(22.5,G-1.2-LIFT[n%4]-drop); lean=27+[2,4,1,-2][n%4]
    sh=pol(h,180-lean,TO); hd=pol(sh,180-lean+4,5.2); sw=math.cos(2*math.pi*(n-7)/8)
    arm(i,(sh[0]+.9,sh[1]+.6),-18+54*sw,82+4*sw,'f'); fkleg(i,(h[0]+.7,h[1]),far,'f')
    cap(i,h,sh,2.7,3.1,C['torso']); cap(i,h,h,2.7,2.7,C['pelvis']); head_(i,hd)
    fkleg(i,(h[0]-.5,h[1]),near,'n'); arm(i,(sh[0]-.6,sh[1]+.6),-18-54*sw,82-4*sw,'n')
    return i
run=[sprint(n) for n in range(8)]
jump=[pose((-1,9.3),30,(-4,0,0),(4,0,0),(-58,25),(-46,25),-14),      # 1 crouch
 pose((1,17),8,(-3.5,3.6,55),(1.5,4.4,45),(120,20),(138,15),-4),    # 2 launch
 pose((0,16.4),8,(-5,3,60),(6,8.5,10),(70,55),(-35,50),-4),           # 3 rise
 pose((0,16.4),12,(-2,7.5,35),(6,9.5,5),(55,60),(-50,45),-6),         # 4 apex
 pose((0,16.4),2,(-3,3.5,25),(4.5,5,0),(118,25),(-105,-15),2),        # 5 fall
 pose((-.5,9),28,(-5,0,0),(5,0,0),(-30,40),(45,30),-12),             # 6 land
 pose((-.6,12.2),22,(-4,0,0),(4,0,0),(-16,45),(28,48),-6)]              # 7 recover
runjump=[pose((-1.5,12),34,(-6,.6,22),(5,7.5,5),(20,70),(-85,40),-22),   # 1 plant and drive the knee
 pose((-.5,16),30,(-10.5,3.4,60),(8,9.5,0),(62,45),(-98,25),-20),           # 2 take-off
 pose((-1,17),27,(-13,8.5,72),(10.5,10.5,-8),(48,40),(-88,15),-18),         # 3 full split leap
 pose((-1,17),24,(-9,11,62),(9,11,0),(5,60),(-60,35),-16),                  # 4 glide over the top
 pose((-1,17),14,(-6,8.5,45),(8.5,6.5,-6),(-70,-10),(95,20),-8),            # 5 fall, front leg reaching
 pose((-2,10.4),40,(-7,2.5,45),(5,0,0),(-65,30),(40,45),-26),               # 6 land on the front foot
 pose((-2.4,12.2),37,(-3,8,40),(-1.5,0,0),(-30,60),(-55,60),-24)]           # 7 step through into the run
def push34():
    """Airborne crouch in three-quarter view: knees high and apart, both hands shoving down between them."""
    i=Image.new("RGBA",(W,H)); hy,sy=33.5,25.5
    # far leg: knee up and out to the right, shin dropping from it
    cap(i,(26,hy),(32,28.4),1.9,1.6,C['ful']); cap(i,(32,28.4),(32.8,34.2),1.5,1.2,C['fll']); cap(i,(32.8,34.6),(35.2,34.6),1.1,.9,C['fft'])
    cap(i,(27.6,sy+.8),(27.8,sy+6),1.6,1.4,C['fua']); cap(i,(27.8,sy+6),(25.6,sy+13.5),1.35,1.6,C['ffa'])
    cap(i,(21.6,sy+.6),(27.6,sy+.6),2.2,2.1,C['torso']); cap(i,(24.6,sy+2),(24,hy-1),3.6,2.8,C['torso']); cap(i,(22.4,hy),(25.6,hy),2.3,2.2,C['pelvis'])
    # near leg: knee up and out to the left
    cap(i,(22,hy+.2),(15.4,28),2.1,1.8,C['nul']); cap(i,(15.4,28),(14,34.4),1.6,1.3,C['nll']); cap(i,(13.8,34.9),(16.2,35.3),1.1,1.0,C['nft'])
    cx,cy=26,round(sy-4.4)
    for y,row in enumerate(HEAD34):
        for x,c in enumerate(row):
            if c!='.': i.putpixel((cx-5+x,cy-5+y),({'X':C['head'],'f':C['face'],'s':138}[c],)*3+(255,))
    # near arm in front, hands meeting in the middle
    cap(i,(20.4,sy+.8),(20,sy+6.4),1.7,1.5,C['nua']); cap(i,(20,sy+6.4),(22.4,sy+14),1.4,1.7,C['nfa'])
    return i
# core jump: gather, shove down with both hands, launch up, launch at an angle, float, fall
corejump=[pose((0,15),24,(-2,8.5,30),(6,9.5,5),(60,95),(80,85),-12),
 push34(),
 pose((0,17.5),4,(-2.5,2,62),(1.5,3.2,58),(-26,6),(20,-8),4),
 pose((0,17),30,(-9.5,5,68),(-3.5,4.6,60),(-52,4),(-20,-6),-14),
 pose((0,17),10,(-4,8.5,45),(6,9.5,5),(-78,-12),(88,14),-6),
 pose((0,17),4,(-4,5.5,30),(5,7,-4),(-112,-14),(118,16),0)]
def flip(angle,o,split=0):
    """Somersault frame turned clockwise by `angle` degrees. o=0 is a tight tuck, o=1 is almost straight.
    `split` swings the near leg back, in degrees."""
    i=Image.new("RGBA",(W,H)); t=math.radians(angle); mix=lambda a,b:a+(b-a)*o
    hip,sh=(22.6,33.4),(mix(23.8,23.4),mix(26.6,24.6)); ox,oy=mix(26,24),mix(29.5,31)
    def q(p): x,y=p[0]-ox,p[1]-oy; return (24+x*math.cos(t)-y*math.sin(t),31+x*math.sin(t)+y*math.cos(t))
    def limb(a,b,r0,r1,c): cap(i,q(a),q(b),r0,r1,C[c])
    def leg_(h,th,kn,n):
        k=pol(h,th,UL); f=pol(k,th-kn,LL); toe=pol(f,th-kn+mix(75,35),2.4)
        limb(h,k,2.3,1.8,n+'ul'); limb(k,f,1.8,1.35,n+'ll'); limb(f,toe,1.2,1.0,n+'ft')
    def arm_(s0,ua,el,n):
        e=pol(s0,ua,UA); limb(s0,e,1.7,1.45,n+'ua'); limb(e,pol(e,ua+el,FA),1.45,1.5,n+'fa')
    arm_((sh[0]+.8,sh[1]+.6),mix(48,95),mix(-20,15),'f'); leg_((hip[0]+.7,hip[1]),mix(122,30),mix(138,28),'f')
    limb(hip,sh,2.8,3.0,'torso'); limb(hip,hip,2.7,2.7,'pelvis')
    hd=(mix(27.6,25),mix(24.2,19.6)); limb(hd,(hd[0]+.5,hd[1]+.3),4.1,4.0,'head'); limb((hd[0]+2.6,hd[1]+1),(hd[0]+2.4,hd[1]+1.8),2.2,2.1,'face')
    leg_(hip,mix(116,6)-split,mix(138,14)+split*.5,'n'); arm_((sh[0]-.2,sh[1]+.8),mix(38,-70),mix(-10,-12),'n')
    return i
# tuck quickly, turn over, then straighten the legs on the way out
somersault=[flip(25,.25),flip(95,0),flip(165,0),flip(230,.3),flip(288,.65,18),flip(338,.95,38)]
# falling while travelling forward: front leg reaching for the landing, back leg trailing for balance, arms up
fall=[pose((-.5,17),0,(-3.5,6.8,40),(9.5,9.6,-10),(-104,-14),(128,14),4),
 pose((-1,17),-5,(-4.5,4.6,32),(11.5,7.4,-16),(-122,-12),(142,10),8)]
def twist(yaw,tilt=14):
    """Air dodge: arms wrapped in, body spun about its long axis. yaw 0 faces right, -90 faces the camera."""
    i=Image.new("RGBA",(W,H)); a=math.radians(yaw); t=math.radians(tilt)
    def q(p):   # x forward, y down, z towards the camera
        x=p[0]*math.cos(a)+p[2]*math.sin(a); z=-p[0]*math.sin(a)+p[2]*math.cos(a); y=p[1]
        return (24+x*math.cos(t)-y*math.sin(t),34+x*math.sin(t)+y*math.cos(t),z)
    parts=[]
    def limb(p0,p1,r0,r1,c,bias=0): u,v=q(p0),q(p1); parts.append(((u[2]+v[2])/2+bias,u,v,r0,r1,C[c]))
    limb((0,0,-1),(.6,-9,-1.6),2.6,2.6,'torso'); limb((0,0,1),(.6,-9,1.6),2.6,2.6,'torso'); limb((0,.2,-1.2),(0,.2,1.2),2.6,2.6,'pelvis')
    for n,s,k,f in (('n',1,(3.4,4.2),(.6,8.8)),('f',-1,(1.2,5),(-2.8,9.2))):
        kn=(k[0],k[1],s*1.7); an=(f[0],f[1],s*.7)
        limb((0,.6,s*1.6),kn,2.2,1.8,n+'ul'); limb(kn,an,1.7,1.35,n+'ll'); limb(an,(an[0]+2.2,an[1]+1,an[2]),1.2,1.0,n+'ft')
        el=(2.8,-4.6,s*4); limb((.6,-8.6,s*3.4),el,1.6,1.4,n+'ua'); limb(el,(4.4,-7,-s*.8),1.4,1.5,n+'fa',.6)
    parts.append((.2,q((1.4,-14,0)),q((1.8,-13.8,0)),4.2,4.1,C['head']))
    for _,u,v,r0,r1,c in sorted(parts,key=lambda p:p[0]): cap(i,u[:2],v[:2],r0,r1,c)
    f=q((3.9,-13.2,0)); towards=q((1,0,0))[2]-q((0,0,0))[2]
    if towards>-.3: cap(i,f[:2],(f[0],f[1]+.8),2.1+max(towards,0),2.0+max(towards,0),C['face'])
    if towards>.6:
        for s in (-1.5,1.5): e=q((4.6,-13.6,s)); i.putpixel((round(e[0]),round(e[1])),(138,)*3+(255,))
    return i
airtwist=[twist(y) for y in (-35,-95,-155,-215,-275,-335)]
# core push, one frame per 22.5 degrees from straight down (0) through ahead (4) to straight up (8)
PUSH_LEAN=[0,20,34,26,13,5,-3,-6,-7]
def push(n):
    if n==0: return push34()
    i=Image.new("RGBA",(W,H)); th=n*22.5; lean=PUSH_LEAN[n]; h=(22.5,35 if n<3 else 36); sh=pol(h,180-lean,TO)
    if n<3: near,far=(78,128),(104,112)       # knees up, clear of his hands
    elif n<6: near,far=(-12,66),(66,104)      # one leg trailing, one knee up
    else: near,far=(-10,26),(34,62)           # stretched out under him
    def leg_(o,l,n_):
        k=pol(o,l[0],UL); f=pol(k,l[0]-l[1],LL); cap(i,o,k,2.3,1.8,C[n_+'ul']); cap(i,k,f,1.8,1.35,C[n_+'ll']); cap(i,f,pol(f,l[0]-l[1]+60,2.3),1.2,1.0,C[n_+'ft'])
    ln=1.3 if n>5 else 1.05
    def reach(o,ua,el,n_): e=pol(o,ua,UA*ln); w=pol(e,ua+el,FA*ln); cap(i,o,e,1.75,1.45,C[n_+'ua']); cap(i,e,w,1.45,1.6,C[n_+'fa'])
    reach((sh[0]+.9,sh[1]+.6),th+9,-4,'f'); leg_((h[0]+.7,h[1]),far,'f')
    cap(i,h,sh,2.7,3.1,C['torso']); cap(i,h,h,2.7,2.7,C['pelvis'])
    head_(i,pol(sh,180-lean-12+(8 if n>5 else 0),5.2)); leg_((h[0]-.5,h[1]),near,'n'); reach((sh[0]-.6,sh[1]+.6),th-7,4,'n')
    return i
def fly(n):
    """Launched body, head first. n counts 22.5 degree steps from straight up (0) to straight down (8)."""
    i=Image.new("RGBA",(W,H)); t=math.radians(n*22.5)
    def q(p): x,y=p[0]-24,p[1]-30; return (24+x*math.cos(t)-y*math.sin(t),31+x*math.sin(t)+y*math.cos(t))
    def limb(a,b,r0,r1,c): cap(i,q(a),q(b),r0,r1,C[c])
    def leg_(o,l,n_):
        k=pol(o,l[0],UL); f=pol(k,l[0]-l[1],LL); limb(o,k,2.3,1.8,n_+'ul'); limb(k,f,1.8,1.35,n_+'ll'); limb(f,pol(f,l[0]-l[1]+22,2.3),1.2,1.0,n_+'ft')
    def arm_(o,ua,el,n_): e=pol(o,ua,UA); limb(o,e,1.7,1.45,n_+'ua'); limb(e,pol(e,ua+el,FA),1.45,1.6,n_+'fa')
    hip,sh=(23,34),(23.6,24.6); arm_((sh[0]+.8,sh[1]+.6),22,-6,'f'); leg_((hip[0]+.7,hip[1]),(18,34),'f')
    limb(hip,sh,2.7,3.0,'torso'); limb(hip,hip,2.6,2.6,'pelvis'); limb((25,19.6),(25.4,19.8),4.2,4.1,'head'); limb((27.8,20.4),(27.6,21.4),2.2,2.1,'face')
    leg_(hip,(-4,14),'n'); arm_((sh[0]-.4,sh[1]+.8),-26,8,'n')
    return i
corepush=[push(n) for n in range(9)]
corefly=[fly(n) for n in range(9)]
# standing swipe. He is right-handed, so facing right he swings the near arm and facing left the far arm.
def swipe(side):
    swing=[(-96,-40),(-108,-36),(92,4),(58,4),(50,6),(14,46)]
    other=[(48,40),(62,34),(-38,30),(-54,24),(-50,26),(-8,50)]
    body=[((-1.6,12.9),8,(-6,0,0),(5.5,0,0),-4),((-2.6,12.5),2,(-6.5,0,0),(5.5,1,-10),0),((1.6,11.9),24,(-7.5,.6,18),(8,0,0),-14),
          ((2.4,11.4),29,(-8,1,24),(8.5,0,0),-18),((2.2,11.5),27,(-8,1,22),(8.5,0,0),-17),((.4,12.5),20,(-6.5,0,0),(6.5,0,0),-9)]
    return [pose(h,l,n,f,*((w,o) if side=='near' else (o,w)),hd) for (h,l,n,f,hd),w,o in zip(body,swing,other)]
attack_near,attack_far=swipe('near'),swipe('far')
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","assets","hero")
for name,frames in dict(idle=idle,run=run,jump=jump,runjump=runjump,corejump=corejump,somersault=somersault,fall=fall,airtwist=airtwist,corepush=corepush,corefly=corefly,attack_near=attack_near,attack_far=attack_far).items():
    strip=Image.new("RGBA",(W*len(frames),H))
    for n,f in enumerate(frames): strip.paste(f,(W*n,0))
    strip.save(os.path.join(OUT,name+".png"))

# --- weapon layer: drawn on its own so the weapon can change without touching the body.
# "near" sheets go in front of him (facing right), "far" sheets behind him (facing left, then flipped).
WW,WH,AX,AY=96,80,48,63                       # frame size, and where his feet sit in it
WOOD,WOOD_D,SMEAR,SMEAR_D=(176,128,82,255),(112,76,56,255),(246,240,222,255),(206,188,160,255)
def solid(img,draw,colour):
    m=Image.new("L",(WW*S,WH*S)); draw(ImageDraw.Draw(m)); m=m.resize((WW,WH),Image.BOX).point(lambda v:255 if v>=112 else 0); img.paste(colour,(0,0),m)
def shift(p): return (p[0]-24+AX,p[1]-47+AY)
def stick(img,hand,angle,front,back,fist):
    """Angle in degrees, 0 pointing ahead and 90 pointing up. front and back are the lengths either side of his hand."""
    x,y=shift(hand); t=math.radians(angle); ux,uy=math.cos(t),-math.sin(t)
    tip,butt=(x+ux*front,y+uy*front),(x-ux*back,y-uy*back)
    def bar(w,ox=0,oy=0): return lambda d:d.line([((butt[0]+ox)*S,(butt[1]+oy)*S),((tip[0]+ox)*S,(tip[1]+oy)*S)],fill=255,width=int(w*S))
    solid(img,bar(2.1),WOOD_D); solid(img,bar(1.25,0,-.35),WOOD)
    if fist: solid(img,lambda d:d.ellipse([(x-1.7)*S,(y-1.7)*S,(x+1.7)*S,(y+1.7)*S],fill=255),(C['nfa'],)*3+(255,))
def smear(img,centre,radius,a0,a1,thick,colour):
    """One crescent from angle a0 to a1, growing towards its leading end."""
    x,y=shift(centre); outer,inner=[],[]
    for k in range(49):
        t=k/48; a=math.radians(a0+(a1-a0)*t); w=thick*(t**.8)*min(1,(1-t)*7)
        outer.append(((x+math.cos(a)*radius)*S,(y-math.sin(a)*radius)*S)); inner.append(((x+math.cos(a)*(radius-w))*S,(y-math.sin(a)*(radius-w))*S))
    solid(img,lambda d:d.polygon(outer+inner[::-1],fill=255),colour)
HOLD=dict(idle=(24,0),run=(12,.3),jump=(42,.22),runjump=(18,.22),fall=(38,0),airtwist=(74,0))   # stick angle, and how much it follows his forearm
SETS=dict(idle=idle,run=run,jump=jump,runjump=runjump,fall=fall,airtwist=airtwist)
SWING=[(140,16,5),(160,17,5),(-8,18,4),(-34,18,4),(-42,18,4),(18,14,8)]                          # angle, front, back: gripped like a sword
WOUT=os.path.join(OUT,"..","weapons","stick"); os.makedirs(WOUT,exist_ok=True)
def weapon_sheet(name,side,frames,draw):
    strip=Image.new("RGBA",(WW*len(frames),WH))
    for n,f in enumerate(frames):
        i=Image.new("RGBA",(WW,WH)); draw(i,n,*HANDS[id(f)][side]); strip.paste(i,(WW*n,0))
    strip.save(os.path.join(WOUT,f"{name}_{side}.png"))
for side in ("near","far"):
    for name,frames in SETS.items():
        def held(i,n,elbow,hand):
            base,gain=HOLD[name]; base=58 if name=='idle' and side=='far' else base; fore=math.degrees(math.atan2(hand[0]-elbow[0],hand[1]-elbow[1]))
            stick(i,hand,base+gain*((fore-60+180)%360-180),10.5,10.5,side=="near")
        weapon_sheet(name,side,frames,held)
    def swung(i,n,elbow,hand):
        if n==2: smear(i,(26.5,27),27,158,-22,8,SMEAR_D); smear(i,(26.5,27),27,150,-22,5,SMEAR)
        if n==3: smear(i,(27,27.5),27,48,-44,3,SMEAR)
        stick(i,hand,*SWING[n],side=="near")
    weapon_sheet("attack",side,attack_near if side=="near" else attack_far,swung)
