import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { performance } from 'node:perf_hooks';
import { ProjectSession } from '../packages/platform/project-session.mjs';
import { RecentProjects } from '../packages/platform/recent-projects.mjs';
import * as codecs from '../packages/comp-bridge/codecs.mjs';
import { filterPixels } from '../packages/comp-bridge/raster-tools.mjs';

test('24 independent print documents retain dimensions, DPI and layer names across save/open; recent cleanup never touches them', {timeout:60000}, async t=>{
 const start=performance.now(),dir=await mkdtemp(path.join(tmpdir(),'comp-family-stress-'));
 t.after(()=>rm(dir,{recursive:true,force:true}));
 const recents=new RecentProjects(path.join(dir,'settings')), session=new ProjectSession(undefined,{codecs});
 const docs=[];
 for(let n=0;n<24;n++){
  const file=path.join(dir,`proof-${n}.comp`);
  assert.ok(session.create(128+n,90+n,300).project);
  const {id,revision}=session.view().project;
  assert.ok(session.edit(id,revision,{kind:'add',type:'pixels',name:`校样 ${n}`}).project);
  const data=await session.save(id,session.revision,()=>({location:file,expected:null}));
  assert.ok(data.project,JSON.stringify(data));
  await recents.record(file);docs.push({file,id,n});
 }
 const recentIds=recents.list().map(x=>x.id);
 await recents.remove(recentIds);
 const secondList=new RecentProjects(path.join(dir,'settings'));
 await secondList.load();assert.deepEqual(secondList.list(),[]);
 for(const {file,id,n} of docs.reverse()){
  const before=await readFile(path.join(file,'manifest.json'));
  const result=await session.open(()=>file);
  assert.ok(result.project,JSON.stringify(result));
  assert.notEqual(result.project.id,id);
  const m=result.project.manifest;
  assert.deepEqual([m.width,m.height,m.resolution,m.layers[0].name],[128+n,90+n,300,`校样 ${n}`]);
  assert.deepEqual(await readFile(path.join(file,'manifest.json')),before);
 }
 assert.ok(performance.now()-start<55000,'wall-clock budget exceeded');
});

test('96 layers preserve undo/redo, mask ownership; 2048×1024 filters preserve bounded pixel buffers', {timeout:90000}, ()=>{
 const start=performance.now(), session=new ProjectSession(undefined,{codecs});
 assert.ok(session.create(128,96,72).project);
 const id=session.current.id;
 const transact=op=>{const r=session.edit(id,session.revision,op);assert.ok(r.project,JSON.stringify(r));return r.project;};
 for(let n=0;n<96;n++)transact({kind:'add',type:'pixels',name:`图层 ${n}`});
 const layers=session.current.data.manifest.layers;
 assert.equal(layers.length,96);assert.equal(new Set(layers.map(x=>x.id)).size,96);
 assert.ok(session.undoStack.length<=80);
 for(let n=0;n<96;n+=12){
  transact({kind:'mask',id:layers[n].id,action:'add'});
  transact({kind:'transformMask',id:layers[n].id,field:'origin',value:[n,n+1]});
  const layer=session.current.data.manifest.layers.find(l=>l.id===layers[n].id);
  assert.deepEqual(layer.maskPlacement.origin,[n,n+1]);
 }
 for(let i=0;i<16;i++) assert.ok(session.history(id,session.revision,'undo').project);
 for(let i=0;i<16;i++) assert.ok(session.history(id,session.revision,'redo').project);
 assert.equal(session.current.data.manifest.layers.length,96);
 assert.ok(session.historyBytes()<=256*1024**2);
 const width=2048,height=1024, data=new Uint8ClampedArray(width*height*4);
 for(let i=0;i<data.length;i+=4)data.set([i%253,(i+80)%251,(i+160)%241,255],i);
 const input={width,height,data};
 for(const kind of ['Invert','Desaturate']){
  const output=filterPixels(input,kind,{});
  assert.equal(output.data.length,data.length);
  assert.equal(output.data[3],255);assert.equal(output.data.at(-1),255);
  assert.notEqual(output.data[16],data[16]);
 }
 assert.ok(performance.now()-start<85000,'wall-clock budget exceeded');
});
