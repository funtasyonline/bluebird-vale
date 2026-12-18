"""A wind-up pocket guard with a golden lotus counterweight."""
from steppe import *


def build():
    q=Clay("metal_rat")
    b="Body"
    # The spherical shell rests on one pair of feet like the Wood Rat.
    q.egg(b,(0,.424,.026),(.44,.19,.381),IRON,METAL,n=24)
    for i,s in enumerate(S):
        x=.299*s
        g=q.joint("Leg"+str(i),(x,.352,.053))
        q.egg(g,(x,.307,.041),(.147,.165,.137),IRON,METAL,n=16)
        q.egg(g,(x,.228,.047),(.137,.141,.125),BRASS,METAL,shape=.6,n=16)
        lens(q,g,(s*.426,.232,.042),(0,s*1.57,0),.077,CYAN)
        q.hoop(g,(x,.181,.041),(.138,0,0),(0,0,.13),.011,CYAN,LAMP,n=17)
        q.egg(g,(x,.105,.092),(.179,.107,.196),GILT,METAL,n=18,shape=.68)
        for k in [-1,0,1]:
            a=x+k*.097
            q.stroke(g,[(a,.127,.169,.049),(a,.092,.254,.061),
                        (a+.021*k,.008,.372-.031*abs(k),.003)],BRASS[::-1],METAL,guide=(0,1,0),n=9)
    # The helmet mimics the old round hamster silhouette.
    h=q.joint("Head",(0,.77,.052))
    q.egg(h,(0,.78,.052),(.671,.528,.579),BRASS,METAL,n=30,shape=.95)
    # Paint the fine panel seams onto the round shell, never behind the teeth.
    q.hoop(h,(0,.78,.052),(.674,0,0),(0,0,.58),.006,INK,SATIN)
    for i,s in enumerate(S):
        g=q.joint("Flap"+str(i),(s*.379,1.023,.028),h)
        a=(-.17,s*.34,-s*.07)
        m=rot(*a)
        p=v((s*.465,1.153,.073))
        for z,r,d,c in [(0,.231,.138,GILT),(.092,.219,.071,IRON),(.127,.175,.041,"683725")]:
            q.egg(g,p+m[:,2]*z,(r,r,d),c,METAL,a,n=20,shape=.8)
        for j in range(10):
            sub=j*pi/5
            q.egg(g,p+m@v((.132*sin(sub),.132*cos(sub),.151)),(.022,.045,.02),
                  BRASS,METAL,(a[0],a[1],-sub),n=8)
        q.egg(g,p+m[:,2]*.17,(.077,.077,.028),BRASS,METAL,a,n=12)
        q.hoop(g,p+m[:,2]*.03,m[:,0]*.23,m[:,1]*.23,.008,CYAN,LAMP,n=20)
        # Electric-blue inlays follow the crown and the cheek plates.
        seam(q,h,(0,.746,.158),(.679,.535,.587),[(s*a,b) for a,b in [
            (.53,1.447),(.52,1.084),(.69,1.016),(.75,.754),(.963,.685),(.97,.537)]],CYAN,.012,LAMP)
        seam(q,h,(0,.746,.158),(.677,.535,.585),[(s*a,b) for a,b in [
            (1.071,.44),(1.24,.31),(1.46,.302),(1.569,.379),(2.17,.389)]])
        lens(q,h,(s*.492,.655,.537),(-.04,s*.787,0),.166,"ff3554")
        q.hoop(h,(s*.497,.654,.551),(.112,0,-s*.11),(0,.16,0),.008,CYAN,LAMP,n=26)
        for angle in [.21,.52,1.24]:
            for lat in [-.29,.452,.836]:
                q.egg(h,(s*.683*sin(angle)*cos(lat),.746+.536*sin(lat),.158+.591*cos(lat)*cos(angle)),.014,IRON,METAL,n=7)
        for j in range(2):
            seam(q,h,(0,.746,.158),(.682,.538,.59),[(s*u,l+.068*j) for u,l in [(1.18,-.43),(1.43,-.36),(1.56,-.195),(1.73,-.196),(1.84,-.102),(2.016,-.101)]],CYAN,.009,LAMP)
        seam(q,h,(0,.746,.158),(.681,.535,.585),[(s*.202,l) for l in np.linspace(-.55,1.26,10)])
        for j in range(2):
            q.stroke(h,[(s*.581,.562,-.143,.017),(s*.498,.411,-.257,.021),
                        (s*.399,.342+j*.054,-.226,.019),(s*.36,.303+j*.077,-.108,.018)],IRON,METAL,n=7)
        q.stroke(h,[(0,.644,.744,.011),(s*.054,.592,.745,.011),(s*.111,.619,.74,.003)],INK,n=7)
        q.egg(h,(s*.116,.773,.707),.014,IRON,METAL,n=8)
        q.stroke(h,[(s*.096,.842,.762,.024),(s*.254,.908,.732,.066),
                    (s*.414,1.006,.566,.014)],GILT,METAL,n=10)
    watch(q,(0,.823,.689),.261,.14,.39,.23,CYAN)
    q.egg(h,(0,.665,.742),(.057,.043,.042),IRON,SATIN,n=13)
    q.star(h,(0,1.17,.535),.17,"a85920",(-.81,0,0),k=5,ratio=.49,finish=METAL)
    q.star(h,(0,1.182,.545),.143,"ffd245",(-.81,0,0),k=5,ratio=.49,finish=METAL)
    # Place the helmet's small fittings relative to the new center.
    offset=v((0,.034,-.106))
    for part in ("Head","Flap0","Flap1","Eyes"):
        pivot,parent,meshes=q.joints[part]
        if part!="Head": q.joints[part]=(pivot+offset,parent,meshes)
        for points,*_ in (meshes[2:] if part=="Head" else meshes):
            points+=offset
    g=q.joint("Crest",(0,.625,-.437))
    points=[(0,.62,-.437, .041),(0,.711,-.84,.042),(0,.988,-1.005,.039),
            (0,1.208,-1.054,.032)]
    q.stroke(g,points,BRASS,METAL,guide=(1,0,0),n=10)
    for j in range(4):
        q.hoop(g,(0,.857+.102*j,-.974-.027*j),(.04,0,0),(0,.009,.04),.005,IRON,n=12)
    for j in range(7):
        a=tau*j/7
        shard(q,g,(0,1.18,-1.054),(.259*sin(a),1.436,-1.054+.259*cos(a)),.115,BRASS,METAL)
    q.gem(g,(0,1.358,-1.054),(.149,.208,.149),GILT,METAL)
    return q
