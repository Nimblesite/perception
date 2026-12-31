// [PLAN-INDEX-GRAPH] The open issues `make _issue-graph` drew, or null when nobody has drawn them.
import fs from "node:fs";
import path from "node:path";

const DRAWN = path.resolve(import.meta.dirname, "../../../../../target/issue-graph");
const read = (name) => fs.readFileSync(path.join(DRAWN, name), "utf8");
// Spec IDs are for developers, on GitHub; swearing in a quoted bug report stays there too.
const plain = (text) => text.replace(/\s*\[[A-Z][A-Z0-9-]+\]/g, "").replace(/\b\w*(?:fuck|shit)\w*/gi, "…");

export default () => {
  if (!["graph.svg", "graph.json", "issue-graph.js", "panel.css"].every((name) => fs.existsSync(path.join(DRAWN, name)))) return null;
  const graph = JSON.parse(read("graph.json"));
  const issues = graph.issues.map((issue) => ({ ...issue, title: plain(issue.title), excerpt: plain(issue.excerpt) }));
  const groups = graph.priorities
    .map(({ id, name }) => ({ name, issues: issues.filter(({ priority }) => priority === id) }))
    .filter((group) => group.issues.length);
  return {
    groups,
    svg: read("graph.svg").replace(/<title>(#\d+ [^<]*?) — [^<]*<\/title>/g, (_, title) => `<title>${plain(title)}</title>`),
    // `<` escaped so no issue title can close the embedding <script> element.
    json: JSON.stringify({ ...graph, issues }).replaceAll("<", "\\u003c"),
    script: read("issue-graph.js"),
    panelCss: read("panel.css"),
    count: issues.length,
    date: graph.published_at.slice(0, 10),
  };
};
