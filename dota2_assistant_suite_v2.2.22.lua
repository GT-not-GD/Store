local NX={version="2.2.22",name="DOTA2 · Assistant Suite",pages={},modules={},errors={},controls={},lang="en"}
local ar,bs=Menu,Input
local BC=Enum.ButtonCode
local iI="nexus_suite_v1"
local function ao(fn,...)if type(fn)~="function"then return nil end;local ok,a,b,c=pcall(fn,...);if ok then return a,b,c end end
local function read(k,d)local v=ao(Config and Config.ReadString,iI,k,d);return type(v)=="string"and v or d end
local function write(k,v)ao(Config and Config.WriteString,iI,k,tostring(v))end
NX.lang="en"
local function now()return ao(GlobalVars and GlobalVars.GetRealTime)or os.clock()end
function NX.error(page,eR,err)
local hC=tostring(err);local key=(page and page.id or"ui")..eR..hC
if NX.lastErrorKey~=key or now()-(NX.lastErrorAt or 0)>5 then
NX.lastErrorKey=key;NX.lastErrorAt=now();NX.errors[# NX.errors+1]={module=page and page.title or"DOTA2 · Assistant Suite",where=eR,message=hC}
if# NX.errors>32 then table.remove(NX.errors,1)end
ao(Log and Log.Write,"[DOTA2 Assistant Suite] "..(page and page.id or"ui").." / "..eR..": "..hC)
end
if page then page.lastError=eR..": "..hC end
end
local function bc(page,eR,fn,...)
local ok,a,b=pcall(fn,...);if not ok then NX.error(page,eR,a);return false,nil end;return true,a,b
end
local gH={item_magic_stick="Magic Stick",item_magic_wand="Magic Wand",item_holy_locket="Holy Locket",item_faerie_fire="Faerie Fire",item_famango="Famango",item_great_famango="Great Famango",item_greater_famango="Greater Famango",item_mekansm="Mekansm",item_guardian_greaves="Guardian Greaves",item_cheese="Cheese",item_pavise="Pavise",item_solar_crest="Solar Crest",item_glimmer_cape="Glimmer Cape",item_crimson_guard="Crimson Guard",item_pipe="Pipe of Insight",item_ash_legion_shield="Ash Legion Shield",item_manta="Manta Style",item_bottle="Bottle / Illusion",chaos_knight_phantasm="Chaos Knight / Phantasm",naga_siren_mirror_image="Naga Siren / Mirror Image",phantom_lancer_doppelwalk="Phantom Lancer / Doppelganger",terrorblade_conjure_image="Terrorblade / Conjure Image",spectre_haunt="Spectre / Haunt"}
function NX.t(en)en=tostring(en or"");return gH[en]or en end
function NX.L(_,en)return en end
function NX.save(c)
if c.kind=="button"or c.kind=="input"or c.transient then return end
local v
if c.kind=="multi"then local out={};for i,it in ipairs(c.items)do out[i]=c.value[it.id]and"1"or"0"end;v=table.concat(out,"")
elseif c.kind=="switch"then v=c.value and"1"or"0"else v=tostring(c.value)end
write(c.id,v)
end
local K={}
function K:Set(value)
if self.kind=="button"then return self end
if self.kind=="switch"then value=value==true
elseif self.kind=="slider"then value=math.max(self.min,math.min(self.max,tonumber(value)or self.min));if self.integer then value=math.floor(value+0.5)end
elseif self.kind=="combo"then value=math.max(0,math.min(math.max(0,# self.items-1),tonumber(value)or 0))
elseif self.kind=="input"then value=tostring(value or"")
elseif self.kind=="multi"and type(value)~="table"then return self end
local aC=self.value~=value;self.value=value
if aC then NX.save(self);if NX.syncNative and not self.acceptNative then NX.syncNative(self)end;self.acceptNative=nil;if self.callback and not self.inCallback then self.inCallback=true;bc(self.page,"setting:"..self.label,self.callback,self);self.inCallback=false end end
return self
end
function K:SetCallback(fn,go)self.callback=fn;if go and fn then bc(self.page,"init:"..self.label,fn,self)end;return self end
function K:Name(v)if v then self.display=v;return self end;return self.display or self.label end
function K:Type()return self.kind end
function K:List()return self.items end
function K:Parent()return self.parent or self end
local function node(page,X,label,aG)return setmetatable({page=page,path=X,label=label,parent=aG,visible=true},{__index=K})end
local function b0(aG,kind,label,default,h3)
local p=aG.page;local id=p.id.."/"..aG.path.."/"..label
local c=node(p,aG.path,label,aG);c.id=id;c.kind=kind;c.group=aG.label;c.value=default
if h3 then for k,v in pairs(h3)do c[k]=v end end
local eo=read(id,"");c.hasSaved=eo~=""
if kind=="multi"then
c.items={};c.value={}
for i,it in ipairs(h3.entries or{})do local key=type(it)=="table"and it[1]or it;local checked=type(it)=="table"and it[3]~=false or type(it)~="table"
c.items[i]={id=key,label=key,image=type(it)=="table"and it[2]or nil};c.value[key]=eo~=""and eo:sub(i,i)=="1"or eo==""and checked
end
elseif eo~=""and kind~="button"and kind~="input"then
if kind=="switch"then c.value=eo=="1"elseif kind=="slider"or kind=="combo"or kind=="bind"then c.value=tonumber(eo)or default end
end
if kind=="slider"then c.value=math.max(c.min,math.min(c.max,c.value))end
if kind=="combo"then c.value=math.max(0,math.min(math.max(0,# c.items-1),c.value))end
p.controls[# p.controls+1]=c;NX.controls[# NX.controls+1]=c
if not p.primary and kind=="switch"and(label=="Enable"or label=="Enable Auto Toggle")then p.primary=c end
if NX.mount then NX.mount(c)end
return c
end
function K:Create(label)return node(self.page,self.path.."/"..label,label,self)end
function K:Switch(label,default,hy)return b0(self,"switch",label,default,{icon=hy})end
function K:Slider(label,ia,h9,default,iC)return b0(self,"slider",label,default,{min=ia,max=h9,fmt=iC,integer=ia%1==0 and h9%1==0 and default%1==0})end
K.SliderInt=K.Slider;K.SliderFloat=K.Slider
function K:Combo(label,gY,default)return b0(self,"combo",label,default or 0,{items=gY})end
function K:Bind(label,default)return b0(self,"bind",label,default or BC.KEY_NONE)end
function K:Input(label,default)return b0(self,"input",label,default or"")end
function K:Button(label,fn)return b0(self,"button",label,nil,{action=fn})end
function K:MultiSelect(label,aS)return b0(self,"multi",label,{},{entries=aS})end
K.MultiCombo=K.MultiSelect
function NX.menu(page)
local m={}
function m.Create(...)local hV={...};return node(page,table.concat(hV,"/"),hV[# hV]or page.title)end
function m.Find(...)return m.Create(...)end
function m.Style(k)return ao(ar and ar.Style,k)end
setmetatable(m,{__index=ar});return m
end
NX.groups={};NX.tabs={};NX.entries={};NX.groupLabels={};NX.sections={}
local function B(c,cO,...)
local h=c and c.native
if not h or type(h[cO])~="function"then return nil end
local ok,a,b=pcall(h[cO],h,...)
if not ok then NX.error(c.page,"native:"..cO,a);return nil end
return a,b
end
local function h4(a,b)
if type(a)~="table"or type(b)~="table"then return a==b end
for k,v in pairs(a)do if b[k]~=v then return false end end
for k,v in pairs(b)do if a[k]~=v then return false end end
return true
end
function NX.pull(c)
if not c.native or c.syncing or c.kind=="button"then return end
local value
if c.kind=="multi"then
value={};for _,it in ipairs(c.items)do local v=B(c,"Get",it.id);if type(v)~="boolean"then return end;value[it.id]=v end
else
value=B(c,"Get");if value==nil then return end
if c.kind=="bind"then
local cz=B(c,"Get",1)
if cz~=nil and cz~=c.secondary then c.secondary=cz;write(c.id.."/secondary",cz)end
end
end
if not h4(c.value,value)then
c.acceptNative=true;c:Set(value);c.acceptNative=nil
end
end
function NX.syncNative(c)
if not c.native then return end
c.syncing=true
if c.kind=="multi"then local enabled={};for _,it in ipairs(c.items)do if c.value[it.id]then enabled[# enabled+1]=it.id end end;B(c,"Set",enabled)
elseif c.kind=="bind"then B(c,"Set",c.value,c.secondary or BC.KEY_NONE)
else B(c,"Set",c.value)end
c.syncing=false
end
function K:Get(key)
NX.pull(self)
if self.kind=="multi"and key~=nil then return self.value[key]==true end
return self.value
end
function K:Disabled(v)
if v==nil then return self.disabled==true end
self.disabled=v==true;B(self,"Disabled",self.disabled);return self
end
function K:Visible(v)
if v==nil then return self.visible~=false end
self.visible=v~=false;B(self,"Visible",self.visible);return self
end
function K:ToolTip(v)
if v==nil then return self.tip end
self.tip=v;B(self,"ToolTip",NX.t(v));return self
end
function K:ForceLocalization(v)self.display=v;B(self,"ForceLocalization",NX.t(v));return self end
function K:Icon(v)self.icon=v;B(self,"Icon",v);return self end
function K:Image(v)self.image=v;B(self,"Image",v);return self end
function K:MouseBinding(...)B(self,"MouseBinding",...);return self end
function K:Properties(...)B(self,"Properties",...);return self end
function K:IsPressed()return not NX.blocksInput()and B(self,"IsPressed")==true end
function K:IsDown()return not NX.blocksInput()and B(self,"IsDown")==true end
function K:IsToggled()return not NX.blocksInput()and B(self,"IsToggled")==true end
function K:Update(gY)
self.items=gY or{}
if self.kind=="combo"then
local index=math.max(0,math.min(# self.items-1,self.value or 0));local bv={}
for i,label in ipairs(self.items)do bv[i]=NX.t(label)end
self.syncing=true;B(self,"Update",bv,index);B(self,"Set",index);self.syncing=false
if self.value~=index then self:Set(index)end
end
return self
end
function K:UpdateToolTips(iu)
self.itemTips=iu;local bv={}
for k,v in pairs(iu or{})do bv[k]=NX.t(k)~=k and NX.t(k)or NX.t(v)end
B(self,"UpdateToolTips",bv);return self
end
function K:Gear(label)
local n=self:Create(label or self.label);n.gearOwner=self;return n
end
NX.nativeImagePaths={
heroes={"panorama/images/heroes/icons/npc_dota_hero_invoker_png.vtex_c"},
visage={"panorama/images/heroes/icons/npc_dota_hero_visage_png.vtex_c"},
equipment={"~/items_square/berserkers_sabatons_png.png","panorama/images/items/berserkers_sabatons_png.vtex_c","~/items_square/armlet_png.png","panorama/images/items/armlet_png.vtex_c"},
courier={"panorama/images/items/gem_png.vtex_c"},
cursor={"~/items_square/force_staff_png.png","panorama/images/items/force_staff_png.vtex_c"},
units={"~/items_square/manta_png.png","panorama/images/items/manta_png.vtex_c"}
}
NX.nativeImageCache={}
function NX.gameImage(id)
local bq=NX.nativeImageCache[id]
if bq then return bq.handle,bq.path end
local g8=assert(NX.nativeImagePaths[id],"unknown game image")
for _,X in ipairs(g8)do
local handle=ao(Render and Render.LoadImage,X)
if type(handle)=="number"and handle>0 then NX.nativeImageCache[id]={handle=handle,path=X};return handle,X end
end
NX.nativeImageCache[id]={path=g8[1]};return nil,g8[1]
end
local function cl(id)
local key=id
if NX.entries[key]then NX.entries[id]=NX.entries[key];return NX.entries[key]end
local f8={icewall={"Hero List","Invoker","heroes"},armlet={"Item List","Armlet & Sabatons","equipment"},courier={"Courier List","Courier Gem","courier"},cursor={"Item List","Cursor Cast","cursor"},units={"Unit List","Unit Controller","units"},visage={"Hero List","Visage","heroes"}}
local n=assert(f8[key],"unknown module category")
local bQ=assert(ar.Create(NX.name,n[1],n[2]),"Native sidebar entry creation failed")
NX.entries[key]=bQ;NX.entries[id]=bQ;NX.sections[n[3]=="cursor"and"equipment"or n[3]]=ao(bQ.Parent,bQ)
local _,X=NX.gameImage(key=="visage"and"visage"or n[3]);bQ:Image(X)
local gQ={icewall={"npc_dota_hero_invoker",74,"DOTA_ATTRIBUTE_INTELLECT",2},visage={"npc_dota_hero_visage",92,"DOTA_ATTRIBUTE_ALL",3}}
local bk=gQ[key]
if bk then
local e0=ao(Engine and Engine.GetHeroIDByName,bk[1])
if type(e0)~="number"or e0<=0 then e0=bk[2]end
local de=ao(function()return Enum.Attributes[bk[3]]end)
if type(de)~="number"then de=bk[4]end
local ok,result=pcall(function()if type(bQ.LinkHero)~="function"then return false end;return bQ:LinkHero(e0,de)~=false end)
NX.heroLink=NX.heroLink or{};NX.heroLink[key]=ok and result==true
if not NX.heroLink[key]then ao(Log and Log.Write,"[DOTA2 Assistant Suite] Hero linking unavailable: "..bk[1])end
end
return bQ
end
local function fE(c)
local aG=(c.page.id=="icewall"and c.label=="Debug")and c or c.parent
if aG.nativeGroup then return aG.nativeGroup end
if aG.gearOwner then
if not aG.native then aG.native=assert(aG.gearOwner.native:Gear(aG.label));NX.groupLabels[# NX.groupLabels+1]={native=aG.native,label=aG.label}end
return aG.native
end
local id=c.page.id;local tab,group,eG
if id=="units"and c.label=="Auto Alacrity on Push Spirits"then
id="icewall";tab="Main Settings";group="Alacrity";eG="Right"
elseif id=="armlet"then
if c.group=="Auto Toggle Controls"then tab="Main Settings";group=c.group;eG="Left"
elseif c.group=="Toggle Threshold Settings"then tab="Auto Usage";group=c.group;eG="Left"
else tab="Auto Usage";group=c.group;eG="Right"end
elseif id=="visage"then tab="Main Settings";group=c.group=="TP Protection"and"TP Protection"or"Familiar Recall";eG="Left"
elseif id=="icewall"then
tab="Main Settings";group="Ice Wall Assist";eG="Left"
elseif id=="units"then
tab=c.group=="Logs"and"Logs"or"Main Settings";group=c.group=="Logs"and"Unit Controller Logs"or"Unit Controller";eG="Left"elseif id=="courier"then tab="Main Settings";group="Settings";eG="Left"
elseif id=="cursor"then tab="Main Settings";group="Cast toward Cursor";eG="Left"end
assert(tab and group,"Unknown native layout route: "..tostring(id))
local bQ=cl(id);local gJ=id
local fe=gJ.."/"..tab
if not NX.tabs[fe]then NX.tabs[fe]=bQ:Create(tab)end
local key=fe.."/"..group
if not NX.groups[key]then
NX.groups[key]=NX.tabs[fe]:Create(group,Enum.GroupSide[eG])
NX.groupLabels[# NX.groupLabels+1]={native=NX.groups[key],label=group}
NX.groups[key]:ForceLocalization(NX.t(group))
end
return NX.groups[key]
end
local cc={
icewall={["Export Debug Log"]=true,["Previous Log Page"]=true,["Next Log Page"]=true,["Exported Log (Ctrl+A, Ctrl+C)"]=true}
}
function NX.mount(c)
if c.page.id=="icewall"and c.group=="Debug Tools"then return end
if cc[c.page.id]and cc[c.page.id][c.label]then c.legacyLog=true;return end
local group=fE(c);local kind=c.kind;local h
if kind=="switch"then h=group:Switch(c.label,c.value,c.icon)
elseif kind=="slider"then h=group:Slider(c.label,c.min,c.max,c.value,c.fmt)
elseif kind=="combo"then local gZ={};for i,v in ipairs(c.items)do gZ[i]=NX.t(v)end;h=group:Combo(c.label,gZ,c.value)
elseif kind=="bind"then h=group:Bind(c.label,c.value)
elseif kind=="input"then h=group:Input(c.label,c.value)
elseif kind=="button"then h=group:Button(c.label,function()if c.action then bc(c.page,"button:"..c.label,c.action,c)end end)
elseif kind=="multi"then
local aS={};for i,it in ipairs(c.items)do aS[i]={it.id,it.image,c.value[it.id]}end
h=group:MultiSelect(c.label,aS,true)
end
assert(h,"Umbrella native widget creation failed: "..c.label);c.native=h
if kind=="bind"then c.secondary=tonumber(read(c.id.."/secondary",""))or B(c,"Get",1)or BC.KEY_NONE end
if c.hasSaved and kind~="button"then NX.syncNative(c)end
B(c,"ForceLocalization",NX.t(c.display or c.label))
if kind~="button"then
NX.pull(c)
h:SetCallback(function()if not c.syncing then NX.pull(c)end end)
end
end
function NX.refreshLanguage()
for _,g in ipairs(NX.groupLabels)do ao(g.native.ForceLocalization,g.native,NX.t(g.label))end
for _,c in ipairs(NX.controls)do
B(c,"ForceLocalization",NX.t(c.display or c.label))
if c.tip then B(c,"ToolTip",NX.t(c.tip))end
if c.kind=="combo"then c:Update(c.items)end
if c.itemTips then c:UpdateToolTips(c.itemTips)end
end
end
function NX.pollNative()
local frame=ao(GlobalVars and GlobalVars.GetFrameCount)
if type(frame)=="number"and frame==frame and frame>=0 and frame<math.huge then
if NX.lastNativePollFrame==frame then return end
NX.lastNativePollFrame=frame
else NX.lastNativePollFrame=nil end
for _,c in ipairs(NX.controls)do NX.pull(c)end
end
function NX.blocksInput()return ao(bs and bs.IsInputCaptured)==true end
function NX.input()return bs end
function NX.heroBusy()
local page=NX.pages[2];return page and page.module and ao(page.module.__nexusBusy)==true
end
function NX.add(id,iv,hJ,hK,h_)
local page={id=id,title=iv,tagline=hJ,version=hK,controls={},index=# NX.pages+1}
NX.pages[# NX.pages+1]=page
local ok,hu=pcall(h_,NX.menu(page),NX.input())
if not ok or type(hu)~="table"then page.loadError=tostring(hu);NX.error(page,"load",hu)
else page.module=hu;NX.modules[# NX.modules+1]=page end
return page
end
cl("icewall");cl("visage");cl("armlet");cl("courier")
NX.add("armlet","Armlet & Sabatons","Confirmed threats. Controlled recovery.","v4.0",function(Menu,Input)
local eH="ArmletSabatons-v4.0"
local function cS(message)
if Log and Log.Write then pcall(Log.Write,"["..eH.."] "..message)end
end
cS("LOADED: Armlet & Sabatons Auto Toggle; threshold caps: Armlet 500 HP / Sabatons 600 HP")
local hd="item_berserkers_sabatons"
local fL="item_armlet"
local eu="Armlet & Sabatons"
local cH="sabatons_threshold"
local ds="panorama/images/items/"
local cR="~/items_square/"
local fa="panorama/images/spellicons/"
local cr=ds.."berserkers_sabatons_png.vtex_c"
local bf=0.05
local aj=0.036
local ex=3.5
local fp=1.0
local gk=0.35
local ad=200
local cb=20
local c9=30*cb
local dE=25*cb
local aw=c9
local ff=45
local dJ=0.10
local fC=1.1
local cq=0.75
local aO=0.06
local bU=1.0
local bC=0.55
local bw=0.65
local aQ=1.5
local a5=0.40
local c_=0.16
local b9="viper_poison_attack"
local a6="modifier_viper_poison_attack_slow"
local dO=Localizer.Get("Miscellaneous")=="Прочее"
local e_={
{name="item_magic_stick",menuOrder=5,charges=true},
{name="item_magic_wand",menuOrder=4,charges=true},
{name="item_holy_locket",menuOrder=3,charges=true,selfCast=true},
{name="item_faerie_fire",menuOrder=6},
{name="item_famango",menuOrder=7},
{name="item_great_famango",menuOrder=8},
{name="item_greater_famango",menuOrder=9},
{name="item_mekansm",menuOrder=2},
{name="item_guardian_greaves",menuOrder=1},
{name="item_cheese",menuOrder=10},
}
local e9={
{name="item_pavise",menuOrder=5,selfCast=true},
{name="item_solar_crest",menuOrder=4,selfCast=true},
{name="item_glimmer_cape",menuOrder=1,selfCast=true},
{name="item_crimson_guard",menuOrder=3},
{name="item_pipe",menuOrder=2},
{name="item_ash_legion_shield",menuOrder=6},
}
local dT={
{name="item_manta"},
{name="item_bottle",icon="bottle_illusion"},
{name="chaos_knight_phantasm"},
{name="naga_siren_mirror_image"},
{name="phantom_lancer_doppelwalk"},
{name="terrorblade_conjure_image"},
{name="spectre_haunt"},
}
local function fz(name)
local hj=cR..name.."_png.png"
local handle=Render.LoadImage(hj)
return handle and handle>0 and hj or ds..name.."_png.vtex_c"
end
local function bK(group,label,eV)
local aS,fI={},{}
for index,bH in ipairs(eV)do
local name=bH.name
local d9=name:match("^item_(.+)$")
local X=d9 and fz(bH.icon or d9)or fa..name.."_png.vtex_c"
aS[bH.menuOrder or index]={name,X,true}
fI[name]=d9 and GameLocalizer.FindItem(name)or GameLocalizer.FindAbility(name)
end
local hs=group:MultiSelect(label,aS,true)
hs:UpdateToolTips(fI)
return hs
end
local ui={}
do
local group=Menu.Create("Miscellaneous","In Game",eu,"Main","Auto Toggle Controls")
local main=group:Parent()
main:Parent():Image(cr)
main:Image(cr)
ui.enabled=group:Switch("Enable Auto Toggle",true,"\u{f00c}")
ui.enabled:ToolTip("Automatically cycles an already-active Armlet or Sabatons off and back on at low HP, subject to safety checks. Activate the item manually, or enable Auto Enable When Targeted or Hurt. Selected pre-cast actions may also enable it. If both items are found in the usable inventory, Sabatons takes priority. This is not a guarantee of survival.")
ui.safeEnable=group:Switch("Auto Enable When Targeted or Hurt",true,"\u{f21e}")
ui.safeEnable:ToolTip("While the item is OFF, attempt to enable it if confirmed-target incoming damage would leave HP at or below Auto Enable Safety HP, or a recent enemy hit has already left HP at or below that value. Nearby enemies and potential attacks alone NEVER trigger this opener. Melee damage is covered after a hit unless a reliable incoming event exists. Does not guarantee survival.")
ui.safeHp=group:Slider("Auto Enable Safety HP",50,aw,200,"%d HP")
ui.safeHp:ToolTip("Default 200 HP. Uses current HP minus tracked incoming damage, or actual HP after a recent enemy hit. No minimum hit damage or DPS requirement. Independent of Toggle HP Threshold, Adaptive Threshold, and Extra Damage Buffer. Existing toggle cycles and recovery take priority.")
ui.indicator=group:Switch("Show Status Indicator",true,"\u{f2d0}")
ui.threshold=group:Slider("Toggle HP Threshold",ad,aw,300,"%d HP")
if ui.threshold:Get()<ad then
ui.threshold:Set(ad)
end
ui.threshold:Icon("\u{f21e}")
ui.threshold:ToolTip("Current HP at or below this value permits an off/on cycle, subject to safety checks. Armlet cap: 500 HP; Sabatons cap: 600 HP. These are upper limits, not fixed trigger values. The slider range remains 200-600. Adaptive Threshold calculates the current trigger automatically.")
ui.healing=bK(group,"Healing Items for Toggle Cycles",e_)
ui.healing:Icon("\u{f004}")
ui.shields=bK(group,"Shield Items for Toggle Cycles",e9)
ui.shields:Icon("\u{f132}")
ui.beforeCast=bK(group,"Enable Item Before Selected Casts",dT)
ui.beforeCast:Icon("\u{f890}")
ui.cancelAttack=group:Switch("Cancel Attack for Toggle Cycle",true,fz("blade_mail"))
local a2=Menu.Create("Miscellaneous","In Game",eu,"Auto Threshold","Toggle Threshold Settings")
a2:Parent():Icon("\u{f021}")
ui.autoThreshold=a2:Switch("Adaptive Threshold",true,"\u{f021}")
ui.margin=a2:Slider("Extra Damage Buffer",0,200,60,"%d HP")
ui.margin:ToolTip("Extra HP added to the estimated threat when calculating the adaptive toggle threshold, subject to the current item's threshold cap.")
ui.radius=a2:Slider("Threat Search Radius",300,2000,1200)
local e5=Menu.Create("Miscellaneous","In Game",eu,"Auto Threshold","Status & Notifications")
ui.survival=e5:Switch("Survival Chance",true,"\u{f21e}")
ui.notices=e5:Switch("Threshold Change Notifications",true,"\u{f0f3}")
local eB=ui.notices:Gear("Threshold Notification Settings")
ui.noticeSeconds=eB:Slider("Notification Duration",1.0,5.0,2.5,"%.1f s")
local cn=ui.indicator:Gear("Status Indicator Appearance")
ui.pillScale=cn:Slider("Indicator Scale",80,160,100,"%d%%")
ui.pillBlur=cn:Switch("Blur Indicator Background",true)
ui.pillCompact=cn:Switch("Compact Indicator",true)
ui.trace=e5:Switch("Toggle Cycle Log",true,"\u{f15c}")
if dO then
ui.autoThreshold:ForceLocalization("Adaptive Threshold")
ui.autoThreshold:ToolTip("Automatically adjusts the toggle threshold based on estimated threats and the extra damage buffer. The HP slider shows the current calculated threshold. Turn this off to choose a manual threshold. Armlet is capped at 500 HP; Sabatons at 600 HP.")
ui.margin:ForceLocalization("Extra Damage Buffer")
ui.radius:ForceLocalization("Threat Search Radius")
ui.survival:ForceLocalization("Survival Chance")
ui.survival:ToolTip("Estimate based on predicted damage, HP, and toggle timing.")
ui.notices:ForceLocalization("Threshold Change Notifications")
ui.noticeSeconds:ForceLocalization("Notification Duration")
ui.pillScale:ForceLocalization("Indicator Scale")
ui.pillBlur:ForceLocalization("Blur Indicator Background")
ui.pillCompact:ForceLocalization("Compact Indicator")
ui.trace:ForceLocalization("Toggle Cycle Log")
ui.healing:ForceLocalization("Healing Items for Toggle Cycles")
ui.beforeCast:ForceLocalization("Enable Item Before Selected Casts")
else
ui.autoThreshold:ToolTip("Automatically adjusts the toggle threshold based on estimated threats and the extra damage buffer. The HP slider shows the current calculated threshold. Turn this off to choose a manual threshold. Armlet is capped at 500 HP; Sabatons at 600 HP.")
end
end
local aW=Enum.UnitOrder
local fN={
[aW.DOTA_UNIT_ORDER_CAST_NO_TARGET]=true,
[aW.DOTA_UNIT_ORDER_CAST_TARGET]=true,
[aW.DOTA_UNIT_ORDER_CAST_POSITION]=true,
}
local c5={}
for _,bH in ipairs(dT)do
c5[bH.name]=true
end
local W=Config.ReadInt(cH,"manual_hp_threshold",0)
if W<ad or W>aw then
W=math.max(ad,math.min(aw,ui.threshold:Get()))
Config.WriteInt(cH,"manual_hp_threshold",W)
end
local state
local aE=false
local function bu()
if state and state.item and Ability.GetName(state.item)==fL then
return dE
end
return aw
end
local function aI(value)
return math.max(ad,math.min(bu(),value))
end
local function ac()
local value=aI(ui.autoThreshold:Get()and state.autoThreshold or W)
if ui.threshold:Get()~=value then
aE=true
ui.threshold:Set(value)
aE=false
end
end
local function gd()
state={
nextCycleAt=0,
nextScanAt=0,
autoThreshold=ad,
commandWindow=0.2,
retryInterval=0.2,
protectionWindow=a5,
roundTrip=0,
projectiles={},
attackCadence={},
recentDamage=0,
recentUntil=0,
poisonStacks=0,
poisonDps=0,
estimatedDamage=0,
recoveryEstimate=bw,
forecastWindow=0,
healthLosses={},
viewClock=0,
}
ac()
end
gd()
ui.threshold:SetCallback(function()
if aE then return end
if ui.autoThreshold:Get()then
ac()
return
end
local value=aI(ui.threshold:Get())
if value~=W then
W=value
Config.WriteInt(cH,"manual_hp_threshold",W)
end
ac()
end)
ui.autoThreshold:SetCallback(function()
ui.threshold:Disabled(ui.autoThreshold:Get())
ac()
end,true)
local function bR()
return ui.enabled:Get()
end
local function threshold()
if ui.autoThreshold:Get()then
return aI(state.autoThreshold)
end
return aI(W)
end
local function trace(event,now,hp)
if not ui.trace:Get()then return end
Log.Write(("[ArmletSabatons] t=%.2f %s hp=%d threshold=%d forecast=%d near=%d shots=%d recent=%d poison_dps=%d stacks=%d window=%.2f guard=%.2f next_impact=%.2f projected_attack=%s hurt_events=%d")
:format(now,event,math.floor(hp),threshold(),math.ceil(state.estimatedDamage),
math.ceil(state.nearbyDamage or 0),math.ceil(state.shotDamage or 0),math.ceil(state.observedDamage or 0),
math.ceil(state.poisonDps),state.poisonStacks,state.forecastWindow,state.protectionWindow,
state.nextImpact and state.nextImpact-now or-1,state.nextImpactProjected and"yes"or"no",state.hurtEvents or 0))
end
local function as()
local hero=Heroes.GetLocal()
if hero and Entity.IsAlive(hero)then
local item=NPC.GetItem(hero,hd,true)or NPC.GetItem(hero,fL,true)
return hero,item
end
end
local function gg(hero,item,now)
if state.hero~=hero or state.item~=item or(state.now and now<state.now)then
gd()
state.hero,state.item=hero,item
ac()
end
state.now=now
end
local function aA(hero)
return not NPC.IsStunned(hero)
and not NPC.HasState(hero,Enum.ModifierState.MODIFIER_STATE_MUTED)
and not NPC.HasState(hero,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
end
local function bY(hero,item)
return Item.IsItemEnabled(item)and Ability.IsCastable(item,NPC.GetMana(hero))
end
local function dv(hero,ability,al)
local O=math.max(0,Ability.GetDamage(ability))
local dZ=Ability.GetDamageType(ability)
if dZ==Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL then
return O*al
end
if dZ==Enum.DamageTypes.DAMAGE_TYPE_MAGICAL then
return O*NPC.GetMagicalArmorDamageMultiplier(hero)
end
return O
end
local function e4(hero,now,h6)
local al=NPC.GetArmorDamageMultiplier(hero)
local eT,aT,bM,aF=0,0,0,0
local bz=Entity.GetUnitsInRadius(hero,ui.radius:Get(),Enum.TeamType.TEAM_ENEMY,false,true)
for _,Q in ipairs(bz)do
if Entity.IsAlive(Q)and not NPC.IsStunned(Q)then
local attackRange=NPC.GetAttackRange(Q)+NPC.GetAttackRangeBonus(Q)+80
if not NPC.HasState(Q,Enum.ModifierState.MODIFIER_STATE_DISARMED)
and NPC.IsEntityInRange(Q,hero,attackRange)then
local ih=math.max(1,math.min(6,math.ceil(h6*NPC.GetAttacksPerSecond(Q))))
local O=NPC.GetTrueMaximumDamage(Q)*al*ih
eT=eT+O
aT=math.max(aT,O)
if NPC.GetUnitName(Q)=="npc_dota_hero_viper"then
local b5=NPC.GetAbility(Q,b9)
local bJ=state.lastViperProjectile
if b5 and(Ability.GetAutoCastState(b5)or(bJ and bJ.source==Q and now-bJ.time<=1.3))then
local gr=NPC.HasShard(Q)and 8 or 6
local fi=math.max(0,math.min(ih,gr-state.poisonStacks))
aF=math.max(aF,fi*4*Ability.GetLevel(b5)
*NPC.GetMagicalArmorDamageMultiplier(hero))
end
end
end
if NPC.IsHero(Q)then
for slot=0,7 do
local ability=NPC.GetAbilityByIndex(Q,slot)
if ability and Ability.IsInAbilityPhase(ability)then
bM=math.max(bM,dv(hero,ability,al))
end
end
end
end
end
return math.max(aT+0.35*(eT-aT),bM),aF
end
local function co(now,bB)
local O,ht=0,false
local ag,au
for key,aZ in pairs(state.projectiles)do
if now>aZ.impactAt+aO then
state.projectiles[key]=nil
elseif aZ.impactAt<=now+bB then
O=O+aZ.damage
ht=true
if not ag or aZ.impactAt<ag then
ag,au=aZ.impactAt,aZ.damage
end
end
end
return O,ht,ag,au
end
local function eC(hero,now)
local b5=NPC.GetModifier(hero,a6)
if not b5 then
state.poisonStacks,state.poisonDps,state.poisonEnds=0,0,nil
state.lastPoisonTick,state.nextPoisonTick=nil,nil
state.poisonApplication=nil
return
end
local ability=Modifier.GetAbility(b5)
local level=ability and Ability.GetLevel(ability)or 4
local fM=Modifier.GetCaster(b5)
local hm=fM and Entity.IsEntity(fM)and NPC.GetAbility(fM,"special_bonus_unique_viper_7")
local ed=4*math.max(1,math.min(level,4))
if hm and Ability.GetLevel(hm)>0 then ed=ed*1.15 end
state.poisonStacks=math.max(1,Modifier.GetStackCount(b5))
state.poisonDps=ed*state.poisonStacks*NPC.GetMagicalArmorDamageMultiplier(hero)
local d1=Modifier.GetDieTime(b5)
state.poisonEnds=d1>now and d1 or nil
end
local function ct(now)
local bB=state.protectionWindow
local O,ht,ag,au=co(now,bB)
local cy=false
local tick=state.nextPoisonTick
if state.poisonDps>0 and tick and tick>=now-aO and tick<=now+bB
and(not state.poisonEnds or tick<=state.poisonEnds)then
O,ht=O+state.poisonDps,true
if not ag or tick<ag then ag,au=tick,state.poisonDps end
end
for A,bh in pairs(state.attackCadence)do
if now>bh.launchAt+bh.interval+0.16 or not Entity.IsEntity(A)or not Entity.IsAlive(A)then
state.attackCadence[A]=nil
elseif bh.confirmed or NPC.IsAttacking(A)then
local c0=bh.launchAt+bh.interval+bh.travel
if c0>=now-aO and c0<=now+bB
and NPC.IsEntityInRange(A,state.hero,bh.range)then
O,ht=O+bh.damage,true
if not ag or c0<ag then
ag,au,cy=c0,bh.damage,true
end
end
end
end
return O,ht,ag,au,cy
end
local function c6(hU,now)
if now>=state.recentUntil then state.recentDamage=0 end
state.recentDamage=math.max(hU,state.recentDamage)
state.recentUntil=now+cq
state.nextScanAt=math.min(now,state.nextScanAt)
end
local function bT(now)
local previous=state.lastPoisonTick
local interval=previous and now-previous
state.nextPoisonTick=interval and interval>=0.8 and interval<=1.2 and now+interval or nil
state.lastPoisonTick=now
end
local function bI(di,now)
local bJ=state.lastImpact
if bJ and now-bJ.time<aj then return end
local Z,cX
for key,aZ in pairs(state.projectiles)do
local gF=math.abs(aZ.impactAt-now)
if aZ.attack and aZ.damage>0 and gF<=math.max(0.12,state.commandWindow*0.5)
and math.abs(di-aZ.damage)<=math.max(12,aZ.damage*0.35)
and(not cX or gF<cX)then
Z,cX=key,gF
end
end
if Z and(not state.nextPoisonTick or math.abs(state.nextPoisonTick-now)>0.08)then
state.lastImpact={source=state.projectiles[Z].source,time=now}
state.projectiles[Z]=nil
elseif not Z and state.poisonDps>0 and math.abs(di-state.poisonDps)<=math.max(8,state.poisonDps*0.25)
and(not state.lastPoisonTick or now-state.lastPoisonTick>0.3)then
bT(now)
end
end
local function hE(hero,active,now,D,ak)
local previous=state.healthSample
state.healthSample={time=now,health=D,maximum=ak,active=active}
if active and previous and previous.active and previous.maximum==ak and not state.cycle and not state.recovery then
local elapsed=now-previous.time
local di=previous.health-D-ff*elapsed
if elapsed>0 and elapsed<=0.3 and di>=6 then
c6(di,now)
state.healthLosses[# state.healthLosses+1]={time=now,damage=di}
bI(di,now)
end
end
if now<state.nextScanAt then return end
state.nextScanAt=now+dJ
local fF=math.max(0,NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING))
local fv=math.max(0,NetChannel.GetAvgLatency(Enum.Flow.FLOW_INCOMING))
local eq=math.min(0.1,GlobalVars.GetAbsFrameTime())+GlobalVars.GetIntervalPerTick()
state.roundTrip=fF+fv
state.commandWindow=2*fF+fv+2*eq+aj
state.retryInterval=math.max(0.10,state.roundTrip+2*eq+aj)
state.protectionWindow=math.max(a5,state.commandWindow+state.retryInterval+c_)
eC(hero,now)
state.forecastWindow=math.min(aQ,state.commandWindow+state.recoveryEstimate+0.1)
local er=co(now,state.forecastWindow)
local c3,aF=e4(hero,now,state.forecastWindow)
local ax=0
while# state.healthLosses>0 and state.healthLosses[1].time<now-aQ do
table.remove(state.healthLosses,1)
end
for _,di in ipairs(state.healthLosses)do
if now-di.time<=state.forecastWindow then ax=ax+di.damage end
end
if now<state.recentUntil then ax=math.max(ax,state.recentDamage)end
local b6=math.max(1,state.forecastWindow)
if state.poisonEnds then b6=math.min(b6,state.poisonEnds-now)end
local e6=state.poisonDps*b6
local af=math.max(ax,math.max(c3,er)+e6+aF)
state.nearbyDamage,state.shotDamage,state.observedDamage=c3,er,ax
state.pendingPoison=aF
state.estimatedDamage=af
if not ui.autoThreshold:Get()then return end
local target=math.ceil((af+state.poisonDps+ui.margin:Get())/10)*10
target=aI(target)
if target>=state.autoThreshold or(state.lowerAt and now>=state.lowerAt)then
local aC=target~=state.autoThreshold
state.autoThreshold=target
state.lowerAt=nil
if aC then ac()end
if aC and(not state.lastThresholdLog or now-state.lastThresholdLog>=0.25)then
trace("threshold",now,D)
state.lastThresholdLog=now
end
elseif not state.lowerAt then
state.lowerAt=now+fC
end
end
local function cB(now,D)
if D>threshold()then
state.nextImpact,state.nextImpactDamage,state.nextImpactProjected=nil,nil,false
return false
end
local _,ht,ag,au,cy=ct(now)
state.nextImpact,state.nextImpactDamage=ag,au
state.nextImpactProjected=cy
return not ht or au>=D
end
local function bi(hero,eV,gx)
for _,bH in ipairs(eV)do
if gx:Get(bH.name)then
local item=NPC.GetItem(hero,bH.name,true)
if item and bY(hero,item)and(not bH.charges or Item.GetCurrentCharges(item)>0)then
if bH.selfCast then
Ability.CastTarget(item,hero)
else
Ability.CastNoTarget(item)
end
return true
end
end
end
return false
end
local function df(hero,D,now)
if state.poisonDps+(state.pendingPoison or 0)<=0 or D>threshold()or now<(state.nextSupportAt or 0)then return false end
local O,ht=ct(now)
if not ht or math.max(O,state.estimatedDamage)<D or not aA(hero)then return false end
if bi(hero,e_,ui.healing)or bi(hero,e9,ui.shields)then
state.nextSupportAt=now+0.45
trace("emergency_support",now,D)
return true
end
return false
end
local function fh()
if not ui.notices:Get()then
state.lastDisplayedThreshold,state.notice=nil,nil
return
end
local current=threshold()
local previous=state.lastDisplayedThreshold
if previous and current~=previous then
state.notice={
value=current,
glyph=current>previous and"\u{f062}"or"\u{f063}",
expires=state.viewClock+ui.noticeSeconds:Get(),
}
end
state.lastDisplayedThreshold=current
end
local function dq(now)
state.cycle=nil
state.nextCycleAt=now+fp
end
local function dC(hero,item,active,enabled,now,D,ak)
local am=state.cycle
if active and am.offSeenAt then
trace(am.onAttempts>0 and"on_confirmed"or"on_observed_without_order",now,D)
dq(now)
state.nextCycleAt=now+bf
state.recovery={targetHealth=am.maxHealth,started=now,deadline=now+bU}
if enabled and not state.pending and aA(hero)and D<ak then
bi(hero,e_,ui.healing)
end
return
end
if now>=am.deadline and(active or not am.offSent or am.onAttempts>=3)then
trace("cycle_timeout",now,D)
dq(now)
return
end
if not am.offSent then
if not enabled or not active or D>threshold()then
state.cycle=nil
return
end
if not cB(now,D)then return end
end
if not am.offSent then
if now<am.nextOrderAt or not aA(hero)or not bY(hero,item)then return end
if not am.shieldTried then
am.shieldTried=true
if bi(hero,e9,ui.shields)then
am.nextOrderAt=now+bf
return
end
end
am.offSent=true
am.maxHealth=ak
am.nextOrderAt=now+aj
Ability.Toggle(item,false,false,true)
trace("off_sent",now,D)
elseif not active and am.onAttempts<3 then
if not am.offSeenAt then
am.offSeenAt=now
trace("off_confirmed",now,D)
end
if now<am.nextOrderAt then return end
local blocked
if not aA(hero)then
blocked="on_wait_control"
elseif not bY(hero,item)then
blocked="on_wait_item"
elseif now-am.offSeenAt+state.roundTrip<aj then
blocked="on_wait_toggle_lock"
end
if blocked then
if blocked~=am.blocked then trace(blocked,now,D)end
am.blocked=blocked
return
end
am.blocked=nil
am.onAttempts=am.onAttempts+1
am.nextOrderAt=now+state.retryInterval
am.deadline=math.max(am.deadline,am.nextOrderAt)
Ability.Toggle(item,false,false,true)
trace("on_sent_"..am.onAttempts,now,D)
end
end
local function fZ(hero)
local N=state.pending
state.pending=nil
local order=N.order
if not Entity.IsEntity(order.ability)or Ability.GetOwner(order.ability)~=hero then
return
end
if order.target and not Entity.IsEntity(order.target)then
return
end
Player.PrepareUnitOrders(
order.player,order.order,order.target,order.position,order.ability,
Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,hero,order.queue,order.showEffects
)
end
local function a4(A,ability,c4,now)
local bJ=state.lastImpact
if bJ and bJ.source==A and now-bJ.time<aj then return end
local Z,d_
for key,aZ in pairs(state.projectiles)do
local hB=c4 and aZ.poisonAttack
or(not c4 and(aZ.ability==ability or(aZ.attack and not ability)))
if aZ.source==A and hB
and math.abs(aZ.impactAt-now)<=math.max(0.24,state.commandWindow)
and(not d_ or aZ.impactAt<d_)then
Z,d_=key,aZ.impactAt
end
end
if Z then
state.projectiles[Z]=nil
state.lastImpact={source=A,time=now}
end
end
local function b_(now)
local bB=math.max(0.4,math.min(aQ,state.forecastWindow or 0.4))
local O,cN,ee=0,0,0
for _,aZ in pairs(state.projectiles)do
if aZ.impactAt>=now and aZ.impactAt<=now+bB and aZ.damage>0 then
O=O+aZ.damage
cN=math.max(cN,aZ.openingSerial or 0)
end
end
local tick=state.nextPoisonTick
if(state.poisonDps or 0)>0 and tick and tick>=now and tick<=now+bB
and(not state.poisonEnds or tick<=state.poisonEnds)then
O=O+state.poisonDps
ee=tick
end
local iw=tostring(cN)..":"..tostring(ee)
return O,iw
end
local function cA(hero,item,active,enabled,now,D,ak)
local O,cs=b_(now)
state.confirmedOpeningDamage=O
local N=state.emergencyOpening
if N then
if active then
state.emergencyOpening=nil
state.recovery={
targetHealth=N.maxHealth+bu(),
started=now,
deadline=now+bU,
}
state.nextCycleAt=math.max(state.nextCycleAt,now+bC)
trace("auto_enable_confirmed_"..N.reason,now,D)
elseif not enabled or not ui.safeEnable:Get()or now>=N.deadline then
state.emergencyOpening=nil
trace(enabled and ui.safeEnable:Get()and"auto_enable_timeout"or"auto_enable_cancelled",now,D)
end
return true
end
if active then
state.lastOffDamage=nil
if O>0 then state.lastEmergencyThreatToken=cs end
return false
end
if not enabled or not ui.safeEnable:Get()then
state.lastOffDamage=nil
return false
end
local he=math.max(50,ui.safeHp:Get())
local hx=state.lastOffDamage
local dr=hx and now>=hx.time and now-hx.time<=1.5
and hx.serial>(state.lastEmergencyHitSerial or 0)and D<=he
local dH=O>0 and D-O<=he
and cs~=state.lastEmergencyThreatToken
if not dr and not dH then return false end
if D<=0 or state.cycle or state.recovery or state.pending
or now<(state.nextEmergencyAttemptAt or 0)
or not aA(hero)or not bY(hero,item)then
return false
end
local reason=dr and"hurt_low_hp"or"targeted_incoming"
if hx then state.lastEmergencyHitSerial=hx.serial end
if O>0 then state.lastEmergencyThreatToken=cs end
state.nextEmergencyAttemptAt=now+2.0
state.emergencyOpening={maxHealth=ak,deadline=now+1.5,reason=reason}
Ability.Toggle(item,false,false,true)
trace("auto_enable_sent_"..reason,now,D)
return true
end
local bE=0
local function bL(hero,item,detail)
local hN=os.clock()
if hN<bE then return end
bE=hN+3
if not hero or not item then
cS("STATUS: No living local hero, or no supported item found in the usable inventory. Keep Armlet or Sabatons in the main inventory.")
return
end
cS(("STATUS item=%s hp=%s forecast=%s confirmed_incoming=%s threshold=%s limit=%s master=%s enabled=%s active=%s can_use=%s can_cast=%s cycle=%s recovery=%s pending=%s paused=%s stage=%s")
:format(tostring(Ability.GetName(item)),tostring(Entity.GetHealth(hero)),tostring(state.estimatedDamage or 0),tostring(state.confirmedOpeningDamage or 0),
tostring(threshold()),tostring(bu()),tostring(ui.enabled:Get()),
tostring(bR()),tostring(Ability.GetToggleState(item)),
tostring(aA(hero)),tostring(bY(hero,item)),
tostring(state.cycle~=nil),tostring(state.recovery~=nil),
tostring(state.pending~=nil),tostring(GameRules.IsPaused()),detail or"update"))
end
local script={}
function script.OnUpdate()
local hero,item=as()
if not item then
bL(hero,item,"lookup")
if state.item then
local d3=Heroes.GetLocal()
local hO=d3 and not Entity.IsAlive(d3)
trace(hO and"hero_died"or"item_lost",GameRules.GetGameTime(),
hO and 0 or(state.healthSample and state.healthSample.health or 0))
gd()
end
return
end
local now=GameRules.GetGameTime()
gg(hero,item,now)
if GameRules.IsPaused()then bL(hero,item,"paused");return end
local enabled=bR()
local active=Ability.GetToggleState(item)
local D,ak=Entity.GetHealth(hero),Entity.GetMaxHealth(hero)
if state.recovery then
local elapsed=now-state.recovery.started
if elapsed>=bC and ak>=state.recovery.targetHealth-1 then
local measured=elapsed
state.recoveryEstimate=0.7*state.recoveryEstimate+0.3*measured
trace("recovered",now,D)
state.recovery=nil
elseif now>=state.recovery.deadline then
trace("recovery_timeout",now,D)
state.recovery=nil
end
end
hE(hero,active,now,D,ak)
if enabled then fh()else state.lastDisplayedThreshold,state.notice=nil,nil end
local ec=cA(hero,item,active,enabled,now,D,ak)
bL(hero,item,"update")
if ec then return end
if state.pending and(not state.cycle or not state.cycle.offSent)
and(active or now>=state.pending.deadline or not enabled)then
fZ(hero)
return
end
if state.cycle then
dC(hero,item,active,enabled,now,D,ak)
return
end
if enabled and active and not state.pending and df(hero,D,now)then return end
local db=cB(now,D)
local gj=enabled and active and D<=threshold()and not db
if gj and not state.waiting then trace("waiting_impact",now,D)end
state.waiting=gj
if state.pending or state.recovery or not enabled or not active or now<state.nextCycleAt or not db
or not aA(hero)or not bY(hero,item)then
return
end
state.cycle={deadline=now+ex,nextOrderAt=now,onAttempts=0}
if ui.cancelAttack:Get()and state.estimatedDamage<D and NPC.IsAttacking(hero)then
local player=Players.GetLocal()
if player then
Player.HoldPosition(player,hero)
state.cycle.nextOrderAt=now+bf
return
end
end
dC(hero,item,active,enabled,now,D,ak)
end
local function ei(A,now,travel,O)
local bO=NPC.GetAttacksPerSecond(A)
if bO<=0 then return end
local interval=1/bO
local previous=state.attackCadence[A]
local elapsed=previous and now-previous.launchAt
if elapsed and elapsed<aj then return end
local eL=elapsed and elapsed>=interval*0.65 and elapsed<=interval*1.55
if eL then interval=(interval+elapsed)/2 end
state.attackCadence[A]={
launchAt=now,
interval=interval,
travel=travel,
damage=O,
confirmed=eL,
range=NPC.GetAttackRange(A)+NPC.GetAttackRangeBonus(A)+80,
}
end
function script.OnProjectile(aa)
local hero,item=as()
local A=aa.source
if not item or aa.target~=hero or not A or not aa.moveSpeed or aa.moveSpeed<=0
or Entity.IsSameTeam(A,hero)then
return
end
local now=GameRules.GetGameTime()
gg(hero,item,now)
local al=NPC.GetArmorDamageMultiplier(hero)
local bt=aa.ability and Ability.GetName(aa.ability)==b9
local d7=aa.isAttack or bt
if bt then state.lastViperProjectile={source=A,time=now}end
local O=0
if d7 then
O=NPC.GetTrueMaximumDamage(A)*al
elseif aa.ability then
O=dv(hero,aa.ability,al)
end
local distance=Entity.GetAbsOrigin(A):Distance2D(Entity.GetAbsOrigin(hero))
local travel=distance/aa.moveSpeed
if d7 then ei(A,now,travel,O)end
local key=aa.handle~=0 and aa.handle or aa.particleSystemHandle
local aZ={
impactAt=now+travel,
damage=O,
source=A,
ability=aa.ability,
attack=d7,
poisonAttack=bt,
}
state.openingShotSerial=(state.openingShotSerial or 0)+1
aZ.openingSerial=state.openingShotSerial
state.projectiles[key and key~=0 and key or aZ]=aZ
state.nextScanAt=math.min(now,state.nextScanAt)
end
function script.OnEntityHurt(event)
local hero,item=as()
if not item or event.target~=hero or not event.source or(event.damage or 0)<=0 or Entity.IsSameTeam(event.source,hero)then
return
end
local now=GameRules.GetGameTime()
gg(hero,item,now)
state.hurtEvents=(state.hurtEvents or 0)+1
if bR()and ui.safeEnable:Get()and not Ability.GetToggleState(item)
and not state.cycle and not state.recovery and not state.pending and not state.emergencyOpening then
state.lastOffDamage={time=now,serial=state.hurtEvents}
end
c6(event.damage,now)
if event.ability and Ability.GetName(event.ability)==b9 then
if not state.lastPoisonTick or now-state.lastPoisonTick>0.3 then bT(now)end
else
a4(event.source,event.ability,false,now)
end
end
local function cF(hY,T)
if hY~=state.hero or Modifier.GetName(T)~=a6 then return end
local hk=Modifier.GetStackCount(T)
local d1=Modifier.GetDieTime(T)
local previous=state.poisonApplication
if not previous or hk>previous.stacks or d1>previous.expiry+0.01 then
local now=GameRules.GetGameTime()
local A=Modifier.GetCaster(T)
if A then a4(A,nil,true,now)end
state.nextScanAt=math.min(now,state.nextScanAt)
end
state.poisonApplication={stacks=hk,expiry=d1}
end
script.OnModifierCreate=cF
script.OnModifierUpdate=cF
function script.OnPrepareUnitOrders(order)
local hero,item=as()
if not item or order.npc~=hero or not order.player or order.queue or GameRules.IsPaused()then
return true
end
local now=GameRules.GetGameTime()
gg(hero,item,now)
local previous=state.pending
state.pending=nil
if state.emergencyOpening or not bR()or not fN[order.order]or not order.ability or Ability.GetToggleState(item)
or Ability.GetOwner(order.ability)~=hero then
return true
end
local name=Ability.GetName(order.ability)
if not c5[name]or not ui.beforeCast:Get(name)or not aA(hero)or not bY(hero,item)then
return true
end
if name=="item_bottle"and Bottle.GetRuneType(order.ability)~=Enum.RuneType.DOTA_RUNE_ILLUSION then
return true
end
local fq=previous and previous.deadline or now+gk
if now>=fq then return true end
state.pending={
deadline=fq,
order={
player=order.player,
order=order.order,
target=order.target,
position=order.position,
ability=order.ability,
queue=order.queue,
showEffects=order.showEffects,
},
}
if not previous and not state.cycle then
Ability.Toggle(item,false,false,true)
end
return false
end
local cC={
normal=Render.LoadFont("Inter",Enum.FontCreate.FONTFLAG_ANTIALIAS,Enum.FontWeight.NORMAL),
bold=Render.LoadFont("Inter",Enum.FontCreate.FONTFLAG_ANTIALIAS,Enum.FontWeight.BOLD),
icon=Render.LoadFont("FontAwesomeEx",Enum.FontCreate.FONTFLAG_ANTIALIAS,400),
}
local dM=Enum.DrawFlags.RoundCornersAll
local Y={
x=Config.ReadFloat(cH,"pill_x",0.5),
y=Config.ReadFloat(cH,"pill_y",0.09),
alpha=0,
contentAlpha=1,
background=184,
mode="status",
}
local bb={
accent={239,59,59},
normal={245,245,245},
label={175,175,175},
good={111,214,111},
mid={236,190,84},
bad={232,98,90},
}
local function hc(rgb,alpha)
return Color(rgb[1],rgb[2],rgb[3],math.floor(alpha+0.5))
end
local function es(hero)
if not hero then return 0 end
local D=Entity.GetHealth(hero)
if D<=0 then return 0 end
local gE=math.min(D,threshold())
if state.nextImpact and state.nextImpact>=state.now-aO and state.nextImpactDamage>=gE then
return 0
end
local O=state.estimatedDamage
if O<=0 then return 100 end
local ip=O/math.max(1,gE)
local base=100/(1+math.exp(11*(ip-1)))
local timing=math.max(0.3,math.min(1,1-(state.commandWindow-0.15)*1.2))
return math.max(1,math.floor(base*timing+0.5))
end
local function gt(eW,dF,bG)
if Y.mode=="notice"and Y.notice then
local aH={{font=cC.icon,text=Y.notice.glyph,color=bb.accent,gap=8}}
if not eW then
aH[# aH+1]={
font=cC.normal,
text=dO and"Toggle threshold set to"or"Toggle threshold set to",
color=bb.label,
gap=5,
}
end
aH[# aH+1]={font=cC.bold,text=tostring(Y.notice.value),color=bb.normal}
return aH
end
local aH={{font=cC.icon,text="\u{f21e}",color=bb.accent,gap=8}}
if not eW then
aH[# aH+1]={font=cC.normal,text=dO and"Toggle HP"or"Toggle HP",color=bb.label,gap=5}
end
aH[# aH+1]={font=cC.bold,text=tostring(threshold()),color=bb.normal,gap=10}
if ui.survival:Get()then
aH[# aH+1]={separator=true,gap=10}
if not eW then
aH[# aH+1]={font=cC.normal,text=dO and"Survival chance"or"Survival chance",color=bb.label,gap=5}
end
local color=bG<25 and bb.bad or bG<60 and bb.mid or bb.good
aH[# aH+1]={font=cC.bold,text=("%d%%"):format(dF),color=color}
if bG<25 then
aH[# aH].gap=5
aH[# aH+1]={font=cC.icon,text=bG==0 and"\u{f54c}"or"\u{f071}",color=color}
end
end
return aH
end
function script.OnDraw()
local dt=math.max(0,math.min(0.1,GlobalVars.GetAbsFrameTime()))
state.viewClock=state.viewClock+dt
local hero,item=as()
local visible=item and bR()and ui.indicator:Get()
Y.alpha=Y.alpha+((visible and 1 or 0)-Y.alpha)*(1-math.exp(-dt*18))
if not visible and Y.alpha<0.01 then
Y.alpha,Y.width,Y.bounds=0,nil,nil
Y.chance=nil
return
end
local fU=state.notice
local f2=fU and ui.notices:Get()and state.viewClock<fU.expires and"notice"or"status"
if f2=="notice"then Y.notice=fU end
local du=f2~=Y.mode
Y.contentAlpha=Y.contentAlpha+((du and 0 or 1)-Y.contentAlpha)*(1-math.exp(-dt*30))
if du and Y.contentAlpha<0.05 then Y.mode=f2 end
local dN=Menu.Style("primary")
if dN then bb.accent={dN.r,dN.g,dN.b}end
local dk=Y.mode=="notice"and 220 or 184
Y.background=Y.background+(dk-Y.background)*(1-math.exp(-dt*12))
local scale=ui.pillScale:Get()/100
local height=math.floor(17*scale+0.5)*2
local bG=es(hero)
Y.chance=Y.chance or bG
Y.chance=Y.chance+(bG-Y.chance)*(1-math.exp(-dt*8))
if math.abs(bG-Y.chance)<0.5 then Y.chance=bG end
local aH=gt(ui.pillCompact:Get(),math.floor(Y.chance+0.5),bG)
local bF=26*scale
for _,be in ipairs(aH)do
be.size=(be.font==cC.icon and 14 or 13)*scale
be.extent=be.separator and Vec2(1,16*scale)or Render.TextSize(be.font,be.size,be.text)
bF=bF+be.extent.x+(be.gap or 0)*scale
end
if not Y.width then Y.width=bF end
Y.width=Y.width+(bF-Y.width)*(1-math.exp(-dt*20))
local screen=Render.ScreenSize()
if Y.drag then
local mx,my=Input.GetCursorPos()
Y.x=math.max(0,math.min(1,(mx-Y.drag.dx)/screen.x))
Y.y=math.max(0,math.min(1,(my-Y.drag.dy)/screen.y))
end
local x=math.max(0,math.min(screen.x-Y.width,screen.x*Y.x-Y.width/2))
local y=math.max(0,math.min(screen.y-height,screen.y*Y.y))
local dQ,bx=Vec2(x,y),Vec2(x+Y.width,y+height)
Y.bounds=visible and{x=x,y=y,w=Y.width,h=height}or nil
local em=6*scale
if ui.pillBlur:Get()then Render.Blur(dQ,bx,1,Y.alpha*Y.alpha,em,dM)end
Render.FilledRect(dQ,bx,hc({22,22,22},Y.alpha*Y.background),em,dM)
Render.Rect(dQ,bx,hc({38,38,38},Y.alpha*255),em,dM,1)
Render.FilledRect(Vec2(x,y+8*scale),Vec2(x+2.5*scale,y+height-8*scale),
hc(bb.accent,Y.alpha*255),scale,dM)
local ci=x+12*scale
local center=y+height/2
local gb=Y.contentAlpha*Y.alpha*255
Render.PushClip(dQ,bx,true)
for _,be in ipairs(aH)do
local pos=Vec2(ci,center-be.extent.y/2)
if be.separator then
Render.FilledRect(pos,Vec2(pos.x+1,pos.y+be.extent.y),hc({44,44,48},gb))
else
Render.Text(be.font,be.size,be.text,pos,hc(be.color,gb))
end
ci=ci+be.extent.x+(be.gap or 0)*scale
end
Render.PopClip()
end
function script.OnKeyEvent(event)
if event.key~=Enum.ButtonCode.KEY_MOUSE1 then return true end
local ch=Y.bounds
if event.event==Enum.EKeyEvent.EKeyEvent_KEY_DOWN and ch and not Input.IsInputCaptured()
and Input.IsCursorInRect(ch.x,ch.y,ch.w,ch.h)then
local mx,my=Input.GetCursorPos()
Y.drag={dx=mx-(ch.x+ch.w/2),dy=my-ch.y}
return false
end
if event.event==Enum.EKeyEvent.EKeyEvent_KEY_UP and Y.drag then
Y.drag=nil
Config.WriteFloat(cH,"pill_x",Y.x)
Config.WriteFloat(cH,"pill_y",Y.y)
return false
end
return true
end
function script.OnGameEnd()
gd()
end
script.__nexusStatus=function()
local hero,item=as()
if not item then return NX.L("等待可用装备 · 臂章 / 战靴","Waiting for usable Armlet / Sabatons")end
return(Ability.GetName(item)==fL and NX.L("臂章","Armlet")or NX.L("战靴","Sabatons")).."  /  "..NX.L("血量 ","HP ")..tostring(Entity.GetHealth(hero)).."  /  "..NX.L("切换血线 ","Toggle HP ")..tostring(threshold()).."  /  "..(Ability.GetToggleState(item)and NX.L("装备已开启","Item ON")or NX.L("装备已关闭","Item OFF"))
end
return script
end)
NX.add("icewall","Ice Wall Assist","Precision routes for Invoker.","v3.27",function(Menu,Input)
local script={}
local C={position=100,angle=8,timeout=25,range=800,
turnDistance=50,turnArrival=5,turnGraceMs=80,settleMs=30,arrivalWaitMs=120,
pullRadius=450,pullMaxRange=1600,pullTimeout=8,searchArrival=500,searchMin=350,searchWait=0.12,retryDelay=0.18,searchTimeout=15}
local Diagnostics={events={},limit=200,sequence=0,pages={},page=1,lastPhase=nil,lastStatusAt=-100}
function Diagnostics.emit(tag,message)
local t=0
if GameRules and type(GameRules.GetGameTime)=="function"then
local ok,value=pcall(GameRules.GetGameTime)
if ok and type(value)=="number"then t=value end
end
Diagnostics.sequence=Diagnostics.sequence+1
local raw=tostring(message or""):gsub("[\r\n]"," ")
local line=string.format("%04d t=%.3f [%s] %s",Diagnostics.sequence,t,tag,raw:sub(1,1200))
Diagnostics.events[# Diagnostics.events+1]=line
if# Diagnostics.events>Diagnostics.limit then table.remove(Diagnostics.events,1)end
if Log and type(Log.Write)=="function"then pcall(Log.Write,"[Ice Wall Assist] "..line)end
end
function Diagnostics.pos(p)
if not p then return"nil"end
local ok,value=pcall(function()return string.format("%.2f,%.2f,%.2f",p.x,p.y,p.z)end)
return ok and value or"unreadable"
end
local tab=Menu.Create("Heroes","Hero List","Invoker","Ice Wall Assist")
local main=tab:Create("Main")
local ui={}
ui.enabled=main:Switch("Enable",true)
local s={phase="IDLE",message="Ready"}
local Pull={}
local QuickCancel={keys={},down={}}
function QuickCancel.capture()
QuickCancel.keys={};QuickCancel.down={}
local seen={}
local function add(code,name)
if type(code)~="number"or code%1~=0 or code<0 or seen[code]
or code==(Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_NONE)then return end
seen[code]=true
QuickCancel.keys[# QuickCancel.keys+1]={code=code,name=name}
local ok,value=pcall(Input.IsKeyDown,code,true)
QuickCancel.down[code]=ok and value==true
end
for name,code in pairs((Enum and Enum.ButtonCode)or{})do
if type(name)=="string"and(name:match("^KEY_")or name:match("^MOUSE_"))
and not name:match("COUNT")and not name:match("FIRST")and not name:match("LAST")
and not name:match("INVALID")and not name:match("NONE")then add(code,name)end
end
end
function QuickCancel.poll()
local pressed
for _,key in ipairs(QuickCancel.keys)do
local ok,value=pcall(Input.IsKeyDown,key.code,true)
local down=ok and value==true
if down and not QuickCancel.down[key.code]and not pressed then pressed=key.name end
QuickCancel.down[key.code]=down
end
return pressed
end
local function time()return GameRules.GetGameTime()end
local function distance(a,b)
local dx,dy=a.x-b.x,a.y-b.y
return math.sqrt(dx*dx+dy*dy)
end
local function active()return s.phase~="IDLE"end
local function localHero()
local me=Heroes.GetLocal()
if me and NPC.GetUnitName(me)=="npc_dota_hero_invoker"then return me end
end
local function stop(me)
s.navMove=nil
if not me or not Entity.IsAlive(me)then return end
local player=Players.GetLocal()
if not player then return end
local previous=Diagnostics.orderOrigin
Diagnostics.orderOrigin="script_stop"
Player.PrepareUnitOrders(player,Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,
nil,Entity.GetAbsOrigin(me),nil,
Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
me,false,false,true,true,"iwa_stop_v327",false)
Diagnostics.orderOrigin=previous
end
function Pull.call(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...)
if ok then return a,b end
return nil
end
function Pull.visible(ent)
local dormant=Pull.call(Entity and Entity.IsDormant,ent)
if dormant==true then return false end
local visible=Pull.call(NPC and NPC.IsVisible,ent)
if visible==false then return false end
return dormant==false or visible==true
end
function Pull.state(ent,name)
local code=Enum and Enum.ModifierState and Enum.ModifierState["MODIFIER_STATE_"..name]
if code==nil then return nil end
return Pull.call(NPC and NPC.HasState,ent,code)
end
function Pull.blocked(ent)
if Pull.call(NPC and NPC.IsWaitingToSpawn,ent)==true then return"waiting_to_spawn"end
for _,name in ipairs({"INVULNERABLE","ATTACK_IMMUNE","UNSELECTABLE","OUT_OF_GAME"})do
if Pull.state(ent,name)==true then return name end
end
return nil
end
function Pull.neutral(ent)
if not ent or not Pull.call(Entity and Entity.IsAlive,ent)or not Pull.visible(ent)then return false end
local name=Pull.call(NPC and NPC.GetUnitName,ent)
if type(name)~="string"or not name:match("^npc_dota_neutral_")then return false end
local team=Pull.call(Entity and Entity.GetTeamNum,ent)
return team==4 and Pull.blocked(ent)==nil
end
function Pull.finalAttackTarget(me)
local heroPos=Entity.GetAbsOrigin(me)
local range=Pull.call(NPC.GetAttackRange,me)or 600
local bonus=Pull.call(NPC.GetAttackRangeBonus,me)or 0
local list=Pull.call(NPCs and NPCs.GetAll)
local best,gap
if type(list)=="table"then
for _,ent in pairs(list)do
if Pull.neutral(ent)then
local pos=Pull.call(Entity.GetAbsOrigin,ent)
local d=pos and distance(pos,heroPos)
if d and d<=range+bonus and(not gap or d<gap)then best,gap=ent,d end
end
end
end
return best
end
local SpotIcons={size=32,request=nil,swallow=false,cancel=false,texture=nil,loadTried=false,editing=nil,anim={}}
function SpotIcons.beginFrame(me)
SpotIcons.frame={now=time(),dt=Pull.call(GlobalVars and GlobalVars.GetAbsFrameTime),
screen=Pull.call(Render.ScreenSize),captured=Input.IsInputCaptured(),running=active(),heroPos=Entity.GetAbsOrigin(me)}
local label,ready,cd=SpotIcons.readStatus(me)
SpotIcons.frame.label=label;SpotIcons.frame.ready=ready;SpotIcons.frame.cd=cd
end
function SpotIcons.animation(point)
local an=SpotIcons.anim[point]
if not an then an={w=32,to=32,from=32,t=1,hover=false,last=time(),a=0,open=0};SpotIcons.anim[point]=an end
return an
end
function SpotIcons.left(screen,width)
local size=SpotIcons.frame and SpotIcons.frame.screen or Pull.call(Render.ScreenSize)
if size and size.x and size.x>width+8 then
return math.max(4,math.min(screen.x-width/2,size.x-width-4))
end
return screen.x-width/2
end
function SpotIcons.hover(point,screen)
local captured=SpotIcons.frame and SpotIcons.frame.captured
if not SpotIcons.frame then captured=Input.IsInputCaptured()end
if type(Input.IsCursorInRect)~="function"or captured then return false end
local an=SpotIcons.animation(point)
local pad=an.hover and 6 or 0
return Pull.call(Input.IsCursorInRect,SpotIcons.left(screen,an.w)-pad,screen.y-16-pad,an.w+pad*2,32+pad*2)==true
end
function SpotIcons.readStatus(me)
local ab=me and Pull.call(NPC.GetAbility,me,"invoker_ice_wall")
local level=ab and Pull.call(Ability.GetLevel,ab)
local cd=ab and Pull.call(Ability.GetCooldown,ab)or 0
if type(cd)~="number"then cd=0 end
if not ab or type(level)~="number"or level<1 or Pull.call(Ability.IsHidden,ab)==true then
return"NO ICE WALL",false,cd
end
if cd>0.05 then return string.format("CD %.1fs",cd),false,cd end
if Pull.call(Ability.IsCastable,ab,Pull.call(NPC.GetMana,me))~=true then return"NOT READY",false,cd end
return"FARM",true,cd
end
function SpotIcons.fonts()
if not SpotIcons.fontSet then
local flags=Enum.FontCreate and Enum.FontCreate.FONTFLAG_ANTIALIAS or 0
local bold=Enum.FontWeight and Enum.FontWeight.BOLD or 700
local regular=Enum.FontWeight and Enum.FontWeight.NORMAL or 400
local function load(weight)
return Pull.call(Render.LoadFont,"Inter",flags,weight)
or Pull.call(Render.LoadFont,"Segoe UI",flags,weight)
or Pull.call(Render.LoadFont,"Arial",flags,weight)
end
SpotIcons.fontSet={bold=load(bold),regular=load(regular)}
end
return SpotIcons.fontSet
end
function SpotIcons.textWidth(handle,size,text)
local cache=SpotIcons.widthCache
if not cache then cache={rows={},next=1};SpotIcons.widthCache=cache end
local key=tostring(handle).."/"..size.."/"..text
if cache[key]~=nil then return cache[key]end
local measured=Pull.call(Render.TextSize,handle,size,text)
local width=measured and measured.x or# text*size*0.55
local old=cache.rows[cache.next]
if old then cache[old]=nil end
cache.rows[cache.next]=key;cache.next=cache.next%128+1;cache[key]=width
return width
end
function SpotIcons.approach(current,target,dt,speed)
return current+(target-current)*(1-math.exp(-dt*speed))
end
function SpotIcons.ring(center,radius,color,thickness)
if type(Render.PolyLine)=="function"then
local points={}
if not SpotIcons.unitRing then
SpotIcons.unitRing={}
for i=0,63 do
local angle=i/64*2*math.pi
SpotIcons.unitRing[i+1]={x=math.cos(angle),y=math.sin(angle)}
end
end
for i=0,63 do
local unit=SpotIcons.unitRing[i+1]
points[i+1]=Vec2(center.x+unit.x*radius,center.y+unit.y*radius)
end
Render.PolyLine(points,color,thickness)
elseif type(Render.Circle)=="function"then Render.Circle(center,radius,color,thickness,0,1,false,64)end
end
function SpotIcons.draw(point,screen,color)
if not SpotIcons.loadTried and type(Render.LoadImage)=="function"then
SpotIcons.loadTried=true
SpotIcons.texture=Pull.call(Render.LoadImage,"panorama/images/spellicons/invoker_ice_wall_png.vtex_c")
if not SpotIcons.texture then Diagnostics.emit("ICON_LOAD_FAILED","Ice Wall texture; using clickable circle fallback")end
SpotIcons.uv0,SpotIcons.uv1=Vec2(0,0),Vec2(1,1)
local size=SpotIcons.texture and Pull.call(Render.ImageSize,SpotIcons.texture)
if size and size.x and size.y and size.x>0 and size.y>0 then
if size.x>size.y then
local d=(1-size.y/size.x)/2;SpotIcons.uv0,SpotIcons.uv1=Vec2(d,0),Vec2(1-d,1)
elseif size.y>size.x then
local d=(1-size.x/size.y)/2;SpotIcons.uv0,SpotIcons.uv1=Vec2(0,d),Vec2(1,1-d)
end
end
end
local frame=SpotIcons.frame
local now=frame and frame.now or time()
local an=SpotIcons.animation(point)
local dt=(frame and frame.dt)or(now-an.last)
dt=math.max(0,math.min(0.1,dt));an.last=now
local over=SpotIcons.hover(point,screen)
if not over then an.suppress=false end
local busy=active()and s.spot==point
an.hover=over and not busy and not an.suppress
local label,ready,cd=SpotIcons.status(point)
local elapsed=busy and math.max(0,now-(s.runStartedAt or now))or 0
local timer=busy and string.format("%.1fs",elapsed)or nil
if busy then label="framing"end
local f=SpotIcons.fonts()
local labelW=SpotIcons.textWidth(f.bold,12,label)
local timerW=busy and math.max(SpotIcons.textWidth(f.regular,11,"000.0s"),SpotIcons.textWidth(f.regular,11,timer))or 0
local contentW=labelW+(busy and(8+1+8+timerW)or 0)
local pressAge=an.clicked and now-an.clicked or 100
local showRow=(busy and pressAge>=0.15)or(not busy and an.hover)
local target=showRow and(32+6+contentW+12)or 32
if target~=an.to then an.from=an.w;an.to=target;an.t=0 end
an.t=math.min(1,an.t+dt/0.15)
an.w=an.from+(an.to-an.from)*(1-(1-an.t)^3)
an.open=SpotIcons.approach(an.open or 0,showRow and 1 or 0,dt,26)
local enabled=point.enabled~=false
local idle=enabled and 0.70 or 0.70*0.65
an.a=SpotIcons.approach(an.a or 0,(busy or an.hover)and 1 or idle,dt,20)
SpotIcons.palette=SpotIcons.palette or{disabled={150,154,160},cooldown={232,98,90},ready={111,214,111}}
local rgb=not enabled and SpotIcons.palette.disabled or((cd>0.05 or label=="TOO FAR")and SpotIcons.palette.cooldown or SpotIcons.palette.ready)
an.rgb=an.rgb or{rgb[1],rgb[2],rgb[3]}
for i=1,3 do an.rgb[i]=SpotIcons.approach(an.rgb[i],rgb[i],dt,18)end
local function a(v)return math.floor(v*an.a+0.5)end
local function ringColor(alpha)return Color(math.floor(an.rgb[1]+0.5),math.floor(an.rgb[2]+0.5),math.floor(an.rgb[3]+0.5),a(alpha))end
local scale=1
if pressAge>=0 and pressAge<0.24 then scale=1-0.13*math.sin(pressAge/0.24*math.pi)end
local width,height=an.w*scale,32*scale
local left=SpotIcons.left(screen,width)
local iconX=left+16*scale
local center=Vec2(iconX,screen.y)
local flags=Enum.DrawFlags and Enum.DrawFlags.RoundCornersAll or 0
if type(Render.FilledRect)=="function"then
Render.FilledRect(Vec2(left,screen.y-height/2),Vec2(left+width,screen.y+height/2),Color(14,16,18,a(184)),height/2,flags)
else Render.FilledCircle(center,16*scale,Color(14,16,18,a(184)))end
if pressAge>=0 and pressAge<0.42 and type(Render.Circle)=="function"then
local k=pressAge/0.42
Render.Circle(center,17+k*20,an.blocked and Color(232,98,90,a(150*(1-k)))or ringColor(190*(1-k)),2,0,1,false,48)
end
local iconSize=24*scale
if SpotIcons.texture and type(Render.Image)=="function"then
Render.Image(SpotIcons.texture,Vec2(iconX-iconSize/2,screen.y-iconSize/2),Vec2(iconSize,iconSize),
Color(255,255,255,a(enabled and 255 or 170)),iconSize/2,flags,SpotIcons.uv0,SpotIcons.uv1,enabled and 0 or 1)
else Render.FilledCircle(center,10*scale,ringColor(255))end
SpotIcons.ring(center,14*scale,ringColor(255),2)
if busy then
an.spin=((an.spin or 0)+dt*3.2)%(2*math.pi)
for i=7,0,-1 do
local angle=an.spin-i*0.16
Render.FilledCircle(Vec2(iconX+math.cos(angle)*16*scale,screen.y+math.sin(angle)*16*scale),
(i==0 and 2.5 or 1.5)*scale,ringColor(240*(1-i/9)))
end
end
if an.open>0.01 and an.w>52 then
local tx=iconX+22*scale
local alpha=math.floor(a(255)*an.open)
local clipped=type(Render.PushClip)=="function"and type(Render.PopClip)=="function"
if clipped then Render.PushClip(Vec2(tx,screen.y-height/2),Vec2(left+width-6,screen.y+height/2))end
local bad=not busy and not ready
Render.Text(f.bold,12,label,Vec2(tx,screen.y-6),busy and Color(111,214,111,alpha)or(bad and Color(232,98,90,alpha)or Color(240,240,242,alpha)))
if busy then
local dividerX=tx+labelW+8
if type(Render.FilledRect)=="function"then
Render.FilledRect(Vec2(dividerX,screen.y-7),Vec2(dividerX+1,screen.y+7),Color(255,255,255,math.floor(a(46)*an.open)))
end
Render.Text(f.regular,11,timer,Vec2(dividerX+9,screen.y-5.5),Color(111,214,111,alpha))
end
if clipped then Render.PopClip()end
end
end
local Mod={}
Mod.ModelLegacy=(function()
local M={}
local kinds={move=true,pull1=true,pull2=true,wall=true,hammer=true,alacrity_attack=true,attack=true,attack_walk=true}
local maxSteps,maxGroups=64,64
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function coord(p)
return(type(p)=="table"or type(p)=="userdata")and finite(p.x)and finite(p.y)and finite(p.z)
and math.abs(p.x)<=20000 and math.abs(p.y)<=20000 and math.abs(p.z)<=5000
end
local function pcopy(p)return{x=p.x,y=p.y,z=p.z}end
local function dist(a,b)local dx,dy=a.x-b.x,a.y-b.y;return math.sqrt(dx*dx+dy*dy)end
function M.validate(r)
if type(r)~="table"or type(r.steps)~="table"or# r.steps<1 or# r.steps>maxSteps then return false,"invalid step count"end
if not finite(r.radius)or r.radius<100 or r.radius>30000 then return false,"invalid group radius"end
if not finite(r.nextId)or r.nextId%1~=0 or r.nextId<1 or r.nextId>1000000 then return false,"invalid next ID"end
local seen,anchor={},nil
for _,s in ipairs(r.steps)do
if type(s)~="table"or not kinds[s.kind]or not coord(s.pos)then return false,"invalid module"end
if not finite(s.id)or s.id%1~=0 or s.id<1 or s.id>=r.nextId or seen[s.id]then return false,"invalid module ID"end
seen[s.id]=true
if s.kind=="wall"then
if not finite(s.yaw)then return false,"invalid wall direction"end
if s.id==r.anchorId then anchor=s.pos end
elseif s.yaw~=nil then return false,"yaw belongs to wall only"end
if s.legacyStand and s.kind~="alacrity_attack"then return false,"invalid legacy flag"end
end
if not anchor then return false,"group trigger must reference an Ice Wall"end
for _,s in ipairs(r.steps)do if dist(s.pos,anchor)>r.radius+0.001 then return false,"module exceeds group radius"end end
return true
end
local function checked(r)
local ok,err=M.validate(r);if not ok then return nil,err end;return r
end
function M.fromLegacy(spot)
if type(spot)~="table"or not coord(spot.pos)or not finite(spot.yaw)then return nil,"invalid legacy wall"end
local template=spot.route==1 and{"pull1","pull2","wall","final"}or{"pull1","wall","pull2","final"}
local function positionFor(k)return k=="wall"and spot.pos or k=="pull1"and spot.pull or k=="pull2"and spot.pull2 or k=="final"and spot.final end
local radius=2500
for _,kind in ipairs(template)do local p=positionFor(kind);if p then if not coord(p)then return nil,"invalid legacy point"end;radius=math.max(radius,dist(p,spot.pos)+1)end end
local r={enabled=spot.enabled~=false,radius=radius,nextId=1,steps={}}
for _,kind in ipairs(template)do
local p=positionFor(kind)
if p then
local node={id=r.nextId,kind=kind=="final"and"alacrity_attack"or kind,pos=pcopy(p),yaw=kind=="wall"and spot.yaw%360 or nil,legacyStand=kind=="final"}
r.steps[# r.steps+1]=node;if kind=="wall"then r.anchorId=node.id end;r.nextId=r.nextId+1
end
end
return checked(r)
end
function M.decode(text)
if type(text)~="string"or text:sub(1,6)~="IWAM2;"then return nil,"invalid header"end
local out={}
for row in(text:sub(7)..";"):gmatch("(.-);")do
local fields={};for f in(row.."|"):gmatch("(.-)|")do fields[# fields+1]=f end
local enabled,radius,nextId,anchorId=(fields[1]or""):match("^(%d+),([^,]+),(%d+),(%d+)$")
if enabled~="0"and enabled~="1"then return nil,"invalid group"end
local r={enabled=enabled=="1",radius=tonumber(radius),nextId=tonumber(nextId),anchorId=tonumber(anchorId),steps={}}
for i=2,# fields do
local id,kind,x,y,z,yaw,legacy=fields[i]:match("^(%d+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([01])$")
if not id then return nil,"invalid module record"end
if kind~="wall"and yaw~="-"then return nil,"unexpected direction"end
r.steps[# r.steps+1]={id=tonumber(id),kind=kind,pos={x=tonumber(x),y=tonumber(y),z=tonumber(z)},yaw=yaw~="-"and tonumber(yaw)or nil,legacyStand=legacy=="1"}
end
local ok,err=M.validate(r);if not ok then return nil,err end
out[# out+1]=r;if# out>maxGroups then return nil,"too many groups"end
end
if# out==0 then return nil,"no groups"end
return out
end
return M
end)()
Mod.ModelFactory=(function()
return function(V2)
local M={}
local kinds={move=true,pull1=true,pull2=true,wall=true,hammer=true,alacrity_attack=true,attack=true,attack_walk=true,vision=true}
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function coord(p)return(type(p)=="table"or type(p)=="userdata")and finite(p.x)and finite(p.y)and finite(p.z)and math.abs(p.x)<=20000 and math.abs(p.y)<=20000 and math.abs(p.z)<=5000 end
local function cp(p)return{x=p.x,y=p.y,z=p.z}end
local function dist(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)end
local function raw(r)
local v={enabled=r.enabled~=false,radius=r.radius,nextId=r.nextId,trigger=cp(r.trigger),steps={}}
for i,s in ipairs(r.steps)do v.steps[i]={id=s.id,kind=s.kind,pos=cp(s.pos),yaw=s.yaw,legacyStand=s.legacyStand==true,checkRadius=s.checkRadius,emptyTarget=s.emptyTarget}end
return v
end
function M.validate(r)
if type(r)~="table"or type(r.steps)~="table"or# r.steps<1 or# r.steps>64 or not coord(r.trigger)then return false,"invalid route or trigger"end
if not finite(r.radius)or r.radius<100 or r.radius>30000 or not finite(r.nextId)or r.nextId%1~=0 or r.nextId<1 or r.nextId>1000000 then return false,"invalid group settings"end
local seen,walls={},0
for _,s in ipairs(r.steps)do
if type(s)~="table"or not kinds[s.kind]or not coord(s.pos)or not finite(s.id)or s.id%1~=0 or s.id<1 or s.id>=r.nextId or seen[s.id]then return false,"invalid module"end
seen[s.id]=true
if s.kind=="wall"then if not finite(s.yaw)then return false,"invalid wall direction"end;walls=walls+1
elseif s.yaw~=nil then return false,"yaw belongs to wall only"end
if s.legacyStand and s.kind~="alacrity_attack"then return false,"invalid legacy flag"end
if dist(s.pos,r.trigger)>r.radius+0.001 then return false,"module exceeds trigger placement radius"end
end
if walls<1 then return false,"keep at least one Ice Wall"end
for i,s in ipairs(r.steps)do
if s.kind=="vision"then
if not finite(s.checkRadius)or s.checkRadius<150 or s.checkRadius>1500 then return false,"invalid vision radius"end
if not finite(s.emptyTarget)or s.emptyTarget%1~=0 or s.emptyTarget<0 then return false,"invalid empty target"end
if s.emptyTarget~=0 then local found=false;for j=i+1,# r.steps do if r.steps[j].id==s.emptyTarget then found=true;break end end
if not found then return false,"vision target must be a later existing step; change target before delete/reorder"end
end
elseif s.checkRadius~=nil or s.emptyTarget~=nil then return false,"vision fields on non-vision step"end
end
return true
end
local function checked(r)local ok,err=M.validate(r);if not ok then return nil,err end;return r end
function M.new(pos,yaw,radius)
if not coord(pos)or not finite(yaw)then return nil,"invalid pose"end
return checked({enabled=true,radius=radius or 1500,nextId=2,trigger=cp(pos),steps={{id=1,kind="wall",pos=cp(pos),yaw=yaw%360}}})
end
function M.clone(r)local ok,e=M.validate(r);if not ok then return nil,e end;return raw(r)end
local function find(r,id)for i,s in ipairs(r.steps)do if s.id==id then return i,s end end end
function M.add(r,kind,pos,yaw,index)
local a,e=M.clone(r);if not a then return nil,e end
index=index or# a.steps+1
if not kinds[kind]or not coord(pos)or type(index)~="number"or index%1~=0 or index<1 or index># a.steps+1 then return nil,"invalid add"end
table.insert(a.steps,index,{id=a.nextId,kind=kind,pos=cp(pos),yaw=kind=="wall"and yaw or nil,checkRadius=kind=="vision"and 450 or nil,emptyTarget=kind=="vision"and 0 or nil});a.nextId=a.nextId+1;return checked(a)
end
function M.remove(r,id)local a,e=M.clone(r);if not a then return nil,e end;local i=find(a,id);if not i then return nil,"unknown module"end;table.remove(a.steps,i);return checked(a)end
function M.reorder(r,id,index)
local a,e=M.clone(r);if not a then return nil,e end;local i=find(a,id)
if not i or type(index)~="number"or index%1~=0 or index<1 or index># a.steps then return nil,"invalid reorder"end
local node=table.remove(a.steps,i);table.insert(a.steps,index,node);return checked(a)
end
function M.movePoint(r,id,pos,yaw)
local a,e=M.clone(r);if not a then return nil,e end;local _,node=find(a,id)
if not node or not coord(pos)then return nil,"invalid point"end
node.pos=cp(pos);if yaw~=nil then if node.kind~="wall"or not finite(yaw)then return nil,"invalid yaw"end;node.yaw=yaw%360 end;return checked(a)
end
function M.setVision(r,id,radius,target)
local a,e=M.clone(r);if not a then return nil,e end;local _,node=find(a,id)
if not node or node.kind~="vision"then return nil,"select vision check"end
node.checkRadius=radius;node.emptyTarget=target;return checked(a)
end
function M.moveTrigger(r,pos)local a,e=M.clone(r);if not a then return nil,e end;if not coord(pos)then return nil,"invalid trigger"end;a.trigger=cp(pos);return checked(a)end
function M.setRadius(r,radius)local a,e=M.clone(r);if not a then return nil,e end;a.radius=radius;return checked(a)end
local function migrate(old)
local wall
for _,s in ipairs(old.steps)do if s.id==old.anchorId and s.kind=="wall"then wall=s;break end end
if not wall then return nil,"old trigger wall missing"end
local a={enabled=old.enabled,radius=old.radius,nextId=old.nextId,trigger=cp(wall.pos),steps=old.steps}
return M.clone(a)
end
function M.fromLegacy(spot)
local old,e=V2.fromLegacy(spot);if not old then return nil,e end
local group,why=migrate(old);if not group then return nil,why end
local radius=1500
for _,step in ipairs(group.steps)do radius=math.max(radius,dist(step.pos,group.trigger)+1)end
group.radius=radius;return checked(group)
end
function M.encode(groups)
if type(groups)~="table"or# groups<1 or# groups>64 then return nil,"invalid groups"end
local hasVision=false;for _,r in ipairs(groups)do for _,node in ipairs(r.steps)do if node.kind=="vision"then hasVision=true end end end
local rows={hasVision and"IWAM4"or"IWAM3"}
for _,r in ipairs(groups)do
local ok,e=M.validate(r);if not ok then return nil,e end
local f={string.format("%d,%.6f,%d,%.6f,%.6f,%.6f",r.enabled==false and 0 or 1,r.radius,r.nextId,r.trigger.x,r.trigger.y,r.trigger.z)}
for _,s in ipairs(r.steps)do
local row=string.format("%d,%s,%.6f,%.6f,%.6f,%s,%d",s.id,s.kind,s.pos.x,s.pos.y,s.pos.z,s.yaw and string.format("%.6f",s.yaw%360)or"-",s.legacyStand and 1 or 0)
if s.kind=="vision"then row=row..string.format(",%.6f,%d",s.checkRadius,s.emptyTarget)end
f[# f+1]=row
end
rows[# rows+1]=table.concat(f,"|")
end
return table.concat(rows,";")
end
function M.decode(text)
if type(text)~="string"then return nil,"invalid header"end
if text:sub(1,6)=="IWAM2;"then
local prior,e=V2.decode(text);if not prior then return nil,e end
local out={};for i,r in ipairs(prior)do local a,err=migrate(r);if not a then return nil,err end;out[i]=a end;return out
end
local is4=text:sub(1,6)=="IWAM4;"
if not is4 and text:sub(1,6)~="IWAM3;"then return nil,"invalid header"end
local out={}
for row in(text:sub(7)..";"):gmatch("(.-);")do
local f={};for x in(row.."|"):gmatch("(.-)|")do f[# f+1]=x end
local enabled,radius,id,x,y,z=(f[1]or""):match("^(%d+),([^,]+),(%d+),([^,]+),([^,]+),([^,]+)$")
if enabled~="0"and enabled~="1"then return nil,"invalid group"end
local r={enabled=enabled=="1",radius=tonumber(radius),nextId=tonumber(id),trigger={x=tonumber(x),y=tonumber(y),z=tonumber(z)},steps={}}
for i=2,# f do
local sid,kind,sx,sy,sz,yaw,legacy,rad,target=f[i]:match("^(%d+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([01]),([^,]+),(%d+)$")
if not sid then sid,kind,sx,sy,sz,yaw,legacy=f[i]:match("^(%d+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([01])$")end
if not sid or(kind~="wall"and yaw~="-")or(kind=="vision"and(not is4 or not rad))or(kind~="vision"and rad)then return nil,"invalid module record"end
r.steps[# r.steps+1]={id=tonumber(sid),kind=kind,pos={x=tonumber(sx),y=tonumber(sy),z=tonumber(sz)},yaw=yaw~="-"and tonumber(yaw)or nil,legacyStand=legacy=="1",checkRadius=rad and tonumber(rad)or nil,emptyTarget=target and tonumber(target)or nil}
end
local ok,e=M.validate(r);if not ok then return nil,e end;out[# out+1]=r;if# out>64 then return nil,"too many groups"end
end
if# out==0 then return nil,"no groups"end;return out
end
return M
end
end)()
Mod.Runner=(function()
local Runner={};Runner.__index=Runner
local allowed={move=true,pull1=true,pull2=true,wall=true,hammer=true,alacrity_attack=true,attack=true,attack_walk=true,vision=true}
local function finite(x)return type(x)=="number"and x==x and math.abs(x)<math.huge end
local function snapshot(route)
local result={steps={}}
for i,s in ipairs(route.steps)do
result.steps[i]={id=s.id,kind=s.kind,pos={x=s.pos.x,y=s.pos.y,z=s.pos.z},yaw=s.yaw,legacyStand=s.legacyStand==true,checkRadius=s.checkRadius,emptyTarget=s.emptyTarget}
end
return result
end
function Runner.new(route,model,handlers,options)
if not model or type(model.validate)~="function"then return nil,"model unavailable"end
local ok,err=model.validate(route);if not ok then return nil,err end
if route.enabled==false then return nil,"route disabled"end
if type(handlers)~="table"then return nil,"handlers unavailable"end
for _,s in ipairs(route.steps)do
local h=handlers[s.kind]
if not allowed[s.kind]or type(h)~="table"or type(h.begin)~="function"or type(h.tick)~="function"then
return nil,"missing handler: "..tostring(s.kind)
end
end
local t=(options and options.timeout)or 25
if not finite(t)or t<=0 then return nil,"invalid timeout"end
local timeouts={}
if options and options.timeouts then
if type(options.timeouts)~="table"then return nil,"invalid step timeouts"end
for kind,value in pairs(options.timeouts)do
if not allowed[kind]or not finite(value)or value<=0 then return nil,"invalid step timeout: "..tostring(kind)end
timeouts[kind]=value
end
end
return setmetatable({route=snapshot(route),handlers=handlers,index=0,phase="ready",timeout=t,timeouts=timeouts,neutralConfirmed=false},Runner)
end
function Runner:cancel(reason)
if self.phase=="done"or self.phase=="failed"or self.phase=="cancelled"then return end
local current=self.route.steps[self.index]
if current and self.phase=="running"then
local h=self.handlers[current.kind]
if type(h.cancel)=="function"then pcall(h.cancel,current,reason or"cancelled")end
end
self.phase="cancelled";self.reason=reason or"cancelled"
end
function Runner:fail(reason)
local current=self.route.steps[self.index]
if current and self.phase=="running"then
local h=self.handlers[current.kind]
if type(h.cancel)=="function"then pcall(h.cancel,current,reason)end
end
self.phase="failed";self.reason=tostring(reason or"step failed")
end
function Runner:emptyBranch(step)
local target=step.emptyTarget
if target==0 then self.phase="done";self.reason="no visible neutrals: route ended";return end
for j=self.index+1,# self.route.steps do if self.route.steps[j].id==target then self.jumpIndex=j;self.phase="ready";self.reason="no visible neutrals: jump";return end end
self:fail("invalid vision jump target")
end
function Runner:tick(now)
if self.phase=="done"or self.phase=="failed"or self.phase=="cancelled"then return self.phase,self.reason end
if not finite(now)then self:fail("invalid clock");return self.phase,self.reason end
if self.lastNow and now<self.lastNow then self:fail("clock moved backwards");return self.phase,self.reason end
self.lastNow=now
if self.phase=="ready"then
local prev=self.route.steps[self.index];local nextStep=self.route.steps[self.jumpIndex or(self.index+1)]
if prev and prev.kind=="wall"and nextStep and nextStep.kind=="hammer"then
local wall=self.handlers.wall;local ready=wall and wall.hammerReadyAt and wall.hammerReadyAt()
if finite(ready)and now<ready then return self.phase,self.reason end
end
self.index=self.jumpIndex or(self.index+1);self.jumpIndex=nil
local step=self.route.steps[self.index]
if not step then self.phase="done";self.reason="route complete";return self.phase,self.reason end
if step.kind=="wall"and not self.neutralConfirmed then
self.blockedBeforeBegin=true;self:fail("Ice Wall blocked: no successful Check Neutrals in this run")
return self.phase,self.reason
end
self.phase="running";self.startedAt=now
local ok,status,reason=pcall(self.handlers[step.kind].begin,step,now)
if not ok then self:fail("begin error: "..tostring(status));return self.phase,self.reason end
if status=="done"then
if step.kind=="vision"then self.neutralConfirmed=true end
self.phase="ready"
elseif status=="empty"and step.kind=="vision"then self:emptyBranch(step)
elseif status=="fail"then self:fail(reason)
elseif status~="pending"then self:fail("invalid begin result")end
return self.phase,self.reason
end
local step=self.route.steps[self.index]
if now-self.startedAt>(self.timeouts[step.kind]or self.timeout)then self:fail("step timeout: "..step.kind);return self.phase,self.reason end
local ok,status,reason=pcall(self.handlers[step.kind].tick,step,now)
if not ok then self:fail("tick error: "..tostring(status));return self.phase,self.reason end
if status=="done"then
if step.kind=="vision"then self.neutralConfirmed=true end
self.phase="ready"
elseif status=="fail"then self:fail(reason)
elseif status~="pending"then self:fail("invalid tick result")end
return self.phase,self.reason
end
return Runner
end)()
Mod.Editor=(function()
return function(Model,api)
local E={groups={},message="Ready"}
function E:load(groups)self.groups=groups;return true end
function E:exportData()return Model.encode(self.groups)end
function E:importData(text)
if api.running()then self.message="Stop the route before importing";return false end
if api.readOnly()then self.message="Storage is read-only; import rejected";return false end
local groups,err=Model.decode(text)
if not groups then self.message="Import rejected: "..tostring(err);return false end
local ok,result=pcall(api.save,text)
if not ok or result~=true then self.message="Save failed; original unchanged";return false end
self.groups=groups;self.message="Imported and saved";return true
end
return E
end
end)()
Mod.Tracker=(function()
local Tracker={};Tracker.__index=Tracker
function Tracker.new()
return setmetatable({hero=nil,all=0,targets=setmetatable({},{__mode="k"})},Tracker)
end
function Tracker:reset(hero)
self.hero=hero;self.all=0;self.targets=setmetatable({},{__mode="k"})
end
function Tracker:record(data)
if not self.hero or not data or data.isAttack~=true or data.source~=self.hero then return false end
self.all=self.all+1
if data.target~=nil then self.targets[data.target]=(self.targets[data.target]or 0)+1 end
return true
end
function Tracker:serial(hero,target)
if not self.hero or hero~=self.hero then return nil end
if target~=nil then return self.targets[target]or 0 end
return self.all
end
return Tracker
end)()
Mod.Journal=(function()
return function(api)
assert(type(api)=="table"and type(api.read)=="function"and type(api.write)=="function"and type(api.validate)=="function")
local J={active=nil,generation=0,readOnly=false,reason=""}
local function read(key,default)
local ok,value=pcall(api.read,key,default)
if not ok or type(value)~="string"then return nil end
return value
end
local function write(key,value)
local ok,result=pcall(api.write,key,value)
return ok and result~=false and read(key,"")==value
end
local function unpackSlot(text)
if type(text)~="string"then return nil end
local gen,payload=text:match("^IWAJ1|(%d+)|(.+)$")
gen=tonumber(gen)
if not gen or gen<1 or gen%1~=0 or gen>1000000000 then return nil end
local ok,valid=pcall(api.validate,payload)
if not ok or valid~=true then return nil end
return{generation=gen,payload=payload}
end
local function slot(name)return unpackSlot(read("slot_"..name,""))end
local function legacy()
local text=read("legacy","")
if text==nil then return nil,"legacy read failed"end
if text==""then return nil,"empty"end
local ok,valid=pcall(api.validate,text)
if not ok or valid~=true then return nil,"invalid previous modular data"end
return text
end
function J:load()
self.active=nil;self.generation=0;self.readOnly=false;self.reason=""
local pointer=read("active","")
if pointer==nil then self.readOnly=true;self.reason="manifest read failed";return nil,self.reason end
if pointer==""then
local a,b=slot("A"),slot("B")
if a or b then
self.readOnly=true;self.reason="orphaned slots; manual recovery required"
local l=legacy();return l,self.reason
end
local old,why=legacy()
if why and why~="empty"then self.readOnly=true;self.reason=why end
return old,self.reason
end
local name,gen=pointer:match("^([AB]):(%d+)$");gen=tonumber(gen)
local chosen=name and slot(name)or nil
if chosen and chosen.generation==gen then
self.active=name;self.generation=gen;return chosen.payload,""
end
self.readOnly=true;self.reason="active slot or manifest invalid; recovered read-only"
local other=name=="A"and slot("B")or(name=="B"and slot("A")or nil)
if other then return other.payload,self.reason end
local a,b=slot("A"),slot("B")
if a and b then return(a.generation>=b.generation and a.payload or b.payload),self.reason end
if a or b then return(a or b).payload,self.reason end
local old=legacy();return old,self.reason
end
function J:save(payload)
if self.readOnly then return false,"journal is read-only"end
local ok,valid=pcall(api.validate,payload)
if not ok or valid~=true then return false,"invalid data"end
local before=read("active","")
if before==nil then return false,"manifest read failed"end
local expected=self.active and(self.active..":"..self.generation)or""
if before~=expected then self.readOnly=true;return false,"manifest changed externally"end
if self.generation>=1000000000 then return false,"generation limit reached"end
local newSlot=self.active=="A"and"B"or"A"
local gen=self.generation+1;local blob="IWAJ1|"..gen.."|"..payload
if not write("slot_"..newSlot,blob)then return false,"slot write verification failed"end
if not write("active",newSlot..":"..gen)then
if not write("active",before)then self.readOnly=true end
return false,"manifest write verification failed"
end
self.active=newSlot;self.generation=gen;return true
end
return J
end
end)()
Mod.Move=(function()
return function(ctx)
local st
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,v=pcall(fn,...);if ok then return v end
end
local function finite(x)return type(x)=="number"and x==x and math.abs(x)<math.huge end
local function valid(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function distance(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function send(hero,kind,pos)
local player=ctx.player();local e=Enum and Enum.UnitOrder and Enum.UnitOrder[kind]
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not player or not e or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,res=pcall(Player.PrepareUnitOrders,player,e,nil,pos,nil,issuer,hero,false,false,true,false,"iwa_module_move",false)
return ok and res~=false
end
local function tick(step,now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","hero unavailable"end
local p=call(Entity and Entity.GetAbsOrigin,st.hero)
if not valid(p)then return"fail","hero position unavailable"end
if distance(p,st.target)<=20 then
if not send(st.hero,"DOTA_UNIT_ORDER_STOP",p)then return"fail","stop order failed"end
st=nil;return"done"
end
if distance(p,st.sample)>=12 then st.sample=Vector(p.x,p.y,p.z);st.progressAt=now end
if now-st.progressAt>4 then return"fail","move stuck"end
local running=call(NPC and NPC.IsRunning,st.hero)
if now-st.sentAt>=0.75 and(st.sentAt==-math.huge or running==false or now-st.progressAt>=1.2)then
if not send(st.hero,"DOTA_UNIT_ORDER_MOVE_TO_POSITION",st.target)then return"fail","move order failed"end
st.sentAt=now
end
return"pending"
end
local function begin(step,now)
local hero=ctx.hero()
if not hero or call(Entity and Entity.IsAlive,hero)~=true or not valid(step.pos)then return"fail","hero or move point unavailable"end
local p=call(Entity and Entity.GetAbsOrigin,hero);if not valid(p)then return"fail","hero position unavailable"end
st={hero=hero,target=Vector(step.pos.x,step.pos.y,step.pos.z),sample=Vector(p.x,p.y,p.z),progressAt=now,sentAt=-math.huge}
return tick(step,now)
end
return{begin=begin,tick=tick,cancel=function()st=nil end}
end
end)()
Mod.Hammer=(function()
return function(ctx)
local state
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,a=pcall(fn,...);if ok then return a end
end
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function dist(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function position(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function item(hero)
local mana=call(NPC and NPC.GetMana,hero)
local seen=false
for _,name in ipairs({"item_starforge","item_meteor_hammer"})do
local it=call(NPC and NPC.GetItem,hero,name,true)
if it then
seen=true
local enabled=call(Item and Item.IsItemEnabled,it)
local castable=finite(mana)and call(Ability and Ability.IsCastable,it,mana)or false
local cd=call(Ability and Ability.GetCooldown,it)
if enabled==true and castable==true and(not finite(cd)or cd<=0)then return it,name end
end
end
return nil,seen and"Meteor Hammer / Starforge unavailable"or"Meteor Hammer / Starforge missing"
end
local function channelDuration(it)
local fn=Ability and Ability.GetLevelSpecialValueFor
for _,key in ipairs({"max_duration","channel_time"})do
local value=call(fn,it,key)
if finite(value)and value>=0.2 and value<=10 then return value end
end
return nil
end
local function order(hero,it,target)
local player=ctx.player()
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_POSITION
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not player or not order or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,order,nil,Vector(target.x,target.y,target.z),it,issuer,hero,
false,false,true,false,"iwa_module_hammer",false)
return ok and result~=false
end
local function castReady(now)
local hero=ctx.hero();if not hero or hero~=state.hero or call(Entity and Entity.IsAlive,hero)~=true then return"fail","hero unavailable"end
local p=call(Entity and Entity.GetAbsOrigin,hero)
if not position(p)then return"fail","hero position unavailable"end
local gap=dist(p,state.target)
if gap>state.range-25 then
if dist(p,state.progress)>=12 then state.progress=Vector(p.x,p.y,p.z);state.lastProgress=now end
if now-state.lastProgress>4 then return"fail","hammer approach stuck"end
if now-state.lastMove>=0.45 then
local travel=math.max(0,gap-(state.range-50))
local goal=Vector(p.x+(state.target.x-p.x)*travel/gap,p.y+(state.target.y-p.y)*travel/gap,state.target.z)
local ok,result=pcall(ctx.moveTo,hero,goal)
if not ok or result==false then return"fail","hammer approach order failed"end
state.lastMove=now
end
return"pending"
end
local mana=call(NPC and NPC.GetMana,hero)
local cd=call(Ability and Ability.GetCooldown,state.item)
if not finite(mana)or call(Ability and Ability.IsCastable,state.item,mana)~=true or(finite(cd)and cd>0)then return"fail","hammer no longer castable"end
if not order(hero,state.item,state.target)then return"fail","hammer cast order failed"end
state.phase="waiting_channel";state.sentAt=now
return"pending"
end
local function begin(step,now)
local hero=ctx.hero()
if not hero or call(Entity and Entity.IsAlive,hero)~=true or not position(step.pos)then return"fail","hero or hammer target unavailable"end
local it,name=item(hero);if not it then return"fail",name end
if type(Ability and Ability.IsChannelling)~="function"then return"fail","item channel API unavailable"end
local duration=channelDuration(it)
if not duration then return"fail","hammer channel duration unavailable"end
local range=call(Ability.GetCastRange,it)
if not finite(range)or range<=50 then range=600 end
local p=call(Entity and Entity.GetAbsOrigin,hero)
if not position(p)then return"fail","hero position unavailable"end
state={hero=hero,item=it,name=name,target=Vector(step.pos.x,step.pos.y,step.pos.z),duration=duration,range=range,
phase="approach",progress=Vector(p.x,p.y,p.z),lastProgress=now,lastMove=-math.huge}
return castReady(now)
end
local function tick(step,now)
if not state then return"fail","hammer state missing"end
if ctx.hero()~=state.hero or call(Entity and Entity.IsAlive,state.hero)~=true then return"fail","hero unavailable"end
if state.phase=="approach"then return castReady(now)end
local channel=call(Ability and Ability.IsChannelling,state.item)
if type(channel)~="boolean"then return"fail","item channel status unavailable"end
if channel then
if state.phase~="channel"then state.phase="channel";state.channelStart=now end
return"pending"
end
if state.phase=="waiting_channel"then
if now-state.sentAt>3 then return"fail","hammer channel did not start"end
return"pending"
end
if state.phase=="channel"then
local elapsed=now-state.channelStart
if elapsed+0.15<state.duration then return"fail","hammer channel interrupted"end
state=nil;return"done"
end
return"fail","unknown hammer phase"
end
return{begin=begin,tick=tick,cancel=function()state=nil end}
end
end)()
Mod.Attack=(function()
return function(ctx)
local st
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,value=pcall(fn,...);if ok then return value end
end
local function finite(v)return type(v)=="number"and v==v and math.abs(v)<math.huge end
local function valid(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function distance(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function send(hero,target)
local player=ctx.player()
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not player or not order or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,order,nil,target,nil,issuer,hero,false,false,true,false,"iwa_module_attack",false)
return ok and result~=false
end
local function begin(step,now)
local hero=ctx.hero();local player=ctx.player()
if not hero or not player or call(Entity and Entity.IsAlive,hero)~=true or not valid(step.pos)then return"fail","attack target or hero unavailable"end
if type(ctx.projectileSerial)~="function"then return"fail","attack confirmation API unavailable"end
local serial=ctx.projectileSerial(hero)
if not finite(serial)then return"fail","attack confirmation unavailable"end
local target=Vector(step.pos.x,step.pos.y,step.pos.z)
local p=call(Entity and Entity.GetAbsOrigin,hero);if not valid(p)then return"fail","hero position unavailable"end
if not send(hero,target)then return"fail","attack order failed"end
st={hero=hero,target=target,serial=serial,sample=Vector(p.x,p.y,p.z),progressAt=now,startedAt=now,
attempts=1,maxAttempts=step.retryIdleGround==true and 3 or 1,lastOrder=now,orbFinal=step.retryIdleGround==true}
return"pending"
end
local function tick(step,now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","hero unavailable"end
local serial=ctx.projectileSerial(st.hero)
if not finite(serial)then return"fail","attack confirmation unavailable"end
if serial>st.serial then st=nil;return"done"end
local p=call(Entity and Entity.GetAbsOrigin,st.hero)
if not valid(p)then return"fail","hero position unavailable"end
local attacking=call(NPC and NPC.IsAttacking,st.hero)
local running=call(NPC and NPC.IsRunning,st.hero)
if st.orbFinal then
if attacking==false and running==true and now-st.lastOrder>=0.35 then st=nil;return"done"end
if attacking==false and running==false and distance(p,st.target)>25 and now-st.lastOrder>=0.35 then st=nil;return"done"end
if now-st.lastOrder>4 and(attacking~=false or running==nil)then
return"fail","orbwalk final attack unconfirmed; ground order preserved"
end
end
if distance(p,st.target)<=(st.orbFinal and 25 or 20)and attacking==false and running==false then
if st.attempts<st.maxAttempts then
if now-st.lastOrder>=0.65 then
if not send(st.hero,st.target)then return"fail","attack retry order failed"end
st.attempts=st.attempts+1;st.lastOrder=now;st.progressAt=now
end
return"pending"
end
if now-st.lastOrder>=0.35 then st=nil;return"done"end
end
if distance(p,st.sample)>=12 then st.sample=Vector(p.x,p.y,p.z);st.progressAt=now end
if now-st.progressAt>4 and attacking~=true then return"fail","attack move stalled"end
return"pending"
end
return{begin=begin,tick=tick,cancel=function()st=nil end}
end
end)()
Mod.AttackWalk=(function()
return function(ctx,groundAttack)
local st
local groundIssued=false
local waitingWindup=false
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,v=pcall(fn,...);if ok then return v end
end
local function finite(x)return type(x)=="number"and x==x and math.abs(x)<math.huge end
local function valid(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function dist(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function copy(p)return Vector(p.x,p.y,p.z)end
local function eligible(ent,hero,team)
if not ent or ent==hero or call(Entity and Entity.IsAlive,ent)~=true then return false end
local other=call(Entity and Entity.GetTeamNum,ent)
if not finite(other)or(other~=2 and other~=3 and other~=4)or other==team then return false end
if call(NPC and NPC.IsStructure,ent)==true then return false end
local dormant=call(Entity and Entity.IsDormant,ent);local visible=call(NPC and NPC.IsVisible,ent)
if dormant==true or visible==false or(dormant~=false and visible~=true)then return false end
if call(NPC and NPC.IsWaitingToSpawn,ent)==true then return false end
local states=Enum and Enum.ModifierState
for _,name in ipairs({"INVULNERABLE","ATTACK_IMMUNE","UNSELECTABLE","OUT_OF_GAME"})do
local code=states and states["MODIFIER_STATE_"..name]
if code and call(NPC and NPC.HasState,ent,code)==true then return false end
end
return true
end
local function attackRange(hero,target)
local base=call(NPC and NPC.GetAttackRange,hero);local bonus=call(NPC and NPC.GetAttackRangeBonus,hero)
if not finite(base)or base<0 or(bonus~=nil and not finite(bonus))then return nil end
local hull=call(NPC and NPC.GetHullRadius,target);if not finite(hull)or hull<0 then hull=0 end
local range=base+(bonus or 0)+hull-35
if range<=0 then return nil end
return range
end
local function selectTarget(hero,hp,team)
local all=call(NPCs and NPCs.GetAll)
if type(all)~="table"then return nil,"enemy scan unavailable"end
local best,bestGap
for _,ent in pairs(all)do
if eligible(ent,hero,team)then
local p=call(Entity and Entity.GetAbsOrigin,ent);local range=attackRange(hero,ent)
if valid(p)and range then
local d=dist(hp,p)
if d<=range and(not bestGap or d<bestGap)then best,bestGap=ent,d end
end
end
end
return best
end
local function timing(hero)
local interval=call(NPC and NPC.GetSecondsPerAttack,hero,false)
local point=call(NPC and NPC.GetAttackAnimPoint,hero)
local speed=call(NPC and NPC.GetAttackSpeed,hero,false)
if not finite(interval)or interval<=0 or interval>10 or not finite(point)or point<=0 then return nil end
if finite(speed)and speed>10 then point=point*100/speed
else
local base=call(NPC and NPC.GetAttackTime,hero)
if not finite(base)or base<=0 then return nil end
point=point*interval/base
end
if not finite(point)or point<=0 or point>interval then return nil end
return interval,point
end
local function order(key,target,pos)
local player=ctx.player();local kind=Enum and Enum.UnitOrder and Enum.UnitOrder[key]
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not player or not kind or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,target,pos,nil,issuer,st.hero,false,false,true,false,"iwa_module_attack_walk",false)
return ok and result~=false
end
local function move(now,force)
if not force and st.moving then return true end
if not order("DOTA_UNIT_ORDER_MOVE_TO_POSITION",nil,st.destination)then return false end
st.moving=true;st.lastMove=now;return true
end
local function arrive(hp,now)
if dist(hp,st.destination)>25 then st.safeArrival=false;return nil end
local attacking=call(NPC and NPC.IsAttacking,st.hero)
local serial=ctx.projectileSerial(st.hero)
if not st.safeArrival and attacking~=false and not(finite(serial)and serial>st.arrivalSerial)then
waitingWindup=true;st.arrivalWait=st.arrivalWait or now
if now-st.arrivalWait>4 then return"fail","orbwalk arrival windup unconfirmed; no ground order sent"end
return"pending"
end
waitingWindup=false;st.safeArrival=false
if type(groundAttack)~="table"or type(groundAttack.begin)~="function"or type(groundAttack.tick)~="function"then
return"fail","attack-ground adapter unavailable"
end
st.groundStep={id=st.id,pos=copy(st.destination),retryIdleGround=true};st.phase="ground"
local result,reason=groundAttack.begin(st.groundStep,now)
if result=="pending"or result=="done"then groundIssued=true end
if result=="done"then st=nil end
return result,reason
end
local function begin(step,now)
groundIssued=false;waitingWindup=false
local hero=ctx.hero();local p=hero and call(Entity and Entity.GetAbsOrigin,hero)
if not hero or not ctx.player()or call(Entity and Entity.IsAlive,hero)~=true or not valid(step.pos)or not valid(p)then return"fail","orb-walk point or hero unavailable"end
if call(NPC and NPC.IsRanged,hero)~=true then return"fail","orb-walk requires a ranged hero and projectile events"end
if type(ctx.projectileSerial)~="function"or not finite(ctx.projectileSerial(hero))then return"fail","projectile confirmation unavailable"end
local team=call(Entity and Entity.GetTeamNum,hero)
if not finite(team)or team<=0 or not timing(hero)then return"fail","attack timing or team unavailable"end
st={hero=hero,team=team,id=step.id,destination=copy(step.pos),phase="move",sample=copy(p),progressAt=now,nextAttack=now,moving=false,arrivalSerial=ctx.projectileSerial(hero)}
return"pending"
end
local function tick(step,now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","hero unavailable"end
if st.phase=="ground"then
local result,reason=groundAttack.tick(st.groundStep,now)
if result=="done"then st=nil end
return result,reason
end
local hp=call(Entity and Entity.GetAbsOrigin,st.hero)
if not valid(hp)then return"fail","hero position unavailable"end
if st.phase=="windup"then
local serial=ctx.projectileSerial(st.hero,st.target)
if not finite(serial)then return"fail","projectile confirmation unavailable"end
if serial>st.serial then
local interval,point=timing(st.hero)
if not interval then return"fail","attack timing unavailable after projectile"end
st.nextAttack=now+math.max(0.05,interval-point+0.05)
st.safeArrival=true
st.phase="move";st.target=nil;st.progressAt=now;st.sample=copy(hp)
local result,reason=arrive(hp,now)
if result then return result,reason end
if not move(now,true)then return"fail","orb-walk move order failed"end
return"pending"
end
if dist(hp,st.destination)<=25 then
waitingWindup=call(NPC and NPC.IsAttacking,st.hero)~=false
local _,point=timing(st.hero)
if point and now-st.attackAt>=math.max(0.65,point+0.2)and call(NPC and NPC.IsAttacking,st.hero)==false then
st.phase="move";st.target=nil;st.progressAt=now;st.sample=copy(hp)
return arrive(hp,now)
end
end
local targetPos=call(Entity and Entity.GetAbsOrigin,st.target)
local range=attackRange(st.hero,st.target)
if not eligible(st.target,st.hero,st.team)or not valid(targetPos)or not range or dist(hp,targetPos)>range+10 then
if dist(hp,st.destination)<=25 and call(NPC and NPC.IsAttacking,st.hero)~=false then
if now-st.attackAt>4 then return"fail","attack windup unconfirmed at destination"end
return"pending"
end
st.phase="move";st.target=nil;st.progressAt=now;st.sample=copy(hp)
local result,reason=arrive(hp,now)
if result then return result,reason end
if not move(now,true)then return"fail","orb-walk move order failed"end
return"pending"
end
local interval=timing(st.hero)
if not interval then return"fail","attack timing unavailable"end
if now-st.attackAt>math.max(2.5,interval+1.5)then return"fail","attack projectile not observed"end
return"pending"
end
local result,reason=arrive(hp,now)
if result then return result,reason end
if dist(hp,st.sample)>=12 then st.sample=copy(hp);st.progressAt=now end
if now-st.progressAt>4 then return"fail","orb-walk stalled"end
if now>=st.nextAttack and now>=(st.nextScan or 0)then
st.nextScan=now+0.1
local target,why=selectTarget(st.hero,hp,st.team)
if why then return"fail",why end
if target then
local serial=ctx.projectileSerial(st.hero,target)
if not finite(serial)then return"fail","projectile confirmation unavailable"end
local targetPos=call(Entity and Entity.GetAbsOrigin,target)
if not valid(targetPos)or not order("DOTA_UNIT_ORDER_ATTACK_TARGET",target,targetPos)then return"fail","orb-walk attack order failed"end
st.phase="windup";st.target=target;st.serial=serial;st.arrivalSerial=ctx.projectileSerial(st.hero);st.safeArrival=false;st.attackAt=now;st.moving=false
return"pending"
end
end
if not move(now,false)then return"fail","orb-walk move order failed"end
return"pending"
end
local function cancel(step,reason)
if st and st.phase=="ground"and type(groundAttack.cancel)=="function"then pcall(groundAttack.cancel,st.groundStep,reason)end
st=nil
end
return{begin=begin,tick=tick,cancel=cancel,noStopOnFailure=function()return groundIssued or waitingWindup end}
end
end)()
Mod.Alacrity=(function()
return function(ctx,move,attack)
local st
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,v=pcall(fn,...);if ok then return v end
end
local function finite(x)return type(x)=="number"and x==x and math.abs(x)<math.huge end
local function prepared(hero)
for i=3,4 do
local ab=call(NPC and NPC.GetAbilityByIndex,hero,i)
if ab and call(Ability and Ability.GetName,ab)=="invoker_alacrity"and call(Ability and Ability.IsHidden,ab)~=true then return ab end
end
end
local function cast(hero,kind,ab,target)
local player=ctx.player();local enum=Enum and Enum.UnitOrder and Enum.UnitOrder[kind]
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
local pos=call(Entity and Entity.GetAbsOrigin,hero)
if not player or not enum or not issuer or not pos or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,r=pcall(Player.PrepareUnitOrders,player,enum,target,pos,ab,issuer,hero,false,false,true,false,"iwa_module_alacrity",false)
return ok and r~=false
end
local function attackBegin(step,now)
local actual=step
if step.legacyStand then
if type(ctx.legacyAttackPoint)~="function"then return"fail","legacy attack direction unavailable"end
local p=ctx.legacyAttackPoint(st.hero,step)
if not p or not finite(p.x)or not finite(p.y)or not finite(p.z)then return"fail","legacy attack point unavailable"end
actual={id=step.id,kind=step.kind,pos=p}
end
st.attackStep=actual;st.phase="attack"
return attack.begin(actual,now)
end
local function skip(step,now,reason)
if type(ctx.alacritySkipped)=="function"then pcall(ctx.alacritySkipped,reason)end
return attackBegin(step,now)
end
local function initial(step,now)
local hero=st.hero
if call(NPC and NPC.HasModifier,hero,"modifier_invoker_alacrity")==true then return attackBegin(step,now)end
local ab=prepared(hero)
if ab then
local mana=call(NPC and NPC.GetMana,hero)
if not finite(mana)or call(Ability and Ability.IsCastable,ab,mana)~=true then return skip(step,now,"Alacrity not castable (cooldown, mana or state)")end
local cd=call(Ability and Ability.GetCooldown,ab)
if not finite(cd)then return skip(step,now,"Alacrity cooldown unavailable")end
if cd>0 then return skip(step,now,"Alacrity cooldown")end
if not cast(hero,"DOTA_UNIT_ORDER_CAST_TARGET",ab,hero)then return skip(step,now,"Alacrity cast order failed")end
st.ability=ab;st.cd=cd;st.castAt=now;st.phase="confirm"
return"pending"
end
local hidden=call(NPC and NPC.GetAbility,hero,"invoker_alacrity")
local hiddenCd=hidden and call(Ability and Ability.GetCooldown,hidden)
if finite(hiddenCd)and hiddenCd>0 then return skip(step,now,"Alacrity cooldown")end
local w=call(NPC and NPC.GetAbility,hero,"invoker_wex")
local e=call(NPC and NPC.GetAbility,hero,"invoker_exort")
local inv=call(NPC and NPC.GetAbility,hero,"invoker_invoke")
local wl=w and call(Ability and Ability.GetLevel,w)or 0
local el=e and call(Ability and Ability.GetLevel,e)or 0
local mana=call(NPC and NPC.GetMana,hero)
if not w or not e or not inv or not finite(wl)or wl<1 or not finite(el)or el<1 or not finite(mana)
or call(Ability and Ability.IsCastable,inv,mana)~=true then return skip(step,now,"Wex, Exort or Invoke unavailable")end
st.recipe={w,w,e,inv};st.orbIndex=1;st.phase="invoke";st.nextAt=now
return"pending"
end
local function begin(step,now)
local hero=ctx.hero()
if not hero or call(Entity and Entity.IsAlive,hero)~=true then return"fail","hero unavailable"end
if type(move)~="table"or type(attack)~="table"then return"fail","movement or attack adapter unavailable"end
st={hero=hero,phase="init"}
if step.legacyStand then
st.phase="legacy_move";local result,reason=move.begin(step,now)
if result=="done"then return initial(step,now)end
return result,reason
end
return initial(step,now)
end
local function tick(step,now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","hero unavailable"end
if st.phase=="legacy_move"then
local result,reason=move.tick(step,now)
if result=="done"then return initial(step,now)end
return result,reason
end
if st.phase=="attack"then return attack.tick(st.attackStep,now)end
if st.phase=="confirm"then
local cd=call(Ability and Ability.GetCooldown,st.ability)
if call(NPC and NPC.HasModifier,st.hero,"modifier_invoker_alacrity")==true or(finite(cd)and cd>st.cd+0.05)then return attackBegin(step,now)end
if now-st.castAt>2 then return skip(step,now,"Alacrity cast not confirmed")end
return"pending"
end
if st.phase=="invoke"then
if now<st.nextAt then return"pending"end
local ab=st.recipe[st.orbIndex]
if not ab then st.phase="wait_prepared";st.invokeAt=now;return"pending"end
local mana=call(NPC and NPC.GetMana,st.hero)
if not finite(mana)or call(Ability and Ability.IsCastable,ab,mana)~=true then return skip(step,now,"orb or Invoke unavailable")end
if not cast(st.hero,"DOTA_UNIT_ORDER_CAST_NO_TARGET",ab,nil)then return skip(step,now,"orb or Invoke order failed")end
st.orbIndex=st.orbIndex+1;st.nextAt=now+0.12;return"pending"
end
if st.phase=="wait_prepared"then
if prepared(st.hero)then return initial(step,now)end
if now-st.invokeAt>2 then return skip(step,now,"Invoke did not prepare Alacrity")end
return"pending"
end
return"fail","unknown Alacrity phase"
end
local function cancel(step,reason)
if st and st.phase=="legacy_move"and type(move.cancel)=="function"then pcall(move.cancel,step,reason)end
if st and st.phase=="attack"and type(attack.cancel)=="function"then pcall(attack.cancel,st.attackStep,reason)end
st=nil
end
return{begin=begin,tick=tick,cancel=cancel}
end
end)()
Mod.Wall=(function()
return function(ctx)
local st,lastCastPending
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,v=pcall(fn,...);if ok then return v end
end
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function valid(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function distance(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function copy(p)return Vector(p.x,p.y,p.z)end
local function trace(event,detail)if type(ctx.wallTrace)=="function"then pcall(ctx.wallTrace,event,detail)end end
local function blocked(me)
return call(NPC and NPC.IsStunned,me)==true or call(NPC and NPC.IsSilenced,me)==true
or call(NPC and NPC.IsChannellingAbility,me)==true
end
local function ability(me)
local a=call(NPC and NPC.GetAbility,me,"invoker_ice_wall")
local level=a and call(Ability and Ability.GetLevel,a)
if not a or not finite(level)or level<1 or call(Ability and Ability.IsHidden,a)~=false then
return nil,"Ice Wall not invoked: invoke it first"
end
local mana=call(NPC and NPC.GetMana,me)
if not finite(mana)or call(Ability and Ability.IsCastable,a,mana)~=true then return nil,"Ice Wall unavailable (cooldown / mana / state)"end
return a
end
local function stop(me,p)
local player=ctx.player();local u=Enum and Enum.UnitOrder;local issuer=Enum and Enum.PlayerOrderIssuer
if not player or not u or not u.DOTA_UNIT_ORDER_STOP or not issuer or not issuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,r=pcall(Player.PrepareUnitOrders,player,u.DOTA_UNIT_ORDER_STOP,nil,p,nil,issuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
me,false,false,true,true,"iwa_stop_v327",false)
return ok and r~=false
end
local function move(me,p)
if not NPC or type(NPC.MoveTo)~="function"then return false end
local ok,r=pcall(NPC.MoveTo,me,p,false,false,false,false,"iwa_module_wall",true)
return ok and r~=false
end
local function moveStable(me,p,now)
local n=st.nav
if not n then n={sample=copy(p),movedAt=now,sentAt=-math.huge};st.nav=n end
if distance(n.sample,p)>=8 then n.sample=copy(p);n.movedAt=now end
local running=call(NPC and NPC.IsRunning,me)
if now-n.sentAt<0.45 then return true end
if n.sentAt~=-math.huge and now-n.movedAt<0.65 and running~=false then return true end
if n.sentAt~=-math.huge and now-n.movedAt<0.45 then return true end
if not move(me,st.stand)then return false end
n.sentAt=now;return true
end
local function stalled(p,now)
local w=st.motion
if not w then w={pos=copy(p),at=now};st.motion=w end
if distance(w.pos,p)>=12 then w.pos=copy(p);w.at=now end
return now-w.at>4
end
local function begin(step,now)
local me=ctx.hero();lastCastPending=false
if not me or call(Entity and Entity.IsAlive,me)~=true or not valid(step.pos)or not finite(step.yaw)then return"fail","invalid hero or Ice Wall pose"end
if blocked(me)then return"fail","Cannot start: stunned, silenced or channeling"end
local ab,why=ability(me);if not ab then return"fail",why end
local pos=call(Entity and Entity.GetAbsOrigin,me);if not valid(pos)then return"fail","hero position unavailable"end
st={hero=me,stand=copy(step.pos),yaw=step.yaw,phase="move",started=now,nextOrder=0,retries=0}
trace("BEGIN_RC6",string.format("stand %.0f %.0f yaw %.1f",step.pos.x,step.pos.y,step.yaw))
return"pending"
end
local function tick(step,now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","hero unavailable"end
local me=st.hero
if st.phase=="confirm"then
local cd=call(Ability and Ability.GetCooldown,st.ability)
if finite(cd)and cd>st.castCooldown+0.05 then trace("CONFIRMED_RC6","");lastCastPending=false;st=nil;return"done"end
if now-st.castAt>2.5 then return"fail","Cast not confirmed; no automatic retry"end
return"pending"
end
if blocked(me)then return"fail","Stopped: stunned, silenced or channeling"end
local ab,why=ability(me);if not ab then return"fail",why end
local pos=call(Entity and Entity.GetAbsOrigin,me);if not valid(pos)then return"fail","hero position unavailable"end
local dist=distance(pos,st.stand)
if st.phase=="move"then
if dist<=20 then
if not stop(me,pos)then return"fail","Ice Wall arrival STOP failed"end
st.phase="arrival";st.arrivalAt=now;trace("ARRIVAL_RC6","stop; wait=120ms")
else
if stalled(pos,now)then return"fail","Stopped: no movement for 4 seconds"end
if now>=st.nextOrder then
st.nextOrder=now+0.15
if not moveStable(me,pos,now)then return"fail","Ice Wall stand move failed"end
end
end
return"pending"
elseif st.phase=="arrival"then
if now-st.arrivalAt<0.12 then return"pending"end
if dist>100 then
st.retries=st.retries+1
if st.retries>3 then return"fail","Stopped: alignment failed after 3 corrections"end
st.phase="move";st.nextOrder=0;st.nav=nil;st.motion=nil;trace("CORRECT_RC6",string.format("distance=%.1f",dist));return"pending"
end
local rad=st.yaw*math.pi/180
st.turn=Vector(pos.x+math.cos(rad)*50,pos.y+math.sin(rad)*50,pos.z)
st.phase="turn";st.turnAt=now;st.turnProgressAt=now;st.turnBestGap=50
if not move(me,st.turn)then return"fail","Ice Wall turn order failed"end
trace("TURN_RC6","one fixed 50-unit endpoint")
return"pending"
elseif st.phase=="turn"then
local gap=distance(pos,st.turn)
if dist>100 then return"fail","Stopped: short turn left safe casting position"end
if gap<=5 then
local cd=call(Ability and Ability.GetCooldown,ab);if not finite(cd)then return"fail","Ice Wall cooldown unavailable"end
st.castCooldown=cd;st.ability=ab;st.castAt=now;st.phase="confirm";lastCastPending=true
if not Ability or type(Ability.CastNoTarget)~="function"then return"fail","Ice Wall cast API unavailable"end
local ok,r=pcall(Ability.CastNoTarget,ab,false,true,true,"iwa_wall_v327")
trace("CAST_RC6","endpoint reached; no precast STOP")
if not ok or r==false then return"fail","Ice Wall cast API failed"end
return"pending"
end
if gap<st.turnBestGap-1 then st.turnBestGap=gap;st.turnProgressAt=now end
if now-st.turnProgressAt>2.5 or now-st.turnAt>4 then return"fail","Stopped: short turn endpoint not reached"end
return"pending"
end
return"fail","unknown Ice Wall phase"
end
return{begin=begin,tick=tick,cancel=function()st=nil end,noStopOnFailure=function()return lastCastPending==true end}
end
end)()
Mod.Pull=(function()
return function(ctx)
local st
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,v=pcall(fn,...);if ok then return v end
end
local function finite(x)return type(x)=="number"and x==x and math.abs(x)<math.huge end
local function valid(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function dist(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function copy(p)return Vector(p.x,p.y,p.z)end
local function blocked(ent)
if call(NPC and NPC.IsWaitingToSpawn,ent)==true then return true end
local states=Enum and Enum.ModifierState
for _,name in ipairs({"INVULNERABLE","ATTACK_IMMUNE","UNSELECTABLE","OUT_OF_GAME"})do
local code=states and states["MODIFIER_STATE_"..name]
if code and call(NPC and NPC.HasState,ent,code)==true then return true end
end
return false
end
local function eligible(ent)
if not ent or call(Entity and Entity.IsAlive,ent)~=true then return false end
local dormant=call(Entity and Entity.IsDormant,ent)
local visible=call(NPC and NPC.IsVisible,ent)
if dormant==true or visible==false or(dormant~=false and visible~=true)then return false end
local name=call(NPC and NPC.GetUnitName,ent)
if type(name)~="string"or not name:match("^npc_dota_neutral_")then return false end
return call(Entity and Entity.GetTeamNum,ent)==4 and not blocked(ent)
end
local function scan(hero)
local all=call(NPCs and NPCs.GetAll)
if type(all)~="table"then return nil,"cannot enumerate neutrals"end
local hp=call(Entity and Entity.GetAbsOrigin,hero)
if not valid(hp)then return nil,"hero position unavailable"end
local best,gap
for _,ent in pairs(all)do
if eligible(ent)then
local p=call(Entity and Entity.GetAbsOrigin,ent)
if valid(p)then
local campGap=dist(p,st.anchor)
if campGap<=450 and dist(hp,p)<=1600 and(not gap or campGap<gap)then best=ent;gap=campGap end
end
end
end
return best
end
local function visibleCamp(anchor)
if not FogOfWar or type(FogOfWar.IsPointVisible)~="function"then return nil end
for _,p in ipairs({{0,0},{180,0},{-180,0},{0,180},{0,-180}})do
local v=call(FogOfWar.IsPointVisible,Vector(anchor.x+p[1],anchor.y+p[2],anchor.z))
if v==false then return false elseif v~=true then return nil end
end
return true
end
local function order(key,target,pos)
local player=ctx.player();local kind=Enum and Enum.UnitOrder and Enum.UnitOrder[key]
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not player or not kind or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,r=pcall(Player.PrepareUnitOrders,player,kind,target,pos,nil,issuer,st.hero,false,false,true,false,"iwa_module_pull",false)
return ok and r~=false
end
local function move(goal,now)
if now-(st.lastMove or-math.huge)<0.45 then return true end
local ok,r=pcall(ctx.moveTo,st.hero,goal)
if not ok or r==false then return false end
st.lastMove=now;return true
end
local function progress(pos,now)
if dist(pos,st.sample)>=12 then st.sample=copy(pos);st.progressAt=now end
return now-st.progressAt<=4
end
local function startAttack(target,pos,now)
local serial=ctx.projectileSerial(st.hero,target)
if not finite(serial)then return"fail","pull projectile confirmation unavailable"end
if not order("DOTA_UNIT_ORDER_ATTACK_TARGET",target,pos)then return"fail","pull attack order failed"end
st.phase="attack";st.target=target;st.serial=serial;st.attackAt=now;st.retried=false
return"pending"
end
local function tick(step,now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","hero unavailable"end
if now-st.startedAt>15 then return"fail","pull search timed out"end
local hp=call(Entity and Entity.GetAbsOrigin,st.hero)
if not valid(hp)then return"fail","hero position unavailable"end
if st.phase=="attack"then
local serial=ctx.projectileSerial(st.hero,st.target)
if not finite(serial)then return"fail","pull projectile confirmation unavailable"end
if serial>st.serial then st=nil;return"done","attack projectile observed"end
if not eligible(st.target)then st.phase="search";st.target=nil;st.visionAt=nil;return"pending"end
if now-st.attackAt>8 then return"fail","pull attack projectile not observed"end
local attacking=call(NPC and NPC.IsAttacking,st.hero)
if not st.retried and attacking==false and now-st.attackAt>=0.18 then
local p=call(Entity and Entity.GetAbsOrigin,st.target)
if not valid(p)or not order("DOTA_UNIT_ORDER_ATTACK_TARGET",st.target,p)then return"fail","pull retry order failed"end
st.retried=true
end
return"pending"
end
if st.phase=="approach"then
if not eligible(st.target)then st.phase="search";st.target=nil;st.visionAt=nil;return"pending"end
local p=call(Entity and Entity.GetAbsOrigin,st.target)
local range=call(NPC and NPC.GetAttackRange,st.hero)
if not valid(p)or not finite(range)or range<=40 then return"fail","attack range or target unavailable"end
local gap=dist(hp,p)
if gap<=range-40 then return startAttack(st.target,p,now)end
if not progress(hp,now)then return"fail","pull approach stuck"end
local travel=math.max(0,gap-(range-75))
local goal=Vector(hp.x+(p.x-hp.x)*travel/gap,hp.y+(p.y-hp.y)*travel/gap,p.z)
if not move(goal,now)then return"fail","pull approach order failed"end
return"pending"
end
local target,err=scan(st.hero);if err then return"fail",err end
if target then st.target=target;st.phase="approach";st.progressAt=now;st.sample=copy(hp);return tick(step,now)end
local gap=dist(hp,st.anchor);local seen=visibleCamp(st.anchor)
local threshold=seen==false and 350 or 500
if seen==true or gap<=threshold+5 then
if not st.visionAt then
if not order("DOTA_UNIT_ORDER_STOP",nil,hp)then return"fail","pull vision stop failed"end
st.visionAt=now+0.12
end
if now>=st.visionAt then
local found,e=scan(st.hero);if e then return"fail",e end
if found then st.target=found;st.phase="approach";st.sample=copy(hp);st.progressAt=now;return tick(step,now)end
st=nil;return"done","camp empty after bounded vision probe"
end
return"pending"
end
st.visionAt=nil
if not progress(hp,now)then return"fail","camp vision movement stuck"end
local travel=math.max(0,gap-threshold)
local goal=Vector(hp.x+(st.anchor.x-hp.x)*travel/gap,hp.y+(st.anchor.y-hp.y)*travel/gap,st.anchor.z)
if not move(goal,now)then return"fail","camp vision movement failed"end
return"pending"
end
local function begin(step,now)
local hero=ctx.hero()
if not hero or call(Entity and Entity.IsAlive,hero)~=true or not valid(step.pos)then return"fail","invalid hero or pull position"end
if type(ctx.projectileSerial)~="function"or type(ctx.moveTo)~="function"then return"fail","pull host adapter unavailable"end
local p=call(Entity and Entity.GetAbsOrigin,hero);if not valid(p)then return"fail","hero position unavailable"end
st={hero=hero,anchor=copy(step.pos),phase="search",startedAt=now,sample=copy(p),progressAt=now}
return tick(step,now)
end
return{begin=begin,tick=tick,cancel=function()st=nil end}
end
end)()
Mod.Preflight=(function()
return function(ctx)
local st
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,v=pcall(fn,...);if ok then return v end
end
local function finite(v)return type(v)=="number"and v==v and math.abs(v)<math.huge end
local function blocked(hero)
return call(NPC and NPC.IsStunned,hero)==true or call(NPC and NPC.IsSilenced,hero)==true
or call(NPC and NPC.IsChannellingAbility,hero)==true
end
local function wall(hero)
return call(NPC and NPC.GetAbility,hero,"invoker_ice_wall")
end
local function preparedReady(hero)
local ab=wall(hero)
if not ab or call(Ability and Ability.IsHidden,ab)~=false then return nil,"not prepared"end
local level=call(Ability and Ability.GetLevel,ab)
if not finite(level)or level<1 then return false,"Ice Wall unavailable or unlearned"end
local cd=call(Ability and Ability.GetCooldown,ab)
if not finite(cd)then return false,"Ice Wall cooldown unavailable"end
if cd>0 then return false,string.format("Ice Wall cooldown %.1fs",cd)end
local mana=call(NPC and NPC.GetMana,hero)
if not finite(mana)or call(Ability and Ability.IsCastable,ab,mana)~=true then return false,"Ice Wall not castable (mana or state)"end
if blocked(hero)then return false,"Cannot start: stunned, silenced or channeling"end
return true
end
local function order(hero,ab)
local player=ctx.player();local pos=call(Entity and Entity.GetAbsOrigin,hero)
local kind=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not player or not pos or not kind or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,nil,pos,ab,issuer,hero,false,false,true,false,"iwa_preflight_icewall",false)
return ok and result~=false
end
local function begin(hero,now)
st=nil
if not hero or ctx.hero()~=hero or call(Entity and Entity.IsAlive,hero)~=true then return"fail","Invoker unavailable"end
if blocked(hero)then return"fail","Cannot start: stunned, silenced or channeling"end
local ready,reason=preparedReady(hero)
if ready==true then return"done"end
if ready==false then return"fail",reason end
local existing=wall(hero);local cd=existing and call(Ability and Ability.GetCooldown,existing)
if finite(cd)and cd>0 then return"fail",string.format("Ice Wall cooldown %.1fs",cd)end
local q=call(NPC and NPC.GetAbility,hero,"invoker_quas")
local e=call(NPC and NPC.GetAbility,hero,"invoker_exort")
local inv=call(NPC and NPC.GetAbility,hero,"invoker_invoke")
local mana=call(NPC and NPC.GetMana,hero)
for _,ab in ipairs({q or false,e or false,inv or false})do
local level=ab and call(Ability and Ability.GetLevel,ab)
if not ab or not finite(level)or level<1 or not finite(mana)or call(Ability and Ability.IsCastable,ab,mana)~=true then
return"fail","Cannot Invoke Ice Wall: Quas, Exort, Invoke, mana or cooldown unavailable"
end
end
st={hero=hero,recipe={q,q,e,inv},index=1,nextAt=now,phase="invoke"}
return"pending"
end
local function tick(now)
if not st or ctx.hero()~=st.hero or call(Entity and Entity.IsAlive,st.hero)~=true then return"fail","Invoker unavailable"end
if blocked(st.hero)then return"fail","Cannot Invoke Ice Wall: stunned, silenced or channeling"end
if st.phase=="invoke"then
if now<st.nextAt then return"pending"end
local ab=st.recipe[st.index]
if not ab then st.phase="confirm";st.invokedAt=now;return"pending"end
local mana=call(NPC and NPC.GetMana,st.hero)
if not finite(mana)or call(Ability and Ability.IsCastable,ab,mana)~=true then return"fail","Cannot Invoke Ice Wall: orb or Invoke unavailable"end
if not order(st.hero,ab)then return"fail","Ice Wall Invoke order failed"end
st.index=st.index+1;st.nextAt=now+0.12
return"pending"
end
local ready,reason=preparedReady(st.hero)
if ready==true then st=nil;return"done"end
if ready==false then return"fail",reason end
if now-st.invokedAt>2 then return"fail","Ice Wall Invoke not confirmed"end
return"pending"
end
return{begin=begin,tick=tick,cancel=function()st=nil end}
end
end)()
Mod.Model=Mod.ModelFactory(Mod.ModelLegacy)
Mod.Variants=(function(M)
local oldValidate,oldClone,oldEncode,oldDecode=M.validate,M.clone,M.encode,M.decode
local function bare(g,src)
src=src or g
return{enabled=g.enabled,radius=g.radius,nextId=src.nextId,trigger=g.trigger,steps=src.steps}
end
local function count(g)return type(g.variants)=="table"and# g.variants or 1 end
function M.variantCount(g)return count(g)end
function M.validate(g)
local ok,err=oldValidate(g);if not ok then return false,err end
if g.variants==nil then if g.activeVariant~=nil then return false,"unexpected variant index"end;return true end
local n=count(g);local a=g.activeVariant
if n<1 or n>8 or type(a)~="number"or a%1~=0 or a<1 or a>n then return false,"invalid route variants"end
for i,v in ipairs(g.variants)do
if type(v)~="table"then return false,"invalid variant"end
local test=i==a and bare(g)or bare(g,v)
local good,why=oldValidate(test);if not good then return false,"variant "..i..": "..tostring(why)end
end
return true
end
function M.clone(g)
local ok,err=M.validate(g);if not ok then return nil,err end
local result,why=oldClone(bare(g));if not result then return nil,why end
if g.variants then
result.variants={};result.activeVariant=g.activeVariant
for i,v in ipairs(g.variants)do
local src=i==g.activeVariant and bare(g)or bare(g,v)
local c,e=oldClone(src);if not c then return nil,e end
result.variants[i]=c
end
end
return result
end
local function one(g,src)
local data,why=oldEncode({bare(g,src)});if not data then return nil,why end
return data
end
function M.encode(groups)
if type(groups)~="table"or# groups<1 or# groups>64 then return nil,"invalid groups"end
local multi=false
for _,g in ipairs(groups)do local ok,e=M.validate(g);if not ok then return nil,e end;if count(g)>1 then multi=true end end
if not multi then
local b={};for i,g in ipairs(groups)do b[i]=bare(g)end
return oldEncode(b)
end
local out={"IWAV1;",tostring(# groups),";"}
for _,g in ipairs(groups)do
local n=count(g);local active=g.activeVariant or 1
out[# out+1]=active..","..n..";"
for i=1,n do
local src=(i==active or not g.variants)and g or g.variants[i]
local data,e=one(g,src);if not data then return nil,e end
out[# out+1]=# data..":"..data
end
end
return table.concat(out)
end
function M.decode(data)
if type(data)~="string"or data:sub(1,6)~="IWAV1;"then return oldDecode(data)end
if# data>2000000 then return nil,"variant data too large"end
local i=7
local function number(delim)
local p=i;while p<=# data and data:byte(p)>=48 and data:byte(p)<=57 do p=p+1 end
if p==i or data:sub(p,p)~=delim or p-i>8 then return nil end
local v=tonumber(data:sub(i,p-1));i=p+1;return v
end
local ng=number(';');if not ng or ng<1 or ng>64 then return nil,"invalid variant group count"end
local groups={}
for k=1,ng do
local a=number(',');local n=number(';')
if not a or not n or n<1 or n>8 or a<1 or a>n then return nil,"invalid variant header"end
local variants={}
for j=1,n do
local len=number(':');if not len or len<1 or i+len-1># data then return nil,"invalid variant length"end
local text=data:sub(i,i+len-1);i=i+len
local gs,e=oldDecode(text);if not gs or# gs~=1 then return nil,"invalid variant: "..tostring(e)end
variants[j]=gs[1]
end
local chosen=variants[a]
local active=oldClone(chosen)
for _,v in ipairs(variants)do
if v.enabled~=active.enabled or v.radius~=active.radius or v.trigger.x~=active.trigger.x or v.trigger.y~=active.trigger.y or v.trigger.z~=active.trigger.z then return nil,"variant group settings mismatch"end
end
if n>1 then active.variants=variants;active.activeVariant=a end
local ok,e=M.validate(active);if not ok then return nil,e end
groups[k]=active
end
if i~=# data+1 then return nil,"trailing variant data"end
return groups
end
return M
end)(Mod.Model)
do
local presetData=[=[IWAV1;12;1,2;525:IWAM4;1,1500.000000,14,1144.272827,7381.173828,133.999878|7,move,655.149658,7414.724609,134.000000,-,0|9,vision,472.333008,7670.747559,134.000000,-,0,450.000000,10|1,pull1,358.002441,7689.724609,134.000000,-,0|10,move,1398.809204,7571.937012,141.709229,-,0|11,vision,1872.653564,7828.934570,128.000000,-,0,450.000000,3|2,pull2,2005.349854,7879.085938,128.000122,-,0|3,wall,1263.675903,7350.286621,134.000000,107.869782,0|13,move,1213.018921,7505.259766,134.000000,-,0|12,alacrity_attack,1202.228882,7511.635742,134.000122,-,0517:IWAM4;1,1500.000000,15,1144.272827,7381.173828,133.999878|7,move,1179.989746,7498.911133,134.000122,-,0|9,vision,1867.733765,7815.979980,128.000000,-,0,450.000000,10|1,pull1,2004.005981,7889.834961,128.000122,-,0|10,move,654.836060,7416.722656,134.000000,-,0|11,vision,461.739990,7656.661133,134.000000,-,0,450.000000,3|2,pull2,355.992004,7706.514648,134.000000,-,0|3,wall,1021.098022,7292.269043,134.000000,96.358002,0|13,hammer,1475.470459,7332.872070,147.000000,-,0|14,attack,1475.470459,7332.872070,147.000000,-,02,2;552:IWAM4;1,1500.000000,13,-1509.789185,-7819.386719,134.000000|5,move,-1217.182007,-7880.736328,133.999878,-,0|10,vision,-837.819824,-7777.829590,134.000000,-,0,450.000000,11|1,pull1,-741.774048,-7705.219727,134.000000,-,0|11,move,-1892.916504,-7997.995605,134.000000,-,0|12,vision,-2289.707031,-8148.750488,138.385620,-,0,450.000000,3|2,pull2,-2427.565674,-8232.761719,127.999878,-,0|3,wall,-1777.531250,-7728.750000,134.000000,286.853875,0|7,alacrity_attack,-1673.612549,-7901.261719,134.000000,-,0|8,attack_walk,-1663.484253,-7944.009277,134.000000,-,0540:IWAM4;1,1500.000000,15,-1509.789185,-7819.386719,134.000000|5,move,-1217.182007,-7880.736328,133.999878,-,0|10,vision,-837.819824,-7777.829590,134.000000,-,0,450.000000,11|1,pull1,-741.774048,-7705.219727,134.000000,-,0|11,move,-1892.916504,-7997.995605,134.000000,-,0|12,vision,-2289.707031,-8148.750488,138.385620,-,0,450.000000,3|2,pull2,-2427.565674,-8232.761719,127.999878,-,0|3,wall,-1777.531250,-7728.750000,134.000000,286.853875,0|13,hammer,-1622.709595,-7884.424316,134.000000,-,0|14,attack,-1700.788208,-7882.056152,134.000000,-,01,1;501:IWAM4;1,1500.000000,14,-7719.476562,-1078.475098,256.000000|7,move,-7830.933594,-939.765259,256.000000,-,0|12,vision,-8071.309082,-574.740234,256.000000,-,0,450.000000,13|2,pull2,-8179.627930,-463.900513,256.000000,-,0|13,vision,-7943.148438,-1679.564697,255.999878,-,0,450.000000,3|3,wall,-7788.834473,-1219.534912,256.000000,184.753750,0|11,move,-7999.329590,-1210.923096,256.000000,-,0|6,alacrity_attack,-7949.504883,-1194.761963,256.000122,-,0|9,attack_walk,-7760.379883,-937.112183,256.000000,-,01,1;257:IWAM3;1,1500.000000,5,8376.750000,380.562500,256.000000|1,pull1,8461.458984,1432.430176,256.000000,-,0|2,wall,8376.750000,380.562500,256.000000,165.925280,0|3,pull2,7905.744629,17.087646,256.000000,-,0|4,alacrity_attack,8085.343750,653.812500,256.000000,-,11,1;530:IWAM4;1,1500.000000,11,3777.634277,-564.206665,256.000000|7,move,3635.354492,-715.660217,256.000000,-,0|8,vision,3395.977295,-1167.915527,256.000000,-,0,450.000000,10|1,pull1,3325.520508,-1205.142700,256.000122,-,0|10,move,3708.441895,-567.889038,256.000000,-,0|9,vision,4186.989746,66.088867,256.000000,-,0,450.000000,3|2,pull2,4093.598145,27.888916,256.000000,-,0|3,wall,3548.311035,-467.210205,256.000000,326.661297,0|5,alacrity_attack,3773.091064,-557.609680,256.000000,-,0|6,attack_walk,3773.091064,-557.609680,256.000000,-,01,2;378:IWAM4;1,1500.000000,17,-4561.860840,4441.129395,128.000000|5,move,-4405.354980,4880.398438,128.000122,-,0|7,vision,-4136.457520,4871.238281,128.000000,-,0,450.000000,3|1,pull1,-4139.189941,4800.254395,128.000000,-,0|3,wall,-4411.431152,4256.936523,128.000000,146.327767,0|15,move,-4304.306641,4185.279297,128.000000,-,0|16,alacrity_attack,-4311.072266,4187.222656,128.000000,-,0418:IWAM4;1,1500.000000,16,-4561.860840,4441.129395,128.000000|5,move,-4405.354980,4880.398438,128.000122,-,0|7,vision,-4136.457520,4871.238281,128.000000,-,0,450.000000,3|1,pull1,-4139.189941,4800.254395,128.000000,-,0|3,wall,-4411.431152,4256.936523,128.000000,146.327767,0|9,hammer,-4618.647461,4448.050293,128.000000,-,0|15,move,-4304.306641,4185.279297,128.000000,-,0|10,attack,-4267.426270,4220.938477,128.000000,-,01,1;375:IWAM4;1,1500.000000,7,4279.074707,-4393.858398,128.000000|4,move,4358.932129,-4276.492676,128.000000,-,0|6,vision,4704.232422,-3935.660156,128.000000,-,0,450.000000,0|1,pull1,4749.552734,-3895.549316,128.000000,-,0|2,wall,4054.625000,-4385.687500,128.000000,333.256705,0|5,move,4221.810059,-4430.085449,128.000000,-,0|3,alacrity_attack,4274.750000,-4451.781250,128.000000,-,12,2;487:IWAM4;1,1500.000000,11,-1831.781250,4499.250000,202.968750|7,move,-2101.423340,4246.950195,256.000000,-,0|9,vision,-2424.527344,4041.812744,255.999878,-,0,450.000000,10|1,pull1,-2575.856445,3862.604004,255.999878,-,0|10,vision,-1022.384094,4896.995605,134.000000,-,0,450.000000,3|2,pull2,-852.344727,4930.441406,134.000000,-,0|3,wall,-1839.232056,4643.594727,134.000000,299.509204,0|8,move,-1752.587524,4403.334473,210.626587,-,0|5,alacrity_attack,-1831.781250,4499.250000,202.968750,-,0529:IWAM4;1,1500.000000,13,-1831.781250,4499.250000,202.968750|7,move,-2101.423340,4246.950195,256.000000,-,0|9,vision,-2424.527344,4041.812744,255.999878,-,0,450.000000,10|1,pull1,-2575.856445,3862.604004,255.999878,-,0|10,vision,-1022.384094,4896.995605,134.000000,-,0,450.000000,3|2,pull2,-852.344727,4930.441406,134.000000,-,0|3,wall,-1839.232056,4643.594727,134.000000,299.509204,0|8,move,-1752.587524,4403.334473,210.626587,-,0|11,hammer,-1560.478394,4636.280273,134.000000,-,0|12,attack,-1831.781250,4499.250000,202.968750,-,02,2;590:IWAM4;1,1500.000000,16,1270.710693,-4586.451172,256.000000|12,move,621.891724,-4883.469727,134.000000,-,0|13,vision,289.633911,-5044.355469,134.000000,-,0,450.000000,15|1,pull1,186.325378,-5154.948730,134.000000,-,0|15,move,1400.786621,-4347.366699,256.000000,-,0|14,vision,1783.785645,-4056.748535,256.000122,-,0,450.000000,3|2,pull2,1842.094971,-4001.153564,256.000000,-,0|3,wall,1219.172729,-4796.093750,134.000000,129.331544,0|10,move,1037.397095,-4640.428711,134.000000,-,0|6,alacrity_attack,1104.696045,-4620.543945,162.076172,-,0|7,attack_walk,1177.703613,-4469.064941,256.000000,-,0577:IWAM4;1,1500.000000,18,1270.710693,-4586.451172,256.000000|12,move,621.891724,-4883.469727,134.000000,-,0|13,vision,289.633911,-5044.355469,134.000000,-,0,450.000000,15|1,pull1,186.325378,-5154.948730,134.000000,-,0|15,move,1400.786621,-4347.366699,256.000000,-,0|14,vision,1783.785645,-4056.748535,256.000122,-,0,450.000000,3|2,pull2,1842.094971,-4001.153564,256.000000,-,0|3,wall,1219.172729,-4796.093750,134.000000,129.331544,0|10,move,1037.397095,-4640.428711,134.000000,-,0|16,hammer,887.588562,-4848.844727,133.999878,-,0|17,attack,1221.591797,-4365.547363,256.000000,-,01,1;393:IWAM4;1,1500.000000,12,-4414.746094,380.997803,256.000000|10,vision,-4868.672363,65.947968,256.000000,-,0,450.000000,11|1,pull1,-4805.433594,-98.420227,256.000122,-,0|11,vision,-4102.639648,847.096863,256.000000,-,0,450.000000,3|3,wall,-4176.203125,435.795105,256.000000,137.157591,0|6,alacrity_attack,-4257.696777,297.595947,256.000000,-,0|8,attack_walk,-3958.548828,117.985474,256.000000,-,02,2;556:IWAM4;1,1750.000000,22,-1644.581055,-4022.300781,128.000000|17,move,-1602.129639,-4440.426758,128.000000,-,0|18,vision,-1843.898315,-4700.840820,128.000000,-,0,450.000000,19|2,pull1,-2009.189331,-4709.054199,128.000000,-,0|19,move,-1565.492554,-3854.570068,128.000000,-,0|20,vision,-1481.457031,-3456.988525,128.000000,-,0,450.000000,1|3,pull2,-1455.591431,-3362.725586,128.000000,-,0|1,wall,-1923.463623,-4008.997559,128.000000,339.748100,0|9,alacrity_attack,-1724.360474,-4137.536621,128.000000,-,0|16,attack_walk,-1609.933105,-4442.507324,128.000000,-,0543:IWAM4;1,1750.000000,25,-1644.581055,-4022.300781,128.000000|17,move,-1602.129639,-4440.426758,128.000000,-,0|18,vision,-1843.898315,-4700.840820,128.000000,-,0,450.000000,19|2,pull1,-2009.189331,-4709.054199,128.000000,-,0|19,move,-1565.492554,-3854.570068,128.000000,-,0|20,vision,-1481.457031,-3456.988525,128.000000,-,0,450.000000,1|3,pull2,-1455.591431,-3362.725586,128.000000,-,0|1,wall,-1964.710938,-4016.926270,128.000000,339.748100,0|22,hammer,-1707.971802,-4026.634277,128.000000,-,0|23,attack,-1564.241455,-3935.514160,128.000000,-,02,2;524:IWAM4;1,1500.000000,11,1400.632812,3416.362793,128.000000|8,move,1179.101562,3132.874512,128.000000,-,0|9,vision,1081.793457,2649.914795,128.000000,-,0,450.000000,7|2,pull1,1025.393921,2684.003418,128.000000,-,0|7,move,1276.187012,3516.367432,128.000000,-,0|10,vision,1241.292725,4113.599121,128.000000,-,0,450.000000,1|3,pull1,1215.464355,4079.541748,127.999878,-,0|1,wall,1463.530762,3362.617920,128.000000,173.181177,0|6,move,1280.537354,3393.084473,128.000000,-,0|4,alacrity_attack,1265.474854,3371.029053,128.000000,-,0516:IWAM4;1,1500.000000,12,1400.632812,3416.362793,128.000000|8,move,1179.101562,3132.874512,128.000000,-,0|9,vision,1081.793457,2649.914795,128.000000,-,0,450.000000,7|2,pull1,1025.393921,2684.003418,128.000000,-,0|7,move,1276.187012,3516.367432,128.000000,-,0|10,vision,1241.292725,4113.599121,128.000000,-,0,450.000000,1|3,pull1,1215.464355,4079.541748,127.999878,-,0|1,wall,1463.530762,3362.617920,128.000000,173.181177,0|6,move,1280.537354,3393.084473,128.000000,-,0|11,hammer,1333.666992,3321.279541,128.000000,-,0]=]
local H={run=nil,hero=nil,status="Ready",swallow=false,views={},readOnly=false,alacrityLog={}}
H.tracker=Mod.Tracker.new()
local function safeCall(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...);if ok then return a,b end
end
local function activeRun()return H.run and H.run.phase~="done"and H.run.phase~="failed"and H.run.phase~="cancelled"end
local api={}
function api.running()return activeRun()==true end
function api.captured()return safeCall(Input and Input.IsInputCaptured)==true end
local keys={active="mini_active",slot_A="mini_slot_a",slot_B="mini_slot_b",legacy="mini_unused"}
H.journal=Mod.Journal({
read=function(key,default)
if not Config or type(Config.ReadString)~="function"then return nil end
return Config.ReadString("icewall_suite_mini_v1",keys[key],default)
end,
write=function(key,value)
if not Config or type(Config.WriteString)~="function"then return false end
Config.WriteString("icewall_suite_mini_v1",keys[key],value);return true
end,
validate=function(payload)return Mod.Model.decode(payload)~=nil end
})
function api.save(text)
if H.readOnly then return false end
local ok=H.journal:save(text);return ok==true
end
function api.readOnly()return H.readOnly end
H.editor=Mod.Editor(Mod.Model,api)
local function loadGroups()
local text,reason=H.journal:load();H.readOnly=H.journal.readOnly==true
local groups,err=Mod.Model.decode(text or presetData)
if not groups then H.readOnly=true;groups,err=Mod.Model.decode(presetData)end
assert(groups,"built-in preset invalid: "..tostring(err))
H.editor:load(groups)
if H.readOnly then H.status="Read-only: "..tostring(reason or err);H.editor.message=H.status
else H.status="Loaded "..# groups.." routes"end
end
loadGroups()
for _,page in ipairs(NX.pages)do
if page.id=="icewall"then for _,c in ipairs(page.controls)do if c~=ui.enabled then c:Disabled(true)end end end
end
local context={}
function context.hero()return localHero()end
function context.player()return safeCall(Players and Players.GetLocal)end
function context.alacrityTrace(detail)
local line=string.format("%.2f %s",time(),tostring(detail))
H.alacrityLog[# H.alacrityLog+1]=line;if# H.alacrityLog>30 then table.remove(H.alacrityLog,1)end
safeCall(Log and Log.Write,"[Ice Wall Modular][Alacrity] "..line)
end
function context.alacritySkipped(reason)
context.alacrityTrace("fallback to attack: "..tostring(reason))
end
function context.wallTrace(event,detail)
safeCall(Log and Log.Write,"[Ice Wall Modular][Wall] "..tostring(event).." "..tostring(detail or""))
end
function context.projectileSerial(hero,target)return H.tracker:serial(hero,target)end
function context.moveTo(hero,pos)
local player=context.player();local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
local kind=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION
if not player or not issuer or not kind or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,nil,Vector(pos.x,pos.y,pos.z),nil,issuer,hero,
false,false,true,false,"iwa_module_move",false)
return ok and result~=false
end
function context.legacyAttackPoint(hero,step)
local p=safeCall(Entity and Entity.GetAbsOrigin,hero);if not p then return nil end
local target=Pull.finalAttackTarget(hero)
local dest=target and safeCall(Entity and Entity.GetAbsOrigin,target)
if not dest and H.run and H.run.route then
for i=H.run.index-1,1,-1 do
local prev=H.run.route.steps[i]
if prev.kind=="pull1"or prev.kind=="pull2"then dest=prev.pos;break end
end
end
local dx,dy=dest and dest.x-p.x or 1,dest and dest.y-p.y or 0
local len=math.sqrt(dx*dx+dy*dy);if len<1 then dx,dy,len=1,0,1 end
return Vector(p.x+dx/len*40,p.y+dy/len*40,p.z)
end
local function hammerOrAttack()
local hammer=Mod.Hammer(context);local attack=Mod.Attack(context);local attacking=false
local function fallback(step,now,reason)
if hammer.cancel then hammer.cancel(step,reason)end
attacking=true;safeCall(Log and Log.Write,"[Ice Wall Modular] Hammer unavailable; attack ground: "..tostring(reason))
return attack.begin(step,now)
end
local function eligible(reason)
return reason=="Meteor Hammer / Starforge missing"or reason=="Meteor Hammer / Starforge unavailable"or reason=="hammer no longer castable"
end
return{begin=function(step,now)
attacking=false;local result,why=hammer.begin(step,now)
if result=="fail"and eligible(why)then return fallback(step,now,why)end
return result,why
end,tick=function(step,now)
if attacking then return attack.tick(step,now)end
local result,why=hammer.tick(step,now)
if result=="fail"and eligible(why)then return fallback(step,now,why)end
return result,why
end,cancel=function(step,why)
if attacking then if attack.cancel then attack.cancel(step,why)end
elseif hammer.cancel then hammer.cancel(step,why)end
end}
end
local function handlers()
return{vision={begin=function(step)
local found,why=H.neutralCheck(step.pos,step.checkRadius)
safeCall(Log and Log.Write,"[Ice Wall Vision] "..(found==true and"visible neutral"or("no confirmed neutral: "..tostring(why))))
return found==true and"done"or"empty"
end,tick=function()return"fail","vision check is instantaneous"end},
move=Mod.Move(context),pull1=Mod.Pull(context),pull2=Mod.Pull(context),
wall=Mod.Wall(context,Mod.Move(context)),hammer=hammerOrAttack(),attack=Mod.Attack(context),
attack_walk=Mod.AttackWalk(context,Mod.Attack(context)),alacrity_attack=Mod.Alacrity(context,Mod.Move(context),Mod.Attack(context))}
end
local importPanel=tab:Create("Route Import")
local importData=importPanel:Input("Route Data (paste complete export)","")
local importStatus=importPanel:Input("Import Status","Paste full data, press Import twice")
local pendingData,pendingUntil
importPanel:Button("Import Routes (press twice)",function()
local text=importData:Get();local now=time()
if type(text)~="string"or text==""then importStatus:Set("Paste complete data first");return end
if pendingData==text and pendingUntil and now<=pendingUntil then
local imported=H.editor:importData(text);if imported then H.views={}end
importStatus:Set(H.editor.message);pendingData=nil;pendingUntil=nil
else pendingData=text;pendingUntil=now+5;importStatus:Set("Press again within 5 seconds; replaces all routes")end
end)
local function cancel(reason,stopHero)
if H.prep then H.prep:cancel();H.prep=nil end
if H.run and H.run.phase~="done"and H.run.phase~="failed"and H.run.phase~="cancelled"then H.run:cancel(reason)end
H.status=reason
if stopHero and H.hero then stop(H.hero)end
s.phase="IDLE";s.spot=nil;s.runStartedAt=nil
H.hero=nil;H.tracker:reset(nil)
safeCall(Log and Log.Write,"[Ice Wall Modular] "..reason)
end
function H.neutralCheck(trigger,radius)
radius=radius or 1500
if not trigger or type(trigger.x)~="number"or type(trigger.y)~="number"then return nil,"trigger position unavailable"end
local all=safeCall(NPCs and NPCs.GetAll)
if type(all)~="table"then return nil,"neutral scan unavailable"end
for _,unit in pairs(all)do
if safeCall(NPC and NPC.IsVisible,unit)==true and safeCall(Entity and Entity.IsDormant,unit)==false and Pull.neutral(unit)then
local pos=safeCall(Entity and Entity.GetAbsOrigin,unit)
if pos and type(pos.x)=="number"and type(pos.y)=="number"and distance(pos,trigger)<=radius then return true end
end
end
return false,"no confirmed visible neutral (or camp in fog)"
end
local function startGroup(i)
local group=H.editor.groups[i];local hero=context.hero()
if not group or group.enabled==false or not hero or safeCall(Entity and Entity.IsAlive,hero)~=true then H.status="Group disabled or Invoker unavailable";return end
local p=safeCall(Entity.GetAbsOrigin,hero)
if not group.trigger or not p or distance(p,group.trigger)>C.range then H.status="TOO FAR";return end
H.blockedGroup=nil;H.blockedUntil=nil;H.blockedLabel=nil
local runner,err=Mod.Runner.new(group,Mod.Model,handlers(),{timeout=25,timeouts={attack_walk=120}})
if not runner then H.status="Cannot start: "..tostring(err);return end
local prep=Mod.Preflight(context)
local result,why=prep.begin(hero,time())
if result=="fail"then
H.status="Farm blocked: "..tostring(why);H.editor.message=H.status
H.blockedGroup=i;H.blockedUntil=time()+3;H.blockedLabel="ICE WALL NOT READY"
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status);return
end
H.hero=hero;H.run=runner;H.runGroup=i;H.runVariant=group.activeVariant or 1;H.tracker:reset(hero);QuickCancel.capture()
s.phase="MODULAR";s.spot=H.views[i];s.runStartedAt=time()
if result=="pending"then
H.prep=prep;H.prepGroup=i;H.status="Preparing Ice Wall before route: Group "..i
else
H.prep=nil;H.status="Route started: Group "..i
end
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
end
function SpotIcons.status(point)
if point.enabled==false then return"DISABLED",false,0 end
if H.blockedGroup==point.group and time()<(H.blockedUntil or 0)then return H.blockedLabel or"FARM BLOCKED",false,0 end
local hero=context.hero();local p=hero and safeCall(Entity.GetAbsOrigin,hero)
if not p or distance(p,point.pos)>C.range then return"TOO FAR",false,0 end
return"READY",true,0
end
local function drawTriggers(hero)
SpotIcons.beginFrame(hero)
for i,g in ipairs(H.editor.groups)do
local tr={pos=g.trigger,enabled=g.enabled,group=i}
local view=H.views[i]or{};H.views[i]=view;view.pos=tr.pos;view.enabled=tr.enabled;view.group=tr.group
local sp,visible=safeCall(Render.WorldToScreen,Vector(tr.pos.x,tr.pos.y,tr.pos.z))
if sp and visible then SpotIcons.draw(view,sp,Color(0,210,255,255))end
end
SpotIcons.frame=nil
end
function script.OnDraw()
if not ui.enabled:Get()then return end
local hero=context.hero();if not hero or safeCall(Entity and Entity.IsAlive,hero)~=true then return end
drawTriggers(hero)
end
function script.OnKeyEvent(data)
if not data or not Enum or not Enum.EKeyEvent or not Enum.ButtonCode then return true end
if data.key~=Enum.ButtonCode.KEY_MOUSE1 then return true end
local events=Enum.EKeyEvent
if data.event==events.EKeyEvent_KEY_UP then
if H.swallow then H.swallow=false;return false end
return true
end
if data.event~=events.EKeyEvent_KEY_DOWN or not ui.enabled:Get()or api.captured()then return true end
local hero=context.hero();if not hero or safeCall(Entity and Entity.IsAlive,hero)~=true then return true end
for i=1,# H.editor.groups do
local view=H.views[i];local sp,vis
if view then sp,vis=safeCall(Render.WorldToScreen,Vector(view.pos.x,view.pos.y,view.pos.z))end
if sp and vis and SpotIcons.hover(view,sp)then
H.swallow=true
if activeRun()then cancel("Cancelled by icon click",true)else startGroup(i)end
return false
end
end
return true
end
function script.OnProjectile(data)H.tracker:record(data)end
function script.OnPrepareUnitOrders(data)
if activeRun()and data and data.npc==H.hero and data.identifier==""then cancel("Cancelled by manual order",false)end
return true
end
function script.OnUpdate()
if not ui.enabled:Get()then if activeRun()then cancel("Disabled",true)end;return end
if not activeRun()then return end
local key=QuickCancel.poll()
if key then cancel("Cancelled by input: "..key,true);return end
local hero=context.hero()
if hero~=H.hero or safeCall(Entity and Entity.IsAlive,hero)~=true then cancel("Hero unavailable",false);return end
if H.prep then
local result,why=H.prep.tick(time())
if result=="pending"then return end
local groupIndex=H.prepGroup
H.prep=nil;H.prepGroup=nil
if result=="done"then
local group=H.editor.groups[groupIndex];local pos=safeCall(Entity and Entity.GetAbsOrigin,hero)
if not group or group.enabled==false or not pos or distance(pos,group.trigger)>C.range then
why="start conditions changed while invoking: disabled, unavailable or too far"
H.blockedLabel="TOO FAR OR DISABLED"
else
H.status="Route started: Group "..groupIndex
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
return
end
end
H.blockedGroup=groupIndex;H.blockedUntil=time()+3;H.blockedLabel=H.blockedLabel or"ICE WALL NOT READY"
H.editor.message="Farm blocked: "..tostring(why)
cancel(H.editor.message,false)
return
end
local before=H.run.index
local phase,reason=H.run:tick(time())
if H.run.index~=before and phase~="done"then
local step=H.run.route.steps[H.run.index]
if step then
H.status=string.format("Module %d/%d: %s",H.run.index,# H.run.route.steps,step.kind)
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
end
end
if phase=="done"then
H.status="Route complete";s.phase="IDLE";s.spot=nil;s.runStartedAt=nil;H.hero=nil;H.tracker:reset(nil)
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
elseif phase=="failed"then
local failed=H.run.route.steps[H.run.index];local wall=H.run.handlers.wall
local preserveCast=not H.run.blockedBeforeBegin and failed and failed.kind=="wall"and wall and type(wall.noStopOnFailure)=="function"and wall.noStopOnFailure()
local walk=H.run.handlers.attack_walk
local preserveGround=failed and failed.kind=="attack_walk"and walk and type(walk.noStopOnFailure)=="function"and walk.noStopOnFailure()
H.status="Route stopped: "..tostring(reason);if not preserveCast and not preserveGround then stop(hero)end;s.phase="IDLE";s.spot=nil;s.runStartedAt=nil;H.hero=nil;H.tracker:reset(nil)
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
end
end
function script.OnGameEnd()cancel("Game ended",false);H.swallow=false end
function script.OnUpdateEx()
if Engine and type(Engine.IsInGame)=="function"and not Engine.IsInGame()then
if activeRun()then cancel("Left match",false)end
H.swallow=false
end
end
script.__nexusStatus=function()return"Invoker / "..tostring(H.status).." / "..# H.editor.groups.." groups"end
script.__nexusLogSnapshot=function()
local rows={"Ice Wall Modular | status="..tostring(H.status).." | editor="..tostring(H.editor.message).." | readOnly="..tostring(H.readOnly)}
for _,line in ipairs(H.alacrityLog)do rows[# rows+1]="Alacrity: "..line end
for i,group in ipairs(H.editor.groups)do
rows[# rows+1]=string.format("Group %d enabled=%s radius=%.1f trigger=%.1f,%.1f,%.1f modules=%d",i,tostring(group.enabled),group.radius,group.trigger.x,group.trigger.y,group.trigger.z,# group.steps)
for n,step in ipairs(group.steps)do
rows[# rows+1]=string.format("  %d id=%d %s xyz=%.2f,%.2f,%.2f yaw=%s",n,step.id,step.kind,step.pos.x,step.pos.y,step.pos.z,tostring(step.yaw))
end
end
return table.concat(rows,"\n")
end
script.__nexusBusy=function()return activeRun()==true end
script.__nexusStop=function()cancel("Stopped",true)end
script.__modularDraft=H
end
return script
end)
NX.add("courier","Courier Gem","Let your courier handle the recovery.","v1.0",function(Menu,Input)
local script={}
local eU={}
local state={
nextThink=0,
lastTargetIndex=-1,
lastPickupOrderTime=0,
lastReturnOrderTime=0,
awaitingGemAfterPickup=false,
pendingPickupTargetIndex=-1,
}
local function a8(aq,f8)
if not aq then
return nil
end
for i=1,# f8 do
local value=aq[f8[i]]
if value~=nil then
return value
end
end
return nil
end
local function cZ()
return a8(Enum and Enum.GameMode or nil,{
"DOTA_GAMEMODE_TURBO",
"GAMEMODE_TURBO",
"TURBO",
})
end
local function fw()
if not(GameRules and GameRules.GetGameMode)then
return false
end
local current=GameRules.GetGameMode()
local hT=cZ()
if hT~=nil then
return current==hT
end
if Enum and Enum.GameMode then
for name,value in pairs(Enum.GameMode)do
if value==current and type(name)=="string"and string.find(string.upper(name),"TURBO",1,true)then
return true
end
end
end
return false
end
local function cQ()
return a8(Enum and Enum.UnitOrder or nil,{
"DOTA_UNIT_ORDER_PICKUP_ITEM",
"PICKUP_ITEM",
})
end
local function eF()
return a8(Enum and Enum.PlayerOrderIssuer or nil,{
"DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY",
"PLAYER_ORDER_ISSUER_PASSED_UNIT_ONLY",
"DOTA_ORDER_ISSUER_HERO_ONLY",
"PLAYER_ORDER_ISSUER_HERO_ONLY",
})
end
local function d5(hero)
if Players and Players.GetLocal then
local player=Players.GetLocal()
if player then
return player
end
end
if Hero and Hero.GetPlayer and hero then
local ok,player=pcall(Hero.GetPlayer,hero)
if ok and player then
return player
end
end
return nil
end
local function d4(fO,fD)
local list=PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll()or nil
if not list then
return nil
end
local cW=nil
local cU=math.huge
for i=1,# list do
local al=list[i]
if al then
local item=PhysicalItem.GetItem(al)
if item and Ability.GetName(item)=="item_gem"then
local pos=Entity.GetAbsOrigin(al)
local dist=fO:Distance2D(pos)
if dist<=fD and dist<cU then
cU=dist
cW=al
end
end
end
end
return cW
end
local function ew(aD)
if NPC.GetItem then
local gX=NPC.GetItem(aD,"item_gem",true)
if gX then
return true
end
local hz=NPC.GetItem(aD,"item_gem",false)
if hz then
return true
end
end
if NPC.GetItemByIndex then
for i=0,20 do
local item=NPC.GetItemByIndex(aD,i)
if item and Ability.GetName(item)=="item_gem"then
return true
end
end
end
return false
end
local function b3(aN)
if aN==nil or aN<0 then
return false
end
local list=PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll()or nil
if not list then
return false
end
for i=1,# list do
local al=list[i]
if al and Entity.GetIndex(al)==aN then
return true
end
end
return false
end
local function dh(player,aW,target,pos,issuer,aD)
Player.PrepareUnitOrders(
player,
aW,
target,
pos,
nil,
issuer,
aD,
false,
false,
false,
false,
"auto_courier_pick_gem",
true
)
end
local function cM(aD,now,c2)
if now-state.lastReturnOrderTime<math.max(c2,0.6)then
return
end
if not(NPC and NPC.GetAbility and Ability and Ability.CastNoTarget)then
return
end
local aR=NPC.GetAbility(aD,"courier_return_stash_items")
if not aR then
return
end
Ability.CastNoTarget(aR,false,false,true,"auto_courier_return_stash")
state.lastReturnOrderTime=now
end
local function gT()
local c8=Menu and Menu.Create and Menu.Create("Scripts","Utility")or nil
if not c8 then
return
end
local tab=c8:Create("Courier Gem")
if not tab or not tab.Create then
return
end
local main=tab:Create("Main")
if not main or not main.Create then
return
end
local group=main:Create("Settings")
if not group then
return
end
local function eA(aq,name,ia,h9,default,iC)
if aq and aq.SliderInt then
return aq:SliderInt(name,ia,h9,default)
end
if aq and aq.Slider then
return aq:Slider(name,ia,h9,default,iC)
end
if aq and aq.SliderFloat then
return aq:SliderFloat(name,ia,h9,default)
end
return nil
end
eU.enabled=group.Switch and group:Switch("Enable",false)or nil
eU.anyMode=group.Switch and group:Switch("Work in any game mode",false)or nil
eU.maxDistance=eA(group,"Search distance",1000,20000,18000,"%d")
if not eU.enabled or not eU.anyMode or not eU.maxDistance then
return
end
local function ev()
local enabled=eU.enabled:Get()
if eU.anyMode.Disabled then
eU.anyMode:Disabled(not enabled)
end
if eU.maxDistance.Disabled then
eU.maxDistance:Disabled(not enabled)
end
end
if eU.enabled.SetCallback then
eU.enabled:SetCallback(ev,true)
end
end
function script.OnUpdate()
if not eU.enabled or not eU.anyMode or not eU.maxDistance then
return
end
local now=GameRules.GetGameTime()
if now<state.nextThink then
return
end
state.nextThink=now+0.10
if not eU.enabled:Get()then
state.lastTargetIndex=-1
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
return
end
if not Engine.IsInGame()then
state.lastTargetIndex=-1
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
return
end
if not eU.anyMode:Get()and not fw()then
state.lastTargetIndex=-1
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
return
end
local hero=Heroes.GetLocal()
if not hero or not Entity.IsAlive(hero)then
return
end
local aD=Couriers.GetLocal and Couriers.GetLocal()or nil
if not aD or not Entity.IsAlive(aD)then
return
end
local c2=0.8
if state.awaitingGemAfterPickup then
if ew(aD)then
cM(aD,now,c2)
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
return
end
if not b3(state.pendingPickupTargetIndex)then
if NPC and NPC.GetAbility and Ability and Ability.CastNoTarget then
local aR=NPC.GetAbility(aD,"courier_return_stash_items")
if aR then
Ability.CastNoTarget(aR,false,false,true,"auto_courier_return_canceled")
state.lastReturnOrderTime=now
end
end
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
end
return
end
local player=d5(hero)
if not player then
return
end
local aW=cQ()
local issuer=eF()
if aW==nil or issuer==nil then
return
end
local bA=d4(Entity.GetAbsOrigin(aD),eU.maxDistance:Get())
if not bA then
state.lastTargetIndex=-1
return
end
local aN=Entity.GetIndex(bA)
if state.lastTargetIndex==aN and(now-state.lastPickupOrderTime)<c2 then
return
end
dh(player,aW,bA,Entity.GetAbsOrigin(bA),issuer,aD)
state.lastTargetIndex=aN
state.lastPickupOrderTime=now
state.awaitingGemAfterPickup=true
state.pendingPickupTargetIndex=aN
end
function script.OnGameEnd()
state.nextThink=0
state.lastTargetIndex=-1
state.lastPickupOrderTime=0
state.lastReturnOrderTime=0
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
end
gT()
script.__nexusStatus=function()return NX.L("宝石目标索引：","Gem target index: ")..tostring(state.lastTargetIndex or-1).."  /  "..(state.awaitingGemAfterPickup and NX.L("等待拾取确认","Awaiting pickup")or NX.L("扫描就绪","Scanning ready"))end
return script
end)
NX.add("visage","Visage Familiar Recall","Release and recall your familiars.","v1.0",function(Menu,Input)
local script={}
local tab=Menu.Create("Heroes","Hero List","Visage","Familiar Recall")
local fG=tab:Create("Main")
local ui={}
ui.enabled=fG:Switch("Enable Familiar Recall",true)
ui.key=fG:Bind("Recall Familiars",Enum.ButtonCode.KEY_D)
ui.key:ToolTip("Default D. The original D key action is NOT blocked and may also trigger a game ability. Do not bind D to another Suite action.")
ui.retreat=fG:Switch("Move to Cover Before Recall",false)
ui.retreat:ToolTip("Try nearby tower or trees; cover is approximate, not guaranteed safe. If unavailable or timeout, recall from the current position.")
ui.wait=fG:Slider("Maximum Cover Wait (seconds)",0.5,3,1.8,"%.1f s")
ui.near=fG:Slider("Direct Collect Radius",500,6000,2500,"%d")
ui.near:ForceLocalization("Direct Follow Radius")
ui.near:ToolTip("Within this radius, issue a follow-hero order immediately. Farther familiars follow only after Recall is confirmed complete.")
local hG=tab:Create("TP Protection")
ui.tpProtect=hG:Switch("Protect Visage During TP",true)
ui.tpProtect:ToolTip("TP guard gathers owned familiars within 2000, seeks visible known interrupt threats within 1600, then recalls owned familiars within 2000 of the origin after confirmed TP success. Familiar Recall must be enabled.")
local H={hero=nil,units={},message="Ready"}
NX.familiarReservations=NX.familiarReservations or{}
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...);if ok then return a,b end
end
local function valid(p)return p and type(p.x)=="number"and type(p.y)=="number"and type(p.z)=="number"end
local function distance(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
local function ah(hC)
H.message=hC
call(Log and Log.Write,"[Visage Recall] "..hC)
end
local function V()
for ent in pairs(H.units)do if NX.familiarReservations[ent]==H then NX.familiarReservations[ent]=nil end end
H.units={};H.hero=nil
end
local function aV()
for _,p in ipairs(NX.modules)do if p.id=="units"and p.module then return p.module.__unitController end end
end
local function eE(unit)
local name="visage_summon_familiars_recall"
local ab=call(NPC and NPC.GetAbility,unit,name)
if ab and call(Ability and Ability.GetName,ab)==name then return ab end
for i=0,15 do
ab=call(NPC and NPC.GetAbilityByIndex,unit,i)
if ab and call(Ability and Ability.GetName,ab)==name then return ab end
end
end
local function aB(ent,hero,br,bl)
if not ent or call(Entity and Entity.IsAlive,ent)~=true or call(Entity and Entity.IsDormant,ent)==true then return false end
local name=call(NPC and NPC.GetUnitName,ent)
if type(name)~="string"or not name:match("^npc_dota_visage_familiar%d*$")then return false end
local ok,result=pcall(br.F.owned,ent,hero,bl)
return ok and result==true
end
local function dL(hero,br,bl)
local list=call(NPCs and NPCs.GetAll)
if type(list)~="table"then return nil end
local out={};for _,ent in pairs(list)do if aB(ent,hero,br,bl)then out[# out+1]=ent end end
return out
end
local function ic(ent,hero)
local pos=call(Entity and Entity.GetAbsOrigin,ent);local team=call(Entity and Entity.GetTeamNum,hero)
if not valid(pos)or not team then return nil end
local ho=call(Towers and Towers.GetAll)
local best,a_
if type(ho)=="table"then
for _,a3 in pairs(ho)do
local p=call(Entity and Entity.GetAbsOrigin,a3)
if valid(p)and call(Entity and Entity.IsAlive,a3)==true and call(Entity and Entity.GetTeamNum,a3)==team then
local d=distance(p,pos)
if d>1 and d<1300 and(not a_ or d<a_)then best=p;a_=d end
end
end
end
if best then
return Vector(best.x-(best.x-pos.x)/a_*220,best.y-(best.y-pos.y)/a_*220,best.z)
end
local gh=call(Trees and Trees.InRadius,pos,1000)
if type(gh)~="table"or# gh<3 then return nil end
local bz=call(Heroes and Heroes.InRadius,pos,1500,team,Enum and Enum.TeamType and Enum.TeamType.TEAM_ENEMY)
local av
for i=1,math.min(# gh,30)do
local tp=call(Entity and Entity.GetAbsOrigin,gh[i])
if valid(tp)then
local d=distance(tp,pos)
if d>=120 and d<=750 then
local g4=call(Trees and Trees.InRadius,tp,280)
if type(g4)=="table"and# g4>=3 then
local sx,sy,count=tp.x,tp.y,1
for j=1,math.min(# g4,6)do local p=call(Entity and Entity.GetAbsOrigin,g4[j]);if valid(p)then sx=sx+p.x;sy=sy+p.y;count=count+1 end end
local bm=Vector(sx/count,sy/count,tp.z);local dg=1600
if type(bz)=="table"then for _,Q in pairs(bz)do local p=call(Entity and Entity.GetAbsOrigin,Q);if valid(p)then dg=math.min(dg,distance(bm,p))end end end
local hq=call(GridNav and GridNav.IsTraversable,bm)
local aP=# g4*60+dg*0.4-d*0.25+(hq==false and 250 or 0)
if not av or aP>av then best,av=bm,aP end
end
end
end
end
return best
end
local a9=false
local function order(ent,kind,pos,ability,target,da)
local player=call(Players and Players.GetLocal)
local code=Enum and Enum.UnitOrder and Enum.UnitOrder[kind]
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
local p=pos or call(Entity and Entity.GetAbsOrigin,ent)
if not player or not code or not issuer or not valid(p)or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
a9=true
local ok,r=pcall(Player.PrepareUnitOrders,player,code,target,p,ability,issuer,ent,false,false,not da,false,da and"visage_tp_guard_v226"or"visage_suite_v223",false)
a9=false
return ok and r~=false
end
local eg="modifier_visage_summon_familiar_recall"
local bg="modifier_visage_summon_familiars_recall"
local function aL(unit)
local hi=call(NPC and NPC.HasModifier,unit,eg)
local group=call(NPC and NPC.HasModifier,unit,bg)
local eN=H.hero and call(NPC and NPC.HasModifier,H.hero,bg)
if hi==true or group==true or eN==true then return true end
if hi==false and group==false and eN==false then return false end
return nil
end
local function bS(unit)
local one=call(NPC and NPC.HasModifier,unit,"modifier_visage_summon_familiars_stone_form")
local iP=call(NPC and NPC.HasModifier,unit,"modifier_visage_summon_familiars_stone_form_precast_root")
return one==false and iP==false
end
local function a1(row)
local p=call(Entity and Entity.GetAbsOrigin,row.unit)
if valid(p)then row.origin={x=p.x,y=p.y,z=p.z}end
end
local function cJ(row,reason,fd)
row.phase="done";row.result=reason;row.success=fd==true
end
local function gN(row,br,bl)
local hero=H.hero;local unit=row.unit
if not hero or call(Entity and Entity.IsAlive,hero)~=true or not br or type(bl)~="number"or not aB(unit,hero,br,bl)then
cJ(row,"Follow unavailable or ownership lost");return
end
if aL(unit)~=false then cJ(row,"Follow skipped: Recall active or unknown");return end
local hp=call(Entity and Entity.GetAbsOrigin,hero)
if not valid(hp)or not order(unit,"DOTA_UNIT_ORDER_MOVE_TO_TARGET",hp,nil,hero)then cJ(row,"Follow order failed");return end
cJ(row,"Follow order sent",true)
end
local function hS(ik,cE,fr)
if H.hero then ah("Recall already in progress");return false end
local hero=call(Heroes and Heroes.GetLocal)
if not hero or call(Entity and Entity.IsAlive,hero)~=true or call(NPC and NPC.GetUnitName,hero)~="npc_dota_hero_visage"then return end
local br=aV();local player=call(Players and Players.GetLocal)
local bl=player and call(Player and Player.GetPlayerID,player)
if not br or not br.F or not br.S or not player or type(bl)~="number"then ah("Cannot verify unit ownership / controller unavailable");return end
local found=dL(hero,br,bl)
if not found then ah("Familiar scan unavailable");return false end
local fJ={}
for _,unit in ipairs(found)do
local aM=NX.familiarReservations[unit]
if(not ik or ik[unit])and(not aM or aM==cE)then fJ[# fJ+1]=unit end
end
if# fJ==0 then ah("No eligible unreserved familiars found");return false end
local hp=call(Entity and Entity.GetAbsOrigin,hero)
if not valid(hp)then ah("Hero position unavailable");return end
local now=call(GameRules and GameRules.GetGameTime)
if type(now)~="number"then ah("Game clock unavailable");return end
H.hero=hero;H.ordered={}
for _,unit in ipairs(fJ)do
if br.S.units[unit]then br.F.release(unit,"Visage Recall")end
local row={unit=unit,phase="prepare"};H.units[unit]=row;H.ordered[# H.ordered+1]=row;NX.familiarReservations[unit]=H
end
local radius=tonumber(ui.near:Get())or 2500
for _,row in ipairs(H.ordered)do
local unit=row.unit;local pos=call(Entity and Entity.GetAbsOrigin,unit)
local T=aL(unit)
if not bS(unit)then cJ(row,"Stone Form active or unknown; Recall stopped")
elseif T==true then a1(row);row.phase="recalling";row.sentAt=now;row.observedAt=now
elseif T~=false then cJ(row,"Recall state unavailable")
elseif not fr and valid(pos)and distance(pos,hp)<=radius then row.near=true;row.phase="follow"
elseif not valid(pos)then cJ(row,"Familiar position unavailable")
else row.phase="move_or_cast"end
end
for _,row in ipairs(H.ordered)do if row.phase=="follow"then gN(row,br,bl)end end
for _,row in ipairs(H.ordered)do
if row.phase=="move_or_cast"then
local T=aL(row.unit)
if T==true then a1(row);row.phase="recalling";row.sentAt=now;row.observedAt=now
elseif T~=false then cJ(row,"Recall state unavailable")
else
local dest=ui.retreat:Get()==true and ic(row.unit,hero)or nil
local pos=call(Entity and Entity.GetAbsOrigin,row.unit)
if dest and valid(pos)and distance(pos,dest)>80 and order(row.unit,"DOTA_UNIT_ORDER_MOVE_TO_POSITION",dest,nil)then
row.phase="retreat";row.dest=dest;row.untilAt=now+(tonumber(ui.wait:Get())or 1.8)
else row.phase="cast"end
end
end
end
ah(string.format("Released %d familiars; processing",# fJ))
return true
end
local function f0(row,now)
local unit=row.unit;local br=aV();local player=call(Players and Players.GetLocal)
local bl=player and call(Player and Player.GetPlayerID,player)
if not br or type(bl)~="number"or not aB(unit,H.hero,br,bl)then cJ(row,"unavailable or ownership lost");return end
if not bS(unit)then cJ(row,"Stone Form active or unknown; Recall stopped");return end
if row.phase=="follow_after_recall"then
if now>=row.followAt and aL(unit)==false then gN(row,br,bl);return end
if now>row.followDeadline then cJ(row,"Follow skipped: Recall active or unknown")end
return
end
if row.phase=="retreat"then
local p=call(Entity and Entity.GetAbsOrigin,unit)
if not valid(p)or distance(p,row.dest)<=80 or now>=row.untilAt then row.phase="cast"else return end
end
if row.phase=="cast"then
local T=aL(unit)
if T==true then a1(row);row.phase="recalling";row.sentAt=now;row.observedAt=now;return end
if T~=false then cJ(row,"Recall state unavailable");return end
local ab=eE(unit)
local cd=ab and call(Ability and Ability.GetCooldown,ab);local level=ab and call(Ability and Ability.GetLevel,ab)
local mana=call(NPC and NPC.GetMana,unit)
a1(row)
if ab and type(cd)=="number"and cd==cd and cd<=0 and type(level)=="number"and level>=1 and type(mana)=="number"and call(Ability and Ability.IsCastable,ab,mana)==true then
if not order(unit,"DOTA_UNIT_ORDER_CAST_NO_TARGET",nil,ab)then call(Log and Log.Write,"[Visage Recall] cast order failed; observing original game action")end
else
call(Log and Log.Write,"[Visage Recall] bird ability unavailable; observing original game action")
end
row.phase="confirm";row.sentAt=now;return
end
if row.phase=="confirm"then
local T=aL(unit)
if T==true then row.phase="recalling";row.observedAt=now;return end
local p=call(Entity and Entity.GetAbsOrigin,unit);local hp=call(Entity and Entity.GetAbsOrigin,H.hero)
if T==false and now-row.sentAt>=4.25 and valid(p)and valid(hp)and valid(row.origin)
and distance(p,hp)<=500 and distance(p,row.origin)>=700 then row.phase="follow_after_recall";row.followAt=now+0.25;row.followDeadline=now+2;return end
if now-row.sentAt>7.5 then cJ(row,"Recall order/completion unconfirmed")end
return
end
if row.phase=="recalling"then
local T=aL(unit)
local p=call(Entity and Entity.GetAbsOrigin,unit);local hp=call(Entity and Entity.GetAbsOrigin,H.hero)
if now-row.sentAt>=3.8 and valid(p)and valid(hp)and distance(p,hp)<=500 and T==false then row.phase="follow_after_recall";row.followAt=now+0.25;row.followDeadline=now+2;return end
if now-row.sentAt>7 and T==false then cJ(row,"Recall completion unconfirmed");return end
if now-row.sentAt>15 then cJ(row,"Recall still active or state unknown");return end
end
end
local G={phase="idle",participants={},snapshot={}}
local eX={
"alchemist_unstable_concoction_throw","axe_berserkers_call","bane_nightmare","bane_fiends_grip",
"batrider_flaming_lasso","batrider_flamebreak","beastmaster_primal_roar","centaur_hoof_stomp",
"chaos_knight_chaos_bolt","crystal_maiden_frostbite","dark_willow_cursed_crown","dawnbreaker_fire_wreath",
"disruptor_kinetic_field","disruptor_glimpse","dragon_knight_dragon_tail",
"earth_spirit_boulder_smash","earth_spirit_rolling_boulder","earthshaker_fissure","earthshaker_echo_slam",
"elder_titan_echo_stomp","ember_spirit_searing_chains","enigma_black_hole","enigma_malefice",
"faceless_void_chronosphere","faceless_void_time_zone","grimstroke_soul_chain","grimstroke_spirit_walk",
"gyrocopter_homing_missile","hoodwink_bushwhack","jakiro_ice_path","kunkka_torrent","kunkka_ghostship",
"legion_commander_duel","leshrac_split_earth","lich_sinister_gaze","lina_light_strike_array",
"lion_impale","lion_voodoo","luna_lucent_beam","magnataur_reverse_polarity","magnataur_skewer",
"mars_spear","mirana_arrow","monkey_king_boundless_strike","morphling_adaptive_strike_agi",
"naga_siren_ensnare","naga_siren_song_of_the_siren","necrolyte_reapers_scythe","nyx_assassin_impale",
"ogre_magi_fireblast","ogre_magi_unrefined_fireblast","pangolier_gyroshell","phoenix_supernova",
"primal_beast_onslaught","primal_beast_pulverize","puck_dream_coil","pudge_dismember","pudge_meat_hook",
"rattletrap_battery_assault","rattletrap_hookshot","ringmaster_tame_the_beasts","rubick_telekinesis",
"sandking_burrowstrike","shadow_demon_disruption","shadow_shaman_shackles","shadow_shaman_voodoo",
"skeleton_king_hellfire_blast","slardar_slithereen_crush","snapfire_firesnap_cookie",
"spirit_breaker_charge_of_darkness","spirit_breaker_nether_strike","sven_storm_bolt","techies_suicide",
"terrorblade_terror_wave","tidehunter_ravage","tiny_avalanche","tiny_toss","treant_overgrowth",
"tusk_snowball","tusk_walrus_punch","vengefulspirit_magic_missile","vengefulspirit_nether_swap",
"void_spirit_aether_remnant","warlock_rain_of_chaos","windrunner_shackleshot","witch_doctor_paralyzing_cask",
"winter_wyvern_winters_curse","zuus_lightning_bolt","antimage_mana_void","broodmother_sticky_snare",
"obsidian_destroyer_astral_imprisonment","visage_summon_familiars_stone_form"
}
local gp={"item_sheepstick","item_abyssal_blade","item_cyclone","item_wind_waker","item_rod_of_atos","item_gungir","item_force_staff","item_hurricane_pike"}
local ce={};for _,name in ipairs(eX)do ce[name]=true end
local dz={};for _,name in ipairs(gp)do dz[name]=true end
local dj="visage_summon_familiars_stone_form"
local gz={"modifier_visage_summon_familiars_stone_form","modifier_visage_summon_familiars_stone_form_precast_root"}
local function aJ(s)call(Log and Log.Write,"[Visage TP Guard] "..s)end
local function a7(unit,kind,pos,ability,target)
return order(unit,kind,pos,ability,target,true)
end
local az
local function ge(unit,row)
if not row or not row.moving then return end
row.moving=false
if NX.familiarReservations[unit]~=G or not G.hero then return end
local br=aV();local player=call(Players and Players.GetLocal);local bl=player and call(Player and Player.GetPlayerID,player)
if br and type(bl)=="number"and aB(unit,G.hero,br,bl)and az(unit)then
a7(unit,"DOTA_UNIT_ORDER_STOP",nil,nil,nil)
end
end
local function b7()
local active=G.active;G.active=nil
if active then ge(active.unit,G.participants[active.unit])end
end
local function bn()
G.active=nil
for unit,row in pairs(G.participants)do ge(unit,row)end
end
local function ai(reason)
bn()
for unit in pairs(G.participants)do if NX.familiarReservations[unit]==G then NX.familiarReservations[unit]=nil end end
G.phase="idle";G.participants={};G.hero=nil;G.prev=nil;G.jumpAt=nil;G.endingAt=nil;G.expectedEnd=nil;G.cancelled=false;G.snapshot={};G.snapshotAt=nil;G.origin=nil;G.active=nil;G.override={}
if reason then aJ(reason)end
end
local function eI(hero)
local hu=call(NPC and NPC.HasModifier,hero,"modifier_teleporting")
if hu==true then return true end
local checked=false
for _,slot in ipairs({15,0,1,2,3,4,5})do
local item=call(NPC and NPC.GetItemByIndex,hero,slot)
local name=item and call(Ability and Ability.GetName,item)
if type(name)=="string"and(name=="item_tpscroll"or name=="item_travel_boots"or name=="item_travel_boots_2")then
local channel=call(Ability and Ability.IsChannelling,item)
if channel==true then return true end
if channel==false then checked=true end
end
end
if hu==false or checked then return false end
return nil
end
local function aY(hero,now)
local hu=call(NPC and NPC.GetModifier,hero,"modifier_teleporting")
local h7=hu and call(Modifier and Modifier.GetDieTime,hu)
if type(h7)=="number"and h7==h7 and h7>now and h7<now+15 then return h7 end
end
local function state(e,key)
local id=Enum and Enum.ModifierState and Enum.ModifierState[key]
return id~=nil and call(NPC and NPC.HasState,e,id)==true
end
local function eQ(unit)
for _,name in ipairs(gz)do if call(NPC and NPC.HasModifier,unit,name)~=false then return false end end
return true
end
az=function(unit)
if not eQ(unit)then return false end
if call(NPC and NPC.HasModifier,unit,"modifier_visage_summon_familiar_recall")~=false then return false end
if call(NPC and NPC.HasModifier,unit,"modifier_visage_summon_familiars_recall")~=false then return false end
if G.hero and call(NPC and NPC.HasModifier,G.hero,"modifier_visage_summon_familiars_recall")~=false then return false end
return true
end
local function fc(unit)
local ab=call(NPC and NPC.GetAbility,unit,dj)
if ab and call(Ability and Ability.GetName,ab)==dj then return ab end
for i=0,15 do ab=call(NPC and NPC.GetAbilityByIndex,unit,i);if ab and call(Ability and Ability.GetName,ab)==dj then return ab end end
end
local function dA(Q,ab,e1)
if not ab then return false end
local name=call(Ability and Ability.GetName,ab)
if not(e1 and dz[name]or not e1 and ce[name])then return false end
if not e1 and state(Q,"MODIFIER_STATE_SILENCED")then return false end
if call(Ability and Ability.IsHidden,ab)==true then return false end
if not e1 then
local level=call(Ability and Ability.GetLevel,ab)
if type(level)~="number"or level<1 then return false end
end
if call(Ability and Ability.IsInAbilityPhase,ab)==true or call(Ability and Ability.IsChannelling,ab)==true then return true end
local cd=call(Ability and Ability.GetCooldown,ab)
if type(cd)~="number"or cd~=cd or cd>0 then return false end
local mana=call(NPC and NPC.GetMana,Q)
if type(mana)~="number"or mana~=mana then return false end
return call(Ability and Ability.IsCastable,ab,mana)==true
end
local function gW(Q,hero,heroPos,range)
if not Q or Q==hero or call(Entity and Entity.IsAlive,Q)~=true or call(Entity and Entity.IsDormant,Q)~=false then return false end
if call(NPC and NPC.IsVisible,Q)~=true or call(NPC and NPC.IsIllusion,Q)==true then return false end
local team=call(Entity and Entity.GetTeamNum,Q);local cm=call(Entity and Entity.GetTeamNum,hero)
if type(team)~="number"or type(cm)~="number"or team==cm then return false end
local pos=call(Entity and Entity.GetAbsOrigin,Q);if not valid(pos)or distance(pos,heroPos)>range then return false end
if call(NPC and NPC.IsStunned,Q)==true or state(Q,"MODIFIER_STATE_STUNNED")or state(Q,"MODIFIER_STATE_HEXED")
or state(Q,"MODIFIER_STATE_NIGHTMARED")or state(Q,"MODIFIER_STATE_INVULNERABLE")or state(Q,"MODIFIER_STATE_OUT_OF_GAME")
or state(Q,"MODIFIER_STATE_DEBUFF_IMMUNE")or state(Q,"MODIFIER_STATE_MAGIC_IMMUNE")then return false end
for i=0,23 do if dA(Q,call(NPC and NPC.GetAbilityByIndex,Q,i),false)then return true,pos end end
for i=0,5 do if dA(Q,call(NPC and NPC.GetItemByIndex,Q,i),true)then return true,pos end end
return false
end
local fk,eJ=2000,1600
local function fs(hero,now)
local br=aV();local player=call(Players and Players.GetLocal);local bl=player and call(Player and Player.GetPlayerID,player)
if not br or not br.S or not br.F or type(bl)~="number"or not valid(G.origin)then return end
local hM=dL(hero,br,bl);if not hM then return end
local ir={}
for _,R in ipairs(hM)do
local bp=call(Entity and Entity.GetAbsOrigin,R)
if valid(bp)and distance(bp,G.origin)<=fk then
ir[R]=true
local res=NX.familiarReservations[R]
if not G.override[R]and(not res or res==G)and not G.participants[R]then
if br.S.units[R]then br.F.release(R,"Visage TP protection")end
NX.familiarReservations[R]=G
G.participants[R]={unit=R}
aJ("familiar joined 2000-radius guard group: "..tostring(call(Entity and Entity.GetIndex,R)))
end
end
end
G.snapshot=ir;G.snapshotAt=now
end
local function cP(R)
if not az(R)then return nil end
local ab=fc(R);local mana=call(NPC and NPC.GetMana,R)
local cd=ab and call(Ability and Ability.GetCooldown,ab);local level=ab and call(Ability and Ability.GetLevel,ab)
if ab and type(cd)=="number"and cd==cd and cd<=0 and type(level)=="number"and level>=1
and type(mana)=="number"and call(Ability and Ability.IsCastable,ab,mana)==true then return ab end
end
local function gy(ab)
local cT=call(Ability and Ability.GetBehavior,ab)
if type(cT)=="number"and cT>=0 then
local point=math.floor(cT/16)%2==1;local g5=math.floor(cT/4)%2==1
if point and not g5 then return"position"end
end
local iL=call(Ability and Ability.GetAltCastState,ab)
if iL==true then return"position"end
return"no_target"
end
local function d8(R,ab,kind)
if kind=="position"then
local p=call(Entity and Entity.GetAbsOrigin,R)
if not valid(p)then return false end
return a7(R,"DOTA_UNIT_ORDER_CAST_POSITION",Vector(p.x,p.y,p.z),ab,nil)
end
return a7(R,"DOTA_UNIT_ORDER_CAST_NO_TARGET",nil,ab,nil)
end
local function dU(R,Q,ab,now)
local row=G.participants[R];if not row then return end
G.active=nil;row.moving=false;row.stoneAt=now;row.retryAfter=now+1.2
local kind=gy(ab);local ok=d8(R,ab,kind)
row.pending={enemy=Q,ability=ab,kind=kind,at=now,second=false}
G.nextStoneAt=now+1.0
aJ("Stone Form order "..kind.." "..(ok and"sent; awaiting confirmation"or"failed; awaiting confirmation").." bird="..tostring(call(Entity and Entity.GetIndex,R)))
end
local function eD(hero,heroPos,now,bo)
for R,row in pairs(G.participants)do
local N=row.pending
if N then
local cd=call(Ability and Ability.GetCooldown,N.ability)
local is=call(NPC and NPC.HasModifier,R,"modifier_visage_summon_familiars_stone_form")
local phase=call(Ability and Ability.IsInAbilityPhase,N.ability)
if is==true or phase==true or(type(cd)=="number"and cd>0)then
row.pending=nil;aJ("Stone Form use observed bird="..tostring(call(Entity and Entity.GetIndex,R)))
elseif now-N.at>=0.4 and not N.second then
local af,ep=bo(N.enemy)
local bp=call(Entity and Entity.GetAbsOrigin,R)
if type(cd)=="number"and cd==0 and az(R)and af and valid(bp)and distance(bp,ep)<=350 and cP(R)then
local other=N.kind=="position"and"no_target"or"position"
local ok=d8(R,N.ability,other)
N.second=true;N.at=now;row.stoneAt=now
aJ("Stone Form alternate "..other.." "..(ok and"sent"or"failed").."; awaiting confirmation")
else row.pending=nil;aJ("Stone Form unconfirmed; alternate not safe")end
elseif N.second and now-N.at>=0.6 then
row.pending=nil;aJ("Stone Form unconfirmed after alternate")
end
end
end
end
local function ey(hero,now)
if H.hero or G.cancelled then bn();return end
local br=aV();local player=call(Players and Players.GetLocal);local bl=player and call(Player and Player.GetPlayerID,player)
local heroPos=call(Entity and Entity.GetAbsOrigin,hero);local bz=call(Heroes and Heroes.GetAll)
if not br or not br.S or not br.F or type(bl)~="number"or not valid(heroPos)or type(bz)~="table"then bn();return end
local dw={}
local function bo(Q)
if not Q then return false end
local bq=dw[Q]
if bq~=nil then if bq==false then return false end;return true,bq end
local iJ,pos=gW(Q,hero,heroPos,eJ)
dw[Q]=iJ and pos or false
return iJ,pos
end
eD(hero,heroPos,now,bo)
local active=G.active
if active then
local R=active.unit;local row=G.participants[R];local bp=call(Entity and Entity.GetAbsOrigin,R)
local af,ep=bo(active.enemy)
if valid(bp)then
local cx
for _,bm in pairs(bz)do
local t,p=bo(bm)
if t and distance(bp,p)<=350 then
local d=distance(heroPos,p)
if not cx or d<cx then cx=d;active.enemy=bm;af=true;ep=p end
end
end
end
local ab=aB(R,hero,br,bl)and cP(R)
if not row or not af or not valid(bp)or not ab or NX.familiarReservations[R]~=G then
aJ("approach stopped bird="..tostring(call(Entity and Entity.GetIndex,R))
.." threat="..tostring(af==true).." position="..tostring(valid(bp)==true)
.." stoneReady="..tostring(ab~=nil).." reserved="..tostring(NX.familiarReservations[R]==G))
b7();G.nextStoneAt=now+0.15
elseif distance(bp,ep)<=350 then dU(R,active.enemy,ab,now)
elseif now>=(active.nextMoveAt or 0)then
local ok=a7(R,"DOTA_UNIT_ORDER_MOVE_TO_POSITION",Vector(ep.x,ep.y,ep.z),nil,nil)
row.moving=ok;active.nextMoveAt=now+0.3
if not ok then b7();G.nextStoneAt=now+0.15 end
end
end
local dc=false
for _,row in pairs(G.participants)do if row.pending then dc=true;break end end
if not G.active and not dc and now>=(G.nextStoneAt or 0)then
local best,cv,gD,av
local eK={}
for _,Q in pairs(bz)do
local af,ep=bo(Q)
if af then
for R,row in pairs(G.participants)do
if NX.familiarReservations[R]==G and not G.override[R]and not row.pending and now>=(row.retryAfter or 0)then
local bk=eK[R]
if bk==nil then
local bp=call(Entity and Entity.GetAbsOrigin,R)
local ab=aB(R,hero,br,bl)and valid(bp)and cP(R)
bk=ab and{pos=bp,ability=ab}or false;eK[R]=bk
end
if bk then
local bd=distance(bk.pos,ep);local aP=(bd<=350 and-3000 or 0)+distance(heroPos,ep)+bd*0.7
if not av or aP<av then best,cv,gD,av=R,Q,bk.ability,aP end
end
end
end
end
end
if best then
local bp=call(Entity and Entity.GetAbsOrigin,best);local ep=call(Entity and Entity.GetAbsOrigin,cv);local row=G.participants[best]
if distance(bp,ep)<=350 then dU(best,cv,gD,now)
else
G.active={unit=best,enemy=cv,nextMoveAt=now+0.3}
aJ("approaching interrupt threat with bird="..tostring(call(Entity and Entity.GetIndex,best)))
local ok=a7(best,"DOTA_UNIT_ORDER_MOVE_TO_POSITION",Vector(ep.x,ep.y,ep.z),nil,nil)
row.moving=ok
if not ok then b7();row.retryAfter=now+0.5;G.nextStoneAt=now+0.15 end
end
end
end
for R,row in pairs(G.participants)do
local gV=G.active and G.active.unit==R
local bp=call(Entity and Entity.GetAbsOrigin,R)
if not gV and not row.pending and not row.stoneAt and not G.override[R]and NX.familiarReservations[R]==G
and valid(bp)and distance(bp,heroPos)>350 and az(R)and aB(R,hero,br,bl)
and now>=(row.nextGatherAt or 0)then
local ok=a7(R,"DOTA_UNIT_ORDER_MOVE_TO_POSITION",Vector(heroPos.x,heroPos.y,heroPos.z),nil,nil)
row.moving=ok;row.nextGatherAt=now+0.6
end
end
end
local function e7(hero,now)
bn()
local br=aV();local player=call(Players and Players.GetLocal);local bl=player and call(Player and Player.GetPlayerID,player)
local g9=G.snapshotAt and now-G.snapshotAt<=1.0
for unit in pairs(G.participants)do
if not g9 or not G.snapshot[unit]then
if NX.familiarReservations[unit]==G then NX.familiarReservations[unit]=nil end
G.participants[unit]=nil
end
end
if br and br.S and br.F and type(bl)=="number"and g9 then
for R in pairs(G.snapshot)do
local aM=NX.familiarReservations[R]
if(not aM or aM==G or aM==H)and aB(R,hero,br,bl)then
if not G.participants[R]then G.participants[R]={unit=R}end
if aM==H then G.participants[R].waitingManual=true
else
if br.S.units[R]then br.F.release(R,"Visage TP completed")end
NX.familiarReservations[R]=G
end
end
end
end
for unit,row in pairs(G.participants)do
if NX.familiarReservations[unit]==G or row.waitingManual then row.deadline=now+18 else G.participants[unit]=nil end
end
end
local function fX(hero,now)
local p=call(Entity and Entity.GetAbsOrigin,hero)
if not valid(p)then return end
if G.prev and distance(p,G.prev)>=600 then G.jumpAt=now end
G.prev={x=p.x,y=p.y,z=p.z}
end
local function gl(now)
if call(Engine and Engine.IsInGame)~=true or ui.tpProtect:Get()~=true then
if G.phase~="idle"then ai("stopped")end;return
end
local hero=call(Heroes and Heroes.GetLocal)
if not hero or call(Entity and Entity.IsAlive,hero)~=true or call(NPC and NPC.GetUnitName,hero)~="npc_dota_hero_visage"then
if G.phase~="idle"then ai("hero unavailable")end;return
end
if G.hero and G.hero~=hero then ai("hero changed")end
if G.phase=="post"then
local br=aV();local player=call(Players and Players.GetLocal);local bl=player and call(Player and Player.GetPlayerID,player)
local ready={}
for unit,row in pairs(G.participants)do
if now>row.deadline or not br or type(bl)~="number"or not aB(unit,hero,br,bl)then
if NX.familiarReservations[unit]==G then NX.familiarReservations[unit]=nil end;G.participants[unit]=nil
elseif row.waitingManual then
if not NX.familiarReservations[unit]then
if br.S.units[unit]then br.F.release(unit,"Visage TP completed")end
NX.familiarReservations[unit]=G;row.waitingManual=nil
end
elseif NX.familiarReservations[unit]==G and(not row.stoneAt or now-row.stoneAt>=6.8)and eQ(unit)then ready[unit]=true end
end
if next(ready)and not H.hero and ui.enabled:Get()==true then
local hI=hS(ready,G,true)
if hI then for unit in pairs(ready)do if NX.familiarReservations[unit]~=G then G.participants[unit]=nil end end end
end
if next(G.participants)==nil then ai("post-TP participants processed")end
return
end
local tp=eI(hero)
if G.phase=="idle"then
if tp~=true then return end
local p=call(Entity and Entity.GetAbsOrigin,hero);if not valid(p)then return end
G.phase="channel";G.hero=hero;G.startedAt=now;G.prev={x=p.x,y=p.y,z=p.z};G.origin={x=p.x,y=p.y,z=p.z};G.expectedEnd=aY(hero,now)
G.nextStoneAt=now;G.cancelled=false;G.participants={};G.snapshot={};G.override={};aJ("TP channel observed")
end
fX(hero,now)
if G.phase=="channel"then
if tp==true then
if not G.expectedEnd then G.expectedEnd=aY(hero,now)end
if G.jumpAt then bn();return end
if not G.cancelled then fs(hero,now)end
ey(hero,now);return
end
bn()
if tp==nil then
G.unknownAt=G.unknownAt or now
if now-G.unknownAt>0.5 then ai("TP state unavailable; no automatic Recall")end
return
end
G.phase="ending";G.endingAt=now;G.unknownAt=nil
end
if G.phase=="ending"then
if tp==true then G.phase="channel";G.endingAt=nil;return end
if tp==nil then if now-G.endingAt>0.9 then ai("TP end uncertain; no automatic Recall")end;return end
local iE=G.jumpAt and now-G.jumpAt<=0.6
local fQ=G.expectedEnd and now-G.startedAt>=1.0 and now>=G.expectedEnd-0.15 and now<=G.expectedEnd+0.9
local ea=iE and G.expectedEnd and G.jumpAt>=G.expectedEnd-0.15 and G.jumpAt<=G.expectedEnd+0.9
if fQ and ea and not G.cancelled then
e7(hero,now)
if next(G.participants)==nil then ai("TP success: no eligible nearby birds");return end
G.phase="post";aJ("TP success inferred; recalling nearby birds after Stone Form ends");return
end
if now-G.endingAt>0.9 then ai("TP cancelled, interrupted, or success unconfirmed; no automatic Recall")end
end
end
function script.OnPrepareUnitOrders(data)
if not data or G.phase~="channel"or not G.hero or a9 then return true end
if data.identifier=="visage_tp_guard_v226"then return true end
if data.queue==true then return true end
local player=call(Players and Players.GetLocal)
if data.player and player and data.player~=player then return true end
local issuer=Enum and Enum.PlayerOrderIssuer;local ft=issuer and data.orderIssuer==issuer.DOTA_ORDER_ISSUER_HERO_ONLY
if data.npc and G.participants[data.npc]and not ft then
local R=data.npc
if G.active and G.active.unit==R then G.active=nil end
G.override[R]=true;G.participants[R]=nil
if NX.familiarReservations[R]==G then NX.familiarReservations[R]=nil end
return true
end
if data.npc~=G.hero and not ft then return true end
local U=Enum and Enum.UnitOrder
if not U then return true end
local cancel={U.DOTA_UNIT_ORDER_MOVE_TO_POSITION,U.DOTA_UNIT_ORDER_MOVE_TO_TARGET,U.DOTA_UNIT_ORDER_ATTACK_MOVE,U.DOTA_UNIT_ORDER_ATTACK_TARGET,
U.DOTA_UNIT_ORDER_STOP,U.DOTA_UNIT_ORDER_HOLD_POSITION,U.DOTA_UNIT_ORDER_CAST_POSITION,U.DOTA_UNIT_ORDER_CAST_TARGET,U.DOTA_UNIT_ORDER_CAST_NO_TARGET}
for _,kind in pairs(cancel)do if data.order==kind then G.cancelled=true;break end end
return true
end
script.__visageTPGuard=G
function script.OnUpdate()
if call(Engine and Engine.IsInGame)~=true then
if H.hero then V();H.ordered=nil;ah("Stopped")end
if G.phase~="idle"then ai("left match")end
return
end
local gf=call(GameRules and GameRules.GetGameTime)
if type(gf)=="number"then gl(gf)elseif G.phase~="idle"then ai("game clock unavailable")end
if ui.enabled:Get()~=true then
if H.hero then V();H.ordered=nil;ah("Stopped")end
return
end
if call(Input and Input.IsInputCaptured)~=true and call(ui.key.IsPressed,ui.key)==true then hS()end
if not H.hero then return end
if call(Heroes and Heroes.GetLocal)~=H.hero or call(Entity and Entity.IsAlive,H.hero)~=true then V();H.ordered=nil;ah("Hero unavailable");return end
local now=call(GameRules and GameRules.GetGameTime);if type(now)~="number"then V();H.ordered=nil;ah("Game clock unavailable");return end
local active,bW,gL=0,0,0
for _,row in ipairs(H.ordered)do
if row.phase~="done"then f0(row,now)end
bW=bW+1
if row.phase~="done"then active=active+1 elseif not row.success then gL=gL+1 end
end
if active==0 then
local hC=gL>0 and string.format("Follow orders: %d/%d; %d failed or unconfirmed",bW-gL,bW,gL)
or string.format("Follow orders sent: %d",bW)
for _,row in ipairs(H.ordered)do call(Log and Log.Write,"[Visage Recall] familiar="..tostring(call(Entity and Entity.GetIndex,row.unit)).." "..tostring(row.result))end
V();H.ordered=nil;ah(hC)
end
end
function script.OnGameEnd()V();H.ordered=nil;ai("game end");ah("Ready")end
function script.OnUpdateEx()
if call(Engine and Engine.IsInGame)~=true then
if H.hero then V();H.ordered=nil;ah("Ready")end
if G.phase~="idle"then ai("left match")end
end
end
script.__nexusStatus=function()return H.message end
script.__visageRecall=H
return script
end)
NX.add("units","Unit Controller","Confirmed tower and barracks locks finish siege.","v2.1.0",function(Menu,Input)
local script={}
local tab=Menu.Create("Scripts","Scripts","Unit Controller","Main Settings")
local main=tab:Create("Main")
local ui={}
ui.enable=main:Switch("Enable",true)
ui.push=main:Bind("Assign Push to Selected Units",Enum.ButtonCode.KEY_NONE)
ui.push:ToolTip("Assign only eligible owned units currently selected. Choose the nearest lane for each selected unit. Does not summon anything. Assigned units are deselected; other selected units are preserved.")
ui.scout=main:Bind("Assign Scout to Selected Units",Enum.ButtonCode.KEY_NONE)
ui.scout:ToolTip("Assign only eligible owned units currently selected. Scout off-lane around the hero, without attacking. Assigned units are deselected; other selected units are preserved.")
ui.status=main:Switch("Show Unit Status",true)
ui.debug=main:Switch("Debug",false)
local cL=Menu.Create("Heroes","Hero List","Invoker"):Create("Alacrity")
local eS=cL:Create("Main")
ui.alacrity=eS:Switch("Auto Alacrity on Push Spirits",true)
ui.alacrity:ToolTip("Auto-invokes Wex Wex Exort and casts Alacrity on ALL your push-assigned units (Forge Spirits, illusions, clones and other summons) that are alive, lack the Alacrity buff and are within Alacrity cast range of your Invoker. Fires only when no enemy hero is nearby. Linkage only: no panel, no ally/summon targeting beyond your managed push units.")
ui.collect=main:Bind("Collect Nearby & Clear State",(Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_E)or Enum.ButtonCode.KEY_NONE)
ui.collect:ToolTip("When managed Push/Scout units exist and at least one is within Collect Radius of the hero, pressing this selects ALL owned controllable units within Collect Radius (all clones/summons, not only Forge Spirits) and clears ALL Push/Scout states. Manual orders no longer release control; use this key to take over.")
ui.collectRadius=main:Slider("Collect Radius",500,3000,2000,"%d")
ui.collectRadius:ToolTip("Distance from hero for Collect. Default 2000.")
local F={}
local S={released=false,units={},paths={},towers={},buildings={},nextScan=0,nextThink=0,logs={},
creepIntent={},healthHistory={},message="Ready: select units, assign Push or Scout",sending=false,alacrity=nil,lastCollectAt=-10}
local C={externalPause=4,heroAttackRetreat=2,scoutRadius=2500,scoutLaneMargin=400,scan=0.20,think=0.10,waveNear=1300,heroDanger=900,
orderMin=0.35,moveRefresh=1.5,attackRefresh=2,tag="unit_controller_v210"}
function F.call(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...);if ok then return a,b end
end
function F.now()return GameRules.GetGameTime()end
function F.log(tag,text)
local row=string.format("[Unit Controller] %.2f %s %s",F.now(),tag,tostring(text or""))
S.logs[# S.logs+1]=row;if# S.logs>160 then table.remove(S.logs,1)end
if ui.debug:Get()and Log and Log.Write then pcall(Log.Write,row)end
end
local g1=tab:Create("Logs")
g1:Button("Export Debug Log",function()F.exportLog()end)
ui.logPage=g1:Input("Log Page / Copy Instructions","Click Export Debug Log")
ui.logText=g1:Input("Exported Log","")
g1:Button("Previous Log Page",function()F.showLogPage(-1)end)
g1:Button("Next Log Page",function()F.showLogPage(1)end)
function F.showLogPage(gG)
if not S.logPages then S.message="Click Export Debug Log first";return end
S.logPage=math.max(1,math.min(# S.logPages,(S.logPage or 1)+(gG or 0)))
local text=string.format("UNIT_LOG v2.1.0 PAGE %03d/%03d | ",S.logPage,# S.logPages)..S.logPages[S.logPage]
ui.logText:Set(text)
local ok=ui.logText:Get()==text
ui.logPage:Set(string.format("Page %d/%d | Ctrl+A, Ctrl+C%s",S.logPage,# S.logPages,ok and""or" | WARNING: field truncated"))
S.message=ok and"Log is ready in Exported Log; Ctrl+A, Ctrl+C"or"Log field truncated; smaller pages required"
end
function F.exportLog()
local rows={"UNIT_LOG_BEGIN v2.1.0",string.format("time=%.3f enabled=%s released=%s",F.now(),tostring(ui.enable:Get()),tostring(S.released)),"status="..S.message}
for e,u in pairs(S.units)do
local pos=F.call(Entity.GetAbsOrigin,e)
rows[# rows+1]=string.format("UNIT id=%s role=%s mode=%s xyz=%s status=%s target=%s scoutGoal=%s externalUntil=%s heroPressureUntil=%s siegeLock=%s",
tostring(F.call(Entity.GetIndex,e)),tostring(u.role),tostring(u.mode),pos and string.format("%.1f,%.1f,%.1f",pos.x,pos.y,pos.z)or"nil",tostring(u.status),
tostring(u.order and u.order.target and F.call(Entity.GetIndex,u.order.target)),u.scoutGoal and string.format("%.1f,%.1f",u.scoutGoal.x,u.scoutGoal.y)or"nil",tostring(u.externalUntil),tostring(u.heroPressure and u.heroPressure.untilAt),tostring(u.siegeLock and F.call(Entity.GetIndex,u.siegeLock.ent)))
end
for _,row in ipairs(S.logs)do rows[# rows+1]=row end
rows[# rows+1]="UNIT_LOG_END"
local dG=table.concat(rows," || "):gsub("[\r\n]"," ")
S.logSnapshot=dG;S.logPage=1
local size=math.max(64,# dG)
repeat
S.logPages={};for i=1,# dG,size do S.logPages[# S.logPages+1]=dG:sub(i,i+size-1)end
local text=string.format("UNIT_LOG v2.1.0 PAGE %03d/%03d | ",1,# S.logPages)..S.logPages[1]
ui.logText:Set(text)
if ui.logText:Get()==text or size<=64 then break end
size=math.max(64,math.floor(size/2))
until false
F.showLogPage(0)
end
function F.copy(p)return Vector(p.x,p.y,p.z or 0)end
function F.dist(a,b)local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y)end
function F.name(e)return F.call(NPC.GetUnitName,e)or""end
function F.alive(e)return e and F.call(Entity.IsAlive,e)==true end
function F.visible(e)
if F.call(Entity.IsDormant,e)==true then return false end
return F.call(NPC.IsVisible,e)~=false
end
function F.ground(p)
local z=World and F.call(World.GetGroundZ,p.x,p.y)
return Vector(p.x,p.y,type(z)=="number"and z or p.z or 0)
end
function F.build(points)
local fK={};for _,p in ipairs(points)do fK[# fK+1]=F.copy(p)end
if# fK<2 then return end
if fK[1].x+fK[1].y>fK[# fK].x+fK[# fK].y then
local iH={};for i=# fK,1,-1 do iH[# iH+1]=fK[i]end;fK=iH
end
local ie={0};for i=2,# fK do ie[i]=ie[i-1]+F.dist(fK[i-1],fK[i])end
return{pts=fK,cum=ie,length=ie[# ie]}
end
function F.project(X,p)
local best,s=math.huge,0
for i=1,# X.pts-1 do
local a,b=X.pts[i],X.pts[i+1];local x,y=b.x-a.x,b.y-a.y
local l=x*x+y*y;local t=l>0 and math.max(0,math.min(1,((p.x-a.x)*x+(p.y-a.y)*y)/l))or 0
local q=Vector(a.x+x*t,a.y+y*t,0);local d=F.dist(q,p)
if d<best then best=d;s=X.cum[i]+(X.cum[i+1]-X.cum[i])*t end
end
return s,best
end
function F.at(X,s)
s=math.max(0,math.min(X.length,s))
for i=1,# X.pts-1 do
if s<=X.cum[i+1]then
local a,b=X.pts[i],X.pts[i+1]
local t=(s-X.cum[i])/math.max(0.01,X.cum[i+1]-X.cum[i])
return F.ground(Vector(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z+(b.z-a.z)*t))
end
end
return F.ground(X.pts[# X.pts])
end
function F.paths()
for _,f7 in ipairs({LaneGroupsManager or{},LaneCreepsManager or{}})do
for _,g in pairs(f7.all_groups or f7.list or{})do
if g.lane and g.lane_path and# g.lane_path>1 and not S.livePaths then S.livePaths={}end
if g.lane and g.lane_path and# g.lane_path>1 and not S.livePaths[g.lane]then
S.livePaths[g.lane]=F.build(g.lane_path)
end
end
end
if not S.fallback then
local function P(x,y)return Vector(x,y,128)end
S.fallback={
F.build({P(-6000,-4800),P(-6500,-1800),P(-6500,3500),P(-5700,5700),P(-2000,5900),P(4800,5800)}),
F.build({P(-5400,-4900),P(-3300,-3000),P(-1100,-900),P(900,700),P(3100,2800),P(5200,4700)}),
F.build({P(-4800,-6000),P(-1600,-6400),P(3600,-6300),P(5900,-5200),P(6200,-1500),P(6000,4800)})}
end
S.paths={}
for i,p in ipairs(S.fallback)do S.paths[i]=(S.livePaths and S.livePaths[i])or p end
S.pathSource=S.livePaths and"live lane paths + fallback"or"fallback lane corridors"
end
function F.nearestLane(pos)
local best,g_=math.huge,2
for i,p in ipairs(S.paths)do local _,d=F.project(p,pos);if d<best then best,g_=d,i end end
return g_
end
function F.sameLane(p,g_)
local _,d=F.project(S.paths[g_],p)
return d<1600 and F.nearestLane(p)==g_
end
function F.offscreen(pos)
local p,visible=F.call(Render.WorldToScreen,pos)
if not p or visible~=true then return true end
local size=F.call(Render.ScreenSize)
return size and(p.x<0 or p.y<0 or p.x>size.x or p.y>size.y)or false
end
function F.order(u,kind,goal,target,now,cu)
local hero=Heroes.GetLocal();local player=Players.GetLocal();local bl=player and F.call(Player.GetPlayerID,player)
if not ui.enable:Get()or not F.owned(u.ent,hero,bl)or not F.canAutomate(u,now)then return false end
if u.role~="push"and
(kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE or kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET)then return false end
local pos=Entity.GetAbsOrigin(u.ent)
local iz=F.offscreen(pos)
local old=u.order
local h4=old and old.kind==kind and old.target==target and(target~=nil or F.dist(old.goal,goal)<90)and old.off==iz
if old and not cu and now-old.at<C.orderMin then return false end
if h4 and not cu then
if kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET then
if F.call(NPC.IsAttacking,u.ent)==true or F.call(NPC.IsRunning,u.ent)==true or now-old.at<C.attackRefresh then return false end
end
if kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET and now-old.at<C.moveRefresh then return false end
end
local player=Players.GetLocal();if not player then return false end
S.sending=true
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,target,goal,nil,
Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,u.ent,
false,false,false,false,C.tag,iz)
S.sending=false
if ok and result~=false then
u.order={kind=kind,target=target,goal=F.copy(goal),at=now,off=iz}
F.log("ORDER",string.format("unit=%s kind=%s minimap=%s callback=false",tostring(F.call(Entity.GetIndex,u.ent)),tostring(kind),tostring(iz)))
return true
end
F.log("ORDER_FAILED",tostring(result));return false
end
function F.move(u,p,now,cu)return F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,p,nil,now,cu)end
function F.holdFire(u,now,reason)
if(u.lastHoldAt or-10)>now-0.10 then return end
local attacking=F.call(NPC.IsAttacking,u.ent)==true
local iD=u.order and u.order.kind==Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
if not iD or attacking then
if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,Entity.GetAbsOrigin(u.ent),nil,now,true)then
u.lastHoldAt=now;u.mode="hold";u.swingUntil=nil
end
end
if reason then u.status=reason end
end
function F.scan(now)
local h=Heroes.GetLocal();local player=Players.GetLocal()
if not h or not player then return end
local team=Entity.GetTeamNum(h);local bl=F.call(Player.GetPlayerID,player)
local w={allies={},enemies={},heroes={},towers={},buildings={},team=team,hero=h}
local list=F.call(NPCs.GetAll)or{}
for _,e in pairs(list)do
if F.alive(e)then
local et=Entity.GetTeamNum(e)
if F.visible(e)then
local pos=Entity.GetAbsOrigin(e)
if F.call(NPC.IsLaneCreep,e)==true and not S.units[e]then
local target=et==team and w.allies or(et~=4 and w.enemies or nil)
if target then target[# target+1]={ent=e,pos=pos}end
elseif F.call(NPC.IsHero,e)==true and et~=team and et~=4 and F.call(NPC.IsIllusion,e)~=true then
w.heroes[# w.heroes+1]={ent=e,pos=pos}
end
if et~=team and et~=4 and F.isSiegeBuilding(e)then
S.buildings[e]={ent=e,pos=F.copy(pos)}
if F.call(NPC.IsTower,e)==true then S.towers[e]=S.buildings[e]end
end
end
end
end
for e,t in pairs(S.towers)do
if F.alive(e)then w.towers[# w.towers+1]=t else S.towers[e]=nil end
end
for e,b in pairs(S.buildings)do
if F.alive(e)then w.buildings[# w.buildings+1]=b else S.buildings[e]=nil end
end
if Heroes.GetAll then
for _,e in pairs(F.call(Heroes.GetAll)or{})do
if F.alive(e)and F.visible(e)and Entity.GetTeamNum(e)~=team and F.call(NPC.IsIllusion,e)~=true then
local gc=false;for _,v in ipairs(w.heroes)do if v.ent==e then gc=true;break end end
if not gc then w.heroes[# w.heroes+1]={ent=e,pos=Entity.GetAbsOrigin(e)}end
end
end
end
S.world=w
end
function F.towerRadius(t)return math.max(700,F.call(NPC.GetAttackRange,t.ent)or 700)+150 end
function F.towerSafe(t,w)
local target=Tower and F.call(Tower.GetAttackTarget,t.ent)
if not target or not F.alive(target)or Entity.GetTeamNum(target)~=w.team or F.call(NPC.IsLaneCreep,target)~=true then return false end
local count=0
for _,a in ipairs(w.allies)do if F.dist(a.pos,t.pos)<1000 then count=count+1 end end
return count>=2
end
function F.unsafe(pos,w)
for _,t in ipairs(w.towers)do if F.dist(pos,t.pos)<F.towerRadius(t)and not F.towerSafe(t,w)then return t end end
end
function F.crossTower(eZ,to,w,fj)
local dx,dy=to.x-eZ.x,to.y-eZ.y
local len=dx*dx+dy*dy
if len<1 then return end
for _,t in ipairs(w.towers)do
local gK=fj and F.dist(eZ,t.pos)<F.towerRadius(t)and F.dist(to,t.pos)>F.towerRadius(t)+50
if not F.towerSafe(t,w)and not gK then
local k=math.max(0,math.min(1,((t.pos.x-eZ.x)*dx+(t.pos.y-eZ.y)*dy)/len))
local cX=Vector(eZ.x+dx*k,eZ.y+dy*k,0)
if F.dist(cX,t.pos)<F.towerRadius(t)then return t end
end
end
end
function F.retreat(u,now,reason)
local X=S.paths[u.lane];local pos=Entity.GetAbsOrigin(u.ent);local s=F.project(X,pos)
local goal=F.at(X,s-u.dir*1100)
if u.threat and F.dist(goal,u.threat)<F.dist(pos,u.threat)+100 then
local dx,dy=pos.x-u.threat.x,pos.y-u.threat.y;local len=math.max(1,math.sqrt(dx*dx+dy*dy))
goal=F.ground(Vector(pos.x+dx/len*1000,pos.y+dy/len*1000,pos.z))
end
u.status=reason
local aC=u.mode~="retreat";u.mode="retreat"
F.move(u,goal,now,aC)
end
function F.regularAlliedCreep(e,w)
local name=string.lower(F.name(e)or"")
return F.alive(e)and F.visible(e)and Entity.GetTeamNum(e)==w.team
and F.call(NPC.IsLaneCreep,e)==true
and not string.find(name,"siege",1,true)and not string.find(name,"catapult",1,true)
end
function F.towerAttackRadius(t)
local r=F.call(NPC.GetAttackRange,t.ent)
return type(r)=="number"and r>0 and r or 700
end
function F.towerAlliedCreep(t,w)
local best,aP
for _,a in ipairs(w.allies)do
if F.regularAlliedCreep(a.ent,w)then
local d=F.dist(Entity.GetAbsOrigin(a.ent),t.pos)
if d<=F.towerAttackRadius(t)and(not aP or d<aP)then best,aP=a,d end
end
end
return best
end
function F.isAncient(e)
local name=F.name(e)
return name=="npc_dota_goodguys_fort"or name=="npc_dota_badguys_fort"
end
function F.isCoreTower(e)
local name=F.name(e)
return name=="npc_dota_goodguys_tower4"or name=="npc_dota_badguys_tower4"
end
function F.isBaseObjective(e)return F.isAncient(e)or F.isCoreTower(e)end
function F.isSiegeBuilding(e)
return F.call(NPC.IsTower,e)==true or F.call(NPC.IsBarracks,e)==true or F.isBaseObjective(e)
end
function F.ancientGuarded(e,w)
if not F.isAncient(e)then return false end
for _,list in ipairs({w.buildings or{},w.towers or{}})do
for _,b in ipairs(list)do
if F.isCoreTower(b.ent)and F.alive(b.ent)and Entity.GetTeamNum(b.ent)~=w.team
and Entity.GetTeamNum(b.ent)~=4 and F.dist(b.pos,Entity.GetAbsOrigin(e))<2200 then return true end
end
end
return false
end
function F.atEnemyLaneEnd(u,pos)
local X=u.lane and S.paths[u.lane]
if not X then return false end
local gI=u.dir==1 and X.pts[# X.pts]or X.pts[1]
local progress=F.project(X,pos)
local gv=u.dir==1 and X.length-progress or progress
return gv<=900 and F.dist(pos,gI)<=1800
end
function F.buildingAttackable(e,w)
if not F.alive(e)or not F.visible(e)or not F.isSiegeBuilding(e)then return false end
local team=F.call(Entity.GetTeamNum,e)
if team==w.team or team==4 or F.ancientGuarded(e,w)then return false end
local states=Enum.ModifierState or{}
for _,key in ipairs({"MODIFIER_STATE_INVULNERABLE","MODIFIER_STATE_ATTACK_IMMUNE","MODIFIER_STATE_OUT_OF_GAME"})do
if states[key]~=nil and F.call(NPC.HasState,e,states[key])==true then return false end
end
return true
end
function F.pushNearbyWave(u,w)
local pos=Entity.GetAbsOrigin(u.ent);local best,distance
for _,a in ipairs(w.allies)do
if F.alive(a.ent)and F.visible(a.ent)and Entity.GetTeamNum(a.ent)==w.team
and F.call(NPC.IsLaneCreep,a.ent)==true and F.dist(pos,a.pos)<=C.waveNear
and(not u.lane or F.sameLane(a.pos,u.lane))then
local d=F.dist(pos,a.pos)
if not distance or d<distance then best,distance=a,d end
end
end
return best
end
function F.siegeFollowsWave(u,b,w,now)
local distance=F.dist(Entity.GetAbsOrigin(u.ent),b.pos)
local bD=F.attackReach(u.ent,b.ent)
if bD and distance<=bD then return true end
if distance<=1000 then
if u.siegeObjective==b.ent and u.siegeCommitted then return true end
if u.siegeHitTarget==b.ent and now-(u.siegeHitAt or-100)<2 then return true end
if F.towerAlliedCreep(b,w)then return true end
end
return false
end
function F.pushTowerTarget(u,w)
if u.role~="push"then return end
local now=F.now();local pos=Entity.GetAbsOrigin(u.ent);local best,aP
local fT=F.pushNearbyWave(u,w)
local hA=F.atEnemyLaneEnd(u,pos)
local seen={}
for _,list in ipairs({w.buildings or{},w.towers or{}})do
for _,b in ipairs(list)do
if not seen[b.ent]then
seen[b.ent]=true
local distance=F.dist(pos,b.pos)
local ha=u.siegeRejected and(u.siegeRejected[b.ent]or 0)>now
local ib=F.isBaseObjective(b.ent)
local gw=ib and hA and 4500 or 2000
if distance<=gw and not ha and F.buildingAttackable(b.ent,w)
and(ib or not fT or F.siegeFollowsWave(u,b,w,now))then
local value=distance-(u.siegeObjective==b.ent and 350 or 0)
if not aP or value<aP then best,aP=b,value end
end
end
end
end
return best
end
function F.siegeGroundHeight(p)
local z=World and F.call(World.GetGroundZ,p.x,p.y)
return type(z)=="number"and z or p.z or 0
end
function F.siegeLevel(pos,b)
return math.abs(F.siegeGroundHeight(pos)-F.siegeGroundHeight(b.pos))<=64
end
function F.clearSiege(u)
u.siegeLock=nil
u.siegeObjective=nil;u.siegeCommitted=nil;u.siegeGoal=nil;u.siegeGoalAt=nil
u.siegeMotionPos=nil;u.siegeMotionAt=nil;u.siegeApproachAt=nil
u.siegeResetPending=nil;u.siegeResetAt=nil
u.siegeHitTarget=nil;u.siegeHitAt=nil
end
function F.rejectSiege(u,b,now,reason)
u.siegeRejected=u.siegeRejected or{};u.siegeRejected[b.ent]=now+5
if u.siegeGoal then
u.siegeStandRejected=u.siegeStandRejected or{}
u.siegeStandRejected[# u.siegeStandRejected+1]={pos=F.copy(u.siegeGoal),untilAt=now+15}
if# u.siegeStandRejected>8 then table.remove(u.siegeStandRejected,1)end
end
F.log("PUSH_SIEGE_BLOCKED",tostring(F.call(Entity.GetIndex,u.ent)).." "..reason)
F.clearSiege(u)
end
function F.siegeCandidateAllowed(u,point,now)
local blocked=u.siegeStandRejected or{}
for i=# blocked,1,-1 do
if blocked[i].untilAt<=now then table.remove(blocked,i)
elseif F.dist(point,blocked[i].pos)<160 then return false end
end
return not GridNav or F.call(GridNav.IsTraversable,point)~=false
end
function F.siegeStandPoint(u,b,now)
local pos=Entity.GetAbsOrigin(u.ent)
if u.siegeGoal and now-(u.siegeGoalAt or 0)<1 and F.dist(pos,u.siegeGoal)>45 then return u.siegeGoal end
local bD=F.attackReach(u.ent,b.ent)
if not bD then return nil,"missing attack range"end
local hull=F.call(NPC.GetHullRadius,b.ent)or 80
local hQ=math.max(120,hull+55)
local radius=math.max(hQ,bD-65)
local points={}
for _,r in ipairs({radius,math.max(hQ,radius*0.65)})do
for i=0,23 do
local angle=i*math.pi/12
local p=F.ground(Vector(b.pos.x+math.cos(angle)*r,b.pos.y+math.sin(angle)*r,b.pos.z))
if F.dist(p,b.pos)<=bD-20 and F.siegeLevel(p,b)
and F.siegeCandidateAllowed(u,p,now)then
points[# points+1]={pos=p,score=F.dist(pos,p)}
end
end
end
table.sort(points,function(a,c)return a.score<c.score end)
local goal,best
for i=1,math.min(6,# points)do
local row=points[i];local hX=row.score
if hX and(not best or hX<best)then goal,best=row.pos,hX end
end
if goal then u.siegeGoal=F.copy(goal);u.siegeGoalAt=now;return goal end
return nil,"no valid same-height attack position candidate"
end
function F.pushSiege(u,w,now,b)
local pos=Entity.GetAbsOrigin(u.ent);local bD=F.attackReach(u.ent,b.ent)
local f6=bD and F.dist(pos,b.pos)<=bD
local level=F.siegeLevel(pos,b)
local f3=F.dist(pos,b.pos)<=1000 and F.call(NPC.IsTower,b.ent)==true and F.towerAlliedCreep(b,w)~=nil
local gn=u.siegeHitTarget==b.ent and now-(u.siegeHitAt or-100)<2 and F.dist(pos,b.pos)<=1000
if u.siegeObjective~=b.ent then
F.clearSiege(u);u.siegeObjective=b.ent
F.log("PUSH_SIEGE_TARGET",string.format("unit=%s building=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,b.ent))))
end
if f6 or f3 or gn then u.siegeCommitted=true end
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
u.towerEvade=nil;u.towerThreat=nil;u.towerResetPending=nil
u.fleeUntil=nil;u.threat=nil
if not f6 or not level then
local goal,reason=F.siegeStandPoint(u,b,now)
if not goal then F.rejectSiege(u,b,now,reason);return false end
if not u.siegeMotionPos or F.dist(pos,u.siegeMotionPos)>50 then
u.siegeMotionPos=F.copy(pos);u.siegeMotionAt=now
end
u.siegeApproachAt=u.siegeApproachAt or now
if now-(u.siegeMotionAt or now)>3 or now-u.siegeApproachAt>15 then
F.rejectSiege(u,b,now,"approach blocked or timed out");return false
end
local aC=u.mode~="siegeApproach"or not u.order or F.dist(u.order.goal,goal)>90
u.mode="siegeApproach";u.status=not level and"Push: climb to building high ground"or"Push: approach enemy structure"
u.siegeResetPending=nil
F.move(u,goal,now,aC);return true
end
u.siegeMotionPos=nil;u.siegeMotionAt=nil;u.siegeApproachAt=nil
local hb=u.siegeResetPending;u.siegeResetPending=nil
local bN=F.pushTowerAggressor(u,w,now)
local aX=bN and F.towerAlliedCreep(bN,w)or nil
local hL=(u.pushWindupUntil or 0)>now
local gu=u.pushNextAttackAt and u.pushNextAttackAt<=now+0.12
if not hb and aX and not hL and not gu and now-(u.siegeResetAt or-100)>=2.5 then
if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,aX.pos,aX.ent,now,true)then
u.siegeResetPending=true;u.siegeResetAt=now;u.mode="siegeReset"
u.status="Push: allied-creep aggro reset; remain under tower"
F.log("PUSH_SIEGE_RESET",tostring(F.call(Entity.GetIndex,u.ent)));return true
end
end
local aC=hb or u.mode~="siege"or not u.order or u.order.target~=b.ent
u.mode="siege";u.status="Push: enemy structure priority"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,b.pos,b.ent,now,aC)
return true
end
function F.recordTowerAggro(A,target,now)
local u=target and S.units[target]
if u and u.role=="push"and A and F.call(NPC.IsTower,A)==true then
u.towerThreat={ent=A,untilAt=now+1.2}
end
end
function F.pushTowerAggressor(u,w,now)
for _,t in ipairs(w.towers)do
if F.alive(t.ent)then
local target=Tower and F.call(Tower.GetAttackTarget,t.ent)
if target==u.ent then return t end
if u.towerThreat and u.towerThreat.ent==t.ent then
if target~=nil and target~=u.ent then u.towerThreat=nil
elseif now<u.towerThreat.untilAt then return t
else u.towerThreat=nil end
end
end
end
end
function F.pushCoverTowerBlocked(u,w,eZ,to)
for _,t in ipairs(w.towers)do
local target=Tower and F.call(Tower.GetAttackTarget,t.ent)
local attacking=target==u.ent or(u.towerEvade and u.towerEvade==t.ent)
if attacking and F.dist(to,t.pos)+20<F.dist(eZ,t.pos)then return t end
end
end
function F.pushEvadeTower(u,w,now,a3)
local pos=Entity.GetAbsOrigin(u.ent)
local eP=u.towerEvade~=a3.ent
if eP then u.towerResetCount=0;u.towerResetAt=nil end
u.towerEvade=a3.ent;u.coverThreatSource=a3.ent
local goal=F.findAllyCover(u,w,now,a3.pos,false)
local aX=F.towerAlliedCreep(a3,w)
if aX and(u.towerResetCount or 0)<2 and now-(u.towerResetAt or-10)>=1 then
if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,aX.pos,aX.ent,now,true)then
u.towerResetCount=(u.towerResetCount or 0)+1;u.towerResetAt=now
u.towerResetPending=true;u.mode="towerReset"
u.status="Push: attempt tower aggro reset on allied creep"
F.log("PUSH_TOWER_RESET",string.format("unit=%s ally=%s attempt=%d",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,aX.ent)),u.towerResetCount))
return
end
end
local e8=u.towerResetPending;u.towerResetPending=nil
local b8=goal~=nil
if not goal then
local aK=F.dist(pos,a3.pos)
local dx,dy
if aK>1 then dx,dy=(pos.x-a3.pos.x)/aK,(pos.y-a3.pos.y)/aK
else
local X=S.paths[u.lane]
local hW=X and F.at(X,F.project(X,pos)-u.dir*400)or Entity.GetAbsOrigin(w.hero)
aK=math.max(1,F.dist(hW,a3.pos));dx,dy=(hW.x-a3.pos.x)/aK,(hW.y-a3.pos.y)/aK
end
local radius=F.towerRadius(a3)+140
goal=F.ground(Vector(a3.pos.x+dx*radius,a3.pos.y+dy*radius,pos.z))
end
local cu=eP or e8 or u.mode~="towerEvade"
u.mode="towerEvade"
local text=b8 and"Push: tower targets spirit; behind allied creep"or"Push: tower targets spirit; leave attack range"
u.status=text
if F.dist(pos,goal)<=45 then F.holdFire(u,now,text)else F.move(u,goal,now,cu)end
if now-(u.lastTowerEvadeLog or-10)>1 then
u.lastTowerEvadeLog=now
F.log("PUSH_TOWER_AGGRO",string.format("unit=%s tower=%s cover=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,a3.ent)),tostring(b8)))
end
end
function F.pushCreepCover(u,w,now)
local ej=F.laneRisk(u,w,now)
u.laneRisk=ej.reason
if ej.heroRisk and F.alive(w.hero)then
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
return false
end
if not ej.threat then
if u.pushCoverActive then
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil
u.pushCoverWaitUntil=now+0.35
F.holdFire(u,now,"Push: aggro no longer observed; resume shortly")
F.log("PUSH_COVER_CLEAR",tostring(F.call(Entity.GetIndex,u.ent)).." stop cover retreat")
return true
end
if(u.pushCoverWaitUntil or 0)>now then
F.holdFire(u,now,"Push: waiting after cover");return true
end
u.pushCoverWaitUntil=nil
return false
end
local g6=u.coverCreep
u.coverThreatSource=ej.source
local goal=F.findAllyCover(u,w,now,ej.pos,false)
local b8=goal~=nil
if not goal then
local X=S.paths[u.lane];local pos=Entity.GetAbsOrigin(u.ent)
if X then goal=F.at(X,F.project(X,pos)-u.dir*450)end
if ej.pos and(not goal or F.dist(goal,ej.pos)<F.dist(pos,ej.pos)+80)then
local aK=math.max(1,F.dist(pos,ej.pos))
goal=F.ground(Vector(pos.x+(pos.x-ej.pos.x)/aK*400,pos.y+(pos.y-ej.pos.y)/aK*400,pos.z))
end
goal=goal or F.copy(pos)
end
local pos=Entity.GetAbsOrigin(u.ent)
if F.pushCoverTowerBlocked(u,w,pos,goal)then
F.holdFire(u,now,"Push: cover moves closer to attacking tower; waiting");return true
end
local cu=not u.pushCoverActive or g6~=u.coverCreep
u.pushCoverActive=true;u.pushCoverWaitUntil=nil
local label=b8 and"Push: behind allied creep; waiting for aggro switch"or"Push: drop creep aggro (no allied cover)"
u.status=label;u.mode="pushCover"
if F.dist(pos,goal)<=45 then F.holdFire(u,now,label)
else F.move(u,goal,now,cu)end
if now-(u.lastPushCoverLog or-10)>1 then
u.lastPushCoverLog=now
F.log("PUSH_COVER_RETREAT",tostring(F.call(Entity.GetIndex,u.ent)).." "..label)
end
return true
end
function F.recordSiegeLock(ae,target,now,cj)
if not ae or ae.role~="push"or not F.canAutomate(ae,now)or not target then return false end
if ae.siegeObjective~=target or not F.alive(target)or not F.visible(target)then return false end
if F.call(NPC.IsTower,target)~=true and F.call(NPC.IsBarracks,target)~=true and not F.isCoreTower(target)then return false end
if Entity.GetTeamNum(target)==Entity.GetTeamNum(ae.ent)or Entity.GetTeamNum(target)==4 then return false end
if not ae.siegeLock or ae.siegeLock.ent~=target then
ae.siegeLock={ent=target,confirmedAt=now,evidence=cj}
F.log("SIEGE_LOCK",string.format("unit=%s structure=%s evidence=%s",tostring(F.call(Entity.GetIndex,ae.ent)),tostring(F.call(Entity.GetIndex,target)),cj))
end
return true
end
function F.lockedSiegeTarget(ae,w)
local gq=ae.siegeLock;if not gq then return end
local pos=F.call(Entity.GetAbsOrigin,gq.ent)
local bD=F.attackReach(ae.ent,gq.ent)
if ae.siegeObjective~=gq.ent or not pos or not F.buildingAttackable(gq.ent,w)
or F.dist(Entity.GetAbsOrigin(ae.ent),pos)>math.max(1000,(bD or 0)+150)then
ae.siegeLock=nil
F.log("SIEGE_UNLOCK","unit="..tostring(F.call(Entity.GetIndex,ae.ent)).." target invalid, changed or too far")
return
end
return{ent=gq.ent,pos=pos}
end
function F.think(u,w,now)
if not F.canAutomate(u,now)then return end
u.retired=nil;u.safeGoal=nil
local pos=Entity.GetAbsOrigin(u.ent);local X=S.paths[u.lane]
local ef=u.heroPressure
local g0=F.lockedSiegeTarget(u,w)
if g0 and F.pushSiege(u,w,now,g0)then
if u.mode=="siege"then u.status="Push: confirmed tower / barracks lock; finish siege"end
return
end
if ef and now<ef.untilAt then
F.clearSiege(u);F.clearLaneCover(u)
u.pushCoverActive=nil;u.pushCoverWaitUntil=nil;u.siegeResetPending=nil;u.towerResetPending=nil
u.threat=ef.pos
F.retreat(u,now,"Retreat: confirmed enemy hero attack")
return
end
u.heroPressure=nil;u.threat=nil;u.fleeUntil=nil
local dV=F.pushTowerTarget(u,w)
local by=dV and not F.pushNearbyWave(u,w)and F.pushEnemyWave(u,w)or nil
if by then
local aC=u.mode~="clearWave"or not u.order or u.order.target~=by.ent
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
u.towerEvade=nil;u.towerResetPending=nil;u.siegeResetPending=nil
u.mode="clearWave";u.status="Push: tank and clear enemy wave before building"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,by.pos,by.ent,now,aC)
return
end
if dV and F.pushSiege(u,w,now,dV)then return end
local gP=u.siegeResetPending
F.clearSiege(u)
if gP then F.holdFire(u,now,"Push: end allied reset; no eligible building")end
local bN=F.pushTowerAggressor(u,w,now)
if bN then F.pushEvadeTower(u,w,now,bN);return end
if u.towerEvade then
if u.towerResetPending then F.holdFire(u,now,"Push: end allied-creep aggro reset")end
u.towerResetPending=nil;u.towerResetCount=nil;u.towerResetAt=nil
u.towerEvade=nil;F.clearLaneCover(u);u.coverRejected=nil
F.log("PUSH_TOWER_CLEAR",tostring(F.call(Entity.GetIndex,u.ent)).." tower no longer observed targeting spirit")
end
if F.pushCreepCover(u,w,now)then return end
local hr,wd
for _,a in ipairs(w.allies)do
local d=F.dist(pos,a.pos)
if d<=C.waveNear and F.sameLane(a.pos,u.lane)and(not wd or d<wd)then hr,wd=a,d end
end
local target,td
for _,e in ipairs(w.enemies)do
local d=F.dist(pos,e.pos)
if d<1100 and F.sameLane(e.pos,u.lane)and not F.unsafe(e.pos,w)and not F.crossTower(pos,e.pos,w)and(not td or d<td)then target,td=e,d end
end
local progress=F.project(X,pos)
local goal
if hr then
local ck=F.project(X,hr.pos)
for _,a in ipairs(w.allies)do
if F.dist(a.pos,hr.pos)<650 and F.sameLane(a.pos,u.lane)then
local s=F.project(X,a.pos)
if(s-ck)*u.dir>0 then ck=s end
end
end
goal=F.at(X,ck-u.dir*200)
u.status="Pushing with allied wave"
if target and(F.project(X,target.pos)-ck)*u.dir>650 then target=nil end
else goal=F.at(X,progress+u.dir*600);u.status="Solo lane clear"end
if target then
u.mode="attack"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,target.pos,target.ent,now,false);return
end
if hr then
if F.dist(pos,goal)>180 then u.mode="move";F.move(u,goal,now,false)
elseif u.mode~="hold"then u.mode="hold";F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,pos,nil,now,false)end
else
u.mode="push"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,goal,nil,now,false)
end
end
function F.coverDamage(A,target)
local raw=F.call(NPC.GetTrueDamage,A)
if type(raw)~="number"or raw<=0 then return nil end
local gB=F.call(NPC.GetPhysicalArmorValue,target,false)
local hD=F.call(NPC.GetArmorDamageMultiplier,target)
if type(gB)=="number"then hD=1-0.06*gB/(1+0.06*math.abs(gB))end
if type(hD)~="number"or hD<=0 then return nil end
return raw*hD
end
function F.unitNumber(e,key)
if not S.unitKV and KV_LIB and type(KV_LIB.GetKV)=="function"then
local all=F.call(KV_LIB.GetKV,KV_LIB,"npc_units")
if type(all)=="table"then S.unitKV=all.DOTAUnits or all end
end
local rows=S.unitKV
if not rows then return end
local name=F.name(e);local seen={}
for _=1,8 do
if seen[name]then return end;seen[name]=true
local row=rows[name];if type(row)~="table"then return end
local n=tonumber(row[key]);if n then return n end
name=row.include_keys_from;if type(name)~="string"then return end
end
end
function F.attackPoint(e)
local point=F.call(NPC.GetAttackAnimPoint,e)
if type(point)~="number"or point<=0 then point=F.unitNumber(e,"AttackAnimationPoint")end
if type(point)~="number"or point<=0 then return nil end
local speed=F.call(NPC.GetAttackSpeed,e,false)
if type(speed)=="number"and speed>10 then return math.max(0.03,point*100/speed)end
local base=F.call(NPC.GetAttackTime,e)
local interval=F.call(NPC.GetSecondsPerAttack,e,false)
if type(base)=="number"and base>0 and type(interval)=="number"and interval>0 then point=point*interval/base end
return point
end
function F.effectiveRange(e)
local base=F.call(NPC.GetAttackRange,e)
local bonus=F.call(NPC.GetAttackRangeBonus,e)
base=type(base)=="number"and base==base and base or 0
bonus=type(bonus)=="number"and bonus==bonus and bonus or 0
if F.name(e)=="npc_dota_invoker_forged_spirit"then
local eY=F.call(Entity.GetField,e,"m_iAttackRange")
if type(eY)=="number"and eY>0 then return eY+bonus,"LIVE_ATTACK_RANGE_FIELD",base,bonus end
end
local bW=base+bonus
if bW>0 then return bW,"API_BASE_PLUS_BONUS",base,bonus end
local kv=F.unitNumber(e,"AttackRange")
if type(kv)=="number"and kv>0 and kv+bonus>0 then return kv+bonus,"LIVE_KV_PLUS_BONUS",base,bonus end
if F.name(e)=="npc_dota_invoker_forged_spirit"then
local u=S.units[e]
local h=Heroes.GetLocal();local q=h and F.call(NPC.GetAbility,h,"invoker_quas")
local level=(u and u.summonQuas)or(q and F.call(Ability.GetLevel,q))
local ab=h and F.call(NPC.GetAbility,h,"invoker_forge_spirit")
if ab and type(level)=="number"and level>=1 then
local value
if type(Ability.GetLevelSpecialValueFor)=="function"then
value=F.call(Ability.GetLevelSpecialValueFor,ab,"spirit_attack_range",math.floor(level)-1)
end
if(type(value)~="number"or value<=0)and type(Ability.GetSpecialValueFor)=="function"then
value=F.call(Ability.GetSpecialValueFor,ab,"spirit_attack_range",math.floor(level)-1)
end
if type(value)=="number"and value>0 then
if u then u.forgeRange=u.forgeRange or value end
return(u and u.forgeRange or value),"FORGE_SPECIAL_QUAS_"..tostring(level),base,bonus
end
local cD={305,360,415,470,525,580,635,690,745}
value=cD[math.floor(level)]
if value then return value,"FORGE_QUAS_TABLE_"..tostring(level),base,bonus end
end
end
return nil,"NO_VALID_RANGE",base,bonus
end
function F.attackReach(A,target)
local range=F.effectiveRange(A)
if not range then return end
local a=F.call(NPC.GetHullRadius,A)
local b=F.call(NPC.GetHullRadius,target)
a=type(a)=="number"and math.max(0,a)or 0
b=type(b)=="number"and math.max(0,b)or 0
return range+a+b+2
end
function F.observeLaneHealth(w,now)
local function hf(e)
local hp=F.call(Entity.GetHealth,e)
if type(hp)~="number"then return end
local old=S.healthHistory[e]
if old and now>old.at then
local di=old.hp-hp
if di>0 then old.rate=di/math.max(0.03,now-old.at);old.hurt=now end
if now-(old.hurt or-10)>1 then old.rate=0 end
old.hp=hp;old.at=now
else S.healthHistory[e]={hp=hp,at=now,rate=0}end
end
if F.alive(w.hero)then hf(w.hero)end
for e in pairs(S.units)do hf(e)end
for e in pairs(S.healthHistory)do if not F.alive(e)then S.healthHistory[e]=nil end end
for e,r in pairs(S.creepIntent)do if r.untilAt<now or not F.alive(e)or not F.alive(r.target)then S.creepIntent[e]=nil end end
end
function F.nearManagedSpirit(pos,radius)
for e in pairs(S.units)do
if F.alive(e)and F.dist(pos,Entity.GetAbsOrigin(e))<=radius then return true end
end
return false
end
function F.creepAnimation(data)
if not ui.enable:Get()or S.released or not data or not data.unit or not F.isAttackAnimation(data)then return end
local A=data.unit
if F.call(NPC.IsLaneCreep,A)~=true or not F.visible(A)then return end
local w=S.world;if not w then return end
local pos=Entity.GetAbsOrigin(A)
if not F.nearManagedSpirit(pos,1500)then return end
local target=F.call(NPC.FindFacingNPC,A,A,Enum.TeamType and Enum.TeamType.TEAM_ENEMY,20,1100)
if not target or not F.alive(target)or not F.visible(target)or Entity.GetTeamNum(target)==Entity.GetTeamNum(A)then return end
local now=F.now();local point=math.max(0.03,tonumber(data.castpoint)or F.attackPoint(A)or 0.3)
local old=S.creepIntent[A]
if old and now-(old.animationAt or-10)<point*0.7 then return end
S.creepIntent[A]={target=target,untilAt=now+1.8,animationAt=now,evidence="facing_estimate"}
end
function F.heroHasNearbyLaneCreep(w)
if not F.alive(w.hero)then return false end
local hp=Entity.GetAbsOrigin(w.hero)
for _,dD in ipairs(w.allies)do
if F.alive(dD.ent)and Entity.GetTeamNum(dD.ent)==Entity.GetTeamNum(w.hero)
and F.call(NPC.IsLaneCreep,dD.ent)==true
and F.dist(Entity.GetAbsOrigin(dD.ent),hp)<=1000 then return true end
end
return false
end
function F.laneRisk(u,w,now)
local pos=Entity.GetAbsOrigin(u.ent);local heroPos=Entity.GetAbsOrigin(w.hero)
local result={reason="clear"};local cx=math.huge
local ez=F.heroHasNearbyLaneCreep(w)
local ij=S.healthHistory[u.ent]
for _,v in ipairs(w.enemies)do
if F.alive(v.ent)and F.visible(v.ent)and F.dist(v.pos,pos)<1100 then
local fS=S.creepIntent[v.ent]
local current=fS and fS.untilAt>=now and fS.target
local af=current==u.ent
local d6=current==w.hero
if ij and now-(ij.hurt or-10)<0.8 and F.dist(v.pos,pos)<800 then af=true end
local dm=false
local fb=F.dist(v.pos,pos);local hP=F.dist(v.pos,heroPos)
for _,dD in ipairs(w.allies)do
if dD.ent~=current and F.alive(dD.ent)and F.dist(v.pos,dD.pos)<math.min(fb,hP)+100 then
local iK=F.call(Entity.GetHealth,dD.ent)or 0
if iK>(F.coverDamage(v.ent,dD.ent)or 0)*1.5 then dm=true;break end
end
end
local fu=not ez and(d6 or(af and not dm and hP<800))
if af or d6 then
if fb<cx or fu then
result.pos=v.pos;result.source=v.ent;cx=fb
end
result.threat=result.threat or af
result.heroRisk=result.heroRisk or fu
end
end
end
result.reason=result.heroRisk and"SHIELD HERO"or(result.threat and"CREEP AGGRO"or"clear")
return result
end
function F.clearLaneCover(u)
if u.coverGoal then u.walkGoal=nil;u.walkStarted=nil end
u.coverCreep=nil;u.coverGoal=nil;u.coverSince=nil;u.coverArrivedAt=nil
end
function F.allyCoverPoint(u,dD,w,af,dX)
local e=dD.ent
if not F.regularAlliedCreep(e,w)then return end
if u.towerEvade then
local hn=Entity.GetAbsOrigin(u.towerEvade)
if F.dist(Entity.GetAbsOrigin(e),hn)>F.towerAttackRadius({ent=u.towerEvade})then return end
end
local pos=Entity.GetAbsOrigin(u.ent);local ap=Entity.GetAbsOrigin(e)
if F.dist(pos,ap)>850 or F.dist(ap,af)>1000 then return end
local D=F.call(Entity.GetHealth,e);local e3=F.call(Entity.GetMaxHealth,e)
local hx=F.coverDamage(u.coverThreatSource or u.ent,e)
if type(D)~="number"or D<=0 then return end
if type(e3)=="number"and e3>0 and D/e3<0.25 then return end
if hx and D<=hx*1.25 then return end
local aK=F.dist(ap,af);if aK<60 then return end
local dx,dy=(ap.x-af.x)/aK,(ap.y-af.y)/aK
local goal=F.ground(Vector(ap.x+dx*170,ap.y+dy*170,ap.z))
local px,py=pos.x-ap.x,pos.y-ap.y
if px*dx+py*dy>=90 and math.abs(px*dy-py*dx)<200 then goal=F.copy(pos)end
if F.dist(goal,af)+20<F.dist(pos,af)then return end
if u.role=="push"and u.lane and not F.sameLane(ap,u.lane)then return end
if u.role=="push"then
if F.pushCoverTowerBlocked(u,w,pos,goal)then return end
elseif F.unsafe(goal,w)or F.crossTower(pos,goal,w,true)then return end
if u.role~="push"then
for _,v in ipairs(w.heroes)do
if F.dist(goal,v.pos)<(dX and C.heroDanger or 450)then return end
end
end
return goal
end
function F.findAllyCover(u,w,now,af,dX)
if not af then return end
u.coverRejected=u.coverRejected or{}
for e,fg in pairs(u.coverRejected)do if fg<=now or not F.alive(e)then u.coverRejected[e]=nil end end
if u.coverCreep and u.coverArrivedAt and now-u.coverArrivedAt>=0.8 then
u.coverRejected[u.coverCreep]=now+2
F.log("PUSH_COVER_RETRY",tostring(F.call(Entity.GetIndex,u.ent)).." still targeted behind previous cover")
F.clearLaneCover(u)
end
local best,cV,av
for _,a in ipairs(w.allies)do
if(u.coverRejected[a.ent]or 0)<=now then
local goal=F.allyCoverPoint(u,a,w,af,dX)
if goal then
local aP=F.dist(Entity.GetAbsOrigin(u.ent),goal)+F.dist(a.pos,af)*0.15
if a.ent==u.coverCreep then aP=aP-100 end
if not av or aP<av then best,cV,av=a.ent,goal,aP end
end
end
end
if best then
if best~=u.coverCreep then
u.coverCreep=best;u.coverSince=now;u.coverArrivedAt=nil;u.walkGoal=nil;u.walkStarted=nil
F.log("PUSH_COVER",string.format("unit=%s behind allied creep=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,best))))
end
u.coverGoal=F.copy(cV)
if F.dist(Entity.GetAbsOrigin(u.ent),cV)<=45 then u.coverArrivedAt=u.coverArrivedAt or now end
return cV
end
F.clearLaneCover(u)
end
function F.pushEnemyWave(u,w)
local pos=Entity.GetAbsOrigin(u.ent);local best,dist
local previous=u.mode=="clearWave"and u.order and u.order.target
for _,v in ipairs(w.enemies)do
if F.alive(v.ent)and F.visible(v.ent)and F.call(NPC.IsLaneCreep,v.ent)==true
and Entity.GetTeamNum(v.ent)~=w.team then
local current=F.call(Entity.GetAbsOrigin,v.ent)
local d=current and F.dist(pos,current)
if d and d<=1000 then
if v.ent==previous then return{ent=v.ent,pos=current}end
if not dist or d<dist then best={ent=v.ent,pos=current};dist=d end
end
end
end
return best
end
function F.scoutHeading(hero,now)
local pos=Entity.GetAbsOrigin(hero);local previous=S.scoutMotion
local dx,dy
if previous and now>previous.at and now-previous.at<=0.5 then
local distance=F.dist(pos,previous.pos)
if distance>=4 and distance<1000 then dx,dy=(pos.x-previous.pos.x)/distance,(pos.y-previous.pos.y)/distance end
end
if not dx then
local ck=F.call(Entity.GetForwardPosition,hero,100)
if not ck then
local bV=F.call(Entity.GetRotation,hero)
local f1=bV and F.call(bV.GetForward,bV)
if f1 then ck=Vector(pos.x+f1.x*100,pos.y+f1.y*100,pos.z)end
end
local distance=ck and F.dist(ck,pos)or 0
if distance>0.01 then dx,dy=(ck.x-pos.x)/distance,(ck.y-pos.y)/distance end
end
dx=dx or(previous and previous.dx)or(Entity.GetTeamNum(hero)==2 and 0.7071 or-0.7071)
dy=dy or(previous and previous.dy)or dx
S.scoutMotion={pos=F.copy(pos),at=now,dx=dx,dy=dy}
return dx,dy
end
function F.scoutGoalSafe(u,goal,w)
if GridNav and F.call(GridNav.IsTraversable,goal)==false then return false end
if F.unsafe(goal,w)or F.crossTower(Entity.GetAbsOrigin(u.ent),goal,w,true)then return false end
for _,v in ipairs(w.heroes)do if F.dist(goal,v.pos)<450 then return false end end
return true
end
function F.scoutCell(pos)
return tostring(math.floor(pos.x/400))..":"..tostring(math.floor(pos.y/400))
end
function F.scoutFogScore(goal)
local h8,cD=0,0
if not FogOfWar or type(FogOfWar.IsPointVisible)~="function"then return 0,0 end
for i=0,8 do
local point=goal
if i>0 then
local a=(i-1)*math.pi/4
point=F.ground(Vector(goal.x+math.cos(a)*500,goal.y+math.sin(a)*500,goal.z))
end
local visible=F.call(FogOfWar.IsPointVisible,point)
if type(visible)=="boolean"then
cD=cD+1;if not visible then h8=h8+(i==0 and 3 or 1)end
end
end
return h8,cD
end
function F.scoutJunction(goal,now)
if not GridNav or type(GridNav.IsTraversable)~="function"then return 0 end
S.scoutJunctions=S.scoutJunctions or{}
local key=tostring(math.floor(goal.x/192))..":"..tostring(math.floor(goal.y/192))
local bq=S.scoutJunctions[key]
if bq and now-bq.at<10 then return bq.branches end
local h1={};local cD=true
for i=1,16 do
local a=(i-1)*math.pi/8;local a0=true
for _,radius in ipairs({160,320,480})do
local point=F.ground(Vector(goal.x+math.cos(a)*radius,goal.y+math.sin(a)*radius,goal.z))
local dB=F.call(GridNav.IsTraversable,point)
if type(dB)~="boolean"then cD=false;a0=false;break end
if not dB then a0=false;break end
end
h1[i]=a0
end
local ba=0
if cD then
for i=1,16 do if h1[i]and not h1[(i+14)%16+1]then ba=ba+1 end end
end
S.scoutJunctions[key]={at=now,branches=ba}
return ba
end
function F.scoutLaneDistance(point,w)
local distance=math.huge
for _,X in ipairs(S.paths)do
local _,d=F.project(X,point);distance=math.min(distance,d)
end
return distance
end
function F.scoutOffLane(point,w)
if F.scoutLaneDistance(point,w)<C.scoutLaneMargin then return false end
for _,list in ipairs({w.allies,w.enemies})do
for _,row in ipairs(list)do
if F.alive(row.ent)and F.visible(row.ent)then
local pos=F.call(Entity.GetAbsOrigin,row.ent)
if pos and F.dist(point,pos)<500 then return false end
end
end
end
return true
end
function F.scoutRouteAcceptable(X,w)
if not X or# X==0 then return false end
local bW,fW,dP,e2=0,0,0,0
for i=2,# X do
local a,b=X[i-1],X[i];local distance=F.dist(a,b)
local hl=math.max(1,math.ceil(distance/120))
for j=1,hl do
local t=(j-0.5)/hl;local point=Vector(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z or 0)
local aK=distance/hl;bW=bW+aK
if F.scoutLaneDistance(point,w)<C.scoutLaneMargin then
fW=fW+aK;dP=dP+aK;e2=math.max(e2,dP)
else dP=0 end
end
end
return e2<=1100 and(bW<=1100 or fW/math.max(1,bW)<=0.60)
end
function F.scoutRouteCandidate(u,goal,w)
return F.scoutRouteAcceptable({Entity.GetAbsOrigin(u.ent),goal},w)
end
function F.scoutElevation(goal)
local z=F.siegeGroundHeight(goal);local g2=0;local iy=z;local cw
for _,radius in ipairs({320,640})do
for i=0,7 do
local a=i*math.pi/4
local point=F.ground(Vector(goal.x+math.cos(a)*radius,goal.y+math.sin(a)*radius,z))
local height=F.siegeGroundHeight(point)
if z-height>=64 then g2=g2+1;iy=math.min(iy,height)end
if height-z>=64 and(not cw or height>cw.z)then cw=Vector(point.x,point.y,height)end
end
end
local cY=g2>=3 and z-iy>=64
return cY,z,math.max(0,z-iy),cw
end
function F.scoutFallbackGoal(u,w,dx,dy)
local hp=Entity.GetAbsOrigin(w.hero)
for _,radius in ipairs({750,1100,1500})do
for i=0,11 do
local a=i*math.pi/6
local goal=F.ground(Vector(hp.x+(dx*math.cos(a)-dy*math.sin(a))*radius,
hp.y+(dy*math.cos(a)+dx*math.sin(a))*radius,hp.z))
if F.scoutOffLane(goal,w)and F.scoutGoalSafe(u,goal,w)and F.scoutRouteCandidate(u,goal,w)then return goal end
end
end
end
function F.pickScoutGoal(u,w,now,dx,dy,index,count)
local hp=Entity.GetAbsOrigin(w.hero);local pos=Entity.GetAbsOrigin(u.ent)
local step=u.scoutStep or 0
local hg=360/math.max(1,count)
local hF={0,-0.32,0.32,-0.16,0.16}
local angle=count==1 and(90+step*60)or(90+(index-1)*hg+hF[step%5+1]*hg)
local io={2100,2450,1700,2250,1900};local radius=io[step%5+1]
S.scoutVisits=S.scoutVisits or{}
for key,row in pairs(S.scoutJunctions or{})do if now-row.at>30 then S.scoutJunctions[key]=nil end end
for key,at in pairs(S.scoutVisits)do if now-at>120 then S.scoutVisits[key]=nil end end
u.scoutRejected=u.scoutRejected or{}
for key,fg in pairs(u.scoutRejected)do if fg<=now then u.scoutRejected[key]=nil end end
local bZ={};local seen={}
local function fo(goal)
local cK=F.dist(hp,goal)
local f4=tostring(math.floor(goal.x/100))..":"..tostring(math.floor(goal.y/100))
if seen[f4]or cK>C.scoutRadius-30 or cK<650 then return end
seen[f4]=true
local key=F.scoutCell(goal)
if u.scoutRejected[key]or not F.scoutOffLane(goal,w)or not F.scoutGoalSafe(u,goal,w)then return end
local gi=S.scoutVisits[key]
local h8,cD=F.scoutFogScore(goal)
local ba=F.scoutJunction(goal,now)
local fA=ba>=3 and ba<=6
local cY,height,ig=F.scoutElevation(goal)
local gm=cY and(700+math.min(256,ig))or 0
local aP=h8*1000+gm+(fA and 450 or 0)+cK*0.15-F.dist(pos,goal)*0.025
-(gi and math.max(0,90-(now-gi))*10 or 0)
for _,other in pairs(S.units)do
if other~=u and other.role=="scout"and other.scoutGoal and F.dist(goal,other.scoutGoal)<650 then aP=aP-600 end
end
bZ[# bZ+1]={goal=goal,score=aP,fog=h8,known=cD,branches=ba,junction=fA,
elevated=cY,height=height,drop=ig,laneDistance=F.scoutLaneDistance(goal,w)}
end
for _,scale in ipairs({1,0.80,0.60})do
for _,fV in ipairs(count==1 and{0,-45,45,-90,90,180}or{0,-18,18})do
local r=math.min(C.scoutRadius-50,radius*scale)
local a=(angle+fV)*math.pi/180
local fx,fy=dx*math.cos(a)-dy*math.sin(a),dy*math.cos(a)+dx*math.sin(a)
local goal=F.ground(Vector(hp.x+fx*r,hp.y+fy*r,hp.z))
fo(goal)
local _,_,_,gR=F.scoutElevation(goal)
if gR then fo(gR)end
end
end
table.sort(bZ,function(a,b)return a.score>b.score end)
for _,row in ipairs(bZ)do
if F.scoutRouteCandidate(u,row.goal,w)then return row.goal,row end
end
end
function F.scoutThink(u,w,now,ca)
local pos=Entity.GetAbsOrigin(u.ent);local goal=u.scoutGoal
if ca and(not goal or not F.alive(w.hero)or F.dist(pos,goal)<=120)then
if now-(u.scoutCancelAt or-10)>=0.15 then
u.scoutCancelAt=now
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,pos,nil,now,true)
end
u.status="Scout: hold vision, no attacks";return
end
if not goal or not F.alive(w.hero)then
u.mode="scoutWait";F.holdFire(u,now,"Scout: wait for hero, no attacks");return
end
local attacking=ca or F.call(NPC.IsAttacking,u.ent)==true
if u.scoutNoGoal then
u.mode="scoutWait";F.holdFire(u,now,"Scout: waiting for reachable off-lane route");return
end
local eb=F.dist(pos,goal)<=120
local f9=eb and F.scoutOffLane(pos,w)
local bk=u.scoutGoalInfo
local h0=not bk or not bk.elevated or F.siegeGroundHeight(pos)>=(bk.height or 0)-32
if eb and not f9 then u.scoutReplan=true end
if eb and f9 and h0 then
if not u.scoutArrivedAt then
u.scoutArrivedAt=now;S.scoutVisits=S.scoutVisits or{};S.scoutVisits[F.scoutCell(pos)]=now
end
u.mode="scoutWatch"
F.holdFire(u,now,u.scoutGoalInfo and u.scoutGoalInfo.elevated and"Scout: watch from off-lane high ground"or
(u.scoutGoalInfo and u.scoutGoalInfo.junction and"Scout: watch off-lane junction"or"Scout: watch newly revealed area"))
return
end
if not u.scoutProgressPos or F.dist(pos,u.scoutProgressPos)>70 then u.scoutProgressPos=F.copy(pos);u.scoutProgressAt=now end
if now-(u.scoutProgressAt or now)>4 then
u.scoutRejected=u.scoutRejected or{};u.scoutRejected[F.scoutCell(goal)]=now+15
u.scoutReplan=true;u.scoutProgressAt=now
end
local aC=u.mode~="scoutPatrol"
local cancel=attacking and now-(u.scoutCancelAt or-10)>=0.15
if cancel then u.scoutCancelAt=now end
u.mode="scoutPatrol";u.status="Scout: off-lane fog / high ground, no attacks"
local old=u.order
if aC or cancel or not old or old.kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or F.dist(old.goal,goal)>110 then
F.move(u,goal,now,aC or cancel)
end
end
function F.recordHeroPressure(A,target,now,cj)
local ae=target and S.units[target]
if not ae or ae.role~="push"or not A then return end
if F.call(NPC.IsHero,A)~=true and F.call(Entity.IsHero,A)~=true then return end
local team=F.call(Entity.GetTeamNum,A)
if not team or team==4 or team==Entity.GetTeamNum(target)then return end
local pos=F.visible(A)and F.call(Entity.GetAbsOrigin,A)or nil
ae.heroPressure={source=A,pos=pos and F.copy(pos),untilAt=now+C.heroAttackRetreat,evidence=cj}
if now>=(ae.heroPressureLogAt or-100)then
ae.heroPressureLogAt=now+0.5
F.log("HERO_ATTACK_CONFIRMED",string.format("unit=%s source=%s evidence=%s",tostring(F.call(Entity.GetIndex,target)),tostring(F.call(Entity.GetIndex,A)),cj))
end
end
function F.projectile(data)
if not ui.enable:Get()or S.released or not data or not data.isAttack or not data.source or not data.target then return end
local now=F.now();F.recordTowerAggro(data.source,data.target,now)
F.recordHeroPressure(data.source,data.target,now,"directed attack projectile")
if F.call(NPC.IsLaneCreep,data.source)==true and F.visible(data.source)
and F.nearManagedSpirit(Entity.GetAbsOrigin(data.source),1500)then
S.creepIntent[data.source]={target=data.target,untilAt=now+1.8,evidence="projectile_confirmed"}
end
local cm=S.units[data.source]
if cm and cm.role=="push"then
F.recordSiegeLock(cm,data.target,now,"directed structure attack projectile")
local point=F.attackPoint(cm.ent)or 0.3
cm.pushNextAttackAt=now+math.max(0.05,(F.call(NPC.GetSecondsPerAttack,cm.ent,false)or 1.35)-point)
cm.pushWindupUntil=nil
end
end
function script.OnProjectile(data)pcall(F.projectile,data)end
function script.OnProjectileLoc(data)pcall(F.projectile,data)end
function script.OnEntityHurt(data)
if not ui.enable:Get()or S.released or not data or not data.source or not data.target then return end
F.recordTowerAggro(data.source,data.target,F.now())
if(tonumber(data.damage)or 0)>0 then F.recordHeroPressure(data.source,data.target,F.now(),"sourced hero damage")end
local cm=S.units[data.source]
if cm and cm.role=="push"and F.isSiegeBuilding(data.target)and(data.damage or 0)>0 then
cm.siegeHitTarget=data.target;cm.siegeHitAt=F.now()
F.recordSiegeLock(cm,data.target,F.now(),"confirmed structure damage")
end
if F.call(NPC.IsLaneCreep,data.source)==true and F.visible(data.source)
and F.nearManagedSpirit(Entity.GetAbsOrigin(data.source),1500)then
S.creepIntent[data.source]={target=data.target,untilAt=F.now()+1.5,evidence="hurt_confirmed"}
end
end
function F.isAttackAnimation(data)
if not data then return false end
local name=tostring(data.sequenceName or""):lower()
if name~=""then return name:find("attack",1,true)~=nil end
local ga=Enum.GameActivity;local dS=data.activity
return ga and dS and((ga.ACT_DOTA_ATTACK and dS==ga.ACT_DOTA_ATTACK)
or(ga.ACT_DOTA_ATTACK2 and dS==ga.ACT_DOTA_ATTACK2))or false
end
function script.OnUnitAnimation(data)
if not ui.enable:Get()or S.released or not data or not data.unit or not F.isAttackAnimation(data)then return end
F.creepAnimation(data)
local cm=S.units[data.unit];local now=F.now()
if not cm or not F.canAutomate(cm,now)or Input.IsInputCaptured()then return end
if cm.role=="push"and cm.order and cm.order.kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET then
local target=cm.order.target
local bD=target and F.attackReach(cm.ent,target)
local targetPos=target and F.call(Entity.GetAbsOrigin,target)
if targetPos and bD and F.dist(Entity.GetAbsOrigin(cm.ent),targetPos)<=bD+10
and F.siegeLevel(Entity.GetAbsOrigin(cm.ent),{pos=targetPos})then
F.recordSiegeLock(cm,target,now,"structure order plus in-range attack animation")
end
end
if cm.role=="scout"then
if S.world then F.scoutThink(cm,S.world,now,true)end
elseif cm.role=="push"and now>=(cm.pushNextAttackAt or 0)-0.08 then
local point=math.max(0.03,tonumber(data.castpoint)or F.attackPoint(cm.ent)or 0.3)
cm.pushWindupUntil=now+point
cm.pushNextAttackAt=now+math.max(point,F.call(NPC.GetSecondsPerAttack,cm.ent,false)or 1.35)
end
end
function script.OnPrepareUnitOrders(data)
local ok,err=pcall(F.manual,data)
if not ok then F.log("ORDER_CALLBACK_ERROR",tostring(err))end
return true
end
function script.OnUpdate()
local ok,err=pcall(F.update)
if not ok then
S.sending=false;F.reset("runtime error: "..tostring(err));ui.enable:Set(false)
S.message="Runtime error: "..tostring(err);F.log("ERROR",S.message)
end
end
function script.OnDraw()
if not ui.enable:Get()then return end
pcall(function()
if not F.font then F.font=Render.LoadFont("Inter",0,400)end
if ui.status:Get()then
for e,u in pairs(S.units)do
if F.alive(e)then
local pos=Entity.GetAbsOrigin(e);local fV=F.call(NPC.GetHealthBarOffset,e)or 150
local screen,visible=Render.WorldToScreen(Vector(pos.x,pos.y,pos.z+fV+35))
if screen and visible then
local text=(u.role=="push"and"PUSH"or"SCOUT")
local size=F.call(Render.TextSize,F.font,13,text);local x=screen.x-(size and size.x/2 or# text*3.2)
Render.Text(F.font,13,text,Vec2(x+1,screen.y+1),Color(0,0,0,220))
Render.Text(F.font,13,text,Vec2(x,screen.y),u.role=="push"and Color(255,195,100,245)or Color(111,214,111,245))
end
end
end
end
if ui.debug:Get()then
Render.Text(F.font,10,"Unit Controller v2.1.0 | "..S.message,Vec2(25,210),Color(111,214,111,240))
local y=224
for _,u in pairs(S.units)do Render.Text(F.font,10,tostring(u.role).." | "..u.status,Vec2(25,y),Color(235,235,235,230));y=y+12 end
end
end)
end
function F.hero()
local h=Heroes.GetLocal()
if h and F.call(Entity.IsNPC,h)==true then return h end
end
function F.owned(e,h,bl)
if not e or e==h or not h or not F.alive(e)or F.call(Entity.IsNPC,e)~=true then return false end
if F.call(Entity.IsDormant,e)==true or Entity.GetTeamNum(e)~=Entity.GetTeamNum(h)then return false end
local name=F.name(e):lower()
if F.call(NPC.IsCourier,e)==true or F.call(NPC.IsWard,e)==true or F.call(NPC.IsStructure,e)==true
or F.call(NPC.IsWaitingToSpawn,e)==true then return false end
if F.call(NPC.IsMeepoClone,e)==true or F.call(NPC.HasModifier,e,"modifier_arc_warden_tempest_double")==true then return false end
for _,be in ipairs({"courier","observer_ward","sentry_ward","serpent_ward","healing_ward","plague_ward","death_ward","nether_ward","tombstone","techies_land_mine","techies_stasis_trap","techies_remote_mine"})do
if name:find(be,1,true)then return false end
end
local gS=F.call(NPC.IsIllusion,e)==true
if(F.call(NPC.IsHero,e)==true or F.call(Entity.IsHero,e)==true)and not gS then return false end
local b1=F.call(Entity.IsControllableByPlayer,e,bl)
if b1==nil then b1=F.call(NPC.IsControllableByPlayer,e,bl)end
if b1~=true then return false end
local player=Players.GetLocal();local cE=e;local seen={}
for _=1,8 do
if not cE or seen[cE]then break end;seen[cE]=true
cE=F.call(NPC.GetOwnerNPC,cE)or F.call(Entity.GetOwner,cE)
if cE==h or(player and cE==player)then return true end
end
local c8=F.call(Entity.RecursiveGetOwner,e)
return c8==h or(player~=nil and c8==player)
end
function F.newRecord(e,ek,now)
if ek~="push"and ek~="scout"then return end
local h=Heroes.GetLocal();local team=Entity.GetTeamNum(h)
if# S.paths==0 then F.paths()end
local u={ent=e,role=ek,lane=F.nearestLane(Entity.GetAbsOrigin(e)),dir=team==2 and 1 or-1,
status=ek=="push"and"Pushing lane"or"Scouting"}
if F.name(e)=="npc_dota_invoker_forged_spirit"then
local q=F.call(NPC.GetAbility,h,"invoker_quas");u.summonQuas=q and F.call(Ability.GetLevel,q)
end
if ek=="scout"then u.scoutReplan=true;u.scoutStep=0 end
S.units[e]=u;return u
end
function F.resolveEntity(v)
if type(v)=="number"then return F.call(Entity.Get,v)end
return v
end
function F.selected()
local p=Players.GetLocal();local Z=p and F.call(Player.GetSelectedUnits,p)
return type(Z)=="table"and Z or{}
end
function F.deselectAssigned(player,snapshot,gC)
local c7={};local seen={}
for _,v in ipairs(snapshot)do
local e=F.resolveEntity(v)
if not gC[e]and not seen[e]then
if not e or F.call(Entity.IsNPC,e)~=true then
F.log("SELECTION_WARNING","Cannot resolve retained selection; selection unchanged")
return false
end
seen[e]=true;c7[# c7+1]=e
end
end
if type(Player.ClearSelectedUnits)~="function"or(# c7>0 and type(Player.AddSelectedUnit)~="function")then
F.log("SELECTION_WARNING","Required selection API unavailable; task assigned but selection unchanged")
return false
end
local ok,result=pcall(Player.ClearSelectedUnits,player)
if not ok or result==false then F.log("SELECTION_WARNING","Clear selection failed: "..tostring(result));return false end
local fm=true
for _,e in ipairs(c7)do
local fi,value=pcall(Player.AddSelectedUnit,player,e)
if not fi or value==false then fm=false;F.log("SELECTION_WARNING","Restore selection failed: "..tostring(value))end
end
return fm
end
function F.assignSelected(ek,now)
if ek~="push"and ek~="scout"then return end
if F.call(Input.IsInputCaptured)==true then return end
local h=F.hero();local p=Players.GetLocal();local bl=p and F.call(Player.GetPlayerID,p)
if not h or not p then return end
local count=0;local seen={};local snapshot={}
for _,v in ipairs(F.selected())do snapshot[# snapshot+1]=v end
for _,v in ipairs(snapshot)do
local e=F.resolveEntity(v)
if not seen[e]and not(NX.familiarReservations and NX.familiarReservations[e])and F.owned(e,h,bl)then
seen[e]=true;F.newRecord(e,ek,now);count=count+1
F.log("ASSIGN",tostring(F.call(Entity.GetIndex,e)).." "..ek)
end
end
if count>0 then F.deselectAssigned(p,snapshot,seen)end
S.message=count>0 and string.format("%d selected units: %s",count,ek:upper())or"No eligible owned units selected"
end
function F.release(e,reason)
local ae=S.units[e];if not ae then return false end
S.units[e]=nil
if next(S.units)==nil then F.reset()end
S.message="Unit control released"
F.log("RELEASE",string.format("unit=%s role=%s reason=%s",tostring(F.call(Entity.GetIndex,e)),tostring(ae.role),tostring(reason or"collect")))
return true
end
local cf=1200
function F.enemyHeroNearby(hero,radius)
local heroPos=F.call(Entity.GetAbsOrigin,hero)
if not heroPos then return false end
local hZ=F.call(Heroes.GetAll)or{}
for _,e in pairs(hZ)do
if e and e~=hero and F.alive(e)and F.call(Entity.IsSameTeam,e,hero)~=true then
local pos=F.call(Entity.GetAbsOrigin,e)
if pos and F.dist(heroPos,pos)<=radius then return true end
end
end
return false
end
function F.manual(data)
if not ui.enable:Get()or not data then return end
if data.identifier and data.identifier~=""then return end
local player=Players.GetLocal()
if data.player and player and data.player~=player then return end
local U=Enum.UnitOrder
local iA={U.DOTA_UNIT_ORDER_MOVE_TO_POSITION,U.DOTA_UNIT_ORDER_MOVE_TO_TARGET,U.DOTA_UNIT_ORDER_ATTACK_MOVE,
U.DOTA_UNIT_ORDER_ATTACK_TARGET,U.DOTA_UNIT_ORDER_STOP,U.DOTA_UNIT_ORDER_HOLD_POSITION,
U.DOTA_UNIT_ORDER_CAST_POSITION,U.DOTA_UNIT_ORDER_CAST_TARGET,U.DOTA_UNIT_ORDER_CAST_TARGET_TREE,
U.DOTA_UNIT_ORDER_CAST_NO_TARGET,U.DOTA_UNIT_ORDER_CAST_TOGGLE,U.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO}
local dR=false;for _,k in pairs(iA)do if k~=nil and data.order==k then dR=true;break end end
if not dR then return end
local I=Enum.PlayerOrderIssuer
if I.DOTA_ORDER_ISSUER_HERO_ONLY~=nil and data.orderIssuer==I.DOTA_ORDER_ISSUER_HERO_ONLY then return end
local h=F.hero();local bl=player and F.call(Player.GetPlayerID,player);local seen={}
local list={};local iG=F.resolveEntity(data.npc)
if iG and F.call(Entity.IsNPC,iG)==true then list[1]=iG
elseif type(data.npc)=="table"then list=data.npc
elseif data.npc==nil and data.orderIssuer~=I.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY then list=F.selected()end
for _,v in pairs(list)do
local e=F.resolveEntity(v)
if not seen[e]and S.units[e]and F.owned(e,h,bl)then
seen[e]=true
F.release(e,"manual takeover")
end
end
end
local cg=0.12
local bX=0.8
local dd=5
local function cG(unit,hh)
local state=Enum and Enum.ModifierState
if not state then return true end
if F.call(NPC.HasState,unit,state.MODIFIER_STATE_INVULNERABLE)==true then return false end
if F.call(NPC.HasState,unit,state.MODIFIER_STATE_OUT_OF_GAME)==true then return false end
if F.call(NPC.HasState,unit,state.MODIFIER_STATE_UNTARGETABLE)==true then return false end
local key=hh and state.MODIFIER_STATE_UNTARGETABLE_SELF or state.MODIFIER_STATE_UNTARGETABLE_ALLIED
if key~=nil and F.call(NPC.HasState,unit,key)==true then return false end
return true
end
function F.alacrityCastRange(hero,ability)
local base=ability and F.call(Ability.GetCastRange,ability)or 0
if base<=0 then base=700 end
return base+(F.call(NPC.GetCastRangeBonus,hero)or 0)
end
function F.findAlacrityTarget(hero,ability)
local range=F.alacrityCastRange(hero,ability)
local heroPos=F.call(Entity.GetAbsOrigin,hero)
if not heroPos then return nil end
local best,a_
for e,u in pairs(S.units)do
if u.role=="push"and F.alive(e)and F.call(NPC.HasModifier,e,"modifier_invoker_alacrity")~=true then
local pos=F.call(Entity.GetAbsOrigin,e)
local d=pos and F.dist(heroPos,pos)
if d and d<=range and cG(e,false)then
if not a_ or d<a_ then best,a_=e,d end
end
end
end
return best
end
function F.getPreparedAlacrity(hero)
for index=3,4 do
local ability=F.call(NPC.GetAbilityByIndex,hero,index)
if ability and F.call(Ability.GetName,ability)=="invoker_alacrity"and F.call(Ability.IsHidden,ability)~=true then return ability end
end
return nil
end
function F.canCastAlacrity(hero,ability)
if not ability then return false end
if F.call(Ability.IsCastable,ability,F.call(NPC.GetMana,hero))~=true then return false end
local ready=F.call(Ability.CanBeExecuted,ability)
if ready~=nil and Enum and Enum.AbilityCastResult and Enum.AbilityCastResult.READY~=nil and ready~=Enum.AbilityCastResult.READY then return false end
return true
end
function F.alacrityRecipeMatches(hero)
local hv,dp,dl=0,0,0
local iF=F.call(NPC.GetModifiers,hero)or{}
for _,T in pairs(iF)do
local name=F.call(Modifier.GetName,T)
if name=="modifier_invoker_wex_instance"then hv=hv+1;dl=F.call(Modifier.GetStackCount,T)or dl
elseif name=="modifier_invoker_exort_instance"then dp=dp+1
elseif name=="modifier_invoker_quas_instance"then return false end
end
if hv+dp>0 then return dp==1 and(hv==2 or(hv==1 and dl==2))end
return nil
end
function F.getAlacrityRecipe(hero)
local hv=F.call(NPC.GetAbility,hero,"invoker_wex")
local dp=F.call(NPC.GetAbility,hero,"invoker_exort")
if hv and dp and(F.call(Ability.GetLevel,hv)or 0)>0 and(F.call(Ability.GetLevel,dp)or 0)>0 then
return{hv,hv,dp}
end
return nil
end
function F.clearAlacrity()
S.alacrity=nil
end
function F.invokeAlacrity(hero,bc,now)
local o=S.alacrity
local player=Players.GetLocal()
if not o or o.hero~=hero or not player then return false,"request or player unavailable"end
if not o.invokePlan then
if not F.canCastAlacrity(hero,bc)then return false,"Invoke unavailable"end
local eh=F.getAlacrityRecipe(hero)
if not eh then return false,"Wex or Exort unavailable"end
for _,iN in ipairs(eh)do if not F.canCastAlacrity(hero,iN)then return false,"orb unavailable"end end
o.invokePlan={eh[1],eh[2],eh[3],bc}
o.invokeIndex=1;o.orbNextAt=now
end
if now<o.orbNextAt then return true end
if o.orbLastAt and now-o.orbLastAt>1 then return false,"orb sequence interrupted"end
local ab=o.invokePlan[o.invokeIndex]
if not ab or not F.canCastAlacrity(hero,ab)then return false,"orb or Invoke no longer castable"end
local b4=F.call(Entity.GetAbsOrigin,hero)
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not b4 or not order or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false,"order API unavailable"end
local ok,result=pcall(Player.PrepareUnitOrders,player,order,nil,b4,ab,issuer,hero,false,false,true,false,C.tag,false)
if not ok or result==false then return false,"orb or Invoke order failed"end
o.orbLastAt=now;o.orbNextAt=now+cg
o.invokeIndex=o.invokeIndex+1
if o.invokeIndex># o.invokePlan then
o.invokePlan=nil;o.orbLastAt=nil;o.awaitInvokeUntil=now+2
F.log("ALACRITY","Invoke order sent; waiting for Alacrity")
end
return true
end
function F.castAlacrityOn(hero,ability,target,now)
local player=Players.GetLocal()
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
local b4=F.call(Entity.GetAbsOrigin,hero)
if not player or not order or not issuer or not b4 or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,order,target,b4,ability,issuer,hero,false,false,false,false,C.tag,false)
if not ok or result==false then F.log("ALACRITY","cast order failed");return false end
F.log("ALACRITY","cast order target="..tostring(F.call(Entity.GetIndex,target)))
return true
end
function F.alacrityTick(hero,now)
if not ui.enable:Get()or not ui.alacrity:Get()or NX.heroBusy()then F.clearAlacrity();return end
if not hero or not F.alive(hero)then F.clearAlacrity();return end
if F.call(NPC.GetUnitName,hero)~="npc_dota_hero_invoker"then F.clearAlacrity();return end
if F.call(NPC.IsStunned,hero)==true or F.call(NPC.IsSilenced,hero)==true or F.call(NPC.IsChannellingAbility,hero)==true then F.clearAlacrity();return end
if F.enemyHeroNearby(hero,cf)then F.clearAlacrity();return end
local o=S.alacrity
if o and o.hero~=hero then F.clearAlacrity();o=nil end
if not o then
if now<(S.alacrityRetryAfter or 0)then return end
local target=F.findAlacrityTarget(hero,F.getPreparedAlacrity(hero))
if not target then return end
o={hero=hero,target=target,nextAt=now,deadline=now+dd}
S.alacrity=o
F.log("ALACRITY","start target="..tostring(F.call(Entity.GetIndex,target)))
end
if now>=o.deadline then F.log("ALACRITY","timeout");F.clearAlacrity();return end
local target=o.target
if not target or not F.alive(target)or F.call(NPC.HasModifier,target,"modifier_invoker_alacrity")==true then F.clearAlacrity();return end
local prepared=F.getPreparedAlacrity(hero)
if not prepared then
local g3=F.call(NPC.GetAbility,hero,"invoker_alacrity")
if g3 and F.call(Ability.IsHidden,g3)==false then prepared=g3 end
end
if prepared then
o.invokePlan=nil;o.orbLastAt=nil;o.awaitInvokeUntil=nil
if not F.canCastAlacrity(hero,prepared)then return end
local gO=F.findAlacrityTarget(hero,prepared)
if gO then
o.target=gO;target=gO
if now>=(o.nextAt or 0)then
F.castAlacrityOn(hero,prepared,target,now)
o.nextAt=now+bX
end
else o.nextAt=now+0.5 end
return
end
local hidden=F.call(NPC.GetAbility,hero,"invoker_alacrity")
local hiddenCd=hidden and F.call(Ability.GetCooldown,hidden)
if type(hiddenCd)=="number"and hiddenCd==hiddenCd and hiddenCd>0 then
o.invokePlan=nil;o.orbLastAt=nil;o.awaitInvokeUntil=nil;return
end
if o.awaitInvokeUntil then
if now<=o.awaitInvokeUntil then return end
F.log("ALACRITY","Invoke not confirmed; retry deferred")
S.alacrityRetryAfter=now+3;F.clearAlacrity();return
end
if not F.findAlacrityTarget(hero,nil)then F.clearAlacrity();return end
local bc=F.call(NPC.GetAbility,hero,"invoker_invoke")
if not bc or(F.call(Ability.GetLevel,bc)or 0)<1 then return end
local cd=F.call(Ability.GetCooldown,bc)
if type(cd)=="number"and cd>0 then o.invokePlan=nil;o.orbLastAt=nil;return end
if now<(o.nextAt or 0)then return end
local ok,why=F.invokeAlacrity(hero,bc,now)
if not ok then
F.log("ALACRITY",tostring(why).."; retry deferred")
S.alacrityRetryAfter=now+3;F.clearAlacrity()
end
end
function F.hasManagedNear(hero,radius)
if next(S.units)==nil then return false end
local heroPos=F.call(Entity.GetAbsOrigin,hero)
if not heroPos then return false end
for e in pairs(S.units)do
if F.alive(e)then
local pos=F.call(Entity.GetAbsOrigin,e)
if pos and F.dist(heroPos,pos)<=radius then return true end
end
end
return false
end
function F.ownedNearby(hero,bl,radius)
local out={}
local heroPos=F.call(Entity.GetAbsOrigin,hero)
if not heroPos then return out end
local list=F.call(NPCs.GetAll)or{}
local seen={}
for _,e in pairs(list)do
if e and not seen[e]and F.owned(e,hero,bl)then
seen[e]=true
local pos=F.call(Entity.GetAbsOrigin,e)
if pos and F.dist(heroPos,pos)<=radius then out[# out+1]=e end
end
end
return out
end
function F.collectAndClear(hero,player,bl,now)
if now-(S.lastCollectAt or-10)<0.3 then return false end
local radius=ui.collectRadius:Get()
if not F.hasManagedNear(hero,radius)then
S.message="Collect: no managed unit within radius"
return false
end
local list=F.ownedNearby(hero,bl,radius)
if hero and F.alive(hero)then table.insert(list,1,hero)end
if# list==0 then
S.message="Collect: no owned units within radius"
return false
end
S.lastCollectAt=now
F.clearAlacrity()
local Z=0
if type(Player.ClearSelectedUnits)=="function"then
local ok,result=pcall(Player.ClearSelectedUnits,player)
if ok and result~=false then
for _,e in ipairs(list)do
if type(Player.AddSelectedUnit)=="function"then
local fi,value=pcall(Player.AddSelectedUnit,player,e)
if fi and value~=false then Z=Z+1 end
end
end
else
F.log("COLLECT_WARNING","Clear selection failed: "..tostring(result))
end
else
F.log("COLLECT_WARNING","Selection API unavailable; state still cleared")
end
local dK=0
for _ in pairs(S.units)do dK=dK+1 end
S.units={}
S.creepIntent={}
S.healthHistory={}
S.world=nil
S.nextScan=0
S.nextThink=0
S.scoutMotion=nil
S.scoutVisits={}
S.scoutJunctions={}
S.message=string.format("Collected %d nearby units; cleared %d Push/Scout states",Z,dK)
F.log("COLLECT",string.format("selected=%d cleared=%d radius=%d",Z,dK,radius))
return true
end
function F.canAutomate(u,now)
return u~=nil and S.units[u.ent]==u and(u.role=="push"or u.role=="scout")and F.alive(u.ent)
and F.call(NPC.IsChannellingAbility,u.ent)~=true
and F.call(NPC.HasModifier,u.ent,"modifier_teleporting")~=true
end
function F.scoutFormation(w,now)
local group={}
for e,u in pairs(S.units)do if u.role=="scout"and F.alive(e)then group[# group+1]=u end end
table.sort(group,function(a,b)return(F.call(Entity.GetIndex,a.ent)or 0)<(F.call(Entity.GetIndex,b.ent)or 0)end)
if not F.alive(w.hero)then for _,u in ipairs(group)do u.scoutGoal=nil end;return end
local hp=Entity.GetAbsOrigin(w.hero);local dx,dy=F.scoutHeading(w.hero,now)
for i,u in ipairs(group)do
if F.canAutomate(u,now)then
local count=# group
local fY=u.scoutReplan or not u.scoutGoal or not u.scoutAnchor
or F.dist(hp,u.scoutAnchor)>450 or u.scoutCount~=count
or(u.scoutArrivedAt and now-u.scoutArrivedAt>=(u.scoutWatchSeconds or 3))
or now>=(u.scoutExpires or 0)
if not fY and now>=(u.scoutSafetyAt or 0)then
u.scoutSafetyAt=now+0.5
fY=not F.scoutGoalSafe(u,u.scoutGoal,w)or F.dist(u.scoutGoal,hp)>C.scoutRadius
or(not u.scoutNoGoal and not F.scoutOffLane(u.scoutGoal,w))
end
if fY then
local goal,bk=F.pickScoutGoal(u,w,now,dx,dy,i,count)
u.scoutGoalInfo=bk;u.scoutWatchSeconds=bk and bk.elevated and(bk.junction and 7 or 5)or(bk and bk.junction and 6 or 3)
u.scoutStep=(u.scoutStep or 0)+1;u.scoutCount=count;u.scoutAnchor=F.copy(hp)
u.scoutArrivedAt=nil;u.scoutReplan=nil;u.scoutExpires=now+(goal and 20 or 2);u.scoutSafetyAt=now+0.5
if not goal then goal=F.scoutFallbackGoal(u,w,dx,dy)end
u.scoutNoGoal=goal==nil;u.scoutGoal=goal or F.copy(Entity.GetAbsOrigin(u.ent))
u.scoutProgressPos=F.copy(Entity.GetAbsOrigin(u.ent));u.scoutProgressAt=now
F.log("SCOUT_WAYPOINT",tostring(F.call(Entity.GetIndex,u.ent)).." radius="..F.dist(hp,u.scoutGoal))
end
end
end
end
function F.scoutUpdate(u,w,now)
if not F.canAutomate(u,now)then return end
if u.role~="scout"then return end
local hp=F.alive(w.hero)and Entity.GetAbsOrigin(w.hero)
local pos=Entity.GetAbsOrigin(u.ent)
if hp and F.dist(pos,hp)>C.scoutRadius+100 then
u.scoutReplan=true
local dx,dy=pos.x-hp.x,pos.y-hp.y;local d=math.max(1,math.sqrt(dx*dx+dy*dy))
local goal=F.ground(Vector(hp.x+dx/d*1800,hp.y+dy/d*1800,hp.z))
if F.scoutGoalSafe(u,goal,w)then u.status="Scout: return inside hero2500";F.move(u,goal,now,false)end
return
end
F.scoutThink(u,w,now)
end
function F.reset(reason)
if reason then
for e,ae in pairs(S.units)do
F.log("RESET",string.format("unit=%s role=%s reason=%s",tostring(F.call(Entity.GetIndex,e)),tostring(ae.role),reason))
end
end
S.units={};S.creepIntent={};S.healthHistory={};S.scoutMotion=nil;S.scoutVisits={};S.scoutJunctions={}
S.world=nil;S.paths={};S.towers={};S.buildings={};S.livePaths=nil;S.fallback=nil
S.nextScan=0;S.nextThink=0;S.released=false;S.hero=nil;S.alacrity=nil;S.alacrityRetryAfter=nil;S.message="Ready: select units, assign Push or Scout"
end
function F.update()
if not Engine.IsInGame()then F.reset("left match");return end
if not ui.enable:Get()then
if next(S.units)then F.reset("module disabled")end
return
end
local h=F.hero();local player=Players.GetLocal();if not h or not player then return end
if S.hero and S.hero~=h then F.reset("local hero changed")end;S.hero=h
local now=F.now();local bl=F.call(Player.GetPlayerID,player)
for e in pairs(S.units)do
if not F.owned(e,h,bl)then
local reason=string.format("eligibility lost alive=%s dormant=%s control=%s",tostring(F.call(Entity.IsAlive,e)),tostring(F.call(Entity.IsDormant,e)),tostring(F.call(Entity.IsControllableByPlayer,e,bl)))
F.release(e,reason)
end
end
if F.call(Input.IsInputCaptured)==true then return end
local dL=F.call(ui.collect.IsPressed,ui.collect)==true
if dL and F.collectAndClear(h,player,bl,now)then return end
local il=F.call(ui.push.IsPressed,ui.push)==true
local iq=F.call(ui.scout.IsPressed,ui.scout)==true
if il~=iq then F.assignSelected(il and"push"or"scout",now)end
if next(S.units)==nil then S.world=nil;return end
if# S.paths==0 then F.paths()end
if now>=S.nextScan or not S.world then S.nextScan=now+C.scan;F.scan(now)end
if not S.world then return end
F.observeLaneHealth(S.world,now)
if now<S.nextThink then return end;S.nextThink=now+C.think
F.scoutFormation(S.world,now)
F.alacrityTick(h,now)
for _,u in pairs(S.units)do
if F.canAutomate(u,now)then
if u.role=="push"then F.think(u,S.world,now)
elseif u.role=="scout"then F.scoutUpdate(u,S.world,now)end
end
end
end
function script.OnEntityDestroy(e)
S.units[e]=nil
if next(S.units)==nil then F.reset("entity destroyed")end
if S.alacrity and S.alacrity.target==e then F.clearAlacrity()end
end
ui.enable:SetCallback(function()if not ui.enable:Get()then F.reset("module disabled")end end)
script.__unitController={F=F,S=S,C=C,ui=ui}
script.__nexusStatus=function()return S.message end
script.__nexusLogSnapshot=function()F.exportLog();return S.logSnapshot end
return script
end)
NX.add("cursor","Cursor Cast","Self-cast toward your mouse.","v1.0-suite",function(Menu,Input)
local bj={}
local group=Menu.Create("Items","Item List","Cursor Cast"):Create("Main")
local ui={}
ui.enabled=group:Switch("Enable",true)
ui.force=group:Switch("Force Staff and Upgrades",true)
ui.force:ToolTip("Face the cursor before self-casting Force Staff, Hurricane Pike or Caduceus. Casts on other units are unchanged.")
ui.cookie=group:Switch("Snapfire: Firesnap Cookie",true)
ui.cookie:ToolTip("Face the cursor before self-casting Firesnap Cookie. Casts on other units are unchanged.")
local dI={item_force_staff="force",item_hurricane_pike="force",item_caduceus="force",snapfire_firesnap_cookie="cookie"}
local N,a9=nil,false
local function a0()N=nil end
local function valid(ent)
return ent~=nil and type(ent)~="number"and not Entity.IsDormant(ent)
end
local function time()return GlobalVars.GetCurTime()end
local function dW(me)
return NPC.IsChannellingAbility(me)or NPC.HasModifier(me,"modifier_teleporting")
end
local function enabled(ability)
local gM=dI[Ability.GetName(ability)]
return ui.enabled:Get()and((gM=="force"and ui.force:Get())or(gM=="cookie"and ui.cookie:Get()))
end
local function order(player,me,kind,target,pos,ability,im)
a9=true
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,target,pos,ability,Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY,me,im)
a9=false
if not ok or result==false then error("Cursor Cast order submission failed: "..tostring(result))end
end
local function begin(ay)
if a9 then return true end
if not ui.enabled:Get()then a0();return true end
if not ay then return true end
if N and(not ay.identifier or ay.identifier=="")and
(not ay.npc or ay.npc==N.hero or ay.npc==Entity.GetIndex(N.hero))and
(ay.order==Enum.UnitOrder.DOTA_UNIT_ORDER_STOP or ay.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or ay.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION)then
a0();return true
end
if ay.order~=Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET then return true end
if not valid(ay.ability)or not enabled(ay.ability)then return true end
local me=Heroes.GetLocal()
if not valid(me)or not Entity.IsAlive(me)then return true end
if ay.npc and ay.npc~=me and ay.npc~=Entity.GetIndex(me)then return true end
local target=ay.target
local f_=(target==me)or(type(target)=="number"and target==Entity.GetIndex(me))
if not f_ then return true end
if not Ability.IsCastable(ay.ability,NPC.GetMana(me))then return true end
if dW(me)then a0();return false end
local player=Players.GetLocal();local ci=Input.GetWorldCursorPos()
if not player or not ci then a0();return true end
N={hero=me,ability=ay.ability,pos=Vector(ci.x,ci.y,ci.z),deadline=time()+0.5}
if not NPC.IsStunned(me)then
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,nil,Vector(0,0,0),nil,false)
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION,nil,N.pos,nil,false)
end
return false
end
function bj.OnPrepareUnitOrders(ay)
local ok,result=pcall(begin,ay)
if not ok then a0();a9=false;return true end
return result
end
local function h5()
if not N then return end
local p=N
if not ui.enabled:Get()or not valid(p.ability)or not enabled(p.ability)then a0();return end
local me=Heroes.GetLocal()
if me~=p.hero or not valid(me)or not Entity.IsAlive(me)then a0();return end
if dW(me)then a0();return end
if NPC.IsStunned(me)then p.deadline=time()+0.5;return end
if time()>p.deadline or not Ability.IsCastable(p.ability,NPC.GetMana(me))then a0();return end
local player=Players.GetLocal();local b4=Entity.GetAbsOrigin(me);local bV=Entity.GetRotation(me)
local eO=Input.GetWorldCursorPos()
if not player or not b4 or not bV or not eO then return end
local dx,dy=eO.x-p.pos.x,eO.y-p.pos.y
if dx*dx+dy*dy>900 then
p.pos=Vector(eO.x,eO.y,eO.z)
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION,nil,p.pos,nil,false)
end
local f=bV:GetForward();if not f then return end
local fx,fy=f.x,f.y;local tx,ty=p.pos.x-b4.x,p.pos.y-b4.y
local fl=math.sqrt(fx*fx+fy*fy);local tl=math.sqrt(tx*tx+ty*ty)
if fl<0.0001 then return end
local iM=tl<1 and 1 or(fx*tx+fy*ty)/(fl*tl)
if iM>0.96 then
local ability=p.ability
a0()
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,nil,Vector(0,0,0),nil,false)
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET,me,Vector(0,0,0),ability,true)
end
end
function bj.OnUpdate()
local ok,err=pcall(h5)
if not ok then a0();a9=false;if Log and Log.Write then pcall(Log.Write,"[Cursor Cast] "..tostring(err))end end
end
function bj.OnGameEnd()a0();a9=false end
ui.enabled:SetCallback(function()if not ui.enabled:Get()then a0()end end)
ui.force:SetCallback(function()if N and not enabled(N.ability)then a0()end end)
ui.cookie:SetCallback(function()if N and not enabled(N.ability)then a0()end end)
return bj
end)
NX.sidebar={selected=read("sidebar_selected","heroes"),enabled={},drawn=false,armed=false,wasOpen=false,firstOpen=false,eatMouse=false,mode="navigation",imageHandles={},imageSources={},frameCalls=0,paintCalls=0}
NX.categoryDefs={
{id="heroes",label="Heroes",entry="icewall",section="Hero List",fallback="H"},
{id="equipment",label="Items",entry="armlet",section="Item List",fallback="I"},
{id="courier",label="Courier",entry="courier",section="Courier List",fallback="C"},
{id="units",label="Units",entry="units",section="Unit List",fallback="U"}
}
local function cI(id)
for i,c in ipairs(NX.categoryDefs)do if c.id==id then return c,i end end
end
if not cI(NX.sidebar.selected)then NX.sidebar.selected="heroes"end
local dn=false
for _,c in ipairs(NX.categoryDefs)do NX.sidebar.enabled[c.id]=read("sidebar_filter/"..c.id,"1")~="0";if NX.sidebar.enabled[c.id]then dn=true end end
if not dn then NX.sidebar.enabled.heroes=true;write("sidebar_filter/heroes","1")end
function NX.loadSidebarImages()
for _,c in ipairs(NX.categoryDefs)do
local handle,X=NX.gameImage(c.id)
NX.sidebar.imageHandles[c.id]=handle;NX.sidebar.imageSources[c.id]=X
end
end
local function aU(handle)
if not handle then return false end
local ok,result=pcall(function()if type(handle.Visible)~="function"then return false end;handle:Visible(true);return true end)
return ok and result==true
end
function NX.detectSidebarFiltering()
local fH,aS=true,true
for _,c in ipairs(NX.categoryDefs)do
if not aU(NX.sections[c.id])then fH=false end
if not aU(NX.entries[c.entry])then aS=false end
if c.id=="equipment"and not aU(NX.entries.cursor)then aS=false end
if c.id=="heroes"and not aU(NX.entries.visage)then aS=false end
end
NX.sidebar.mode=fH and"sections"or aS and"entries"or"navigation"
if NX.sidebar.mode=="navigation"then
ao(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_MODE=navigation; native section/list-entry Visible is unavailable. Category icons OPEN entries; they do not hide the list.")
else ao(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_MODE="..NX.sidebar.mode.."; native sidebar visibility setters accepted the capability probe (visual result still needs host verification).")end
end
function NX.restoreSidebar()
for _,c in ipairs(NX.categoryDefs)do
pcall(function()NX.sections[c.id]:Visible(true)end)
pcall(function()NX.entries[c.entry]:Visible(true)end)
if c.id=="equipment"then pcall(function()NX.entries.cursor:Visible(true)end)end
if c.id=="heroes"then pcall(function()NX.entries.visage:Visible(true)end)end
end
end
function NX.applySidebarFilters()
if NX.sidebar.mode=="navigation"then return false end
local ok=true
for _,c in ipairs(NX.categoryDefs)do
local handle=NX.sidebar.mode=="sections"and NX.sections[c.id]or NX.entries[c.entry]
local fd=pcall(function()handle:Visible(NX.sidebar.enabled[c.id])end)
if not fd then ok=false end
if NX.sidebar.mode=="entries"and c.id=="heroes"then
if not pcall(function()NX.entries.visage:Visible(NX.sidebar.enabled.heroes)end)then ok=false end
end
if NX.sidebar.mode=="entries"and c.id=="equipment"then
if not pcall(function()NX.entries.cursor:Visible(NX.sidebar.enabled.equipment)end)then ok=false end
end
end
if not ok then NX.restoreSidebar();NX.sidebar.mode="navigation";ao(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_FILTER failed; requested all native entries visible and switched to navigation mode.")end
return ok
end
function NX.openSidebarCategory(id,A)
local c=cI(id);if not c then return false end
if NX.sidebar.opening then return true end
NX.sidebar.opening=true
if NX.sidebar.mode~="navigation"and not NX.sidebar.enabled[id]then NX.sidebar.enabled[id]=true;write("sidebar_filter/"..id,"1");NX.applySidebarFilters()end
local target=NX.sidebarDefaultTabs[id]
if id=="heroes"and ao(Engine and Engine.IsInGame)==true then
local hero=ao(Heroes and Heroes.GetLocal)
local name=hero and ao(NPC and NPC.GetUnitName,hero)
local f5={npc_dota_hero_invoker="icewall/Main Settings",npc_dota_hero_visage="visage/Main Settings"}
if f5[name]then target=NX.tabs[f5[name]]or target end
end
local ok,err=pcall(function()assert(target,"missing native category tab");target:Open()end)
if not ok then NX.sidebar.opening=false;NX.sidebar.armed=false;ao(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_OPEN error="..tostring(err));return false end
NX.sidebar.selected=id;NX.sidebar.armed=true;NX.sidebar.railPending=false;write("sidebar_selected",id)
for _,item in ipairs(NX.heroSidebarItems or{})do if NX.tabs[item.tab]==target then NX.sidebar.focusedEntry=item.id;break end end
NX.sidebar.opening=false
return true
end
function NX.clickSidebarCategory(id)
local c=cI(id);if not c then return false end
if NX.sidebar.mode=="navigation"then return NX.openSidebarCategory(id,"footer-navigation")end
local b2=0;for _,other in ipairs(NX.categoryDefs)do if NX.sidebar.enabled[other.id]then b2=b2+1 end end
if NX.sidebar.enabled[id]and b2<=1 then return NX.openSidebarCategory(id,"keep-last-category")end
NX.sidebar.enabled[id]=not NX.sidebar.enabled[id];write("sidebar_filter/"..id,NX.sidebar.enabled[id]and"1"or"0")
if not NX.applySidebarFilters()then return NX.openSidebarCategory(id,"filter-fallback")end
if NX.sidebar.enabled[id]then return NX.openSidebarCategory(id,"footer-filter")end
if NX.sidebar.selected==id then
for _,other in ipairs(NX.categoryDefs)do if NX.sidebar.enabled[other.id]then return NX.openSidebarCategory(other.id,"remaining-filter")end end
end
return true
end
function NX.sidebarGeometry()
local p=ao(ar.Pos);local z=ao(ar.Size)
if not p or not z then return nil end
local ok,x,y,w,h=pcall(function()return p.x,p.y,z.x,z.y end)
if not ok or type(x)~="number"or type(y)~="number"or type(w)~="number"or type(h)~="number"then return nil end
local scale=ao(ar.Scale);scale=type(scale)=="number"and scale/100 or 1;scale=math.max(.5,math.min(3,scale))
if w<240*scale or h<120*scale then return nil end
return{x=x+62*scale,y=y+h-44*scale,w=146*scale,h=32*scale,s=scale,mx=x,my=y,mw=w,mh=h}
end
local function dY()
local a,b=ao(bs and bs.GetCursorPos)
if type(a)=="number"then return a,b or-99999 end
if a then local ok,x,y=pcall(function()return a.x,a.y end);if ok then return x,y end end
return-99999,-99999
end
local function gU(x,y,r)return x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h end
function NX.disarmSidebar()NX.sidebar.armed=false;NX.sidebar.drawn=false;NX.sidebar.customDrawn=false end
local function fR()
if NX.sidebar.font then return NX.sidebar.font end
local iB=Enum.FontCreate and Enum.FontCreate.FONTFLAG_ANTIALIAS or 0
local d2=ao(Render.LoadFont,"Inter",iB,500)
if type(d2)=="number"and d2<=0 then d2=nil end
NX.sidebar.font=d2;return d2
end
local function text(d2,size,iO,x,y,color)if d2 then Render.Text(d2,size,iO,Vec2(x,y),color)end end
NX.heroSidebarItems={
{id="icewall",label="Invoker",category="heroes",tab="icewall/Main Settings",image="heroes",hero="npc_dota_hero_invoker"},
{id="visage",label="Visage",category="heroes",tab="visage/Main Settings",image="visage",hero="npc_dota_hero_visage"},
{id="armlet",label="Armlet & Saba...",category="equipment",tab="armlet/Main Settings",image="equipment"},
{id="cursor",label="Cursor Cast",category="equipment",tab="cursor/Main Settings",image="cursor"},
{id="courier",label="Courier Gem",category="courier",tab="courier/Main Settings",image="courier"},
{id="units",label="Unit Controller",category="units",tab="units/Main Settings",image="units"}
}
function NX.activeHeroSidebarItem()
if ao(Engine and Engine.IsInGame)~=true then return nil end
local hero=ao(Heroes and Heroes.GetLocal);local name=hero and ao(NPC and NPC.GetUnitName,hero)
for _,item in ipairs(NX.heroSidebarItems)do if item.hero and item.hero==name then return item end end
end
function NX.openHeroSidebarItem(item)
local f=NX.sidebar;local target=item and NX.tabs[item.tab]
if not item or not target then return false end
if f.mode~="navigation"and not f.enabled[item.category]then
f.enabled[item.category]=true;write("sidebar_filter/"..item.category,"1");NX.applySidebarFilters()
end
local ok,err=pcall(function()target:Open()end)
if not ok then NX.error(nil,"custom-sidebar-open",err);return false end
f.selected=item.category;f.focusedEntry=item.id;f.armed=true;f.railPending=false;write("sidebar_selected",item.category)
return true
end
NX.heroDock={enabled=read("hero_dock_enabled","1")~="0",drawn=false,eatMouse=false}
function NX.heroDockGeometry(g)
local screen=ao(Render and Render.ScreenSize)
local sw,sh
if screen then pcall(function()sw,sh=screen.x,screen.y end)end
if type(sw)~="number"or type(sh)~="number"or sw<=0 or sh<=0 then return nil end
local s=g.s;local w,h,gap=158*s,30*s,5*s
if w>sw or h>sh then return nil end
local x=math.max(0,math.min(sw-w,g.mx+50*s))
local y=g.my-h-gap
if y>=0 then return{x=x,y=y,w=w,h=h,where="above"}end
x=g.mx+g.mw+gap;y=math.max(0,math.min(sh-h,g.my+12*s))
if x>=0 and x+w<=sw then return{x=x,y=y,w=w,h=h,where="right"}end
x=g.mx-gap-w
if x>=0 and x+w<=sw then return{x=x,y=y,w=w,h=h,where="left"}end
x=math.max(0,math.min(sw-w,g.mx+50*s));y=g.my+g.mh+gap
if y>=0 and y+h<=sh then return{x=x,y=y,w=w,h=h,where="below"}end
end
function NX.drawHeroDock()
local d=NX.heroDock;d.drawn=false;d.rect=nil;d.item=nil
if not d.enabled or ao(ar.Opened)~=true then return end
local item=NX.activeHeroSidebarItem();local g=NX.sidebarGeometry();local d2=fR()
if not item or not g or not d2 or type(Render.FilledRect)~="function"or type(Render.Text)~="function"then return end
local r=NX.heroDockGeometry(g);if not r then return end
local mx,my=dY();local ii=gU(mx,my,r);local scale=g.s
local screen=ao(Render.ScreenSize);local clipped=false
ao(Render.ResetGlobalAlpha)
if screen and type(Render.PushClip)=="function"then clipped=pcall(Render.PushClip,Vec2(0,0),screen,false)end
local ok,err=pcall(function()
Render.FilledRect(Vec2(r.x,r.y),Vec2(r.x+r.w,r.y+r.h),ii and Color(62,50,51,255)or Color(29,31,34,255),4*scale)
Render.FilledRect(Vec2(r.x,r.y+4*scale),Vec2(r.x+3*scale,r.y+r.h-4*scale),Color(236,75,80,255))
local hy=NX.gameImage(item.image)
if hy and type(Render.Image)=="function"then Render.Image(hy,Vec2(r.x+8*scale,r.y+5*scale),Vec2(20*scale,20*scale),Color(255,255,255,255))end
text(d2,13*scale,"Suite · "..item.label,r.x+34*scale,r.y+6*scale,Color(238,238,240,255))
end)
if clipped then ao(Render.PopClip)end
ao(Render.ResetGlobalAlpha)
if not ok then NX.error(nil,"hero-dock-draw",err);return end
d.rect=r;d.item=item;d.menu={x=g.mx,y=g.my,w=g.mw,h=g.mh,s=g.s};d.drawn=true
end
function NX.heroDockKey(data)
if not data then return true end
local d=NX.heroDock;local E=Enum.EKeyEvent or{}
if data.key~=BC.KEY_MOUSE1 then return true end
local down=data.event==E.EKeyEvent_KEY_DOWN;local up=data.event==E.EKeyEvent_KEY_UP
if up and d.eatMouse then d.eatMouse=false;return false end
if not down or not d.enabled or not d.drawn or ao(ar.Opened)~=true then return true end
local item=NX.activeHeroSidebarItem();local g=NX.sidebarGeometry();local old=d.menu
if not item or not d.item or item.id~=d.item.id or not g or not old then return true end
if math.abs(g.mx-old.x)>1 or math.abs(g.my-old.y)>1 or math.abs(g.mw-old.w)>1 or math.abs(g.mh-old.h)>1 or math.abs(g.s-old.s)>0.001 then return true end
local x,y=dY();if not gU(x,y,d.rect)then return true end
if NX.openHeroSidebarItem(item)then d.eatMouse=true;return false end
return true
end
function NX.sidebarFrame()
local f=NX.sidebar;f.frameCalls=f.frameCalls+1;f.drawn=false;f.customDrawn=false
local h2=ao(ar.Opened)==true
if not h2 then f.wasOpen=false;return end
if not f.wasOpen then
if not f.firstOpen or(f.armed and not f.railPending)then NX.openSidebarCategory(f.selected,"menu-open")end
f.firstOpen=true
end
f.wasOpen=true
if NX.rootSelectionGetter then
local Z=ao(NX.rootSelectionGetter,NX.rootNative)
if type(Z)=="boolean"then
if Z then f.armed=true;f.railPending=false else NX.disarmSidebar()end
end
end
end
function NX.sidebarKey(data)
if not data or data.key~=BC.KEY_MOUSE1 then return true end
local E=Enum.EKeyEvent or{};local f=NX.sidebar
if data.event~=E.EKeyEvent_KEY_DOWN or ao(ar.Opened)~=true or not f.armed then return true end
local g=NX.sidebarGeometry();if not g then return true end
local x,y=dY()
if x>=g.mx and x<g.mx+48*g.s and y>=g.my and y<g.my+g.mh then
f.railPending=true;f.drawn=false;f.customDrawn=false
end
return true
end
function NX.initializeSidebar()
NX.sidebarDefaultTabs={heroes=NX.tabs["icewall/Main Settings"],equipment=NX.tabs["armlet/Main Settings"],courier=NX.tabs["courier/Main Settings"],units=NX.tabs["units/Main Settings"]}
NX.loadSidebarImages();NX.detectSidebarFiltering();NX.applySidebarFilters()
local c8=ao(NX.entries.icewall.Parent,NX.entries.icewall);c8=c8 and ao(c8.Parent,c8)
NX.rootNative=c8
if c8 then
local good,cO=pcall(function()return c8.IsSelected end)
if good and type(cO)=="function"and type(ao(cO,c8))=="boolean"then NX.rootSelectionGetter=cO;NX.rootSelectionGetterName="IsSelected"end
end
local ok,err=pcall(function()
local bQ=ar.Create("Scripts","Scripts","Assistant Suite")
local handle,X=NX.gameImage("equipment");bQ:Image(X)
local c1=bQ:Create("Navigation"):Create("Open Module",Enum.GroupSide.Left);NX.launcher=c1
for _,c in ipairs(NX.categoryDefs)do local id=c.id;c1:Button(c.label,function()NX.openSidebarCategory(id,"launcher")end)end
local state=c1:Input("Hero Dock",NX.heroDock.enabled and"On"or"Off")
c1:Button("Toggle Hero Dock",function()
NX.heroDock.enabled=not NX.heroDock.enabled;write("hero_dock_enabled",NX.heroDock.enabled and"1"or"0")
NX.heroDock.drawn=false;state:Set(NX.heroDock.enabled and"On"or"Off")
end)
end)
if not ok then ao(Log and Log.Write,"[DOTA2 Assistant Suite] LAUNCHER_ERROR "..tostring(err))end
end
function NX.initializeInvokerLogs()
local tab=NX.entries.icewall:Create("Logs");NX.tabs["icewall/Logs"]=tab
local group=tab:Create("Ice Wall Assist",Enum.GroupSide.Left)
local L={pages={},page=1};NX.invokerLogs=L
local function hH(gG)
if# L.pages==0 then L.status:Set("Click Export Ice Wall Log first");return end
L.page=math.max(1,math.min(# L.pages,L.page+(gG or 0)))
local text=string.format("INVOKER_LOG PAGE %d/%d | ",L.page,# L.pages)..L.pages[L.page]
L.text:Set(text)
L.status:Set(string.format("Page %d/%d | Ctrl+A, Ctrl+C%s",L.page,# L.pages,L.text:Get()==text and""or" | TRUNCATED: use INVOKER_LOG_BEGIN..END in framework log"))
end
local function hR(dG,size)
local g7={};local i=1
while i<=# dG do
local bJ=math.min(# dG,i+size-1)
while bJ<# dG and bJ>=i and dG:byte(bJ+1)>=128 and dG:byte(bJ+1)<192 do bJ=bJ-1 end
if bJ<i then bJ=math.min(# dG,i+size-1)end
g7[# g7+1]=dG:sub(i,bJ);i=bJ+1
end
return g7
end
function L.export()
local rows={"INVOKER_LOG_BEGIN suite="..NX.version}
for _,page in ipairs(NX.modules)do
if page.id=="icewall"then
rows[# rows+1]="--- "..page.title.." ---"
local ok,text=pcall(page.module.__nexusLogSnapshot)
rows[# rows+1]=ok and tostring(text)or("SNAPSHOT_ERROR: "..tostring(text))
end
end
rows[# rows+1]="INVOKER_LOG_END"
L.snapshot=table.concat(rows,"\n")
local fB=hR(L.snapshot,1500)
for i,be in ipairs(fB)do ao(Log and Log.Write,string.format("[Invoker Logs] PART %d/%d | ",i,# fB)..be)end
local size=2000
repeat
L.pages=hR(L.snapshot,size);local gA=true
for i,be in ipairs(L.pages)do
local text=string.format("INVOKER_LOG PAGE %d/%d | ",i,# L.pages)..be
L.text:Set(text);if L.text:Get()~=text then gA=false;break end
end
if gA or size<=32 then break end
size=math.max(32,math.floor(size/2))
until false
L.page=1;hH(0)
end
group:Button("Export Ice Wall Log",function()local ok,err=pcall(L.export);if not ok then L.status:Set("Export failed: "..tostring(err));NX.error(nil,"invoker-log-export",err)end end)
L.status=group:Input("Log Page / Copy Instructions","Click Export Ice Wall Log")
L.text=group:Input("Exported Invoker Log (Ctrl+A, Ctrl+C)","")
group:Button("Previous Log Page",function()hH(-1)end)
group:Button("Next Log Page",function()hH(1)end)
L.show=hH
end
local script={}
local function bP(name,...)
if not NX.initializedAll and name~="OnGameEnd"then return true end
local ix=false
for _,page in ipairs(NX.modules)do
local fn=page.module[name]
if type(fn)=="function"and name:sub(1,7)~="__nexus"then
local ok,value=bc(page,name,fn,...)
if ok and value==false then ix=true;if name=="OnPrepareUnitOrders"or name=="OnKeyEvent"then break end end
end
end
return not ix
end
local d0={}
for _,page in ipairs(NX.modules)do for name,fn in pairs(page.module)do if type(fn)=="function"and name:match("^On")then d0[name]=true end end end
for name in pairs(d0)do local event=name;script[event]=function(...)return bP(event,...)end end
function script.OnFrame()
NX.pollNative()
local ok,err=pcall(NX.sidebarFrame);if not ok then NX.disarmSidebar();NX.error(nil,"stock-sidebar-frame",err)end
local fP,hw=pcall(NX.drawHeroDock);if not fP then NX.heroDock.drawn=false;NX.error(nil,"hero-dock-frame",hw)end
return bP("OnFrame")
end
function script.OnUpdate()NX.pollNative();return bP("OnUpdate")end
function script.OnDraw(...)return bP("OnDraw",...)end
function script.OnKeyEvent(data)
local fP,eM=pcall(NX.heroDockKey,data)
if not fP then NX.error(nil,"hero-dock-input",eM)elseif eM==false then return false end
local ok,value=pcall(NX.sidebarKey,data)
if not ok then NX.error(nil,"category-input",value)elseif value==false then return false end
return bP("OnKeyEvent",data)
end
function script.OnGameEnd(...)return bP("OnGameEnd",...)end
NX.refreshLanguage()
NX.initializeInvokerLogs()
NX.initializeSidebar()
NX.initializedAll=(# NX.modules==6)
ao(Log and Log.Write,"[DOTA2 Assistant Suite] 2.2.22 initialized: "..# NX.modules.."/6 modules, "..# NX.controls.." module settings/actions; generic Unit Controller; Ice Wall logs; Cursor Cast supports Caduceus; no suite master. Sidebar mode="..NX.sidebar.mode..".")
script.__nexus=NX
return script
