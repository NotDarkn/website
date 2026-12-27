import { cp, mkdir, readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { join } from "node:path";
import { createHash } from "node:crypto";

const source = fileURLToPath(new URL("../", import.meta.url));

export async function publishRepo({ dir }) {
  const target = join(fileURLToPath(dir), "repo");
  await mkdir(target, { recursive: true });
  const copy = (from, to = from) =>
    cp(join(source, from), join(target, to), { recursive: true });

  for (const entry of [
    "debs",
    "depiction.json",
    "sileo-featured.json",
    "Release"
  ]) await copy(entry);
  await cp(join(source, "assets"), join(target, "assets"), {
    recursive: true,
    filter: path => !/CydiaIcon(?:@[23]x)?\.png$/.test(path),
  });
  for (const suffix of ["", "@2x", "@3x"]) {
    const icon = "CydiaIcon" + suffix + ".png";
    await copy("assets/" + icon, icon);
  }

  // A flat APT source resolves each index relative to Release.
  const release = await readFile(join(source, "Release"), "utf8");
  for (const name of ["Packages", "Packages.gz", "Packages.bz2", "Packages.xz"]) {
    const data = await readFile(join(source, "packages", name));
    const hash = createHash("sha256").update(data).digest("hex");
    if (!release.split(/\r?\n/).includes(` ${hash} ${data.length} ${name}`)) {
      throw new Error(`Release checksum mismatch for ${name}`);
    }
    await copy("packages/" + name, name);
  }
}
