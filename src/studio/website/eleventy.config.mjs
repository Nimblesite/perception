import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { HtmlBasePlugin } from "@11ty/eleventy";
import temml from "temml";
import FORMULAS from "./src/_data/formulas.js";

const SITE_ROOT = path.resolve(import.meta.dirname, "src");
const SITE = JSON.parse(fs.readFileSync(path.join(SITE_ROOT, "_data/site.json"), "utf8"));
const POSTS = fs.globSync("blog/*.md", { cwd: SITE_ROOT }).map((post) => fs.readFileSync(path.join(SITE_ROOT, post), "utf8"));
const SHOTS = new Set([...JSON.stringify(SITE).matchAll(/\/screens\/([\w-]+\.png)/g), ...POSTS.join().matchAll(/\/screens\/([\w-]+\.png)/g)].map((shot) => shot[1]));

function contentHash(assetPath) {
  const fullPath = path.join(SITE_ROOT, assetPath.replace(/^\/+/, ""));
  if (!fs.existsSync(fullPath)) return "";
  return crypto
    .createHash("sha256")
    .update(fs.readFileSync(fullPath))
    .digest("hex")
    .slice(0, 10);
}

export default function (eleventyConfig) {
  // GitHub Pages serves the site under /perception/; the plugin prefixes every root-relative URL.
  eleventyConfig.addPlugin(HtmlBasePlugin);
  eleventyConfig.addPassthroughCopy({ "src/assets": "assets" });
  // Screenshots are the app's own goldens, so they always show the app as it is.
  for (const shot of SHOTS) eleventyConfig.addPassthroughCopy({ [`../goldens/ferroui/${shot}`]: `screens/${shot}` });

  eleventyConfig.addWatchTarget("src/assets/");

  // [WEBSITE-ASSET-VERSIONS] Content-hashed URLs for site-local CSS/JS.
  eleventyConfig.addFilter("versioned", (assetPath) => {
    const hash = contentHash(assetPath);
    return hash ? `${assetPath}?v=${hash}` : assetPath;
  });

  // A module's formula as MathML, then what its symbols mean.
  eleventyConfig.addFilter("formula", (kind) => {
    if (!FORMULAS[kind]) throw new Error(`No formula for ${kind} in src/_data/formulas.js`);
    const [lines, where] = FORMULAS[kind];
    const math = (tex) => temml.renderToString(tex, { displayMode: true, throwOnError: true, strict: true });
    const maths = lines.map((line) => `<div>${line.split("\\qquad").map(math).join("")}</div>`);
    return `<div class="formula" tabindex="0">${maths.join("")}</div><p>${where}</p>`;
  });

  eleventyConfig.addFilter("hasFormula", (kind) => kind in FORMULAS);

  return {
    pathPrefix: process.env.PAGES_PATH_PREFIX || "/",
    dir: {
      input: "src",
      output: "_site",
      includes: "_includes",
      data: "_data",
    },
    htmlTemplateEngine: "njk",
    markdownTemplateEngine: "njk",
    templateFormats: ["njk", "md", "html"],
  };
}
