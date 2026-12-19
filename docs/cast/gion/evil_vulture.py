"""Soot-black marsh vulture with a cracked, overhanging bone bill."""
from twilight import *


def build():
    q=Clay("evil_vulture")
    b="Body"
    slate=["100f19","202030","303041","534f68"]
    feather=["18142b","27223d","403c5a","5b577b"]
    q.egg(b,(0,.781,-.116),(.426,.411,.598),slate,FUR,(.299,0,0),n=24)
    for i,s in enumerate(S):
        x=s*.277
        g=q.joint("Leg"+str(i),(x,.531,-.031))
        q.egg(g,(x,.456,-.026),(.18,.186,.161),["221222","421931","583041"],FUR,n=16)
        q.stroke(g,[(x,.463,-.057,.085),(x,.281,-.138,.054),(x,.087,.015,.074)],JET,SATIN,n=12)
        q.egg(g,(x,.091,.089),(.126,.089,.155),JET,SATIN,n=13)
        for k in [-1,0,1]:
            q.stroke(g,[(x,.084,.091,.055),(x+.101*k,.084,.234,.04),
                        (x+.147*k,.082,.312,.031),(x+.181*k,.004,.389-.038*abs(k),.002)],
                     JET,SATIN,n=9)
        wing=q.joint("Flap"+str(i),(s*.373,.967,.092))
        q.egg(wing,(s*.424,.804,-.124),(.159,.276,.435),slate,FUR,(-.45,0,0),n=16)
        down=q.joint("MistWing"+str(i),(s*.462,.569,-.397),wing)
        for row in range(3):
            for j in range(5):
                root=(s*(.453+.027*row),.752+.122*row,-.448+.17*j)
                tip=(s*(.495+.017*j),.391+.174*row-.051*j,-1.113+.195*j+.111*row)
                quill(q,wing,root,tip,.116,slate if row%2 else feather,guide=(1,0,0),bow=(s*.079,-.076,0))
                if row==1:
                    vapor(q,down,(s*.589,.413,-.851+.15*j),(.109*s,.353,-.183),.091,j)
        ankle=q.joint("MistClaw"+str(i),(x,.196,0),g)
        for j in range(3):
            vapor(q,ankle,(x+s*.074,.084,.139-.062*j),(.073*s,.233+.09*sin(j),-.044),.057,j)
    t=q.joint("Tail",(0,.759,-.62))
    for j in range(-2,3):
        quill(q,t,(j*.077,.714,-.491),(j*.154,1.257-.065*abs(j),-1.22+.068*abs(j)),
              .076,feather,guide=(0,1,0),bow=(0,.143,.024))
    q.stroke(b,[(0,.891,.189,.221),(0,1.322,.258,.14),(0,1.594,.318,.155)],slate,FUR,guide=(1,0,0),n=16)
    for i in range(3):
        q.egg(b,(0,1.247+.11*i,.24+.024*i),(.154,.108,.172),slate,n=18)
    for s in S:
        for j in range(5):
            quill(q,b,(s*.08,.873,-.332),(s*(.104+j*.055),1.157-.057*j,-.696+.023*j),
                  .117,feather,bow=(0,.061,-.117))
    crest=q.joint("Crest",(0,1.084,.157))
    fog=q.joint("Mist",(0,1.,.156),crest)
    for j in range(13):
        a=tau*j/13
        for k in S:
            end=.538+.076*sin(3*a)
            quill(q,crest,(.169*sin(a),1.071,.213+.171*cos(a)),
                  (end*sin(a),1.049+k*.279,.159+end*cos(a)),.094,feather if k==1 else JET,
                  SATIN,guide=(sin(a),0,cos(a)),bow=(.041,.068,-.03))
        vapor(q,fog,(.431*sin(a),1.012,.194+.413*cos(a)),(.197*sin(a),.446+.111*cos(a*3),-.06),.112,j)
    h=q.joint("Head",(0,1.501,.299))
    q.egg(h,(0,1.683,.382),(.296,.289,.318),slate,FUR,n=24)
    q.stroke(h,[(0,1.741,.537,.158),(0,1.642,.884,.173),(0,1.504,1.054,.129),
                (0,1.322,1.068,.047),(0,1.267,1.011,.007)],["aba698","aca89b","554f58"],BONE,
                guide=(1,0,0),n=23,steps=4)
    glow(q,(0,1.723,.563),.231,.127,.083,.894,.31,
         ["281424","8e1736","ff2538","ff878a"],False)
    tuft=q.joint("MistHead",(0,1.881,.318),h)
    for s in S:
        quill(q,h,(s*.101,1.741,.662),(s*.336,1.973,.191),.089,slate,bow=(s*.061,-.04,.098))
        q.egg(h,(s*.14,1.661,.859),(.032,.018,.059),JET,SATIN,(.396,0,0),n=9)
        for j in range(3):
            quill(q,h,(s*.116,1.815-j*.059,.367),(s*(.143+j*.1),2.044-.147*j,.038),.118,
                  DUSK,bow=(s*.062,.061,.046))
            vapor(q,tuft,(s*.071*j,1.843,.318),(.147*s,.489-.046*j,-.324),.132,j)
            quill(q,h,(s*.154,1.82,.42),(s*(.198+.053*j),1.748+.091*j,.082),.082,
                  JET,bow=(s*.069,-.081,.059))
    return q
