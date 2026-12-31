// [SYNTH-ADVANCED-NEURAL-INSTRUMENT] An AI instrument played live, with the `tone` model: turning its dials, giving a track
// a model, taking it away or changing it never stops the song; a loop hears a note module's new notes in every pass; a slow
// model is made ahead to the last frame played; a bad name is refused before any model starts; and no model outlives its play. live-models.mjs <daw>
import { copyFile, mkdir, mkdtemp, readFile, readdir, rm, stat, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { live } from './daw-live.mjs';
import { projectFile } from './project-files.mjs';

const renderer = resolve(process.argv[2]);
const adapters = resolve('src/toolchain/models');
const song = JSON.parse(await readFile(projectFile('src/studio/test/render-clock'), 'utf8'));
const work = await mkdtemp(join(tmpdir(), 'live-models-'));
const BEAT = 30_000; // frames, at the song's 96 bpm
const check = (holds, why) => { if (!holds) throw Error(why); };

const alive = (pid) => { try { process.kill(pid, 0); return true; } catch { return false; } };

// One test's models all run through its own script, so their processes are known.
async function runner(name) {
  const python = join(work, name.replaceAll(' ', '-') + '.sh'), born = python + '.pids';
  await writeFile(python, `#!/bin/sh\necho $$ >>'${born}'\nexec python3 "$@"\n`, { mode: 0o755 });
  await writeFile(born, '');
  return {
    play: (title, tracks, options = {}) => play(title, tracks, { ...options, env: { MODEL_PYTHON: python, ...options.env } }),
    async ended(expected) {
      const all = (await readFile(born, 'utf8')).split('\n').filter(Boolean).map(Number);
      check(all.length === expected, `${all.length} models were started, expected ${expected}`);
      for (let tries = 0; tries < 50 && all.some(alive); tries++) await sleep(100);
      check(!all.some(alive), 'a model is still running');
    },
  };
}

const [prompted, pluck] = song.tracks;
const scale = [0, 1, 2, 3, 4, 5, 6, 7].map((beat) => ({ pitch: 60 + (beat % 5), start: beat, length: 0.9, velocity: 0.8 }));
const settings = async (maker) => JSON.parse(await readFile(join(adapters, maker + '.json'), 'utf8')).settings.map(({ key, initial }) => ({ key, value: initial }));
const model = async (maker, values) => ({ ...prompted.instrument, maker, moves: [], settings: values ?? await settings(maker) });
const track = (instrument, more = {}) => ({ ...pluck, notes: scale, instrument, ...more });

async function play(name, tracks, options = {}) {
  const project = join(work, projectFile(name.replaceAll(' ', '-')));
  await writeFile(project, JSON.stringify({ ...song, buses: options.buses ?? [], tracks }));
  return live({ renderer, project, beats: 8, mode: 'live', ...options });
}
function finished(name, heard) {
  check(heard.code === 0 && !heard.fault, `${name}: the play ended with ${heard.code}: ${heard.fault}`);
  return heard;
}

// Studio publishes the whole song when a dial is turned or a prompt gives a track an instrument.
function publishing(at, tracks) {
  let done = false;
  return async (frames, controls) => {
    if (done || frames < at) return;
    done = true;
    await writeFile(controls + '.0', '2\n0\n' + JSON.stringify({ ...song, buses: [], tracks: tracks.map((one) => ({ ...one, notes: [] })) }));
    await writeFile(controls, '2\n');
  };
}
const loudness = (pcm, from, until) => {
  let sum = 0;
  for (let i = from * 2; i < until * 2; i++) sum += pcm.readFloatLE(i * 4) ** 2;
  return Math.sqrt(sum / ((until - from) * 2));
};
// How much of a frequency there is, against the whole sound.
function share(pcm, hertz, from, until) {
  let real = 0, imaginary = 0;
  for (let i = from; i < until; i++) {
    const value = pcm.readFloatLE(i * 8), angle = 2 * Math.PI * hertz * i / 48_000;
    real += value * Math.cos(angle);
    imaginary += value * Math.sin(angle);
  }
  return Math.hypot(real, imaginary) * Math.SQRT2 / (until - from) / loudness(pcm, from, until);
}

const tests = {
  async 'dials and swaps'({ play, ended }) {
    const tone = await model('tone'), magenta = await model('magenta_rt2');
    const still = finished('tone', await play('tone', [track(tone)]));
    const plucked = finished('pluck', await play('pluck', [track(pluck.instrument)]));
    const quiet = await model('tone', [{ key: 'level', value: 0.05 }]);
    // Before a play starts the model is two seconds ahead: a dial turned within them is heard once they are over.
    for (const at of [20_000, 100_000]) {
      const turned = finished('a turned dial', await play('turned', [track(tone)], { onBlock: publishing(at, [track(quiet)]) }));
      check(turned.frames === still.frames, `a turned dial played ${turned.frames} of ${still.frames} frames`);
      check(turned.pcm.subarray(0, at * 8).equals(still.pcm.subarray(0, at * 8)), 'a dial was heard before it was turned');
      const [before, after] = [still, turned].map(({ pcm }) => loudness(pcm, 7 * BEAT, 8 * BEAT));
      check(after < before / 3 && after > 0, `the level was turned from 0.2 to 0.05 at ${at} but went from ${before} to ${after}`);
    }
    const at = 100_000;
    for (const [name, from, to, same] of [
      ['another model', tone, magenta, still], ['a model taken away', tone, pluck.instrument, still], ['a model given', pluck.instrument, tone, plucked],
    ]) {
      const heard = finished(name, await play(name, [track(from)], { onBlock: publishing(at, [track(to)]) }));
      check(heard.pcm.equals(same.pcm), `${name}: the playing sound changed before the next Play`);
    }
    await ended(5);
  },
  async 'a send'({ play, ended }) {
    const buses = [{ name: 'Room', output: '', gain: 1, equaliser: { low: 0, mid: 0, high: 0 }, compressor: { threshold: 0, ratio: 1, knee: 0, attack: 0.01, release: 0.1, sidechain: '' } }];
    const dry = finished('no send', await play('dry', [track(await model('tone'))], { beats: 2 }));
    const sent = finished('a send', await play('sent', [track(await model('tone'), { sends: [{ sendId: 0, source: 1, outlet: 0, bus: 'Room', level: 0.5, enabled: true }] })], { beats: 2, buses }));
    const ratio = loudness(sent.pcm, 0, BEAT) / loudness(dry.pcm, 0, BEAT);
    check(ratio > 1.4, `a send at half level made the track ${ratio} times as loud`);
    await ended(2);
  },
  async 'a loop with a note module'({ play, ended }) {
    const pitches = [60, 65, 69], span = 4 * BEAT;
    const plan = ['1', ...pitches.map((pitch, pass) => `n ${pass * span + BEAT / 2} ${2 * BEAT} ${pitch} 0.8 0`), '.'].join('\n');
    const players = [{ model: 'chat', prompt: 'x', seed: 0, steps: 4, low: 36, high: 96, voices: 1, controls: [], enabled: true, target: 1 }];
    const quiet = await model('tone', [{ key: 'level', value: 0.05 }]);
    const parts = (instrument) => [track(instrument, { notes: [], players })];
    const heard = await play('looped', parts(await model('tone')), {
      beats: 4, mode: 'loop', plan,
      onBlock: async (frames, ...rest) => { await publishing(2 * span, parts(quiet))(frames, ...rest); return frames < 3 * span; },
    });
    pitches.forEach((pitch, pass) => {
      const part = share(heard.pcm, 440 * 2 ** ((pitch - 69) / 12), pass * span + 20_000, pass * span + 60_000);
      check(part > 0.95, `pass ${pass + 1} did not play its own note ${pitch}: ${part}`);
    });
    const [first, last] = [0, 2].map((pass) => loudness(heard.pcm, pass * span + 30_000, pass * span + 60_000));
    check(last < first / 3 && last > 0, `a dial turned in a later pass was not heard: ${first} then ${last}`);
    await ended(1);
  },
  async 'a slow model'({ play, ended }) {
    const short = track(await model('tone'), { notes: scale.slice(0, 3) });
    let made = 0;
    const heard = await play('slow', [short], {
      mode: 'loop', env: { TONE_DELAY_MS: '1000' },
      onBlock: async (_frames, _controls, _player, folder) => {
        const [take] = await readdir(join(folder, 'models'));
        made = (await stat(join(folder, 'models', take, 'take.raw'))).size / 8;
        return false;
      },
    });
    check(heard.frames > 0 && made >= 8 * BEAT, `play began with ${made} frames made of the ${8 * BEAT} a pass plays`);
    await ended(1);
  },
  // Two tracks alike in sound and notes have a model each, and are twice as loud as one.
  async 'twin tracks'({ play, ended }) {
    const tone = await model('tone');
    const one = finished('one track', await play('one', [track(tone)], { beats: 2 }));
    const twins = finished('twin tracks', await play('twins', [track(tone), track(tone, { name: 'Second' })], { beats: 2 }));
    const ratio = loudness(twins.pcm, 0, BEAT) / loudness(one.pcm, 0, BEAT);
    check(Math.abs(ratio - 2) < 0.01, `twin tracks were ${ratio} times as loud as one`);
    await ended(3);
  },
  async 'a killed play'({ play, ended }) {
    const tone = await model('tone');
    const heard = await play('killed', [track(tone), track(tone, { name: 'Second' })], {
      onBlock: (frames, _controls, player) => { if (frames < 50_000) return; player.kill('SIGKILL'); return false; },
    });
    check(heard.code === 'SIGKILL', `the renderer ended with ${heard.code}: ${heard.fault}`);
    await ended(2);
  },
  async 'a refused model'({ play, ended }) {
    const heard = await play('refused', [track(await model('tone')), track({ ...(await model('tone')), maker: '../evil' }, { name: 'Second' })]);
    check(heard.code !== 0 && heard.fault.includes('is not the name of a model'), `an evil model name ended with ${heard.code}: ${heard.fault}`);
    await ended(0);
  },
  async 'a model that stops'({ play, ended }) {
    const heard = await play('stopping', [track(await model('tone')), track({ ...(await model('tone')), maker: 'missing_model' }, { name: 'Second' })]);
    check(heard.code !== 0 && heard.fault.includes('The AI instrument stopped'), `a missing model ended with ${heard.code}: ${heard.fault}`);
    await ended(2);
  },
  // [DAW-MACOS-INSTALL] The installed app has no checkout around it.
  async 'the installed app'({ play, ended }) {
    const installed = join(work, 'models');
    await mkdir(installed);
    for (const file of ['clock.sh', 'events.py', 'tone.py', 'tone.json']) await copyFile(join(adapters, file), join(installed, file));
    const heard = finished('installed', await play('installed', [track(await model('tone'))], { beats: 2, cwd: '/', env: { PERCEPTION_ADAPTERS: installed } }));
    check(loudness(heard.pcm, 0, BEAT) > 0.01, 'the installed app played nothing');
    await ended(1);
  },
};

try {
  const run = async ([name, test]) => {
    await test(await runner(name)).catch((why) => { throw Error(`live-models: ${name}: ${why.message}`); });
    console.log(`live-models: ${name}`);
  };
  // A turned dial is heard only from a model fast enough to play live, so the first test has the machine to itself.
  const [dials, ...others] = Object.entries(tests);
  const results = [...await Promise.allSettled([run(dials)]), ...await Promise.allSettled(others.map(run))];
  for (const { reason } of results) if (reason) console.error(reason.message);
  if (results.some(({ reason }) => reason)) process.exitCode = 1;
} finally {
  await rm(work, { recursive: true, force: true });
}
