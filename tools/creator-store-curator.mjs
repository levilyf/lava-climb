#!/usr/bin/env node
/**
 * Slime Smash Creator Store curator.
 *
 * Searches Roblox's official Creator Store API for free, verified-creator
 * assets. It produces a review manifest only; it never inserts assets into
 * a live game or executes model scripts.
 *
 * Usage:
 *   node tools/creator-store-curator.mjs
 *   node tools/creator-store-curator.mjs --limit 12
 *   ROBLOX_API_KEY=... node tools/creator-store-curator.mjs
 */
import fs from "node:fs/promises";
import path from "node:path";

const API = "https://apis.roblox.com/toolbox-service/v2/assets:search";
const OUTPUT = path.resolve("assets/creator-store-candidates.json");
const LIMIT = Math.max(5, Math.min(30, Number(arg("--limit") ?? 20)));
const API_KEY = process.env.ROBLOX_API_KEY || "";

function arg(name) {
  const i = process.argv.indexOf(name);
  return i >= 0 ? process.argv[i + 1] : null;
}

const searches = [
  ["environment", "low poly fantasy tree"],
  ["environment", "stylized meadow tree"],
  ["environment", "low poly flower bush"],
  ["environment", "low poly rock cliff"],
  ["environment", "floating island fantasy"],
  ["environment", "low poly grass terrain"],
  ["architecture", "fantasy village building"],
  ["architecture", "cartoon fantasy house"],
  ["architecture", "stylized bridge"],
  ["architecture", "fantasy fountain"],
  ["architecture", "cartoon shop building"],
  ["props", "low poly mushroom"],
  ["props", "low poly crystal"],
  ["props", "fantasy lamp lantern"],
  ["props", "low poly bench sign"],
  ["slime", "cute slime pet"],
  ["slime", "cartoon blob monster"],
  ["effects", "cartoon sparkle particle"],
  ["effects", "magic portal fantasy"],
  ["effects", "cartoon coin pile"]
];

function firstString(...values) {
  return values.find(v => typeof v === "string" && v.trim()) || "";
}

function normalize(raw, category, query) {
  const asset = raw?.asset ?? raw;
  const id = asset?.id ?? asset?.assetId ?? raw?.id;
  if (id == null) return null;
  const creator = asset.creator ?? raw.creator ?? {};
  const price = asset.price ?? raw.price ?? 0;
  return {
    id: String(id),
    name: firstString(asset.name, raw.name, asset.title, raw.title),
    description: firstString(asset.description, raw.description),
    creatorName: firstString(creator.name, creator.creatorName, asset.creatorName, raw.creatorName),
    creatorId: creator.id ?? creator.creatorId ?? asset.creatorId ?? raw.creatorId ?? null,
    creatorVerified: creator.hasVerifiedBadge ?? creator.isVerified ?? asset.creatorVerified ?? raw.creatorVerified ?? null,
    price,
    assetType: firstString(asset.assetType, asset.type, raw.assetType, raw.type),
    category,
    matchedQuery: query,
    favoriteCount: asset.favoriteCount ?? raw.favoriteCount ?? null,
    ratings: asset.ratings ?? raw.ratings ?? null,
    detailUrl: `https://create.roblox.com/store/asset/${id}`,
    modelUrl: `https://www.roblox.com/library/${id}`
  };
}

async function search(category, query) {
  const body = {
    searchCategoryType: "Model",
    query,
    maxPageSize: LIMIT,
    pageNumber: 0,
    searchView: "Full",
    includeOnlyVerifiedCreators: true,
    minPriceCents: 0,
    maxPriceCents: 0
  };
  const headers = { "content-type": "application/json", accept: "application/json" };
  if (API_KEY) headers["x-api-key"] = API_KEY;
  const response = await fetch(API, { method: "POST", headers, body: JSON.stringify(body) });
  if (!response.ok) {
    const detail = (await response.text()).slice(0, 500);
    throw new Error(`Creator Store search failed (${response.status}) for "${query}": ${detail}`);
  }
  const data = await response.json();
  const items = data.creatorStoreAssets ?? data.assets ?? data.results ?? [];
  return items.map(item => normalize(item, category, query)).filter(Boolean);
}

const all = [];
for (const [category, query] of searches) {
  try {
    const results = await search(category, query);
    all.push(...results);
    console.log(`✓ ${query}: ${results.length}`);
  } catch (error) {
    console.warn(`! ${query}: ${error.message}`);
  }
  await new Promise(resolve => setTimeout(resolve, 180));
}

const unique = new Map();
for (const item of all) {
  const existing = unique.get(item.id);
  if (!existing) unique.set(item.id, item);
  else existing.alsoMatched = [...new Set([...(existing.alsoMatched ?? []), item.matchedQuery])];
}
const candidates = [...unique.values()].filter(item => {
  const free = item.price === 0 || item.price === "0" || item.price == null;
  return free && item.name;
}).sort((a, b) => (Number(b.favoriteCount) || 0) - (Number(a.favoriteCount) || 0));

const output = {
  generatedAt: new Date().toISOString(),
  source: "Roblox Creator Store official Toolbox Service API",
  policy: {
    freeOnly: true,
    verifiedCreatorsOnly: true,
    autoImported: false,
    scriptsExecuted: false,
    reviewRequired: true
  },
  searchCount: searches.length,
  candidateCount: candidates.length,
  candidates
};

await fs.mkdir(path.dirname(OUTPUT), { recursive: true });
await fs.writeFile(OUTPUT, JSON.stringify(output, null, 2) + "\n");
console.log(`\nSaved ${candidates.length} unique candidates to ${OUTPUT}`);
if (!candidates.length) {
  console.log("No results were returned. Check API access/schema and rerun; no assets were imported.");
}
