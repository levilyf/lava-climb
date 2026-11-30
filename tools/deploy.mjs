#!/usr/bin/env node
// deploy.mjs — builds the place from src/ and publishes to Roblox Open Cloud.
// Single command: node tools/deploy.mjs [--saved]
//
// Reads ROBLOX_API_KEY, ROBLOX_UNIVERSE_ID, ROBLOX_PLACE_ID from environment or ./.env
// Never hardcodes secrets. .env is gitignored.

import fs from 'node:fs';
import path from 'node:path';

// ─── Load .env ──────────────────────────────────────────────────────────────
try {
  for (const line of fs.readFileSync('.env', 'utf8').split('\n')) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
    if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
} catch {}

const { ROBLOX_API_KEY: key, ROBLOX_UNIVERSE_ID: universe, ROBLOX_PLACE_ID: place } = process.env;
const versionType = process.argv.includes('--saved') ? 'Saved' : 'Published';

const missing = [];
if (!key) missing.push('ROBLOX_API_KEY');
if (!universe) missing.push('ROBLOX_UNIVERSE_ID');
if (!place) missing.push('ROBLOX_PLACE_ID');
if (missing.length) {
  console.error(`DEPLOY FAILED: missing ${missing.join(', ')} (put them in .env, see docs/DEPLOY.md)`);
  process.exit(1);
}

// ─── Build the place XML ────────────────────────────────────────────────────
const ROOT = process.cwd();
const SRC = path.join(ROOT, 'src');

const SUFFIXES = [
  [/\.server\.luau?$/, 'Script'],
  [/\.client\.luau?$/, 'LocalScript'],
  [/\.luau?$/, 'ModuleScript'],
];
const classify = (file) => {
  for (const [re, cls] of SUFFIXES) if (re.test(file)) return { cls, name: file.replace(re, '') };
  return null;
};

const stats = { Script: 0, LocalScript: 0, ModuleScript: 0 };
const warnings = [];

function readDir(dir) {
  const out = [];
  if (!fs.existsSync(dir)) return out;
  const entries = fs.readdirSync(dir, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name));
  for (const e of entries) {
    const full = path.join(dir, e.name);
    if (e.isDirectory()) {
      const kids = readDir(full);
      const init = fs.readdirSync(full).find((f) => f.startsWith('init.') && classify(f));
      if (init) {
        const { cls } = classify(init);
        stats[cls]++;
        out.push({ cls, name: e.name, source: fs.readFileSync(path.join(full, init), 'utf8'), children: kids });
      } else {
        out.push({ cls: 'Folder', name: e.name, children: kids });
      }
    } else if (!e.name.startsWith('init.')) {
      const c = classify(e.name);
      if (!c) continue;
      stats[c.cls]++;
      out.push({ cls: c.cls, name: c.name, source: fs.readFileSync(full, 'utf8'), children: [] });
    }
  }
  const seen = new Set();
  for (const n of out) {
    if (seen.has(n.name)) warnings.push(`duplicate name "${n.name}" in ${path.relative(ROOT, dir)}`);
    seen.add(n.name);
  }
  return out;
}

const now = new Date();
const iso = now.toISOString();
const stamp = iso.replace(/[-:T]/g, '').slice(0, 12);

const buildInfo = {
  cls: 'ModuleScript',
  name: 'BuildInfo',
  source: `return {\n\tStamp = "${stamp}",\n\tBuilt = "${iso}",\n}\n`,
  children: [],
};

const shared = readDir(path.join(SRC, 'shared')).filter((n) => n.name !== 'BuildInfo');
shared.push(buildInfo);

const services = [
  { cls: 'Workspace', name: 'Workspace', children: [] },
  { cls: 'ReplicatedStorage', name: 'ReplicatedStorage', children: [{ cls: 'Folder', name: 'Shared', children: shared }] },
  { cls: 'ReplicatedFirst', name: 'ReplicatedFirst', children: readDir(path.join(SRC, 'first')) },
  { cls: 'ServerScriptService', name: 'ServerScriptService', children: readDir(path.join(SRC, 'server')) },
  {
    cls: 'StarterPlayer',
    name: 'StarterPlayer',
    children: [
      { cls: 'StarterPlayerScripts', name: 'StarterPlayerScripts', children: readDir(path.join(SRC, 'client')) },
      { cls: 'StarterCharacterScripts', name: 'StarterCharacterScripts', children: [] },
    ],
  },
  { cls: 'StarterGui', name: 'StarterGui', children: [] },
];

if (stats.Script + stats.LocalScript + stats.ModuleScript === 0) {
  console.error('BUILD FAILED: no .luau files found under src/. Is the project in the right folder?');
  process.exit(1);
}

let counter = 0;
const esc = (s) => s.replace(/&/g, '&').replace(/</g, '<').replace(/>/g, '>').replace(/"/g, '"');
const clean = (s) => s.replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F]/g, '');
const cdata = (s) => '<![CDATA[' + clean(s).replace(/\]\]>/g, ']]]]><![CDATA[>') + ']]>';

function item(node, depth) {
  const pad = '\t'.repeat(depth);
  const ref = 'RBX' + (++counter).toString(16).toUpperCase().padStart(8, '0');
  let x = `${pad}<Item class="${node.cls}" referent="${ref}">\n`;
  x += `${pad}\t<Properties>\n`;
  x += `${pad}\t\t<string name="Name">${esc(node.name)}</string>\n`;
  if (node.source !== undefined) x += `${pad}\t\t<ProtectedString name="Source">${cdata(node.source)}</ProtectedString>\n`;
  x += `${pad}\t</Properties>\n`;
  for (const c of node.children || []) x += item(c, depth + 1);
  x += `${pad}</Item>\n`;
  return x;
}

let xml =
  '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" ' +
  'xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">\n' +
  '\t<Meta name="ExplicitAutoJoints">true</Meta>\n';
for (const s of services) xml += item(s, 1);
xml += '</roblox>';

const OUT = path.join(ROOT, 'build', 'game.rbxlx');
fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, xml);

for (const w of warnings) console.warn('WARN:', w);
console.log(
  `Built ${path.relative(ROOT, OUT)} (${(xml.length / 1024).toFixed(1)} KB) | build ${stamp} | ` +
    `${stats.Script} server, ${stats.LocalScript} client, ${stats.ModuleScript} modules`
);

// ─── Publish to Roblox Open Cloud ───────────────────────────────────────────
const body = Buffer.from(xml);
const url = `https://apis.roblox.com/universes/v1/${universe}/places/${place}/versions?versionType=${versionType}`;

const hints = {
  400: 'Roblox could not read the place file. Rebuild, check src/ for odd characters.',
  401: 'API key is invalid or expired. Make a new key in Creator Hub → Credentials and update .env.',
  403: 'Key lacks permission. It needs Place Publishing (write) on THIS experience, and its IP allow-list must be 0.0.0.0/0.',
  404: 'Universe ID or Place ID is wrong. Universe ID != Place ID (see docs/DEPLOY.md).',
  409: 'Conflict. Wait a few seconds and run again.',
  429: 'Rate limited. Wait a minute and run again.',
};

for (let attempt = 1; attempt <= 3; attempt++) {
  let res;
  try {
    res = await fetch(url, { method: 'POST', headers: { 'x-api-key': key, 'Content-Type': 'application/xml' }, body });
  } catch (err) {
    console.error(`Network error (attempt ${attempt}/3): ${err.message}`);
    if (attempt === 3) process.exit(1);
    await new Promise((r) => setTimeout(r, 3000 * attempt));
    continue;
  }
  const text = await res.text();
  if (res.ok) {
    let version = '?';
    try { version = JSON.parse(text).versionNumber; } catch {}
    console.log(`${versionType === 'Published' ? 'PUBLISHED' : 'SAVED'} OK | place version ${version} | ${(body.length / 1024).toFixed(1)} KB`);
    process.exit(0);
  }
  if ((res.status === 429 || res.status >= 500) && attempt < 3) {
    console.error(`HTTP ${res.status}, retrying...`);
    await new Promise((r) => setTimeout(r, 5000 * attempt));
    continue;
  }
  console.error(`PUBLISH FAILED: HTTP ${res.status}\n${text.slice(0, 500)}\nHint: ${hints[res.status] || 'see docs/DEPLOY.md'}`);
  process.exit(1);
}