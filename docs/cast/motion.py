"""Presentation-only loop for the Blender file. Godot drives the same pivots in play."""
def animate(scene, actors, unarmed=False):
    scene.render.fps=24
    scene.frame_start=1
    scene.frame_end=192
    for kind,parts in actors.items():
        body=parts['Body']
        start_angle=body.rotation_euler.z
        size=body.scale.x
        def key(name, prop, index, val):
            obj=parts[name]
            getattr(obj,prop)[index]=val
            obj.keyframe_insert(data_path=prop,index=index,frame=frame)
        for frame in range(1,194,3):
            t=(frame-1)/192
            phase=t*tau
            turn=max(0,min(1,(t-.125)/.75))
            angle=start_angle+tau*(turn*turn*(3-2*turn))
            key('Body','rotation_euler',2,angle)
            if kind=='rowan':
                key('Chest','location',2,1.1+.012*sin(phase*3))
                key('Head','rotation_euler',2,.052+.107*sin(phase*2))
                key('Head','rotation_euler',0,-.158+.021*sin(phase*3))
                key('ElbowR','rotation_euler',0,(-.31 if unarmed else -.665)+.044*sin(phase*3))
            elif kind=='slime':
                b=sin(phase*4)
                key('Body','location',2,.154*max(0,b)**2)
                for i,ratio in enumerate([-.048,-.048,.104]):
                    key('Body','scale',i,size*(1+ratio*b))
            else:
                fox=kind=='fox'
                hop=max(0,sin(phase*2))**10 if not fox else 0.
                key('Body','location',2,.088*hop)
                key('Chest','location',2,.523+.013*sin(phase*4))
                key('Head','rotation_euler',0,-.18+.059*sin(phase*3))
                key('Head','rotation_euler',2,-.08+.173*sin(phase*2))
                key('Tail','rotation_euler',1,.22+.33*sin(phase*5))
                key('Tail','rotation_euler',0,-.96+.076*sin(phase*3))
                for i,name in enumerate(('EarL','EarR')):
                    key(name,'rotation_euler',0,(-.21 if fox else -.475-.05*i)-.31*hop+.107*sin(phase*4+i*.6))
                    key(name,'rotation_euler',1,(2*i-1)*((.27 if fox else .218)+.128*max(0,sin(phase*5+i))**6))
        for moment in {'rowan':(26,122),'fox':(19,146),'hare':(39,161),'slime':(13,148)}[kind]:
            for frame,factor in [(moment-2,1.),(moment,.16),(moment+1,.15),(moment+3,1.)]:
                key('Eyes','scale',2,factor)
    scene.frame_set(1)
