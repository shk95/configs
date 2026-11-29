// Check the package and its linked commands in the framework-owned prefix.
const fs = require("node:fs");
const path = require("node:path");
const [manifest, version, binDir] = process.argv.slice(2);
try {
  const pkg = JSON.parse(fs.readFileSync(manifest, "utf8"));
  const commands = typeof pkg.bin === "string" ? [pkg.name.split("/").pop()] : Object.keys(pkg.bin ?? {});
  for (const command of commands) fs.accessSync(path.join(binDir, command), fs.constants.X_OK);
  process.exitCode = version === "latest" || pkg.version === version ? 0 : 1;
} catch (error) {
  if (!["ENOENT", "EACCES"].includes(error.code) && !(error instanceof SyntaxError)) throw error;
  process.exitCode = 1;
}
