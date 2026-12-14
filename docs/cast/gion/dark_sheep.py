"""Dark Sheep. The horns cradle midnight fleece and a dreaming moon."""
from clay import *

def build():
    q=Clay("dark_sheep")
    b="Body"
    fluff=["291953","48318c","7855bf","9b84ec"]
    deep=["1e1137","35256b","5640a3"]
    skin=["211437","30204b","4f3267"]
    tip=["402664","ca72c0","fcc3e6"]
    for i in range(4):
        x=.291*(-1 if i%2==0 else 1)
        z=-.338 if i<2 else .316
        g=q.joint("Leg"+str(i),(x,.484,z))
        q.stroke(g,[(x,.562,z,.163),(x,.318,z,.116),(x,.144,z+.034,.087)],skin)
        q.egg(g,(x,.109,z+.046),(.124,.109,.142),["1f143d","392254","68406b"],SATIN,shape=.76,n=12)
        q.egg(g,(x,.188,z+.03),(.107,.042,.107),[HONEY,GOLD,MILK],METAL,n=12)
    q.egg(b,(0,.79,-.081),(.628,.582,.694),deep,n=18)
    # Interleaved masses of fleece, lifted into a long curl down the spine.
    for i in range(9):
        a=(i+.5)*tau/9
        x,z=.47*cos(a),.533*sin(a)-.123
        q.egg(b,(x,.68+.055*sin(3*a),z),(.289,.312,.301),deep if i%3 else fluff,n=14)
    for i in range(7):
        a=i*tau/7
        q.egg(b,(.39*cos(a),1.027+.059*cos(2*a),.424*sin(a)-.154),(.351,.346,.37),fluff,n=16)
    q.stroke(b,[(0,1.151,.151,.255),(0,1.245,-.191,.321),(0,1.353,-.534,.221),(.037,1.468,-.684,.108),(.092,1.568,-.61,.003)],fluff,guide=(1,0,0),n=14)
    for s in S:
        q.star(b,(s*.724,.989,-.02),.114,"ffdf91",(0,s*1.34,s*.23))
        q.star(b,(s*.635,1.104,-.336),.057,MILK,(0,s*1.88,0))
        q.star(b,(s*.573,.897,-.574),.079,"ffc17e",(0,s*2.25,.3))
        q.egg(b,(s*.737,.834,-.16),.026,"fff3c1",LAMP,n=7)
    g=q.joint("Tail",(0,.77,-.787))
    q.stroke(g,[(0,.757,-.652,.117),(.047,.739,-.911,.146),(.088,.87,-1.039,.13),(.142,1.063,-1.062,.003)],fluff,guide=(1,0,0))
    q.star(g,(.14,1.023,-1.094),.117,GOLD,(0,0,.36),k=5,depth=.6)
    h=q.joint("Head",(0,.928,.55))
    q.egg(h,(0,.934,.555),(.493,.469,.415),skin,n=22)
    q.egg(h,(0,.789,.745),(.326,.258,.276),["201331","372150","453257"],n=18)
    for i,s in enumerate(S):
        ear=q.joint("Flap"+str(i),(.424*s,.887,.66),h)
        q.stroke(ear,[(s*.349,.933,.668,.108,.083),(s*.593,.811,.699,.12,.09),(s*.824,.716,.665,.087,.056),(s*.943,.738,.643,.002,.002)],["382257","39235c","784791","b95aa3"],n=12)
        q.stroke(ear,[(s*.413,.914,.738,.002,.002),(s*.607,.827,.774,.062,.03),(s*.86,.736,.705,.001,.001)],tip,n=9)
        # One uninterrupted spiral. Gold tips and lilac bands follow the curl.
        spiral=[]
        for j in range(24):
            a=pi*.77-j*.296
            r=.334-.0108*j
            spiral.append((s*(.531+r*cos(a)),1.218+r*sin(a),.577+.009*j,.129-.0043*j if j!=23 else .003))
        def bands(t,u,c):
            return np.where(((abs(t-.315)<.021)|(abs(t-.435)<.02))[...,None],rgb("d38aee"),c)
        q.stroke(h,spiral,["563992","291955","352162","6642a5","e082c7","ffd182"],SATIN,steps=2,n=12,paint=bands)
        q.star(h,(s*.319,.847,.887),.043,"f399b2",(-.24,s*.69,.18))
        q.egg(h,(s*.27,.818,.938),(.022,.019,.014),"fdaf9d",LAMP,n=7)
    # One bright, half-lidded pair of eyes below the storm fringe.
    q.eyes((0,.966,.949),.211,.109,"ffb238",.39,-.095,.92)
    for s in S:
        q.stroke(h,[(s*.101,1.009,.982,.005),(s*.223,1.063,.967,.03),(s*.365,1.062,.901,.004)],"180f34",n=8)
        q.stroke(h,[(0,.791,1.019,.012),(s*.045,.752,1.027,.013),(s*.085,.781,1.009,.003)],"e49abc",n=7)
    q.egg(h,(0,.827,1.027),(.065,.038,.035),"dc8ea9",SATIN,n=10)
    for i in range(3):
        q.egg(h,((i-1)*.238,1.276-.071*abs(i-1),.863 if i==1 else .782),(.206,.194,.169),fluff,n=16)
    q.stroke(h,[(-.26,1.354,.762,.129),(-.04,1.383,.81,.16),(.132,1.312,.944,.115),(.094,1.207,1.053,.057),(-.018,1.219,1.078,.003)],["6143b3","b498f6","8e6ade","6143a4"],n=13)
    g=q.joint("Crest",(0,1.68,.535),h)
    # Crescent in a near-vertical plane. Missing arc is on the right.
    arc=[]
    for i in range(15):
        a=.84+i*.348
        arc.append((.197*cos(a),1.696+.17*sin(a),.602,
                    .001+.065*sin(pi*i/14)**1.25,.001+.054*sin(pi*i/14)))
    q.stroke(g,arc,["fff38e","ffca48","ffac34","fff2a5"],LAMP,n=11,steps=2)
    q.star(g,(.151,1.706,.65),.086,"fff7bb",(-.3,0,.22))
    q.star(g,(-.303,1.735,.657),.044,"ffcdfa",(-.26,0,0))
    return q
