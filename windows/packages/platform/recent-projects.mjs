import { lstat, mkdir, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';
import path from 'node:path';
const retention = 30 * 24 * 60 * 60 * 1000;
const maximum = 24;
const validLocation = p => typeof p === 'string' && p.length <= 32768 && path.isAbsolute(p) && path.extname(p).toLowerCase() === '.comp';
const validID = id => typeof id === 'string' && /^[0-9a-f-]{36}$/.test(id);

// Trusted paths never go to the renderer: only names and opaque identifiers do.
export class RecentProjects {
  #entries = [];
  #queue = Promise.resolve();
  constructor(directory, now = Date.now) {
    this.directory = directory;
    this.filename = path.join(directory, 'recent-projects.json');
    this.now = now;
  }
  #active() {
    const now = this.now();
    return this.#entries.filter(e => e.openedAt > now - retention && e.openedAt <= now);
  }
  async load() {
    try {
      const stat = await lstat(this.filename);
      if (!stat.isFile() || stat.size > 512 * 1024) return;
      const entries = JSON.parse(await readFile(this.filename, 'utf8'));
      this.#entries = Array.isArray(entries) ? entries
        .filter(e => e && validID(e.id) && validLocation(e.location) && Number.isSafeInteger(e.openedAt))
        .slice(0, maximum) : [];
      if (this.#active().length !== this.#entries.length) await this.#change(entries => entries);
    } catch { /* Missing or invalid preferences never prevent app startup. */ }
  }
  list() { return this.#active().map(e => ({ id: e.id, name: path.basename(e.location) })); }
  resolve(id) { return validID(id) ? this.#active().find(e => e.id === id)?.location : undefined; }
  async record(location) {
    if (!validLocation(location)) return;
    const normalized = path.normalize(location);
    await this.#change(entries => {
      const previous = entries.find(e => e.location === normalized);
      return [{ id: previous?.id ?? randomUUID(), location: normalized, openedAt: this.now() }, ...entries.filter(e => e.location !== normalized)].slice(0, maximum);
    });
  }
  async remove(ids) {
    if (!Array.isArray(ids) || ids.length > maximum || !ids.every(validID)) throw new Error('Invalid recent project IDs');
    const unwanted = new Set(ids);
    await this.#change(entries => entries.filter(e => !unwanted.has(e.id)));
    return this.list();
  }
  async #change(transform) {
    const pending = this.#queue.catch(() => {}).then(async () => {
      const next = transform(this.#active());
      if (next.length === this.#entries.length && next.every((e, i) => e === this.#entries[i])) return;
      await mkdir(this.directory, { recursive: true });
      const temporary = path.join(this.directory, '.recent-' + randomUUID());
      try {
        await writeFile(temporary, JSON.stringify(next), { flag: 'wx', mode: 0o600 });
        await rename(temporary, this.filename);
        this.#entries = next;
      } finally { await rm(temporary, { force: true }).catch(() => {}); }
    });
    this.#queue = pending;
    await pending;
  }
}
