// Copyright (c) Microsoft Corporation.
// Licensed under the MIT License.
import chalk from "chalk";
import { resetColor } from "../utils/ansi.js";
import type { ISTermPatch } from "../isterm/pty.js";

/** The extra cells are part of the normal patch, so renderer cleanup restores them. */
export const decoratePopupNeon = (patches: ISTermPatch[], columns: number, availableLines: number, color?: string): ISTermPatch[] => {
  if (!color || patches.length === 0 || patches.length >= availableLines) return patches;
  if (patches.some(row => row.length <= 0 || row.startX < 0 || row.startX + row.length >= columns)) return patches;
  const left = Math.min(...patches.map(row => row.startX));
  const right = Math.max(...patches.map(row => row.startX + row.length));
  const neon = (text: string) => resetColor + chalk.hex(color)(text);
  return [
    ...patches.map(row => ({ ...row, length: row.length + 1, data: row.data + neon("▌") })),
    { startX: left + 1, length: right - left, data: neon("▀".repeat(right - left)) },
  ];
};
