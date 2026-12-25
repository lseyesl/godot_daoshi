"""Compare V07 and V08 neutral GLB vertices and unaffected accessory/garment streams."""
import json, struct, sys
from pathlib import Path
import numpy as np

def read(path):
    with path.open('rb') as f:
        f.seek(12)
        length, kind = struct.unpack('<II',f.read(8))
        assert kind == 0x4e4f534a
        data = json.loads(f.read(length))
        f.read(8)
        binary = f.read()
    def stream(i):
        a = data["accessors"][i]
        v = data["bufferViews"][a["bufferView"]]
        assert "byteStride" not in v and "sparse" not in a
        size = {"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4}[a["type"]]
        dtype = {5121:"u1",5123:"<u2",5125:"<u4",5126:"<f4"}[a["componentType"]]
        start = v.get("byteOffset",0)+a.get("byteOffset",0)
        return np.frombuffer(binary,dtype,a["count"]*size,start).reshape(-1,size)
    points = []
    keep = {}
    for m in data["meshes"]:
        for i,prim in enumerate(m["primitives"]):
            arrays = {k:stream(n) for k,n in prim["attributes"].items()}
            points.append(arrays["POSITION"])
            if m["name"].split(".")[0] not in ("Whisker","Beard","Chin tuft","Body"):
                arrays["indices"] = stream(prim["indices"])
                for k,arr in arrays.items():
                    keep[m["name"],i,k] = arr
    return np.unique(np.concatenate(points),axis=0),keep

if __name__=="__main__":
    root = Path(sys.argv[1])
    files = sorted((root/"v08/models").glob("*.glb"))
    assert len(files)==11
    for path in files:
        a,x = read(root/"v07/models"/path.name)
        b,y = read(path)
        assert np.array_equal(a,b), (path,a.shape,b.shape)
        assert x.keys()==y.keys()
        for k in x:
            assert np.array_equal(x[k],y[k]),(path,k)
        print(path.name,len(a),"neutral positions and",len(x),"unchanged streams OK")
