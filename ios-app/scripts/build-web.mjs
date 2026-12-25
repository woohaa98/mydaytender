// Copies the web app (site/app) into www/ for the iPhone app.
// The app ships inside the iPhone app, so it opens instantly and works offline.
// Supabase is bundled too; links to the website open in Safari.
import { readFileSync, writeFileSync, mkdirSync, copyFileSync, rmSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..');
const site = join(root, '..', 'site');
const www = join(root, 'www');

rmSync(www, { recursive: true, force: true });
mkdirSync(www, { recursive: true });

let html = readFileSync(join(site, 'app', 'index.html'), 'utf8');

const swap = (from, to) => {
  if (!html.includes(from)) throw new Error(`build-web: expected to find ${from}`);
  html = html.split(from).join(to);
};

// Bundle Supabase instead of loading it from a CDN.
html = html.replace(
  /<script src="https:\/\/cdn\.jsdelivr\.net\/npm\/@supabase\/supabase-js@[^"]+"><\/script>/,
  '<script src="supabase.js"></script>'
);
if (!html.includes('<script src="supabase.js"></script>')) throw new Error('build-web: Supabase script tag not found');

// Web-only head tags.
swap('<link rel="manifest" href="/manifest.webmanifest">', '');
swap('<link rel="icon" href="/favicon.svg" type="image/svg+xml">', '<link rel="icon" href="favicon.svg" type="image/svg+xml">');
swap('<link rel="apple-touch-icon" href="/icon-180.png">', '');

// Links to the website go to mydaytender.com (the app opens them in Safari).
html = html.replace(/href="\/(?!app\/)([^"]*)"/g, 'href="https://mydaytender.com/$1"');
html = html.replace(/href="\/app\/"/g, 'href="index.html"');

// Bundle the fonts so the app looks right offline and opens fast.
html = html.replace(/<link rel="preconnect" href="https:\/\/fonts\.googleapis\.com">\n?/, '')
  .replace(/<link rel="preconnect" href="https:\/\/fonts\.gstatic\.com" crossorigin>\n?/, '')
  .replace(/<link id="gfonts" [^>]*>/, '<link rel="stylesheet" href="fonts/fonts.css">');
if (!html.includes('fonts/fonts.css')) throw new Error('build-web: font link not found');
mkdirSync(join(www, 'fonts'), { recursive: true });
const fv = join(root, 'node_modules', '@fontsource-variable');
const fontFiles = [
  ['fraunces', 'fraunces-latin-opsz-normal.woff2', 'Fraunces', 'normal', '100 900'],
  ['fraunces', 'fraunces-latin-opsz-italic.woff2', 'Fraunces', 'italic', '100 900'],
  ['dm-sans', 'dm-sans-latin-opsz-normal.woff2', 'DM Sans', 'normal', '100 1000'],
  ['dm-sans', 'dm-sans-latin-opsz-italic.woff2', 'DM Sans', 'italic', '100 1000'],
];
let fcss = '';
for (const [pkg, file, fam, style, wt] of fontFiles) {
  copyFileSync(join(fv, pkg, 'files', file), join(www, 'fonts', file));
  fcss += `@font-face{font-family:'${fam}';font-style:${style};font-weight:${wt};font-display:swap;src:url(${file}) format('woff2')}\n`;
}
writeFileSync(join(www, 'fonts', 'fonts.css'), fcss);

writeFileSync(join(www, 'index.html'), html);
copyFileSync(join(root, 'node_modules', '@supabase', 'supabase-js', 'dist', 'umd', 'supabase.js'), join(www, 'supabase.js'));
copyFileSync(join(site, 'favicon.svg'), join(www, 'favicon.svg'));
console.log('build-web: www/ is ready');
