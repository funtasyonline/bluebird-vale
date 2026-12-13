"""Rebuild the cape-free Wayfarer garments on Rowan's existing joint system.

    blender -b --factory-startup --python-exit-code 1 -P docs/cast/wayfarer_outfit.py

The Meshy sculpt has no underlying torso or complete sleeves behind its arm
straps. These fitted replacements leave the player's own hands and legs free
for every grip, shoe and walking pose. All measurements use Godot axes.
"""
from math import cos, sin, tau, tanh
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build as cast
from class_clothes import _strip


def _strap(p, path, width, shade='Hide', thickness=.019):
    # Keep the flat face of the strip pointing outwards as it bends over
    # the top of each shoulder and down the back of the shirt.
    path = cast.spline(path, 2)
    rows = []
    for i, point in enumerate(path):
        tangent = (path[min(i+1, len(path)-1)] - path[max(i-1, 0)]).normalized()
        normal = Vector((1, 0, 0)).cross(tangent).normalized()
        across = tangent.cross(normal)
        bevel = [(-.77, -1), (.77, -1), (1, -.54), (1, .54),
                 (.77, 1), (-.77, 1), (-1, .54), (-1, -.54)]
        rows.append([point + width*x*across + thickness*z*normal for x,z in bevel])
    cast.surface(p, shade, rows)


def _harness(p):
    # The two carrier straps meet a short bridge on either side of the
    # body. Give the leather a heavier, dark cut edge and raised centre.
    for side in (-1, 1):
        strap = [(.313,.08,.087), (.245,.17,.19), (.165,.286,.23),
                 (.19,.356,.206), (.245,.424,.135), (.255,.454,.01),
                 (.244,.43,-.123), (.18,.359,-.191), (.155,.286,-.226),
                 (.224,.157,-.195), (.309,.081,-.09)]
        path = [(side*x,y,z) for x,y,z in strap]
        _strap(p, path, .046, 'Cordovan')
        _strap(p, path, .035, '844422', .024)
        # A curved connection below the armpit leaves the sleeve a full
        # range of movement over the end of the strap.
        cast.sweep(p, 'Hide', [(side*x,y,z,.039) for x,y,z in [
            (.29,.11,.13),(.341,.084,.068),(.349,.082,-.049),(.303,.11,-.122)]],
            axis=(1,0,0), flat=.54, n=8)
    for face in (-1, 1):
        h = .287 if face == 1 else .29
        path = [(i*.042,h,.267*face-.032*face*(i/4)**2) for i in range(-4,5)]
        for width,depth,col in [(.042,.017,'Cordovan'),(.034,.022,'844422')]:
            cast.sweep(p,col,[(*pt,width) for pt in path],flat=depth/width,n=10,steps=1)
        for side in (-1, 1):
            loc = (side*.157,h,face*.251)
            rot = (0,side*face*.42,.2*side)
            cast.ell(p,'Hide',loc,(.064,.063,.021),rot,n=10,m=6)
            cast.ell(p,'Antique',(loc[0],h,face*.259),(.053,.051,.021),rot,n=10,m=5)
            cast.ell(p,'Gold',(side*.161,h,face*.279),(.022,.023,.012),rot,n=10,m=6)


def _waist(p):
    cast.loft(p,'Hide',[(-.111,.341,.26,0,.006),(-.103,.363,.278,0,.006),
                        (-.083,.365,.281,0,.006),(-.022,.354,.272,0,.006),
                        (.007,.357,.278,0,.006),(.015,.344,.255,0,.006)],32)
    cast.buckle(p,(0,-.05,.296),.089,.063,.018)
    for s in (-1,1):
        loop = [(s*x,y,z) for x,y,z in [(.219,-.134,.17),(.228,-.107,.228),
                (.227,-.049,.232),(.224,.008,.226),(.214,.027,.188)]]
        _strap(p,loop,.032,'844422',.023)
        for y in (-.086,-.012):
            def seam(t):
                angle = .32+1.03*t
                return (s*.364*sin(angle), y, .006+.282*cos(angle))
            cast.running_stitch(p,seam,9,'936343',.0038)


def _satchel(p):
    # The satchel is tucked behind the left hip to clear both the resting
    # hand and the closed book. Two loops carry it from the belt.
    for x in (-.336,-.266):
        _strap(p,[(x,-.217,-.271),(x,-.131,-.191),
                  (x,-.053,-.158),(x*.89,-.008,-.128)],.022,'844422',.023)
    cast.loft(p,'Hide',[(-.405,.052,.064,-.348,-.239),
                        (-.388,.106,.086,-.342,-.232),
                        (-.339,.125,.098,-.338,-.229),
                        (-.205,.121,.097,-.319,-.216),
                        (-.169,.092,.073,-.317,-.214)],18)
    cast.loft(p,'844422',[(-.289,.107,.082,-.345,-.259),
                          (-.262,.134,.106,-.339,-.243),
                          (-.206,.129,.113,-.324,-.227),
                          (-.174,.111,.089,-.317,-.216),
                          (-.161,.085,.066,-.314,-.207)],18)
    cast.ell(p,'Gold',(-.363,-.26,-.35),(.023,.023,.012),(0,.35,0),n=10,m=6)


def _tails(p):
    # Keep the pouch against the left tail through the whole stride.
    _satchel(p)
    p['satchel_vertices'] = len(cast.pieces[p][0])
    # Keep a narrow front vent open from the buckle to the hem. The angle
    # between the cut edges increases as the two tails fall away.
    def cloth(t, fraction, inset=0):
        gap = .012+.106*t
        a = -gap-fraction*(tau-2*gap)
        fold = t*(.011*cos(9*a+.8*t)+.008*sin(13*a-.4*t))
        h = -.073-.238*t+.012*t*cos(4*a-.21)+.009*t*sin(3*a-.6)
        return ((.34+.087*t+fold-inset)*sin(a),h,
                (.254+.056*t+fold-inset)*cos(a)+.007)
    def loop(t, inset=0):
        return [cloth(t,i/56,inset) for i in range(57)]
    _strip(p,'Linen',[loop(t) for t in (1,.939,.86,.65,.34,.13,0)],False)
    _strip(p,'Cream',[loop(1,.024),loop(1)],False)
    # A dark trouser facing prevents a view through the vent from above.
    _strip(p,'523823',[[(x,-.069-.234*t,.225+.052*t-.5*x*x) for x in (.081,0,-.081)]
                        for t in (1,.68,.34,0)],False)
    for side in (0,1):
        path = [(*cloth(i/8,side),.008) for i in range(9)]
        cast.sweep(p,'Cream',path,n=6,steps=1)
    cast.sweep(p,'Cream',[(*pos,.006) for pos in loop(.857)],axis=(0,1,0),n=6,steps=1)


def stride_hem(mesh):
    """Let the same two stride weights as the long robe drive the tails."""
    mesh.shape_key_add(name='Basis')
    for name, side in [('LeftStep',-1),('RightStep',1)]:
        key=mesh.shape_key_add(name=name,from_mix=False)
        for index, vertex in enumerate(key.data):
            x,back,h=vertex.co
            t=max(0,min(1,(-h-.103)/.20))
            # The torso translates across the planted leg as it turns.
            lateral=max(0,min(1,(-h-.075)/.102))
            if index < mesh.parent['satchel_vertices']:
                # Only the loops flex. The bag hangs from them as one unit.
                t=lateral=max(0,min(1,(-h-.039)/.12))
            vertex.co.x += lateral*(.044*x-side*.042)
            vertex.co.y += t*(.14*back-side*.08*tanh(7*x))
            vertex.co.z += t*(.008+.015*abs(x))


def _collar(p):
    # Front points turn out at the throat while the edge around the
    # nape stands up. The lining closes the collar from the camera above.
    half = [(0,.325,.253),(.054,.358,.239),(.086,.412,.202),
            (.105,.466,.17),(.129,.493,.143),(.162,.503,.102),
            (.192,.507,.03),(.182,.509,-.065),(.132,.508,-.133),
            (.068,.508,-.165),(0,.509,-.178)]
    path = [(-x,y,z) for x,y,z in half[:0:-1]] + half
    def course(fraction, k):
        return [(x*k,h-(h-min(h-.024,.414))*fraction,z*k)
                for x,h,z in reversed(path)]
    # A close-spaced bevel keeps the two cloth faces and rim continuous.
    _strip(p,'Linen',[course(1,.952),course(.15,1.016),course(.03,1.01),
                       course(0,.974),course(.04,.883),course(.17,.862),
                       course(1,.818)],False)


def wayfarer_tunic(p):
    # Loose blouse gathered above the waist. A narrow, open stand collar
    # frames the neck without changing any of the player's face geometry.
    cast.gathered(p,'Linen',[(-.078,.322,.243,.007,0),(.002,.326,.24,.007,.015),
        (.036,.346,.256,.01,.018),(.066,.339,.252,.013,.027),
        (.106,.328,.241,.012,.03),(.157,.335,.251,.011,.022),
        (.227,.343,.253,.006,.008),(.319,.363,.25,.004,0),
        (.384,.37,.216,.004,0),(.424,.303,.181,.003,0),
        (.448,.205,.158,0,0),(.451,.13,.131,0,0)],.24,36)
    _collar(p)
    cast.sweep(p,'Cream',[(.041,.003,.255,.008),(.041,.053,.263,.008),
               (.041,.106,.258,.008),(.041,.145,.26,.008),(.041,.214,.258,.008),
               (.041,.29,.25,.007)],flat=.9,n=7)
    for y,z in [(.05,.264),(.125,.258),(.201,.258)]:
        cast.ell(p,'Hide',(-.012,y,z),(.025,.024,.014),n=12,m=6)
        cast.ell(p,'936343',(-.012,y,z+.009),(.018,.017,.009),n=10,m=5)
    _harness(p)
    _waist(p)
    _tails(cast.joint(p,'Skirt'))

def wayfarer_sleeve(p):
    # One symmetric shoulder shell fits either Arm. Roll the cuff just
    # above the elbow, leaving the forearm free to move with the glove.
    cast.gathered(p,'Linen',[(-.293,.138,.148,.002,.008),(-.226,.161,.172,.006,.011),
        (-.17,.171,.185,.008,.01),(-.133,.162,.178,.005,.019),
        (-.092,.174,.184,.007,.014),(-.043,.166,.174,.004,.007),
        (.008,.149,.16,.002,0),(.053,.121,.131,.002,0),
        (.081,.073,.082,.002,0),(.091,.026,.029,0,0)],.49,24)
    cast.gathered(p,'Linen',[(-.326,.121,.135,.001,.012),
        (-.313,.16,.173,.003,.014),(-.288,.172,.183,.003,.009),
        (-.247,.168,.182,.004,.016),(-.24,.153,.162,.006,.009),
        (-.221,.172,.187,.004,.007),(-.199,.174,.19,.005,.013),
        (-.176,.165,.183,.005,.015),(-.17,.155,.166,.003,.015)],.42,24)
    # A raised seam with cross stitches from front to back.
    edge = [(-.151,.015,-.176),(-.1,.009,-.184),(-.047,0,-.174),
            (.008,0,-.159),(.057,.005,-.13),(.083,.008,-.077),(.091,.008,.0),
            (.083,.002,.079),(.053,0,.13),(.008,0,.16),(-.04,.003,.176),
            (-.09,.009,.184),(-.134,.014,.177)]
    cast.sweep(p,'Cream',[(x,h,z,.007) for h,x,z in edge],n=6,steps=2,axis=(1,0,0))
    for h,x,z in edge[1:-1]:
        cast.sweep(p,'936343',[(x-.027,h-.01,z*.98,0),(x-.015,h-.006,z,.0055),
                   (x,h+.001,z*1.025,.006),(x+.016,h+.007,z,.0055),
                   (x+.026,h+.009,z*.98,0)],n=5,steps=1)


def wayfarer_gloves(p):
    # A flexible inner cuff covers the wrist to the palm. The enclosing
    # bracer leaves a sliver of forearm between sleeve and bound top edge.
    def band(col, rows):
        cast.loft(p,col,[(h,r,r+.01,0,0) for h,r in rows],18)
    band('Honey',[(-.37,.076),(-.345,.088),(-.318,.09),(-.286,.097),
                  (-.266,.103),(-.207,.103)])
    band('42312a',[(-.312,.091),(-.293,.106),(-.271,.109),(-.208,.111),
                   (-.159,.119),(-.135,.125),(-.127,.111)])
    for y,r in [(-.291,.111),(-.143,.127)]:
        band('844422',[(y-.018,r-.009),(y-.013,r+.003),(y+.013,r+.004),(y+.018,r-.007)])
    # Bronze eyelets on both faces allow one shared asset on both hands.
    for s in (-1,1):
        ring = [(s*.117,-.216+.044*sin(tau*i/16),.044*cos(tau*i/16),.012)
                for i in range(17)]
        cast.sweep(p,'Gold',ring,n=7,steps=1,axis=(1,0,0))
    cast.ell(p,'Gold',(0,-.215,.123),(.012,.022,.009),n=8,m=5)


def main():
    if not bpy.app.background:
        raise RuntimeError('Run the Wayfarer garment build in background Blender.')
    cast.load_scripts()
    cast.OUT=HERE.parents[1]/'assets'/'gear'/'models'
    for make in (wayfarer_tunic, wayfarer_gloves, wayfarer_sleeve):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cast.scene=bpy.context.scene
        cast.start(make.__name__)
        make(cast.joint(None, make.__name__.title()))
        parts=cast.finish()
        if make==wayfarer_tunic:
            stride_hem(parts['Skirt'].children[0])
        cast.glaze('rowan',{})
        cast.paint_contact(cast.collection)
        cast.export(make.__name__)


if __name__=='__main__':
    main()
