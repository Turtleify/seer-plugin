# shapes.json -> small text: points as 16-bit numbers, triangles sorted by colour. Used by game/pack.py
import json,struct,base64
def packed():
    S=json.load(open("vfx/shapes.json")); out={}
    for k,m in S.items():
        V=m["v"]; big=max(max(abs(x) for x in p) for p in V); s=32000/big
        F=sorted(zip(m["c"],m["f"])); raw=struct.pack("<IIf",len(V),len(F),s)+b"".join(struct.pack("<3h",*[round(x*s) for x in p]) for p in V)+b"".join(struct.pack("<4H",c,*f) for c,f in F)
        out[k]=base64.b64encode(raw).decode()
    return out
