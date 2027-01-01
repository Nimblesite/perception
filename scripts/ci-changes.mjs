// [CI-JOBS] Decide which CI jobs a list of changed paths affects. Any unrecognized path turns every
// job on (fail-safe), while docs, website, single-platform installers, proofs, VST3 and Light Orchestra
// changes skip unrelated heavy suites without weakening any check.
// Usage: node scripts/ci-changes.mjs [--all | --stdin | <path...>]
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export const ALL_JOBS = [
  'website', 'osprey_lint', 'canary', 'proofs',
  'vst', 'orchestra', 'studio', 'win_installer', 'linux_installer',
];

const STUDIO_ALL = ['osprey_lint', 'canary', 'studio', 'win_installer', 'linux_installer'];
const SYNTH_ALL = ['osprey_lint', 'canary', 'proofs', 'orchestra', 'studio', 'win_installer', 'linux_installer'];

const IGNORED = [
  /^(?:docs|\.agents|\.claude|\.codex|\.devcontainer|\.vscode)\//,
  /^(?:LICENSE|\.gitignore|\.gitattributes|\.clang-format|\.mcp\.json|\.deslop\.toml)$/,
  /^scripts\/(?:plan-index|devcontainer\.test\.mjs|issue-graph\.sh|release\.test\.mjs|lint\.sh|install-deslop\.sh|ci-changes\.test\.mjs|unless-unchanged\.test\.mjs|module-specs\.test\.mjs|modules-open)/,
  /^\.github\/workflows\/(?:release|pages|registry-release)\.yml$/,
  /\.md$/,
];

const CORE = [
  /^\.github\/workflows\/(?:ci|installers)\.yml$/,
  /^scripts\/(?:osprey-version|osprey-pkg|osprey-compiler\.sh|osprey-packages\.sh|packages\/|make\/perception\.mk|unless-unchanged\.sh|osprey-once\.sh|project-extension\.sh|ci-changes\.mjs)/,
  /^Makefile$/,
];

const WEBSITE_RULES = [
  [/^src\/studio\/website\/package(?:-lock)?\.json$/, ['website', 'orchestra']],
  [/^src\/studio\/website\//, ['website']],
  [/^(?:docs\/specs\/synth\/modules\/|docs\/plans\/synth\/modules\.md$|scripts\/module-specs\.mjs$)/, ['website']],
];

const RULES = [
  [/^(?:src\/proofs\/|scripts\/proof\/|scripts\/osprey-source\.sh$)/, ['osprey_lint', 'proofs']],
  [/^src\/toolchain\/hosts\/synth_vst\//, ['vst', 'studio']],
  [/^(?:src\/osprey\/examples\/pocket_orchestra\/|src\/toolchain\/hosts\/swift\/orchestra\/|src\/toolchain\/targets\/macos\/tests\/pocket-orchestra\.mjs$)/, ['osprey_lint', 'canary', 'orchestra']],
  [/^(?:src\/macos\/|src\/studio\/record\/)/, ['osprey_lint', 'canary']],
  [/^src\/(?:synth|osc)\/tests\//, ['osprey_lint', 'canary']],
  [/^src\/(?:synth|osc)\/hunt\//, ['osprey_lint']],
  [/^src\/(?:synth|osc)\//, SYNTH_ALL],
  [/^(?:src\/studio\/plugin\/windows\/|scripts\/installers\/vst3-windows)/, ['win_installer']],
  [/^(?:src\/studio\/plugin\/|scripts\/installers\/vst3\.py$|scripts\/make\/vst3-(?:plugin\.mjs|host\.py)$)/, ['osprey_lint', 'vst', 'win_installer']],
  [/^(?:src\/studio\/windows\/|scripts\/installers\/windows)/, ['win_installer']],
  [/^(?:src\/studio\/linux\/|scripts\/installers\/linux)/, ['linux_installer']],
  [/^scripts\/installers\/vst3-macos\.sh$/, ['vst']],
  [/^scripts\/installers\/apple-sign\.sh$/, ['studio', 'vst']],
  [/^scripts\/installers\/(?:macos|sign)\.sh$/, ['studio']],
  [/^(?:src\/studio\/goldens\/|src\/studio\/self-test\.json$|scripts\/make\/(?:studio-goldens|daw-playback-rate)\.mjs$)/, ['studio']],
  [/^src\/studio\/test\//, ['osprey_lint', 'canary']],
  [/^src\/studio\/(?:agent|hunt)\//, ['osprey_lint']],
  [/^src\/studio\/(?:smoke\.jsonl|bundle-check\.sh|launcher\.sh|entitlements\.plist|ferroui\.sh|run\.sh)$/, ['canary', 'studio']],
  [/^src\/studio\/tracks\//, ['canary', 'studio', 'win_installer', 'linux_installer']],
  [/^src\/studio\/skins\//, ['studio', 'win_installer', 'linux_installer']],
  [/^src\/studio\/src\//, ['osprey_lint', 'canary', 'proofs', 'studio', 'win_installer', 'linux_installer']],
  [/^src\/studio\//, STUDIO_ALL],
  [/^src\/toolchain\/models\//, ['canary', 'studio', 'linux_installer']],
  [/^scripts\/make\/project-files\.mjs$/, ['canary', 'studio']],
  [/^(?:scripts\/make\/|scripts\/coverage)/, ['canary']],
];

function jobsForPath(raw) {
  const path = raw.replaceAll('\\', '/').replace(/^\.\//, '');
  if (CORE.some((re) => re.test(path))) return ALL_JOBS;
  for (const [re, jobs] of WEBSITE_RULES) if (re.test(path)) return jobs;
  if (IGNORED.some((re) => re.test(path))) return [];
  for (const [re, jobs] of RULES) if (re.test(path)) return jobs;
  return ALL_JOBS;
}

export function classify(files, { all = false } = {}) {
  const out = Object.fromEntries(ALL_JOBS.map((k) => [k, all]));
  if (!all) for (const file of files) if (file.trim()) for (const job of jobsForPath(file.trim())) out[job] = true;
  out.packages = ALL_JOBS.some((k) => k !== 'website' && out[k]);
  return out;
}

function main() {
  const args = process.argv.slice(2);
  const all = args.includes('--all');
  const files = all ? [] : args.includes('--stdin')
    ? readFileSync(0, 'utf8').split(/\r?\n/).filter(Boolean)
    : args.filter((a) => !a.startsWith('--'));
  const result = classify(files, { all });
  for (const [key, value] of Object.entries(result)) console.log(`${key}=${value}`);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) main();
