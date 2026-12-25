"""Measure front and rear silhouette agreement at fixed joint scale and ground level."""
import json
import os
from pathlib import Path

import numpy as np
from PIL import Image
from profiles import P

base = Path(os.environ["RECAST_DIR"])
scores = {}
for line in (base/"parts.txt").read_text().splitlines():
    key,sheet,*_ = line.split()
    if not (base/"after"/(key+".png")).exists():
        continue
    p=P[key]
    ref=np.asarray(Image.open(base/"refs"/(sheet+".png")))[:,:,3] > 127
    current={}
    for version in ("before","after"):
        image=np.asarray(Image.open(base/version/(key+".png")))[:,:,3]>127
        for index,center in enumerate((266 if key=="trader" else p.front,{"trader":747,"embroiderer":754}.get(key,p.back))):
            mid=270+540*index
            for part,y0,y1,rad in [("whole",0,1024,245),("head",0,p.neck,92),
                                  ("coat",p.neck,560,245),("legs",560,1024,215)]:
                a=ref[y0:y1,center-rad:center+rad]
                b=image[y0:y1,mid-rad:mid+rad]
                value=np.count_nonzero(a&b)/np.count_nonzero(a|b)
                current.setdefault(("back-" if index else "front-")+part,{})[version]=round(value,5)
    scores[key]=current
    print(key, *["%.2f"%((v["after"]-v["before"])*100) for v in current.values()])
if len(scores)==len(P):
    (base/"models"/"silhouette.json").write_text(json.dumps(scores,indent=2))
    print("mean",*[round(np.mean([row[k][v] for row in scores.values() for k in ("front-whole","back-whole")]),5) for v in ("before","after")])
