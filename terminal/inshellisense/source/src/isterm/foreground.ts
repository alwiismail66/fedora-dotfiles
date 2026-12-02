// Copyright (c) Microsoft Corporation.
// Licensed under the MIT License.

import { readFile } from "node:fs/promises";

type ProcInfo = { pid: number; name: string; state: string; group: number; tty: number; foreground: number; started: bigint };
type Reader = (path: string) => Promise<string>;

export function parseProcStat(text: string): ProcInfo | undefined {
  const left = text.indexOf("(");
  const right = text.lastIndexOf(")");
  if (left < 1 || right <= left) return undefined;
  const fields = text
    .slice(right + 1)
    .trim()
    .split(/\s+/);
  const pid = Number(text.slice(0, left).trim());
  if (fields.length < 20 || !Number.isInteger(pid) || !/^\d+$/.test(fields[19])) return undefined;
  const group = Number(fields[2]);
  const tty = Number(fields[4]);
  const foreground = Number(fields[5]);
  if (![group, tty, foreground].every(Number.isInteger)) return undefined;
  return { pid, name: text.slice(left + 1, right), state: fields[0], group, tty, foreground, started: BigInt(fields[19]) };
}

/** Read process names only. Never read argv, environment or terminal input. */
export async function readForegroundProgram(shellPid: number, read: Reader = (path) => readFile(path, "utf8")): Promise<string | undefined> {
  const stat = async (pid: number) => {
    try {
      return parseProcStat(await read(`/proc/${pid}/stat`));
    } catch {
      return undefined;
    }
  };
  const shell = await stat(shellPid);
  if (!shell || !shell.tty || shell.foreground <= 0) return undefined;
  const queue = [{ pid: shellPid, depth: 0 }];
  const seen = new Set<number>();
  let selected: (ProcInfo & { depth: number }) | undefined;
  while (queue.length) {
    const item = queue.shift()!;
    if (seen.has(item.pid)) continue;
    if (seen.size >= 128 || item.depth > 16) return undefined;
    seen.add(item.pid);
    const info = item.pid === shellPid ? shell : await stat(item.pid);
    if (!info || info.tty !== shell.tty) continue;
    if (info.group === shell.foreground && !["Z", "X", "T", "t"].includes(info.state)) {
      // Prefer an active descendant over a waiting launcher/interpreter.
      // For parallel peers, choose the newest process; a pipeline has no
      // universally authoritative single program.
      if (
        !selected ||
        item.depth > selected.depth ||
        (item.depth === selected.depth && (info.started > selected.started || (info.started === selected.started && info.pid > selected.pid)))
      ) {
        selected = { ...info, depth: item.depth };
      }
    }
    try {
      const children = await read(`/proc/${item.pid}/task/${item.pid}/children`);
      for (const token of children.trim().split(/\s+/)) {
        const pid = Number(token);
        if (Number.isInteger(pid) && pid > 0) queue.push({ pid, depth: item.depth + 1 });
      }
    } catch {
      // A process that exited during the scan is harmless; an unreadable
      // live process makes the scan incomplete, so retain the shell hook.
      if (await stat(item.pid)) return undefined;
    }
  }
  const after = await stat(shellPid);
  if (!after || after.started !== shell.started || after.foreground !== shell.foreground) return undefined;
  if (!selected || Array.from(selected.name).some((char) => char.charCodeAt(0) < 32 || char.charCodeAt(0) === 127)) return undefined;
  const current = await stat(selected.pid);
  if (!current || current.started !== selected.started || current.group !== shell.foreground || ["Z", "X", "T", "t"].includes(current.state)) return undefined;
  return selected.name;
}
