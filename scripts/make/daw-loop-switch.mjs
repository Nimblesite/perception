// [DAW-TRANSPORT-LOOP] Switch Loop while the production live renderer plays, standing in for the audio device:
// every looped pass and the last pass with its ring-out must equal a single play, sample for sample.
import { readFile, writeFile } from 'node:fs/promises';
import { live, said } from './daw-live.mjs';

const [renderer, song, from = '0', beats = '2'] = process.argv.slice(2);

// One play started in `mode`; each switch writes its text once `frames` have been delivered.
async function play(mode, switches) {
  const pending = [...switches];
  const heard = await live({ renderer, project: song, from, beats, mode, onBlock: async (frames, controls) => {
    while (pending.length && frames >= pending[0][0]) await writeFile(controls + '.loop', pending.shift()[1]);
  } });
  if (heard.code !== 0) throw Error('Renderer stopped (' + heard.code + '): ' + heard.fault);
  return heard;
}

const range = Math.round(Number(beats) * 60 / JSON.parse(await readFile(song, 'utf8')).tempo * 48_000);
const once = await play('live', []);
const whole = once.frames;
if (whole <= range) throw Error('The window needs a ring-out past its end marker.');
if (JSON.stringify(once.fates) !== JSON.stringify(['once\n', '0\n'])) throw Error('A single play seals its fate at frame 0: ' + JSON.stringify(once.fates));

// A play started in `mode` and switched: `passes` loops of the range, then the last pass, each equal to the single play.
async function check(name, mode, switches, passes) {
  const heard = await play(mode, switches);
  const bytes = range * 8;
  const fates = [said(mode === 'loop'), ...(mode !== 'loop' && passes ? ['loop\n'] : []), passes * range + '\n'];
  if (heard.frames !== passes * range + whole) throw Error(name + ': ' + heard.frames + ' frames, expected ' + (passes * range + whole));
  if (JSON.stringify(heard.fates) !== JSON.stringify(fates)) throw Error(name + ': fates ' + JSON.stringify(heard.fates) + ', expected ' + JSON.stringify(fates));
  for (let pass = 0; pass < passes; pass++) {
    if (!heard.pcm.subarray(pass * bytes, (pass + 1) * bytes).equals(once.pcm.subarray(0, bytes))) throw Error(name + ': looped pass ' + pass + ' differs from a single play.');
  }
  if (!heard.pcm.subarray(passes * bytes).equals(once.pcm)) throw Error(name + ': the last pass differs from a single play.');
  return name + ' ' + passes;
}

const quarter = Math.round(range / 4);
console.log(JSON.stringify({ song, range, whole, cases: [
  await check('loop switched off in its second pass', 'loop', [[range + quarter, 'once\n']], 1),
  await check('one play switched on, a torn switch ignored, then off in its third pass', 'live', [[quarter, 'loop\n'], [range, 'lo'], [2 * range + quarter, 'once\n']], 2),
  await check('one play switched on past its end marker rings out', 'live', [[range + quarter, 'loop\n']], 0),
  await check('loop switched off and on again inside one pass keeps looping', 'loop', [[quarter, 'once\n'], [2 * quarter, 'loop\n'], [range + quarter, 'once\n']], 1),
] }));
