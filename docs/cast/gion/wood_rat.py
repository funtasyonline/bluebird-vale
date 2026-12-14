"""Wood Rat. A seed courier that carries a winter acorn in both paws."""
from clay import *

def leaf(q,g,start,mid,end,w,colors,axis=(0,0,1)):
    q.stroke(g,[(*start,.014,.014),(*mid,w,.046),(*end,.002,.002)],colors,SATIN,axis,12,5)
    dx=v(axis)
    q.stroke(g,[(*(v(start)+dx*.012),.009),(*(v(mid)+dx*.046),.012),(*(v(end)+dx*.008),.001)],"e5ee83",SATIN,axis,6,4)

def build():
    q=Clay("wood_rat")
    b="Body"
    rust="bc512d"
    chestnut="703130"
    pale="ffdf96"
    meadow=["194637","479539","9cce42","dee95e"]
    q.egg(b,(0,.43,-.11),(.396,.441,.50),[chestnut,rust,"ef9e39"],n=22)
    q.egg(b,(0,.375,.164),(.302,.361,.254),["d2723c",pale,MILK],n=16)
    for s in S:
        g=q.joint("Leg"+str(int(s>0)),(.212*s,.365,-.157))
        q.egg(g,(s*.232,.274,-.14),(.194,.241,.241),["8c3928","d9752c","ea972f"])
        q.egg(g,(s*.246,.095,.002),(.144,.104,.228),[chestnut,rust,pale],angles=(0,s*.22,0))
        q.stroke(b,[(s*.021,.826,-.327,.018,.011),(s*.141,.706,-.471,.043,.016),
                    (s*.249,.557,-.49,.002,.002)],["c7512a","ffce73",pale],guide=(0,0,-1),n=8)
        q.egg(b,(s*.261,.657,-.404),(.034,.037,.021),pale,angles=(0,-s*.588,0),n=9)
    # The curved shoot carries a second, much smaller pair of leaves.
    g=q.joint("Tail",(0,.377,-.53))
    q.stroke(g,[(0,.37,-.40,.063),(-.047,.32,-.72,.079),(-.071,.44,-.97,.065),(.05,.77,-1.03,.050),(.09,1.02,-.93,.025)],[chestnut,"dd703a","f7bc5c","509b42"],guide=(1,0,0),steps=5)
    leaf(q,g,(.075,.93,-.97),(-.065,1.105,-1),(-.24,1.216,-1.08),.092,meadow)
    leaf(q,g,(.075,.94,-.97),(.184,1.047,-.97),(.328,1.15,-.92),.087,meadow)
    # Pointed cheek fluffs break the outline between ears and chin.
    head=q.joint("Head",(0,.831,.138))
    q.egg(head,(0,.845,.152),(.501,.407,.411),["9c3b21","cf5e29","ec9032","d67b25"],n=26)
    for i,s in enumerate(S):
        ear=q.joint("Flap"+str(i),(s*.322,1.038,.102),head)
        a=(-.18,s*.39,-s*.46)
        p=(s*.411,1.131,.10)
        q.egg(ear,p,(.267,.293,.107),["7a3027","984326","632a29"],angles=a,n=20)
        q.egg(ear,(s*.43,1.144,.17),(.214,.241,.075),["d87735","fcbb47","ffe79b"],angles=a,n=18)
        q.egg(ear,(s*.429,1.135,.196),(.172,.19,.079),["ffd486","ed7248","8b302c"],angles=a,n=16)
        q.stroke(head,[(s*.192,.722,.268,.083),(s*.388,.703,.267,.10),(s*.554,.779,.233,.002)],[pale,MILK,MILK])
        q.egg(head,(s*.198,.727,.439),(.216,.146,.099),[pale,MILK,MILK],angles=(-.12,s*.31,0))
        q.egg(head,(s*.347,.802,.437),(.065,.031,.024),"fb9470",angles=(-.23,s*.64,0),n=10)
        for j in range(2):
            q.stroke(head,[(s*.31,.738-j*.036,.47,.011),(s*.479,.758-j*.055,.447,.009),(s*.622,.819-j*.10,.387,.001)],chestnut,n=5)
        q.egg(head,(s*.199,1.029,.504),(.059,.023,.021),pale,angles=(0,s*.29,-s*.24),n=9)
        # Tiny forearms close around the acorn.
        paw=q.joint("Leg"+str(i+2),(s*.293,.54,.17))
        q.stroke(paw,[(s*.281,.511,.168,.079),(s*.279,.403,.326,.104),(s*.174,.387,.47,.073)],["c95c24","79352a","75342a"])
        q.egg(paw,(s*.147,.385,.503),(.086,.079,.074),[chestnut,"a8512a","ffa85f"],n=10)
    q.eyes((0,.897,.519),.219,.108,"91dc49",.44,-.09)
    q.egg(head,(0,.709,.546),(.103,.067,.032),chestnut)
    q.egg(head,(0,.683,.568),(.057,.05,.032),MILK,SATIN,shape=.64,n=10)
    for s in S: q.egg(head,(s*.075,.772,.516),(.117,.093,.098),MILK,n=12)
    q.egg(head,(0,.822,.601),(.065,.044,.04),"432032",SATIN,n=12)
    # Two acorn lobes and an offset stem.
    q.egg(b,(0,.373,.463),(.142,.164,.135),[chestnut,"cb5d24","ffa634"],SATIN)
    q.egg(b,(0,.453,.454),(.163,.087,.16),[chestnut,"8b4228","88421e"],STONE)
    q.stroke(b,[(0,.458,.462,.03),(0,.531,.485,.022),(.047,.558,.476,.014)],"683329",n=7)
    g=q.joint("Crest",(0,1.198,.308),head)
    leaf(q,g,(.01,1.15,.325),(-.118,1.352,.26),(-.257,1.607,.104),.151,meadow,(0,.48,.88))
    leaf(q,g,(-.026,1.164,.319),(.151,1.312,.284),(.369,1.396,.244),.124,meadow,(0,.51,.86))
    leaf(q,g,(0,1.214,.279),(-.058,1.169,.431),(-.013,1.066,.551),.118,["397436","79b433","c3db52"],(0,.48,.88))
    q.egg(g,(0,1.227,.343),(.051,.052,.045),GOLD,METAL,n=9)
    return q
