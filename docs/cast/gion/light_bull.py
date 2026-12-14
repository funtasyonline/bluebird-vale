"""Light Bull. Dawn rolls between sun horns like a wheel over a hill."""
from clay import *

def build():
    q=Clay("light_bull")
    b="Body"
    fur=["bc5c29","f6ac39","ffcf69","fff3af"]
    white=["e58d49","ffe39a","fff4d4","fffef3"]
    copper=["70352c","b75326","ef9d1c","ffcd49"]
    bright=["e06b18","ffbb22","ffdf69","fffabe"]
    for i in range(4):
        x=.333*(-1 if i%2==0 else 1)
        z=-.396 if i<2 else .283
        g=q.joint("Leg"+str(i),(x,.579,z))
        q.stroke(g,[(x,.715,z,.195),(x,.5,z,.179),(x,.295,z-.019,.139),(x,.159,z+.031,.137)],white,n=14)
        q.egg(g,(x,.128,z+.044),(.169,.129,.203),["48223b","702f38","b46135"],SATIN,n=12,shape=.71)
        q.egg(g,(x,.239,z+.012),(.161,.063,.174),bright,METAL,n=12)
        q.gem(g,(x,.235,z+.177),(.034,.056,.025),"fff9d5",LAMP,n=4)
    q.egg(b,(0,.759,-.124),(.617,.514,.74),white,n=24)
    # Flame-shaped amber coat markings run from the tail toward the saddle.
    for s in S:
        q.stroke(b,[(s*.174,1.111,-.63,.018,.006),(s*.394,.979,-.579,.095,.025),
                    (s*.532,.86,-.466,.084,.025),(s*.581,.798,-.372,.002,.001)],
                    ["ffd253","ffae27","f49026","ffa729"],guide=(s*.664,.2,-.72),n=10)
        q.star(b,(s*.506,.933,-.511),.087,"fff8d0",(-.28,s*2.09,s*.124))
    tail=q.joint("Tail",(0,.806,-.756))
    q.stroke(tail,[(0,.848,-.644,.06),(.061,.706,-.947,.047),(.222,.813,-1.064,.036),(.245,1.001,-1.092,.038)],copper,guide=(0,0,1),n=9)
    q.stroke(tail,[(.243,.948,-1.08,.044),(.233,1.092,-1.115,.116),(.18,1.218,-1.167,.062),(.217,1.327,-1.134,.004)],bright,EMBER,n=11)
    # The mane repeats the rays of the crest. Rear tips sweep upward.
    for i in range(10):
        a=i*tau/10
        cs,sn=cos(a),sin(a)
        q.stroke(b,[(.322*cs,.888+.339*sn,.329,.16,.19),(.537*cs,.948+.459*sn,.113,.19,.141),
                    (.636*cs,1.06+.53*sn,-.056,.106,.087),(.72*cs,1.17+.536*sn,-.197,.003,.003)],
                 ["b45223","ec8424","ffbf33","ffec85"],SATIN,guide=(cs,sn,0),steps=3,n=10)
    h=q.joint("Head",(0,.978,.531))
    q.egg(h,(0,.968,.553),(.551,.485,.479),white,n=24,shape=.93)
    for i,s in enumerate(S):
        ear=q.joint("Flap"+str(i),(s*.436,1.066,.517),h)
        q.stroke(ear,[(s*.357,1.047,.515,.077,.084),(s*.631,.985,.542,.143,.099),(s*.822,1.059,.49,.071,.053),(s*.925,1.141,.39,.004,.004)],fur,n=12)
        q.stroke(ear,[(s*.458,1.054,.599,.003,.003),(s*.627,1.014,.612,.081,.058),(s*.839,1.09,.532,.003,.003)],["f39c75","ea795b","ffb787"],n=10)
        # Crescent horn sockets and striped tips frame a moving sun.
        q.stroke(h,[(s*.292,1.183,.451,.14),(s*.542,1.31,.458,.164),(s*.728,1.448,.468,.129),
                    (s*.791,1.619,.474,.081),(s*.744,1.815,.443,.003)],
                 ["8f3b23","bd5e24","f9a91d","fff796","fffddd"],METAL,n=16,steps=6,
                 paint=lambda t,u,c:np.where((abs(t-.36)<.049)[...,None],rgb("fff4b2"),c))
        q.egg(h,(s*.236,1.064,.889),(.17,.189,.113),["bb5228","e78132","fff093"],angles=(-.325,s*.522,0),n=15)
        q.stroke(h,[(s*.072,1.128,.999,.008),(s*.224,1.218,.95,.066),(s*.401,1.246,.809,.05),(s*.522,1.331,.652,.003)],white,n=10)
        q.egg(h,(s*.312,.887,.967),(.069,.037,.027),"ef9b63",angles=(-.12,s*.461,0),n=9)
    q.eyes((0,1.057,.976),.244,.117,"3cdbee",.4,.17,.823)
    q.egg(h,(0,.783,.95),(.402,.232,.22),["d26b5d","fd9672","ffbc81","ffdd98"],SATIN,n=22,shape=.873)
    for s in S:
        a=(-.36,s*.21,-s*.245)
        q.egg(h,(s*.157,.821,1.154),(.057,.048,.032),"7c3835",angles=a,n=12)
        q.egg(h,(s*.164,.838,1.168),(.028,.018,.011),"522638",angles=a,n=9)
    q.stroke(h,[(-.094,.697,1.146,.007),(0,.678,1.151,.014),(.098,.706,1.14,.005)],"9c4847",n=8)
    # The forehead curl, smaller lock and sunburst share a centerline.
    q.stroke(h,[(.231,1.29,.619,.113),(.11,1.422,.692,.157),(-.079,1.384,.832,.124),(-.125,1.278,.922,.06),(-.071,1.236,.958,.004)],fur,n=12)
    q.gem(h,(0,1.178,1.012),(.062,.104,.025),bright,EMBER,n=4)
    g=q.joint("Crest",(0,1.676,.539),h)
    q.egg(g,(0,1.676,.539),.125,bright,EMBER,n=16)
    arc=[]
    for i in range(33):
        a=tau*i/32
        arc.append((.215*cos(a),1.676+.204*sin(a),.539+.059*sin(a),.022))
    q.stroke(g,arc,["ffca3e","fff4a5","eb8718","ffcd41"],METAL,n=8,steps=1)
    for j in range(8):
        a=j*pi/4
        dist=.298 if j%2==0 else .277
        q.gem(g,(dist*cos(a),1.676+dist*sin(a),.539+.065*sin(a)),(.043,.097 if j%2==0 else .052,.031),bright,EMBER,angles=(.16,0,a-pi/2),n=4)
    return q
