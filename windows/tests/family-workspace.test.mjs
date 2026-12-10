import {test} from 'node:test';
import assert from 'node:assert/strict';
import {mkdtemp,rm,mkdir,writeFile,readFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {RecentProjects} from '../packages/platform/recent-projects.mjs';
import {getPreferences,setLanguage,setAppearance} from '../packages/platform/preferences.mjs';
import {ProjectSession} from '../packages/platform/project-session.mjs';

async function directory(t) {
 const dir=await mkdtemp(path.join(tmpdir(),'family-workspace-'));
 t.after(()=>rm(dir,{recursive:true,force:true}));
 return dir;
}

test('recent project refreshes identity and deletes only the record',async t=>{
 const dir=await directory(t), file=path.join(dir,'example.comp');
 await mkdir(file);await writeFile(path.join(file,'manifest.json'),'synthetic project');
 let now=Date.now();
 const list=new RecentProjects(path.join(dir,'pref'),()=>now);
 await list.record(file);
 const one=list.list()[0];
 assert.deepEqual(Object.keys(one),['id','name']);
 assert.equal(one.name,'example.comp');
 assert.equal(list.resolve(file),undefined);
 assert.equal(list.resolve(one.id),file);
 now+=1000;await list.record(file);
 assert.deepEqual(list.list(),[one]);
 const reloaded=new RecentProjects(path.join(dir,'pref'),()=>now);
 await reloaded.load();assert.deepEqual(reloaded.list(),[one]);
 assert.deepEqual(await reloaded.remove([one.id]),[]);
 assert.equal(await readFile(path.join(file,'manifest.json'),'utf8'),'synthetic project');
});

test('recent entries expire independently; concurrent additions are serialized',async t=>{
 const dir=await directory(t);
 const day=86400000;let now=1700000000000;
 const list=new RecentProjects(dir,()=>now);
 await Promise.all([list.record(path.join(dir,'a.comp')),list.record(path.join(dir,'b.comp'))]);
 assert.equal(list.list().length,2);
 now+=15*day;await list.record(path.join(dir,'new.comp'));
 now+=15*day;
 assert.deepEqual(list.list().map(x=>x.name),['new.comp']);
 await assert.rejects(list.remove(['../../forged.comp']));
 await list.record(path.join(dir,'ignored.png'));
 assert.deepEqual(list.list().map(x=>x.name),['new.comp']);
});

test('appearance and language survive relaunch and do not overwrite each other',async t=>{
 const dir=await directory(t);
 await writeFile(path.join(dir,'preferences.json'),'{"language":"en"}');
 assert.deepEqual(await getPreferences(dir),{language:'en',appearance:'system'});
 await setAppearance(dir,'dark');await setLanguage(dir,'zh-Hans');
 assert.deepEqual(await getPreferences(dir),{language:'zh-Hans',appearance:'dark'});
 await assert.rejects(setAppearance(dir,'pink'));
 assert.deepEqual(await getPreferences(dir),{language:'zh-Hans',appearance:'dark'});
});

test('new A4 preset DPI is preserved in the project manifest',()=>{
 const session=new ProjectSession();
 const doc=session.create(2480,3508,300).project;
 assert.deepEqual([doc.manifest.width,doc.manifest.height,doc.manifest.resolution],[2480,3508,300]);
 assert.ok(session.create(10,10,0).error);
});
