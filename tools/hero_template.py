"""Draws Shades, the grey placeholder hero, into assets/hero. Run: python3 tools/hero_template.py (needs Pillow).
Frames are 48x48, facing right, with the feet on row 47."""
from PIL import Image, ImageDraw
import math
W=H=48; S=8; G=47.0            # canvas, supersample, ground line
K=.78
UL,LL,UA,FA,TO=6.9*K,6.9*K,4.6,4.5,9.6
C=dict(chest=146,head=236,face=178,torso=126,pelvis=112,nua=182,nfa=207,nul=158,nll=182,nft=206,fua=84,ffa=100,ful=64,fll=80,fft=96)
LEFT={}   # and his left
RIGHT={}   # where his right hand is in each posed drawing: {image id: point}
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
def ik(h,f,side=1):   # side: 1 bends the knee forward, -1 back
    dx,dy=f[0]-h[0],f[1]-h[1]; D=math.hypot(dx,dy); L=min(D,UL+LL-.05); 
    f=(h[0]+dx/D*L,h[1]+dy/D*L); base=math.degrees(math.atan2(dx,dy)); k=math.degrees(math.acos((UL*UL+L*L-LL*LL)/(2*UL*L)))
    return pol(h,base+k*side,UL),f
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
def sprint(n,dash=False):
    """One frame of the run. dash is core speed: a much deeper lean with his arms swept back."""
    i=Image.new("RGBA",(W,H)); near,far=LEG[n],LEG[(n+4)%8]; st=near if n<4 else far
    drop=fk((0,0),st[0],st[1])[1][1]; h=(20 if dash else 22.5,G-1.2-LIFT[n%4]-drop); lean=(48 if dash else 27)+[2,4,1,-2][n%4]
    sh=pol(h,180-lean,TO); hd=pol(sh,180-lean+(14 if dash else 4),5.2); sw=math.cos(2*math.pi*(n-7)/8)
    mid,swing,bend=(-62,30,34) if dash else (-18,54,82)
    arm(i,(sh[0]+.9,sh[1]+.6),mid+swing*sw,bend+4*sw,'f'); fkleg(i,(h[0]+.7,h[1]),far,'f')
    cap(i,h,sh,2.7,3.1,C['torso']); cap(i,h,h,2.7,2.7,C['pelvis']); head_(i,hd)
    fkleg(i,(h[0]-.5,h[1]),near,'n'); arm(i,(sh[0]-.6,sh[1]+.6),mid-swing*sw,bend-4*sw,'n')
    return i
run=[sprint(n) for n in range(8)]
dash=[sprint(n,True) for n in range(8)]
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
def twist(yaw,tilt=14,reach=None):
    """Arms wrapped in, body spun about its long axis. yaw 0 faces right, -90 faces the camera. tilt tips him forward.
    reach: how far up the screen his far arm stretches, for holding on to something above him."""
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
        if s<0 and reach: continue
        el=(2.8,-4.6,s*4); limb((.6,-8.6,s*3.4),el,1.6,1.4,n+'ua'); limb(el,(4.4,-7,-s*.8),1.4,1.5,n+'fa',.6)
    parts.append((.2,q((1.4,-14,0)),q((1.8,-13.8,0)),4.2,4.1,C['head']))
    for _,u,v,r0,r1,c in sorted(parts,key=lambda p:p[0]): cap(i,u[:2],v[:2],r0,r1,c)
    if reach: a_=q((.6,-8.6,0)); cap(i,(a_[0],a_[1]-1),(a_[0]-.8,a_[1]-reach*.55),1.6,1.4,C['fua']); cap(i,(a_[0]-.8,a_[1]-reach*.55),(a_[0]+.4,a_[1]-reach),1.4,1.5,C['ffa'])
    f=q((3.9,-13.2,0)); towards=q((1,0,0))[2]-q((0,0,0))[2]
    if towards>-.3: cap(i,f[:2],(f[0],f[1]+.8),2.1+max(towards,0),2.0+max(towards,0),C['face'])
    if towards>.6:
        for s in (-1.5,1.5): e=q((4.6,-13.6,s)); i.putpixel((round(e[0]),round(e[1])),(138,)*3+(255,))
    return i
# Dropping through a thin floor: he tips flat and rolls sideways over its front edge, towards the camera, holding on
# to it for a moment as he passes, then his feet swing down. Turn, tilt, reach.
droproll=[twist(*f) for f in ((20,38),(60,70),(105,86),(150,92,11),(205,90,12),(260,76),(312,48),(352,18))]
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
# --- melee, posed on a 3D skeleton so his hips and shoulders can turn.
# x is ahead, y is down, z is towards the camera. Directions are (azimuth, elevation): azimuth 0 is ahead,
# 90 towards the camera, 180 behind. Yaw turns him the same way. Everything is posed once, for his right
# hand facing right, and mirrored in z for facing left.
PITCH=.26                                       # the camera looks down slightly, which opens up flat swings
def vec(az,el): a,e=math.radians(az),math.radians(el); return (math.cos(e)*math.cos(a),-math.sin(e),math.cos(e)*math.sin(a))
def add(p,d,l=1.0): return tuple(a+b*l for a,b in zip(p,d))
def unit(v): n=math.sqrt(sum(a*a for a in v)) or 1; return tuple(a/n for a in v)
class Arc:
    """A swing path. Angles run along it, and at(0) is its first direction."""
    def __init__(self,u,v): self.u=vec(*u); w=vec(*v); d=sum(a*b for a,b in zip(self.u,w)); self.v=unit(tuple(b-a*d for a,b in zip(self.u,w)))
    def at(self,phi): c,n=math.cos(math.radians(phi)),math.sin(math.radians(phi)); return tuple(a*c+b*n for a,b in zip(self.u,self.v))
class Cone:
    """A turn round his own axis, with its height changing from `ahead` to `behind`."""
    def __init__(self,ahead,behind): self.a,self.b=ahead,behind
    def at(self,phi): c=math.cos(math.radians(phi)); return vec(phi,(self.a+self.b)/2+(self.a-self.b)/2*c)
HEAD_BACK="""...XXXXX...
.XXXXXXXXX.
XXXXXXXXXXX
XXXXXXXXXXX
XXXXXXXXXXX
XXXXXXXXXXX
XXXXXXXXXXX
.XXXXXXXXX.
..XXXXXXX..
....XXX....""".split("\n")
HEAD_UP="""..XXXXff..
.XXXXXfff.
XXXXXXffff
XXXXXXffff
XXXXXXXfff
XXXXXXXXf.
XXXXXXXXX.
.XXXXXXXX.
..XXXXXX..
...XXX....""".split("\n")
LOOK_UP=999
def head_rows(yaw):
    if abs(yaw)==LOOK_UP: return HEAD_UP
    y=(yaw+180)%360-180
    if -28<=y<=28: return HEAD
    if y>=152 or y<=-152: return [r[::-1] for r in HEAD]
    if y>0: return HEAD34 if y<=95 else [r[::-1] for r in HEAD34]
    return HEAD_BACK
class Figure:
    def __init__(self,mirror): self.m=-1 if mirror else 1; self.parts=[]; self.key={'w':'f','o':'n'} if mirror else {'w':'n','o':'f'}
    def flat(self,p): return (p[0],p[1]+p[2]*self.m*PITCH,p[2]*self.m)
    def limb(self,a,b,r0,r1,c,bias=0): u,v=self.flat(a),self.flat(b); self.parts.append(((u[2]+v[2])/2+bias,'cap',u,v,r0,r1,C[c]))
    def draw(self):
        i=Image.new("RGBA",(W,H))
        for part in sorted(self.parts,key=lambda q:q[0]):
            if part[1]=='cap': cap(i,part[2][:2],part[3][:2],*part[4:])
            else:
                cx,cy=round(part[2][0]),round(part[2][1])
                for y,row in enumerate(head_rows(part[3])):
                    for x,c in enumerate(row):
                        if c!='.' and 0<=cx-5+x<W and 0<=cy-5+y<H: i.putpixel((cx-5+x,cy-5+y),({'X':C['head'],'f':C['face'],'s':138}[c],)*3+(255,))
        return i
def figure(mirror,hip,lean,hy,sy,hd,legs,hand=None,other=None,arms=1,curve=0,palms=None):
    """hip: x and y. hy, sy, hd: yaw of hips, shoulders and head. legs: {'w': ..., 'o': ...}, each
    ('foot', x, height, pitch, which way the knee bends), ('bend', thigh, knee) or ('kick', direction, stretch).
    hand: direction and reach of his right hand. arms: how much to stretch his arms, or a pair for right and left. curve: how far his belly is pushed forward.
    palms: which way his open right and left hands point, when they matter. Returns the drawing and where that hand is."""
    f=Figure(mirror); l=math.radians(lean)
    def turn(yaw,side,ahead=0,up=0): a=math.radians(yaw); return (ahead*math.cos(a)-side*math.sin(a),-up,ahead*math.sin(a)+side*math.cos(a))
    h=(hip[0],hip[1],0); chest=add(h,(math.sin(l),-math.cos(l),0),TO-1); top=add(h,(math.sin(l),-math.cos(l),0),TO)
    for k,s_ in (('w',1),('o',-1)) if legs else ():
        n=f.key[k]; j=add(h,turn(hy,1.7*s_)); g=legs[k]
        if g[0]=='foot':
            a2=(24+g[1],G-1.2-g[2]); side=g[4] if len(g)>4 else 1; kn,an=ik((j[0],j[1]),a2,side); z=j[2]; t=math.radians(g[3])
            f.limb(j,(*kn,z+s_*.6),2.3,1.8,n+'ul'); f.limb((*kn,z+s_*.6),(*an,z+s_*.8),1.8,1.35,n+'ll'); f.limb((an[0]-.4,an[1]+.3,z+s_*.9),(an[0]+3*math.cos(t),an[1]+.3+3*math.sin(t),z+s_*.9),1.2,1.0,n+'ft')
        elif g[0]=='set':   # knee and foot placed by hand, for wide stances seen from the front. Heavier than his other legs.
            (kx,ky),(ax,ay),pitch=g[1:]; z=j[2]; t=math.radians(pitch); kn=(24+kx,G-1.2-ky,z+s_*.6); an=(24+ax,G-1.2-ay,z+s_*.8)
            f.limb(j,kn,2.6,2.2,n+'ul'); f.limb(kn,an,2.1,1.6,n+'ll'); f.limb((an[0],an[1]+.2,an[2]),(an[0]+3.4*math.cos(t),an[1]+.3+3.4*math.sin(t),an[2]),1.35,1.05,n+'ft')
        elif g[0]=='bend':
            toe=90-g[3] if len(g)>3 else g[1]-g[2]+62
            def sag(d): a=math.radians(d); return turn(hy,0,math.sin(a),-math.cos(a))
            kn=add(j,sag(g[1]),UL); an=add(kn,sag(g[1]-g[2]),LL); f.limb(j,kn,2.3,1.8,n+'ul'); f.limb(kn,an,1.8,1.35,n+'ll'); f.limb(an,add(an,sag(toe),2.4),1.2,1.0,n+'ft')
        else:
            kn=add(j,g[1],UL*g[2]); an=add(kn,g[1],LL*g[2]); f.limb(j,kn,2.3,1.8,n+'ul'); f.limb(kn,an,1.8,1.5,n+'ll'); f.limb(an,add(an,unit(add(g[1],(0,-.7,0))),2.6),1.5,1.1,n+'ft')
    if curve:
        belly=add(add(h,(math.sin(l),-math.cos(l),0),TO*.48),(math.cos(l),math.sin(l),0),curve)
        for s_ in (-1,1): f.limb(add(h,turn(hy,1.3*s_)),add(belly,turn(sy,1.6*s_)),2.5,2.4,'torso'); f.limb(add(belly,turn(sy,1.6*s_)),add(chest,turn(sy,1.9*s_)),2.4,2.5,'torso')
    else: f.limb(add(h,turn(hy,-1.3)),add(chest,turn(sy,-1.9)),2.5,2.5,'torso'); f.limb(add(h,turn(hy,1.3)),add(chest,turn(sy,1.9)),2.5,2.5,'torso')
    f.limb(add(top,turn(sy,-2.4)),add(top,turn(sy,2.4)),2.1,2.1,'torso'); f.limb(add(h,turn(hy,-1)),add(h,turn(hy,1)),2.5,2.5,'pelvis')
    front=turn(sy,0,1.9)
    if front[2]*f.m>.9: f.limb(add(add(chest,front),(0,1,0)),add(add(chest,front),(0,3,0)),1.9,1.5,'chest',.6)
    at=left=None
    for k,s_ in (('w',1),('o',-1)):
        n=f.key[k]; j=add(top,turn(sy,3.3*s_,0,-.8)); d,r=(hand if k=='w' else other); long=(UA+FA)*(arms[0 if k=='w' else 1] if isinstance(arms,tuple) else arms); span=long*min(r,.995); w=add(j,d,span)
        mid=add(j,d,span/2); off=math.sqrt(max(0,long**2/4-span*span/4)); out=turn(sy,s_*.8,-.4,-.7); dot=sum(a*b for a,b in zip(out,d)); e=add(mid,unit(add(out,d,-dot)),off)
        f.limb(j,e,1.75,1.45,n+'ua',s_*.3*math.cos(math.radians(sy))*f.m); f.limb(e,w,1.45,1.6,n+'fa',.4 if w[2]*f.m>0 else -.4)
        if palms and palms[0 if k=='w' else 1]: f.limb(w,add(w,palms[0 if k=='w' else 1],2.3),1.45,1.0,n+'fa',.5 if w[2]*f.m>0 else -.3)
        if k=='w': at=f.flat(w)
        else: left=f.flat(w)
    hp=add(top,(math.sin(l*.45)*1.0+.9,-math.cos(l*.45),0),4.9); f.parts.append((.1,'head',f.flat(hp),hd*f.m))
    drawn=f.draw(); RIGHT[id(drawn)]=at; LEFT[id(drawn)]=left; return drawn,at
def counter(d): return (unit((-d[0]*.8,.55,-d[2]*.8)),.72)   # his free arm balances the swing
FRONT_REST=(unit((.62,.78,.1)),.86)
# Ground frames: hip x, hip height, lean, hip yaw, shoulder yaw, head yaw, right foot, left foot, swing angle, how far the
# stick runs past his arm, reach. None for the angle means the resting hold.
GROUND=dict(
 jab1=(Arc((0,4),(90,45)),[(-1.2,12.8,5,20,42,12,(-6,0,0),(5.5,0,0),122,25,.8),(-2.6,12.3,-3,34,66,20,(-6.5,0,0),(5.5,.8,-10),146,48,.72),
  (1.8,11.9,18,0,-8,0,(-7.5,.8,20),(8,0,0),8,8,1),(3.2,11.3,27,-28,-54,-10,(-8,1.6,36),(8.5,0,0),-82,-24,1),
  (3.7,11.5,25,-40,-80,-20,(-7.5,2,44),(8.5,0,0),-124,-50,.84),(3.3,11.8,21,-34,-70,-14,(-7.5,1.8,40),(8.5,0,0),-130,-52,.8),(.8,12.5,16,-6,-16,0,(-6.5,0,0),(6.5,0,0),None,0,0)]),
 jab2=(Arc((0,2),(90,46)),[(2.4,11.8,22,-34,-72,-14,(-7.5,1,26),(8.5,0,0),-122,-46,.82),(1.4,11.6,24,-40,-88,-20,(-7.5,.6,18),(8.5,0,0),-142,-52,.76),
  (1.4,12.2,13,0,0,0,(-7.5,0,0),(8,0,0),-6,-8,1),(.2,12.8,2,24,48,10,(-7.5,0,0),(7.5,.4,-8),84,24,1),
  (-.8,13,-6,34,72,18,(-7,0,0),(7,.9,-14),126,50,.84),(-.4,12.9,-3,28,62,14,(-7,0,0),(7,.6,-10),130,50,.8),(.5,12.6,14,0,4,0,(-6.5,0,0),(6.5,0,0),None,0,0)]),
 jab3=(Arc((0,-2),(90,70)),[(-1.4,13.2,-4,30,58,14,(-6.5,0,0),(6,1,-12),112,24,.9),(-3,13.9,-12,42,86,24,(-7,0,0),(6,3.4,-18),138,52,.84),
  (3.4,11,28,-4,-10,0,(-9,1.2,26),(10,0,0),10,8,1),(4.8,9.9,42,-34,-62,-10,(-9.5,2,44),(10.5,0,0),-74,-20,1),
  (5.4,9.6,45,-50,-96,-24,(-9,2.8,54),(10.5,0,0),-130,-66,.86),(5.2,9.8,42,-46,-88,-20,(-9,2.6,50),(10.5,0,0),-134,-68,.82),(1.6,12,24,-8,-20,0,(-7,.4,10),(7.5,0,0),None,0,0)]),
 side=(Cone(0,14),[(-2.6,12.2,2,40,74,16,(-7,0,0),(6,0,0),140,26,.85),(-4.2,9.6,16,56,106,24,(-8.5,0,0),(6.5,0,0),168,46,.8),
  (-1,9.6,50,46,96,6,(-15,3.6,66),(8,3.4,-4),172,20,.95),(1,9.2,54,46,92,4,(-16,5,74),(11,2.2,-14),170,14,.97),   # the dash
  (4.2,10.5,28,-8,-16,0,(-11,1.6,34),(11,0,0),4,8,1),(5.8,9.9,36,-44,-88,-10,(-11,2.6,52),(11.5,0,0),-106,-28,1),
  (6.4,9.9,34,-62,-128,-28,(-10.5,3.4,60),(11.5,0,0),-158,-56,.86),(6.2,10.1,31,-58,-120,-24,(-10.5,3.2,56),(11.5,0,0),-164,-56,.82),(1.8,12,20,-10,-26,0,(-7.5,.5,12),(8,0,0),None,0,0)]),
 up=(Arc((0,0),(78,-70)),[(-1,10.8,22,24,48,10,(-6.5,0,0),(6,0,0),112,20,.95),(-2,8.8,30,38,74,18,(-7,0,0),(6.5,0,0),142,44,.9),
  (1,14.2,2,-4,-14,0,(-5,1,30),(5,0,0),-36,-8,1),(.8,15.6,-12,-30,-56,-10,(-4.5,2.2,48),(4.5,.8,24),-112,-22,1),
  (.4,15.5,-18,-42,-84,-20,(-4.5,2.6,54),(4.5,.6,18),-146,-46,.9),(.4,14.8,-14,-36,-74,-16,(-4.5,1.8,44),(4.5,0,0),-150,-48,.86),(.2,12.6,13,-6,-14,0,(-6,0,0),(6,0,0),None,0,0)]),
 up_light=(Arc((0,0),(78,-70)),[(-.6,12,18,18,36,8,(-6,0,0),(6,0,0),84,20,.88),(-1,11.4,20,26,50,12,(-6.5,0,0),(6,0,0),104,34,.84),
  (.6,13.2,5,-2,-8,0,(-6,.5,16),(5.5,0,0),-30,-8,1),(.8,13.6,-5,-18,-38,-6,(-5.5,1,28),(5.5,0,0),-92,-20,1),
  (.6,13.3,-7,-24,-52,-10,(-5.5,1,26),(5.5,0,0),-118,-38,.88),(.2,12.6,12,-6,-14,0,(-6,0,0),(6,0,0),None,0,0)]),
 down=(Cone(-14,-16),[(-1,9.8,24,34,62,10,(-6.5,0,0),(6.5,0,0),136,20,.9),(-2,7.8,30,50,92,20,(-7,0,0),(7,0,0),162,40,.85),
  (1.2,7.2,28,-10,-18,0,(-8.5,.6,18),(9,0,0),2,8,1),(.4,7,16,-96,-128,-100,(8,0,0),(-8.5,0,0),-134,-16,1),
  (-.4,7.4,10,-196,-226,-190,(8.5,0,0),(-8,0,0),-228,-36,.95),(-.2,8.6,14,-286,-306,-290,(-4,1,20),(5.5,0,0),-300,-46,.88),(0,11,22,-356,-364,-360,(-6.5,0,0),(6.5,0,0),None,0,0)]),
 low=(Cone(-6,0),[(-1.6,6.8,40,30,62,10,(-6,0,0),(6.5,0,0),150,14,.62),(1.6,6.2,52,-14,-34,0,(-7.5,.5,16),(8,0,0),0,0,1),
  (2.2,6.1,54,-20,-46,0,(-7.5,.7,20),(8,0,0),-6,-4,1),(1,6.5,48,-10,-24,0,(-6.5,.2,6),(7,0,0),-20,-12,.84),(0,6.7,45,0,0,0,(-6,0,0),(6.5,0,0),None,0,0)]))
GROUND['lunge']=GROUND['side']   # the same dash and slash, quicker and lighter
# Air frames: hip x and y, lean, hip yaw, shoulder yaw, head yaw, right leg, left leg, then as above.
def b(t,k): return ('bend',t,k)
AIR=dict(
 air_f=(Arc((0,-2),(90,52)),[(23,34,-10,32,66,18,b(-6,60),b(66,104),142,46,.8),(23.5,34,18,-4,-10,0,b(-32,40),b(48,60),6,8,1),(23.8,34,28,-30,-58,-10,b(-46,34),b(30,46),-84,-24,1),
  (23.8,34,26,-44,-86,-20,b(-48,44),b(30,60),-126,-50,.86),(23.6,34,20,-36,-72,-14,b(-34,56),b(38,74),-130,-52,.82),(23,34,11,-4,-10,0,b(-8,52),b(46,84),None,0,0)]),
 air_uf=(Arc((0,46),(90,-34)),[(23,34,18,30,60,14,b(4,76),b(62,100),136,44,.82),(23.5,34,4,-4,-12,0,b(-24,40),b(46,66),2,6,1),(23.5,34,-8,-30,-58,-8,b(-38,34),b(40,60),-84,-22,1),
  (23.3,34,-14,-44,-86,-18,b(-36,46),b(50,80),-128,-48,.86),(23.2,34,-10,-36,-72,-14,b(-26,56),b(50,84),-132,-50,.82),(23,34,9,-4,-10,0,b(-8,52),b(46,84),None,0,0)]),
 air_u=(Arc((0,88),(16,0)),[(23.5,34,22,10,22,4,b(26,90),b(70,112),112,30,.86),(23.5,34,-2,0,0,0,b(-12,40),b(34,60),12,8,1),(23.8,33.5,-20,-14,-28,-4,b(20,30),b(52,50),-72,-22,1),
  (24,33.5,-30,-22,-44,-8,b(44,40),b(72,60),-112,-46,.88),(23.8,33.8,-22,-16,-34,-6,b(30,56),b(64,80),-116,-48,.84),(23,34,7,0,0,0,b(-4,54),b(46,86),None,0,0)]),
 air_d=(Arc((0,-88),(160,8)),[(23,32,-10,30,58,12,b(56,118),b(88,120),116,40,.86),(23,31.5,20,4,8,0,b(80,128),b(106,122),8,8,1),(23.2,31.5,26,-24,-46,-6,b(70,128),b(100,122),-66,-20,1),
  (23.4,31.8,14,-38,-74,-14,b(52,116),b(88,116),-122,-46,.88),(23.2,32.2,12,-30,-60,-10,b(40,100),b(76,108),-126,-48,.84),(23,33.4,13,-4,-8,0,b(10,76),b(56,96),None,0,0)]),
 air_df=(Arc((0,-46),(90,50)),[(23,33,-14,32,66,18,b(24,90),b(80,114),142,46,.82),(24,33,26,-4,-10,0,b(-42,44),b(82,110),4,8,1),(24,33,36,-30,-58,-10,b(-58,36),b(76,106),-84,-24,1),
  (24,33,34,-46,-88,-20,b(-58,48),b(70,104),-126,-50,.86),(23.8,33.4,26,-36,-72,-14,b(-40,58),b(62,98),-130,-52,.82),(23,34,13,-4,-10,0,b(-10,54),b(50,90),None,0,0)]))
# Roundhouse kicks: he turns right round and his leg sweeps behind him. Hip, lean, body yaw, head yaw, right leg angle (None when tucked), left leg.
SPIN_UP,SPIN_DOWN=Cone(-20,42),Cone(-4,-44)
KICKS=dict(
 air_ub=(SPIN_UP,[(23.5,33,14,46,30,None,b(40,90)),(25,32,34,118,96,138,b(20,80)),(26,31.5,46,196,168,204,b(14,84)),(25.4,32,36,264,250,268,b(26,96)),(24.2,33,20,322,320,None,b(44,100)),(23,34,10,360,360,None,b(46,84))]),
 air_db=(SPIN_DOWN,[(23.5,32,-6,46,30,None,b(70,118)),(24.4,31.5,2,118,96,138,b(78,124)),(25,31,8,196,168,204,b(84,126)),(24.6,31.5,10,264,250,268,b(76,122)),(24,32.6,10,322,320,None,b(60,108)),(23,34,10,360,360,None,b(46,84))]))
# Karate side kick straight behind: chamber, snap, hold, retract. Hip, lean, yaw, right leg, left leg.
SIDE_KICK=[(25,33,20,56,b(70,138),b(60,118)),(24.4,33,44,78,('kick',vec(180,0),1.16),b(66,122)),(23.4,33,50,84,('kick',vec(180,2),1.4),b(70,124)),
 (23.6,33,48,82,('kick',vec(180,1),1.34),b(68,122)),(24.4,33.4,30,54,b(-40,96),b(58,108)),(23,34,12,8,b(-8,56),b(48,86))]
# {frame: (from angle, to angle, thickness)} for each crescent.
SMEARS=dict(jab1={2:(150,-14,8),3:(58,-142,6)},jab2={2:(-158,16,8),3:(-50,140,6)},jab3={2:(150,-14,11),3:(62,-138,8)},side={4:(186,-18,10),5:(40,-186,8)},up_light={2:(112,-54,8),3:(0,-118,6)},
 up={2:(146,-62,11),3:(6,-164,8)},down={2:(180,-18,9),3:(20,-160,8),4:(-90,-262,5)},low={1:(64,-6,5)},
 air_f={1:(146,-14,8),2:(56,-140,6)},air_uf={1:(140,-18,8),2:(56,-142,6)},air_u={1:(116,-12,8),2:(50,-130,6)},air_d={1:(120,-12,8),2:(56,-138,6)},air_df={1:(146,-16,8),2:(56,-142,6)},
 air_ub={1:(44,146,5),2:(98,214,7),3:(170,276,4)},air_db={1:(44,146,5),2:(98,214,7),3:(170,276,4)})
SMEARS['lunge']={4:(180,-16,8),5:(40,-176,6)}
# Quick swipes at core speed. Each frame: swing angle, how far the stick runs past his arm, reach, shoulder yaw, head yaw, extra lean.
RUNNING=dict(run_fore=(Arc((0,0),(90,38)),[(132,42,.78,58,12,-4),(8,8,1,-6,0,4),(-84,-24,1,-52,-6,6),(-126,-50,.84,-74,-10,3)]),
 run_back=(Arc((0,2),(90,42)),[(-128,-50,.8,-72,-10,3),(-4,-8,1,0,0,4),(84,24,1,46,8,0),(128,46,.82,64,12,-4)]))
# The running legs on their own, shared by every attack he makes on the move. Their hips stay level,
# and the game rocks his upper body over them with STRIDE_BOB in player.gd.
def stride_hip(n): one,two=LEG[n],LEG[(n+4)%8]; st=one if n<4 else two; return G-1.2-LIFT[n%4]-fk((0,0),st[0],st[1])[1][1]
STRIDE_HIP=(20.6,stride_hip(1))
def stride(n):
    i=Image.new("RGBA",(W,H)); h=STRIDE_HIP; fkleg(i,(h[0]+.7,h[1]),LEG[(n+4)%8],'f'); cap(i,h,h,2.7,2.7,C['pelvis']); fkleg(i,(h[0]-.5,h[1]),LEG[n],'n'); return i
legs=[stride(n) for n in range(8)]
RUN_SMEARS=dict(run_fore={1:(148,-14,7),2:(54,-140,5.5)},run_back={1:(-150,16,7),2:(-50,140,5.5)})
# Each frame: hip x and height, lean, shoulder yaw, folded leg, front leg, planted hand, trailing arm, stick.
SKID=[(16,5,47,36,(64,130,168),(0,-22),(0,-74),(158,16),(174,0)),(15.5,4.8,49,46,(70,134,172),(0,-21),(0,-76),(154,24),(176,-4)),(16.5,4.8,49,40,(66,134,172),(0,-21),(0,-76),(158,18),(176,-4))]
# Walls. The wall is always ahead of him, 5 pixels from his middle, so its face is at x=29 in the frame.
WALL_X=29
# Pushing: hip x and height, lean, back foot, front foot, how high his hands are, head dip.
PUSH=[(13.6,10,29,(-17.5,1,26),(-6.5,0,0),9,0),(14.3,9.4,33,(-18,1.4,34),(-7,0,0),8,1)]
# Clinging: hip x and y, lean, right foot and left foot (height up the wall), left hand height, right arm, stick. The last is the fast slide.
CLING=[(20.5,36.5,-8,3,10.5,(8,40),(196,-38),(206,-34)),(20.5,37,-10,2.6,10,(8,37),(194,-42),(208,-38)),(19,38.5,-20,1,6.5,(6,62),(176,8),(168,26))]
# Kicking off, already facing away from the wall: hip, lean, yaw, back leg, front leg, right arm, left arm, stick.
KICK_OFF=[(25,34,26,20,('kick',vec(184,-26),1.2),('bend',86,112),(20,34),(-20,-10),(20,38)),(25.5,33.5,16,8,('bend',-44,18),('bend',70,96),(14,62),(-24,14),(16,60))]
# Reaching for the next hold stretches his arms, or they would vanish against his head.
CLIMB_ARMS=1.45
def wall_climb(n,mirror):
    """Scrambling up hand over hand. Each hand and the opposite foot hold the wall for half the cycle and slide down it as he rises."""
    def hold(p):   # position in the cycle -> how far down the hold is (0 top, 1 bottom) and how far off the wall
        p%=1
        if p<.5: return p*2,0
        q=(p-.5)*2; return 1-q*q*(3-2*q),math.sin(q*math.pi)
    p=n/8; beat=math.sin(4*math.pi*p); hip=(19,35.6+beat*.6); lean=3+2*beat; top=(hip[0]+math.sin(math.radians(lean))*TO,hip[1]-math.cos(math.radians(lean))*TO)
    def hand_(p):
        d,out=hold(p); t=(WALL_X-1.2-out*3.2,11.5+d*17.5); v=(t[0]-top[0],t[1]-top[1]-.8,0); return unit(v),min(math.hypot(*v[:2])/((UA+FA)*CLIMB_ARMS),.995)
    def foot_(p): d,out=hold(p); return ('foot',WALL_X-25.4-out*3.6,10-d*10.5,-82+out*50)
    twist_=14*math.sin(2*math.pi*p+.8)
    return figure(mirror,hip,lean,-twist_*.5+6,twist_+8,LOOK_UP,dict(w=foot_(p+.5),o=foot_(p)),hand_(p),hand_(p+.5),arms=CLIMB_ARMS)
# Pulling himself up. Each frame is posed round the corner of the ledge, which sits at x=29 and `height` above his feet.
# height, hip x and y, lean, curve of his back, right hand and left hand from the corner, right leg, left leg, head.
LEDGE=[(27,(19.2,35.6),2,0,(1.4,-.8),(.8,-.6),('wall',1.5),('wall',8),1),(19,(19.4,35),8,0,(2,-.8),(1.2,-.6),('wall',2),('wall',10),1),
 (11,(22.4,35),38,-1,(3.6,-.9),(2.6,-.7),('bend',-6,30),('bend',62,96),0),(4,(24.8,34.8),48,-1.6,(6.6,-.9),(5,-.7),('bend',-22,40),('bend',96,118),0),
 (0,(23.4,39.6),44,-1.4,None,None,('foot',-5,0,0),('foot',5,0,0),0)]
def ledge(n,mirror):
    height,hip,lean,curve,right,left,lw,lo,look=LEDGE[n]; l=math.radians(lean); top=(hip[0]+math.sin(l)*TO,hip[1]-math.cos(l)*TO+.8)
    def to(c): v=(WALL_X+c[0]-top[0],G-height+c[1]-top[1],0); return unit(v),min(math.hypot(*v[:2])/((UA+FA)*1.15),.995)
    leg_=lambda g:('foot',WALL_X-25.4,g[1],-82) if g[0]=='wall' else g
    hands=(to(right),to(left)) if right else (FRONT_REST,(unit((.7,.6,-.1)),.8))
    return figure(mirror,hip,lean,4,10,LOOK_UP if look else 0,dict(w=leg_(lw),o=leg_(lo)),*hands,arms=1.15,curve=curve)
# Core moves on the ground. He puts his weapon away for these, so they have no weapon sheets.
def planted(mirror,x,y,lean,hy,sy,hd,right_foot,left_foot,right,left,palms=None,arms=1.1,curve=0):
    """Feet on the floor. right and left: (direction, reach) of each hand."""
    return figure(mirror,(24+x,G-1.2-(y-1.2)*K),lean,hy,sy,hd,dict(w=('foot',*right_foot),o=('foot',*left_foot)),right,left,arms,curve,palms)[0]
def core_moves(m):
    up=vec(0,78); moves={}
    # A wide, low lunge. His front knee is over a flat foot, his back leg is planted well behind him, and his chest is over
    # his front thigh. His left hand reaches out, open, and his right, which holds his weapon, is raised behind him.
    def lunge(sink,lean,ahead,lift,back_hand,x=0,reach=.97,across=None):
        front=('set',(7.6+x*.3,6.1-sink*.6),(7.8,0 if m else -.9),0); back=('set',(-8+x*.3,5-sink*.7),(-11.6,-.9 if m else 0),180)
        yaw,chest,look=(-34,-16,-34) if m else (34,42,36)
        return figure(m,(23.2+x,G-1.2-8+sink),lean,yaw,chest,look,dict(w=back,o=front),back_hand,(vec(across if across is not None else -6 if m else 8,lift),reach),(1.08,1.5),0,(None,vec(0,ahead)))[0]
    high=(vec(158,34),.97)   # short and nearly straight
    moves['corecharge']=[lunge(0,24,70,4,high),lunge(.8,27,76,7,(vec(158,37),.97)),lunge(1.3,29,82,9,(vec(158,40),.97))]
    # The same stance, with his open hand lifting things into the air.
    moves['corelift']=[lunge(.4,3,96,3+o,high,-1,1) for o in (0,6)]
    # Both hands throwing, in steps of 22.5 degrees from straight up to straight down. The last frame gathers.
    rows=[]
    for n in range(9):
        a=90-22.5*n; f_=1-abs(n-4)/4; low=max(0,n-4)/4
        rows.append(planted(m,-.5+3.6*f_+low,13-1.6*f_-4.4*low,-12+(34*f_)+52*low*(1-f_*.4),4,0,0,(-8.5-2*f_,0,24*f_),(7.5+3*f_,0,0),(vec(16,a),.99),(vec(-16,a),.99),(vec(0,min(a+34,90)),)*2 if n<7 else (vec(0,10),)*2,1.45))
    rows.append(planted(m,-3,10.4,-8,26,40,6,(-8.5,0,0),(8,0,-6),(vec(165,-14),.7),(vec(60,-20),.55),(up,up)))
    moves['corethrow']=rows
    # Reaching out with both hands, then hauling back: level, high and low.
    moves['corepull']=[planted(m,2.6,11.4,26,4,0,0,(-8.5,0,16),(8.5,0,0),(vec(14,4),1),(vec(-14,4),1),(vec(0,-30),)*2,1.45),
        planted(m,-4,10,-20,18,26,0,(-8.5,0,0),(8,0,-10),(vec(160,-22),.62),(vec(40,-34),.5),(vec(0,20),)*2),
        planted(m,-3.6,11.4,-24,18,24,10,(-8.5,0,0),(8,0,-10),(vec(160,40),.86),(vec(120,56),.84),(vec(180,40),)*2,1.3),
        planted(m,-4,8.4,6,18,26,0,(-9,0,0),(8,0,-10),(vec(170,-46),.9),(vec(150,-62),.8),(vec(180,-40),)*2)]
    # Both hands high, then slammed flat on the floor.
    moves['coreslam']=[planted(m,-.5,13.4,-12,6,0,0,(-7.5,.6,14),(7,0,0),(vec(24,72),1),(vec(-24,72),1),(up,up),1.5),
        planted(m,1.2,5.6,58,4,0,-8,(-9,0,0),(8,0,0),(vec(20,-62),.98),(vec(-20,-62),.98),(vec(10,-4),)*2),
        planted(m,.8,6.6,50,4,0,-4,(-9,0,0),(8,0,0),(vec(24,-58),.92),(vec(-24,-58),.92),(vec(10,-4),)*2)]
    # A quick one-handed push: straight up to straight ahead, then a small windup.
    rows=[]
    for n in range(5):
        a=90-22.5*n; rows.append(planted(m,.4+n*.5,12.6-n*.25,-4+5*n,10,34,0,(-7.5,0,n*4),(6.5+n*.4,0,0),(vec(170,-44),.6),(vec(0,a),1),(None,vec(0,min(a+50,110))),(1.15,1.6)))
    rows.append(planted(m,-1,11.6,6,10,20,6,(-7,0,0),(6.5,0,0),(vec(160,-50),.7),(vec(-20,-20),.5)))
    moves['coretap']=rows
    # Braced, drawing things in to one open hand, in steps of 22.5 degrees from straight up to straight down.
    # Two frames for each: reaching, then taking one in. His whole upper body leans the way he aims.
    # In the air it is the same above the waist, with his legs tucked and trailing.
    def drawing_in(a,taking,air):
        lean=13-a*(.4 if a>0 else .24)-(5 if taking else 0); reach=.8 if taking else .98; across=(30 if 30<a<80 else -6) if m else 8; x=-1.6 if taking else -.4
        if not air: return lunge(1.6+max(0,-a)/90*1.4,lean,a+84,a,high,x,reach,across)
        yaw,chest,look=(-34,-16,-34) if m else (34,42,36)
        return figure(m,(23.4+x*.5,G-1.2-11),lean,yaw,chest,look,dict(w=('bend',-16,62),o=('bend',62,88)),high,(vec(across,a),reach),(1.08,1.5),0,(None,vec(0,a+84)))[0]
    for name,air in (('coreabsorb',False),('coreabsorbair',True)):
        moves[name]=[drawing_in(90-22.5*n,k,air) for n in range(9) for k in (0,1)]
    # Putting stored energy into his weapon: he holds it up in front of him and sweeps his left palm along it.
    def sweeping(palm,reach,lean,air):
        right=(vec(24,-16),.66); left=(vec(*palm),reach); yaw,chest,look=(-20,-6,-30) if m else (20,26,32)
        if air: return figure(m,(23.6,G-1.2-11),lean,yaw,chest,look,dict(w=('bend',-16,62),o=('bend',62,88)),right,left,1.15,0,(None,vec(0,40)))[0]
        return planted(m,-.6,11,lean,yaw,chest,look,(-6.4,0,180,-1),(6.4,0,0,1),right,left,(None,vec(0,40)),1.15)
    for name,air in (('imbue',False),('imbueair',True)):
        moves[name]=[sweeping(p,r,l,air) for p,r,l in (((18,-20),.66,6),((6,2),.86,3),((2,22),1.0,-2))]
    # Hanging by his right hand from the vine whip, in steps of 15 degrees from behind him to ahead. His legs trail.
    def hanging(a):
        l=math.radians(a); yaw,chest,look=(-16,-6,-24) if m else (16,22,26); up_=vec(0 if a>=0 else 180,90-abs(a))
        return figure(m,(24-5*math.sin(l),G-13.4+abs(a)*.03),a*.8,yaw,chest,look,dict(w=('bend',-12+a*.35,34),o=('bend',34+a*.35,58)),(up_,.97),(vec(150,-46),.7),(1.35,1.1),0)[0]
    moves['vineswing']=[hanging(15*(n-4)) for n in range(9)]
    # The outward burst: he gathers himself in, then shoves out to both sides at once, chest to the camera.
    t=-1 if m else 1; out,back_=(0,180) if m else (180,0)   # the sides his right and left hands go to
    moves['coreburst']=[planted(m,-.4,8.8,20,24*t,30*t,10*t,(-6.6,0,180,-1),(6.6,0,0,1),(vec(20*t,-4),.42),(vec(-20*t,8),.42),(vec(0,80),vec(0,80))),
        planted(m,0,13.2,-4,50*t,74*t,44*t,(-7.4,.4,150,-1),(7.4,.4,30,1),(vec(out,9),.99),(vec(back_,9),.99),(vec(out,82),vec(back_,82)),1.5),
        planted(m,0,9.4,2,50*t,74*t,44*t,(-8.4,0,180,-1),(8.4,0,0,1),(vec(out,-3),.97),(vec(back_,-3),.97),(vec(out,74),vec(back_,74)),1.45),
        planted(m,0,10.6,6,40*t,54*t,40*t,(-7.6,0,180,-1),(7.6,0,0,1),(vec(out,-34),.88),(vec(back_,-34),.88),(vec(out,10),vec(back_,10)),1.25)]
    # Winding up the down smash: sunk low, both hands high over his head. He sinks and strains as it builds.
    moves['smashcharge']=[planted(m,x,y,lean,8*t,6,10*t,(-7.6,0,180,-1),(7.4,0,0,1),(vec(150,e),r),(vec(40,e),r),(up,up),1.35) for x,y,lean,e,r in
        ((0,10.6,2,64,.86),(-.3,8.8,-6,70,.92),(-.5,8.2,-9,74,.95))]
    # Putting his weapon away: up in front of him, over his right shoulder, down behind his back, and his hand comes back empty.
    t=-1 if m else 1
    moves['stow']=[planted(m,x,y,lean,16*t,30*t,36*t,(-4.6,0,0),(5,-.4 if m else 0,0),hand_,(vec(-10 if m else 30,-44+o),.72),None,1.1) for x,y,lean,hand_,o in (
        (-.2,12,8,(vec(30,-8),.72),0),(-.5,12.4,2,(vec(40,44),.84),-4),(-.7,12.7,-2,(vec(140,66),.72),-8),(-.5,12.5,1,(vec(165,34),.5),-6),(-.2,12.1,6,(vec(150,-38),.66),-2),(0,11.8,9,(vec(60,-44),.66),0))]
    return moves
# His weapon in each of those frames: direction, and how far it reaches either side of his hand. None once it is put away.
def core_sticks():
    over=[(vec(14,36),15,6)]*3; flat=(vec(4,4),10.5,10.5); rest=(vec(200,38),10.5,10.5)
    sweep=[(vec(8,34),15,6),(vec(8,36),15,6),(vec(8,40),15,6)]
    hang=[(vec(0 if n>=4 else 180,90-15*abs(n-4)),9,7) for n in range(9)]
    return dict(vineswing=hang,imbue=sweep,imbueair=sweep,corecharge=over,corelift=over[:2],coreabsorb=over*6,coreabsorbair=over*6,coreburst=[(vec(10,64),10.5,10.5),(vec(0,86),10.5,10.5),(vec(0,80),10.5,10.5),(vec(0,60),10.5,10.5)],smashcharge=[(vec(0,172),10.5,10.5)]*3,coretap=[rest]*6,
        corethrow=[(vec(0,a+78),10.5,10.5) for a in (90-22.5*n for n in range(9))]+[(vec(170,52),10.5,10.5)],
        corepull=[(vec(0,78),10.5,10.5),(vec(160,30),10.5,10.5),(vec(170,70),10.5,10.5),(vec(180,20),10.5,10.5)],
        coreslam=[(vec(0,172),10.5,10.5),flat,flat],
        stow=[(vec(10,58),11,9),(vec(20,96),11,9),(vec(180,-28),11,8),(vec(170,-72),9,4),None,None])
# name, hip, lean, shoulder yaw, head yaw, curve of his back, right leg, left leg, right arm, left arm, stick.
HURT=[('hurt',(21.6,36),-24,12,0,1.6,('foot',-8,0,0),('bend',58,40),(24,34),(-12,20),(40,60)),('hurt',(21.4,36.8),-16,8,0,1,('foot',-8,0,0),('bend',44,46),(20,4),(-10,-8),(30,40)),
 ('death',(21.6,36),-26,12,0,1.8,('foot',-7,0,0),('bend',52,36),(24,40),(-12,26),(40,60)),('death',(21.5,39.6),-10,10,0,-.6,('foot',-5,0,0),('foot',4,0,0),(30,-40),(0,-50),(20,-10)),
 ('death',(22,43.2),-34,10,0,-.8,('foot',2,0,-20),('foot',7.5,0,-24),(150,-30),(40,-10),(176,0)),('death',(22.4,45),-66,8,0,-.4,('foot',6,0,-50),('foot',10.5,0,-60),(160,-6),(60,20),(180,0)),
 ('death',(23,45.4),-86,8,0,0,('bend',88,6,70),('bend',80,-4,60),(172,2),(150,20),(180,0)),('death',(23,45.6),-88,8,0,0,('bend',90,2,80),('bend',87,0,74),(174,0),(165,8),(180,0))]
WALL=("wallpush","cling","wallclimb","walljump","ledge")
MELEE,SWINGS={},{}   # drawings, and for each frame (hand, stick direction, front, back, smear centre)
for side in ("near","far"):
    mir=side=="far"; flip_z=lambda d:(d[0],d[1],d[2]*(-1 if mir else 1))
    def store(name,rows): MELEE[name,side]=[r[0] for r in rows]; SWINGS[name,side]=[r[1:] for r in rows]
    for name,(arc,frames) in [*GROUND.items(),*AIR.items()]:
        rows=[]
        for fr in frames:
            x,y,lean,hy,sy,hd,lw,lo,phi,lag,reach=fr; ground=name in GROUND
            hip=(24+x,G-1.2-(y-1.2)*K) if ground else (x,y)
            fix=lambda t:('foot',t[0]*.78,t[1]*K,t[2]) if ground else t
            if phi is None: hand,stickd,front,back=FRONT_REST,vec(0,20),12,9
            else: d=arc.at(phi); hand=(d,reach); stickd=arc.at(phi+lag); front,back=(20 if name in('side','lunge','jab3','up') else 18),4
            img,at=figure(mir,hip,lean,hy,sy,hd,dict(w=fix(lw),o=fix(lo)),hand,counter(hand[0]))
            rows.append((img,at,flip_z(stickd),front,back,(hip[0]+math.sin(math.radians(lean))*7.5,hip[1]-math.cos(math.radians(lean))*7.5)))
        store(name,rows)
    for name,(arc,frames) in KICKS.items():
        rows=[]
        for x,y,lean,yaw,hd,phi,lo in frames:
            d=vec(yaw+10,-30); leg_=b(64,120) if phi is None else ('kick',arc.at(phi),1.42)
            img,at=figure(mir,(x,y),lean,yaw,yaw,hd,dict(w=leg_,o=lo),(d,.74),(vec(yaw-30,-30),.7)); rows.append((img,at,flip_z(vec(yaw,14)),11,9,(x,y)))
        store(name,rows)
    rows=[]
    for x,y,lean,yaw,lw,lo in SIDE_KICK:
        img,at=figure(mir,(x,y),lean,yaw,yaw*.9,min(yaw,30)*.5,dict(w=lw,o=lo),(vec(14,-24),.76),(vec(30,-10),.62)); rows.append((img,at,flip_z(vec(8,18)),11,9,(x,y)))
    store('air_b',rows)
    for name,(arc,swing) in RUNNING.items():   # upper body only: his legs are a separate layer, drawn below
        rows=[]
        for phi,lag,reach,sy,hd,more in swing:
            hip,lean,d=STRIDE_HIP,41+more,arc.at(phi); img,at=figure(mir,hip,lean,sy*.25,sy,hd,None,(d,reach),counter(d))
            rows.append((img,at,flip_z(arc.at(phi+lag)),18,4,(hip[0]+math.sin(math.radians(lean))*7.5,hip[1]-math.cos(math.radians(lean))*7.5)))
        store(name,rows)
    def at_wall(height,out=0): return ('foot',WALL_X-25.4-out,height,-82)
    rows=[]
    for x,y,lean,back_foot,front_foot,hands,dip in PUSH:
        top=(x+math.sin(math.radians(lean))*TO,G-1.2-y-math.cos(math.radians(lean))*TO); reach_=lambda drop_:unit((WALL_X-1.6-top[0],hands-8+drop_,0)); span=lambda d:min((WALL_X-1.6-top[0])/max(d[0],.2)/(UA+FA),1)
        r_,l_=reach_(-1),reach_(1.5); img,at=figure(mir,(x,G-1.2-y),lean,4,8,-dip*4,dict(w=('foot',*back_foot),o=('foot',*front_foot)),(r_,span(r_)),(l_,span(l_))); rows.append((img,at,flip_z(vec(0,80)),11,9,(x,30)))
    store('wallpush',rows)
    rows=[]
    for x,y,lean,low_foot,high_foot,plant,arm_,stickd in CLING:
        img,at=figure(mir,(x,y),lean,10,26,10,dict(w=at_wall(low_foot),o=at_wall(high_foot)),(vec(*arm_),.9),(vec(*plant),.86)); rows.append((img,at,flip_z(vec(*stickd)),11,9,(x,30)))
    store('cling',rows)
    store('wallclimb',[(*wall_climb(n,mir),flip_z(vec(0,70)),11,9,(20,30)) for n in range(8)])
    store('ledge',[(*ledge(n,mir),flip_z(vec(0,[80,70,30,8,14][n])),11,9,(20,30)) for n in range(5)])
    rows=[]
    for x,y,lean,yaw,back_leg,front_leg,arm_,other_,stickd in KICK_OFF:
        img,at=figure(mir,(x,y),lean,yaw,yaw,0,dict(w=back_leg,o=front_leg),(vec(*arm_),.95),(vec(*other_),.9)); rows.append((img,at,flip_z(vec(*stickd)),11,9,(x,30)))
    store('walljump',rows)
    # Skid: one knee folded under him, front leg stretched ahead, left hand on the floor, right arm trailing with the weapon.
    rows=[]
    for x,y,lean,yaw,knee,front_leg,plant,back_arm,stickd in SKID:
        img,at=figure(mir,(x,G-1.2-y),lean,yaw*.4,yaw,6,dict(w=('bend',*knee),o=('kick',vec(*front_leg),1.42)),(vec(*back_arm),.93),(vec(*plant),1)); rows.append((img,at,flip_z(vec(*stickd)),11,9,(x,30)))
    store('skid',rows)
    # Knocked back: thrown open, head back. Then falling: reeling, knees going, over backwards, flat on his back.
    rows=[]
    for name,hip,lean,yaw,hd,curve,lw,lo,ra,la,st_ in HURT:
        rows.append((name,(*figure(mir,hip,lean,yaw*.5,yaw,hd,dict(w=lw,o=lo),(vec(*ra),.94),(vec(*la),.94),1.15,curve),flip_z(vec(*st_)),11,9,(24,30))))
    for name in ('hurt','death'): store(name,[r[1] for r in rows if r[0]==name])
    store('crouch',[(*figure(mir,(24,G-1.2-(5.6-o)*K),45,0,4,0,dict(w=('foot',-4.7,0,0),o=('foot',5,0,0)),FRONT_REST,(unit((.7,.6,-.1)),.8)),flip_z(vec(0,14)),10.5,10.5,(24,30)) for o in (0,.7)])
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","assets","hero")
for name,frames in dict(idle=idle,run=run,jump=jump,runjump=runjump,corejump=corejump,somersault=somersault,fall=fall,airtwist=airtwist,droproll=droproll,corepush=corepush,corefly=corefly,dash=dash,run_legs=legs).items():
    strip=Image.new("RGBA",(W*len(frames),H))
    for n,f in enumerate(frames): strip.paste(f,(W*n,0))
    strip.save(os.path.join(OUT,name+".png"))

os.makedirs(os.path.join(OUT,"core"),exist_ok=True)
CORE={side:core_moves(side=="far") for side in ("near","far")}
for side in ("near","far"):
    for name,frames in CORE[side].items():
        strip=Image.new("RGBA",(W*len(frames),H))
        for n,f in enumerate(frames): strip.paste(f,(W*n,0))
        strip.save(os.path.join(OUT,"core",f"{name}_{side}.png"))

# Healing: he faces the screen and bites his stick, a hand on each end of it.
FRONT="""...XXXXX...
.XXXXXXXXX.
XXXXXXXXXXX
XXfffffffXX
XfffffffffX
XfEfffffEfX
XfffffffffX
.fffffffff.
..fffffff..
....fff....""".split("\n")
# How far he sinks, height of the stick below the top of his shoulders, how far out his hands are, eyes shut.
HEAL=[(0,7,8,0),(0,0,8.4,0),(.5,-2.4,8.6,1),(1.1,-2.2,8.2,1),(0,2.6,8.2,0)]
def facing_us(sink,drop,out,shut):
    i=Image.new("RGBA",(W,H)); hy=37.2+sink*.8; sy=28.4+sink; hand=sy+drop
    for s_,n in ((-1,'n'),(1,'f')):
        kx=24+s_*(4.6+sink*.5); cap(i,(24+s_*2,hy),(kx,41.6+sink*.4),2.3,1.9,C[n+'ul']); cap(i,(kx,41.6+sink*.4),(24+s_*4.6,45.6),1.8,1.4,C[n+'ll']); cap(i,(24+s_*4.7,45.9),(24+s_*6.6,46.1),1.3,1.1,C[n+'ft'])
    cap(i,(20.6,sy+.6),(27.4,sy+.6),2.3,2.3,C['torso']); cap(i,(24,sy+2),(24,hy-1),4.1,3.1,C['chest']); cap(i,(22.3,hy),(25.7,hy),2.4,2.4,C['pelvis'])
    cx,cy=24,round(sy-6.6+(1 if shut and sink>1 else 0))
    for y,row in enumerate(FRONT):
        for x,c in enumerate(row):
            if c!='.': i.putpixel((cx-5+x,cy-5+y),({'X':C['head'],'f':C['face'],'E':C['face'] if shut else 120}[c],)*3+(255,))
    if shut:
        for x in (-4,-3,3,4): i.putpixel((cx+x,cy),(128,128,128,255))
    for s_,n in ((-1,'n'),(1,'f')):
        el=(24+s_*(out+.6),max(sy+5.4,hand+4.6) if drop<5 else sy+4); cap(i,(24+s_*4.4,sy+1),el,1.75,1.5,C[n+'ua']); cap(i,el,(24+s_*(out-1.4),hand),1.45,1.6,C[n+'fa'])
    return i,hand
healing=[facing_us(*h) for h in HEAL]
strip=Image.new("RGBA",(W*len(healing),H))
for n,(f,_) in enumerate(healing): strip.paste(f,(W*n,0))
strip.save(os.path.join(OUT,"heal.png"))

# --- weapon layer: drawn on its own so the weapon can change without touching the body.
# "near" sheets go in front of him (facing right), "far" sheets behind him (facing left, then flipped).
WW,WH,AX,AY=96,80,48,63                       # frame size, and where his feet sit in it
WOOD,WOOD_D,SMEAR,SMEAR_D=(176,128,82,255),(112,76,56,255),(246,240,222,255),(206,188,160,255)
def solid(img,draw,colour):
    m=Image.new("L",(WW*S,WH*S)); draw(ImageDraw.Draw(m)); m=m.resize((WW,WH),Image.BOX).point(lambda v:255 if v>=112 else 0); img.paste(colour,(0,0),m)
def shift(p): return (p[0]-24+AX,p[1]-47+AY)
STYLES=("stick","gimer"); STYLE="stick"; CURL=1   # every weapon is drawn for every pose, each into its own folder
BARK,BARK_D,BARK_L=(150,104,58,255),(88,58,38,255),(190,144,86,255)
def crook(img,x,y,ux,uy,front,back):
    """The gimer stick: gnarled, a little bent, with a knob at the butt and its far end curled over into a hook."""
    k=min(1,(front+back)/17); r=2.5*k; nx,ny=-uy,ux   # the hook curls to this side
    if nx<0 or (abs(nx)<.01 and ny<0): nx,ny=-nx,-ny
    nx,ny=nx*CURL,ny*CURL
    n=26; line=[]; top=max(front-r,1)
    for i in range(n+1):
        s=-back+(top+back)*i/n; w=(math.sin(s*.55+.8)*.5+math.sin(s*1.3)*.2)*k
        line.append((x+ux*s+nx*w,y+uy*s+ny*w,1.02+.16*math.sin(s*1.9)+(.55 if i<3 else 0)))
    ex,ey,_=line[-1]; cx,cy=ex+nx*r,ey+ny*r
    for i in range(1,15):
        a=math.radians(165*i/14); line.append((cx-nx*r*math.cos(a)+ux*r*math.sin(a),cy-ny*r*math.cos(a)+uy*r*math.sin(a),1.0-.25*i/14))
    def paint(grow,ox,oy,part): return lambda d:[d.ellipse([(px+ox-(w+grow))*S,(py+oy-(w+grow))*S,(px+ox+w+grow)*S,(py+oy+w+grow)*S],fill=255) for px,py,w in part]
    solid(img,paint(.12,0,0,line),BARK_D); solid(img,paint(-.42,0,-.4,line),BARK)
    for i in (5,14,21): px,py,w=line[i]; solid(img,paint(-.35,0,-.3,[(px,py,1.0)]),BARK_L)
def stick(img,hand,angle,front,back,fist):
    """Angle in degrees, 0 pointing ahead and 90 pointing up. front and back are the lengths either side of his hand."""
    x,y=shift(hand); t=math.radians(angle); ux,uy=math.cos(t),-math.sin(t)
    tip,butt=(x+ux*front,y+uy*front),(x-ux*back,y-uy*back)
    if STYLE=="gimer":
        crook(img,x,y,ux,uy,front,back)
        if fist: solid(img,lambda d:d.ellipse([(x-1.7)*S,(y-1.7)*S,(x+1.7)*S,(y+1.7)*S],fill=255),(C['nfa'],)*3+(255,))
        return
    def bar(w,ox=0,oy=0): return lambda d:d.line([((butt[0]+ox)*S,(butt[1]+oy)*S),((tip[0]+ox)*S,(tip[1]+oy)*S)],fill=255,width=int(w*S))
    solid(img,bar(2.1),WOOD_D); solid(img,bar(1.25,0,-.35),WOOD)
    if fist: solid(img,lambda d:d.ellipse([(x-1.7)*S,(y-1.7)*S,(x+1.7)*S,(y+1.7)*S],fill=255),(C['nfa'],)*3+(255,))
def solid_quads(img,quads,colour):
    solid(img,lambda d:[d.polygon([(x*S,y*S) for x,y in q],fill=255) for q in quads],colour)
def swoosh(layers,path,centre,radius,a0,a1,thick,mirror,floor=None):
    """One crescent along a swing path, growing towards its leading end. Whatever is beyond him goes on the back layer.
    Its thickness is measured on screen, so flat swings stay bold. Swings on the ground flatten against the floor."""
    cx,cy=shift(centre); low=floor if floor else 1e9
    def spot(t): d=path.at(a0+(a1-a0)*t); z=d[2]*(-1 if mirror else 1); return cx+d[0]*radius,min(cy+d[1]*radius+z*radius*PITCH,low),z
    for share,colour in ((1,SMEAR_D),(.6,SMEAR)) if thick>5 else ((1,SMEAR),):
        quads={0:[],1:[]}; last=None
        for n in range(97):
            t=n/96; x,y,z=spot(t); x0,y0,_=spot(max(0,t-.01)); x1,y1,_=spot(min(1,t+.01))
            nx,ny=-(y1-y0),x1-x0; l=math.hypot(nx,ny) or 1; nx/=l; ny/=l
            if nx*(cx-x)+ny*(cy-y)<0: nx,ny=-nx,-ny
            w=max(thick*share*.9*(t**.9)*min(1,(1-t)*9),.02); now=((x,y),(x+nx*w,min(y+ny*w,low)),z)
            if last: quads[0 if z>=-.05 else 1].append([last[0],now[0],now[1],last[1]])
            last=now
        for k in (0,1):
            if quads[k]: solid_quads(layers[k],quads[k],colour)
HOLD=dict(idle=(24,0),run=(12,.3),dash=(16,.15),jump=(42,.22),runjump=(18,.22),fall=(38,0),airtwist=(74,0),droproll=(8,0),somersault=(62,1),corejump=(62,1),corepush=(62,1),corefly=(146,1))   # stick angle, and how much it follows his forearm
SETS=dict(idle=idle,run=run,dash=dash,jump=jump,runjump=runjump,fall=fall,airtwist=airtwist,droproll=droproll,somersault=somersault,corejump=corejump,corepush=corepush,corefly=corefly)
WOUT=os.path.join(OUT,"..","weapons"); [os.makedirs(os.path.join(WOUT,s),exist_ok=True) for s in STYLES]
def weapon_sheet(name,side,count,draw):
    """draw(layers, n) paints frame n, where layers[0] is in front of his body and layers[1] behind it."""
    global STYLE
    for STYLE in STYLES:
        strips=[Image.new("RGBA",(WW*count,WH)) for _ in range(2)]
        for n in range(count):
            layers=[Image.new("RGBA",(WW,WH)) for _ in range(2)]; draw(layers,n)
            for strip,i in zip(strips,layers): strip.paste(i,(WW*n,0))
        for strip,part in zip(strips,("front","back")): strip.save(os.path.join(WOUT,STYLE,f"{name}_{side}_{part}.png"))
for side in ("near","far"):
    for name,frames in SETS.items():
        def held(layers,n):
            elbow,hand=HANDS[id(frames[n])][side]; base,gain=HOLD[name]; base=58 if name=='idle' and side=='far' else base; fore=math.degrees(math.atan2(hand[0]-elbow[0],hand[1]-elbow[1]))
            stick(layers[0 if side=="near" else 1],hand,base+gain*((fore-60+180)%360-180),10.5,10.5,side=="near")
        weapon_sheet(name,side,len(frames),held)
def stick3(layers,hand,d,front,back,fist,floor):
    """A stick pointing along a 3D direction, so it shortens as it turns towards or away from the camera."""
    sx,sy=d[0],d[1]+d[2]*PITCH; l=math.hypot(sx,sy); near=hand[2]+d[2]*front*.5>-.5
    room=floor-shift(hand[:2])[1] if floor else 99
    if sy*front>room>0:   # lay it along the floor when it would go through
        sy=room/front; l=math.hypot(sx,sy)
    stick(layers[0 if near else 1],hand[:2],math.degrees(math.atan2(-sy,sx)),front*l,back*l,False)
    if near and fist: x,y=shift(hand[:2]); solid(layers[0],lambda q:q.ellipse([(x-1.7)*S,(y-1.7)*S,(x+1.7)*S,(y+1.7)*S],fill=255),(fist,)*3+(255,))
MOUT={k:os.path.join(OUT,k) for k in ("melee","wall")}; [os.makedirs(d,exist_ok=True) for d in MOUT.values()]
REACH=dict(jab3=30,side=31,lunge=30,up=30,air_ub=22,air_db=22,low=28)
for (name,side),frames in MELEE.items():
    strip=Image.new("RGBA",(W*len(frames),H))
    for n,f in enumerate(frames): strip.paste(f,(W*n,0))
    strip.save(os.path.join(MOUT["wall" if name in WALL else "melee"],f"{name}_{side}.png"))
    def swung(layers,n):
        hand,d,front,back,centre=SWINGS[name,side][n]; sm=RUN_SMEARS[name].get(n) if name in RUNNING else SMEARS.get(name,{}).get(n)
        floor=AY-.6 if name in GROUND or name in RUNNING else None
        if sm: swoosh(layers,(GROUND.get(name) or AIR.get(name) or KICKS.get(name) or RUNNING.get(name))[0],centre,REACH.get(name,28),*sm,side=="far",floor)
        stick3(layers,hand,d,front,back,C['nfa'] if side=="near" else C['ffa'],floor)
    weapon_sheet(name,side,len(frames),swung)
for side in ("near","far"):
    for name,sticks in core_sticks().items():
        def gripped(layers,n):
            global CURL
            CURL=-1 if name in ('corecharge','corelift','coreabsorb','coreabsorbair') else 1
            if sticks[n]:
                d,front,back=sticks[n]; x,y,z=RIGHT[id(CORE[side][name][n])]; stick3(layers,(x,min(y,45.4),z),(d[0],d[1],d[2]*(-1 if side=="far" else 1)),front,back,C['nfa'] if side=="near" else C['ffa'],AY-.6)
        weapon_sheet(name,side,len(CORE[side][name]),gripped)
CURL=1
def bitten(layers,n):
    """The stick lies level across his mouth, with his fists over it."""
    y=healing[n][1]; stick(layers[0],(24,y),0,11.5,11.5,False)
    for s_,g in ((-1,C['nfa']),(1,C['ffa'])): x,yy=shift((24+s_*(HEAL[n][2]-1.4),y)); solid(layers[0],lambda q:q.ellipse([(x-1.7)*S,(yy-1.7)*S,(x+1.7)*S,(yy+1.7)*S],fill=255),(g,)*3+(255,))
for side in ("near","far"): weapon_sheet("heal",side,len(healing),bitten)

if __name__=="__main__":
    # Where his open palm is in each absorb pose, from his feet, facing right. core_power.gd reads this.
    import json
    palms={}
    for name in ("coreabsorb","coreabsorbair"):
        for side in ("near","far"):
            row=[]
            for n in range(9):
                x,y=LEFT[id(CORE[side][name][n*2])][:2]; a=math.radians(90-22.5*n); row.append([round(x-24+2.5*math.cos(a),1),round(y-47-2.5*math.sin(a),1)])
            palms[name+"_"+side]=row
    json.dump(palms,open(os.path.join(OUT,"core","palms.json"),"w"))
