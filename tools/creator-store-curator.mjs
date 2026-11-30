#!/usr/bin/env node
/**
 * Slime Smash Creator Store curator.
 *
 * Uses the documented GET search endpoint. Results are discovery candidates,
 * never auto-imported. A result is not considered safe until its model
 * hierarchy and scripts have been inspected in Studio.
 */
import fs from "node:fs/promises";
import path from "node:path";

const API = "https://apis.roblox.com/toolbox-service/v2/assets:search";
const OUTPUT = path.resolve("assets/creator-store-candidates.json");
const LIMIT = Math.max(5, Math.min(100, Number(arg("--limit") ?? 30)));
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

function moneyValue(product) {
  const money = product?.purchasePrice;
  if (!money) return null;
  const decimal = money.amount ?? money;
  if (typeof decimal === "number") return decimal;
  if (decimal.significand != null) {
    return Number(decimal.significand) * (10 ** Number(decimal.exponent ?? 0));
  }
  return null;
}

function normalize(raw, category, query) {
  const asset = raw?.asset ?? raw;
  const id = asset?.id ?? raw?.id;
  if (id == null) return null;
  const creator = raw?.creator ?? asset?.creator ?? {};
  const product = raw?.creatorStoreProduct ?? asset?.creatorStoreProduct ?? {};
  return {
    id: String(id),
    name: asset?.name ?? raw?.name ?? "",
    description: asset?.description ?? raw?.description ?? "",
    creatorName: creator?.name ?? creator?.creatorName ?? "",
    creatorId: creator?.userId ?? creator?.groupId ?? creator?.id ?? creator?.creatorId ?? null,
    creatorVerified: creator?.verified ?? creator?.hasVerifiedBadge ?? creator?.isVerified ?? null,
    price: moneyValue(product),
    purchasable: product?.purchasable ?? null,
    assetTypeId: asset?.assetTypeId ?? null,
    category,
    matchedQuery: query,
    detailUrl: `https://create.roblox.com/store/asset/${id}`,
    modelUrl: `https://www.roblox.com/library/${id}`,
    reviewStatus: "UNREVIEWED - inspect hierarchy and every script in Studio"
  };
}

async function search(category, query) {
  const params = new URLSearchParams({
    searchCategoryType: "Model",
    query,
    maxPageSize: String(LIMIT),
    pageNumber: "0",
    searchView: "Full",
    includeOnlyVerifiedCreators: "true",
    minPriceCents: "0",
    maxPriceCents: "0"
  });
  const headers = { accept: "application/json" };
  if (API_KEY) headers["x-api-key"] = API_KEY;
  const response = await fetch(`${API}?${params}`, { headers });
  const body = await response.text();
  if (!response.ok) {
    throw new Error(`Creator Store search failed (${response.status}) for "${query}": ${body.slice(0, 500)}`);
  }
  let data;
  try { data = JSON.parse(body); }
  catch { throw new Error(`Non-JSON Creator Store response for "${query}": ${body.slice(0, 300)}`); }
  const items = data.creatorStoreAssets ?? data.assets ?? [];
  if (!Array.isArray(items)) throw new Error(`Unexpected response shape for "${query}": expected creatorStoreAssets array`);
  return items.map(item => normalize(item, category, query)).filter(Boolean);
}

const all = [];
const failures = [];
for (const [category, query] of searches) {
  try {
    const results = await search(category, query);
    all.push(...results);
    console.log(`✓ ${query}: ${results.length}`);
  } catch (error) {
    failures.push({ query, error: error.message });
    console.warn(`! ${query}: ${error.message}`);
  }
  await new Promise(resolve => setTimeout(resolve, 220));
}

const unique = new Map();
for (const item of all) {
  const previous = unique.get(item.id);
  if (!previous) unique.set(item.id, item);
  else previous.alsoMatched = [...new Set([...(previous.alsoMatched ?? []), item.matchedQuery])];
}
const candidates = [...unique.values()].filter(item =>
  item.name && item.price === 0 && item.creatorVerified === true && item.purchasable !== true
);

const output = {
  generatedAt: new Date().toISOString(),
  source: "Roblox Creator Store official Toolbox Service GET search endpoint",
  apiKeyConfigured: Boolean(API_KEY),
  policy: {
    freeOnly: true,
    verifiedCreatorsOnly: true,
    autoImported: false,
    scriptsExecuted: false,
    reviewRequired: true
  },
  searchCount: searches.length,
  successfulSearchCount: searches.length - failures.length,
  failureCount: failures.length,
  candidateCount: candidates.length,
  diagnostic: candidates.length === 0 && failures.length === 0
    ? "Search succeeded but no result passed the strict free + verified creator filter. Inspect raw response fields before loosening filters."
    : null,
  candidates,
  failures
};

await fs.mkdir(path.dirname(OUTPUT), { recursive: true });
await fs.writeFile(OUTPUT, JSON.stringify(output, null, 2) + "\n");
console.log(`\nSaved ${candidates.length} free, verified candidates to ${OUTPUT}`);
if (failures.length) process.exitCode = 1;
