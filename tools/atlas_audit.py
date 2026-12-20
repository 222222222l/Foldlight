"""Read-only connected alpha measurements for the cutout atlas import manifest.
The artist sheets are never written or resampled. Only numeric region data is reported.
"""
import numpy as np
from PIL import Image

def components(mask):
    # Join adjacent row runs using a disjoint set. Boxes use exclusive x1 and y1.
    heights,widths=mask.shape
    heads=[]
    rects=[]
    prev=[]
    def find(i):
        root=i
        while root!=heads[root]:
            root=heads[root]
        while i!=root:
            i,heads[i]=heads[i],root
        return root
    for yi, line in enumerate(mask):
        spans=np.flatnonzero(np.diff(np.concatenate(([False],line,[False])))).tolist()
        curr=[]
        j=0
        for x,x1 in zip(spans[::2],spans[1::2]):
            while j<len(prev) and prev[j][1]<x:
                j+=1
            i=j
            group=len(heads)
            heads.append(group)
            rects.append([x,yi,x1,yi+1,x1-x])
            while i<len(prev) and prev[i][0]<=x1:
                group_id=find(prev[i][2])
                if group_id!=group:
                    r=rects[group_id]
                    other=rects[group]
                    r[0]=min(r[0],other[0])
                    r[1]=min(r[1],other[1])
                    r[2]=max(r[2],other[2])
                    r[3]=max(r[3],other[3])
                    r[4]+=other[4]
                    heads[group]=group_id
                    group=group_id
                i+=1
            curr.append((x,x1,group))
        prev=curr
    return sorted([r for i,r in enumerate(rects) if heads[i]==i and r[4]>45],key=lambda a:a[-1],reverse=True)

def bounds(mask):
    """Measure a cutout's extent and discard disconnected pixel noise."""
    return [box for box in components(mask) if box[-1]>=90]

if __name__=='__main__':
    from pathlib import Path
    import json
    home=Path(__file__).resolve().parents[1]/'game'/'art'
    coords=json.loads((home/'rects.json').read_text(encoding='utf-8'))
    for sheet in (home/'atlas').glob('*.png'):
        name=sheet.stem
        ids=[k for k in coords if k.rstrip('0123456789')==name]
        if not ids:continue
        a=np.asarray(Image.open(sheet).getchannel('A'))>128
        cc=bounds(a)
        group={k:[] for k in ids}
        for x0,y0,x1,y1,size in cc:
            def penalty(k):
                x,y,w,h=coords[k]
                return ((x0+x1-2*x-w)**2+(y0+y1-2*y-h)**2)**.5
            k=min(ids,key=penalty)
            group[k].append([x0,y0,x1,y1,size])
        print(name,len(ids),'targets',len(cc),'components')
        for k, boxes in group.items():
            if not boxes:
                print('  EMPTY',k)
                continue
            x0,y0,x1,y1,size=boxes[0]
            x,y,w,h=coords[k]
            errs=[x0-x,y0-y,x+w-x1,y+h-y1]
            if max(map(abs,errs))>8 or len(boxes)>1:
                print(' ',k,[x,y,x+w,y+h],boxes[:4],'delta',errs)
