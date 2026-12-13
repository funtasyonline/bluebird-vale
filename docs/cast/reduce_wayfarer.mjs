// Run by wayfarer_source.py. Preserve the painted atlas across UV seams.
import {readFileSync, writeFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';

const [, , library, dir, count] = process.argv;
const {MeshoptSimplifier: reducer} = await import(pathToFileURL(library));
await reducer.ready;
function load(file, type) {
    const data = readFileSync(dir + '/' + file);
    return new type(data.buffer, data.byteOffset, data.byteLength / 4);
}
const vertices = load('position.bin', Float32Array);
const uv = load('uv.bin', Float32Array);
const faces = load('faces.bin', Uint32Array);
const [indices, error] = reducer.simplifyWithAttributes(
    faces, vertices, 3, uv, 2, [.045, .045], null, Number(count) * 3, .018
);
console.log(dir.split(/[\\/]/).pop(), faces.length / 3, '->', indices.length / 3, 'triangles', error.toFixed(5));
writeFileSync(dir + '/simplified.bin', indices);
