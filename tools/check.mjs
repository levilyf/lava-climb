#!/usr/bin/env node
// check.mjs — fast static check for Luau files under src/. There is no Luau compiler
// on the phone, so this catches the most common mistakes before you publish.
// Exit code 1 = errors found. Warnings do not fail the check.

import fs from 'node:fs';
import path from 'node:path';

const SRC = path.join(process.cwd(), 'src');
const files = [];
(function walk(d) {
  if (!fs.existsSync(d)) return;
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name);
    if (e.isDirectory()) walk(p);
    else if (/\.luau?$/.test(e.name)) files.push(p);
  }
})(SRC);

const side = (f) => {
  const top = path.relative(SRC, f).split(path.sep)[0];
  return top === 'server' ? 'server' : top === 'client' ? 'client' : 'shared';
};

const RULES = [
  { re: /(?<![\w.:])wait\s*\(/, level: 'error', msg: 'wait() is deprecated. Use task.wait()' },
  { re: /(?<![\w.:])spawn\s*\(/, level: 'error', msg: 'spawn() is deprecated. Use task.spawn()' },
  { re: /(?<![\w.:])delay\s*\(/, level: 'error', msg: 'delay() is deprecated. Use task.delay()' },
  { re: /:connect\s*\(/, level: 'error', msg: 'Use :Connect( with a capital C' },
  { re: /Instance\.new\(\s*["']\w+["']\s*,/, level: 'warn', msg: 'Do not pass a parent to Instance.new. Set .Parent last' },
  { re: /\bloadstring\b/, level: 'error', msg: 'loadstring is disabled in Roblox' },
  { re: /require\s*\(\s*\d+\s*\)/, level: 'error', msg: 'require(assetId) loads outside code (backdoor risk). Never do this' },
  { re: /\b(BodyVelocity|BodyPosition|BodyGyro|BodyForce|BodyAngularVelocity)\b/, level: 'warn', msg: 'Deprecated. Use LinearVelocity / AlignPosition / AlignOrientation' },
  { re: /SetPrimaryPartCFrame/, level: 'warn', msg: 'Deprecated. Use model:PivotTo()' },
  { re: /Color3\.new\(\s*\d{2,3}\s*,/, level: 'error', msg: 'Color3.new takes 0-1 values. Use Color3.fromRGB for 0-255' },
  { re: /\bLocalPlayer\b/, only: 'server', level: 'error', msg: 'LocalPlayer is nil on the server' },
  { re: /\b(ServerStorage|ServerScriptService)\b/, only: 'client', level: 'error', msg: 'Clients cannot see ServerStorage / ServerScriptService' },
  { re: /\bDataStoreService\b/, only: 'client', level: 'error', msg: 'DataStores only work on the server' },
  { re: /OnServerEvent|OnServerInvoke/, only: 'client', level: 'error', msg: 'OnServerEvent belongs in a server script' },
  { re: /\bFireServer\b|\bInvokeServer\b/, only: 'server', level: 'error', msg: 'FireServer is called from the client, not the server' },
  { re: /\bFireClient\b|\bFireAllClients\b|\bInvokeClient\b/, only: 'client', level: 'error', msg: 'FireClient/FireAllClients are server-only' },
];

function strip(src) {
  return src
    .replace(/--\[(=*)\[[\s\S]*?\]\1\]/g, (m) => m.replace(/[^\n]/g, ' '))
    .replace(/--[^\n]*/g, '')
    .replace(/\[(=*)\[[\s\S]*?\]\1\]/g, (m) => m.replace(/[^\n]/g, ' '))
    .replace(/"(?:\\.|[^"\\\n])*"/g, '""')
    .replace(/'(?:\\.|[^'\\\n])*'/g, "''")
    .replace(/`(?:\\.|[^`\\])*`/g, '``');
}

let errors = 0;
let warns = 0;
const report = (level, f, line, msg) => {
  console.log(`${level === 'error' ? 'ERROR' : 'warn '} ${path.relative(process.cwd(), f)}${line ? ':' + line : ''}  ${msg}`);
  level === 'error' ? errors++ : warns++;
};

for (const f of files) {
  const raw = fs.readFileSync(f, 'utf8');
  const code = strip(raw);
  const where = side(f);
  code.split('\n').forEach((line, i) => {
    for (const r of RULES) {
      if (r.only && r.only !== where) continue;
      if (r.re.test(line)) report(r.level, f, i + 1, r.msg);
    }
  });

  const count = (re) => (code.match(re) || []).length;
  // if-expressions ("x = if a then b else c") have a "then" but no "end", so subtract them.
  const ifExpr = count(/(?:[=(,{]|\breturn\b|\.\.)\s*if\b/g);
  const open = count(/\bfunction\b/g) + count(/\bdo\b/g) + count(/\bthen\b/g) - count(/\belseif\b/g) + count(/\brepeat\b/g) - ifExpr;
  const close = count(/\bend\b/g) + count(/\buntil\b/g);
  if (open !== close) {
    report('warn', f, 0, `block count mismatch (${open} openers vs ${close} ends). Missing/extra "end"? (heuristic, double-check before trusting)`);
  }
  for (const [a, b, name] of [['(', ')', 'parentheses'], ['{', '}', 'braces'], ['[', ']', 'brackets']]) {
    if (count(new RegExp('\\' + a, 'g')) !== count(new RegExp('\\' + b, 'g'))) report('error', f, 0, `unbalanced ${name}`);
  }

  // Calling a local function before its declaration line (Lua locals are nil until then).
  const declaredAt = new Map();
  const arity = new Map();
  code.split('\n').forEach((line, i) => {
    let m = line.match(/^\s*local\s+function\s+([A-Za-z_]\w*)\s*\(([^)]*)\)/);
    if (!m) m = line.match(/^\s*local\s+([A-Za-z_]\w*)\s*=\s*function\s*\(([^)]*)\)/);
    if (m) {
      if (!declaredAt.has(m[1])) declaredAt.set(m[1], i + 1);
      const params = m[2].trim();
      arity.set(m[1], params === '' ? 0 : params.split(',').length);
    }
  });
  code.split('\n').forEach((line, i) => {
    const re = /(?<![\w.:])([A-Za-z_]\w*)\s*\(/g;
    let m;
    while ((m = re.exec(line))) {
      const name = m[1];
      const at = declaredAt.get(name);
      if (at !== undefined && at > i + 1) {
        report('error', f, i + 1, `'${name}' is used before its declaration on line ${at}`);
      }
      const want = arity.get(name);
      if (want === undefined) continue;
      // Count call arguments at depth 1 (top level of this call; tables count as one).
      let depth = 1;
      let commas = 0;
      let has = false;
      let j = m.index + m[0].length;
      for (; j < line.length; j++) {
        const ch = line[j];
        if (ch === '(' || ch === '[' || ch === '{') {
          depth++;
          if (depth === 2) has = true;
          continue;
        }
        if (ch === ')' || ch === ']' || ch === '}') {
          depth--;
          if (depth === 0) break;
          continue;
        }
        if (depth === 1) {
          if (ch === ',') commas++;
          else if (!/\s/.test(ch)) has = true;
        }
      }
      if (!has) continue;
      const given = commas + 1;
      // Too many arguments is the bug class (shifted/extraneous args).
      // Fewer is legal Lua: trailing params become nil.
      if (given > want) {
        report('warn', f, i + 1, `'${name}' takes ${want} argument(s) but ${given} passed`);
      }
    }
  });
  if (!raw.trim()) report('warn', f, 0, 'file is empty');
}

console.log(`Checked ${files.length} files: ${errors} errors, ${warns} warnings`);
process.exit(errors ? 1 : 0);
