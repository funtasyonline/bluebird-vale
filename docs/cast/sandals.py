"""Rolled breeches and open leather sandals on the player's boot pivots."""

def sandals(knee,ankle,s,label):
    calf=joint(knee,'Calf'+label)
    shoe=joint(ankle,'Sandal'+label)
    # Keep the ankle circular where the foot turns independently of the shin.
    loft(calf,'Skin',[(-.47,.086,.086,0,0),(-.422,.095,.095,0,0),
                      (-.36,.094,.094,0,0),(-.32,.099,.101,0,0),
                      (-.235,.108,.115,0,-.006),(-.16,.123,.127,0,-.006),
                      (-.09,.119,.128,0,0)])
    gathered(calf,'523823',[(-.188,.118,.13,0,0),(-.161,.133,.141,.005,.008),
                            (-.129,.149,.16,.007,.012),(-.103,.155,.17,.007,.012),
                            (-.084,.14,.152,.009,.018),(-.05,.158,.172,.007,.014),
                            (.015,.14,.157,.004,.008),(.075,.122,.135,0,0)],s*.61)
    gathered(calf,'573c27',[(-.195,.123,.134,.003,.007),(-.188,.14,.15,.003,.008),
                            (-.148,.15,.159,.004,.011),(-.138,.146,.153,.004,.011)],s*.61)
    # A slim ankle wrap and a hammered pin on the outside of each leg.
    loft(calf,'Hide',[(-.346,.096,.099,0,0),(-.339,.11,.111,0,0),
                      (-.304,.112,.115,0,0),(-.296,.101,.105,0,0)])
    ell(calf,'Antique',(.076*s,-.321,.083),(.017,.017,.011),(0,s*.73,0),n=10,m=6)

    # Broad at the ball, tucked in at the arch and rounded around the heel.
    def bed(y,w,d):
        ring=[]
        for i in range(32):
            a=tau*i/32
            f=sin(a)
            ring.append((w*cos(a)*(.93+.115*f+.33*f*f),y,.097+d*f))
        return ring
    surface(shoe,'Sole',[bed(-.14,.143,.235),bed(-.134,.157,.245),
                         bed(-.112,.162,.25),bed(-.103,.159,.248)])
    surface(shoe,'Honey',[bed(-.11,.157,.246),bed(-.106,.164,.251),
                          bed(-.088,.164,.251),bed(-.081,.154,.243)])

    # Width and rise at successive sections along the foot. The leather
    # follows the very same instep surface, including along each diagonal.
    last=[(-.129,.001,.001),(-.119,.061,.072),(-.093,.095,.123),
          (-.052,.106,.159),(.0,.108,.163),(.055,.11,.138),
          (.103,.117,.116),(.158,.13,.091),(.203,.137,.077),
          (.23,.132,.065),(.25,.119,.052),(.267,.09,.033),(.275,.001,.001)]
    def upper(z,a,r=0):
        for (p,w,h),(q,u,v) in zip(last,last[1:]):
            if z<=q:
                t=(z-p)/(q-p)
                width=w+(u-w)*t
                rise=h+(v-h)*t if cos(a)>0 else min(.029,width)
                return ((width+r)*sin(a),-.066+(rise+r)*cos(a),z)
    surface(shoe,'Skin',[[upper(z,tau*i/20) for i in range(20)] for z,_,_ in last])
    # The large toe is on the inside and the outer toes step back gradually.
    for x,z,w,h,d in [(-.088,.254,.038,.037,.051),(-.029,.259,.031,.033,.052),
                      (.025,.258,.028,.031,.05),(.069,.251,.025,.028,.046),
                      (.106,.24,.021,.024,.039)]:
        ell(shoe,'Skin',(s*x,h-.086,z),(w,h,d),n=10,m=7)

    # Two wide, bevelled straps cross over the instep and tuck into the welt.
    for side,shade in [(-s,'Hide'),(s,'Honey')]:
        loops=[]
        for i in range(21):
            a=(i/20-.5)*3.6
            z=.128+side*.084*sin(a)
            lift=.017*exp(-((a/.4)**2)) if side==s else 0.
            loops.append([upper(z+dz,a,lift+r) for dz,r in
                          [(-.026,0),(-.021,-.004),(.021,-.004),(.026,0),
                           (.026,.008),(.021,.014),(-.021,.014),(-.026,.008)]])
        surface(shoe,shade,loops)
    # Two heel stays rise from the sole and fold into the lower ankle strap.
    for side in [-1,1]:
        sweep(shoe,'Hide',[(.106*side,-.097,-.082,.027),(.105*side,-.035,-.069,.028),
                           (.097*side,.022,-.052,.026),(.086*side,.057,-.044,.024)],
              axis=(side,0,-.35),flat=.31,n=8)
    loft(shoe,'Honey',[(.023,.098,.105,0,0),(.03,.109,.113,0,0),
                       (.062,.106,.109,0,0),(.068,.096,.098,0,0)])
    ell(shoe,'Antique',(s*.1,.046,-.043),(.01,.014,.014),n=8,m=5)
