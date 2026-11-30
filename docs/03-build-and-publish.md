# Build and publish

Run from the repository root:

```sh
node tools/check.mjs
node tools/api-check.mjs
node --test tools/build.test.mjs
node tools/build.mjs
```

Do not publish until checks pass and the owner approves. Creator Hub setup is in [SETUP.md](SETUP.md). A successful local build does not prove the Roblox place runs; join the private experience and test the checklist in [PROJECT_STATUS.md](../PROJECT_STATUS.md).
