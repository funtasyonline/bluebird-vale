"""Cloud-like fleece, polished sun mask and two segmented silver crooks."""
from twilight import *


def build():
    q=Clay("light_sheep")
    wool=["8f8093","d5c9d1","f8f0dd","fffcf7"]
    silver=["57566b","adb1bb","d6dfed","fffdfa"]
    for i in range(4):
        x=S[i%2]*.307
        z=.281 if i>=2 else -.348
        g=q.joint("Leg"+str(i),(x,.452,z))
        q.stroke(g,[(x,.49,z,.112),(x,.267,z,.081),(x,.108,z+.031,.077)],GILT,METAL,n=12)
        q.hoop(g,(x,.198,z+.028),(.088,0,0),(0,0,.087),.019,IVORY,SATIN,n=14)
        for s in S:
            q.egg(g,(x+s*.049,.1,z+.048),(.061,.098,.137),silver,METAL,(0,.105*s,0),n=12,shape=.75)
    q.egg("Body",(0,.806,-.092),(.703,.615,.794),wool,FUR,n=25)
    for j in range(12):
        a=tau*j/12
        q.egg("Body",(.461*cos(a),.735+.05*cos(a*3),-.116+.591*sin(a)),(.301,.354,.292),wool,n=19,shadow=.23)
        q.egg("Body",(.578*cos(a+.155),.929+.056*sin(a*3),-.116+.665*sin(a+.155)),(.201,.195,.204),
              wool,n=14,shadow=.135)
    crest=q.joint("Crest",(0,1.05,-.211))
    for j in range(7):
        a=tau*j/7
        q.egg(crest,(.353*cos(a),1.115+.051*sin(a*3),-.168+.409*sin(a)),(.321,.342,.322),wool,FUR,n=15,shadow=.21)
    q.egg(crest,(0,1.213,-.157),(.397,.361,.428),wool,n=22,shadow=.16)
    tail=q.joint("Tail",(0,.78,-.788))
    q.egg(tail,(0,.819,-.963),(.178,.181,.177),wool,n=15)
    h=q.joint("Head",(0,.945,.461))
    q.egg(h,(0,.945,.452),(.589,.573,.546),wool,n=20)
    q.egg(h,(0,.925,.654),(.496,.501,.479),["945117","ce7f1b","fbb531","ffd764","ffe8a6"],METAL,n=43,
          bend=lambda x,y,z:np.stack((x*(1.+.163*y),y,z),-1))
    e=q.joint("Eyes",(0,.895,.965),h)
    for i,s in enumerate(S):
        a=(-.113,.736*s,.066*s)
        m=rot(*a)
        eye=v((s*.315,.921,.999))
        for z,r,c,f in [(0,.135,"804222",METAL),(.014,.122,MILK,LAMP),(.026,.093,"dfa343",EYE),(.037,.069,"fffee3",LAMP)]:
            q.egg(e,eye+m[:,2]*z,(r,r,.05),c,f,a,n=20,shadow=0)
        q.star(e,eye+m[:,2]*.094,.046,"fff7b5",a)
        spiral=[]
        for t in np.linspace(0,1,29):
            angle=2.83*t*pi
            r=.071*t+.007
            pt=eye+m@v((s*r*cos(angle),r*sin(angle),.09-.012*t))
            spiral.append((*pt,.007))
        q.stroke(e,spiral,"e6a741",METAL,n=7,steps=2)
        ear=q.joint("Flap"+str(i),(s*.417,.79,.474),h)
        q.stroke(ear,[(s*.398,.797,.487,.083),(s*.601,.677,.56,.092),(s*.746,.65,.603,.003)],wool,n=12)
        # Segment ridges grow thinner as they curl over the ivory temples.
        spiral=[]
        for j in range(61):
            t=j/60
            a=2.83-5.75*t
            r=.355-.194*t
            width=(.186*(1.-t**1.78)+.004)*(1.-.045*cos(tau*t*12))
            spiral.append((s*(.566+r*cos(a)),1.165+r*sin(a),.392+.427*t,width))
        def rings(t,u,base):
            return base*(1.-.49*np.maximum(np.cos(t*tau*12),0.)**11)[...,None]
        q.stroke(h,spiral,silver,METAL,n=16,steps=2,paint=rings)
        q.egg(h,(s*.174,1.372,.59),(.254,.202,.216),wool,n=14)
        q.star(h,(s*.213,.834,1.079),.037,"fff5c2",(0,s*.47,0))
        for j in range(12):
            u=s*(.231+.687*abs(sin(j*2.41)))
            lat=-.27+.128*cos(j*2.13)
            at=v((.51*sin(u)*cos(lat),.925+.503*sin(lat),.654+.485*cos(u)*cos(lat)))
            q.egg(h,at,.006+.005*(j%3),"fff1a0",LAMP,n=7)
    q.egg(h,(0,.671,1.067),(.049,.029,.026),"7e4e20",n=10)
    return q
