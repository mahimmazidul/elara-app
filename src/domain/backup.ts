// Passphrase-encrypted export of the cycle dates, and nothing else: no
// location, no notes, no symptoms. PBKDF2 (SHA-256) -> AES-GCM, via WebCrypto.
// The native app uses the same envelope so a file moves between them.

import type { CycleEntry } from "./types";

const b64 = (buf: ArrayBuffer | Uint8Array) => {
  const bytes = buf instanceof Uint8Array ? buf : new Uint8Array(buf);
  let s = "";
  bytes.forEach((b) => (s += String.fromCharCode(b)));
  return btoa(s);
};
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
const ITER = 250_000;

async function keyFor(pass: string, salt: Uint8Array, iter: number) {
  const base = await crypto.subtle.importKey("raw", new TextEncoder().encode(pass), "PBKDF2", false, ["deriveKey"]);
  return crypto.subtle.deriveKey(
    { name: "PBKDF2", salt: salt as BufferSource, iterations: iter, hash: "SHA-256" },
    base,
    { name: "AES-GCM", length: 256 },
    false,
    ["encrypt", "decrypt"],
  );
}

export async function exportBackup(cycles: CycleEntry[], pass: string): Promise<Blob> {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const key = await keyFor(pass, salt, ITER);
  const payload = new TextEncoder().encode(JSON.stringify({ cycles: cycles.map((c) => ({ start: c.start, periodLength: c.periodLength })) }));
  const data = await crypto.subtle.encrypt({ name: "AES-GCM", iv: iv as BufferSource }, key, payload);
  return new Blob(
    [JSON.stringify({ app: "elara", v: 1, kdf: "pbkdf2-sha256", iter: ITER, salt: b64(salt), iv: b64(iv), data: b64(data) })],
    { type: "application/json" },
  );
}

export async function importBackup(file: File, pass: string): Promise<CycleEntry[]> {
  const env = JSON.parse(await file.text());
  if (env.app !== "elara") throw new Error("That is not an Elara backup.");
  try {
    const key = await keyFor(pass, unb64(env.salt), env.iter);
    const plain = await crypto.subtle.decrypt({ name: "AES-GCM", iv: unb64(env.iv) as BufferSource }, key, unb64(env.data) as BufferSource);
    const parsed = JSON.parse(new TextDecoder().decode(plain)) as { cycles: { start: string; periodLength?: number }[] };
    return parsed.cycles.map((c, i) => ({ id: `r${Date.now()}${i}`, start: c.start, periodLength: c.periodLength }));
  } catch {
    throw new Error("The passphrase is wrong, or the file is damaged.");
  }
}
