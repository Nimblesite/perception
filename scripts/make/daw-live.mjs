// [DAW-TRANSPORT-LIVE] Play a project on the production live renderer, standing in for the audio device.
import { spawn } from 'node:child_process';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { createInterface } from 'node:readline';

export const said = (looping) => (looping ? 'loop\n' : 'once\n');

// What was heard: its frames, float32 stereo `pcm`, loop `fates`, exit `code` and `fault`. After each block `onBlock`
// gets the frames so far, the controls path, the renderer's process and the play's folder; returning false stops listening.
export async function live({ renderer, project, from = '0', beats, mode, env = {}, cwd, plan, onBlock = () => {} }) {
  const folder = await mkdtemp(join(tmpdir(), 'daw-live-'));
  const controls = join(folder, 'controls');
  try {
    await writeFile(controls + '.1', '1\n0\n');
    await writeFile(controls, '1\n');
    await writeFile(controls + '.at', '0\n');
    await writeFile(controls + '.loop', said(mode === 'loop'));
    await writeFile(controls + '.pass', said(mode === 'loop'));
    if (plan) await writeFile(controls + '.notes.0', plan);
    const player = spawn(renderer, [project, folder, from, String(beats), mode, controls], {
      stdio: ['pipe', 'pipe', 'inherit'], timeout: 300_000, cwd, env: { ...process.env, ...env },
    });
    player.stdin.on('error', () => {}); // A renderer that has ended reads no more receipts.
    const exited = new Promise((resolve) => player.once('close', (code, signal) => resolve(signal ?? code)));
    const fates = [], blocks = [];
    let frames = 0;
    for await (const line of createInterface({ input: player.stdout })) {
      if (line !== '!drain') {
        const wav = Buffer.from(line, 'hex');
        const data = wav.indexOf('data', 36);
        blocks.push(wav.subarray(data + 8));
        frames += (wav.length - data - 8) / 8;
        if (await onBlock(frames, controls, player, folder) === false) break;
        const fate = await readFile(controls + '.pass', 'utf8');
        if (fates.at(-1) !== fate) fates.push(fate);
      }
      player.stdin.write('next\n');
    }
    player.stdin.end();
    const code = await exited;
    // [LIVE-NOTES-CONDUCTOR] Studio starts the OSC bridge even on songs without note modules.
    if (code === 0 && (await readFile(controls + '.at', 'utf8')).trim() !== '-1') {
      throw Error('Playback ended without telling the note player to stop.');
    }
    const fault = await readFile(join(folder, 'fault.txt'), 'utf8').catch(() => '');
    return { frames, fates, pcm: Buffer.concat(blocks), code, fault };
  } finally {
    await rm(folder, { recursive: true, force: true });
  }
}
