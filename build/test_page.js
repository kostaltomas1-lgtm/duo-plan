// Test stranky (Playwright). Spustenie: python3 -m http.server 8765 & ; node build/test_page.js http://localhost:8765/ [LUAKOD] [priecinok_na_screenshoty]
const {chromium}=require('playwright');
const URL=process.argv[2]||'http://localhost:8765/';
const LUACODE=process.argv[3]||'DUO2.22qq6n.gIAAgAAAAAAAAAAACAAAAAAAAAAAAAAAAAAAAAAAAA';
const SHOTS=process.argv[4]||'/tmp';
const ok=(c,m)=>{console.log((c?'ok  ':'FAIL')+' '+m);if(!c)process.exitCode=1};
(async()=>{
 const b=await chromium.launch();const errs=[];
 const a=await b.newContext({viewport:{width:1366,height:900},colorScheme:'dark'});await a.grantPermissions(['clipboard-read','clipboard-write']);
 const p=await a.newPage();p.on('pageerror',e=>errs.push(e.message));
 await p.goto(URL);await p.waitForTimeout(300);
 ok(await p.isVisible('#whoDlg'),'prva navsteva: "Kto si?"');
 await p.click('#whoDlg button[data-who="s"]');
 ok((await p.textContent('#view h1')).includes('Na rade pre Deveol'),'uvod = Na rade pre Deveol');
 ok((await p.textContent('.cur h2'))==='Maraudon','aktualny krok = Maraudon');
 await p.waitForSelector('#view .nw');ok(await p.$$eval('#view .nw',x=>x.length)===2,'na home su 2 patch novinky');
 ok(await p.$eval('#view .nw',e=>e.classList.contains('buff')&&!!e.querySelector('svg.face.happy.orc')),'buff shamana = stastny ork');
 ok(await p.$eval('#view .nw:nth-child(2)',e=>!!e.querySelector('svg.face.happy.tauren')),'buff druida = stastny tauren');
 await p.click('#view [data-newsall]');ok(await p.$$eval('#view .nw.nerf svg.face.sad.orc .tear',x=>x.length)===2,'nerf = uplakana tvar so slzami');
 await p.screenshot({path:SHOTS+'/v4-news.png'});
 const nw0=await p.$$eval('#view .nw',x=>x.length);await p.click('#view .nw [data-seen]');
 ok(await p.$$eval('#view .nw',x=>x.length)===nw0-1,'Precitane skryje novinku');
 ok(await p.evaluate(()=>JSON.parse(localStorage.getItem('wowduo-v1')).seen.length===1),'precitane sa pamata');
 const n0=await p.$$eval('#view .task',x=>x.length);ok(n0>=8,'na rade je '+n0+' uloh');
 // odskrtnutie + toast + spat
 await p.click('#view .task .ck');await p.waitForTimeout(400);
 ok(await p.isVisible('#toast.on'),'toast po odskrtnuti: '+(await p.textContent('#toastTxt')));
 ok(await p.evaluate(()=>JSON.parse(localStorage.getItem('wowduo-v1')).checks.m1.s===true),'m1 ulozene');
 await p.click('#toastUndo');ok(await p.evaluate(()=>!JSON.parse(localStorage.getItem('wowduo-v1')).checks.m1.s),'Spat vrati odskrtnutie');
 await p.click('#view .task .ck');await p.waitForTimeout(400);
 // detail
 await p.click('#view .task .tb');ok(await p.isVisible('#view .det'),'klik na ulohu rozbali detail');
 await p.screenshot({path:SHOTS+'/v2-desk-next.png'});
 // level -> Neskor
 await p.fill('[data-lvl="s"]','44');await p.press('[data-lvl="s"]','Enter');await p.waitForTimeout(100);
 await p.click('#side [data-go="teraz-0"]');
 ok(await p.$$eval('#view details.fold summary',x=>x.map(y=>y.textContent).join('|')).then(t=>t.includes('Neskôr')&&t.includes('Hotové')),'zoznam ma zlozene Neskor a Hotove');
 ok(await p.$eval('#side [data-go="teraz-0"]',e=>e.getAttribute('aria-current'))==='true','aktivny zoznam v menu');
 // partner (mate)
 await p.click('#view .task .mate');ok(await p.evaluate(()=>!!JSON.parse(localStorage.getItem('wowduo-v1')).checks.m2.d||!!Object.values(JSON.parse(localStorage.getItem('wowduo-v1')).checks).find(c=>c.d)),'klik na kamosovu bublinu odskrtne jemu');
 await p.click('#side [data-go="split"]');ok(await p.$$eval('#view .task',x=>x.length)>=2,'Rozbehnute ukazuje questy jedneho');
 // gear + porovnanie
 await p.click('#side [data-go="arm-s"]');ok((await p.textContent('#view h1'))==='Deveol','vybava Deveola');
 ok(await p.$$eval('#view .arm .sl',x=>x.length)>=17,'armory ma vsetky sloty');
 ok(await p.waitForFunction(()=>[...document.querySelectorAll('#view .arm img')].every(i=>i.complete&&i.naturalWidth>0),null,{timeout:8000}).then(()=>true,()=>false),'ikony sa nacitali');
 await p.screenshot({path:SHOTS+'/v3-armory-desk.png',fullPage:true});
 await p.click('#view [data-slot="head"]');ok(await p.isVisible('#itemDlg'),'klik na slot otvori item');
 const hid=await p.getAttribute('#itemBody [data-have]','data-have');await p.click('#itemBody [data-have]');
 ok(await p.evaluate(h=>!!JSON.parse(localStorage.getItem('wowduo-v1')).checks[h].s,hid),'Mam to odskrtne gear');
 await p.screenshot({path:SHOTS+'/v3-item.png'});await p.click('#itemDlg [data-close]');
 ok(await p.$eval('#view [data-slot="head"]',e=>e.classList.contains('have')||!!e.querySelector('.more')),'slot ukazuje stav');
 await p.click('#view [data-set="prebis-0"]');ok((await p.textContent('#view .cspec')).includes('Enhancement'),'prepnutie sady');
 await p.click('#view [data-armmode="list"]');
 ok(await p.$$eval('#view .task',x=>x.length>0&&x.every(t=>t.querySelectorAll('.ck').length===1&&!t.querySelector('.mate')&&t.querySelector('img.ti'))),'zoznam gearu: jedno policko + ikona');
 await p.click('#view [data-armmode="doll"]');
 await p.click('#side [data-go="arm-d"]');await p.click('#view [data-set="prebis-2"]');await p.click('[data-cmp]');ok(await p.isVisible('#cmpDlg'),'porovnanie zdrojov v dialogu');
 ok((await p.textContent('#cmpTitle')).includes('Feral'),'porovnanie pre spravny spec');await p.click('#cmpDlg [data-close]');
 await p.fill('[data-lvl="s"]','49');await p.press('[data-lvl="s"]','Enter');await p.click('#side [data-go="hinterlands-1"]');await p.click('#view .tb >> visible=true');await p.screenshot({path:SHOTS+'/v2-desk-list.png'});
 // dalsi zoznam
 await p.click('#view .nextl');ok((await p.textContent('#view h1'))==="Jintha'Alor (elity)",'tlacidlo Dalsi zoznam');
 // kod z addonu
 await p.click('#moreBtn');await p.click('#codeBtn');await p.fill('#inCode',LUACODE);await p.click('#impAll');
 ok((await p.textContent('#codeMsg'))==='Načítané.','kod z addonu nacitany');
 const ch=await p.evaluate(()=>{const c=JSON.parse(localStorage.getItem('wowduo-v1')).checks;return Object.entries(c).flatMap(([k,v])=>Object.entries(v).filter(([,x])=>x).map(([q])=>k+q)).sort().join(',')});
 ok(ch==='h6s,ls1s,m1s,m5s','odskrtnutia z addonu: '+ch);
 ok((await p.inputValue('#myCode'))===LUACODE,'web vyrobi rovnaky kod ako addon');
 await p.click('#codeDlg [data-close]');
 // zdielanie
 await p.click('#shareBtn');const link=await p.evaluate(()=>navigator.clipboard.readText());
 ok(link.startsWith(URL+'#kod=DUO2.'),'odkaz s postupom skopirovany');
 const z=await p.request.get(URL+'DuoPlan.zip');ok(z.ok(),'DuoPlan.zip sa da stiahnut');
 await p.click('#moreBtn');await p.click('#exportBtn');ok(await p.$$eval('#chunks textarea',x=>x.length)>0,'export textu');await p.click('#dlg [data-close]');
 // Dreamer na mobile otvori odkaz
 const c=await b.newContext({viewport:{width:390,height:844},isMobile:true,hasTouch:true,colorScheme:'dark'});const q=await c.newPage();q.on('pageerror',e=>errs.push(e.message));
 await q.goto(link);await q.waitForTimeout(300);await q.click('#whoDlg button[data-who="d"]');await q.waitForTimeout(150);
 ok(await q.isVisible('#codeDlg'),'Dreamer: po "Kto si?" sa ponukne nacitanie postupu');
 await q.click('#impOther');await q.click('#codeDlg [data-close]');
 const dch=await q.evaluate(()=>Object.entries(JSON.parse(localStorage.getItem('wowduo-v1')).checks).filter(([,v])=>v.s).map(([k])=>k).sort().join(','));
 ok(dch==='h6,ls1,m1,m5','Dreamer ma Deveolov postup: '+dch);
 await q.waitForTimeout(4500);await q.screenshot({path:SHOTS+'/v2-mob-next.png'});
 await q.click('#drawerBtn');await q.waitForTimeout(300);ok(await q.$eval('#side',e=>e.getBoundingClientRect().left>=0),'mobil: menu sa vysunie');
 await q.screenshot({path:SHOTS+'/v2-mob-drawer.png'});
 await q.click('#side [data-go="dalej-3"]');await q.waitForTimeout(300);ok(await q.$eval('#side',e=>e.getBoundingClientRect().right<=0),'po vybere sa menu zavrie');
 await q.screenshot({path:SHOTS+'/v2-mob-list.png'});
 const sw=await q.evaluate(()=>document.documentElement.scrollWidth);ok(sw<=390,'mobil bez vodorovneho posuvu ('+sw+')');
 await q.click('#drawerBtn');await q.waitForTimeout(300);await q.click('#side [data-go="arm-d"]');await q.waitForTimeout(300);
 const sw2=await q.evaluate(()=>document.documentElement.scrollWidth);ok(sw2<=390,'armory na mobile bez posuvu ('+sw2+')');
 await q.screenshot({path:SHOTS+'/v3-armory-mob.png',fullPage:true});
 ok(errs.length===0,'bez JS chyb '+errs.join(' / '));
 await b.close()})();
