"""An upright guardian in pearl white, wearing a sun-gold filigree collar."""
from clay import *


def build():
    q=Clay("light_bull")
    b="Body"
    ivory=["bdadac","e6dcdc","fffaf0","fffefa"]
    velvet=["c6b8b2","f1e8dc","fffefa"]
    chrome=["343448","9d9fae","ffffff","404151","ecfaff"]
    gold=["9d5929","efac43","ffe89c","fff7cd"]
    q.egg(b,(0,.649,-.053),(.551,.56,.482),ivory,n=26,
          bend=lambda x,y,z: np.stack([x*(1.-.17*y),y,z],-1))
    for i,s in enumerate(S):
        g=q.joint("Leg"+str(i),(s*.321,.444,-.041))
        q.egg(g,(s*.345,.301,-.04),(.203,.238,.228),ivory,n=16)
        for j in S:
            q.egg(g,(s*.362+j*.055,.105,.056),(.084,.106,.162),velvet,SATIN,(0,.12*j,0),n=12,shape=.85)
        g=q.joint("Flap"+str(i),(s*.342,.926,-.052))
        q.stroke(g,[(s*.32,.921,-.062,.137),(s*.466,.811,-.018,.157),
                    (s*.585,.577,.091,.127),(s*.627,.462,.139,.092)],ivory,n=16)
        for j in S:
            q.egg(g,(s*.628+.045*j,.454,.139),(.066,.096,.108),velvet,SATIN,
                  angles=(0,.094*j,.37*s),n=10)
    tail=q.joint("Tail",(0,.695,-.486))
    q.stroke(tail,[(0,.705,-.432,.053),(.121,.523,-.622,.04),(.13,.391,-.631,.036)],ivory,guide=(1,0,0))
    q.stroke(tail,[(.127,.459,-.618,.041),(.121,.343,-.652,.092),(.115,.228,-.717,.004)],gold,n=10)
    # Oval gorget with raised rails, sun motifs and pierced gold edging.
    for i,(y,rx,rz) in enumerate([(.929,.501,.485),(1.126,.497,.482)]):
        q.hoop(b,(0,y,.014),(rx,0,0),(0,0,rz),.021,gold)
    q.egg(b,(0,1.027,.012),(.507,.123,.49),["d6ad6c","fef7e3","fff8d3"],SATIN,n=32,shape=.37)
    for j in range(12):
        a=tau*j/12
        rim=[]
        for offset,y in [(-.26,0),(0,.095),(.26,0),(0,-.095),(-.26,0)]:
            rim.append((.516*sin(a+offset),1.026+y,.507*cos(a+offset)+.013,.012))
        q.stroke(b,rim,"c48b36",METAL,n=6,steps=1,guide=(sin(a),0,cos(a)))
        q.star(b,(.511*sin(a),1.026,.499*cos(a)+.012),.063,"d99f40",(0,a,.01),k=4,ratio=.48,finish=METAL)
    # The suspended cross pivots where the short chain meets the collar.
    g=q.joint("Crest",(0,.934,.473))
    q.hoop(g,(0,.911,.488),(.039,0,0),(0,.043,0),.016,gold,n=14)
    for z,r,c,f in [(.494,.053,"d5a354",METAL),(.526,.042,"fffbcf",LAMP)]:
        q.egg(g,(0,.735,z),(r,.159,r*.59),c,f,n=12,shape=.31)
        q.egg(g,(0,.78,z),(.117,r,r*.61),c,f,n=12,shape=.31)
    q.star(g,(0,.78,.551),.045,"ffce43",finish=EMBER)
    h=q.joint("Head",(0,1.369,.056))
    q.egg(h,(0,1.45,.043),(.518,.462,.473),ivory,n=26)
    e=q.joint("Eyes",(0,1.532,.407),h)
    for s in S:
        a=(-.27,s*.737,s*.139)
        q.egg(e,(s*.363,1.537,.37),(.149,.092,.043),"8e7e79",angles=a,n=16)
        q.egg(e,(s*.366,1.531,.382),(.143,.084,.045),"fffdf2",SATIN,a,n=16)
        q.egg(e,(s*.373,1.53,.428),(.058,.056,.023),["394763","221623","191524"],EYE,a,n=13)
        q.egg(e,(s*.368,1.545,.45),.014,PEARL,LAMP,n=8)
        q.stroke(h,[(s*.247,1.553,.457,.016),(s*.356,1.59,.414,.046),
                    (s*.463,1.615,.276,.039),(s*.484,1.567,.218,.003)],velvet,n=11)
        q.stroke(h,[(s*.389,1.418,.017,.091,.061),(s*.589,1.391,.01,.111,.071),
                    (s*.731,1.354,-.002,.066,.048),(s*.804,1.363,-.032,.003,.003)],ivory,n=12)
        q.stroke(h,[(s*.462,1.415,.064,.004,.004),(s*.592,1.385,.073,.064,.023),
                    (s*.759,1.357,.032,.003,.002)],"e6a9a3",SATIN,n=10)
        q.stroke(h,[(s*.33,1.634,.009,.117),(s*.505,1.708,.027,.112),
                    (s*.59,1.851,.049,.082),(s*.583,2.004,.086,.04),(s*.543,2.109,.112,.001)],chrome,METAL,n=16,steps=5)
    q.egg(h,(0,1.374,.486),(.35,.311,.342),["d1bfc0","eee5e3","fffdfa"],SATIN,n=26,shape=.945)
    for s in S:
        q.egg(h,(s*.167,1.301,.776),(.048,.057,.022),"8d8086",angles=(0,s*.33,0),n=10)
    # A tilted hoop exposes both attachment points even from overhead.
    q.hoop(h,(0,1.199,.857),(.20,0,0),(0,.171,-.098),.038,chrome,n=36)
    return q
