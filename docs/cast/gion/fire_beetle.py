"""Fire Beetle. A furnace under red wing cases and a fork of molten horn."""
from clay import *

def build():
    q=Clay("fire_beetle")
    b="Body"
    coal=["241630","331634","51233b","77313f"]
    rust=["561936","a02a27","e74723","ff9343"]
    blaze=["b01b15","ff511c","ff9d13","ffec72"]
    gold=["b13720","ff9531","ffed74"]
    # Three armored leg pairs folded like a sprinter on the starting line.
    for j,(x,z,r) in enumerate([(.663,-.326,-.594),(.778,-.012,-.122),(.66,.321,.568)]):
        for i,s in enumerate(S):
            g=q.joint("Leg"+str(j*2+i),(s*.307,.409,z))
            q.stroke(g,[(s*.233,.401,z,.117),(s*x*.813,.471,(r+z)*.5,.113),
                        (s*x,.379,r,.092),(s*x,.184,r+.007,.066),(s*(x-.043),.07,r+.064,.044)],coal,SATIN,n=9)
            q.stroke(g,[(s*x*.866,.515,r-.019,.029),(s*x*.978,.447,r-.017,.133),(s*(x+.01),.286,r,.081),(s*(x+.02),.215,r,.004)],rust,METAL,n=10)
            q.egg(g,(x*s,.274,r),(.081,.042,.086),GOLD,LAMP,n=10)
            q.stroke(g,[(s*x,.132,r,.069),(s*(x-.028),.061,r+.109,.078),(s*(x-.097),.051,r+.25,.003)],["553142","371b3b",HONEY],SATIN,guide=(0,1,0),n=9)
    q.egg(b,(0,.494,-.106),(.563,.4,.711),coal,SATIN,n=22)
    q.egg(b,(0,.704,-.253),(.534,.471,.657),["952433","ff511e","ffbc32"],EMBER,n=20)
    # Two hinged elytra. Lay the yellow shapes along the convex hull, so
    # they follow the armor as it lifts and stay visible from above.
    for i,s in enumerate(S):
        g=q.joint("Flap"+str(i),(s*.193,.832,.231))
        at=v((s*.277,.779,-.228))
        size=v((.355,.425,.661))
        tilt=(-.22,s*.076,-s*.12)
        q.egg(g,at,size,["811b38","b92824","f13721","ff5a22","ec3822"],SATIN,angles=tilt,n=22)
        mat=rot(*tilt)
        for j in range(3):
            line=[]
            length=[1.96,1.48,1.77][j]
            for k in range(11):
                t=k/10
                a=-1.21+length*t
                u=(j-1)*.49+.87+.164*sin(t*7-j)
                p=v((s*sin(u)*cos(a),cos(u)*cos(a),sin(a)))
                line.append((*(at+mat@(p*size)),(.12 if j==1 else .079)*(1-t*t)+.002))
            q.stroke(g,line,["ef6320","ffad17","ffef70"],EMBER,n=8,steps=2,guide=(0,1,0))
        q.egg(g,at+mat@(size*v((.61*s,.456,.61))),.056,"ffebb4",LAMP,n=9)
    h=q.joint("Head",(0,.541,.415))
    q.egg(h,(0,.586,.464),(.531,.429,.444),coal,SATIN,n=24,shape=.885)
    q.egg(h,(0,.854,.381),(.535,.273,.44),rust,SATIN,n=20)
    for s in S:
        q.egg(h,(s*.228,.641,.803),(.178,.168,.111),gold,EMBER,angles=(-.23,s*.42,s*.16),n=16)
        q.stroke(h,[(s*.067,.714,.908,.034),(s*.194,.807,.862,.073),(s*.426,.91,.682,.087),(s*.536,1.01,.563,.004)],coal,METAL,n=10)
        q.stroke(h,[(s*.082,.753,.936,.018),(s*.212,.868,.868,.036),(s*.448,.993,.672,.002)],gold,EMBER,n=9)
        q.stroke(h,[(s*.115,.39,.781,.078),(s*.183,.365,.85,.094),(s*.195,.439,.963,.059),(s*.123,.483,1.012,.003)],["86332c","e2743b","ffd175","fff7b5"],METAL,n=10)
        q.stroke(h,[(s*.389,.765,.412,.055),(s*.604,.984,.373,.044),(s*.724,1.074,.214,.012)],coal,SATIN,n=8)
        q.egg(h,(s*.716,1.079,.211),(.067,.09,.064),blaze,EMBER,angles=(0,0,-s*.5),n=9)
    q.eyes((0,.663,.875),.219,.114,"ffba19",.445,.244,.714)
    g=q.joint("Crest",(0,.803,.715),h)
    q.stroke(g,[(0,.726,.831,.031,.044),(0,.923,.857,.109,.115),(0,1.118,.872,.133,.096),(0,1.304,.873,.098,.078),(0,1.39,.875,.032,.03)],["832731","4a2335","622033","d84a1d","f78918"],METAL,n=12)
    for s in S:
        q.stroke(g,[(0,1.166,.864,.105,.092),(s*.171,1.272,.857,.099,.082),(s*.244,1.435,.802,.065,.069),(s*.226,1.58,.757,.002,.002)],["612038","ba2d20","ff8114","fff779"],EMBER,n=11)
    q.stroke(g,[(0,1.12,.968,.012,.011),(0,1.328,.929,.077,.049),(-.038,1.482,.878,.076,.043),(.038,1.64,.83,.04,.032),(.02,1.727,.797,.002,.002)],["ff831a","ffc31c","fff568","fff3aa"],EMBER,n=11)
    return q
