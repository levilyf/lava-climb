#!/usr/bin/env node
// build.mjs — zero-dependency place builder.
// Turns src/ into build/game.rbxlx (Roblox XML place file). No Rojo needed.
// Folder rules match Rojo, so the same project also works with Rojo.
//
//   src/server  -> ServerScriptService
//   src/client  -> StarterPlayer.StarterPlayerScripts
//   src/shared  -> ReplicatedStorage.Shared
//   src/first   -> ReplicatedFirst
//
//   Name.server.luau -> Script | Name.client.luau -> LocalScript | Name.luau -> ModuleScript
//   A folder containing init.server.luau / init.client.luau / init.luau becomes that script
//   (other files in the folder become its children). Other folders become Folders.
//
// An auto-generated ModuleScript ReplicatedStorage.Shared.BuildInfo is added every build
// ({ Stamp, Built }) so you can see on screen which version you are playing.

import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.cwd();
const SRC = path.join(ROOT, 'src');
const OUT = path.join(ROOT, 'build', 'game.rbxlx');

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
const stamp = iso.replace(/[-:T]/g, '').slice(0, 12); // e.g. 202611291432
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
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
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
xml += '</roblox>\n';

fs.mkdirSync(path.dirname(OUT), { recursive: true });
fs.writeFileSync(OUT, xml);

for (const w of warnings) console.warn('WARN:', w);
console.log(
  `Built ${path.relative(ROOT, OUT)} (${(xml.length / 1024).toFixed(1)} KB) | build ${stamp} | ` +
    `${stats.Script} server, ${stats.LocalScript} client, ${stats.ModuleScript} modules`
);
