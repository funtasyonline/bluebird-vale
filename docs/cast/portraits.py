"""Interchangeable portrait sculpts. Coordinates are relative to Rowan's Head."""
# Base / mid-shadow / deep / sunlit / ridge. Palette controls the relative
# value of the layers even when the player picks a custom hair dye.
HAIR_TONES = {
    'Kale':   ('242233','191627','15101e','393755','484560'),
    'Rose':   ('201d2b','151326','140f1c','3b3248','534260'),
    'Faith':  ('744335','522d25','361923','9c5b39','ae6542'),
    'Tarano': ('c4aa66','99723c','68432f','ebc577','f5d48b'),
    'Elias':  ('e6e1cf','aba2a2','625456','fff2dc','fff9ef'),
    'Lucee':  ('f3d493','ce914e','815027','ffe9ae','fff0ba'),
    'Hazel':  ('e9b861','b57a3e','73452b','ffda86','ffe292'),
    'Kilroy': ('231f28','1b1622','130e19','423140','573844'),
    'Teddy':  ('513427','37201c','241519','794833','85523b'),
    'Faye':   ('efc356','bf7833','83451f','ffdf74','ffeb8f'),
    'Ariel':  ('ae693e','803e28','512427','da8243','ef9b51'),
}
# Iris, lower iris, inner brow lift, smile width
EXPRESSION = {
    'Kale':   ('63442c','d89243',-.014,.92),
    'Rose':   ('67405a','ca7a84',.011,.89),
    'Faith':  ('304c54','67b2a4',.020,1.12),
    'Tarano': ('215749','5baf80',-.007,1.01),
    'Elias':  ('354070','739cd4',.017,.84),
    'Lucee':  ('2c6a6a','67d0ad',.021,1.06),
    'Hazel':  ('295e55','85b271',-.003,.93),
    'Kilroy': ('4f3767','a16a98',-.016,1.03),
    'Teddy':  ('65412d','e6a64d',.013,1.19),
    'Faye':   ('673855','e78494',.022,1.14),
    'Ariel':  ('315a70','63b7cf',.009,.98),
}
ELVES = ('Tarano','Elias','Lucee','Hazel')
DWARVES = ('Kilroy','Teddy','Faye','Ariel')
WOMEN = ('Rose','Faith','Lucee','Hazel','Faye','Ariel')

def portrait(head, name):
    dark,light,lift,smile=EXPRESSION[name]
    face(head,elf=name in ELVES,feminine=name in WOMEN,iris_colors=(dark,light),
         brow_lift=lift,smile_scale=smile,fullness=1.32 if name in DWARVES else 1.)
    lock,strokes=lock_brush(head,steps=4,sides=16)

    def strand(s,path,shade='Hair',axis=(0,.28,1),flat=.72):
        lock([(s*x,y,z,w) for x,y,z,w in path],shade,(axis[0]*s,*axis[1:]),flat)

    # A close cap under individually swept clumps. Keep the roots inside
    # the brow band on the three class hats.
    loft(head,'HairShade',[(.003,.222,.171,0,-.129),(.092,.325,.263,0,-.121),
         (.255,.362,.311,0,-.087),(.411,.371,.347,0,-.044),
         (.551,.343,.333,0,-.029),(.65,.254,.258,0,-.031),
         (.701,.099,.111,0,-.038),(.71,0,0,0,-.038)],32)
    part={'Kale':-.08,'Rose':.126,'Faith':0.,'Tarano':.142,'Elias':-.047,
          'Lucee':-.101,'Hazel':.142,'Kilroy':-.164,'Teddy':.05,'Faye':.066,'Ariel':-.105}[name]
    windswept=name in ('Kale','Tarano','Teddy')
    bob=name in ('Ariel','Hazel')
    # Trace curved sections from the crown over the occipital bone.
    # A change of sweep around the neck distinguishes cropped and long cuts.
    for j in range(-5,6):
        a=j*.279
        x,z=sin(a),-cos(a)
        side=1 if j>=0 else -1
        flick=.036*sin(5.1*a+.85)
        hem=.05+.058*abs(x)+flick
        reach=.416
        if bob: hem=-.057+flick
        if name=='Lucee': hem=-.109+flick
        if name=='Elias': hem=-.389+.264*abs(x)+flick
        if name=='Rose': hem=.128+.032*abs(x)
        if windswept: hem+=.075*abs(x)
        shade=['Hair','HairShade','Hair','Hair','HairLight'][(j+6)%5]
        tip=.46 if windswept else .332 if bob else .392
        skirt=.038 if windswept else -.075
        bend=.098*cos(1.8*a+.4)
        wave=-.07 if name=='Elias' else -.044
        lock([(part*.8,.65,.078,.043),
              (.194*x+part*.45+bend*.36,.618,.214*z,.105),
              (.337*x+part*.17+bend*.64,.477,.339*z-.027,.114),
              (.348*x+bend,.304,.373*z-.041,.095),
              (.356*x+wave,(hem+.274)*.5,reach*z-.021,.094),
              (.369*x+flick,hem,.427*z-.02,.062),
              (x*tip+side*.053,hem+skirt,z*tip-.041,0)],
              shade,(x,.22,z),.64)
    # Follow the curve of the skull with offset, overlapping secondary layers.
    # This breaks the vertical seams seen from behind at field scale.
    for j in range(-3,4):
        a=.353*j
        x,z=sin(a),-cos(a)
        lift=.025*sin(j*3.84)
        curl=.091 if windswept else .038
        root=.16*part
        lock([(root,.652,-.091,.032),
              (.213*x-.062,.57,z*.307,.092),
              (.314*x-.048,.429+lift,z*.415-.011,.092),
              (.374*x+.051,.317+lift,z*.454-.016,.068),
              (.395*x+.087,.235+lift,z*.455-.02,.039),
              (.408*x+.086+curl,.226+lift+curl,z*.462-.026,0)],
             ['Hair','HairShade','Hair','HairLight'][(j+4)%4],(x,.22,z),.61)
    # Temple curls stay forward of the ear. Leave the pointed ears visible.
    for s in (-1,1):
        fall=.126 if name not in WOMEN else .044
        if name=='Elias': fall=-.078
        if bob: fall=-.046
        strand(s,[(.198,.54,.168,.073),(.302,.384,.154,.09),
                  (.331,.256,.148,.069),(.333,.16,.152,.042),
                  (.334,fall,.181,0)],'HairShade',(1,.09,.5))
        strand(s,[(.089,.621,.186,.044),(.232,.539,.184,.108),
                  (.323,.41,.142,.097),(.365,.326,.085,.071),
                  (.41,.291,.017,.042),(.446,.32,-.066,0)],
                  'Hair',(.96,.43,.47))
        if windswept:
            for j in range(3):
                t=j*.088
                strand(s,[(.138,.577,.104-t,.064),(.27,.52-t*.44,.001-t,.103),
                        (.373,.42-t*.84,-.112-t,.096),(.43,.382-t,-.197-t,.053),
                        (.477+t*.05,.441-t,-.268-t,0)],
                        ['HairLight','Hair','HairShade'][j],(1,.48,-.21))
        if bob or name in ('Rose','Lucee','Elias'):
            strand(s,[(.237,.505,.193,.049),(.33,.384,.177,.064),
                     (.327,.237,.183,.047),(.305,.124,.216,.029),
                     (.33,fall-.017,.217,0)],'Hair',(.6,.12,.84))
    # Parted bangs. Follow the forehead over the brow, turning at the tips.
    def fringe(s, breadth, height, short=False):
        p=part*s
        w=.076 if short else .092
        strand(s,[(p,.55,.21,.062),(.081+p*.52,.479,.3,w),
                  (.166+p*.26,.402,.328,w*.91),(.243,.332,.267,w*.61),
                  (.304,.218+height,.204,0)],'HairShade',(.29,.1,1))
        strand(s,[(p,.593,.208,.037),(.04+p*.85,.517,.317,w*.97),
                  (.116+p*.48,.419,.36,w*.84),(.182+p*.34,.364+height,.34,w*.6),
                  (.209+breadth*.083,.311+height,.305,w*.31),
                  (.25+breadth*.089,.322+height,.242,0)],
                  'Hair',(.26,.32,1))
        strand(s,[(p,.612,.187,.039),(.086+p*.82,.572,.299,w*1.05),
                  (.211+p*.43,.463,.294,w*1.08),(.304,.399+height,.231,w*.76),
                  (.377,.371+height,.145,w*.48),(.417,.4+height,.042,0)],
                  'HairLight' if s*part<0 else 'Hair',(.42,.62,1))
        strand(s,[(p,.608,.155,.041),(.121+p*.64,.631,.188,.096),
                  (.247,.56,.148,.103),(.343,.497,.04,.074),
                  (.408,.481,-.081,.048),(.435,.516,-.151,0)],
                  'Hair',(.81,1,.14))

    def swoop(s,low,extent):
        p=part*s
        strand(s,[(p,.586,.191,.07),(p+.047,.524,.309,.084),
                  (.027,.44,.363,.079),(.145,.396+low,.353,.074),
                  (.235,.372+low,.309,.043),(.306,.413+low,.242,0)],'Hair',(.18,.32,1))
        strand(s,[(p,.591,.165,.047),(-.051,.605,.298,.114),
                  (.116,.555,.327,.1),(.257,.48,.271,.095),
                  (.361,.451,.166,.061),(.412+extent,.508,.075,0)],
                  'HairLight',(.55,.79,.75))
        strand(s,[(p,.573,.194,.036),(p+.061,.504,.345,.061),
                  (p+.091,.402,.388,.05),(p+.121,.324+low,.382,.031),
                  (p+.104,.251+low,.349,0)],'Hair',(.08,.31,.94))
        strand(s,[(p*.87,.59,.221,.028),(-.024,.548,.357,.051),
                  (.142,.459,.388,.057),(.228,.44,.349,.036),
                  (.293,.464,.282,0)],'HairRidge',(.23,.53,1))

    def bangs(count,curve):
        for i in range(count):
            t=2*i/(count-1)-1
            h=.298+.038*t*t+.029*sin(i*2.61)+curve*t
            x=.299*t
            lock([(part,.607,.173,.056),(.62*x+.4*part,.536,.313-.08*t*t,.098),
                  (.9*x,.432,.349-.111*t*t,.082),
                  (x+.024,h+.042,.339-.133*t*t,.055),
                  (x+.043,h,.303-.118*t*t,0)],
                  'HairLight' if i==1 else 'Hair',(.45*t,.27,1),.79)

    def crest(s,rise,reach):
        for j in range(3):
            dy=rise-.053*j
            z=.166-j*.142
            strand(s,[(-.152,.587,z,.055),(-.08,.685,z+.053,.096),
                    (.081,.706+dy,z,.091),(.215,.665+dy,z-.071,.073),
                    (.308,.643+dy,z-.137,.042),
                    (.343+reach,.715+dy,z-.225,0)],
                   ['Hair','HairLight','Hair'][j],(.21,1,.51))
    direction=-1 if part>0 else 1
    for s in (-1,1):
        fringe(s, .5 if windswept else .17, .029 if s*part<0 else -.013,s*part>0)
    if name in ('Faith','Faye','Kilroy','Ariel'):
        bangs(6 if name=='Faith' else 5,{'Faith':0.,'Faye':.019,'Kilroy':.039,'Ariel':-.024}[name])
    elif name!='Elias':
        swoop(direction,.026 if name in ('Rose','Kale') else -.009,.044 if windswept else .005)
    if windswept:
        crest(direction,{'Kale':.079,'Teddy':.037,'Tarano':.004}[name],.063)
    else:
        crest(direction,-.073,-.046)
    details(head,name,strand,lock)
    return strokes

def details(head,name,strand,lock):
    # Hairpins and ribbons belong to the haircut, below the helmet band.
    def flower(s,x,y,z,petal='fff2c5'):
        for j in range(5):
            a=j*tau/5
            ell(head,petal,(s*(x+.043*cos(a)),y+.043*sin(a),z-.014*cos(a)),
                (.036,.033,.021),(.13,s*.38,a),n=12,m=7)
        ell(head,'Gold',(s*x,y,z+.019),(.034,.033,.028))
        ell(head,'Gilt',(s*(x-.009),y+.008,z+.044),(.009,.009,.007),n=8,m=5)

    def tie(s,x,y,z,r):
        ell(head,'992f35',(x*s,y,z),(r,r*.85,r*.94))
        for k in (-1,1):
            strand(s,[(x,y,z+.01,.019),(x+k*.062,y-.029,z+.035,.027),
                      (x+k*.093,y-.107,z+.064,.024),(x+k*.101,y-.14,z+.045,0)],
                      'bb3936',(.24,.4,1),.20)
        ell(head,'Gold',(x*s,y,z+.93*r),(.032,.032,.017))

    def plait(s,x,y,z,run,drop,size):
        # Two ribbons cross alternately over and under the third.
        for k in range(3):
            path=[]
            for j in range(25):
                u=j/24
                a=4*pi*u+tau*k/3
                r=size*(1-.38*u)
                path.append((x+run*u+r*.47*cos(a),y-drop*u+r*.28*cos(a),
                             z+.126*u+r*.411*sin(2*a),r*.587))
            path.append((x+run,y-drop-.027,z+.126,0))
            strand(s,path,['Hair','HairLight','HairShade'][k],(.53,0,1),.85)
        tie(s,x+run,y-drop,z+.126,size*.731)
        for k in (-1,1):
            strand(s,[(x+run,y-drop,z+.113,.034),
                      (x+run+.043+k*.018,y-drop-.082,z+.147,.052),
                      (x+run+.072+k*.046,y-drop-.146,z+.201,.023),
                      (x+run+.084+k*.062,y-drop-.161,z+.243,0)],
                      'Hair' if k==-1 else 'HairLight')

    if name=='Kale':
        # Twin swept points with a narrow plum ridge.
        for s in (-1,1):
            strand(s,[(.08,.545,.052,.074),(.218,.647,.086,.092),
                      (.303,.728,.034,.065),(.339,.812,-.034,0)],'Hair',(.6,.76,.5))
        strand(1,[(-.078,.643,.157,.056),(.036,.726,.18,.084),
                 (.142,.822,.114,.044),(.237,.879,.018,0)],'HairLight')
    elif name=='Tarano':
        strand(-1,[(.14,.53,.238,.038),(.226,.413,.311,.057),
                  (.274,.275,.282,.038),(.283,.134,.238,.026),(.323,.069,.204,0)],'HairLight')
        strand(-1,[(-.083,.592,.137,.052),(.042,.697,.078,.073),
                   (.226,.765,.021,.041),(.337,.769,-.081,0)])
    elif name=='Rose':
        # A low, knotted tail sweeps sideways and clears the back of the tunic.
        tie(1,.174,.241,-.422,.125)
        for j in range(7):
            a=j*tau/7
            x,z=.1*sin(a),.088*cos(a)
            strand(1,[(.166,.256,-.373,.052),(.246+x*.73,.201,-.48+z,.083),
                     (.341+x,.081,-.533+z,.102),(.404+x,-.105,-.517+z,.086),
                     (.451+x,-.255+.043*sin(a),-.444+z,.068),
                     (.526+x*.78,-.331+.063*sin(a),-.326+z,.036),
                     (.584+x*.67,-.313+.063*sin(a),-.237+z,0)],
                  ['Hair','HairLight','Hair','HairShade'][j%4],(.72,.32,-.68))
        flower(-1,.341,.322,.209,'c1324e')
    elif name=='Faith':
        for s in (-1,1):
            plait(s,.297,.235,-.145,.254,.44,.12)
            flower(s,.394,.152,-.021,'c53530')
    elif name=='Elias':
        for s in (-1,1):
            # Soft curtain fringe and long, tucked ends.
            strand(s,[(.036,.629,.204,.033),(.096,.538,.322,.089),
                    (.21,.414,.312,.074),(.286,.241,.244,.046),
                    (.315,.066,.216,.039),(.271,-.086,.26,0)],'HairLight',(.5,.13,1))
            strand(s,[(.139,.598,-.135,.051),(.277,.44,-.234,.101),
                      (.289,.248,-.315,.091),(.221,.219,-.392,.068),
                      (.008,.251,-.473,0)],'Hair',(s,.6,-.8))
        ell(head,'Antique',(0,.185,-.493),(.114,.067,.057))
        ell(head,'Jade',(0,.185,-.543),(.049,.043,.026))
    elif name=='Lucee':
        for s in (-1,1):
            for j in range(3):
                # Spiral ringlets open outward as they reach the shoulders.
                x=.368-.083*j
                z=-.108-.109*j
                path=[(.18,.546,-.03,.057),(.266,.449,z,.103)]
                for k in range(19):
                    a=k*pi/4.9+.93*j
                    path.append((x+.062*sin(a),.346-.029*k-.032*j,
                                 z+.08*cos(a),.104-.002*k))
                path[-1]=(*path[-1][:3],0)
                strand(s,path,['HairLight','Hair','HairShade'][j],(1,0,.18))
            flower(s,.365,.299,.228)
    elif name=='Hazel':
        plait(-1,.34,.207,-.17,.124,.274,.078)
        for j in range(2):
            strand(1,[(-.17,.579,.223,.032),(-.018,.495,.358,.068),
                     (.138,.418-j*.059,.381,.058),(.262,.355-j*.068,.294,.035),
                     (.295,.255-j*.045,.198,0)],'Hair' if j else 'HairLight')
        flower(-1,.35,.298,.221,'77aa9a')
    elif name=='Kilroy':
        # Brushed quiff above the heavy, off-centre fringe.
        for j in range(3):
            h=.039*j
            strand(1,[(-.222,.48,.177,.038),(-.171,.591+h,.271-h,.081),
                     (-.06,.643+h,.304-h,.079),(.079,.634+h,.28-h,.057),
                     (.161,.679+h,.211-h,0)],'Hair' if j!=1 else 'HairLight')
        for s in (-1,1):
            strand(s,[(.251,.405,.131,.061),(.333,.284,.129,.079),
                      (.338,.163,.152,.051),(.314,.062,.176,0)],'Hair')
    elif name=='Teddy':
        for j in range(3):
            x=.097*j
            strand(1,[(-.19+x,.519,.145,.042),(-.109+x,.615,.205,.078),
                     (.026+x,.705,.196,.084),(.124+x,.739,.135,.064),
                     (.182+x,.753,.062,.035),(.211+x,.808,-.011,0)],
                     'HairLight' if j==1 else 'Hair',(.45,.55,1))
        for s in (-1,1):
            strand(s,[(.231,.472,.205,.042),(.363,.396,.138,.104),
                      (.46,.406,-.001,.079),(.563,.371,-.108,0)])
    elif name=='Faye':
        for s in (-1,1):
            tie(s,.373,.319,-.136,.092)
            for j in range(6):
                a=tau*j/6
                x,z=.09*sin(a),.089*cos(a)
                strand(s,[(.333,.309,-.153,.029),(.478+x*.48,.347,-.163+z*.8,.078),
                         (.564+x,.291,-.117+z,.1),(.615+x,.149,-.056+z,.092),
                         (.62+x*.97,.022,.043+z,.066),
                         (.697+x*.78,-.05+.073*sin(a),.079+z,.042),
                         (.744+x*.6,.008+.06*sin(a),.042+z,0)],
                       ['HairLight','Hair','Hair','HairShade','Hair','HairLight'][j],(.74,.32,.69))
            flower(s,.42,.317,.054,'b8393d')
    elif name=='Ariel':
        for s in (-1,1):
            for j in range(3):
                z=.096-.151*j
                strand(s,[(.169,.593,.032,.04),(.304,.506,z,.112),
                        (.368,.328,z,.106),(.397,.169,z,.097),
                        (.373,.025,z+.027,.078),(.286,-.038,z+.061,.055),
                        (.228,-.007,z+.088,0)],'HairLight' if j==0 else 'Hair',(1,.05,.45))
        for y in (.328,.382):
            sweep(head,'Gold',[(.252,y+.036,.315,.008),(.312,y,.282,.015),
                 (.37,y-.027,.213,.009)],n=10)
