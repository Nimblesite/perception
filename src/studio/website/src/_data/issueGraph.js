// [PLAN-INDEX-GRAPH] The open issues `make _issue-graph` drew, or null when nobody has drawn them.
import fs from "node:fs";
import path from "node:path";

const DRAWN = path.resolve(import.meta.dirname, "../../../../../target/issue-graph");
// Titles only: spec IDs and quoted bug reports are for developers, on GitHub.
const plain = (title) => title.replace(/\s*\[[A-Z][A-Z0-9-]+\]/g, "");

export default () => {
  if (!fs.existsSync(path.join(DRAWN, "graph.svg"))) return null;
  const { issues, priorities, published_at } = JSON.parse(fs.readFileSync(path.join(DRAWN, "graph.json"), "utf8"));
  const svg = fs.readFileSync(path.join(DRAWN, "graph.svg"), "utf8")
    .replace(/<title>(#\d+ [^<]*?) — [^<]*<\/title>/g, (_, title) => `<title>${plain(title)}</title>`);
  const groups = priorities
    .map((name) => ({ name, issues: issues.filter(({ priority }) => priority === name).map(({ number, title, url }) => ({ number, url, title: plain(title) })) }))
    .filter((group) => group.issues.length);
  return { svg, groups, count: issues.length, date: published_at.slice(0, 10) };
};
