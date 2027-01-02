"""Draws the Stoker, a boiler droid on one fat wheel, into assets/monsters/stoker. Placeholder art.
Frames are 48x40, facing right, with the wheel on row 39. Each sheet has 9 rows, one for each angle of its spout:
60 degrees up in the first, 60 down in the last. Run: python3 tools/stoker.py (needs Pillow)."""
import math,os
from PIL import Image,ImageDraw
W,H,S=48,40,8
IRON,IRON_L,IRON_D,LINE=(84,96,108),(132,148,156),(54,62,74),(32,36,46)
COPPER,COPPER_L=(178,104,62),(228,156,98)
TYRE,TYRE_L=(58,62,74),(88,94,106)
HEAT=[(62,38,38),(196,84,44),(255,160,62),(255,232,150)]   # dark, warm, hot, white hot
ANGLES=[-60+15*n for n in range(9)]
# Where the spout swivels, from the middle of the bottom of the frame, and how long it is. stoker.gd uses these too.
PIVOT,LENGTH=(5,-19),13
def paint(img,draw,c):
    m=Image.new("L",(W*S,H*S)); draw(ImageDraw.Draw(m)); m=m.resize((W,H),Image.BOX).point(lambda v:255 if v>=120 else 0); img.paste(c+(255,),(0,0),m)
def disc(i,x,y,r,c): paint(i,lambda q:q.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=255),c)
def poly(i,p,c): paint(i,lambda q:q.polygon([(x*S,y*S) for x,y in p],fill=255),c)
def bar(i,a,b,r,c):
    d=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; n=(-(b[1]-a[1])/d*r,(b[0]-a[0])/d*r); poly(i,[(a[0]+n[0],a[1]+n[1]),(b[0]+n[0],b[1]+n[1]),(b[0]-n[0],b[1]-n[1]),(a[0]-n[0],a[1]-n[1])],c)
def stoker(angle=0,x=0,y=0,lean=0,heat=1,turn=0,lid=0,recoil=0,squash=0,wheel=True,sag=0,vents=False,drop=0):
    """x, y: how far the boiler is moved. lean: degrees forward. heat: glow of the slot. turn: of the wheel. lid: how far the cap has lifted.
    recoil: how far the spout is pushed back in. squash: how much shorter and fatter it is. sag: extra droop of the spout. vents: side flaps open."""
    i=Image.new("RGBA",(W,H)); cx,base=24,40; t=math.radians(lean); c,s=math.cos(t),math.sin(t); ox,oy=cx+x,base-10+y+drop
    at=lambda u,v:(ox+u*c-v*s,oy+u*s+v*c)   # from the axle: across, and down
    hw=8+squash*1.2; top=-17+squash*2.6
    if wheel:
        wx,wy=cx,base-6.5; disc(i,wx,wy,6.5,TYRE); disc(i,wx,wy,4.4,TYRE_L); disc(i,wx,wy,3.2,IRON_D)
        for k in range(6):
            a=turn+k*math.pi/3; bar(i,(wx+math.cos(a)*5,wy+math.sin(a)*5),(wx+math.cos(a)*6.9,wy+math.sin(a)*6.9),.8,TYRE)
        for k in range(3): a=turn+k*2*math.pi/3; bar(i,(wx,wy),(wx+math.cos(a)*3.4,wy+math.sin(a)*3.4),.6,IRON_L)
        disc(i,wx,wy,1.2,COPPER)
        bar(i,(wx,wy),at(-4,-4),1.5,IRON_D)
    # Chimney at the back, with a cap that lifts.
    poly(i,[at(-7.4,top+3),at(-3.6,top+2),at(-4,top-5),at(-7,top-5)],IRON_D); poly(i,[at(-7.9,top-4.4),at(-3.1,top-4.4),at(-3.1,top-6),at(-7.9,top-6)],COPPER)
    if lid: poly(i,[at(-8,top-6.6-lid),at(-3,top-7.6-lid),at(-3,top-8.8-lid),at(-8,top-7.8-lid)],COPPER_L)
    # Boiler: a barrel with a domed top, copper bands and a slot of light.
    poly(i,[at(-hw,top+5),at(-hw-.6,-5),at(-hw+2,0),at(hw-2,0),at(hw+.6,-5),at(hw,top+5)],IRON)
    d=at(0,top+5); paint(i,lambda q:q.polygon([tuple(v*S for v in at(hw*math.cos(a/16*math.pi),top+5-5.2*math.sin(a/16*math.pi))) for a in range(17)],fill=255),IRON)
    poly(i,[at(-hw+1,top+5),at(-hw+.6,-5),at(-hw+3,-5),at(-hw+3.4,top+3)],IRON_L); poly(i,[at(hw-2.4,top+5),at(hw-2,-4),at(hw+.4,-5),at(hw,top+5)],IRON_D)
    for v in (top+5.4,-4.4): poly(i,[at(-hw-.4,v),at(hw+.4,v),at(hw+.4,v+1.3),at(-hw-.4,v+1.3)],COPPER)
    a,b=at(-1.5,top+8.2),at(hw-.4,top+8.2); poly(i,[at(-2.4,top+7),at(hw,top+7),at(hw,top+10.6),at(-2.4,top+10.6)],LINE); poly(i,[at(-1.4,top+7.8),at(hw-.6,top+7.8),at(hw-.6,top+9.9),at(-1.4,top+9.9)],HEAT[heat])
    if heat>1:
        for u in (.5,3,5.4): poly(i,[at(u,top+7.2),at(u+.9,top+7.2),at(u+.9,top+10.4),at(u,top+10.4)],LINE)
    if vents:
        for u in (-hw-1,hw+1): poly(i,[at(u-1.4,-3),at(u+1.4,-3),at(u+2.2*(1 if u>0 else -1),-.5),at(u,0)],COPPER_L)
    # Spout: a copper elbow with a wide mouth.
    g=math.radians(angle+sag+lean); p=at(PIVOT[0],PIVOT[1]+10+squash*2); p=(p[0],p[1]); l=LENGTH-recoil; e=(p[0]+math.cos(g)*l,p[1]+math.sin(g)*l); m=(p[0]+math.cos(g)*(l-3.4),p[1]+math.sin(g)*(l-3.4))
    bar(i,p,m,1.9,COPPER); bar(i,(p[0]-math.sin(g)*-.9,p[1]-math.cos(g)*.9),(m[0]-math.sin(g)*-.9,m[1]-math.cos(g)*.9),.6,COPPER_L); bar(i,m,e,2.9,IRON_D); disc(i,*p,2.9,IRON_D); disc(i,*p,1.5,COPPER_L)
    if heat>1: bar(i,(e[0]-math.cos(g)*1.1,e[1]-math.sin(g)*1.1),e,1.9,HEAT[heat])
    return i
q=math.pi/12
SHEETS=dict(
 roll=[dict(turn=n*q*1.0,y=(0,.5,0,.5)[n],lean=2) for n in range(4)],
 alert=[dict(y=-2.4,lid=2,heat=2,lean=-6),dict(y=-.6,lid=1,heat=2,lean=3)],
 aim=[dict(heat=2,lean=3,y=.4),dict(heat=3,lean=2,y=.4,lid=.8)],
 fire=[dict(heat=3,lean=-9,x=-1.6,recoil=5,lid=2.4),dict(heat=2,lean=-3,x=-.6,recoil=2,lid=1)],
 swell=[dict(heat=2,squash=.8,lid=.6,y=.6),dict(heat=3,squash=1.5,y=1,lid=1.4)],
 steam=[dict(heat=3,y=-2,squash=-.6,lid=4,vents=True),dict(heat=2,y=-1,squash=-.3,lid=3,vents=True)],
 cool=[dict(heat=0,y=1.4,lean=7,sag=26,lid=1.6,vents=True),dict(heat=0,y=2,lean=8,sag=30,lid=1,vents=True)],
 hurt=[dict(heat=1,lean=-15,x=-2,y=-.4,lid=2.6,sag=-14)],
 strain=[dict(heat=2,lean=-7,y=1.2,squash=.6,sag=10),dict(heat=3,lean=-10,y=1,squash=.5,sag=14,turn=.1)],
 held=[dict(heat=2,lean=12,y=-4,sag=24,drop=0,turn=.2),dict(heat=1,lean=-8,y=-4,sag=-10,turn=.7)],
 death=[dict(heat=3,lean=-20,x=-2,y=-1,lid=5,sag=-20),dict(heat=3,lean=16,y=1,lid=4,sag=34,vents=True),dict(heat=1,lean=32,x=1,y=5,sag=30,wheel=False,vents=True),dict(heat=0,lean=46,x=1,y=7,sag=20,wheel=False)])
if __name__=="__main__":
    out=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","assets","monsters","stoker"); os.makedirs(out,exist_ok=True)
    for name,poses in SHEETS.items():
        sheet=Image.new("RGBA",(W*len(poses),H*len(ANGLES)))
        for r,a in enumerate(ANGLES):
            for n,p in enumerate(poses): sheet.paste(stoker(a,**p),(W*n,H*r))
        sheet.save(os.path.join(out,name+".png"))
