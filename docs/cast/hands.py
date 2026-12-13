"""Blend the palm, fingers and thumb into a continuous surface in each pose."""
import numpy as np

def _hand_surface(field,step):
    # Surface nets put a single smooth point in every crossed grid cell.
    corners=np.stack([field[x:x+field.shape[0]-1,y:y+field.shape[1]-1,z:z+field.shape[2]-1]
                      for x in (0,1) for y in (0,1) for z in (0,1)],axis=-1)
    cells=np.argwhere((corners.min(-1)<0) & (corners.max(-1)>=0))
    xyz=np.zeros((len(cells),3))
    count=np.zeros((len(cells),1))
    indices=np.full(field.shape,-1,dtype=int)
    indices[tuple(cells.T)]=np.arange(len(cells))
    d=corners[tuple(cells.T)]
    faces=[]
    axes=np.eye(3,dtype=int)
    for axis,delta in enumerate(axes):
        bit=4>>axis
        for c in range(8):
            if c & bit: continue
            near,far=d[:,c],d[:,c|bit]
            cross=(near<0)!=(far<0)
            start=np.array([c>>2,(c>>1)&1,c&1])
            t=near[cross]/(near[cross]-far[cross])
            xyz[cross]+=start+t[:,None]*delta
            count[cross]+=1
            if c==0:
                a,b=axes[(axis+1)%3],axes[(axis+2)%3]
                quad=np.stack([indices[tuple((cells[cross]-o).T)] for o in [0,a,a+b,b]],axis=1)
                inv=near[cross]>0
                quad[inv]=quad[inv,::-1]
                assert quad.min()>=0
                faces.extend(quad.tolist())
    return (cells+xyz/count-(np.array(field.shape)-1)/2)*step,faces

def _palm(holding, sculpt=None):
    step=.009
    grid=np.arange(-20,21,dtype=np.float32)*step
    x,y,z=np.ix_(grid,grid,grid)
    # Positive x is the back of the right glove. The fingers fold toward -x.
    field=np.full((41,41,41),1.,dtype=np.float32)
    def join(distance,k):
        h=np.maximum(k-np.abs(field-distance),0.)
        field[:]=np.minimum(field,distance)-h*h/(4*k)
    def pad(center,radii):
        a,b,c=center
        i,j,l=radii
        join((np.sqrt(((x-a)/i)**2+((y-b)/j)**2+((z-c)/l)**2)-1.)*min(radii),.031)
    def digit(points,blend):
        finger=np.ones_like(field)
        for (a,b,c,r),(u,v,w,q) in zip(points,points[1:]):
            dx,dy,dz=u-a,v-b,w-c
            t=np.clip(((x-a)*dx+(y-b)*dy+(z-c)*dz)/(dx*dx+dy*dy+dz*dz),0.,1.)
            dist=np.sqrt((x-a-t*dx)**2+(y-b-t*dy)**2+(z-c-t*dz)**2)-r-t*(q-r)
            h=np.maximum(.009-np.abs(finger-dist),0.)
            finger=np.minimum(finger,dist)-h*h/.036
        join(finger,blend)
    if sculpt is not None:
        sculpt(pad,digit)
    elif holding:
        # Model in the handle's coordinates. The heel sits against the cuff,
        # the knuckles turn over the shaft, then the thumb locks the index.
        pad((.006,.013,-.074),(.092,.094,.055))
        pad((-.029,.022,-.099),(.071,.066,.054))
        pad((-.051,.012,-.108),(.061,.063,.051))
        pad((.067,-.002,-.029),(.046,.1,.083))
        for i,(h,r) in enumerate([(.068,.028),(.022,.029),(-.024,.027),(-.066,.024)]):
            inset=.01 if i==3 else 0.
            r-=.0022
            digit([(.075-inset,h,-.026,r+.01),(.08-inset,h,.021,r+.006),
                   (.052,h-.004,.057,r+.003),(.014,h-.004,.074,r),
                   (-.027,h,.069,r-.001),(-.052,h+.002,.045,r-.004)],.003)
        digit([(-.051,.028,-.066,.045),(-.078,.066,-.036,.044),
               (-.092,.078,.006,.037),(-.093,.071,.041,.032)],.014)
        # Leave an actual channel through the palm for the staff or hilt.
        field=np.maximum(field,.0425-np.sqrt(x*x+z*z))
    else:
        pad((0,.074,-.01),(.077,.067,.079))
        pad((.017,.015,0),(.061,.081,.102))
        pad((-.023,.015,.037),(.059,.069,.063))
        for i,(depth,length,r) in enumerate([(.067,.093,.028),(.022,.111,.029),
                                             (-.024,.105,.026),(-.066,.083,.023)]):
            r-=.003
            digit([(.036,.015,depth,r+.01),(.056,-.042,depth,r+.003),
                   (.032,-length*.85,depth,r+.003),(.006,-length,depth,r),
                   (-.029,-length+.009,depth,r-.001),(-.044,-length+.036,depth,r-.004)],.003)
        digit([(-.031,.045,.056,.04),(-.06,.012,.08,.036),
               (-.064,-.02,.089,.033),(-.045,-.049,.083,.028)],.009)
    return _hand_surface(field,step)

def glove(hand,s,label):
    for holding in [False,True]:
        verts,faces=_palm(holding)
        if s<0:
            verts[:,0]*=-1
            faces=[face[::-1] for face in faces]
        part=joint(hand,('Grip' if holding else 'Rest')+label)
        if holding:
            part.location=xyz((.007*s,0,.052))
            part.rotation_euler=Euler((.963,.59,.045)) if s>0 else Euler((1.38,-.29,-.26))
        color='SkinGrip' if holding else 'Skin'
        poly(part,color,verts,faces)
        if holding:
            # Model the overlapping thumb separately where it meets the fingers.
            sweep(part,color,[(s*-.084,.076,.008,.023),(s*-.094,.074,.036,.034),
                              (s*-.09,.058,.063,.035),(s*-.075,.041,.081,.032),
                              (s*-.062,.035,.09,.025),(s*-.054,.03,.094,.017),
                              (s*-.049,.027,.097,0)],n=14,steps=3,axis=(1,1,0))
