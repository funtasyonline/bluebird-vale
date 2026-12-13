"""Build the independent wearable models using the cast's materials and scale."""
from pathlib import Path
import sys
import bpy

HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
import build as cast
from class_hats import diadem, helm
from class_clothes import robe, skirt, sleeve, jerkin, stride_folds
from class_gloves import soldier_gloves, diviner_gloves, trail_gloves, book_grip
from class_boots import soldier_boot, soldier_cuff, diviner_boot, diviner_cuff, trail_boot, trail_cuff
from math import cos, sin, pi, tau

def hat(p):
    # Soft tilted cap. The narrow band tucks into the forelocks and leaves
    # the eyes visible. All the rows follow the same asymmetric tilt.
    def loop(h,w,d,x,z,fold):
        row=[]
        for i in range(48):
            a=tau*i/48
            ripple=fold*(.64*cos(7*a-.42)+.36*cos(12*a+.7))
            row.append((x+(w+ripple)*cos(a),h-.066*w*cos(a)-.048*d*sin(a)+.31*ripple,
                        z+(d+ripple)*sin(a)))
        return row
    def fabric(col,rows):
        cast.surface(p,col,[loop(*r) for r in rows])
    fabric('TrimShade',[(.515,.442,.423,0,-.025,0),(.551,.49,.456,0,-.025,0),
                        (.62,.488,.459,0,-.029,0),(.65,.465,.438,0,-.024,0)])
    fabric('Gold',[(.537,.475,.449,0,-.025,0),(.546,.495,.46,0,-.025,0),
                   (.566,.495,.462,0,-.025,0),(.57,.479,.443,0,-.025,0)])
    fabric('Trim',[(.585,.437,.405,0,-.016,.003),(.609,.494,.47,-.009,-.014,.016),
                   (.653,.533,.511,-.022,-.021,.028),(.728,.539,.493,-.044,-.015,.027),
                   (.79,.482,.456,-.064,-.012,.012),(.857,.393,.386,-.076,-.015,.008),
                   (.92,.26,.259,-.079,-.024,.005),(.948,.12,.112,-.07,-.027,.002),
                   (.954,.009,.009,-.071,-.028,0)])
    # Piped welt below the soft crown. Fan the two plumes out clear
    # of the crown, leaving the jeweled clasp as their common anchor.
    edge=loop(.606,.498,.468,-.009,-.014,.013)
    cast.sweep(p,'TrimShade',[(*pt,.012) for pt in edge+[edge[0]]],n=8,steps=1,axis=(0,1,0))
    for i,shade in enumerate(['Cream','Linen']):
        def vane(t):
            return (-.377-(.397-.123*i)*t+.056*t*t,
                    .623+(.296+.211*i)*t-.094*t*t,
                    .379+.036*sin(t*pi)-(.247-.10*i)*t)
        pts=[(*vane(j/16),(.063+i*.016)*sin(pi*j/16)**.84) for j in range(17)]
        cast.sweep(p,shade,pts,axis=(-.69,0,.74),flat=.31,n=14,steps=2)
        shaft=[]
        for j in range(14):
            t=j/16
            x,y,z=vane(t)
            h=(.021+.005*i)*sin(pi*t)**.84
            shaft.append((x-.73*h,y,z+.73*h,.008*(1-.91*t)))
        cast.sweep(p,'Gold',shaft,n=6)
    for shade,x,y,z,w in [('Antique',-.373,.62,.377,.071),('Gold',-.385,.626,.389,.061),
                          ('Jade',-.403,.627,.407,.041)]:
        cast.ell(p,shade,(x,y,z),(w,w,.027),(0,-.78,0),n=18,m=10)

def necklace(p):
    for s in (-1,1):
        pts=[(s*.154,.487,-.045,.009),(s*.179,.46,.078,.01),
             (s*.154,.432,.177,.011),(s*.102,.348,.226,.011),
             (s*.056,.303,.253,.012),(0,.26,.267,.012)]
        cast.sweep(p,'Gold',pts,n=9)
        for j in (2,3,4):
            cast.ell(p,'Gilt',pts[j][:3],(.015,.015,.014),n=10,m=6)
    cast.ell(p,'Gold',(0,.264,.263),(.026,.028,.019),n=12,m=8)
    for shade,w,h,z in [('Antique',.073,.089,.264),('Gold',.067,.083,.279),('Jade',.049,.061,.297)]:
        rows=[(.185+h*y,w*k,.021*k,0,z) for y,k in
              [(-1,0),(-.84,.66),(-.54,.94),(-.23,1.),(.2,.83),(.72,.36),(1.,0)]]
        cast.loft(p,shade,rows,20)
    cast.ell(p,'Glint',(-.017,.192,.315),(.009,.011,.005),n=10,m=6)

def star(p,z,r):
    for i in range(4):
        a=i*pi/2
        cast.sweep(p,'Gilt',[(0,0,z,.008),(.31*r*sin(a),.31*r*cos(a),z+.005,.116*r),
                            (r*sin(a),r*cos(a),z,0)],n=8,flat=.5)
    cast.ell(p,'Gold',(0,0,z+.005),(r*.33,r*.33,.021))
    cast.ell(p,'Jade',(0,0,z+.019),(r*.233,r*.233,.019))

def shield(p):
    def disk(col,rings):
        # The face points down local +Z, toward the oncoming light.
        rows=[[(r*cos(i*tau/36),-r*sin(i*tau/36),z) for i in range(36)]
              if r else [(0,0,z)] for z,r in rings]
        cast.surface(p,col,rows)
    disk('Cordovan',[(-.063,.024),(-.048,.244),(-.013,.292),(.022,.288),(.038,.251)])
    disk('Gold',[(-.026,.286),(-.016,.3),(.009,.309),(.035,.303),(.05,.287),(.05,.255),(.032,.251)])
    disk('234a79',[(.035,.255),(.05,.261),(.079,.197),(.093,.092),(.094,0)])
    for i in range(12):
        a=i*tau/12
        cast.ell(p,'Gilt',(.279*cos(a),.279*sin(a),.051),(.014,.014,.011),n=10,m=6)
    for r,z in [(.24,.061),(.187,.083)]:
        cast.sweep(p,'Antique',[(r*cos(i*tau/36),r*sin(i*tau/36),z,.006) for i in range(37)],n=6,steps=1)
    star(p,.093,.181)

def book(p):
    # Curved page block, two bevelled leather boards and a rounded spine.
    def board(col,w,h,z,thick):
        rows=[]
        for offset,inset in [(-1,.009),(-.62,0),(.62,0),(1,.009)]:
            x,y=w-inset,h-inset
            corners=[(-x,-y+.019),(-x,y-.019),(-x+.019,y),(x-.019,y),
                     (x,y-.019),(x,-y+.019),(x-.019,-y),(-x+.019,-y)]
            rows.append([(u,v,z+thick*offset) for u,v in corners])
        cast.surface(p,col,rows)
    board('Cream',.139,.19,0,.051)
    for side in [-1,1]:
        board('621935',.155,.206,side*.061,.015)
        for inset in [.018,.03]:
            x,y=.155-inset,.206-inset
            cast.sweep(p,'Gold',[(u,v,side*.076,.0045) for u,v in
                       [(-x,0),(-x,y),(x,y),(x,-y),(-x,-y),(-x,0)]],steps=1,n=6)
        for sign in [-1,1]:
            cast.ell(p,'Gold',(.128*sign,.176*side,.077),(.021,.021,.006),n=10,m=6)
    cast.loft(p,'831e3e',[(-.207,.027,.062,-.146,0),(-.197,.035,.079,-.146,0),
                          (.197,.035,.079,-.146,0),(.207,.027,.062,-.146,0)])
    for y in [-.165,-.128,.128,.165]:
        cast.loft(p,'Gold',[(y-.007,.037,.082,-.146,0),(y+.007,.037,.082,-.146,0)],14)
    star(p,.081,.113)
    cast.sweep(p,'af3342',[(.041,-.161,.001,.017),(.041,-.217,.005,.017),
                          (.061,-.262,.016,.015)],flat=.21,n=8)

def dress_diviner(scene,parts):
    """Stage a fully equipped traveler after the unposed body export."""
    from mathutils import Euler
    cast.scene=scene
    cast.load_scripts()
    cast.start('accessories','Rowan • ')
    for layer in ('Doublet','Armour','RestL','BootL','BootR','BootCuffL','BootCuffR','BracerL','BracerR'):
        for obj in parts[layer].children_recursive:
            obj.hide_render=obj.hide_viewport=True
    for leg in ('LegL','LegR'):
        for obj in parts[leg].children:
            if obj.type=='MESH':
                obj.hide_render=obj.hide_viewport=True
    for make,anchor,position in [(diadem,'Head',(0,0,0)),(necklace,'Chest',(0,0,.062)),
                                 (robe,'Chest',(0,0,0)),(skirt,'Chest',(0,0,0)),
                                 (sleeve,'ArmL',(0,0,0)),(sleeve,'ArmR',(0,0,0))]:
        name=make.__name__.title()
        item=cast.joint(parts[anchor],name+anchor[-1] if make==sleeve else name,position)
        make(item)
    for side in 'LR':
        for make,bone in [(diviner_gloves,'Elbow'),(diviner_cuff,'Knee'),(diviner_boot,'Foot')]:
            make(cast.joint(parts[bone+side],make.__name__.title()+side))
    hand,socket=book_grip(parts['HandL'],book)
    parts['Ring'].parent=socket
    parts['Ring'].location=(0,0,0)
    cast.finish()
    for pivot in [hand,parts['GripR']]:
        pivot.children[0].data.materials[0]=cast.palette['fae7c5']
    cast.glaze('rowan',{})
    cast.studio_finishes()
    parts['ArmL'].rotation_euler=Euler((-.12,.21,0))
    parts['ElbowL'].rotation_euler.x=-.895
    for piece in parts['Ring'].children_recursive:
        piece.hide_render=piece.hide_viewport=False

def main():
    if not bpy.app.background:
        raise RuntimeError('Run the accessory build in background Blender.')
    cast.scene=bpy.context.scene
    cast.load_scripts()
    cast.OUT=HERE.parents[1]/'assets'/'gear'/'models'
    selected = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for make in (hat,necklace,shield,book,diadem,helm,robe,skirt,sleeve,jerkin,
                 soldier_gloves,diviner_gloves,trail_gloves,soldier_cuff,soldier_boot,
                 diviner_cuff,diviner_boot,trail_cuff,trail_boot):
        if selected and make.__name__ not in selected: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cast.scene=bpy.context.scene
        cast.start(make.__name__)
        if make==book:
            book_grip(cast.joint(None,'Folio'),make)
        else:
            make(cast.joint(None,make.__name__.title()))
        parts=cast.finish()
        if make==skirt:
            stride_folds(parts['Skirt'].children[0])
        cast.glaze('rowan',{})
        cast.paint_contact(cast.collection)
        cast.export(make.__name__)

if __name__=='__main__':
    main()
