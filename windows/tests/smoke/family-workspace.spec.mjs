import {test,expect,_electron} from '@playwright/test';
import {mkdtemp,rm,readFile} from 'node:fs/promises';
import path from 'node:path';
import {tmpdir} from 'node:os';
import {fixture} from '../fixtures.mjs';
import {smokeExecutable,smokeArgs,smokeEnv} from './electron-launch.mjs';

test('packaged app persists appearance, creates print presets, and clearing recents does not delete projects',async()=>{
 test.setTimeout(90000);
 const temp=await mkdtemp(path.join(tmpdir(),'comp-family-packaged-'));
 let instance;
 const file=path.join(temp,'synthetic.comp');
 const launch=()=>_electron.launch({executablePath:smokeExecutable(),args:smokeArgs(),env:smokeEnv(temp)});
 try{
  await fixture(file);
  const original=await readFile(path.join(file,'manifest.json'));
  instance=await launch();
  let page=await instance.firstWindow();
  await page.getByTestId('language').selectOption('zh-Hans');
  for(const mode of ['light','dark','system','dark']){
   const appearance=page.getByTestId('appearance');
   await appearance.selectOption(mode);await expect(appearance).toBeEnabled();
   await expect.poll(()=>instance.evaluate(({nativeTheme})=>nativeTheme.themeSource)).toBe(mode);
  }
  for(const [preset,dpi] of [['a4','300'],['1080p','72'],['a4','300']]){
   await page.getByTestId('home-new').click();
   await page.getByTestId('canvas-preset').selectOption(preset);
   await expect(page.getByTestId('canvas-dpi')).toHaveValue(dpi);
   await page.getByRole('dialog').locator('button[type=button]').last().click();
   await expect(page.getByRole('dialog')).toHaveCount(0);
  }
  await instance.evaluate(({dialog},p)=>{
   dialog.showOpenDialog=async()=>({canceled:false,filePaths:[p]});
   dialog.showMessageBox=async()=>({response:1});
  },file);
  await page.getByTestId('open-project').click();
  for(let i=0;i<8;i++){
   await expect(page.getByTestId('rendered-canvas')).toBeVisible();
   await page.getByTestId('close-project').click();
   const row=page.locator('.recent-list').getByRole('button',{name:'synthetic.comp'});
   await expect(row).toBeVisible();await row.click();
  }
  await page.getByTestId('close-project').click();
  await page.getByTestId('manage-recents').click();
  await page.getByRole('checkbox').check();
  await page.getByTestId('forget-recents').click();
  await expect(page.locator('.recent-empty')).toBeVisible();
  expect(await readFile(path.join(file,'manifest.json'))).toEqual(original);
  await expect(page.locator('[role=alert]')).toHaveCount(0);
  await instance.close();instance=undefined;
  instance=await launch();page=await instance.firstWindow();
  await expect(page.getByTestId('appearance')).toHaveValue('dark');
  await expect(page.locator('.recent-empty')).toBeVisible();
 }finally{
  await instance?.close();
  await rm(temp,{recursive:true,force:true});
 }
});
