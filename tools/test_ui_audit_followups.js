/* Execute the changed AS3 bodies. Fixtures model public native fields, not Scaleform. */
'use strict';
const fs=require('fs'),path=require('path'),vm=require('vm');
const fixture=fs.readFileSync(path.join(__dirname,'test_flash_navigation_v10.js'),'utf8');
const head=fixture.slice(0,fixture.indexOf('let passed = 0;'));
const checks=String.raw`
let passed=0;
function test(name,run){run();passed++;console.log('PASS '+name);}
const definitions={};
runtime.getDefinitionByName=name=>{if(!(name in definitions))throw Error('Missing native class');return definitions[name];};
Object.defineProperty(TextField.prototype,'htmlText',{set(v){this.text=String(v).replace(/<[^>]*>/g,'').replace(/&amp;/g,'&');},get(){return this.text;}});
DisplayObjectContainer.prototype.contains=function(target){for(let p=target;p;p=p.parent)if(p===this)return true;return false;};
function row(kind,name='row'){return new MovieClip(name,kind);}
function button(parent,name){const b=parent.add(row('olympus.gui.buttons::Button',name));b.focusable=true;b.enabled=true;return b;}
function stops(u,r){const result=[];u.A11yCollectFocusables(r,result,0);return result;}
const notebook='widgets.Gameplay.Notebook.controls::';
const career='widgets.Gameplay.SimInfoHUD.CareerPanel::';
const staff='widgets.Gameplay.BusinessSummary.controls::StaffReportCellView';
const social='widgets.Gameplay.SocialMedia::SocialMediaReactionCellView';
function book(kind){const r=row(notebook+kind);r.focusable=true;r.mcButton=button(r,'mcButton');r.mcButton.Selected=false;r.mcGridView=r.add(row('olympus.views::GridView','mcGridView'));r.entry=r.mcGridView.add(row(notebook+'EntryCellView','entry'));r.entry.focusable=true;r.txtGridDescription=r.add(new TextField('txtGridDescription','Revealed description'));return r;}
for(const kind of ['ExpandableCellView','ExpandableSingleCellView'])test(kind+' uses native expand button and only expanded entries',()=>{
 const u=manager(),r=book(kind);assert.deepStrictEqual(stops(u,r),[r.mcButton]);assert(u.A11yCompositeRow(r));
 r.mcButton.Selected=true;assert.deepStrictEqual(stops(u,r),[r.mcButton,r.entry,r.txtGridDescription]);
 r.txtGridDescription.visible=false;assert.deepStrictEqual(stops(u,r),[r.mcButton,r.entry]);r.mcButton.Selected=false;assert.deepStrictEqual(stops(u,r),[r.mcButton]);
});
test('secret/scandal detail requires selection AND a nonempty native clip',()=>{
 const u=manager(),r=row(notebook+'ExpandableSecretScandalCellView');r.focusable=true;r.mcButton=button(r,'mcButton');r.mcButton.Selected=false;r.mcContent=r.add(row('olympus.controls::GUIComponent','mcContent'));r.mcContent.scrollRect={height:0};const text=r.mcContent.add(new TextField('txtDescription','Known secret'));const hidden=r.mcContent.add(row('hidden'));hidden.visible=false;hidden.add(new TextField('txtDescription','Hidden secret'));
 assert.deepStrictEqual(stops(u,r),[r.mcButton]);r.mcButton.Selected=true;assert.deepStrictEqual(stops(u,r),[r.mcButton]);r.mcContent.scrollRect.height=50;assert.deepStrictEqual(stops(u,r),[r.mcButton,text]);r.mcButton.Selected=false;assert(!u.A11yNotebookDetail(text));
});
test('unrelated notebook-like fields do not change navigation',()=>{const u=manager(),r=book('UnknownCellView');assert.deepStrictEqual(stops(u,r),[r]);assert(!u.A11yCompositeRow(r));});
function Power(){DisplayObjectContainer.call(this,'power','PerksPanel::OccultPrimaryPowerCellView');this.focusable=true;}
Power.prototype=Object.create(MovieClip.prototype);
definitions['widgets.Gameplay.PerksPanel.controls.OccultPowerCellView']=Power;
test('native occult subclasses expose only a visible minus control',()=>{
 const u=manager(),r=new Power();r.btnMinus=button(r,'btnMinus');r.btnMinus.visible=false;assert.deepStrictEqual(stops(u,r),[r]);r.btnMinus.visible=true;assert.deepStrictEqual(stops(u,r),[r,r.btnMinus]);r.visible=false;assert.deepStrictEqual(stops(u,r),[]);
});
test('minus label reads native power name and removal tooltip',()=>{
 const u=manager(),r=new Power();r.btnMinus=button(r,'btnMinus');r.TooltipExt={Data:{title:'Native power'}};r.btnMinus.TooltipExt={Data:{text:'Native remove wording'}};assert.equal(u.A11yAuditedLabel(r.btnMinus),'Native power. Native remove wording');r.btnMinus.visible=false;assert.equal(u.A11yAuditedLabel(r.btnMinus),'');
});
test('hover into minus retains power; leaving minus releases its owner',()=>{
 const u=manager(),r=new Power();r.btnMinus=button(r,'btnMinus');const other=row('other');const events=[];
 runtime.MouseEvent=function(type){this.type=type;};Object.assign(runtime.MouseEvent,{ROLL_OUT:'rollout',MOUSE_OUT:'out',ROLL_OVER:'rollover',MOUSE_OVER:'over'});
 for(const p of [r,r.btnMinus,other])p.dispatchEvent=e=>events.push([p,e.type]);u.HideTooltips=()=>{};u.A11yHoverProxy=method(tooltip,'A11yHoverProxy');u.A11yFocusHover=method(tooltip,'A11yFocusHover');
 u.A11yFocusHover(r,r.btnMinus);assert(!events.some(([p,t])=>p===r&&t==='rollout'));events.length=0;u.A11yFocusHover(r.btnMinus,other);assert(events.some(([p,t])=>p===r&&t==='rollout'));assert.equal(u.mA11ySyntheticHover,false);
});
test('business career exposes expander and only native visible employer grid',()=>{
 const u=manager(),r=row(career+'SmallBusinessCareerCellView');r.focusable=true;r.btnExpander=button(r,'btnExpander');r.mcBusinessGrid=r.add(row('olympus.views::GridView'));const employer=r.mcBusinessGrid.add(row(career+'SmallBusinessCareerInfoCellView'));employer.focusable=true;employer.btnCancel=button(employer,'btnCancel');
 assert.deepStrictEqual(stops(u,r),[r.btnExpander,employer,employer.btnCancel]);r.mcBusinessGrid.visible=false;assert.deepStrictEqual(stops(u,r),[r.btnExpander]);
});
definitions['olympus.localization.KeysGP']={SIM_INFO_TOOLTIP_QUIT_SMALL_BUSINESS_EMPLOYEE:{toString:()=> 'Quit this employment'},BUSINESS_EMPLOYEE_SKILLLEVEL:{toString:(t,l)=>t+', level '+l},BUSINESS_EMPLOYEE_SKILLED:{toString:()=> 'Skilled up'},BUSINESS_EMPLOYEE_TRAINING:{toString:()=> 'Training'}};
test('employment quit is separate, labelled with business and hidden for owners',()=>{
 const u=manager(),r=row(career+'SmallBusinessCareerInfoCellView');r.focusable=true;r.txtName=r.add(new TextField('txtName','Works at Native business'));r.btnCancel=button(r,'btnCancel');assert.equal(u.A11yActionProxy(r),r);assert.deepStrictEqual(stops(u,r),[r,r.btnCancel]);assert.equal(u.A11yAuditedLabel(r.btnCancel),'Quit this employment. Works at Native business');r.btnCancel.visible=false;assert.deepStrictEqual(stops(u,r),[r]);assert.equal(u.A11yAuditedLabel(r.btnCancel),'');
});
function skillRow(){const r=row(staff);r.focusable=true;r.txtSimName=r.add(new TextField('txtSimName','Employee'));r.mcSkill1=r.add(row('olympus.controls::GUIComponent','mcSkill1'));r.mcSkill1.GetExtension=()=>({Data:{Title:{toString:()=> 'Native skill'},CurrentLevel:4,is_training:true,has_skilled_up:false,skill_tooltip:{toString:()=> 'Native description'}}});return r;}
definitions['olympus.extensions.TooltipExtension']=function(){};
test('staff skills expose populated native holders and localized level/training',()=>{
 const u=manager(),r=skillRow();assert.deepStrictEqual(stops(u,r),[r,r.mcSkill1]);assert.equal(u.A11yAuditedLabel(r.mcSkill1),'Employee. Native skill, level 4. Training. Native description');assert(u.A11yInformational(r.mcSkill1));r.mcSkill1.visible=false;assert.deepStrictEqual(stops(u,r),[r]);assert.equal(u.A11yAuditedLabel(r.mcSkill1),'');
});
test('staff stale/empty or unrelated holders are not invented',()=>{const u=manager(),r=skillRow();r.mcSkill1.GetExtension=()=>({Data:null});assert.deepStrictEqual(stops(u,r),[r]);r.mcSkill1.GetExtension=()=>({Data:{}});r.kind='other::StaffReportCellView';assert(!u.A11yStaffSkill(r.mcSkill1));});
test('composed native action label does not repeat its tooltip wording',()=>{
 const u=manager(),r=row(career+'SmallBusinessCareerInfoCellView');r.txtName=r.add(new TextField('txtName','Works at Native business'));r.btnCancel=button(r,'btnCancel');r.btnCancel.TooltipExt={Text:'Quit this employment'};const spoken=[];runtime.CommunicationManager={PostServerCommand:(command,payload)=>spoken.push([command,decodeURIComponent(payload)])};u.A11yAnnounceDisplay(r.btnCancel,'a11y.focus_enc',true);assert.equal(spoken.length,1);assert.equal((spoken[0][1].match(/Quit this employment/g)||[]).length,1);assert(spoken[0][1].includes('Native business'));
});
test('employer and staff summary Enter only reads and cannot quit',()=>{
 for(const r of [row(career+'SmallBusinessCareerInfoCellView'),row(staff)]){const u=manager();r.focusable=true;r.enabled=true;u.mA11yFocused=r;u.mA11yKeyboard=true;u.mA11yIdxDir=0;u.mA11yPendingScope=null;u.A11yModalFrame=()=>{};u.A11ySeasonActivate=u.A11yActivateCASName=()=>false;u.A11yAnnounceDisplay=()=>{u.read=true;};u.A11ySafeDispatch=()=>{throw Error('Informational row dispatched an action');};u.A11yActivate=method(tooltip,'A11yActivate');u.A11yActivate();assert.equal(u.read,true);}
});
test('reaction label maps recycled cell index to current native data index',()=>{
 const u=manager(),r=row(social);const calls=[];u.A11yFindScrollList=()=>({});u.A11yGridLayout=()=>({GetCellIndexToDataIndex:i=>{assert.equal(i,2);return 7;},GetDataAtIndex:i=>{assert.equal(i,7);return {narrative_type:3,polarity_type:1,count:12};}});u.A11yCellIndexOf=()=>2;definitions['gamedata.Gameplay.shared.definitions.SocialMediaStaticData']={GetPostReaction:(n,p)=>{calls.push([n,p]);return {name:{toString:()=> 'Localized reaction'}};}};
 assert.equal(u.A11yAuditedLabel(r),'Localized reaction, 12');assert.deepStrictEqual(calls,[[3,1]]);u.A11yCellIndexOf=()=>-1;assert.equal(u.A11yAuditedLabel(r),'');assert.equal(calls.length,1);
});
test('reaction lookup unknowns fail closed without guessed icon names',()=>{const u=manager(),r=row(social);u.A11yFindScrollList=()=>null;u.A11yGridLayout=()=>null;assert.equal(u.A11yAuditedLabel(r),'');});
test('guided trait detail uses native localized description and Sim tokens',()=>{
 const u=manager();u.A11yGuideSimInfo=()=>({simId:'42'});u.A11yGuideTraitDescription=method(tooltip,'A11yGuideTraitDescription');runtime.CommunicationManager={CallGameService:()=>7};let tokens;definitions['gamedata.Gameplay.shared.definitions.TraitsStaticData']={GetStaticData:id=>{assert.equal(id,'trait');return {GetDescriptionStringBySimIdToken:t=>{tokens=t;return '<b>New trait</b> &amp; detail';}};}};
 assert.equal(u.A11yGuideTraitDescription('trait'),'New trait & detail');assert.deepStrictEqual({...tokens},{simId:'42',simAge:7});delete definitions['gamedata.Gameplay.shared.definitions.TraitsStaticData'];assert.equal(u.A11yGuideTraitDescription('trait'),'');
});
test('guided trait labels gain details; original values and clash filtering remain',()=>{
 const u=manager();u.A11yGuideTraitScan=()=>[{id:'g',traits:[{id:'one',title:'One',equipped:false,conflicts:[]},{id:'bad',title:'Bad',equipped:false,conflicts:['taken']},{id:'taken',title:'Taken',equipped:true,conflicts:[]}]}];u.A11yGuideEquipped=()=>[{id:'taken',conflicts:[]}];u.A11yGuideTraitDescription=()=> 'Native detail';let result;u.A11yGuideList=(...args)=>{result=args;};u.A11yGuideTraitListDialog=method(tooltip,'A11yGuideTraitListDialog');u.A11yGuideTraitListDialog({id:'g',title:'Group'});assert.deepStrictEqual([...result[3]],['One. Native detail']);assert.deepStrictEqual([...result[4]],['one']);
});
console.log(passed+' audited UI follow-up checks passed (not live-game verification).');
`;
vm.runInNewContext(head+checks,{require,console,__dirname},{filename:'ui-audit-followup-fixtures'});
