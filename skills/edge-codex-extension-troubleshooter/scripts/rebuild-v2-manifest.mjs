import { randomBytes } from "node:crypto";
import { existsSync } from "node:fs";
import { mkdir, writeFile } from "node:fs/promises";
import { dirname } from "node:path";

const [
  outputA, outputB, appVersion, browserClientPath, codexCliPath, codexHome,
  extensionHostPath, nodePath, nodeModulesPath, nodeReplPath, resourcesPath,
  presencePid,
] = process.argv.slice(2);

if (!outputA || !outputB || !appVersion || !codexHome) {
  throw new Error("Missing output, version, or Codex home argument.");
}

for (const [name, path] of Object.entries({
  browserClientPath, codexCliPath, extensionHostPath, nodePath,
  nodeModulesPath, nodeReplPath, resourcesPath,
})) {
  if (!path || !existsSync(path)) throw new Error(`Required ${name} does not exist: ${path ?? "<missing>"}`);
}

const pid = Number(presencePid);
if (!Number.isInteger(pid) || pid <= 0) throw new Error(`Invalid presence PID: ${presencePid}`);

const now = new Date().toISOString();
const randomId = () => randomBytes(16).toString("hex");
const manifest = {
  schemaVersion: 2,
  entries: [{
    schemaVersion: 2,
    appServerProtocolVersion: 2,
    appVersion,
    channel: "prod",
    cliVersion: appVersion,
    entryId: `codex-runtime-${randomId()}`,
    extensionBuildChannels: ["prod"],
    extensionIds: ["hehggadaopoacecdllhhajmbjkdcmajg"],
    installId: `codex-install-${randomId()}`,
    nativeHostNames: ["com.openai.codexextension"],
    nativeHostProtocolVersion: 2,
    nativeHostVersion: appVersion,
    paths: {
      browserClientPath, codexCliPath, codexHome, extensionHostPath, nodePath,
      nodeModuleDirs: [nodeModulesPath], nodeReplPath, resourcesPath,
    },
    presence: { lastSeenAt: now, pid, startedAt: now },
    proxyHost: "127.0.0.1",
    proxyPort: 0,
    updatedAt: now,
  }],
};

const text = `${JSON.stringify(manifest, null, 2)}\n`;
for (const output of [outputA, outputB]) {
  await mkdir(dirname(output), { recursive: true });
  await writeFile(output, text, "utf8");
}
