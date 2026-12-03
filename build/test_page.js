const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const URL=process.argv[2];const LUACODE=process.argv[3];const SHOTS=process.argv[4]||'/tmp';
 const errs=[];
 const ctx=await b.newContext({viewport:{width:1366,height:900},colorScheme:'dark'});
 const p=await ctx.newPage();p.on('pageerror',e=>errs.push(e.message));p.on('console',m=>{if(m.type()==='error')errs.push(m.text())});
 await p.goto(URL);await p.waitForTimeout(600);
 const ok=(c,m)=>{console.log((c?'ok  ':'FAIL')+' '+m);if(!c)process.exitCode=1};
 ok(await p.isVisible('#whoDlg'),'pri prvej navsteve sa pyta "Kto si?"');
 await p.screenshot({path:SHOTS+'/n-who.png'});
 await p.click('#whoDlg button[data-who="s"]');
 ok(await p.$eval('#me',e=>e.value)==='s','Som = Deveol');
 ok(await p.$eval('#fr-s',e=>e.classList.contains('me')),'moj frame zvyrazneny');
 // level
 await p.fill('#lv-s','47');await p.press('#lv-s','Tab');
 const lowChip=await p.$$eval('#app .tg2.lowl',a=>a.length);ok(lowChip>0,'questy nad levelom oznacene: '+lowChip);
 const nextNames=await p.$$eval('#next .ni a',a=>a.map(x=>x.textContent));console.log('   na rade:',nextNames.slice(0,6).join(' | '));
 // tick v Na rade
 const first=await p.$('#next .tk');const fid=await first.getAttribute('data-id');await first.click();
 ok(await p.$eval(`#app .tk[data-id="${fid}"][data-p="s"]`,e=>e.getAttribute('aria-pressed'))==='true','odskrtnutie z "Na rade" sa prejavi v zozname');
 ok(await p.$$eval('#app .tg2.wait',a=>a.length)>=1,'stav "caka na Dreamer"');
 // nav klik -> nadpis nie je pod listou
 await p.click('.nav a[data-sec="leveling"]');await p.waitForTimeout(2200);
 const top=await p.$eval('#leveling .sh',e=>e.getBoundingClientRect().top);const sh=await p.$eval('#stick',e=>e.getBoundingClientRect().bottom);
 ok(top>=sh-1&&top<sh+40,`nadpis sekcie pod listou (nadpis ${Math.round(top)} >= lista ${Math.round(sh)})`);
 ok(await p.$eval('.nav a[data-sec="leveling"]',e=>e.classList.contains('on')),'aktivna sekcia zvyraznena v navigacii');
 ok(await p.$$eval('#leveling .gcols .gcol',a=>a.length)===2,'gear v dvoch stlpcoch');
 await p.screenshot({path:SHOTS+'/n-leveling.png'});
 // zbalenie
 await p.click('[data-tog="leveling"]');ok(await p.$$eval('#leveling .row',a=>a.length)===0,'sekcia sa zbali');
 await p.click('[data-tog="leveling"]');ok(await p.$$eval('#leveling .row',a=>a.length)>0,'a rozbali');
 // porovnanie v details
 ok(await p.$eval('#porovnanie',e=>!e.open),'porovnanie zdrojov je zbalene');
 // kod: rovnake odskrtnutia ako v Lua teste -> rovnaky kod
 await p.evaluate(()=>{localStorage.clear()});
 await p.evaluate(()=>{const s=JSON.parse(localStorage.getItem('x')||'null')});
 const code=await p.evaluate(()=>{return null});
 // import Lua kodu (Prepisat vsetko)
 await p.click('#codeBtn');await p.fill('#inCode',LUACODE);await p.click('#impAll');
 const msg=await p.textContent('#codeMsg');ok(msg==='Načítané.','kod z addonu sa nacital: '+msg);
 const got=await p.$$eval('#app .tk[aria-pressed=true]',a=>a.map(x=>x.dataset.id+x.dataset.p).sort().join(','));
 ok(got==='h6s,ls1s,m1s,m5s','odskrtnutia z addonu sedia: '+got);
 const back=await p.$eval('#myCode',e=>e.value);ok(back===LUACODE,'web vyrobi identicky kod ako addon');
 await p.fill('#inCode','DUO2.abc.AAAA');await p.click('#impAll');ok((await p.textContent('#codeMsg')).includes('inej verzie'),'kod inej verzie odmietnuty');
 await p.click('#codeDlg [data-close]');
 // filter
 await p.click('.seg button[data-v="d"]');ok(await p.$$eval('#app .tk.s',a=>a.length)===0,'filter Dreamer skryje shaman stlpec');
 await p.click('.seg button[data-v="all"]');
 await p.click('#exportBtn');ok((await p.$$eval('#chunks textarea',a=>a.length))>0,'export textu funguje');await p.click('#dlg [data-close]');
 // reload drzi stav
 await p.reload();await p.waitForTimeout(400);ok(!(await p.isVisible('#whoDlg')),'po reloade sa uz nepyta');
 await p.evaluate(()=>scrollTo(0,0));await p.screenshot({path:SHOTS+'/n-desk-top.png'});
 // mobil
 const m=await b.newPage({viewport:{width:390,height:844},colorScheme:'dark',isMobile:true});m.on('pageerror',e=>errs.push(e.message));
 await m.goto(URL);await m.waitForTimeout(500);
 await m.click('#whoDlg button[data-who="d"]');await m.screenshot({path:SHOTS+'/n-mob-top.png'});
 const sth=await m.$eval('#stick',e=>e.offsetHeight);console.log('   mobil: vyska listy',sth,'px; stranka',await m.evaluate(()=>document.body.scrollHeight));
 await m.click('.nav a[data-sec="hinterlands"]');await m.waitForTimeout(2000);await m.screenshot({path:SHOTS+'/n-mob-hint.png'});
 const dh=await p.evaluate(()=>document.body.scrollHeight);console.log('   desktop vyska stranky',dh);
 ok(errs.length===0,'bez JS chyb '+errs.join(' / '));
 await b.close()})();
// odkaz s postupom: Deveol posle odkaz, Dreamer ho otvori
(async()=>{const {chromium}=require('playwright');const URL=process.argv[2];
 const ok=(c,m)=>{console.log((c?'ok  ':'FAIL')+' '+m);if(!c)process.exitCode=1};
 const b=await chromium.launch();const errs=[];
 const a=await b.newContext({viewport:{width:1366,height:900}});await a.grantPermissions(['clipboard-read','clipboard-write']);
 const p=await a.newPage();p.on('pageerror',e=>errs.push(e.message));
 await p.goto(URL);await p.click('#whoDlg button[data-who="s"]');
 await p.click('#app .tk[data-id="m1"][data-p="s"]');await p.click('#app .tk[data-id="m2"][data-p="s"]');
 await p.click('#shareBtn');const link=await p.evaluate(()=>navigator.clipboard.readText());
 ok(link.startsWith(URL+'#kod=DUO2.'),'odkaz s postupom skopirovany: '+link.slice(0,70)+'...');
 ok(await p.$eval('#dlAddon',e=>e.href)===URL+'DuoPlan.zip','tlacidlo Stiahnut addon');
 const z=await p.request.get(URL+'DuoPlan.zip');ok(z.ok()&&(await z.body()).length>10000,'DuoPlan.zip sa da stiahnut');
 // Dreamer
 const c=await b.newContext({viewport:{width:390,height:844},isMobile:true});const q=await c.newPage();q.on('pageerror',e=>errs.push(e.message));
 await q.goto(link);await q.waitForTimeout(300);
 ok(await q.isVisible('#whoDlg'),'Dreamer: najprv "Kto si?"');
 await q.click('#whoDlg button[data-who="d"]');await q.waitForTimeout(200);
 ok(await q.isVisible('#codeDlg'),'potom sa otvori nacitanie postupu');
 ok((await q.$eval('#inCode',e=>e.value))===link.split('#kod=')[1],'kod je predvyplneny');
 ok(!(await q.evaluate(()=>location.hash)),'kod zmizol z adresy');
 await q.click('#impOther');
 const got=await q.$$eval('#app .tk[aria-pressed=true]',x=>x.map(y=>y.dataset.id+y.dataset.p).sort().join(','));
 ok(got==='m1s,m2s','Dreamerovi sa nacital Deveolov postup: '+got);
 await q.click('#codeDlg [data-close]');await q.screenshot({path:(process.argv[4]||'/tmp')+'/share-mob.png'});
 // druhy odkaz uz pri znamej identite: hned dialog
 await q.goto(URL+'#kod='+link.split('#kod=')[1]);await q.waitForTimeout(300);
 ok(await q.isVisible('#codeDlg')&&!(await q.isVisible('#whoDlg')),'dalsi odkaz: rovno nacitanie, bez otazky');
 ok(errs.length===0,'bez JS chyb '+errs.join(' / '));
 await b.close()})();
