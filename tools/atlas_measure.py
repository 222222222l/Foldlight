"""Measure transparent margins of existing sprite atlases. Only writes region coordinates."""
import json
from pathlib import Path
import numpy as np
from PIL import Image
from atlas_audit import bounds
root = Path(__file__).resolve().parents[1] / "game" / "art"
layout = {"animals":(4,4), "decor":(4,4),"sites":(4,4),"flora":(4,4),"magic":(4,4),"village":(4,4),
          "cast":(4,3),"backs":(4,3),"stock":(5,5),"tools":(5,5),"trees":(3,3),"food":(4,5),
          "folk":(4,3),"wilder":(4,4),"works":(4,4),"larder":(4,4),"pasture":(4,4),"tide":(4,4)}
# Optional hand-set cell boundaries, stored as ratios of the 1254-unit artboard.
rows = {"tide":[0,361,645,934,1254],"pasture":[0,316,622,952,1254],"folk":[0,416,833,1254],"wilder":[0,310,621,924,1254],
        "works":[0,319,616,935,1254],"larder":[0,318,623,930,1254],"animals":[0,308,625,885,1254],"sites":[0,299,625,924,1254],"flora":[0,302,633,910,1254],
        "decor":[0,302,620,920,1254],"food":[0,273,516,732,978,1254],"village":[0,319,621,940,1254],
        "trees":[0,416,835,1254],"cast":[0,416,836,1254],"backs":[0,416,836,1254],
        "stock":[0,268,510,752,992,1254],"tools":[0,249,505,750,1000,1254]}
cols = {"tide":[[0,306,625,956,1254],[0,328,632,912,1254],[0,317,623,915,1254],[0,300,608,946,1254]],"pasture":[[0,317,634,928,1254],[0,301,636,935,1254],[0,303,629,934,1254],[0,314,614,938,1254]],"folk":[0,305,625,935,1254],
        "works":[[0,310,592,934,1254],[0,312,628,931,1254],[0,307,628,937,1254],[0,300,632,929,1254]],
        "wilder":[[0,307,617,940,1254],[0,305,591,949,1254],[0,305,598,936,1254],[0,307,625,928,1254]],
        "larder":[[0,311,632,940,1254],[0,314,622,903,1254],[0,312,619,931,1254],[0,348,624,943,1254]],"animals":[[0,313,621,939,1254],[0,309,625,938,1254],[0,319,628,930,1254],[0,313,607,925,1254]],
        "stock":[0,262,500,751,1001,1254],"trees":[0,412,831,1254],
        "sites":[0,296,614,943,1254],"food":[0,329,618,920,1254],"magic":[0,316,628,938,1254]}
rects = {}
for name,(nx,ny) in layout.items():
    path = root/"atlas"/(name+".png")
    with Image.open(path) as img:
        w,h = img.size
        alpha = np.asarray(img.getchannel("A"))>128
    print(name,w,h)
    for iy in range(ny):
        yvals=rows.get(name,[i*1254/ny for i in range(ny+1)])
        y0,y1=[round(v*h/1254) for v in yvals[iy:iy+2]]
        for ix in range(nx):
            xvals=cols.get(name,[i*1254/nx for i in range(nx+1)])
            if isinstance(xvals[0],list):xvals=xvals[iy]
            x0,x1=[round(v*w/1254) for v in xvals[ix:ix+2]]
            cell = alpha[y0:y1,x0:x1]
            yr = np.where(cell.sum(axis=1) > 7)[0]
            xr = np.where(cell.sum(axis=0) > 7)[0]
            x,y=xr[0]+x0,yr[0]+y0
            rects[name+str(iy*nx+ix)]=[int(x),int(y),int(xr[-1]-xr[0]+1),int(yr[-1]-yr[0]+1)]
    # Some hand-painted contours cross the nominal grid. Use the actual
    # component envelopes, grouped by their closest center, for final UVs.
    keys=[k for k in rects if k.rstrip("0123456789")==name]
    parts={k:[] for k in keys}
    for left,top,right,bottom,area in bounds(alpha):
        def score(key):
            x,y,bw,bh=rects[key]
            return (left+right-2*x-bw)**2+(top+bottom-2*y-bh)**2
        parts[min(keys,key=score)].append((left,top,right,bottom))
    for key,boxes in parts.items():
        assert boxes,key
        x=min(b[0] for b in boxes)
        y=min(b[1] for b in boxes)
        right=max(b[2] for b in boxes)
        bottom=max(b[3] for b in boxes)
        assert right-x<w/nx*1.23 and bottom-y<h/ny*1.23, key
        rects[key]=[x,y,right-x,bottom-y]
(root/"rects.json").write_text(json.dumps(rects,indent=1),encoding="utf-8")
print(len(rects), "sprites")
