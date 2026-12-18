"""A tiger swallowtail cut from layers of ochre and amber."""
from steppe import *


def build():
    q=Clay("earth_butterfly")
    b="Body"
    ochre=["381720","69332e","a24f2d","c8863e"]
    q.egg(b,(0,.805,-.091),(.263,.241,.52),SHALE,ASH,n=18)
    g=q.joint("Crest",(0,.801,-.366))
    q.stroke(g,[(0,.816,-.193,.173),(0,.789,-.517,.171),
                (0,.769,-.804,.096),(0,.844,-.937,.005)],ochre,MUD,guide=(1,0,0),n=13)
    for s in S:
        for j in range(3):
            z=.093-.155*j
            q.stroke(b,[(s*.091,.735,z,.031),(s*.192,.589,z+.061,.034),
                        (s*.115,.487,z+.151,.004)],SHALE,ASH,n=8)
    h=q.joint("Head",(0,.894,.256))
    q.egg(h,(0,.909,.302),(.364,.328,.342),FELDSPAR,ASH,n=20)
    watch(q,(0,.92,.588),.178,.098,.457,.468,"ffd640")
    for i,s in enumerate(S):
        q.stroke(h,[(s*.038,.95,.639,.024),(s*.194,1.013,.577,.065),(s*.319,1.046,.467,.029)],SHALE,ASH,n=7,flat=True)
        q.gem(h,(s*.276,.819,.495),(.113,.077,.088),ochre,ASH)
        q.stroke(h,[(s*.089,1.148,.364,.024),(s*.143,1.29,.338,.041),
                    (s*.231,1.339,.309,.018)],SHALE,ASH,n=8)
        q.gem(h,(s*.231,1.339,.313),(.043,.064,.046),ochre,GLASS)
        # Broad forewings and smaller, notched hindwings share a thorax pivot.
        f=q.joint("Flap"+str(i),(s*.144,.897,-.064))
        def blade(start,tip,r,shade,material,depth=.05):
            a,c=v(start),v(tip)
            def pt(t,w):
                return (*(a+t*(c-a)),r*w,depth*w)
            q.stroke(f,[pt(0,.18),pt(.41,.76),pt(.711,1),pt(.921,.58),pt(1,.013)],shade,
                     material,guide=(0,1,0),n=8,steps=1,flat=True)
        for j,(x,y,z,w) in enumerate([(1.024,1.583,.397,.321),(.902,1.191,-.748,.319)]):
            root=v((s*.115,.866,-.03-j*.168))
            tip=v((s*x,y,z))
            blade(root,tip,w,SHALE,ASH,.079)
            for side in S:
                end=tip+[0,.064*side,0]
                for k in [-1,0,1]:
                    offset=v((s*-.036*k,.024*side,.172*k))
                    blade(root+[0,.049*side,0],.84*end+.16*root+offset,w*.333,ochre,ASH,.031)
            for u in (.34,.57,.805):
                rib=root*(1.-u)+tip*u
                blade(rib+[0,.073,-w*.58],rib+[-s*.072,.076,w*.58],.014,"4a231e",STONE,.012)
        blade((s*.45,.987,-.398),(s*.762,1.19,-.916),.082,SHALE,METAL)
    return q
