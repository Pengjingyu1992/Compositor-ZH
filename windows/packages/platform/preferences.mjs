import { readFile, writeFile, mkdir, rename, rm } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';
import path from 'node:path';
const looks = ['system', 'light', 'dark'];

export async function getPreferences(directory) {
  let data;
  try { data = JSON.parse(await readFile(path.join(directory, 'preferences.json'), 'utf8')); } catch {}
  return { language: data?.language === 'en' ? 'en' : 'zh-Hans', appearance: looks.includes(data?.appearance) ? data.appearance : 'system' };
}
export async function getLanguage(directory) { return (await getPreferences(directory)).language; }
async function savePreferences(directory, delta) {
  await mkdir(directory, { recursive: true });
  const temporary = path.join(directory, '.preferences-' + randomUUID());
  try {
    await writeFile(temporary, JSON.stringify({ ...await getPreferences(directory), ...delta }), { flag: 'wx', mode: 0o600 });
    await rename(temporary, path.join(directory, 'preferences.json'));
  } finally { await rm(temporary, { force: true }).catch(() => {}); }
}
export async function setLanguage(directory, language) {
  if (!['en', 'zh-Hans'].includes(language)) throw new Error('Invalid language');
  await savePreferences(directory, { language });
}
export async function setAppearance(directory, appearance) {
  if (!looks.includes(appearance)) throw new Error('Invalid appearance');
  await savePreferences(directory, { appearance });
}
