// Makes a model lighter for the browser: node slim.mjs <ratio> <error> <file...>   (changes the files, so give it copies)
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { weld, simplify } from '@gltf-transform/functions';
import { MeshoptSimplifier } from 'meshoptimizer';
await MeshoptSimplifier.ready;
const [,, r, e, ...files] = process.argv;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
for (const f of files) {
  const d = await io.read(f);
  await d.transform(weld(), simplify({ simplifier: MeshoptSimplifier, ratio: +r, error: +e }));
  await io.write(f, d);
}
