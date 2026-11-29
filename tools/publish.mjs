#!/usr/bin/env node
// publish.mjs — uploads build/game.rbxlx (or .rbxl) to Roblox with the Open Cloud
// "Place Publishing" API. Needs Node 18+ (built-in fetch).
//
//   node tools/publish.mjs            -> publishes (goes live)
//   node tools/publish.mjs --saved    -> saves a version without making it live
//   node tools/publish.mjs path/to/file.rbxl
//
// Reads ROBLOX_API_KEY, ROBLOX_UNIVERSE_ID, ROBLOX_PLACE_ID from the environment or ./.env

import fs from 'node:fs';

try {
  for (const line of fs.readFileSync('.env', 'utf8').split('\n')) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
    if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
} catch {}

const { ROBLOX_API_KEY: key, ROBLOX_UNIVERSE_ID: universe, ROBLOX_PLACE_ID: place } = process.env;
const versionType = process.argv.includes('--saved') ? 'Saved' : 'Published';
const file = process.argv.slice(2).find((a) => /\.rbxlx?$/.test(a)) || 'build/game.rbxlx';

const missing = [];
if (!key) missing.push('ROBLOX_API_KEY');
if (!universe) missing.push('ROBLOX_UNIVERSE_ID');
if (!place) missing.push('ROBLOX_PLACE_ID');
if (missing.length) {
  console.error(`PUBLISH FAILED: missing ${missing.join(', ')} (put them in .env, see docs/01-setup.md)`);
  process.exit(1);
}
if (!fs.existsSync(file)) {
  console.error(`PUBLISH FAILED: ${file} not found. Run: node tools/build.mjs`);
  process.exit(1);
}

const body = fs.readFileSync(file);
const contentType = file.endsWith('.rbxlx') ? 'application/xml' : 'application/octet-stream';
const url = `https://apis.roblox.com/universes/v1/${universe}/places/${place}/versions?versionType=${versionType}`;

const hints = {
  400: 'Roblox could not read the place file. Rebuild, check src/ for odd characters, see docs/03 troubleshooting.',
  401: 'API key is invalid or expired. Make a new key (docs/01) and update .env.',
  403: 'Key lacks permission. It needs Place Publishing (write) on THIS experience, and its IP allow-list must be 0.0.0.0/0.',
  404: 'Universe ID or Place ID is wrong. Universe ID != Place ID (docs/01).',
  409: 'Conflict. Wait a few seconds and run again.',
  429: 'Rate limited. Wait a minute and run again.',
};

for (let attempt = 1; attempt <= 3; attempt++) {
  let res;
  try {
    res = await fetch(url, { method: 'POST', headers: { 'x-api-key': key, 'Content-Type': contentType }, body });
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
  console.error(`PUBLISH FAILED: HTTP ${res.status}\n${text.slice(0, 500)}\nHint: ${hints[res.status] || 'see docs/03-build-and-publish.md'}`);
  process.exit(1);
}
