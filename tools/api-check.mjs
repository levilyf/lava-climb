#!/usr/bin/env node
// api-check.mjs — verify Roblox class properties we set actually exist.
//
// Why: Roblox errors on unknown properties at runtime (e.g. Trail.LifetimeColor).
// This pulls the official class reference and fails when code sets a property
// that the class does not have.
//
// Usage: node tools/api-check.mjs
// Needs network once. Cached under $TMPDIR/roblox-api-cache.

import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const ROOT = process.cwd();
const SRC = path.join(ROOT, 'src');
const CACHE = path.join(os.tmpdir(), 'roblox-api-cache');
const BASE = 'https://raw.githubusercontent.com/Roblox/creator-docs/master/content/en-us/reference/engine/classes';

const files = [];
(function walk(dir) {
  if (!fs.existsSync(dir)) return;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p);
    else if (/\.luau?$/.test(e.name)) files.push(p);
  }
})(SRC);

// Instance.new("Trail") -> class name, and the variable it is assigned to.
const created = new Map(); // className -> [{ file, line, varName }]
for (const f of files) {
  const src = fs.readFileSync(f, 'utf8');
  src.split('\n').forEach((line, i) => {
    const m = line.match(/^\s*local\s+([A-Za-z_]\w*)\s*=\s*Instance\.new\(\s*["']([A-Za-z_]\w*)["']/);
    if (m) {
      if (!created.has(m[2])) created.set(m[2], []);
      created.get(m[2]).push({ file: path.relative(ROOT, f), line: i + 1, varName: m[1] });
    }
  });
}

// Properties known to exist on every Instance.
const common = new Set(['Name', 'Parent', 'Archivable', 'Attributes', 'Tags', 'UniqueId', 'ClassName']);

// Inheritance: class -> parents (from creator-docs "inherits").
async function fetchYaml(className) {
  fs.mkdirSync(CACHE, { recursive: true });
  const file = path.join(CACHE, `${className}.yaml`);
  if (fs.existsSync(file)) return fs.readFileSync(file, 'utf8');
  const res = await fetch(`${BASE}/${className}.yaml`);
  if (!res.ok) return null;
  const text = await res.text();
  fs.writeFileSync(file, text);
  return text;
}

function parseProps(yaml, className) {
  const props = new Set();
  const re = new RegExp(`^\\s*- name: ${className}\\.([A-Za-z_]\\w*)`, 'gm');
  let m;
  while ((m = re.exec(yaml))) props.add(m[1]);
  return props;
}

function parseInherits(yaml) {
  const m = yaml.match(/^inherits:\s*\n(?:\s*-\s*(.+)\n)*/m);
  if (!m) return [];
  return [...m[0].matchAll(/^\s*-\s*(.+)$/gm)].map((x) => x[1].trim());
}

const propCache = new Map();
async function propsFor(className, depth = 0) {
  if (propCache.has(className)) return propCache.get(className);
  if (depth > 4) return new Set();
  const yaml = await fetchYaml(className);
  if (!yaml) {
    propCache.set(className, null);
    return null;
  }
  const props = parseProps(yaml, className);
  for (const parent of parseInherits(yaml)) {
    const parentProps = await propsFor(parent, depth + 1);
    if (parentProps) for (const p of parentProps) props.add(p);
  }
  propCache.set(className, props);
  return props;
}

let errors = 0;
for (const [className, sites] of created) {
  const props = await propsFor(className);
  if (!props) {
    console.log(`skip  ${className} (no reference yaml)`);
    continue;
  }
  for (const site of sites) {
    const src = fs.readFileSync(path.join(ROOT, site.file), 'utf8').split('\n');
    for (let i = site.line - 1; i < src.length; i++) {
      const line = src[i];
      if (!new RegExp(`^\\s*${site.varName}\\.`).test(line) && !new RegExp(`^\\s*${site.varName}\\s*\\.`).test(line)) {
        if (i > site.line - 1 + 40) break;
        continue;
      }
      const m = line.match(new RegExp(`^\\s*${site.varName}\\.([A-Za-z_]\\w*)\\s*=`));
      if (!m) continue;
      const prop = m[1];
      if (common.has(prop) || props.has(prop)) continue;
      console.log(`ERROR ${site.file}:${i + 1}  ${className}.${prop} does not exist`);
      errors++;
    }
  }
}

console.log(errors ? `API check failed: ${errors} bad property name(s)` : 'API check passed');
process.exit(errors ? 1 : 0);
