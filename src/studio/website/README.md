# Perception Website

Standalone Eleventy website for **Perception**, built directly on the native DAW's visual design system (`#100D21` studio indigo, `#FF8442` signal orange, `#AA9EE6` modulation lavender, `#4FDAD3` monitor cyan, plus full light/dark `color-scheme` support).

## Commands

```sh
npm install
npm run build   # builds static site into _site/
npm run dev     # local dev server with live reload
```

The site is for sound designers and music producers; [the messaging brief](../../../docs/messaging/perception%20messaging.md) governs every word. Each blog post is one Markdown file in `src/blog/`, and its front matter makes its card.

**Known issues** (`/learn/issues/`) shows the graph `make _issue-graph` last drew into `target/issue-graph`; every release draws it again. The hover card and side panel are Osprey's own, fetched with its generator. Without a graph the page links to GitHub.

Screenshots are the app's own goldens: the build copies each image named in `src/_data/site.json` or a blog post from `../goldens/ferroui/` to `/screens/`, so regenerating the goldens updates the website.
