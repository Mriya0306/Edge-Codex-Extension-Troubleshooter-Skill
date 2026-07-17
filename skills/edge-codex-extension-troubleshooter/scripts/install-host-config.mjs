import { existsSync } from "node:fs";
import { pathToFileURL } from "node:url";

const [installerPath, codexCliPath, nodePath, nodeReplPath] = process.argv.slice(2);
const required = { installerPath, codexCliPath, nodePath, nodeReplPath };

for (const [name, path] of Object.entries(required)) {
  if (!path || !existsSync(path)) {
    throw new Error(`Required ${name} does not exist: ${path ?? "<missing>"}`);
  }
}

const { install } = await import(pathToFileURL(installerPath).href);
await install({ appServerRuntimePaths: { codexCliPath, nodePath, nodeReplPath } });
