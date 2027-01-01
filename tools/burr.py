"""Draws the Burr, a small thorn-backed pouncer, into assets/monsters/burr. Placeholder art.
Frames are 48x32, facing right, with the feet on row 31. Run: python3 tools/burr.py (needs Pillow)."""
import math,os
from PIL import Image,ImageDraw
W,H,S,G=48,32,8,31.0
HIDE,HIDE_L,HIDE_D=(92,62,92),(128,90,118),(56,38,62)
THORN,THORN_D=(214,192,150),(150,122,100)
EYE,MOUTH,TOOTH,CLAW=(255,202,84),(176,52,58),(238,228,206),(40,28,44)
UP,LO=4.6,4.8   # upper and lower leg
def paint(img,draw,colour):
    m=Image.new("L",(W*S,H*S)); draw(ImageDraw.Draw(m)); m=m.resize((W,H),Image.BOX).point(lambda v:255 if v>=116 else 0); img.paste(colour+(255,),(0,0),m)
def cap(img,a,b,r0,r1,c):
    def d(q):
        for k in range(31):
            t=k/30; x=a[0]+(b[0]-a[0])*t; y=a[1]+(b[1]-a[1])*t; r=r0+(r1-r0)*t; q.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=255)
    paint(img,d,c)
def tri(img,p,c): paint(img,lambda q:q.polygon([(x*S,y*S) for x,y in p],fill=255),c)
def leg(img,hip,foot,back,c,claw):
    dx,dy=foot[0]-hip[0],foot[1]-hip[1]; d=math.hypot(dx,dy) or .1; l=min(d,UP+LO-.1); foot=(hip[0]+dx/d*l,hip[1]+dy/d*l)
    a=math.atan2(dy,dx); k=math.acos(max(-1,min(1,(UP*UP+l*l-LO*LO)/(2*UP*l))))*(-1 if back else 1); knee=(hip[0]+math.cos(a+k)*UP,hip[1]+math.sin(a+k)*UP)
    cap(img,hip,knee,2.3 if back else 2,1.5,c); cap(img,knee,foot,1.4,1.0,c); cap(img,(foot[0]+.1,foot[1]-.1),(foot[0]+1.9,foot[1]+.1),1.0,.7,claw)
def burr(x=22,y=20.5,pitch=0,head=0,jaw=0,legs=((-9,0),(-6,0),(5,0),(8,0)),spines=1.0,tail=20,reach=0,eye=True,limp=False):
    """x, y: middle of his body. pitch: nose up in degrees. legs: where each foot is from x, and how high: far back, near back, far front, near front.
    spines: how far his thorns stand up. reach: how far his neck stretches."""
    i=Image.new("RGBA",(W,H)); t=math.radians(pitch); c,s=math.cos(t),math.sin(t)
    at=lambda u,v:(x+u*c+v*s,y-u*s+v*c)   # along his body, and down from it
    rump,chest=at(-6.5,.4),at(5.2,-.6)
    foot=lambda f:(x+f[0],G-.9-f[1])
    leg(i,at(-6.2,1.6),foot(legs[0]),True,HIDE_D,CLAW); leg(i,at(5.6,2),foot(legs[2]),False,HIDE_D,CLAW)
    ta=math.radians(180-tail); mid=(rump[0]-3+0*math.cos(ta),rump[1]-1); end=(mid[0]+math.cos(ta)*5,mid[1]-math.sin(ta)*5)
    cap(i,rump,mid,1.8,1.3,HIDE); cap(i,mid,end,1.3,1.5,HIDE); tri(i,[(end[0]-1,end[1]-2),(end[0]-4,end[1]-1.4),(end[0]-.6,end[1]+1.4)],THORN)
    # Thorns along his back, longest over the shoulders.
    for u,l in ((-8.2,2.6),(-4.8,3.6),(-1.4,4.4),(2.2,5.4),(5.6,4.8)):
        b=at(u,-2.6 if u<0 else -3.8); a=math.radians(pitch+118+(1-spines)*36); ll=l*(.55+.45*spines)+1.4; n=(math.cos(a),-math.sin(a)); p=(-n[1],n[0])
        tri(i,[(b[0]+p[0]*1.7,b[1]+p[1]*1.7),(b[0]-p[0]*1.7,b[1]-p[1]*1.7),(b[0]+n[0]*ll,b[1]+n[1]*ll)],THORN if u>-6 else THORN_D)
    cap(i,rump,chest,4.0,5.0,HIDE); cap(i,at(-5.5,-1.8),at(4.6,-3),1.5,2.1,HIDE_L)
    h=math.radians(pitch+head); hc,hs=math.cos(h),math.sin(h); neck=at(8.6+reach,-1.6); on=lambda u,v:(neck[0]+u*hc+v*hs,neck[1]-u*hs+v*hc)
    cap(i,chest,neck,4.2,3.4,HIDE)
    j=math.radians(pitch+head-8-jaw); jaw_=(on(.6,1.8)[0]+math.cos(j)*5.4,on(.6,1.8)[1]-math.sin(j)*5.4)
    if jaw>8: tri(i,[on(.5,.6),on(6.6,1.2),jaw_],MOUTH)
    cap(i,on(.4,2),jaw_,1.7,1.1,HIDE_D)
    cap(i,on(-.4,-.4),on(0,-.4),3.7,3.7,HIDE); cap(i,on(1.4,0),on(6.2,.5),2.5,1.5,HIDE); cap(i,on(-.6,-2.2),on(3.6,-1.4),1.2,.9,HIDE_L)
    tri(i,[on(-2.6,-3),on(.6,-3.4),on(-5.6,-6.4)],THORN)   # swept-back horn
    if jaw>8:
        for u in (3.4,5.8): q=on(u,1.9); tri(i,[(q[0]-.8,q[1]-.6),(q[0]+.8,q[1]-.6),(q[0],q[1]+2)],TOOTH)
    if eye: e=on(2.2,-1); e=(round(e[0]),round(e[1])); i.putpixel(e,EYE+(255,)); i.putpixel((e[0]-1,e[1]),EYE+(255,))
    else: e=on(2.2,-.8); i.putpixel((round(e[0]),round(e[1])),HIDE_D+(255,)); i.putpixel((round(e[0])-1,round(e[1])),HIDE_D+(255,))
    leg(i,at(-7.2,1.4),foot(legs[1]),True,HIDE,CLAW); leg(i,at(4.4,2.2),foot(legs[3]),False,HIDE,CLAW)
    return i
def trot(n):
    p=n/6*2*math.pi; f=lambda o,base:(base+3.6*math.cos(p+o),max(0,2.6*math.sin(p+o))); return burr(y=20.6+.5*math.cos(2*p),head=-6,legs=(f(0,-7),f(math.pi,-7),f(math.pi,6),f(0,6)),spines=.35,tail=24+6*math.sin(p))
# Gallop: gather, drive, stretch, reach, land, fold.
GALLOP=[dict(y=20.4,pitch=-8,legs=((-2,0),(-4,0),(3,2.4),(6,3.6)),tail=40),dict(y=19,pitch=6,legs=((-9,0),(-11,0),(8,4.4),(11,5)),tail=14),dict(x=22.5,y=17.6,pitch=4,legs=((-14,3),(-15,4.4),(12,5),(14,4)),tail=4,reach=.6),
 dict(x=22.5,y=18.2,pitch=-4,legs=((-13,5),(-12,6),(12,1),(13,2)),tail=10,reach=.6),dict(y=19.8,pitch=-9,legs=((-7,5),(-6,4),(6,0),(8,0)),tail=30),dict(y=20.8,pitch=-5,legs=((-2,2.4),(-4,1.6),(2,0),(4,0)),tail=44)]
SHEETS=dict(
 idle=[burr(y=20.5+d,head=-4+h,spines=.5,tail=22+k) for d,h,k in ((0,0,0),(.4,-1,4),(.8,-2,8),(.4,-1,4))],
 trot=[trot(n) for n in range(6)],
 run=[burr(**g,spines=.55,head=2,jaw=10) for g in GALLOP],
 alert=[burr(y=19.4,pitch=8,head=6,jaw=6,spines=.8,tail=50),burr(y=19,pitch=13,head=4,jaw=26,spines=1,tail=66)],
 windup=[burr(x=20.5,y=22.4,pitch=-9,head=10,jaw=8,legs=((-7,0),(-5,0),(8,0),(11,0)),spines=1,tail=60),burr(x=19.5,y=23.2,pitch=-12,head=14,jaw=14,legs=((-6,0),(-4,0),(9,0),(12,0)),spines=1.05,tail=72)],
 leap=[burr(x=22,y=17.5,pitch=20,head=-10,jaw=34,legs=((-13,1),(-14,3),(11,9),(13,10.5)),spines=.7,tail=-6,reach=.8),burr(x=22,y=18,pitch=-8,head=6,jaw=42,legs=((-13,6),(-14,8),(12,4),(14,5.5)),spines=.7,tail=12,reach=1)],
 bite=[burr(x=20.5,y=20.4,pitch=6,head=12,jaw=40,spines=.9,tail=40,legs=((-8,0),(-5,0),(6,0),(9,0))),burr(x=24,y=20.6,pitch=-4,head=-8,jaw=44,spines=.8,tail=10,reach=1.6,legs=((-12,0),(-9,0),(6,0),(9,0))),burr(x=24.5,y=20.9,pitch=-6,head=-10,jaw=2,spines=.8,tail=14,reach=1.8,legs=((-12,0),(-9,0),(6,0),(9,0)))],
 recover=[burr(y=22.6,pitch=-6,head=-10,jaw=16,spines=.15,tail=4,legs=((-10,0),(-7,0),(8,0),(11,0))),burr(y=23.1,pitch=-6,head=-14,jaw=26,spines=.1,tail=0,legs=((-10,0),(-7,0),(8,0),(11,0)))],
 hurt=[burr(x=21,y=19,pitch=22,head=30,jaw=30,spines=.2,tail=-20,eye=False,legs=((-9,1),(-6,0),(6,7),(9,8)))],
 held=[burr(y=17,pitch=6,head=-16,jaw=24,spines=.9,tail=-30,legs=((-9,3),(-5,5),(4,5),(8,3))),burr(y=17,pitch=-4,head=-8,jaw=12,spines=.9,tail=-10,legs=((-6,5),(-9,3),(8,3),(4,6)))],
 death=[burr(x=21,y=18,pitch=26,head=30,jaw=34,spines=.2,tail=-24,eye=False,legs=((-9,2),(-6,1),(6,9),(9,10))),burr(x=21,y=21,pitch=10,head=6,jaw=26,spines=.1,tail=-20,eye=False,legs=((-11,0),(-8,0),(9,1),(12,1))),
  burr(x=21.5,y=24.8,pitch=-3,head=-12,jaw=16,spines=0,tail=-10,eye=False,legs=((-13,0),(-10,0),(10,0),(13,0))),burr(x=21.5,y=26,pitch=-1,head=-16,jaw=8,spines=-.1,tail=-4,eye=False,legs=((-14,.4),(-11,0),(11,0),(14,.4)))])
if __name__=="__main__":
    out=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","assets","monsters","burr"); os.makedirs(out,exist_ok=True)
    for name,frames in SHEETS.items():
        strip=Image.new("RGBA",(W*len(frames),H))
        for n,f in enumerate(frames): strip.paste(f,(W*n,0))
        strip.save(os.path.join(out,name+".png"))
