// [DAW-STORE-GIT-DEBOUNCE] Proves by the clock, with the real saver and git, when a song's edits are committed: once they
// have been quiet for `quiet` milliseconds, or once the first has waited `longest`; and that no mute is lost on the way.
// Usage: node scripts/make/debounce.mjs <daw> <song>
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, extname, join, resolve } from "node:path";

const [daw, source] = process.argv.slice(2).map((path) => resolve(path));
const QUIET = 1500;
const LONGEST = 10000;
// A commit may start this much after its time: the saver runs at the lowest priority.
const LATE = 4000;
const wait = (ms) => new Promise((done) => setTimeout(done, ms));

const room = mkdtempSync(join(tmpdir(), "debounce-"));
const repository = (song) => join(dirname(song), basename(song, extname(song)), "history", "song.git");

/** Every commit's subject, oldest first. */
const commits = (song) => {
  if (!existsSync(join(repository(song), "refs/heads/main"))) return [];
  return execFileSync("git", ["-C", repository(song), "log", "--reverse", "--format=%s", "main"], { encoding: "utf8" }).split("\n").filter(Boolean);
};

/** Hand edits to the saver exactly as Studio's window does. */
const keep = (song, edits) => {
  const input = edits.map((edit) => `${JSON.stringify({ studio: true, how: edit.how ?? "", prompt: "", song: edit.song })}\n`).join("");
  const run = spawnSync(daw, ["keep", song, daw, String(QUIET), String(LONGEST)], { input, encoding: "utf8" });
  assert.equal(run.status, 0, run.stdout + run.stderr);
};

/** Milliseconds from `since` until the song has `count` commits, looking every 50 ms. */
const committedAfter = async (song, count, since, limit) => {
  while (commits(song).length < count) {
    assert.ok(Date.now() - since < limit, `no commit ${count} within ${limit} ms`);
    await wait(50);
  }
  return Date.now() - since;
};

const base = JSON.parse(readFileSync(source, "utf8"));
const muted = (song, on) => ({ ...song, tracks: song.tracks.map((track, index) => (index === 0 ? { ...track, muted: on } : track)) });
const onDisk = (song) => JSON.parse(readFileSync(song, "utf8"));

const opened = async (name) => {
  const song = join(room, `${name}${extname(source)}`);
  writeFileSync(song, JSON.stringify(base));
  keep(song, [{ how: "open", song: base }]);
  await committedAfter(song, 1, Date.now(), QUIET + LATE);
  return song;
};

/** One edit is saved at once, and committed after the quiet time, never before it. */
const single = async () => {
  const song = await opened("single");
  const at = Date.now();
  keep(song, [{ song: muted(base, true) }]);
  assert.equal(onDisk(song).tracks[0].muted, true, "saved at once");
  assert.equal(commits(song).length, 1, "not committed at once");
  const took = await committedAfter(song, 2, at, QUIET + LATE);
  assert.ok(took >= QUIET, `committed after ${took} ms, before the ${QUIET} ms were over`);
  return took;
};

/** Mute pressed on and off quickly: every press starts the wait again, and all of them are one commit. */
const burst = async () => {
  const song = await opened("burst");
  let last = 0;
  for (let press = 1; press <= 11; press += 1) {
    last = Date.now();
    keep(song, [{ song: muted(base, press % 2 === 1) }]);
    assert.equal(onDisk(song).tracks[0].muted, press % 2 === 1, `press ${press} is on disk`);
    assert.equal(commits(song).length, 1, `press ${press} is not committed while more keep coming`);
    await wait(250);
  }
  const took = await committedAfter(song, 2, last, QUIET + LATE);
  assert.ok(took >= QUIET, `committed ${took} ms after the last press`);
  await wait(QUIET + 1000);
  assert.equal(commits(song).length, 2, "eleven presses are one commit");
  assert.equal(onDisk(song).tracks[0].muted, true, "the last press stands");
  return took;
};

/** Edits that never pause are committed once the first has waited `longest`, not before and not never. */
const endless = async () => {
  const song = await opened("endless");
  const at = Date.now();
  let press = 0;
  while (commits(song).length < 2) {
    assert.ok(Date.now() - at < LONGEST + QUIET + LATE, "edits that keep coming are never committed");
    press += 1;
    keep(song, [{ song: muted(base, press % 2 === 1) }]);
    await wait(400);
  }
  const took = Date.now() - at;
  assert.ok(took >= LONGEST, `committed after ${took} ms, before the ${LONGEST} ms were over`);
  return took;
};

/** Another program writes back a copy it read before the last press, with only the tempo changed: the press stands. */
const race = async () => {
  const song = await opened("race");
  let edited = muted(base, true);
  keep(song, [{ song: edited }]);
  for (let round = 1; round <= 6; round += 1) {
    const stale = onDisk(song);
    const press = round % 2 === 0;
    edited = muted(edited, press);
    keep(song, [{ song: edited }]);
    writeFileSync(song, JSON.stringify({ ...stale, tempo: stale.tempo + 1 }));
    await wait(100);
    edited = { ...edited, endBeat: base.endBeat + round };
    keep(song, [{ song: edited }]);
    assert.equal(onDisk(song).tracks[0].muted, press, `round ${round}: a copy from before the press does not undo it`);
    assert.equal(onDisk(song).tempo, stale.tempo + 1, `round ${round}: the other program's tempo is kept`);
    assert.equal(onDisk(song).endBeat, base.endBeat + round, `round ${round}: Studio's edit is kept`);
  }
};

try {
  const [one, many, long] = await Promise.all([single(), burst(), endless(), race()]);
  console.log(`debounce: one edit committed after ${one} ms, eleven presses as one commit ${many} ms after the last, endless edits after ${long} ms`);
} finally {
  await wait(QUIET);
  rmSync(room, { recursive: true, force: true });
}
