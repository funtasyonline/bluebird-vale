"""Reusable cast finishes, with a compact color wash for the live game."""
# roughness, metallic, scale along object XYZ, relief depth, color modulation
FINISHES = {
    'Skin': (.54,0,(41,41,41),.00035,.028),
    'Hair': (.48,0,(36,16,14),.0014,.23),
    'Cloth': (.76,0,(96,96,67),.0021,.15),
    'Leather': (.54,0,(51,51,64),.003,.215),
    'Gold': (.38,.72,(24,24,24),.0013,.18),
    'Wood': (.49,0,(49,49,4),.002,.29),
    'Gemstone': (.135,.18,(5,5,5),0,.27),
    'Fur': (.72,0,(63,52,37),.00115,.07),
    'Slime': (.235,0,(4,4,3),0,.067)
}

def finish_key(kind, key):
    if key.startswith('Skin'): return 'Skin'
    if key.startswith('Hair'): return 'Hair'
    if key.startswith('Trim') or key in ('Linen','Cream','Seam','523823','573c27','44377c','6555a8','291f51'): return 'Cloth'
    if key in ('Gold','Gilt','Antique','865028'): return 'Gold'
    if key == 'Walnut': return 'Wood'
    if key in ('Jade','Droplet'): return 'Gemstone'
    if key == 'Dew': return 'Slime'
    if key in ('Honey','Hide','Cordovan','Sole','936343','60381f','97522b','ab7447','42312a'): return 'Leather'
    if kind in ('fox','hare') and key in ('fff0d3','e86805','dc9b63','422018','542b20','46211b','381918','efb377','e86706','ffc19a'): return 'Fur'
    return None

def glaze(kind,highlights,hair_warmth=1.):
    for key,mat in palette.items():
        style=finish_key(kind,key)
        if not style: continue
        mat['Finish']=style
        bs=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
        rough,metal=FINISHES[style][:2]
        bs.inputs['Roughness'].default_value=rough
        bs.inputs['Metallic'].default_value=metal
    # One RGB multiplier per vertex. A warm cheek stain and directional fur wash
    # are retained when the more expensive studio shader is removed for the GLB.
    for obj in collection.objects:
        if obj.type!='MESH': continue
        mesh=obj.data
        if not any(m.get('Finish') in ('Skin','Fur','Slime','Hair') for m in mesh.materials): continue
        layer=mesh.color_attributes.new(name='Wash',type='FLOAT_COLOR',domain='POINT')
        washes=[(1.,1.,1.,1.)]*len(mesh.vertices)
        for face in mesh.polygons:
            mat=mesh.materials[face.material_index]
            style=mat.get('Finish')
            if style not in ('Skin','Fur','Slime','Hair'): continue
            for i in face.vertices:
                x,negz,y=mesh.vertices[i].co
                if style=='Skin' and obj.parent==pivots.get('Head'):
                    cheeks=exp(-((abs(x)-.18)/.092)**2-((y-.10)/.059)**2)
                    nose=exp(-(x/.044)**2-((y-.11)/.034)**2)
                    tint=min(1.,cheeks+.65*nose) if negz<-.15 else 0
                    washes[i]=(1.,1.-.18*tint,1.-.20*tint,1.)
                elif style=='Fur':
                    factor=max(0.,min(1.,.57+y*1.22))
                    if obj.parent==pivots.get('Tail'): factor=min(1.,max(0.,y))
                    washes[i]=(.60+.40*factor,.40+.60*factor,.45+.55*factor,1.)
                elif style=='Hair':
                    f=min(1.,max(0.,y*1.35+.05))
                    mark=highlights.get(i,0.) if obj.parent==pivots.get('Head') else 0.
                    # RGB is the studio tint. Inverse alpha carries the brushwork to Godot.
                    # Fair and silver hair needs a cooler reflected light at the nape.
                    shade=(1.-f)*hair_warmth
                    washes[i]=(.57+.43*f+.71*mark,1.-.55*shade+.85*mark,1.-.56*shade+.47*mark,1.-mark)
                elif style=='Slime':
                    k=min(1.,y/.61)
                    washes[i]=(.68+.32*k,.55+.45*k,.64+.36*k,1.)
        layer.data.foreach_set('color',[c for wash in washes for c in wash])

def studio_finishes():
    for mat in palette.values():
        style=mat.get('Finish')
        if not style: continue
        rough,metal,spacing,depth,tone=FINISHES[style]
        nodes,link=mat.node_tree.nodes,mat.node_tree.links.new
        bs=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
        rgb=tuple(mat.diffuse_color[:3])
        def node(name,x,y):
            n=nodes.new('ShaderNode'+name)
            n.location=(x,y)
            return n
        coord=node('TexCoord',-1360,160)
        size=node('VectorMath',-1150,160)
        size.operation='MULTIPLY'
        size.inputs[1].default_value=spacing
        link(coord.outputs['Object'],size.inputs[0])
        noise=node('TexNoise',-940,160)
        noise.label=style+' grain'
        noise.inputs['Scale'].default_value=1
        noise.inputs['Detail'].default_value=2.5
        link(size.outputs[0],noise.inputs['Vector'])
        ramp=node('ValToRGB',-705,225)
        ramp.label=style+' • pigment'
        for stop,pos,strength in zip(ramp.color_ramp.elements,(.18,.82),(1-tone,1+tone)):
            stop.position=pos
            stop.color=tuple(v*strength for v in rgb)+(1.,)
        link(noise.outputs['Fac'],ramp.inputs[0])
        base=ramp.outputs['Color']
        if style in ('Skin','Hair','Fur','Slime'):
            wash=node('VertexColor',-682,-75)
            wash.layer_name='Wash'
            mix=node('MixRGB',-364,196)
            mix.blend_type='MULTIPLY'
            mix.inputs[0].default_value=1.
            link(base,mix.inputs[1])
            link(wash.outputs['Color'],mix.inputs[2])
            base=mix.outputs[0]
        # A soft occlusion wash keeps the small seams readable on pale cloth
        # and the undersides of the jaw, muzzle and forelocks.
        if style in ('Fur','Cloth','Leather','Hair','Skin'):
            ao=node('AmbientOcclusion',-94,-103)
            ao.inputs['Distance'].default_value=.16
            ao.samples=6
            ao.label='Soft creases'
            deepen=node('MixRGB',116,180)
            deepen.blend_type='MULTIPLY'
            deepen.inputs[0].default_value=.53 if style!='Skin' else .25
            link(base,deepen.inputs[1])
            link(ao.outputs['AO'],deepen.inputs[2])
            base=deepen.outputs[0]
        bs.location=(387,135)
        next(n for n in nodes if n.type=='OUTPUT_MATERIAL').location=(728,143)
        link(base,bs.inputs['Base Color'])
        if depth:
            bump=node('Bump',-360,-143)
            bump.inputs['Strength'].default_value=.36
            bump.inputs['Distance'].default_value=depth
            link(noise.outputs['Fac'],bump.inputs['Height'])
            link(bump.outputs[0],bs.inputs['Normal'])
        if style in ('Leather','Gold','Wood'):
            mottled=node('MapRange',-689,-356)
            mottled.inputs['To Min'].default_value=rough-.12
            mottled.inputs['To Max'].default_value=rough+.12
            link(noise.outputs['Fac'],mottled.inputs[0])
            link(mottled.outputs[0],bs.inputs['Roughness'])
        if style in ('Fur','Cloth','Hair'):
            bs.inputs['Sheen Weight'].default_value={'Fur':.135,'Cloth':.09,'Hair':.03}[style]
            bs.inputs['Sheen Tint'].default_value=tuple(v**.6 for v in rgb)+(1.,)
        if style=='Hair':
            # Preserve the painted copper crests under the studio softboxes.
            bs.inputs['Specular IOR Level'].default_value=.27
            bs.inputs['Specular Tint'].default_value=(1.,.72,.49,1.)
        if style in ('Skin','Slime'):
            bs.inputs['Subsurface Weight'].default_value=.085 if style=='Skin' else .20
            bs.inputs['Subsurface Scale'].default_value=.045 if style=='Skin' else .14
        if style in ('Gemstone','Slime'):
            bs.inputs['Coat Weight'].default_value=.42 if style=='Gemstone' else .24
            bs.inputs['Coat Roughness'].default_value=.10 if style=='Gemstone' else .21
            bs.inputs['IOR'].default_value=1.46 if style=='Gemstone' else 1.34
            bs.inputs['Transmission Weight'].default_value=.41 if style=='Gemstone' else .14
            bs.inputs['Emission Strength'].default_value=.06 if style=='Gemstone' else 0.
