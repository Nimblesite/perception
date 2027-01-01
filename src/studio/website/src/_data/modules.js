// The synth's modules as docs/specs/synth/modules describes them, for the pages under /learn/modules/. The build fails when a module the
// plan calls done has no section, or a section has neither papers nor a word that it is our own design.
import { plan, planned, sections, specs } from "../../../../../scripts/module-specs.mjs";

const all = specs()
  .flatMap(([file, text]) => sections(text, file))
  .map((module) => ({ ...module, url: `/learn/modules/${module.module.toLowerCase()}/`, proof: (module.bullets.Proof ?? "").split("):").slice(1).join("):").replaceAll("`", "").trim() }));

for (const [name, done] of planned(plan())) if (done && !all.some(({ module }) => module === name)) throw new Error(`${name} is done in the plan and has no page`);
for (const { module, papers, ownDesign } of all) if (!papers.length && !ownDesign) throw new Error(`The page of ${module} has no papers`);

export default { all, engine: all.filter(({ family }) => family === "The engine") };
