"""Draws a mossy stone wall that tiles, for behind the core test room. Placeholder art."""
import os,random
from PIL import Image
random.seed(7); W,H=192,128; im=Image.new("RGB",(W,H),(15,24,25)); px=im.load()
def put(x,y,c): px[x%W,y%H]=c
y=0
for row in range(8):
    x=row%2*13; end=x+W
    while x<end:
        w=min(random.choice((20,24,28,34)),end-x)
        if end-x-w<12: w=end-x
        base=random.randint(-4,5); moss=random.random()<.3
        for j in range(15):
            for i in range(w-1):
                if (i in(0,w-2)) and (j in(0,14)): continue
                n=random.choice((0,0,0,0,2,-2)); c=(30+base+n,45+base+n,46+base+n)
                if j==0 or i==0: c=(44+base,64+base,62+base)
                elif j==14 or i==w-2: c=(22+base,34+base,36+base)
                if moss and j<3+random.random()*4: c=(38+n,68+base+n,48+n)
                put(x+i,y+j,c)
        if random.random()<.3:   # a crack
            cx,cy=x+random.randint(4,w-4),y+2
            for k in range(random.randint(5,11)): put(cx,cy+k,(17,27,28)); cx+=random.choice((-1,0,1))
        x+=w
    y+=16
out=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","assets","backdrops"); os.makedirs(out,exist_ok=True); im.save(os.path.join(out,"stone.png"))
