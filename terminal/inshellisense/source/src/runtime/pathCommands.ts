// Copyright (c) Microsoft Corporation.
// Licensed under the MIT License.

import { access, readdir, stat } from "node:fs/promises";
import { constants } from "node:fs";
import path from "node:path";

async function mapLimit<T, R>(items: T[], limit: number, run: (item: T) => Promise<R>): Promise<R[]> {
  const result: R[] = new Array(items.length);
  let next = 0;
  await Promise.all(
    Array.from({ length: Math.min(limit, items.length) }, async () => {
      for (;;) {
        const index = next++;
        if (index >= items.length) return;
        result[index] = await run(items[index]);
      }
    }),
  );
  return result;
}

type DirectoryCache = { signature: string; entries: Map<string, { symlink: boolean; executable: boolean }>; verified: number };

/** POSIX executable discovery. Scans names/permissions only; never executes a candidate. */
export class PathCommandIndex {
  private directories = new Map<string, DirectoryCache>();
  private snapshot?: { key: string; checked: number; names: string[] };
  private pending?: { key: string; promise: Promise<string[]> };

  constructor(
    private refreshMs = 2000,
    private permissionRefreshMs = 15000,
    private now = () => performance.now(),
  ) {}

  async get(cwd: string, value: string | undefined): Promise<string[]> {
    if (process.platform === "win32" || value === undefined) return [];
    const dirs = [...new Set(value.split(path.delimiter).map((dir) => path.resolve(cwd, dir || ".")))];
    const key = JSON.stringify(dirs);
    const checked = this.now();
    if (this.snapshot?.key === key && checked - this.snapshot.checked < this.refreshMs) return this.snapshot.names;
    if (this.pending?.key === key) return this.pending.promise;
    const request = { key, promise: Promise.resolve([] as string[]) };
    request.promise = (async () => {
      const lists = await mapLimit(dirs, 4, async (dir) => {
        try {
          const info = await stat(dir);
          if (!info.isDirectory()) return [];
          const signature = `${info.dev}:${info.ino}:${info.mtimeMs}:${info.ctimeMs}`;
          const cached = this.directories.get(dir);
          const reusePermissions = cached?.signature === signature && checked - cached.verified < this.permissionRefreshMs;
          const entries = (await readdir(dir, { withFileTypes: true })).filter(
            (entry) =>
              (entry.isFile() || entry.isSymbolicLink()) && !Array.from(entry.name).some((char) => char.charCodeAt(0) < 32 || char.charCodeAt(0) === 127),
          );
          const decisions = new Map<string, { symlink: boolean; executable: boolean }>();
          const names = (
            await mapLimit(entries, 8, async (entry) => {
              const previous = reusePermissions ? cached?.entries.get(entry.name) : undefined;
              if (previous && previous.symlink === entry.isSymbolicLink()) {
                decisions.set(entry.name, previous);
                return previous.executable ? entry.name : undefined;
              }
              decisions.set(entry.name, { symlink: entry.isSymbolicLink(), executable: false });
              try {
                const filename = path.join(dir, entry.name);
                if (entry.isSymbolicLink() && !(await stat(filename)).isFile()) return undefined;
                await access(filename, constants.X_OK);
                decisions.set(entry.name, { symlink: entry.isSymbolicLink(), executable: true });
                return entry.name;
              } catch {
                return undefined;
              }
            })
          ).filter((name): name is string => name !== undefined);
          this.directories.set(dir, { signature, entries: decisions, verified: reusePermissions ? cached!.verified : checked });
          // Keep relative-PATH/cwd changes from growing the cache indefinitely.
          if (this.directories.size > 128) this.directories.delete(this.directories.keys().next().value!);
          return names;
        } catch {
          this.directories.delete(dir);
          return [];
        }
      });
      const names = [...new Set(lists.flat())].sort();
      if (this.pending === request) this.snapshot = { key, checked, names };
      return names;
    })();
    this.pending = request;
    try {
      return await request.promise;
    } finally {
      if (this.pending === request) this.pending = undefined;
    }
  }
}

const index = new PathCommandIndex();
let shellSearchPath: string | undefined;
export function setShellSearchPath(value: string): void {
  shellSearchPath = value;
}
export const getPathCommandNames = (cwd: string): Promise<string[]> => index.get(cwd, shellSearchPath ?? process.env.PATH);

/** Quote unusual executable names as one POSIX shell word, including $/'/;/spaces. */
export const quotePathCommand = (name: string): string | undefined =>
  /^[A-Za-z0-9_+.,:@%=-]+$/.test(name) ? undefined : `'${name.replaceAll("'", "'\\''")}' `;
