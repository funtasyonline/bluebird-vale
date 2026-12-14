"""Sculpting and GLB export for the Gion companions. Only NumPy is required.

All coordinates are in the rest pose, facing +Z. A part's points are stored
relative to its animated pivot on export. The artist palette is sRGB. Each
joint carries one indexed surface, with the finish encoded in vertex alpha.
"""
from pathlib import Path
from math import cos, sin, pi, tau
import struct
import json
import numpy as np

OUT = Path(__file__).resolve().parents[3] / "assets/cast/gion"
FUR, SATIN, METAL, GLASS, LAMP, EYE, EMBER, STONE = range(8)
MUD, ICE, BONE, ONYX, MAGMA, MIST, LEAF, ASH = range(8,16)
FLAME = 16
INK, MILK, PEARL, HONEY, GOLD = "201731", "fff1c6", "ffffef", "d77526", "ffc64a"
S = (-1,1)

def v(a):
    return np.asarray(a,dtype=float)

def unit(a):
    return a / np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1.e-12)

def rot(x=0,y=0,z=0):
    cx,sx,cy,sy,cz,sz = cos(x),sin(x),cos(y),sin(y),cos(z),sin(z)
    return (v([[cz,-sz,0],[sz,cz,0],[0,0,1]]) @ v([[cy,0,sy],[0,1,0],[-sy,0,cy]]) @
            v([[1,0,0],[0,cx,-sx],[0,sx,cx]]))

def rgb(h):
    return v(list(bytes.fromhex(h)))/255. if isinstance(h,str) else v(h)

def gradient(colors, t):
    if isinstance(colors,str): return rgb(colors)
    a=v([rgb(c) for c in colors])
    k=np.clip(t,0,1)*(len(a)-1)
    i=np.minimum(k.astype(int),len(a)-2)
    return a[i]+(a[i+1]-a[i])*(k-i)[...,None]

def spline(a,steps):
    a=v(a)
    if steps==1: return a
    b=np.concatenate([a[:1],a,a[-1:]])
    p,q,r,s=[b[i:i+len(a)-1,None,:] for i in range(4)]
    u=np.arange(steps)[None,:,None]/steps
    x=q+.5*u*((r-p)+u*((2*p-5*q+4*r-s)+u*(-p+3*q-3*r+s)))
    return np.concatenate([x.reshape((-1,a.shape[-1])),a[-1:]])

class Clay:
    def __init__(self,name):
        self.id=name
        self.joints={}
        self.ao=[]
        self.joint("Body", (0,0,0), None)

    def joint(self,name,p,parent="Body"):
        if parent is not None: assert parent in self.joints
        assert name not in self.joints
        self.joints[name]=(v(p),parent,[])
        return name

    def mesh(self,part,points,triangles,color,finish,flat=False):
        p=v(points).reshape(-1,3)
        col=np.broadcast_to(color,points.shape).reshape(-1,3).copy()
        f=np.asarray(triangles,dtype=int).reshape(-1,3)
        if flat:
            p=p[f].reshape(-1,3)
            col=col[f].reshape(-1,3)
            f=np.arange(len(p)).reshape(-1,3)
        normal=np.zeros_like(p)
        n=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
        for j in range(3): np.add.at(normal,f[:,j],n)
        self.joints[part][2].append((p,unit(normal),col,finish,f))

    def skin(self,part,rows,colors,finish,flat=False):
        m,n,_=rows.shape
        a=np.arange((m-1)*n).reshape(-1,n)
        b=np.roll(a,-1,axis=1)
        faces=np.stack([a,b,b+n,a,b+n,a+n],axis=-1)
        self.mesh(part,rows,faces,colors,finish,flat)

    def egg(self,part,center,radii,c,finish=FUR,angles=(0,0,0),n=14,m=None,shape=1.,
            bend=None,paint=None,shadow=None):
        """Ellipsoid with optional signed-power flanks and a local deformation."""
        m=m or max(6,round(n*.6))
        h=np.linspace(-pi/2+.001,pi/2-.001,m+1)[:,None]
        a=(np.arange(n)*tau/n)[None,:]
        x=np.cos(h)*np.sin(a)
        y=np.broadcast_to(np.sin(h),x.shape)
        z=np.cos(h)*np.cos(a)
        coords=np.stack([x,y,z],axis=-1)
        col=gradient(c,y*.5+.5)
        if paint: col=paint(x,y,z,col)
        if shape!=1.: coords=np.sign(coords)*np.abs(coords)**shape
        if bend: coords=bend(*[coords[:,:,i] for i in range(3)])
        mat=rot(*angles)
        r=np.broadcast_to(radii,(3,))
        pts=(coords*r)@mat.T+v(center)
        self.skin(part,pts,col,finish)
        if shadow is None: shadow=.47 if min(r)>.115 else 0
        if shadow: self.ao.append((v(center),r,mat,shadow))

    def stroke(self,part,points,c,finish=FUR,guide=(0,0,1),n=10,steps=3,flat=False,paint=None):
        """Cross sections (x,y,z,width[,depth]) along a smooth centerline.
        The short/depth axis follows guide, the width is perpendicular to it."""
        a=spline([(*p,p[3]) if len(p)==4 else p for p in points],steps)
        t=np.linspace(0,1,len(a))[:,None]
        center=a[:,:3]
        d=unit(np.gradient(center,axis=0))
        axis=np.cross(d,v(guide))
        weak=np.linalg.norm(axis,axis=-1)<.01
        if np.any(weak):
            alt=np.eye(3)[np.argmin(abs(d[weak]),axis=1)]
            axis[weak]=np.cross(d[weak],alt)
        axis=unit(axis)
        # Keep the frame continuous through turns that pass the guide.
        for i in range(1,len(axis)):
            if np.dot(axis[i-1],axis[i])<0: axis[i]*=-1
        front=unit(np.cross(axis,d))
        u=(np.arange(n)*tau/n)[None,:,None]
        dx=np.sin(u)*np.maximum(.00025,a[:,3,None,None])
        dz=np.cos(u)*np.maximum(.00025,a[:,4,None,None])
        p=center[:,None,:]+axis[:,None,:]*dx+front[:,None,:]*dz
        col=gradient(c,t)
        if paint: col=paint(t,u[:,:,0],col)
        self.skin(part,p,col,finish,flat)
        # Close the wide end of each brush stroke. A cap's duplicated rim
        # keeps its normals independent from the flanks.
        for end,sign in [(0,-1),(-1,1)]:
            if max(a[end,3:])<.006: continue
            cap=np.vstack((center[end],p[end]))
            j=np.arange(n)
            faces=np.column_stack((np.zeros(n,int),1+j,1+(j+1)%n))[:,::sign]
            shade=np.broadcast_to(col,p.shape)[end].mean(axis=0)
            self.mesh(part,cap,faces,shade,finish)

    def gem(self,part,p,r,c,finish=GLASS,angles=(0,0,0),n=6):
        u=(np.arange(n)+.5)*tau/n
        a=v([[0,-1],[.9,-.38],[1,.50],[.18,1]])
        b=a[:,0,None]
        y=np.broadcast_to(a[:,1,None],(4,n))
        pts=np.stack([np.sin(u)*b,y,np.cos(u)*b],-1)*v(r)
        self.skin(part,pts@rot(*angles).T+v(p),gradient(c,(y+1)*.5),finish,True)

    def star(self,part,at,r,c,angles=(0,0,0),k=4,ratio=.41,depth=.27,finish=LAMP):
        pts=[[0,0,r*depth],[0,0,-r*depth]]
        tri=[]
        for i in range(k*2):
            a=i*pi/k
            rr=r*(ratio if i%2 else 1.)
            pts.append([-sin(a)*rr,cos(a)*rr,0])
            j=(i+1)%(k*2)+2
            tri.extend([[0,i+2,j],[1,j,i+2]])
        self.mesh(part,v(pts)@rot(*angles).T+v(at),tri,rgb(c),finish,True)

    def eyes(self,at,space,r,iris,tilt=0,slant=0,wide=.78,gleam=True):
        """All the moving layers share the eyelid pivot."""
        g=self.joint("Eyes",at,"Head")
        for s in S:
            m=rot(-.20,s*tilt,s*slant)
            root=v(at)+[s*space,0,0]
            def dot(p,scale,color,kind=EYE,n=12):
                self.egg(g,root+m@(v(p)*r),v(scale)*r,color,kind,
                         (-.20,s*tilt,s*slant),n=n,shadow=0)
            dot((0,0,0),(wide*1.08,1.10,.46),"180e25",n=16)
            dot((0,-.04,.17),(wide*.93,.94,.39),[iris,iris,"32203e","140e2c"],n=16)
            dot((0,.13,.355),(wide*.73,.79,.25),"130d26")
            dot((-.22,.46,.586),(.247,.26,.084),"fffdf0",LAMP,9)
            if gleam: dot((.23,-.43,.521),(.11,.104,.053),"ffeec6",LAMP,7)

    def export(self):
        # One shared material slot per joint. Bake soft, local cavity shading
        # at the rest pose and leave direct light to the game camera.
        data=bytearray()
        meshes,views,accessors,nodes=[],[],[],[]
        def put(arr,kind,dtype,num,normalized=False):
            while len(data)%4: data.append(0)
            raw=np.ascontiguousarray(arr,dtype=dtype).tobytes()
            views.append(dict(buffer=0,byteOffset=len(data),byteLength=len(raw)))
            data.extend(raw)
            entry=dict(bufferView=len(views)-1,componentType=num,count=len(arr),type=kind)
            if normalized: entry["normalized"]=True
            if kind=="VEC3":
                entry.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
            accessors.append(entry)
            return len(accessors)-1
        ids={key:i for i,key in enumerate(self.joints)}
        for name,(origin,parent,pieces) in self.joints.items():
            node=dict(name=name,translation=(origin-(self.joints[parent][0] if parent else 0)).tolist())
            kids=[ids[k] for k,(_,up,_) in self.joints.items() if up==name]
            if kids: node["children"]=kids
            nodes.append(node)
            if not pieces: continue
            p,n,col,finish,faces=zip(*pieces)
            offsets=np.cumsum([0]+[len(q) for q in p[:-1]])
            tri=np.concatenate([f+o for f,o in zip(faces,offsets)]).flatten()
            tags=np.repeat(v(finish),[len(q) for q in p])
            p,n,col=map(np.concatenate,[p,n,col])
            occ=np.ones(len(p))
            for pivot,rad,mat,intensity in self.ao:
                vec=p-pivot
                h=np.linalg.norm((vec@mat)/rad,axis=1)
                facing=np.clip(.66-np.sum(n*unit(vec),axis=1),0,1)
                occ*=1-intensity*facing*np.exp(-4.8*np.abs(h-1))
            occ=np.clip(occ,.46,1)
            col*=np.where((tags==LAMP)|(tags==EYE),1,occ)[:,None]
            # Float colors retain the dark tones of the graphite and wool.
            rgba=np.column_stack((np.where(col<.04045,col/12.92,((col+.055)/1.055)**2.4),tags/16))
            assert np.all(np.isfinite(p)) and len(p)<65536
            attrs=dict(POSITION=put((p-origin).astype('f'),'VEC3','<f4',5126),
                       NORMAL=put(n,'VEC3','<f4',5126),COLOR_0=put(rgba,'VEC4','<f4',5126))
            primitive=dict(attributes=attrs,indices=put(tri,'SCALAR','<u2',5123),material=0)
            node["mesh"]=len(meshes)
            meshes.append(dict(name=name+"Paint",primitives=[primitive]))
        while len(data)%4: data.append(0)
        doc=dict(asset=dict(version="2.0",generator="FUNTASY ONLINE / Gion"),scene=0,
                 scenes=[dict(nodes=[0],name=self.id)],nodes=nodes,meshes=meshes,
                 buffers=[dict(byteLength=len(data))],accessors=accessors,bufferViews=views,
                 materials=[dict(name="Glaze",alphaMode="OPAQUE",pbrMetallicRoughness=dict(metallicFactor=0.))])
        meta=json.dumps(doc,separators=(',',':')).encode()
        meta+=b' '*(-len(meta)%4)
        blob=struct.pack('<4sIIII',b'glTF',2,len(meta)+len(data)+28,len(meta),0x4e4f534a)
        blob+=meta+struct.pack('<II',len(data),0x004e4942)+data
        OUT.mkdir(exist_ok=True,parents=True)
        (OUT/(self.id+'.glb')).write_bytes(blob)
        print(self.id, len(blob), "bytes,",len(meshes),"moving surfaces")

    def hoop(self,part,center,x_axis,y_axis,radius,c,finish=METAL,n=28):
        """Closed trim or a free ring in the plane given by two radius vectors."""
        u,vv=v(x_axis),v(y_axis)
        normal=unit(np.cross(u,vv))
        path=[(*(v(center)+cos(i*tau/n)*u+sin(i*tau/n)*vv),radius) for i in range(n+1)]
        self.stroke(part,path,c,finish,guide=normal,n=8,steps=1)
