"""Little bell ghost with drifting scallops and a floating brass halo."""
from twilight import *


def build():
    q=Clay("wisp")
    h=q.joint("Head",(0,1.021,.012))
    # A single smooth mantle. The head flows into the billowing hem.
    ring=np.arange(84)*tau/84.
    lobes=np.cos(ring*7)
    rows=[]
    cols=[]
    for r,y,factor,c in [(.001,.545,0,"947983"),(.337,.423,.83,"b4a7b0"),(.499,.368,1,"d3994f"),
                         (.55,.386,1,"efb02c"),(.567,.404,.98,"ffcb49"),(.577,.443,.94,"fff0c8"),
                         (.58,.503,.84,"fff9ed"),(.554,.648,.41,"fffcff"),(.518,.793,.146,"fcfafb"),
                         (.491,.947,.028,"fefbf6"),(.481,1.049,0,"fffefb")]:
        radius=r+factor*lobes*.045
        rows.append(np.stack((radius*np.sin(ring),y-.095*factor*lobes,radius*np.cos(ring)*.863+.016),-1))
        cols.append(rgb(c))
    for a in np.linspace(0,pi/2,17)[1:]:
        rows.append(np.stack((.481*cos(a)*np.sin(ring),ring*0+1.049+.507*sin(a),
                              .415*cos(a)*np.cos(ring)+.016),-1))
        cols.append(rgb("fffaf1"))
    q.skin(h,v(rows),v(cols)[:,None,:],SATIN)
    face=(0,1.049,.016)
    q.stroke(h,[(-.104,1.39,.021,.113),(-.291,1.501,.008,.121),
                (-.329,1.607,-.031,.086),(-.234,1.66,-.048,.049),
                (-.216,1.612,-.051,.01)],"fffcec",SATIN,n=17,steps=5)
    e=q.joint("Eyes",(0,1.087,.393),h)
    for i,s in enumerate(S):
        a=(-.154,s*.383,0)
        m=rot(*a)
        center=v((s*.197,1.078,.389))
        q.egg(e,center,(.086,.123,.041),"69708a",SATIN,a,n=18)
        q.egg(e,center+m[:,2]*.016,(.083,.119,.039),["9dffff","389dc3","122643","101f3b"],EYE,a,n=20)
        q.egg(e,center+m@v((-.025,.052,.054)),.022,PEARL,LAMP,n=9)
        q.egg(e,center+m@v((.003,.076,.05)),.009,PEARL,LAMP,n=8)
        curl(q,h,face,(.517,.515,.467),s*.684,-.215,.152,s,"e4ae51",.009)
        f=q.joint("Flap"+str(i),(s*.398,.808,-.012),h)
        q.stroke(f,[(s*.333,.802,0,.118),(s*.562,.794,.152,.126),(s*.684,.738,.229,.103),
                    (s*.706,.631,.292,.069),(s*.688,.608,.303,.034),
                    (s*.681,.606,.302,.004)],"fffaf0",SATIN,n=18,steps=5)
        for j in range(3):
            a=s*(.98+.101*j)
            q.egg(h,(.485*sin(a),1.02+.033*j,.422*cos(a)+.016),.013+j*.002,MILK,LAMP,n=8)
    q.stroke(h,[(-.146,.967,.431,.008,.007),(-.063,.933,.445,.039,.022),(0,.925,.449,.044,.025),
                (.063,.933,.445,.039,.022),(.146,.967,.431,.008,.007)],"48242a",SATIN,n=14)
    q.stroke(h,[(0,.917,.453,.012,.057),(0,.907,.519,.03,.084),(.018,.745,.597,.035,.078),
                (.022,.684,.585,.023,.057),(.026,.665,.577,.004,.01)],"ffb730",METAL,guide=(1,0,0),n=16)
    q.stroke(h,[(.024,.934,.461,.004),(.03,.918,.544,.007),(.036,.847,.606,.002)],"ffdc80",LAMP,n=8)
    g=q.joint("Crest",(0,1.785,0))
    q.hoop(g,(0,1.785,0),(.278,.036,0),(0,-.032,.279),.032,"ffbf37",METAL,n=38)
    q.star(g,(.218,1.792,.201),.067,PEARL)
    for i in range(2):
        group=q.joint("Glints"+str(i),(0,.925,0))
        for j in range(5):
            angle=tau*(j+i*.5)/5
            radius=.77+.064*sin(angle*5.73)
            y=.471+.146*i+.194*cos(angle*2)
            pos=(radius*sin(angle),y,radius*cos(angle))
            q.star(group,pos,.035+.018*sin(j*3.86),"ffdd70",(0,angle,0))
            q.egg(group,pos,.016,"fffada",LAMP,n=7)
    return q
