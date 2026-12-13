"""Rowan in his field outfit. Separate pivots let the game pose and dye him."""
def gem(parent, center, r):
    x,y,z = center
    ell(parent,'Jade',center,(r,r,r),n=36,m=24)

def face(head, *, elf=False, feminine=False, iris_colors=('225065','55a2a6'),
         brow_lift=0., smile_scale=1., fullness=1.):
    # Sculpt the bridge, tip and cheek pads directly into the facial surface.
    profile=[
        (-.065,.055,.052,.132),(-.055,.146,.151,.115),(-.024,.233,.232,.083),
        (.036,.307,.284,.054),(.112,.349,.313,.032),
        (.199,.349,.323,.021),(.283,.345,.324,.015),
        (.37,.339,.318,0),(.498,.307,.282,-.018),
        (.574,.242,.218,-.026),(.63,.113,.13,-.027),(.64,0,0,0)]
    samples=spline(profile,8)
    def relief(x,y):
        bridge=.011*exp(-((y-.159)/.064)**2-(x/.039)**2)
        tip=.025*exp(-((y-.111)/.028)**2-(x/.041)**2)
        cheeks=.022*fullness*exp(-((y-.098)/.059)**2-((abs(x)-.162)/.088)**2)
        socket=-.011*exp(-((y-.197)/.066)**2-((abs(x)-.139)/.073)**2)
        lip=.004*exp(-((y-.043)/.019)**2-(x/.076)**2)
        return tip+bridge+cheeks+socket+lip
    def front(x,y):
        for low,high in zip(samples,samples[1:]):
            if high[0] >= y:
                _,w,d,z0=low.lerp(high,(y-low[0])/(high[0]-low[0]))
                return z0+sqrt(max(0.,1-(x/w)**2))*(d+relief(x,y))
    rings=[]
    for y,w,d,z0 in samples:
        contour=[]
        for i in range(80):
            a=-i*tau/80
            a-=.40*sin(a)  # concentrate the same ring budget around the nose and mouth
            x=w*sin(a)
            z=z0+d*cos(a)+max(0.,cos(a))*relief(x,y)
            contour.append((x,y,z))
        rings.append(contour if w>.001 else [(0,y,z0)])
    surface(head,'Skin',rings)
    eyes=joint(head,'Eyes',(0,.186,.312))
    for s in (-1,1):
        if elf:
            # A swept helix with a recessed, warmer inner surface.
            ear=[(.304,.118,.019,.046),(.371,.154,.013,.085),
                 (.444,.218,-.005,.060),(.527,.289,-.044,.027),(.578,.341,-.078,0)]
            sweep(head,'Skin',[(s*x,y,z,r) for x,y,z,r in ear],n=18,flat=.64)
            sweep(head,'SkinBlush',[(s*.353,.133,.061,0),(s*.395,.175,.059,.047),
                 (s*.471,.235,.014,.029),(s*.545,.303,-.041,0)],n=14,flat=.36)
            sweep(head,'Skin',[(s*.361,.101,.077,0),(s*.414,.146,.055,.015),
                 (s*.438,.197,.042,.012),(s*.506,.266,.001,0)],n=10)
        else:
            ell(head,'Skin',(s*.348,.153,.02),(.096,.102,.084),(-.13,.5*s,-.21*s),n=20,m=14)
            ell(head,'SkinBlush',(s*.386,.155,.065),(.06,.071,.036),(-.15,.56*s,-.19*s))
            sweep(head,'Skin',[(s*.355,.112,.096,0),(s*.388,.119,.098,.017),(s*.404,.144,.09,.012),(s*.384,.173,.104,0)],n=12)
        # Continuous almond rim and a shallow curved lens nested in the cheek.
        def lens(u,v,d):
            x=s*.149+u
            y=.186+v+s*u*.058
            bulge=max(0,1-(u/.073)**2-(v/.081)**2)
            return x,y-.186,front(x,y)+d+.012*bulge-.312
        def iris(pigment,w,h,dx,dy,depth,almond=0):
            verts=[lens(dx,dy,depth)]
            faces=[]
            n=28
            for j in range(1,6):
                for i in range(n):
                    t=tau*i/n
                    u=w*cos(t)*j/5
                    v=h*sin(t)*(1-almond*cos(t)**2)*j/5
                    verts.append(lens(dx+u,dy+v,depth))
                    a=1+(j-1)*n+i
                    b=1+(j-1)*n+(i+1)%n
                    faces.append((0,a,b) if j==1 else (a-n,a,b,b-n))
            poly(eyes,pigment,verts,faces)
        iris('fff8e3',.073,.08,0,0,.004,.16)
        iris('14202c',.046,.074,-s*.008,.005,.007)
        iris(iris_colors[0],.040,.064,-s*.008,-.004,.010)
        iris(iris_colors[1],.031,.025,-s*.008,-.041,.013)
        iris('10141c',.032,.054,-s*.008,.012,.016)
        iris('Glint',.016,.018,-.014,.032,.024)
        iris('c2f5ed',.006,.007,.014,-.034,.021)
        for half, pigment, width, delta in [(1,'SkinLid',.013,.005),(1,'301619',.013,.014),(-1,'SkinLid',.0035,.004)]:
            lid=[]
            for j in range(17):
                t=j*pi/16
                u=.073*cos(t)
                v=half*.08*sin(t)*(1-.16*cos(t)**2)
                if pigment=='SkinLid': v*=1.10
                # Let the outer third of the lash carry the weight.
                weight=1+.30*s*cos(t) if half==1 else 1.
                lid.append((*lens(u,v,delta),width*weight*(sin(t)**.55+.12)))
            sweep(eyes,pigment,lid,n=8,steps=1)
        if feminine:
            sweep(eyes,'301619',[(*lens(s*u,v,d),w) for u,v,d,w in [
                  (.048,.052,.014,.005),(.063,.041,.016,.014),
                  (.078,.037,.013,.008),(.091,.05,.009,0)]],n=9)
        brow=[(.068,.285+brow_lift,0),(.108,.295+.7*brow_lift,.011),
              (.151,.306+.35*brow_lift,.012),(.20,.308,.008),(.227,.298,0)]
        sweep(head,'HairDeep',[(s*x,y,front(x,y)+.009,w*(.8 if feminine else 1)) for x,y,w in brow],n=10,flat=.71)
    smile=[(-.063,.056,0),(-.045,.048,.005),(-.012,.042,.005),
           (.021,.043,.005),(.047,.051,.0055),(.063,.062,0)]
    smile=[(x*smile_scale,y,w) for x,y,w in smile]
    sweep(head,'713029',[(x,y,front(x,y)+.003,w) for x,y,w in smile],n=10)
    sweep(head,'SkinLip',[(x,y-.009,front(x,y-.009)+.001,w*.89) for x,y,w in smile],n=8)
    for s in (-1,1):
        ell(head,'SkinLid',(.014*s,.1,front(.014,.1)),(.004,.0018,.0015),n=8,m=5)

def lock_brush(head, steps=5, sides=24):
    highlights={}
    def lock(path, shade='Hair', axis=(0,0,1), flat=.56):
        # Build a rounded, twisting section. Two unequal crests split the
        # light across the lock rather than drawing a stripe on top of it.
        points=spline(path,steps)
        rows=[]
        first=len(pieces[head][0])
        phase=path[0][0]*14+path[1][2]*19
        old=None
        for i,p in enumerate(points):
            f=i/(len(points)-1)
            t=(points[min(i+1,len(points)-1)].xyz-points[max(i-1,0)].xyz).normalized()
            u=t.cross(Vector(axis)).normalized()
            if old is not None:
                if old.dot(u)<0: u.negate()
                u=(old-t*old.dot(t)).normalized().lerp(u,.24).normalized()
            old=u
            v=u.cross(t)
            # Ease the last few millimetres into a bent round tip.
            center=p.xyz+v*.013*sin(f*pi)**2
            if path[0][2]>.19 and path[-1][1]<.48: center.y+=.021*f
            radius=max(.001,p.w)*(.94+.08*sin(f*pi))
            if i==len(points)-1:
                rows.append([center])
                break
            sweep_angle=.31*sin(4*f+phase)+.33*(f-.5)
            def section(a):
                h=a-sweep_angle
                k=1+.068*cos(4*h-.8)+.028*cos(7*h+.56)
                return center+radius*k*(u*cos(a)+v*min(.99,.37+.76*flat)*sin(a))
            rows.append([section(j*tau/sides) for j in range(sides)])
            # Two staggered, tapering brush marks drawn on the curved surface.
            # Their placement follows each lock through all camera headings.
            if shade not in ('HairShade','HairDeep'):
                for j in range(sides):
                    h=tau*j/sides-pi*.5-sweep_angle
                    f0=.47+.085*sin(phase)+.077*sin(2*h+phase)
                    broad=exp(-((f-f0)/.148)**2-((h+.25)/.29)**2)
                    fine=exp(-((f-f0+.061)/.10)**2-((h-.28)/.185)**2)
                    highlights[first+i*sides+j]=min(1.,1.22*broad+.96*fine)
        surface(head,shade,rows)
    return lock,highlights

def hair(head):
    # A cap, nape locks, sideburns, and swept forelocks with curved copper ridges.
    loft(head,'HairShade',[(.001,.217,.165,0,-.127),(.089,.331,.265,0,-.119),
                           (.258,.371,.316,0,-.084),(.414,.383,.358,0,-.04),
                           (.547,.353,.344,0,-.032),(.651,.253,.273,.021,-.033),
                           (.706,.084,.104,.047,-.039),(.724,0,0,.051,-.036)],24)
    lock,highlights=lock_brush(head)
    for s in [-1,1]:
        for i in range(4):
            a=.36+i*.353
            x,z=sin(a)*s,-cos(a)
            lock([(x*.24,.51,z*.27,.052),(x*.345,.371,z*.357,.126),
                  (x*.357,.173,z*.391,.098),(x*.36,.066,z*.423,.079),
                  (x*.398,.092+i*.013,z*.464,.001)],
                  ['Hair','HairShade','Hair','HairDeep'][i],(x,0,z),.74)
        lock([(s*.221,.479,.121,.104),(s*.308,.296,.127,.066),
              (s*.327,.161,.143,.038),(s*.33,.094,.17,0)],'HairShade',(s,0,.53),.71)
        lock([(s*.23,.548,.158,.091),(s*.334,.385,.124,.109),
              (s*.389,.267,.044,.081),(s*.445,.23,-.058,.040),
              (s*.471,.276,-.165,0)],'Hair',(s,0,.6),.72)
        lock([(s*.175,.551,.102,.104),(s*.302,.483,-.055,.15),
              (s*.374,.30,-.181,.101),(s*.434,.219,-.263,.066),
              (s*.473,.232,-.324,.031),(s*.48,.271,-.363,0)],'Hair',(s,.34,-.28))
        lock([(s*.115,.575,-.113,.081),(s*.221,.527,-.206,.116),
              (s*.28,.37,-.324,.101),(s*.325,.356,-.406,.039),
              (s*.322,.406,-.444,0)],'Hair',(s,.42,-.48))
        lock([(s*.05,.59,-.154,.1),(s*.115,.503,-.307,.134),
              (s*.097,.296,-.423,.101),(s*.2,.163,-.485,0)],'HairShade',(0,0,-1))
        lock([(s*.155,.562,.121,.067),(s*.29,.481,.123,.105),
              (s*.392,.354,.033,.080),(s*.464,.332,-.102,.052),
              (s*.514,.393,-.194,0)],'Hair',(s,.32,.2),.79)
        lock([(s*.138,.588,.094,.04),(s*.232,.492,.19,.099),
              (s*.34,.398,.158,.076),(s*.409,.367,.065,.044),
              (s*.474,.409,-.02,0)],'HairLight',(s,.32,.4),.76)
        lock([(s*.081,.54,-.085,.069),(s*.223,.485,-.216,.109),
              (s*.317,.392,-.274,.106),(s*.394,.337,-.36,.05),
              (s*.42,.373,-.401,0)],'Hair',(s,.53,-.52),.85)
        lock([(s*.23,.524,.064,.048),(s*.331,.454,-.036,.091),
              (s*.416,.399,-.15,.094),(s*.466,.376,-.227,.051),
              (s*.499,.407,-.281,0)],'Hair',(s,.48,-.18),.79)
        # Overlap the cap from the crown down to the two nape curls.
        lock([(s*.033,.673,-.112,.055),(s*.103,.58,-.306,.133),
              (s*.156,.437,-.4,.113),(s*.209,.32,-.448,.072),
              (s*.26,.301,-.485,.031),(s*.306,.33,-.491,0)],'Hair',(s*.38,.53,-1),.70)
        lock([(s*.121,.669,.048,.063),(s*.25,.599,-.114,.112),
              (s*.34,.481,-.224,.092),(s*.405,.438,-.308,.053),
              (s*.457,.481,-.348,0)],'Hair',(s,.65,-.5),.7)
    lock([(.011,.653,-.14,.052),(-.045,.566,-.333,.113),
          (-.055,.395,-.45,.078),(.015,.273,-.484,.043),
          (.105,.23,-.485,0)],'Hair',(0,.34,-1),.69)
    # From a raised crown part, the forelocks curve down around the brow.
    lock([(.166,.546,.205,.06),(.031,.454,.3,.097),(-.131,.442,.311,.080),
          (-.217,.355,.259,.056),(-.32,.256,.183,0)],'HairShade',(0,.04,1),.73)
    lock([(-.048,.515,.282,.082),(-.185,.437,.286,.096),
          (-.317,.34,.198,.069),(-.393,.333,.118,.036),(-.442,.37,.052,0)],'Hair',(-.54,.31,1),.78)
    lock([(.111,.559,.269,.049),(-.037,.496,.336,.099),
          (-.216,.432,.303,.084),(-.328,.388,.248,.052),
          (-.431,.431,.152,0)],'Hair',(-.28,.08,1),.7)
    lock([(.144,.571,.273,.031),(.029,.495,.374,.078),
          (-.074,.409,.379,.063),(-.163,.357,.349,.046),
          (-.243,.359,.314,.024),(-.286,.397,.277,0)],'Hair',(-.25,.35,1),.7)
    lock([(.145,.573,.272,.05),(.142,.474,.371,.072),(.084,.394,.398,.056),
          (.026,.313,.39,.03),(.042,.251,.367,0)],'Hair',(0,.28,1),.76)
    lock([(.137,.57,.214,.072),(.222,.469,.314,.085),(.273,.348,.284,.058),
          (.26,.251,.247,0)],'HairShade',(.25,.12,1),.85)
    lock([(.148,.583,.233,.028),(.253,.543,.313,.085),(.318,.431,.25,.078),
          (.359,.348,.215,.039),(.396,.344,.16,0)],'Hair',(.4,.4,1),.85)
    lock([(.089,.591,.264,.055),(-.053,.572,.314,.075),
          (-.187,.482,.282,.073),(-.291,.45,.247,.055),
          (-.372,.468,.221,0)],'Hair',(0,.67,1),.78)
    lock([(.127,.586,.223,.039),(.014,.656,.275,.101),(-.134,.616,.297,.107),
          (-.269,.509,.24,.089),(-.385,.453,.145,.059),
          (-.471,.481,.056,.026),(-.494,.523,.003,0)],'Hair',(-.79,.9,.7),.75)
    lock([(.155,.583,.197,.044),(.019,.665,.264,.067),(-.139,.703,.213,.077),
          (-.284,.626,.081,.078),(-.412,.57,-.061,.047),
          (-.48,.639,-.148,0)],'HairLight',(-.45,.95,.62),.83)
    # A lifted, narrower curl breaks the long sweep across the temple.
    lock([(-.038,.642,.276,.026),(-.148,.587,.347,.05),
          (-.226,.502,.346,.044),(-.27,.446,.325,.023),
          (-.312,.427,.286,0)],'HairRidge',(-.58,.52,.62),.82)
    lock([(.159,.634,.092,.024),(.09,.711,.067,.098),(-.084,.727,-.042,.08),
          (-.24,.683,-.191,.075),(-.325,.695,-.275,.04),
          (-.349,.733,-.31,0)],'Hair',(0,1,0),.84)
    lock([(.041,.626,.133,.02),(.206,.622,.102,.109),(.307,.568,-.028,.094),
          (.416,.51,-.224,0)],'Hair',(.68,1,.4))
    lock([(.157,.572,.192,.035),(.169,.718,.163,.069),(.07,.819,.122,.045),
          (-.071,.838,.074,.024),(-.14,.878,.021,0)],'Hair',(0,.2,1),.84)
    lock([(.15,.593,.174,.038),(.213,.708,.152,.033),(.217,.808,.128,.021),
          (.155,.876,.101,0)],'HairLight')
    return highlights

def buckle(parent, pos, wr, hr, size, color='Gold'):
    x,y,z=pos
    corners=[(-.8,-1),(.8,-1),(1,-.77),(1,.77),(.8,1),(-.8,1),(-1,.77),(-1,-.77),(-.8,-1)]
    sweep(parent,color,[(x+u*wr,y+v*hr,z,size) for u,v in corners],n=8,steps=1)
    sweep(parent,'Gilt',[(x-.3*wr,y,z+.004,.004),(x+.6*wr,y,z+.009,.009),
                         (x+wr,y,z+.003,.011)],n=8,steps=2)
    ell(parent,'Cordovan',(x-.28*wr,y,z-.007),(.015,.013,.008),n=8,m=4)

def running_stitch(parent, curve, count, shade='Seam', radius=.0035):
    # Short, inset lengths of thread follow the same seam as the fabric.
    for i in range(count):
        sweep(parent,shade,[(*curve((i+f)/count),r*radius)
                            for f,r in ((.04,0),(.18,1),(.54,1),(.72,0))],
              n=5,steps=1)

def gathered(parent, shade, profile, phase, n=24):
    # Vary fold height around the joint to avoid stacks of circular ridges.
    loops=[]
    for y,w,d,pleat,tilt in profile:
        loop=[]
        for i in range(n):
            a=tau*i/n
            crease=.7*sin(5*a+phase+2*y)+.3*cos(8*a-.78*phase-y)
            rise=tilt*(.67*cos(a+phase)+.33*sin(3*a+phase))
            loop.append(((w+pleat*crease)*cos(a),y+rise,(d+pleat*crease)*sin(a)))
        loops.append(loop)
    surface(parent,shade,loops)

def boots(body,s,label):
    hip=joint(body,'Leg'+label,(.185*s,.96,0))
    gathered(hip,'523823',[(-.52,.096,.102,0,0),(-.44,.13,.146,.005,0),
                           (-.382,.132,.149,.007,.027),(-.363,.153,.173,.009,.029),
                           (-.35,.155,.176,.012,.027),(-.327,.134,.153,.008,.021),
                           (-.312,.151,.166,.01,.018),(-.284,.161,.176,.012,.014),
                           (-.13,.168,.185,.007,0),(.097,.146,.16,0,0)],s*.95)
    knee=joint(hip,'Knee'+label,(0,-.386,0))
    ell(knee,'573c27',(0,.016,.03),(.128,.118,.131))
    cuff=joint(knee,'BootCuff'+label)
    gathered(cuff,'Hide',[(-.475,.12,.133,0,0),(-.388,.126,.142,.007,-.012),
                          (-.361,.142,.161,.005,.009),(-.343,.129,.145,.004,.012),
                          (-.321,.141,.159,.004,.008),(-.285,.13,.141,0,0),
                          (-.232,.143,.16,.003,0),(-.211,.133,.146,.004,-.016),
                          (-.19,.15,.164,.008,-.02),(-.117,.155,.166,.004,0),
                          (-.055,.154,.172,0,0)],-s*.52)
    # Rolled calf cuff and small studded ankle straps.
    gathered(cuff,'936343',[(-.158,.153,.173,0,0),(-.145,.176,.193,0,0),
                            (-.114,.178,.193,0,0),(-.072,.172,.188,.006,.018),
                            (.017,.166,.181,.004,.016),(.036,.153,.174,.003,.011)],s*.63)
    # A narrow folded lip breaks the join between leather and trouser.
    gathered(cuff,'Honey',[(.0,.166,.179,.005,.015),(.011,.17,.183,.004,.015),
                          (.03,.166,.18,.004,.012),(.039,.15,.172,.003,.011)],s*.63)
    loft(cuff,'ab7447',[(-.15,.171,.188,0,0),(-.142,.179,.197,0,0),
                        (-.12,.18,.197,0,0),(-.114,.175,.192,0,0)],24)
    running_stitch(cuff,lambda a:(.18*s*sin(pi*a),-.13,.197*cos(pi*a)),13,'Cream')
    loft(cuff,'Cordovan',[(-.322,.14,.164,0,.012),(-.314,.151,.173,0,.012),
                          (-.24,.153,.174,0,.009),(-.232,.143,.164,0,.009)])
    buckle(cuff,(s*.017,-.278,.188),.068,.041,.011)
    ell(cuff,'Gold',(.141*s,-.102,.119),(.015,.023,.018),n=8,m=6)
    ankle=joint(knee,'Foot'+label,(0,-.43,0))
    shoe=joint(ankle,'Boot'+label)
    loft(shoe,'Sole',[(-.14,.159,.247,0,.087),(-.133,.172,.267,0,.091),
                       (-.119,.175,.274,0,.092),(-.096,.175,.274,0,.092),(-.084,.166,.265,0,.09)],28)
    loft(shoe,'Honey',[(-.105,.173,.27,0,.092),(-.101,.178,.275,0,.092),
                        (-.082,.178,.275,0,.092),(-.076,.17,.268,0,.092)],28)
    running_stitch(shoe,lambda a:(.178*sin(tau*a),-.09,.092+.275*cos(tau*a)),32)
    loft(shoe,'60381f',[(-.082,.166,.264,0,.092),(-.066,.172,.268,0,.094),
                         (-.022,.174,.263,0,.098),(.013,.166,.256,0,.094),
                         (.049,.147,.228,0,.079),(.079,.123,.195,0,.055),
                         (.107,.116,.142,0,.006),(.14,.103,.124,0,0)],28)
    # The toe seam cuts across the vamp, just below the two ankle creases.
    seam=[(-.169,-.068,.161),(-.161,.001,.175),(-.125,.047,.208),
          (-.066,.07,.226),(0,.081,.232),(.066,.07,.226),(.125,.047,.208),
          (.161,.001,.175),(.169,-.068,.161)]
    sweep(shoe,'Hide',[(*p,.005) for p in seam],n=6,steps=2)
    for i in range(2):
        sweep(shoe,'97522b',[(-.095,.063+i*.024,.192-i*.043,.01),(0,.083+i*.022,.204-i*.043,.013),(.095,.063+i*.024,.192-i*.043,.01)],n=8,steps=2)
    sandals(knee,ankle,s,label)

def outfit(chest):
    loft(chest,'Skin',[(.443,.138,.14,0,0),(.78,.14,.139,0,0)])
    # A linen pullover with a plain neckline. This is a complete layer on its own.
    shirt=joint(chest,'Shirt')
    gathered(shirt,'Linen',[(-.124,.369,.257,.010,.013),(-.093,.367,.259,.012,.012),
                             (-.019,.341,.24,.014,.01),(.017,.332,.237,.008,.019),
                             (.046,.351,.254,.014,.022),(.068,.35,.251,.016,.023),
                             (.113,.319,.219,.011,.033),(.136,.33,.242,.014,.035),
                             (.17,.334,.246,.01,.038),(.205,.32,.235,.013,.04),
                             (.305,.338,.244,.009,.018),(.413,.362,.235,.006,.01),
                             (.492,.374,.223,.006,0),(.528,.31,.198,.003,0),
                             (.553,.211,.173,0,0),(.562,.155,.15,0,0),(.559,.128,.13,0,0)],.29,36)
    gathered(shirt,'Cream',[(-.13,.368,.257,.01,.013),(-.121,.374,.263,.01,.013),
                             (-.098,.372,.263,.01,.012),(-.09,.365,.257,.01,.012)],.29,36)
    # Plain linen finishes at the neck. Two wood buttons sit on a short
    # self-fabric placket.
    sweep(shirt,'Linen',[(0,.568,.172,.011),(0,.529,.2,.014),
                          (0,.487,.226,.013),(0,.43,.236,.012),
                          (0,.376,.239,0)],flat=.5,n=10)
    for y,z in [(.49,.234),(.42,.244)]:
        ell(shirt,'Walnut',(0,y,z),(.013,.013,.007),n=10,m=7)
    # A shared seat closes the gap between the separately animated thighs.
    gathered(chest,'523823',[(-.193,.247,.169,0,0),(-.138,.312,.204,.009,0),
                              (-.052,.32,.222,.007,0),(.044,.294,.202,0,0)],.1,28)
    doublet=joint(chest,'Doublet')
    # Leave room for the rigid backplate through the entire shoulder turn.
    gathered(doublet,'Linen',[(.019,.287,.196,.006,0),(.092,.296,.192,.008,0),
                             (.25,.306,.195,.008,.01),(.391,.342,.209,.006,.01),
                             (.436,.367,.228,.006,.012),(.493,.373,.216,.005,0),
                             (.521,.312,.181,0,0),(.548,.131,.131,0,0)],.28,32)
    # Raised linen stand under the breastplate.
    loft(doublet,'Linen',[(.456,.196,.178,0,.012),(.537,.193,.178,0,.015),
                        (.581,.178,.166,0,.017),(.615,.161,.147,0,.019),
                        (.626,.14,.133,0,.012)],32)
    loft(doublet,'Cream',[(.593,.174,.156,0,.017),(.602,.176,.158,0,.017),
                        (.615,.167,.152,0,.017),(.62,.157,.143,0,.017)],32)
    # The pleated skirt opens in a shallow centre vent. Keep enough room for
    # the animated thighs to move independently behind the sides.
    def skirt(t,a):
        fold=(.009+.026*t)*(.71*cos(8*a-.47*t)+.42*sin(12*a+.7*t))
        y=-.022-.252*t+.016*t*sin(5*a-.35)+.103*t*t*exp(-42*(1-cos(a)))
        return ((.297+.115*t+fold)*sin(a),y,(.216+.08*t+fold)*cos(a)+.009*t)
    angles=[-i*tau/48 for i in range(48)]
    for col,rows in [('Linen',[.931,.8,.58,.33,.13,0]),('TrimShade',[1,.977,.931])]:
        verts=[skirt(t,a) for t in rows for a in angles]
        faces=[]
        for row in range(len(rows)-1):
            for i in range(48):
                u=row*48+i
                v=row*48+(i+1)%48
                faces.append((u,u+48,v+48,v))
        poly(doublet,col,verts,faces)
    sweep(doublet,'Cream',[(*skirt(.944,a),.006) for a in angles+[0]],n=6,steps=1,axis=(0,1,0))
    sweep(doublet,'Seam',[(*skirt(t/10,0),.005) for t in range(1,11)],n=6,steps=1)
    for side in (-1,1):
        running_stitch(doublet,lambda f:skirt(.91,side*(.02+1.49*f)),14,'Seam',.0031)
    sweep(doublet,'Cream',[(.001,.08,.252,.01),(.001,.154,.237,.01),
                         (.001,.274,.251,.01),(.001,.395,.258,.009),(.001,.5,.206,.006)],n=6,flat=.55)
    for i in range(3):
        ell(doublet,'Antique',(.037,.13+.096*i,.246+i*.008),(.016,.016,.012),n=8,m=6)
    loft(doublet,'Hide',[(-.046,.323,.241,0,.01),(-.04,.33,.247,0,.01),
                       (.069,.328,.239,0,.01),(.079,.321,.231,0,.01)],32)
    buckle(doublet,(0,.013,.269),.088,.061,.015)
    for s in [-1,1]:
        for y,r in [(-.023,.247),(.053,.24)]:
            def belt_stitch(f):
                a=.34+f*1.11
                return (s*.33*sin(a),y,.01+r*cos(a))
            running_stitch(doublet,belt_stitch,9)
        for i in range(2):
            t=.49+i*.24
            ell(doublet,'Gold',(.327*s*sin(t),.008,.011+.248*cos(t)),(.012,.013,.017),n=8,m=6)
    # Cross-body map pouch.
    loft(doublet,'Hide',[(-.401,.074,.079,-.329,-.075),(-.377,.096,.117,-.329,-.074),
                       (-.125,.102,.135,-.318,-.047),(-.074,.099,.125,-.316,-.051)])
    loft(doublet,'Honey',[(-.195,.103,.127,-.328,-.044),(-.143,.106,.14,-.322,-.042),
                        (-.08,.104,.14,-.317,-.042),(-.046,.095,.13,-.317,-.042)])
    ell(doublet,'Gold',(-.396,-.162,.064),(.023,.025,.018),n=10,m=6)
    armor=joint(chest,'Armour')
    # Adjacent materials share the same edge positions, including at
    # the back. Intersecting shells can flicker along the narrow piping.
    bands=[('425775',[(.054,.319,.244,0,.014),(.145,.347,.269,0,.024)]),
           ('Antique',[(.145,.347,.269,0,.024),(.151,.353,.278,0,.024),
                       (.17,.354,.281,0,.024),(.176,.351,.278,0,.024)]),
           ('98b6c2',[(.176,.351,.278,0,.024),(.261,.368,.297,0,.032),
                      (.368,.382,.28,0,.028),(.379,.379,.278,0,.027)]),
           ('Antique',[(.379,.379,.278,0,.027),(.386,.386,.284,0,.026),
                       (.403,.377,.282,0,.021),(.411,.367,.272,0,.019),
                       (.409,.333,.218,0,.008)])]
    n=36
    for col,rows in bands:
        pts=[(w*cos(i*tau/n),y,z+d*sin(i*tau/n)) for y,w,d,x,z in rows for i in range(n)]
        faces=[]
        for j in range(len(rows)-1):
            for i in range(n):
                u=j*n+i
                v=j*n+(i+1)%n
                faces.append((u,u+n,v+n,v))
        poly(armor,col,pts,faces)
    # The plate hangs from the two leather shoulder straps.
    for s in [-1,1]:
        cast_path=[(s*.251,.346,.237,.046),(s*.256,.403,.215,.045),
                   (s*.264,.5,.165,.042),(s*.267,.558,.067,.042),
                   (s*.267,.554,-.082,.042),(s*.257,.47,-.169,.045),
                   (s*.25,.359,-.2,.046)]
        sweep(armor,'Hide',cast_path,n=12,steps=4,flat=.54,axis=(0,0,1))
        for direction in [-1,1]:
            ell(armor,'Gold',(s*.25,.369,.258 if direction>0 else -.22),(.024,.024,.014),
                (0,direction*s*.45,0),n=10,m=7)

def arms(chest,s,label):
    arm=joint(chest,'Arm'+label,(s*.35,.478,.021))
    gathered(arm,'Linen',[(-.22,.118,.131,0,0),(-.174,.128,.144,.009,0),
                           (-.155,.142,.153,.009,-.008),(-.135,.145,.159,.008,-.014),
                           (-.116,.142,.151,.008,-.021),(-.096,.148,.156,.008,-.022),
                           (-.064,.151,.153,.006,-.017),(.02,.127,.133,0,0),
                           (.053,.095,.104,0,0),(.068,.064,.074,0,0),(.074,.019,.025,0,0)],s*.46)
    gathered(arm,'Cream',[(-.225,.121,.133,.006,.014),(-.201,.138,.149,.006,.013),(-.171,.14,.145,.005,.011)],s*.76)
    gathered(arm,'Trim',[(-.218,.134,.144,.006,.014),(-.207,.14,.149,.006,.014)],s*.76)
    elbow=joint(arm,'Elbow'+label,(0,-.303,0))
    ell(elbow,'Skin',(0,-.045,0),(.104,.24,.11))
    gathered(elbow,'Cream',[(-.12,.102,.106,0,0),(-.064,.12,.126,.009,.009),
                             (-.043,.131,.134,.011,.018),(-.018,.106,.113,.007,.024),
                             (.012,.135,.14,.009,.022),(.038,.119,.132,.008,.015),
                             (.093,.116,.122,.007,0),(.146,.103,.114,.005,0)],s*1.25)
    loft(elbow,'Skin',[(-.356,.069,.07,0,.003),(-.303,.08,.082,0,.003),
                        (-.21,.087,.095,0,0),(-.145,.096,.105,0,0),(-.082,.10,.104,0,0)])
    bracer=joint(elbow,'Bracer'+label)
    # A flexible glove gauntlet under the stiff cuff covers the palm seam
    # through both the closed grip and the empty-hand poses.
    loft(bracer,'Honey',[(-.356,.081,.083,0,.005),(-.323,.09,.093,0,.004),
                          (-.30,.088,.094,0,.002),(-.284,.098,.101,0,0),
                          (-.274,.1,.104,0,0),(-.235,.092,.099,0,0)])
    loft(bracer,'42312a',[(-.268,.101,.11,0,0),(-.253,.112,.122,0,0),
                         (-.221,.11,.121,0,0),(-.15,.115,.128,0,0),
                         (-.098,.124,.137,0,0),(-.079,.127,.14,0,0),(-.071,.116,.129,0,0)])
    for y,r in [(-.249,.111),(-.107,.122)]:
        loft(bracer,'Antique',[(y-.013,r,r+.01,0,0),(y-.008,r+.004,r+.014,0,0),
                              (y+.007,r+.005,r+.016,0,0),(y+.012,r,r+.012,0,0)])
    running_stitch(bracer,lambda f:(s*.115*sin(f*pi),-.161,.129*cos(f*pi)),11)
    ell(bracer,'Gold',(.109*s,-.192,.048),(.015,.017,.014),n=8,m=6)
    hand=joint(elbow,'Hand'+label,(0,-.365,.008))
    glove(hand,s,label)
    if s==-1:
        ring=joint(hand,'Ring',(-.045,-.056,-.024))
        loft(ring,'Gold',[(-.013,.034,.033,0,0),(-.008,.038,.035,0,0),
                          (.009,.038,.035,0,0),(.014,.034,.033,0,0)],16)
        gem(ring,(-.036,.002,0),.019)
    else:
        staff=joint(hand,'Staff')
        staff.location=pivots['GripR'].location
        staff.rotation_euler=pivots['GripR'].rotation_euler
        loft(staff,'Walnut',[(-.548,.031,.031,0,0),(-.486,.043,.043,0,0),
                              (-.142,.042,.042,0,0),(.114,.042,.042,0,0),
                              (.546,.051,.051,0,0),(.769,.061,.061,0,0)],16)
        # Bind each end of the grip and leave the middle clear for the fingers.
        for y in (-.176,.123):
            loft(staff,'Cordovan',[(y,.043,.043,0,0),(y+.005,.049,.049,0,0),
                                    (y+.043,.049,.049,0,0),(y+.048,.043,.043,0,0)],14)
            loft(staff,'Antique',[(y+.018,.05,.05,0,0),(y+.029,.05,.05,0,0)],14)
        for y,r in [(-.521,.043),(.705,.064),(.755,.074)]:
            loft(staff,'Gold',[(y-.043,r*.79,r*.79,0,0),(y-.029,r,r,0,0),(y+.017,r,r,0,0),(y+.03,r*.86,r*.86,0,0)],14)
        loft(staff,'Antique',[(.697,.057,.057,0,0),(.789,.107,.107,0,0),(.82,.089,.089,0,0),(.875,.138,.138,0,0)],12)
        for a in range(4):
            def radial(p,h,r):
                return (p*cos(a*pi/2),h,p*sin(a*pi/2),r)
            sweep(staff,'Gold',[radial(.043,.714,.027),radial(.111,.761,.05),radial(.133,.809,.041),radial(.119,.87,.012)],n=10)
        gem(staff,(0,.96,0),.14)
        rim=[(.154*cos(i*tau/40),.96+.154*sin(i*tau/40),-.025,.023) for i in range(41)]
        sweep(staff,'Gold',rim,n=8,steps=1)

def rowan():
    body=joint(None,'Body')
    for s,l in [(-1,'L'),(1,'R')]: boots(body,s,l)
    chest=joint(body,'Chest',(0,1.1,0))
    outfit(chest)
    for s,l in [(-1,'L'),(1,'R')]: arms(chest,s,l)
    head=joint(chest,'Head',(0,.721,.032))
    face(head)
    highlights=hair(head)
    # Shorten the tunic and upper leg around the existing animated chest
    # pivot. Leave the planted soles, hand shapes and equipment grip intact.
    for label in 'LR':
        verts=pieces[pivots['Leg'+label]][0]
        verts[:]=[(x,y,z*.86) for x,y,z in verts]
    layers=[pivots[k] for k in ['Armour','Shirt','Doublet']]
    for pivot in [chest,*layers]:
        verts=pieces[pivot][0]
        verts[:]=[(x,y,z*.925-.064) for x,y,z in verts]
    for pivot in chest.children:
        if pivot not in layers: pivot.location.z=pivot.location.z*.925-.064
    return highlights
