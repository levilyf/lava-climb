import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));

test("generated place has no trailing bytes after closing XML tag", () => {
	const build = spawnSync(process.execPath, ["tools/build.mjs"], { cwd: root, encoding: "utf8" });
	assert.equal(build.status, 0, build.stderr);

	const xml = fs.readFileSync(new URL("../build/game.rbxlx", import.meta.url), "utf8");
	assert.ok(
		xml.endsWith("</roblox>"),
		`Roblox rejects trailing bytes after </roblox>: ${JSON.stringify(xml.slice(-20))}`,
	);
});
