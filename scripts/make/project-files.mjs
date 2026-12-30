// [SYNTH-ARRANGEMENT-FILE] Names song project files with the extension song_files.ospml declares.
import { readFileSync } from 'node:fs';

const source = readFileSync(new URL('../../src/studio/src/song_files.ospml', import.meta.url), 'utf8');
const declared = source.match(/^ *export extension = "([a-z0-9]+)"/m);
if (!declared) throw Error('song_files.ospml names no project extension');

export const projectExtension = `.${declared[1]}`;
export const projectFile = (stem) => stem + projectExtension;
