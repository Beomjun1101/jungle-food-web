"""Finds animal bodies with faces that look inwards (they are lit from the wrong side). A few in "curassow" and "anole" are known."""
import json,struct,sys,glob,os,numpy as np
HERE=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
bad=[]
for f in sorted(glob.glob(HERE+'/assets/animals/*.glb')) if len(sys.argv)<2 else sys.argv[1:]:
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1',5122:'<i2',5120:'i1'}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride'); sz=np.dtype(t).itemsize*c
        if st and st!=sz: return np.stack([np.frombuffer(d,t,c,o+k*st) for k in range(a['count'])]).astype(float)
        return np.frombuffer(d,t,a['count']*c,o).reshape(-1,c).astype(float)
    w=s=0
    for p in j['meshes'][0]['primitives']:
        P=acc(p['attributes']['POSITION']);N=acc(p['attributes']['NORMAL']);I=acc(p['indices']).astype(int).reshape(-1,3)
        fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); x=(fn*N[I].sum(1)).sum(1); w+=(x<0).sum(); s+=len(x)
    if w/s>.002: bad.append((f.split('/')[-1][:-4],round(w/s,3)))
print('bodies with inward faces:',len(bad),[(a,float(x)) for a,x in bad[:60]])
