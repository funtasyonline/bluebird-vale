"""Fit the original painted Meshy surfaces to Rowan's existing Y-up joints.

Run with Python (NumPy + SciPy) and Node (meshoptimizer). Only the owner's
unmodified cape-free-character.glb is required. The rough selections in v2
include fingers on the staff and portions of the shirt on other pieces.
"""
from pathlib import Path
import json
import struct
import subprocess
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def original(path, work):
    with path.open('rb') as source:
        assert source.read(4) == b'glTF'
        source.seek(12)
        size, = struct.unpack('<I', source.read(4))
        source.read(4)
        asset = json.loads(source.read(size))
        source.read(8)
        data = memoryview(source.read())

    def buffer(index):
        block = asset['bufferViews'][index]
        begin = block.get('byteOffset', 0)
        return data[begin:begin + block['byteLength']]

    def array(index):
        attr = asset['accessors'][index]
        dtype = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[attr['componentType']]
        return np.frombuffer(buffer(attr['bufferView']), dtype,
                             offset=attr.get('byteOffset', 0)).reshape(attr['count'], -1)

    part = asset['meshes'][0]['primitives'][0]
    pbr = asset['materials'][part['material']]['pbrMetallicRoughness']
    tex = asset['textures'][pbr['baseColorTexture']['index']]
    (work / 'paint.jpg').write_bytes(buffer(asset['images'][tex['source']]['bufferView']))
    return (array(part['attributes']['POSITION']), array(part['attributes']['TEXCOORD_0']),
            array(part['indices']).reshape(-1, 3))


def frame(right, forward):
    right = np.array(right, dtype=float)
    right /= np.linalg.norm(right)
    up = np.cross(forward, right)
    up /= np.linalg.norm(up)
    return np.stack([right, up, np.cross(right, up)], axis=1)


def largest(p, faces):
    # Weld across UV islands for connectivity only. Omit stray polygons from
    # the nearby satchel, the second boot and folds of the fused collar.
    _, ids = np.unique(p, axis=0, return_inverse=True)
    a, b, c = ids.reshape(-1)[faces].T
    graph = coo_matrix((np.ones(len(a)*2), (np.r_[a,b], np.r_[b,c])),
                       shape=(ids.max()+1,)*2)
    _, labels = connected_components(graph, directed=False)
    return faces[labels[a] == np.bincount(labels).argmax()]


def convert(source, work, library):
    work.mkdir(parents=True, exist_ok=True)
    p, uv, tris = original(source, work)
    if len(tris) != 1932338:
        raise ValueError('Expected the original cape-free-character.glb')
    x, y, z = p.T

    def part(name, mask, coords, target):
        folder = work / name
        folder.mkdir(exist_ok=True)
        ids, inverse = np.unique(tris[mask[tris].all(axis=1)], return_inverse=True)
        points = coords[ids].astype('<f4')
        faces = largest(points, inverse.reshape(-1, 3))
        points.tofile(folder / 'position.bin')
        uv[ids].tofile(folder / 'uv.bin')
        faces.astype('<u4').tofile(folder / 'faces.bin')
        subprocess.run(['node', str(Path(__file__).with_name('reduce_wayfarer.mjs')),
                        str(library.resolve()), str(folder), str(target)], check=True)
        ix, indices = np.unique(np.fromfile(folder/'simplified.bin', '<u4'), return_inverse=True)
        # Split UV corners, not surface normals. Blender receives a welded
        # mesh with per-loop UVs and can cap the actual open boundaries.
        vertices, mapping = np.unique(points[ix], axis=0, return_inverse=True)
        faces = mapping.reshape(-1)[indices].reshape(-1, 3)
        np.savez(work/(name+'.npz'), p=vertices, f=faces, uv=uv[ids[ix[indices]]].reshape(-1,2))

    # Neutralize the original three-quarter pose using the pupils and nose.
    head = (p-[-.02,.503,.120]) @ frame([1,.08,-.22],[.22,.04,1]) * 1.305
    head += [.004,.216,.296]
    h, d = head[:,1], head[:,2]
    cut = np.interp(d, [-.22,-.13,.07,.155], [-.091,-.002,-.002,-.115])
    part('portrait', (h>cut) & ~((x>.204)&(z>.14)) & (y>.26), head, 21600)

    # The near boot is complete and independent of the prop. Undo the stance
    # before separating its flexible ankle and knee, retaining the gold clasp.
    mid_x = np.interp(y, [-.804,-.462], [-.272,-.208])
    mid_z = np.interp(y, [-.804,-.462], [-.016,.029])
    boot = np.stack([x-mid_x, y+.800, z-mid_z], axis=1) @ frame([.925,0,.38],[-.38,0,.925])
    boot[:,0] = (boot[:,0]+.005)*1.17
    boot[:,2] *= 1.17
    boot[:,1] *= np.where(y<-.80, .95, 1.39)
    ankle = .018 - .066*boot[:,0]
    # The suede roll is fused into the pouch on one side and the other
    # leg on the other. Rebuild the roll above the leather in Blender.
    near = (x<-.058) & (boot[:,1]<.259-.131*boot[:,0])
    part('boot', near & (boot[:,1]<ankle), boot, 2650)
    part('cuff', near & (boot[:,1]>=ankle), boot-[0,.43,0], 3250)

    # Use the original jade and gold crown. End the cut inside the wood so
    # the new continuous grain passes cleanly through either hand pose.
    axis = np.array([.115,1,.36])
    axis /= np.linalg.norm(axis)
    wand = (p-[.382,.50,.344]) @ frame([1,-.115,0], np.cross([1,-.115,0],axis))
    wand = wand*1.13 + [0,.935,0]
    part('crown', (x>.209)&(z>.133)&(wand[:,1]>.568), wand, 3700)


if __name__ == '__main__':
    convert(*map(Path, sys.argv[1:]))
