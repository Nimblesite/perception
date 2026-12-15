# Perception Website

Standalone Eleventy website for **Perception**, built directly on the native DAW's visual design system (`#100D21` studio indigo, `#FF8442` signal orange, `#AA9EE6` modulation lavender, `#4FDAD3` monitor cyan, plus full light/dark `color-scheme` support).

## Commands

```sh
npm install
npm run build   # builds static site into _site/
npm run dev     # local dev server with live reload
```

Screenshots are the app's own goldens: the build copies each image named in `src/_data/site.json` from `../goldens/ferroui/` to `/screens/`, so regenerating the goldens updates the website.
