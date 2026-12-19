"""A white porcelain keeper of a single golden-tipped lotus."""
from twilight import *


def build():
    q=Clay("light_mouse")
    q.egg("Body",(0,.398,.026),(.469,.154,.33),IVORY,SATIN,n=20)
    for i,s in enumerate(S):
        x=s*.318
        g=q.joint("Leg"+str(i),(x,.358,.061))
        q.egg(g,(x,.299,.043),(.13,.161,.117),IVORY,SATIN,n=14)
        q.egg(g,(x,.183,.043),(.151,.064,.14),SUN,METAL,n=17)
        q.egg(g,(x,.117,.114),(.193,.107,.212),IVORY,SATIN,n=22,shape=.78)
        q.hoop(g,(x,.035,.114),(.155,0,0),(0,0,.168),.019,SUN,n=21)
        for k in S:
            q.stroke(g,[(x+.068*k,.042,.293,.009),(x+.068*k,.085,.319,.008),
                        (x+.068*k,.128,.321,.001)],"be8037",METAL,n=6)
    h=q.joint("Head",(0,.79,.044))
    center=(0,.776,.042)
    q.egg(h,center,(.656,.519,.579),IVORY,SATIN,n=34,
          bend=lambda x,y,z:np.stack((x*(1.-.094*y),y,z),-1))
    e=q.joint("Eyes",(0,.819,.568),h)
    for i,s in enumerate(S):
        ang=(-.142,s*.377,0)
        m=rot(*ang)
        eye=v((s*.245,.82,.567))
        for z,rx,ry,d,c,f in [(0,.116,.158,.045,"af7234",SATIN),
                                (.016,.107,.152,.039,["ffe589","ffc041","74451b"],EYE),
                                (.045,.052,.105,.028,"52331c",EYE)]:
            q.egg(e,eye+m[:,2]*z,(rx,ry,d),c,f,ang,n=20,shadow=0)
        q.egg(e,eye+m@v((-.031,.056,.066)),.031,PEARL,LAMP,n=9)
        # The ear cup faces the viewer. Its warm inner glaze deepens at the root.
        g=q.joint("Flap"+str(i),(s*.401,1.02,-.012),h)
        a=(-.083,s*.388,-s*.198)
        m=rot(*a)
        p=v((s*.469,1.134,.001))
        q.egg(g,p,(.241,.249,.139),IVORY,SATIN,a,n=22)
        q.egg(g,p+m[:,2]*.075,(.208,.211,.078),["98552a","e29732","ffd782"],METAL,a,n=18)
        q.hoop(g,p+m[:,2]*.078,m[:,0]*.208,m[:,1]*.207,.014,"ffd171",METAL,n=24)
        for k in range(3):
            q.egg(g,p+m@v((s*.059*k-.054,.071-.03*k,.153)),.013+(.01 if k==0 else 0),"fff9ad",LAMP,n=8)
        curl(q,h,center,(.671,.526,.585),s*.847,-.216,.212,s)
        seam(q,h,center,(.672,.527,.589),[(s*u,vv) for u,vv in [(.774,-.449),(1.009,-.277),(1.147,-.11),(1.169,.061)]],SUN,.011)
        q.star(h,(s*.558,.873,.347),.044,"fff6ae",(-.13,.887*s,0))
        q.star(h,(s*.589,.831,.3),.023,"fff5cc",(-.13,.976*s,0))
        for j in range(14):
            lon=s*(.859+.641*abs(sin(2.32*j)))
            lat=.257+.14*cos(j)
            at=v(center)+v((.654*sin(lon)*cos(lat),.52*sin(lat),.583*cos(lon)*cos(lat)))
            q.egg(h,at,.011+.004*cos(j*3),"fff6cc",LAMP,n=6)
        q.star(h,(s*.396,.874,-.407),.049,"ffdc76",(-.163,s*2.557,0))
        q.star(h,(s*.451,.79,-.375),.022,MILK,(-.064,s*2.375,0))
    q.stroke(h,[(0,.669,.618,.083,.032),(0,.651,.615,.073,.039),(0,.566,.601,.007,.011)],
             SUN[::-1],METAL,n=6,steps=1,flat=True)
    q.star(h,(0,1.191,.378),.199,"dc9c39",(-.878,0,0),k=6,ratio=.672,finish=METAL)
    q.star(h,(0,1.209,.389),.162,PEARL,(-.878,0,0),k=6,ratio=.6,finish=SATIN)
    g=q.joint("Crest",(0,.642,-.404))
    q.stroke(g,[(0,.665,-.364,.038),(.04,.729,-.761,.028),(.094,.94,-.921,.023),
                (.153,1.232,-1.012,.024)],OPAL,SATIN,guide=(1,0,0),n=10)
    q.egg(g,(.153,1.217,-1.012),(.077,.052,.077),SUN,METAL,n=12)
    for j in range(7):
        a=tau*j/7
        for row in range(2):
            a+=row*pi/7
            tip=(.153+(.263-.091*row)*sin(a),1.426+.136*row,-1.012+(.263-.091*row)*cos(a))
            guide=(sin(a),0,cos(a))
            quill(q,g,(.153,1.196,-1.012),tip,.119,["d99728","fff5cb","fffefe"],SATIN,guide=guide,
                  bow=(.041*sin(a),-.028,.041*cos(a)))
    q.egg(g,(.153,1.379,-1.012),(.102,.2,.102),OPAL,SATIN,n=12)
    return q
