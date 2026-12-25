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

writeFileSync(join(www, 'index.html'), html);
copyFileSync(join(root, 'node_modules', '@supabase', 'supabase-js', 'dist', 'umd', 'supabase.js'), join(www, 'supabase.js'));
copyFileSync(join(site, 'favicon.svg'), join(www, 'favicon.svg'));
console.log('build-web: www/ is ready');
