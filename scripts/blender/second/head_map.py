"""Transfer GNM OpenXR channels to the native V4 body by matching oriented quads."""
from pathlib import Path
import sys
import numpy as np
from scipy.spatial import cKDTree

def correspondence(body, head):
    v = body["template_vertex_positions"]
    q = head["vertices"]
    def pupils(x, names, groups):
        return x[groups[list(names).index("pupils")] > .5].mean(0, dtype="d")
    offset = pupils(v,body["vertex_group_names"],body["vertex_groups"]) - pupils(q,head["group_names"],head["groups"])
    dist, ids = cKDTree(v).query(q+offset)
    ids[dist > 1e-5] = -1
    edges = {}
    for face in body["quads"].tolist():
        for i in range(4):
            x,y,z,w = face[i:]+face[:i]
            edges[x,y] = (z,w)
    while True:
        n = (ids < 0).sum()
        for face in head["quads"].tolist():
            if min(ids[face]) >= 0:
                continue
            for i in range(4):
                x,y,z,w = face[i:]+face[:i]
                pair = edges.get((ids[x],ids[y]))
                if pair:
                    assert ids[z] in (-1,pair[0]) and ids[w] in (-1,pair[1])
                    ids[[z,w]] = pair
                    break
        if (ids < 0).sum() == n:
            break
    print("missing",n,"unique",len(set(ids)))
    assert n == 0 and len(set(ids)) == len(ids)
    assert set(ids) == set(np.flatnonzero(body["vertex_groups"][list(body["vertex_group_names"]).index("head")]))
    return ids

if __name__ == "__main__":
    root = Path(sys.argv[1])
    body = np.load(root/"v4_0/gnm_body.npz")
    keys = np.load(root/"v08/keys.npz")
    np.save(root/"v08/index.npy",correspondence(body,keys))
