local NX={version="2.1.6",name="DOTA2 · Assistant Suite",pages={},modules={},errors={},controls={},lang="en"}
local HOST_MENU,HOST_INPUT=Menu,Input
local BC=Enum.ButtonCode
local CFG="nexus_suite_v1"
local function safe(fn,...)if type(fn)~="function"then return nil end;local ok,a,b,c=pcall(fn,...);if ok then return a,b,c end end
local function read(k,d)local v=safe(Config and Config.ReadString,CFG,k,d);return type(v)=="string"and v or d end
local function write(k,v)safe(Config and Config.WriteString,CFG,k,tostring(v))end
NX.lang="en"
local function now()return safe(GlobalVars and GlobalVars.GetRealTime)or os.clock()end
function NX.error(page,where,err)
local msg=tostring(err);local key=(page and page.id or"ui")..where..msg
if NX.lastErrorKey~=key or now()-(NX.lastErrorAt or 0)>5 then
NX.lastErrorKey=key;NX.lastErrorAt=now();NX.errors[# NX.errors+1]={module=page and page.title or"DOTA2 · Assistant Suite",where=where,message=msg}
if# NX.errors>32 then table.remove(NX.errors,1)end
safe(Log and Log.Write,"[DOTA2 Assistant Suite] "..(page and page.id or"ui").." / "..where..": "..msg)
end
if page then page.lastError=where..": "..msg end
end
local function invoke(page,where,fn,...)
local ok,a,b=pcall(fn,...);if not ok then NX.error(page,where,a);return false,nil end;return true,a,b
end
local EN_ITEMS={item_magic_stick="Magic Stick",item_magic_wand="Magic Wand",item_holy_locket="Holy Locket",item_faerie_fire="Faerie Fire",item_famango="Famango",item_great_famango="Great Famango",item_greater_famango="Greater Famango",item_mekansm="Mekansm",item_guardian_greaves="Guardian Greaves",item_cheese="Cheese",item_pavise="Pavise",item_solar_crest="Solar Crest",item_glimmer_cape="Glimmer Cape",item_crimson_guard="Crimson Guard",item_pipe="Pipe of Insight",item_ash_legion_shield="Ash Legion Shield",item_manta="Manta Style",item_bottle="Bottle / Illusion",chaos_knight_phantasm="Chaos Knight / Phantasm",naga_siren_mirror_image="Naga Siren / Mirror Image",phantom_lancer_doppelwalk="Phantom Lancer / Doppelganger",terrorblade_conjure_image="Terrorblade / Conjure Image",spectre_haunt="Spectre / Haunt"}
function NX.t(en)en=tostring(en or"");return EN_ITEMS[en]or en end
function NX.L(_,en)return en end
function NX.save(c)
if c.kind=="button"or c.kind=="input"or c.transient then return end
local v
if c.kind=="multi"then local out={};for i,it in ipairs(c.items)do out[i]=c.value[it.id]and"1"or"0"end;v=table.concat(out,"")
elseif c.kind=="switch"then v=c.value and"1"or"0"else v=tostring(c.value)end
write(c.id,v)
end
local Methods={}
function Methods:Set(value)
if self.kind=="button"then return self end
if self.kind=="switch"then value=value==true
elseif self.kind=="slider"then value=math.max(self.min,math.min(self.max,tonumber(value)or self.min));if self.integer then value=math.floor(value+0.5)end
elseif self.kind=="combo"then value=math.max(0,math.min(math.max(0,# self.items-1),tonumber(value)or 0))
elseif self.kind=="input"then value=tostring(value or"")
elseif self.kind=="multi"and type(value)~="table"then return self end
local changed=self.value~=value;self.value=value
if changed then NX.save(self);if NX.syncNative and not self.acceptNative then NX.syncNative(self)end;self.acceptNative=nil;if self.callback and not self.inCallback then self.inCallback=true;invoke(self.page,"setting:"..self.label,self.callback,self);self.inCallback=false end end
return self
end
function Methods:SetCallback(fn,immediate)self.callback=fn;if immediate and fn then invoke(self.page,"init:"..self.label,fn,self)end;return self end
function Methods:Name(v)if v then self.display=v;return self end;return self.display or self.label end
function Methods:Type()return self.kind end
function Methods:List()return self.items end
function Methods:Parent()return self.parent or self end
local function node(page,path,label,parent)return setmetatable({page=page,path=path,label=label,parent=parent,visible=true},{__index=Methods})end
local function control(parent,kind,label,default,opts)
local p=parent.page;local id=p.id.."/"..parent.path.."/"..label
local c=node(p,parent.path,label,parent);c.id=id;c.kind=kind;c.group=parent.label;c.value=default
if opts then for k,v in pairs(opts)do c[k]=v end end
local saved=read(id,"");c.hasSaved=saved~=""
if kind=="multi"then
c.items={};c.value={}
for i,it in ipairs(opts.entries or{})do local key=type(it)=="table"and it[1]or it;local checked=type(it)=="table"and it[3]~=false or type(it)~="table"
c.items[i]={id=key,label=key,image=type(it)=="table"and it[2]or nil};c.value[key]=saved~=""and saved:sub(i,i)=="1"or saved==""and checked
end
elseif saved~=""and kind~="button"and kind~="input"then
if kind=="switch"then c.value=saved=="1"elseif kind=="slider"or kind=="combo"or kind=="bind"then c.value=tonumber(saved)or default end
end
if kind=="slider"then c.value=math.max(c.min,math.min(c.max,c.value))end
if kind=="combo"then c.value=math.max(0,math.min(math.max(0,# c.items-1),c.value))end
p.controls[# p.controls+1]=c;NX.controls[# NX.controls+1]=c
if not p.primary and kind=="switch"and(label=="Enable"or label=="Enable Auto Toggle")then p.primary=c end
if NX.mount then NX.mount(c)end
return c
end
function Methods:Create(label)return node(self.page,self.path.."/"..label,label,self)end
function Methods:Switch(label,default,icon)return control(self,"switch",label,default,{icon=icon})end
function Methods:Slider(label,min,max,default,fmt)return control(self,"slider",label,default,{min=min,max=max,fmt=fmt,integer=min%1==0 and max%1==0 and default%1==0})end
Methods.SliderInt=Methods.Slider;Methods.SliderFloat=Methods.Slider
function Methods:Combo(label,items,default)return control(self,"combo",label,default or 0,{items=items})end
function Methods:Bind(label,default)return control(self,"bind",label,default or BC.KEY_NONE)end
function Methods:Input(label,default)return control(self,"input",label,default or"")end
function Methods:Button(label,fn)return control(self,"button",label,nil,{action=fn})end
function Methods:MultiSelect(label,entries)return control(self,"multi",label,{},{entries=entries})end
Methods.MultiCombo=Methods.MultiSelect
function NX.menu(page)
local m={}
function m.Create(...)local args={...};return node(page,table.concat(args,"/"),args[# args]or page.title)end
function m.Find(...)return m.Create(...)end
function m.Style(k)return safe(HOST_MENU and HOST_MENU.Style,k)end
setmetatable(m,{__index=HOST_MENU});return m
end
NX.groups={};NX.tabs={};NX.entries={};NX.groupLabels={};NX.sections={}
local function callNative(c,method,...)
local h=c and c.native
if not h or type(h[method])~="function"then return nil end
local ok,a,b=pcall(h[method],h,...)
if not ok then NX.error(c.page,"native:"..method,a);return nil end
return a,b
end
local function same(a,b)
if type(a)~="table"or type(b)~="table"then return a==b end
for k,v in pairs(a)do if b[k]~=v then return false end end
for k,v in pairs(b)do if a[k]~=v then return false end end
return true
end
function NX.pull(c)
if not c.native or c.syncing or c.kind=="button"then return end
local value
if c.kind=="multi"then
value={};for _,it in ipairs(c.items)do local v=callNative(c,"Get",it.id);if type(v)~="boolean"then return end;value[it.id]=v end
else
value=callNative(c,"Get");if value==nil then return end
if c.kind=="bind"then
local secondary=callNative(c,"Get",1)
if secondary~=nil and secondary~=c.secondary then c.secondary=secondary;write(c.id.."/secondary",secondary)end
end
end
if not same(c.value,value)then
c.acceptNative=true;c:Set(value);c.acceptNative=nil
end
end
function NX.syncNative(c)
if not c.native then return end
c.syncing=true
if c.kind=="multi"then local enabled={};for _,it in ipairs(c.items)do if c.value[it.id]then enabled[# enabled+1]=it.id end end;callNative(c,"Set",enabled)
elseif c.kind=="bind"then callNative(c,"Set",c.value,c.secondary or BC.KEY_NONE)
else callNative(c,"Set",c.value)end
c.syncing=false
end
function Methods:Get(key)
NX.pull(self)
if self.kind=="multi"and key~=nil then return self.value[key]==true end
return self.value
end
function Methods:Disabled(v)
if v==nil then return self.disabled==true end
self.disabled=v==true;callNative(self,"Disabled",self.disabled);return self
end
function Methods:Visible(v)
if v==nil then return self.visible~=false end
self.visible=v~=false;callNative(self,"Visible",self.visible);return self
end
function Methods:ToolTip(v)
if v==nil then return self.tip end
self.tip=v;callNative(self,"ToolTip",NX.t(v));return self
end
function Methods:ForceLocalization(v)self.display=v;callNative(self,"ForceLocalization",NX.t(v));return self end
function Methods:Icon(v)self.icon=v;callNative(self,"Icon",v);return self end
function Methods:Image(v)self.image=v;callNative(self,"Image",v);return self end
function Methods:MouseBinding(...)callNative(self,"MouseBinding",...);return self end
function Methods:Properties(...)callNative(self,"Properties",...);return self end
function Methods:IsPressed()return not NX.blocksInput()and callNative(self,"IsPressed")==true end
function Methods:IsDown()return not NX.blocksInput()and callNative(self,"IsDown")==true end
function Methods:IsToggled()return not NX.blocksInput()and callNative(self,"IsToggled")==true end
function Methods:Update(items)
self.items=items or{}
if self.kind=="combo"then
local index=math.max(0,math.min(# self.items-1,self.value or 0));local translated={}
for i,label in ipairs(self.items)do translated[i]=NX.t(label)end
self.syncing=true;callNative(self,"Update",translated,index);callNative(self,"Set",index);self.syncing=false
if self.value~=index then self:Set(index)end
end
return self
end
function Methods:UpdateToolTips(tips)
self.itemTips=tips;local translated={}
for k,v in pairs(tips or{})do translated[k]=NX.t(k)~=k and NX.t(k)or NX.t(v)end
callNative(self,"UpdateToolTips",translated);return self
end
function Methods:Gear(label)
local n=self:Create(label or self.label);n.gearOwner=self;return n
end
NX.nativeImagePaths={
heroes={"panorama/images/heroes/icons/npc_dota_hero_invoker_png.vtex_c"},
equipment={"~/items_square/berserkers_sabatons_png.png","panorama/images/items/berserkers_sabatons_png.vtex_c","~/items_square/armlet_png.png","panorama/images/items/armlet_png.vtex_c"},
courier={"panorama/images/items/gem_png.vtex_c"},
cursor={"~/items_square/force_staff_png.png","panorama/images/items/force_staff_png.vtex_c"},
units={"~/items_square/manta_png.png","panorama/images/items/manta_png.vtex_c"}
}
NX.nativeImageCache={}
function NX.gameImage(id)
local cached=NX.nativeImageCache[id]
if cached then return cached.handle,cached.path end
local paths=assert(NX.nativeImagePaths[id],"unknown game image")
for _,path in ipairs(paths)do
local handle=safe(Render and Render.LoadImage,path)
if type(handle)=="number"and handle>0 then NX.nativeImageCache[id]={handle=handle,path=path};return handle,path end
end
NX.nativeImageCache[id]={path=paths[1]};return nil,paths[1]
end
local function getEntry(id)
local key=id
if NX.entries[key]then NX.entries[id]=NX.entries[key];return NX.entries[key]end
local names={icewall={"Hero List","Invoker","heroes"},armlet={"Item List","Armlet & Sabatons","equipment"},courier={"Courier List","Courier Gem","courier"},cursor={"Item List","Cursor Cast","cursor"},units={"Unit List","Unit Controller","units"}}
local n=assert(names[key],"unknown module category")
local entry=assert(HOST_MENU.Create(NX.name,n[1],n[2]),"Native sidebar entry creation failed")
NX.entries[key]=entry;NX.entries[id]=entry;NX.sections[n[3]=="cursor"and"equipment"or n[3]]=safe(entry.Parent,entry)
local _,path=NX.gameImage(n[3]);entry:Image(path)
return entry
end
local function nativeGroup(c)
local parent=(c.page.id=="icewall"and c.label=="Debug")and c or c.parent
if parent.nativeGroup then return parent.nativeGroup end
if parent.gearOwner then
if not parent.native then parent.native=assert(parent.gearOwner.native:Gear(parent.label));NX.groupLabels[# NX.groupLabels+1]={native=parent.native,label=parent.label}end
return parent.native
end
local id=c.page.id;local tab,group,side
if id=="units"and c.label=="Auto Alacrity on Push Spirits"then
id="icewall";tab="Main Settings";group="Alacrity";side="Right"
elseif id=="armlet"then
if c.group=="Auto Toggle Controls"then tab="Main Settings";group=c.group;side="Left"
elseif c.group=="Toggle Threshold Settings"then tab="Auto Usage";group=c.group;side="Left"
else tab="Auto Usage";group=c.group;side="Right"end
elseif id=="icewall"then
tab="Main Settings";group="Ice Wall Assist";side="Left"
elseif id=="units"then
tab=c.group=="Logs"and"Logs"or"Main Settings";group=c.group=="Logs"and"Unit Controller Logs"or"Unit Controller";side="Left"elseif id=="courier"then tab="Main Settings";group="Settings";side="Left"
elseif id=="cursor"then tab="Main Settings";group="Cast toward Cursor";side="Left"end
assert(tab and group,"Unknown native layout route: "..tostring(id))
local entry=getEntry(id);local entryKey=id
local tabKey=entryKey.."/"..tab
if not NX.tabs[tabKey]then NX.tabs[tabKey]=entry:Create(tab)end
local key=tabKey.."/"..group
if not NX.groups[key]then
NX.groups[key]=NX.tabs[tabKey]:Create(group,Enum.GroupSide[side])
NX.groupLabels[# NX.groupLabels+1]={native=NX.groups[key],label=group}
NX.groups[key]:ForceLocalization(NX.t(group))
end
return NX.groups[key]
end
local legacyLogLabels={
icewall={["Export Debug Log"]=true,["Previous Log Page"]=true,["Next Log Page"]=true,["Exported Log (Ctrl+A, Ctrl+C)"]=true}
}
function NX.mount(c)
if c.page.id=="icewall"and c.group=="Debug Tools"then return end
if legacyLogLabels[c.page.id]and legacyLogLabels[c.page.id][c.label]then c.legacyLog=true;return end
local group=nativeGroup(c);local kind=c.kind;local h
if kind=="switch"then h=group:Switch(c.label,c.value,c.icon)
elseif kind=="slider"then h=group:Slider(c.label,c.min,c.max,c.value,c.fmt)
elseif kind=="combo"then local labels={};for i,v in ipairs(c.items)do labels[i]=NX.t(v)end;h=group:Combo(c.label,labels,c.value)
elseif kind=="bind"then h=group:Bind(c.label,c.value)
elseif kind=="input"then h=group:Input(c.label,c.value)
elseif kind=="button"then h=group:Button(c.label,function()if c.action then invoke(c.page,"button:"..c.label,c.action,c)end end)
elseif kind=="multi"then
local entries={};for i,it in ipairs(c.items)do entries[i]={it.id,it.image,c.value[it.id]}end
h=group:MultiSelect(c.label,entries,true)
end
assert(h,"Umbrella native widget creation failed: "..c.label);c.native=h
if kind=="bind"then c.secondary=tonumber(read(c.id.."/secondary",""))or callNative(c,"Get",1)or BC.KEY_NONE end
if c.hasSaved and kind~="button"then NX.syncNative(c)end
callNative(c,"ForceLocalization",NX.t(c.display or c.label))
if kind~="button"then
NX.pull(c)
h:SetCallback(function()if not c.syncing then NX.pull(c)end end)
end
end
function NX.refreshLanguage()
for _,g in ipairs(NX.groupLabels)do safe(g.native.ForceLocalization,g.native,NX.t(g.label))end
for _,c in ipairs(NX.controls)do
callNative(c,"ForceLocalization",NX.t(c.display or c.label))
if c.tip then callNative(c,"ToolTip",NX.t(c.tip))end
if c.kind=="combo"then c:Update(c.items)end
if c.itemTips then c:UpdateToolTips(c.itemTips)end
end
end
function NX.pollNative()
for _,c in ipairs(NX.controls)do NX.pull(c)end
end
function NX.blocksInput()return safe(HOST_INPUT and HOST_INPUT.IsInputCaptured)==true end
function NX.input()return HOST_INPUT end
function NX.heroBusy()
local page=NX.pages[2];return page and page.module and safe(page.module.__nexusBusy)==true
end
function NX.add(id,title,tagline,version,loader)
local page={id=id,title=title,tagline=tagline,version=version,controls={},index=# NX.pages+1}
NX.pages[# NX.pages+1]=page
local ok,mod=pcall(loader,NX.menu(page),NX.input())
if not ok or type(mod)~="table"then page.loadError=tostring(mod);NX.error(page,"load",mod)
else page.module=mod;NX.modules[# NX.modules+1]=page end
return page
end
getEntry("icewall");getEntry("armlet");getEntry("courier")
NX.add("armlet","Armlet & Sabatons","Confirmed threats. Controlled recovery.","v4.0",function(Menu,Input)
local SUPPORT_BUILD="ArmletSabatons-v4.0"
local function supportLog(message)
if Log and Log.Write then pcall(Log.Write,"["..SUPPORT_BUILD.."] "..message)end
end
supportLog("LOADED: Armlet & Sabatons Auto Toggle; threshold caps: Armlet 500 HP / Sabatons 600 HP")
local SABATONS="item_berserkers_sabatons"
local ARMLET="item_armlet"
local TAB_NAME="Armlet & Sabatons"
local CONFIG="sabatons_threshold"
local ITEM_IMAGES="panorama/images/items/"
local SQUARE_ITEM_IMAGES="~/items_square/"
local SPELL_IMAGES="panorama/images/spellicons/"
local SABATONS_IMAGE=ITEM_IMAGES.."berserkers_sabatons_png.vtex_c"
local TOGGLE_INTERVAL=0.05
local TOGGLE_COOLDOWN=0.036
local CYCLE_TIMEOUT=3.5
local CYCLE_PAUSE=1.0
local CAST_WAIT=0.35
local MIN_HP_THRESHOLD=200
local HP_PER_STRENGTH=20
local SABATONS_BONUS_HP=30*HP_PER_STRENGTH
local ARMLET_BONUS_HP=25*HP_PER_STRENGTH
local MAX_HP_THRESHOLD=SABATONS_BONUS_HP
local TOGGLE_DRAIN=45
local THREAT_INTERVAL=0.10
local LOWER_DELAY=1.1
local RECENT_DAMAGE_WINDOW=0.75
local PROJECTILE_GRACE=0.06
local RECOVERY_TIMEOUT=1.0
local MIN_RECOVERY_TIME=0.55
local INITIAL_RECOVERY_ESTIMATE=0.65
local MAX_FORECAST_WINDOW=1.5
local MIN_PROTECTION_WINDOW=0.40
local HEALTH_RAMP_GUARD=0.16
local VIPER_POISON="viper_poison_attack"
local VIPER_POISON_MODIFIER="modifier_viper_poison_attack_slow"
local russian=Localizer.Get("Miscellaneous")=="Прочее"
local healing={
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
local shields={
{name="item_pavise",menuOrder=5,selfCast=true},
{name="item_solar_crest",menuOrder=4,selfCast=true},
{name="item_glimmer_cape",menuOrder=1,selfCast=true},
{name="item_crimson_guard",menuOrder=3},
{name="item_pipe",menuOrder=2},
{name="item_ash_legion_shield",menuOrder=6},
}
local beforeCast={
{name="item_manta"},
{name="item_bottle",icon="bottle_illusion"},
{name="chaos_knight_phantasm"},
{name="naga_siren_mirror_image"},
{name="phantom_lancer_doppelwalk"},
{name="terrorblade_conjure_image"},
{name="spectre_haunt"},
}
local function itemIcon(name)
local square=SQUARE_ITEM_IMAGES..name.."_png.png"
local handle=Render.LoadImage(square)
return handle and handle>0 and square or ITEM_IMAGES..name.."_png.vtex_c"
end
local function makeSelection(group,label,choices)
local entries,tooltips={},{}
for index,choice in ipairs(choices)do
local name=choice.name
local itemName=name:match("^item_(.+)$")
local path=itemName and itemIcon(choice.icon or itemName)or SPELL_IMAGES..name.."_png.vtex_c"
entries[choice.menuOrder or index]={name,path,true}
tooltips[name]=itemName and GameLocalizer.FindItem(name)or GameLocalizer.FindAbility(name)
end
local widget=group:MultiSelect(label,entries,true)
widget:UpdateToolTips(tooltips)
return widget
end
local ui={}
do
local group=Menu.Create("Miscellaneous","In Game",TAB_NAME,"Main","Auto Toggle Controls")
local main=group:Parent()
main:Parent():Image(SABATONS_IMAGE)
main:Image(SABATONS_IMAGE)
ui.enabled=group:Switch("Enable Auto Toggle",true,"\u{f00c}")
ui.enabled:ToolTip("Automatically cycles an already-active Armlet or Sabatons off and back on at low HP, subject to safety checks. Activate the item manually, or enable Auto Enable When Targeted or Hurt. Selected pre-cast actions may also enable it. If both items are found in the usable inventory, Sabatons takes priority. This is not a guarantee of survival.")
ui.safeEnable=group:Switch("Auto Enable When Targeted or Hurt",true,"\u{f21e}")
ui.safeEnable:ToolTip("While the item is OFF, attempt to enable it if confirmed-target incoming damage would leave HP at or below Auto Enable Safety HP, or a recent enemy hit has already left HP at or below that value. Nearby enemies and potential attacks alone NEVER trigger this opener. Melee damage is covered after a hit unless a reliable incoming event exists. Does not guarantee survival.")
ui.safeHp=group:Slider("Auto Enable Safety HP",50,MAX_HP_THRESHOLD,200,"%d HP")
ui.safeHp:ToolTip("Default 200 HP. Uses current HP minus tracked incoming damage, or actual HP after a recent enemy hit. No minimum hit damage or DPS requirement. Independent of Toggle HP Threshold, Adaptive Threshold, and Extra Damage Buffer. Existing toggle cycles and recovery take priority.")
ui.indicator=group:Switch("Show Status Indicator",true,"\u{f2d0}")
ui.threshold=group:Slider("Toggle HP Threshold",MIN_HP_THRESHOLD,MAX_HP_THRESHOLD,300,"%d HP")
if ui.threshold:Get()<MIN_HP_THRESHOLD then
ui.threshold:Set(MIN_HP_THRESHOLD)
end
ui.threshold:Icon("\u{f21e}")
ui.threshold:ToolTip("Current HP at or below this value permits an off/on cycle, subject to safety checks. Armlet cap: 500 HP; Sabatons cap: 600 HP. These are upper limits, not fixed trigger values. The slider range remains 200-600. Adaptive Threshold calculates the current trigger automatically.")
ui.healing=makeSelection(group,"Healing Items for Toggle Cycles",healing)
ui.healing:Icon("\u{f004}")
ui.shields=makeSelection(group,"Shield Items for Toggle Cycles",shields)
ui.shields:Icon("\u{f132}")
ui.beforeCast=makeSelection(group,"Enable Item Before Selected Casts",beforeCast)
ui.beforeCast:Icon("\u{f890}")
ui.cancelAttack=group:Switch("Cancel Attack for Toggle Cycle",true,itemIcon("blade_mail"))
local thresholdGroup=Menu.Create("Miscellaneous","In Game",TAB_NAME,"Auto Threshold","Toggle Threshold Settings")
thresholdGroup:Parent():Icon("\u{f021}")
ui.autoThreshold=thresholdGroup:Switch("Adaptive Threshold",true,"\u{f021}")
ui.margin=thresholdGroup:Slider("Extra Damage Buffer",0,200,60,"%d HP")
ui.margin:ToolTip("Extra HP added to the estimated threat when calculating the adaptive toggle threshold, subject to the current item's threshold cap.")
ui.radius=thresholdGroup:Slider("Threat Search Radius",300,2000,1200)
local overlay=Menu.Create("Miscellaneous","In Game",TAB_NAME,"Auto Threshold","Status & Notifications")
ui.survival=overlay:Switch("Survival Chance",true,"\u{f21e}")
ui.notices=overlay:Switch("Threshold Change Notifications",true,"\u{f0f3}")
local noticeOptions=ui.notices:Gear("Threshold Notification Settings")
ui.noticeSeconds=noticeOptions:Slider("Notification Duration",1.0,5.0,2.5,"%.1f s")
local pillOptions=ui.indicator:Gear("Status Indicator Appearance")
ui.pillScale=pillOptions:Slider("Indicator Scale",80,160,100,"%d%%")
ui.pillBlur=pillOptions:Switch("Blur Indicator Background",true)
ui.pillCompact=pillOptions:Switch("Compact Indicator",true)
ui.trace=overlay:Switch("Toggle Cycle Log",true,"\u{f15c}")
if russian then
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
local orderType=Enum.UnitOrder
local castOrders={
[orderType.DOTA_UNIT_ORDER_CAST_NO_TARGET]=true,
[orderType.DOTA_UNIT_ORDER_CAST_TARGET]=true,
[orderType.DOTA_UNIT_ORDER_CAST_POSITION]=true,
}
local preCastNames={}
for _,choice in ipairs(beforeCast)do
preCastNames[choice.name]=true
end
local manualThreshold=Config.ReadInt(CONFIG,"manual_hp_threshold",0)
if manualThreshold<MIN_HP_THRESHOLD or manualThreshold>MAX_HP_THRESHOLD then
manualThreshold=math.max(MIN_HP_THRESHOLD,math.min(MAX_HP_THRESHOLD,ui.threshold:Get()))
Config.WriteInt(CONFIG,"manual_hp_threshold",manualThreshold)
end
local state
local syncingThresholdSlider=false
local function thresholdLimit()
if state and state.item and Ability.GetName(state.item)==ARMLET then
return ARMLET_BONUS_HP
end
return MAX_HP_THRESHOLD
end
local function clampThreshold(value)
return math.max(MIN_HP_THRESHOLD,math.min(thresholdLimit(),value))
end
local function syncThresholdSlider()
local value=clampThreshold(ui.autoThreshold:Get()and state.autoThreshold or manualThreshold)
if ui.threshold:Get()~=value then
syncingThresholdSlider=true
ui.threshold:Set(value)
syncingThresholdSlider=false
end
end
local function reset()
state={
nextCycleAt=0,
nextScanAt=0,
autoThreshold=MIN_HP_THRESHOLD,
commandWindow=0.2,
retryInterval=0.2,
protectionWindow=MIN_PROTECTION_WINDOW,
roundTrip=0,
projectiles={},
attackCadence={},
recentDamage=0,
recentUntil=0,
poisonStacks=0,
poisonDps=0,
estimatedDamage=0,
recoveryEstimate=INITIAL_RECOVERY_ESTIMATE,
forecastWindow=0,
healthLosses={},
viewClock=0,
}
syncThresholdSlider()
end
reset()
ui.threshold:SetCallback(function()
if syncingThresholdSlider then return end
if ui.autoThreshold:Get()then
syncThresholdSlider()
return
end
local value=clampThreshold(ui.threshold:Get())
if value~=manualThreshold then
manualThreshold=value
Config.WriteInt(CONFIG,"manual_hp_threshold",manualThreshold)
end
syncThresholdSlider()
end)
ui.autoThreshold:SetCallback(function()
ui.threshold:Disabled(ui.autoThreshold:Get())
syncThresholdSlider()
end,true)
local function isEnabled()
return ui.enabled:Get()
end
local function threshold()
if ui.autoThreshold:Get()then
return clampThreshold(state.autoThreshold)
end
return clampThreshold(manualThreshold)
end
local function trace(event,now,hp)
if not ui.trace:Get()then return end
Log.Write(("[ArmletSabatons] t=%.2f %s hp=%d threshold=%d forecast=%d near=%d shots=%d recent=%d poison_dps=%d stacks=%d window=%.2f guard=%.2f next_impact=%.2f projected_attack=%s hurt_events=%d")
:format(now,event,math.floor(hp),threshold(),math.ceil(state.estimatedDamage),
math.ceil(state.nearbyDamage or 0),math.ceil(state.shotDamage or 0),math.ceil(state.observedDamage or 0),
math.ceil(state.poisonDps),state.poisonStacks,state.forecastWindow,state.protectionWindow,
state.nextImpact and state.nextImpact-now or-1,state.nextImpactProjected and"yes"or"no",state.hurtEvents or 0))
end
local function localToggleItem()
local hero=Heroes.GetLocal()
if hero and Entity.IsAlive(hero)then
local item=NPC.GetItem(hero,SABATONS,true)or NPC.GetItem(hero,ARMLET,true)
return hero,item
end
end
local function track(hero,item,now)
if state.hero~=hero or state.item~=item or(state.now and now<state.now)then
reset()
state.hero,state.item=hero,item
syncThresholdSlider()
end
state.now=now
end
local function canUseItems(hero)
return not NPC.IsStunned(hero)
and not NPC.HasState(hero,Enum.ModifierState.MODIFIER_STATE_MUTED)
and not NPC.HasState(hero,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
end
local function canCast(hero,item)
return Item.IsItemEnabled(item)and Ability.IsCastable(item,NPC.GetMana(hero))
end
local function spellDamage(hero,ability,physical)
local damage=math.max(0,Ability.GetDamage(ability))
local damageType=Ability.GetDamageType(ability)
if damageType==Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL then
return damage*physical
end
if damageType==Enum.DamageTypes.DAMAGE_TYPE_MAGICAL then
return damage*NPC.GetMagicalArmorDamageMultiplier(hero)
end
return damage
end
local function nearbyThreat(hero,now,window)
local physical=NPC.GetArmorDamageMultiplier(hero)
local attacks,strongestAttack,strongestCast,pendingPoison=0,0,0,0
local enemies=Entity.GetUnitsInRadius(hero,ui.radius:Get(),Enum.TeamType.TEAM_ENEMY,false,true)
for _,enemy in ipairs(enemies)do
if Entity.IsAlive(enemy)and not NPC.IsStunned(enemy)then
local attackRange=NPC.GetAttackRange(enemy)+NPC.GetAttackRangeBonus(enemy)+80
if not NPC.HasState(enemy,Enum.ModifierState.MODIFIER_STATE_DISARMED)
and NPC.IsEntityInRange(enemy,hero,attackRange)then
local hits=math.max(1,math.min(6,math.ceil(window*NPC.GetAttacksPerSecond(enemy))))
local damage=NPC.GetTrueMaximumDamage(enemy)*physical*hits
attacks=attacks+damage
strongestAttack=math.max(strongestAttack,damage)
if NPC.GetUnitName(enemy)=="npc_dota_hero_viper"then
local poison=NPC.GetAbility(enemy,VIPER_POISON)
local last=state.lastViperProjectile
if poison and(Ability.GetAutoCastState(poison)or(last and last.source==enemy and now-last.time<=1.3))then
local maxStacks=NPC.HasShard(enemy)and 8 or 6
local added=math.max(0,math.min(hits,maxStacks-state.poisonStacks))
pendingPoison=math.max(pendingPoison,added*4*Ability.GetLevel(poison)
*NPC.GetMagicalArmorDamageMultiplier(hero))
end
end
end
if NPC.IsHero(enemy)then
for slot=0,7 do
local ability=NPC.GetAbilityByIndex(enemy,slot)
if ability and Ability.IsInAbilityPhase(ability)then
strongestCast=math.max(strongestCast,spellDamage(hero,ability,physical))
end
end
end
end
end
return math.max(strongestAttack+0.35*(attacks-strongestAttack),strongestCast),pendingPoison
end
local function projectilesDue(now,horizon)
local damage,due=0,false
local firstTime,firstDamage
for key,shot in pairs(state.projectiles)do
if now>shot.impactAt+PROJECTILE_GRACE then
state.projectiles[key]=nil
elseif shot.impactAt<=now+horizon then
damage=damage+shot.damage
due=true
if not firstTime or shot.impactAt<firstTime then
firstTime,firstDamage=shot.impactAt,shot.damage
end
end
end
return damage,due,firstTime,firstDamage
end
local function observePoison(hero,now)
local poison=NPC.GetModifier(hero,VIPER_POISON_MODIFIER)
if not poison then
state.poisonStacks,state.poisonDps,state.poisonEnds=0,0,nil
state.lastPoisonTick,state.nextPoisonTick=nil,nil
state.poisonApplication=nil
return
end
local ability=Modifier.GetAbility(poison)
local level=ability and Ability.GetLevel(ability)or 4
local caster=Modifier.GetCaster(poison)
local talent=caster and Entity.IsEntity(caster)and NPC.GetAbility(caster,"special_bonus_unique_viper_7")
local perStack=4*math.max(1,math.min(level,4))
if talent and Ability.GetLevel(talent)>0 then perStack=perStack*1.15 end
state.poisonStacks=math.max(1,Modifier.GetStackCount(poison))
state.poisonDps=perStack*state.poisonStacks*NPC.GetMagicalArmorDamageMultiplier(hero)
local expiry=Modifier.GetDieTime(poison)
state.poisonEnds=expiry>now and expiry or nil
end
local function upcomingDamage(now)
local horizon=state.protectionWindow
local damage,due,firstTime,firstDamage=projectilesDue(now,horizon)
local projected=false
local tick=state.nextPoisonTick
if state.poisonDps>0 and tick and tick>=now-PROJECTILE_GRACE and tick<=now+horizon
and(not state.poisonEnds or tick<=state.poisonEnds)then
damage,due=damage+state.poisonDps,true
if not firstTime or tick<firstTime then firstTime,firstDamage=tick,state.poisonDps end
end
for source,cadence in pairs(state.attackCadence)do
if now>cadence.launchAt+cadence.interval+0.16 or not Entity.IsEntity(source)or not Entity.IsAlive(source)then
state.attackCadence[source]=nil
elseif cadence.confirmed or NPC.IsAttacking(source)then
local impactAt=cadence.launchAt+cadence.interval+cadence.travel
if impactAt>=now-PROJECTILE_GRACE and impactAt<=now+horizon
and NPC.IsEntityInRange(source,state.hero,cadence.range)then
damage,due=damage+cadence.damage,true
if not firstTime or impactAt<firstTime then
firstTime,firstDamage,projected=impactAt,cadence.damage,true
end
end
end
end
return damage,due,firstTime,firstDamage,projected
end
local function recordDamage(amount,now)
if now>=state.recentUntil then state.recentDamage=0 end
state.recentDamage=math.max(amount,state.recentDamage)
state.recentUntil=now+RECENT_DAMAGE_WINDOW
state.nextScanAt=math.min(now,state.nextScanAt)
end
local function recordPoisonTick(now)
local previous=state.lastPoisonTick
local interval=previous and now-previous
state.nextPoisonTick=interval and interval>=0.8 and interval<=1.2 and now+interval or nil
state.lastPoisonTick=now
end
local function identifyDamageFromHealth(loss,now)
local last=state.lastImpact
if last and now-last.time<TOGGLE_COOLDOWN then return end
local selected,closest
for key,shot in pairs(state.projectiles)do
local delay=math.abs(shot.impactAt-now)
if shot.attack and shot.damage>0 and delay<=math.max(0.12,state.commandWindow*0.5)
and math.abs(loss-shot.damage)<=math.max(12,shot.damage*0.35)
and(not closest or delay<closest)then
selected,closest=key,delay
end
end
if selected and(not state.nextPoisonTick or math.abs(state.nextPoisonTick-now)>0.08)then
state.lastImpact={source=state.projectiles[selected].source,time=now}
state.projectiles[selected]=nil
elseif not selected and state.poisonDps>0 and math.abs(loss-state.poisonDps)<=math.max(8,state.poisonDps*0.25)
and(not state.lastPoisonTick or now-state.lastPoisonTick>0.3)then
recordPoisonTick(now)
end
end
local function observe(hero,active,now,health,maxHealth)
local previous=state.healthSample
state.healthSample={time=now,health=health,maximum=maxHealth,active=active}
if active and previous and previous.active and previous.maximum==maxHealth and not state.cycle and not state.recovery then
local elapsed=now-previous.time
local loss=previous.health-health-TOGGLE_DRAIN*elapsed
if elapsed>0 and elapsed<=0.3 and loss>=6 then
recordDamage(loss,now)
state.healthLosses[# state.healthLosses+1]={time=now,damage=loss}
identifyDamageFromHealth(loss,now)
end
end
if now<state.nextScanAt then return end
state.nextScanAt=now+THREAT_INTERVAL
local outgoing=math.max(0,NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING))
local incoming=math.max(0,NetChannel.GetAvgLatency(Enum.Flow.FLOW_INCOMING))
local scheduling=math.min(0.1,GlobalVars.GetAbsFrameTime())+GlobalVars.GetIntervalPerTick()
state.roundTrip=outgoing+incoming
state.commandWindow=2*outgoing+incoming+2*scheduling+TOGGLE_COOLDOWN
state.retryInterval=math.max(0.10,state.roundTrip+2*scheduling+TOGGLE_COOLDOWN)
state.protectionWindow=math.max(MIN_PROTECTION_WINDOW,state.commandWindow+state.retryInterval+HEALTH_RAMP_GUARD)
observePoison(hero,now)
state.forecastWindow=math.min(MAX_FORECAST_WINDOW,state.commandWindow+state.recoveryEstimate+0.1)
local shotDamage=projectilesDue(now,state.forecastWindow)
local nearbyDamage,pendingPoison=nearbyThreat(hero,now,state.forecastWindow)
local observedDamage=0
while# state.healthLosses>0 and state.healthLosses[1].time<now-MAX_FORECAST_WINDOW do
table.remove(state.healthLosses,1)
end
for _,loss in ipairs(state.healthLosses)do
if now-loss.time<=state.forecastWindow then observedDamage=observedDamage+loss.damage end
end
if now<state.recentUntil then observedDamage=math.max(observedDamage,state.recentDamage)end
local poisonWindow=math.max(1,state.forecastWindow)
if state.poisonEnds then poisonWindow=math.min(poisonWindow,state.poisonEnds-now)end
local poisonDamage=state.poisonDps*poisonWindow
local threat=math.max(observedDamage,math.max(nearbyDamage,shotDamage)+poisonDamage+pendingPoison)
state.nearbyDamage,state.shotDamage,state.observedDamage=nearbyDamage,shotDamage,observedDamage
state.pendingPoison=pendingPoison
state.estimatedDamage=threat
if not ui.autoThreshold:Get()then return end
local target=math.ceil((threat+state.poisonDps+ui.margin:Get())/10)*10
target=clampThreshold(target)
if target>=state.autoThreshold or(state.lowerAt and now>=state.lowerAt)then
local changed=target~=state.autoThreshold
state.autoThreshold=target
state.lowerAt=nil
if changed then syncThresholdSlider()end
if changed and(not state.lastThresholdLog or now-state.lastThresholdLog>=0.25)then
trace("threshold",now,health)
state.lastThresholdLog=now
end
elseif not state.lowerAt then
state.lowerAt=now+LOWER_DELAY
end
end
local function canStartCycle(now,health)
if health>threshold()then
state.nextImpact,state.nextImpactDamage,state.nextImpactProjected=nil,nil,false
return false
end
local _,due,firstTime,firstDamage,projected=upcomingDamage(now)
state.nextImpact,state.nextImpactDamage=firstTime,firstDamage
state.nextImpactProjected=projected
return not due or firstDamage>=health
end
local function castSelected(hero,choices,selection)
for _,choice in ipairs(choices)do
if selection:Get(choice.name)then
local item=NPC.GetItem(hero,choice.name,true)
if item and canCast(hero,item)and(not choice.charges or Item.GetCurrentCharges(item)>0)then
if choice.selfCast then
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
local function emergencySupport(hero,health,now)
if state.poisonDps+(state.pendingPoison or 0)<=0 or health>threshold()or now<(state.nextSupportAt or 0)then return false end
local damage,due=upcomingDamage(now)
if not due or math.max(damage,state.estimatedDamage)<health or not canUseItems(hero)then return false end
if castSelected(hero,healing,ui.healing)or castSelected(hero,shields,ui.shields)then
state.nextSupportAt=now+0.45
trace("emergency_support",now,health)
return true
end
return false
end
local function updateNotice()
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
local function finishCycle(now)
state.cycle=nil
state.nextCycleAt=now+CYCLE_PAUSE
end
local function updateCycle(hero,item,active,enabled,now,health,maxHealth)
local cycle=state.cycle
if active and cycle.offSeenAt then
trace(cycle.onAttempts>0 and"on_confirmed"or"on_observed_without_order",now,health)
finishCycle(now)
state.nextCycleAt=now+TOGGLE_INTERVAL
state.recovery={targetHealth=cycle.maxHealth,started=now,deadline=now+RECOVERY_TIMEOUT}
if enabled and not state.pending and canUseItems(hero)and health<maxHealth then
castSelected(hero,healing,ui.healing)
end
return
end
if now>=cycle.deadline and(active or not cycle.offSent or cycle.onAttempts>=3)then
trace("cycle_timeout",now,health)
finishCycle(now)
return
end
if not cycle.offSent then
if not enabled or not active or health>threshold()then
state.cycle=nil
return
end
if not canStartCycle(now,health)then return end
end
if not cycle.offSent then
if now<cycle.nextOrderAt or not canUseItems(hero)or not canCast(hero,item)then return end
if not cycle.shieldTried then
cycle.shieldTried=true
if castSelected(hero,shields,ui.shields)then
cycle.nextOrderAt=now+TOGGLE_INTERVAL
return
end
end
cycle.offSent=true
cycle.maxHealth=maxHealth
cycle.nextOrderAt=now+TOGGLE_COOLDOWN
Ability.Toggle(item,false,false,true)
trace("off_sent",now,health)
elseif not active and cycle.onAttempts<3 then
if not cycle.offSeenAt then
cycle.offSeenAt=now
trace("off_confirmed",now,health)
end
if now<cycle.nextOrderAt then return end
local blocked
if not canUseItems(hero)then
blocked="on_wait_control"
elseif not canCast(hero,item)then
blocked="on_wait_item"
elseif now-cycle.offSeenAt+state.roundTrip<TOGGLE_COOLDOWN then
blocked="on_wait_toggle_lock"
end
if blocked then
if blocked~=cycle.blocked then trace(blocked,now,health)end
cycle.blocked=blocked
return
end
cycle.blocked=nil
cycle.onAttempts=cycle.onAttempts+1
cycle.nextOrderAt=now+state.retryInterval
cycle.deadline=math.max(cycle.deadline,cycle.nextOrderAt)
Ability.Toggle(item,false,false,true)
trace("on_sent_"..cycle.onAttempts,now,health)
end
end
local function replayCast(hero)
local pending=state.pending
state.pending=nil
local order=pending.order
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
local function acknowledgeProjectile(source,ability,poisonAttack,now)
local last=state.lastImpact
if last and last.source==source and now-last.time<TOGGLE_COOLDOWN then return end
local selected,earliest
for key,shot in pairs(state.projectiles)do
local matches=poisonAttack and shot.poisonAttack
or(not poisonAttack and(shot.ability==ability or(shot.attack and not ability)))
if shot.source==source and matches
and math.abs(shot.impactAt-now)<=math.max(0.24,state.commandWindow)
and(not earliest or shot.impactAt<earliest)then
selected,earliest=key,shot.impactAt
end
end
if selected then
state.projectiles[selected]=nil
state.lastImpact={source=source,time=now}
end
end
local function confirmedOpeningThreat(now)
local horizon=math.max(0.4,math.min(MAX_FORECAST_WINDOW,state.forecastWindow or 0.4))
local damage,latestShot,poisonTick=0,0,0
for _,shot in pairs(state.projectiles)do
if shot.impactAt>=now and shot.impactAt<=now+horizon and shot.damage>0 then
damage=damage+shot.damage
latestShot=math.max(latestShot,shot.openingSerial or 0)
end
end
local tick=state.nextPoisonTick
if(state.poisonDps or 0)>0 and tick and tick>=now and tick<=now+horizon
and(not state.poisonEnds or tick<=state.poisonEnds)then
damage=damage+state.poisonDps
poisonTick=tick
end
local token=tostring(latestShot)..":"..tostring(poisonTick)
return damage,token
end
local function emergencyAutoEnable(hero,item,active,enabled,now,health,maxHealth)
local damage,threatToken=confirmedOpeningThreat(now)
state.confirmedOpeningDamage=damage
local pending=state.emergencyOpening
if pending then
if active then
state.emergencyOpening=nil
state.recovery={
targetHealth=pending.maxHealth+thresholdLimit(),
started=now,
deadline=now+RECOVERY_TIMEOUT,
}
state.nextCycleAt=math.max(state.nextCycleAt,now+MIN_RECOVERY_TIME)
trace("auto_enable_confirmed_"..pending.reason,now,health)
elseif not enabled or not ui.safeEnable:Get()or now>=pending.deadline then
state.emergencyOpening=nil
trace(enabled and ui.safeEnable:Get()and"auto_enable_timeout"or"auto_enable_cancelled",now,health)
end
return true
end
if active then
state.lastOffDamage=nil
if damage>0 then state.lastEmergencyThreatToken=threatToken end
return false
end
if not enabled or not ui.safeEnable:Get()then
state.lastOffDamage=nil
return false
end
local safeHp=math.max(50,ui.safeHp:Get())
local hit=state.lastOffDamage
local hurtTrigger=hit and now>=hit.time and now-hit.time<=1.5
and hit.serial>(state.lastEmergencyHitSerial or 0)and health<=safeHp
local incomingTrigger=damage>0 and health-damage<=safeHp
and threatToken~=state.lastEmergencyThreatToken
if not hurtTrigger and not incomingTrigger then return false end
if health<=0 or state.cycle or state.recovery or state.pending
or now<(state.nextEmergencyAttemptAt or 0)
or not canUseItems(hero)or not canCast(hero,item)then
return false
end
local reason=hurtTrigger and"hurt_low_hp"or"targeted_incoming"
if hit then state.lastEmergencyHitSerial=hit.serial end
if damage>0 then state.lastEmergencyThreatToken=threatToken end
state.nextEmergencyAttemptAt=now+2.0
state.emergencyOpening={maxHealth=maxHealth,deadline=now+1.5,reason=reason}
Ability.Toggle(item,false,false,true)
trace("auto_enable_sent_"..reason,now,health)
return true
end
local supportNextReport=0
local function reportSupport(hero,item,detail)
local clock=os.clock()
if clock<supportNextReport then return end
supportNextReport=clock+3
if not hero or not item then
supportLog("STATUS: No living local hero, or no supported item found in the usable inventory. Keep Armlet or Sabatons in the main inventory.")
return
end
supportLog(("STATUS item=%s hp=%s forecast=%s confirmed_incoming=%s threshold=%s limit=%s master=%s enabled=%s active=%s can_use=%s can_cast=%s cycle=%s recovery=%s pending=%s paused=%s stage=%s")
:format(tostring(Ability.GetName(item)),tostring(Entity.GetHealth(hero)),tostring(state.estimatedDamage or 0),tostring(state.confirmedOpeningDamage or 0),
tostring(threshold()),tostring(thresholdLimit()),tostring(ui.enabled:Get()),
tostring(isEnabled()),tostring(Ability.GetToggleState(item)),
tostring(canUseItems(hero)),tostring(canCast(hero,item)),
tostring(state.cycle~=nil),tostring(state.recovery~=nil),
tostring(state.pending~=nil),tostring(GameRules.IsPaused()),detail or"update"))
end
local script={}
function script.OnUpdate()
local hero,item=localToggleItem()
if not item then
reportSupport(hero,item,"lookup")
if state.item then
local formerHero=Heroes.GetLocal()
local death=formerHero and not Entity.IsAlive(formerHero)
trace(death and"hero_died"or"item_lost",GameRules.GetGameTime(),
death and 0 or(state.healthSample and state.healthSample.health or 0))
reset()
end
return
end
local now=GameRules.GetGameTime()
track(hero,item,now)
if GameRules.IsPaused()then reportSupport(hero,item,"paused");return end
local enabled=isEnabled()
local active=Ability.GetToggleState(item)
local health,maxHealth=Entity.GetHealth(hero),Entity.GetMaxHealth(hero)
if state.recovery then
local elapsed=now-state.recovery.started
if elapsed>=MIN_RECOVERY_TIME and maxHealth>=state.recovery.targetHealth-1 then
local measured=elapsed
state.recoveryEstimate=0.7*state.recoveryEstimate+0.3*measured
trace("recovered",now,health)
state.recovery=nil
elseif now>=state.recovery.deadline then
trace("recovery_timeout",now,health)
state.recovery=nil
end
end
observe(hero,active,now,health,maxHealth)
if enabled then updateNotice()else state.lastDisplayedThreshold,state.notice=nil,nil end
local openingHandled=emergencyAutoEnable(hero,item,active,enabled,now,health,maxHealth)
reportSupport(hero,item,"update")
if openingHandled then return end
if state.pending and(not state.cycle or not state.cycle.offSent)
and(active or now>=state.pending.deadline or not enabled)then
replayCast(hero)
return
end
if state.cycle then
updateCycle(hero,item,active,enabled,now,health,maxHealth)
return
end
if enabled and active and not state.pending and emergencySupport(hero,health,now)then return end
local startAllowed=canStartCycle(now,health)
local waiting=enabled and active and health<=threshold()and not startAllowed
if waiting and not state.waiting then trace("waiting_impact",now,health)end
state.waiting=waiting
if state.pending or state.recovery or not enabled or not active or now<state.nextCycleAt or not startAllowed
or not canUseItems(hero)or not canCast(hero,item)then
return
end
state.cycle={deadline=now+CYCLE_TIMEOUT,nextOrderAt=now,onAttempts=0}
if ui.cancelAttack:Get()and state.estimatedDamage<health and NPC.IsAttacking(hero)then
local player=Players.GetLocal()
if player then
Player.HoldPosition(player,hero)
state.cycle.nextOrderAt=now+TOGGLE_INTERVAL
return
end
end
updateCycle(hero,item,active,enabled,now,health,maxHealth)
end
local function rememberAttack(source,now,travel,damage)
local attacksPerSecond=NPC.GetAttacksPerSecond(source)
if attacksPerSecond<=0 then return end
local interval=1/attacksPerSecond
local previous=state.attackCadence[source]
local elapsed=previous and now-previous.launchAt
if elapsed and elapsed<TOGGLE_COOLDOWN then return end
local confirmed=elapsed and elapsed>=interval*0.65 and elapsed<=interval*1.55
if confirmed then interval=(interval+elapsed)/2 end
state.attackCadence[source]={
launchAt=now,
interval=interval,
travel=travel,
damage=damage,
confirmed=confirmed,
range=NPC.GetAttackRange(source)+NPC.GetAttackRangeBonus(source)+80,
}
end
function script.OnProjectile(projectile)
local hero,item=localToggleItem()
local source=projectile.source
if not item or projectile.target~=hero or not source or not projectile.moveSpeed or projectile.moveSpeed<=0
or Entity.IsSameTeam(source,hero)then
return
end
local now=GameRules.GetGameTime()
track(hero,item,now)
local physical=NPC.GetArmorDamageMultiplier(hero)
local isPoisonAttack=projectile.ability and Ability.GetName(projectile.ability)==VIPER_POISON
local isAttack=projectile.isAttack or isPoisonAttack
if isPoisonAttack then state.lastViperProjectile={source=source,time=now}end
local damage=0
if isAttack then
damage=NPC.GetTrueMaximumDamage(source)*physical
elseif projectile.ability then
damage=spellDamage(hero,projectile.ability,physical)
end
local distance=Entity.GetAbsOrigin(source):Distance2D(Entity.GetAbsOrigin(hero))
local travel=distance/projectile.moveSpeed
if isAttack then rememberAttack(source,now,travel,damage)end
local key=projectile.handle~=0 and projectile.handle or projectile.particleSystemHandle
local shot={
impactAt=now+travel,
damage=damage,
source=source,
ability=projectile.ability,
attack=isAttack,
poisonAttack=isPoisonAttack,
}
state.openingShotSerial=(state.openingShotSerial or 0)+1
shot.openingSerial=state.openingShotSerial
state.projectiles[key and key~=0 and key or shot]=shot
state.nextScanAt=math.min(now,state.nextScanAt)
end
function script.OnEntityHurt(event)
local hero,item=localToggleItem()
if not item or event.target~=hero or not event.source or(event.damage or 0)<=0 or Entity.IsSameTeam(event.source,hero)then
return
end
local now=GameRules.GetGameTime()
track(hero,item,now)
state.hurtEvents=(state.hurtEvents or 0)+1
if isEnabled()and ui.safeEnable:Get()and not Ability.GetToggleState(item)
and not state.cycle and not state.recovery and not state.pending and not state.emergencyOpening then
state.lastOffDamage={time=now,serial=state.hurtEvents}
end
recordDamage(event.damage,now)
if event.ability and Ability.GetName(event.ability)==VIPER_POISON then
if not state.lastPoisonTick or now-state.lastPoisonTick>0.3 then recordPoisonTick(now)end
else
acknowledgeProjectile(event.source,event.ability,false,now)
end
end
local function poisonApplied(entity,modifier)
if entity~=state.hero or Modifier.GetName(modifier)~=VIPER_POISON_MODIFIER then return end
local stacks=Modifier.GetStackCount(modifier)
local expiry=Modifier.GetDieTime(modifier)
local previous=state.poisonApplication
if not previous or stacks>previous.stacks or expiry>previous.expiry+0.01 then
local now=GameRules.GetGameTime()
local source=Modifier.GetCaster(modifier)
if source then acknowledgeProjectile(source,nil,true,now)end
state.nextScanAt=math.min(now,state.nextScanAt)
end
state.poisonApplication={stacks=stacks,expiry=expiry}
end
script.OnModifierCreate=poisonApplied
script.OnModifierUpdate=poisonApplied
function script.OnPrepareUnitOrders(order)
local hero,item=localToggleItem()
if not item or order.npc~=hero or not order.player or order.queue or GameRules.IsPaused()then
return true
end
local now=GameRules.GetGameTime()
track(hero,item,now)
local previous=state.pending
state.pending=nil
if state.emergencyOpening or not isEnabled()or not castOrders[order.order]or not order.ability or Ability.GetToggleState(item)
or Ability.GetOwner(order.ability)~=hero then
return true
end
local name=Ability.GetName(order.ability)
if not preCastNames[name]or not ui.beforeCast:Get(name)or not canUseItems(hero)or not canCast(hero,item)then
return true
end
if name=="item_bottle"and Bottle.GetRuneType(order.ability)~=Enum.RuneType.DOTA_RUNE_ILLUSION then
return true
end
local deadline=previous and previous.deadline or now+CAST_WAIT
if now>=deadline then return true end
state.pending={
deadline=deadline,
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
local fonts={
normal=Render.LoadFont("Inter",Enum.FontCreate.FONTFLAG_ANTIALIAS,Enum.FontWeight.NORMAL),
bold=Render.LoadFont("Inter",Enum.FontCreate.FONTFLAG_ANTIALIAS,Enum.FontWeight.BOLD),
icon=Render.LoadFont("FontAwesomeEx",Enum.FontCreate.FONTFLAG_ANTIALIAS,400),
}
local corners=Enum.DrawFlags.RoundCornersAll
local pill={
x=Config.ReadFloat(CONFIG,"pill_x",0.5),
y=Config.ReadFloat(CONFIG,"pill_y",0.09),
alpha=0,
contentAlpha=1,
background=184,
mode="status",
}
local colors={
accent={239,59,59},
normal={245,245,245},
label={175,175,175},
good={111,214,111},
mid={236,190,84},
bad={232,98,90},
}
local function rgba(rgb,alpha)
return Color(rgb[1],rgb[2],rgb[3],math.floor(alpha+0.5))
end
local function survivalChance(hero)
if not hero then return 0 end
local health=Entity.GetHealth(hero)
if health<=0 then return 0 end
local budget=math.min(health,threshold())
if state.nextImpact and state.nextImpact>=state.now-PROJECTILE_GRACE and state.nextImpactDamage>=budget then
return 0
end
local damage=state.estimatedDamage
if damage<=0 then return 100 end
local ratio=damage/math.max(1,budget)
local base=100/(1+math.exp(11*(ratio-1)))
local timing=math.max(0.3,math.min(1,1-(state.commandWindow-0.15)*1.2))
return math.max(1,math.floor(base*timing+0.5))
end
local function pillParts(compact,displayedChance,chance)
if pill.mode=="notice"and pill.notice then
local parts={{font=fonts.icon,text=pill.notice.glyph,color=colors.accent,gap=8}}
if not compact then
parts[# parts+1]={
font=fonts.normal,
text=russian and"Toggle threshold set to"or"Toggle threshold set to",
color=colors.label,
gap=5,
}
end
parts[# parts+1]={font=fonts.bold,text=tostring(pill.notice.value),color=colors.normal}
return parts
end
local parts={{font=fonts.icon,text="\u{f21e}",color=colors.accent,gap=8}}
if not compact then
parts[# parts+1]={font=fonts.normal,text=russian and"Toggle HP"or"Toggle HP",color=colors.label,gap=5}
end
parts[# parts+1]={font=fonts.bold,text=tostring(threshold()),color=colors.normal,gap=10}
if ui.survival:Get()then
parts[# parts+1]={separator=true,gap=10}
if not compact then
parts[# parts+1]={font=fonts.normal,text=russian and"Survival chance"or"Survival chance",color=colors.label,gap=5}
end
local color=chance<25 and colors.bad or chance<60 and colors.mid or colors.good
parts[# parts+1]={font=fonts.bold,text=("%d%%"):format(displayedChance),color=color}
if chance<25 then
parts[# parts].gap=5
parts[# parts+1]={font=fonts.icon,text=chance==0 and"\u{f54c}"or"\u{f071}",color=color}
end
end
return parts
end
function script.OnDraw()
local dt=math.max(0,math.min(0.1,GlobalVars.GetAbsFrameTime()))
state.viewClock=state.viewClock+dt
local hero,item=localToggleItem()
local visible=item and isEnabled()and ui.indicator:Get()
pill.alpha=pill.alpha+((visible and 1 or 0)-pill.alpha)*(1-math.exp(-dt*18))
if not visible and pill.alpha<0.01 then
pill.alpha,pill.width,pill.bounds=0,nil,nil
pill.chance=nil
return
end
local notice=state.notice
local wanted=notice and ui.notices:Get()and state.viewClock<notice.expires and"notice"or"status"
if wanted=="notice"then pill.notice=notice end
local modeChanged=wanted~=pill.mode
pill.contentAlpha=pill.contentAlpha+((modeChanged and 0 or 1)-pill.contentAlpha)*(1-math.exp(-dt*30))
if modeChanged and pill.contentAlpha<0.05 then pill.mode=wanted end
local primary=Menu.Style("primary")
if primary then colors.accent={primary.r,primary.g,primary.b}end
local targetBackground=pill.mode=="notice"and 220 or 184
pill.background=pill.background+(targetBackground-pill.background)*(1-math.exp(-dt*12))
local scale=ui.pillScale:Get()/100
local height=math.floor(17*scale+0.5)*2
local chance=survivalChance(hero)
pill.chance=pill.chance or chance
pill.chance=pill.chance+(chance-pill.chance)*(1-math.exp(-dt*8))
if math.abs(chance-pill.chance)<0.5 then pill.chance=chance end
local parts=pillParts(ui.pillCompact:Get(),math.floor(pill.chance+0.5),chance)
local targetWidth=26*scale
for _,part in ipairs(parts)do
part.size=(part.font==fonts.icon and 14 or 13)*scale
part.extent=part.separator and Vec2(1,16*scale)or Render.TextSize(part.font,part.size,part.text)
targetWidth=targetWidth+part.extent.x+(part.gap or 0)*scale
end
if not pill.width then pill.width=targetWidth end
pill.width=pill.width+(targetWidth-pill.width)*(1-math.exp(-dt*20))
local screen=Render.ScreenSize()
if pill.drag then
local mx,my=Input.GetCursorPos()
pill.x=math.max(0,math.min(1,(mx-pill.drag.dx)/screen.x))
pill.y=math.max(0,math.min(1,(my-pill.drag.dy)/screen.y))
end
local x=math.max(0,math.min(screen.x-pill.width,screen.x*pill.x-pill.width/2))
local y=math.max(0,math.min(screen.y-height,screen.y*pill.y))
local topLeft,bottomRight=Vec2(x,y),Vec2(x+pill.width,y+height)
pill.bounds=visible and{x=x,y=y,w=pill.width,h=height}or nil
local rounding=6*scale
if ui.pillBlur:Get()then Render.Blur(topLeft,bottomRight,1,pill.alpha*pill.alpha,rounding,corners)end
Render.FilledRect(topLeft,bottomRight,rgba({22,22,22},pill.alpha*pill.background),rounding,corners)
Render.Rect(topLeft,bottomRight,rgba({38,38,38},pill.alpha*255),rounding,corners,1)
Render.FilledRect(Vec2(x,y+8*scale),Vec2(x+2.5*scale,y+height-8*scale),
rgba(colors.accent,pill.alpha*255),scale,corners)
local cursor=x+12*scale
local center=y+height/2
local opacity=pill.contentAlpha*pill.alpha*255
Render.PushClip(topLeft,bottomRight,true)
for _,part in ipairs(parts)do
local pos=Vec2(cursor,center-part.extent.y/2)
if part.separator then
Render.FilledRect(pos,Vec2(pos.x+1,pos.y+part.extent.y),rgba({44,44,48},opacity))
else
Render.Text(part.font,part.size,part.text,pos,rgba(part.color,opacity))
end
cursor=cursor+part.extent.x+(part.gap or 0)*scale
end
Render.PopClip()
end
function script.OnKeyEvent(event)
if event.key~=Enum.ButtonCode.KEY_MOUSE1 then return true end
local bounds=pill.bounds
if event.event==Enum.EKeyEvent.EKeyEvent_KEY_DOWN and bounds and not Input.IsInputCaptured()
and Input.IsCursorInRect(bounds.x,bounds.y,bounds.w,bounds.h)then
local mx,my=Input.GetCursorPos()
pill.drag={dx=mx-(bounds.x+bounds.w/2),dy=my-bounds.y}
return false
end
if event.event==Enum.EKeyEvent.EKeyEvent_KEY_UP and pill.drag then
pill.drag=nil
Config.WriteFloat(CONFIG,"pill_x",pill.x)
Config.WriteFloat(CONFIG,"pill_y",pill.y)
return false
end
return true
end
function script.OnGameEnd()
reset()
end
script.__nexusStatus=function()
local hero,item=localToggleItem()
if not item then return NX.L("等待可用装备 · 臂章 / 战靴","Waiting for usable Armlet / Sabatons")end
return(Ability.GetName(item)==ARMLET and NX.L("臂章","Armlet")or NX.L("战靴","Sabatons")).."  /  "..NX.L("血量 ","HP ")..tostring(Entity.GetHealth(hero)).."  /  "..NX.L("切换血线 ","Toggle HP ")..tostring(threshold()).."  /  "..(Ability.GetToggleState(item)and NX.L("装备已开启","Item ON")or NX.L("装备已关闭","Item OFF"))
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
ui.debug=main:Switch("Debug",false)
local tools=tab:Create("Debug Tools")
ui.target=tools:Combo("Debug Target",{"Nearest","Spot 1","Spot 2","Spot 3","Spot 4","Spot 5","Spot 6","Spot 7","Spot 8","Spot 9","Spot 10","Spot 11"},0)
ui.spotEnabled=tools:Switch("Selected Spot Enabled",true)
ui.route=tools:Combo("Selected Spot Route",{"Pull1 > Ice Wall > Pull2 > Final","Pull1 > Pull2 > Ice Wall > Final"},0)
local pendingAction
local function actionButton(label,action)
return tools:Button(label,function()pendingAction=action end)
end
ui.recordKind=tools:Combo("Record Type",{"New Ice Wall Spot","Update Selected Ice Wall Pose","Pull1 Camp (click map)","Pull2 Camp (click map)","Final Stand Here"},0)
ui.recordButton=tools:Button("Record / Apply",function()
pendingAction=({"record","calibrate","pull_record","pull2_record","final_record"})[(ui.recordKind:Get()or 0)+1]
end)
ui.exportButton=actionButton("Export All Spots","export")
ui.exportText=tools:Input("Exported Spots (Ctrl+A, Ctrl+C)","")
ui.logExport=actionButton("Export Debug Log","log_export")
ui.logPrev=actionButton("Previous Log Page","log_prev")
ui.logNext=actionButton("Next Log Page","log_next")
ui.logText=tools:Input("Exported Log (Ctrl+A, Ctrl+C)","")
ui.more=tools:Switch("Advanced Tools",false)
ui.toolAction=tools:Combo("Advanced Action",{"Delete Selected Spot","Clear Pull1","Clear Pull2","Clear Final Stand","Restore 11 Default Spots"},0)
ui.toolRun=tools:Button("Run Advanced Action",function()
pendingAction=({"delete","pull_clear","pull2_clear","final_clear","reset"})[(ui.toolAction:Get()or 0)+1]
end)
local debugWidgets={ui.target,ui.recordKind,ui.recordButton,ui.exportButton,ui.exportText,
ui.logExport,ui.logText,ui.more}
local spots={
{pos=Vector(-1548.000000,-4365.000000,128.000000),yaw=153.300000,pull=Vector(-1502.220703,-3319.333984,128.000122),pull2=Vector(-1981.746338,-4758.760254,128.000000),final=Vector(-1895.250000,-4066.562500,128.000000),enabled=true,route=0},
{pos=Vector(1505.345215,3508.875000,128.000000),yaw=179.986741,pull=Vector(1043.212646,2653.586670,128.000000),pull2=Vector(1224.770752,4286.354492,127.999878),final=Vector(1339.562500,3449.343750,128.000000),enabled=true,route=1},
{pos=Vector(1195.937500,7324.718750,134.000000),yaw=104.054838,pull=Vector(410.786194,7492.429688,136.000488),pull2=Vector(2041.111084,7957.175293,128.000000),final=Vector(1170.781250,7489.937500,134.000000),enabled=true,route=1},
{pos=Vector(-1777.531250,-7728.750000,134.000000),yaw=286.853875,pull=Vector(-712.436157,-7840.853516,134.000000),pull2=Vector(-2477.503418,-8199.066406,128.000000),final=Vector(-1601.843750,-7852.843750,134.000000),enabled=true,route=1},
{pos=Vector(-7842.718750,-1216.312500,256.000000),yaw=181.392885,pull=Vector(-8329.263672,-557.268921,256.000000),pull2=Vector(-8063.679199,-1774.987427,256.000000),final=Vector(-7971.875000,-1230.906250,256.000000),enabled=true,route=0},
{pos=Vector(78.937500,-4600.531250,134.000000),yaw=345.912034,final=Vector(251.062500,-4377.031250,134.000000),enabled=true,route=0},
{pos=Vector(8376.750000,380.562500,256.000000),yaw=165.925280,pull=Vector(8461.458984,1432.430176,256.000000),pull2=Vector(7905.744629,17.087646,256.000000),final=Vector(8085.343750,653.812500,256.000000),enabled=true,route=0},
{pos=Vector(-562.906250,4352.687500,134.000000),yaw=181.392885,final=Vector(-659.218750,4055.875000,148.437500),enabled=true,route=0},
{pos=Vector(4159.343750,-604.375000,256.000000),yaw=149.051516,pull=Vector(3325.520508,-1205.142700,256.000122),pull2=Vector(4093.598145,27.888916,256.000000),final=Vector(4073.968750,-464.937500,256.000000),enabled=true,route=1},
{pos=Vector(-4837.562988,4605.000000,128.000000),yaw=329.038271,pull=Vector(-4139.189941,4800.254395,128.000000),pull2=Vector(-4947.362305,4120.848633,128.000000),final=Vector(-4798.375000,4479.812500,128.000000),enabled=true,route=1},
{pos=Vector(4054.625000,-4385.687500,128.000000),yaw=333.256705,pull=Vector(4656.853027,-3829.814453,128.000000),final=Vector(4274.750000,-4451.781250,128.000000),enabled=true,route=0}
}
local s={phase="IDLE",message="Ready"}
local d={phase="IDLE",rows={},reason="Ready"}
local captured
local font
local held={}
local visibleDebug
local debugMessage="Point management ready. Select a numbered target before calibrating/deleting."
local storageStatus="Storage not initialized"
local confirmation
local pullArmed
local mouseHeld=false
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
local function clonePoints(list)
local out={}
for i,spot in ipairs(list)do
out[i]={pos=Vector(spot.pos.x,spot.pos.y,spot.pos.z),yaw=spot.yaw,
pull=spot.pull and Vector(spot.pull.x,spot.pull.y,spot.pull.z)or nil,
pull2=spot.pull2 and Vector(spot.pull2.x,spot.pull2.y,spot.pull2.z)or nil,
final=spot.final and Vector(spot.final.x,spot.final.y,spot.final.z)or nil,
route=spot.route or 0,enabled=spot.enabled~=false}
end
return out
end
local builtins=clonePoints(spots)
local function packPoints(list)
local rows={"IWA6"}
for _,spot in ipairs(list)do
local anchor=spot.pull and string.format("%.6f,%.6f,%.6f",spot.pull.x,spot.pull.y,spot.pull.z)or"-,-,-"
local second=spot.pull2 and string.format("%.6f,%.6f,%.6f",spot.pull2.x,spot.pull2.y,spot.pull2.z)or"-,-,-"
local final=spot.final and string.format("%.6f,%.6f,%.6f",spot.final.x,spot.final.y,spot.final.z)or"-,-,-"
rows[# rows+1]=string.format("%.6f,%.6f,%.6f,%.6f,%s,%s,%s,%s,%s",spot.pos.x,spot.pos.y,spot.pos.z,spot.yaw,anchor,second,final,spot.enabled==false and"0"or"1",tostring(spot.route or 0))
end
return table.concat(rows,";")
end
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function validXYZ(x,y,z)
return finite(x)and finite(y)and finite(z)and math.abs(x)<=20000 and math.abs(y)<=20000 and math.abs(z)<=5000
end
local function unpackPoints(text)
local version=text:sub(1,5)
if version~="IWA1;"and version~="IWA2;"and version~="IWA3;"and version~="IWA4;"and version~="IWA5;"and version~="IWA6;"then return nil end
local out={}
for row in(text:sub(6)..";"):gmatch("(.-);")do
local fields={}
for value in(row..","):gmatch("(.-),")do fields[# fields+1]=value end
local expected=({["IWA1;"]=4,["IWA2;"]=7,["IWA3;"]=13,["IWA4;"]=16,["IWA5;"]=17,["IWA6;"]=15})[version]
if# fields~=expected then return nil end
local x,y,z,yaw=tonumber(fields[1]),tonumber(fields[2]),tonumber(fields[3]),tonumber(fields[4])
if not validXYZ(x,y,z)or not finite(yaw)then return nil end
local spot={pos=Vector(x,y,z),yaw=yaw%360}
for i,key in ipairs({"pull","pull2","final"})do
local offset=5+(i-1)*3
if# fields>=offset+2 and not(fields[offset]=="-"and fields[offset+1]=="-"and fields[offset+2]=="-")then
local ax,ay,az=tonumber(fields[offset]),tonumber(fields[offset+1]),tonumber(fields[offset+2])
if not validXYZ(ax,ay,az)then return nil end
spot[key]=Vector(ax,ay,az)
end
end
if version=="IWA4;"or version=="IWA5;"then
if not(fields[14]=="-"and fields[15]=="-"and fields[16]=="-")
and not validXYZ(tonumber(fields[14]),tonumber(fields[15]),tonumber(fields[16]))then return nil end
end
local enabledIndex=version=="IWA5;"and 17 or(version=="IWA6;"and 14)
if enabledIndex then
if fields[enabledIndex]~="0"and fields[enabledIndex]~="1"then return nil end
spot.enabled=fields[enabledIndex]=="1"
end
spot.route=version=="IWA6;"and tonumber(fields[15])or 0
if spot.route~=0 and spot.route~=1 and spot.route~=2 then return nil end
if spot.route==2 then spot.route=0 end
out[# out+1]=spot
if# out>64 then return nil end
end
return# out>0 and out or nil
end
local function savePoints()
local text=packPoints(spots)
local ok,result=pcall(function()
if not Config or not Config.WriteString or not Config.ReadString then return false end
Config.WriteString("icewall_assist","points_v6",text)
return Config.ReadString("icewall_assist","points_v6","")==text
end)
local saved=ok and result
storageStatus=saved and"SAVED TO CONFIG"or"NOT SAVED: memory only; copy coordinates/log before reload"
return saved
end
local function loadPoints()
local ok,text=pcall(function()
if not Config or not Config.ReadString then return nil end
local value=Config.ReadString("icewall_assist","points_v6","")
if value==""then value=Config.ReadString("icewall_assist","points_v5","")end
if value==""then value=Config.ReadString("icewall_assist","points_v4","")end
if value==""then value=Config.ReadString("icewall_assist","points_v3","")end
if value==""then value=Config.ReadString("icewall_assist","points_v2","")end
if value==""then value=Config.ReadString("icewall_assist","points_v1","")end
return value
end)
if not ok or text==nil then storageStatus="Config unavailable: memory-only mode";return end
if text==""then storageStatus="Using 11 built-in spots; edits will be saved";return end
local loaded=unpackPoints(text)
if loaded then spots=loaded;storageStatus="Loaded saved points from Config"
else storageStatus="Invalid saved data; using built-ins (not overwritten)"end
end
local function time()return GameRules.GetGameTime()end
local function distance(a,b)
local dx,dy=a.x-b.x,a.y-b.y
return math.sqrt(dx*dx+dy*dy)
end
local function nearest(pos,enabledOnly)
local best,dist
for _,spot in ipairs(spots)do
local d=distance(pos,spot.pos)
if(not enabledOnly or spot.enabled~=false)and(not dist or d<dist)then best,dist=spot,d end
end
return best,dist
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
local function finish(message,issueStop,forceStop)
Diagnostics.emit("FINISH","phase="..tostring(s.phase).." reason="..tostring(message))
local me=s.hero
local canStop=issueStop and(s.phase~="CAST_WAIT"or forceStop)
s.phase="IDLE"
s.hero,s.spot,s.pull=nil,nil,nil
s.runStartedAt=nil
s.wallDone,s.dual,s.firstTarget=nil,nil,nil
s.firstPullEmpty=nil;s.wallCheckDone=nil;s.wallSkipped=nil
s.castAbility=nil;s.castNextSample=nil;s.castOrdersSeen=0
s.alacrity=nil;s.routeSteps=nil;s.routeAt=nil;s.finalAttackAt=nil;s.finalProjectile=nil;s.finalTarget=nil
s.message=message
if canStop then stop(me)end
end
local function facingError(me,spot)
local rotation=Entity.GetRotation(me)
if not rotation then return nil end
local forward=rotation:GetForward()
if not forward then return nil end
local length=math.sqrt(forward.x*forward.x+forward.y*forward.y)
if length<0.0001 then return nil end
local rad=spot.yaw*math.pi/180
local dot=(forward.x*math.cos(rad)+forward.y*math.sin(rad))/length
return math.acos(math.max(-1,math.min(1,dot)))*180/math.pi
end
local function iceWall(me)
local ab=NPC.GetAbility(me,"invoker_ice_wall")
if not ab or Ability.GetLevel(ab)<1 or Ability.IsHidden(ab)then
return nil,"Ice Wall not invoked: invoke it first"
end
if not Ability.IsCastable(ab,NPC.GetMana(me))then
return nil,"Ice Wall unavailable (cooldown / mana / state)"
end
return ab
end
local function blocked(me)
return NPC.IsStunned(me)or NPC.IsSilenced(me)or NPC.IsChannellingAbility(me)
end
local function move(me,pos,now)
if now<(s.nextOrder or 0)then return end
s.nextOrder=now+0.15
Pull.moveStable(me,pos,now,"position")
end
local function beginTurn(me,pos,angle,now)
local rad=s.spot.yaw*math.pi/180
s.turnPoint=Vector(pos.x+math.cos(rad)*C.turnDistance,
pos.y+math.sin(rad)*C.turnDistance,pos.z)
s.phase="TURN"
s.turnAt,s.turnProgressAt,s.lastTurnError=now,now,angle
s.turnGraceUntil=now+C.turnGraceMs/1000
s.turnBestGap=C.turnDistance
Diagnostics.emit("TURN_MOVE","distance="..C.turnDistance.."; cast on endpoint arrival, no facing-angle check")
NPC.MoveTo(me,s.turnPoint)
end
local function correctPosition(me,dist,now)
s.retries=s.retries+1
if s.retries>3 then finish("Stopped: alignment failed after 3 corrections",true);return end
s.phase,s.bestDistance,s.progressAt,s.nextOrder="MOVE",dist,now,0
s.stableAt=nil
end
local function start(me,now,forcedSpot)
Diagnostics.emit("START_REQUEST","enabled="..tostring(ui.enabled:Get()).." autoPull="..tostring(true).." hero="..tostring(me~=nil))
if not me or not Entity.IsAlive(me)then
s.message="A living local Invoker is required"
return
end
if blocked(me)then s.message="Cannot start: stunned, silenced or channeling";return end
local ab,reason=iceWall(me)
if not ab then s.message=reason;return end
local spot=forcedSpot
local dist=spot and distance(Entity.GetAbsOrigin(me),spot.pos)
if not spot then s.message="No enabled Ice Wall spots";return end
if spot.enabled==false then s.message="This spot is disabled";return end
if dist>C.range then
s.message="TOO FAR";Diagnostics.emit("START_BLOCKED",string.format("TOO FAR distance=%.1f limit=%d",dist,C.range));return
end
local index=0
for i,v in ipairs(spots)do if v==spot then index=i;break end end
Diagnostics.emit("SPOT_SELECTED",string.format("spot=%d heroXYZ=%s spotXYZ=%s yaw=%.4f distance=%.1f anchor=%s autoPull=%s",
index,Diagnostics.pos(Entity.GetAbsOrigin(me)),Diagnostics.pos(spot.pos),spot.yaw,dist,Diagnostics.pos(spot.pull),tostring(true)))
if true and spot.pull2 and not spot.final then
s.message="Pull2 needs a Final Stand point; record it first"
Diagnostics.emit("BLOCKED",s.message);return
end
QuickCancel.capture()
Diagnostics.emit("ONE_SHOT","Input latched at launch; key release does not stop; new key/button cancels")
s.navMove=nil;s.motionWatch=nil
s.hero,s.spot=me,spot
s.runStartedAt=now
s.firstPullEmpty=false;s.wallCheckDone=false;s.wallSkipped=false
s.wallDone=false;s.dual=true and spot.pull2~=nil;s.firstTarget=nil
s.phase,s.message="MOVE","Moving to locked spot"
s.startedAt,s.nextOrder=now,0
s.retries,s.stableAt=0,nil
s.turnGraceUntil,s.turnPoint=nil,nil
s.progressAt,s.bestDistance=now,dist
s.lastTurnError,s.turnProgressAt=nil,now
if true then
s.routeSteps=spot.route==1 and{1,2,"wall","final"}or{1,"wall",2,"final"}
s.routeAt=0;s.routeTargets=0;s.pulledTargets={};s.routeConfigured=(spot.pull and 1 or 0)+(spot.pull2 and 1 or 0)
Pull.nextRoute(me,now)
end
end
function Pull.castWall(me,ab,now)
s.castAt,s.castCooldown=now,Ability.GetCooldown(ab)
s.castAbility=ab;s.castNextSample=now;s.castOrdersSeen=0
s.phase="CAST_WAIT";s.message="Cast API submitted; not yet confirmed"
Diagnostics.emit("WALL_CAST","short-turn endpoint reached; no facing validation; no post-turn settle delay; NO_PRECAST_STOP"
.." ability="..tostring(Pull.call(Ability.GetName,ab)).." index="..tostring(Pull.call(Entity.GetIndex,ab)))
Pull.castSample(me,ab,now)
local previous=Diagnostics.orderOrigin
Diagnostics.orderOrigin="icewall_cast"
local ok,result=pcall(Ability.CastNoTarget,ab,false,true,true,"iwa_wall_v327")
Diagnostics.orderOrigin=previous
Diagnostics.emit("WALL_CAST_RETURN","pcall="..tostring(ok).." result="..tostring(result).."; NOT proof of execution")
if not ok or result==false then finish("Ice Wall cast API failed; inspect log",false)end
end
function Pull.castSample(me,ab,now)
if now<(s.castNextSample or 0)then return end
s.castNextSample=now+0.25
Diagnostics.emit("WALL_CAST_STATE",string.format("age=%.3f cd=%s cdInitial=%s hidden=%s level=%s mana=%s cost=%s inAbilityPhase=%s stunned=%s silenced=%s channeling=%s",
now-(s.castAt or now),tostring(Pull.call(Ability.GetCooldown,ab)),tostring(s.castCooldown),
tostring(Pull.call(Ability.IsHidden,ab)),tostring(Pull.call(Ability.GetLevel,ab)),
tostring(Pull.call(NPC.GetMana,me)),tostring(Pull.call(Ability.GetManaCost,ab)),
tostring(Pull.call(Ability.IsInAbilityPhase,ab)),tostring(Pull.call(NPC.IsStunned,me)),
tostring(Pull.call(NPC.IsSilenced,me)),tostring(Pull.call(NPC.IsChannellingAbility,me))))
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
function Pull.startFinalAttack(me,now)
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE
local player=Players.GetLocal()
if not order or not player then finish("Final reached; attack-move API unavailable",true);return end
local pos=Entity.GetAbsOrigin(me)
local target=Pull.finalAttackTarget(me)
local toward=target and Entity.GetAbsOrigin(target)or s.spot.pull2 or s.spot.pull
local dx,dy=toward and toward.x-pos.x or 1,toward and toward.y-pos.y or 0
local len=math.sqrt(dx*dx+dy*dy)
if len<1 then dx,dy,len=1,0,1 end
local goal=Vector(pos.x+dx/len*40,pos.y+dy/len*40,pos.z)
s.phase="FINAL_ATTACK_WAIT";s.finalAttackAt=now;s.finalProjectile=false;s.finalTarget=target
s.finalFallback=false;s.castOrdersSeen=0
local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin="final_attack_move"
local ok,result=pcall(Player.PrepareUnitOrders,player,order,nil,goal,nil,
Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,me,
false,false,true,true,"iwa_final_attack_v327",false)
Diagnostics.orderOrigin=previous
Diagnostics.emit("FINAL_ATTACK_MOVE","goal="..Diagnostics.pos(goal).." offset=40 pcall="..tostring(ok).." result="..tostring(result).."; awaiting attack state")
if not ok or result==false then finish("Final attack-move API failed",false)end
end
function Pull.finalAttackTick(me,now)
if s.finalProjectile then finish("Final attack projectile observed; route complete",false);return end
local age=now-s.finalAttackAt
local attacking=Pull.call(NPC.IsAttacking,me)
if age>=0.15 and attacking==true then
Diagnostics.emit("FINAL_ATTACK_STATE","hero attacking; leaving order active")
finish("Final hero attacking; route complete",false);return
end
if age>=0.18 and not s.finalFallback then
s.finalFallback=true
local target=Pull.finalAttackTarget(me)
if target then
s.finalTarget=target
local player=Players.GetLocal()
local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin="final_attack_target_fallback"
local ok,result
if type(Player.AttackTarget)=="function"then
ok,result=pcall(Player.AttackTarget,player,me,target,false,true,true,"iwa_final_target_v327",false)
else
ok,result=pcall(Player.PrepareUnitOrders,player,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,
target,Entity.GetAbsOrigin(target),nil,Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
me,false,false,true,true,"iwa_final_target_v327",false)
end
Diagnostics.orderOrigin=previous
Diagnostics.emit("FINAL_ATTACK_FALLBACK","nearby visible neutral, within attack range; pcall="..tostring(ok).." result="..tostring(result))
else Diagnostics.emit("FINAL_ATTACK_STATE","no visible attackable neutral in range; attack-move left active")end
end
if age>=0.8 then finish("Final attack order left active; no projectile observed yet",false)end
end
function Pull.afterFinal(me,now)
s.phase="ALACRITY_WAIT";s.startedAt=now;s.castOrdersSeen=0
s.alacrity={at=now,step=1,next=now,cast=false}
Pull.alacrityTick(me,now)
end
function Pull.alacritySkip(me,now,reason)
Diagnostics.emit("ALACRITY_SKIP",reason)
s.alacrity=nil;Pull.startFinalAttack(me,now)
end
function Pull.alacrityTick(me,now)
local a=s.alacrity
if not a then Pull.startFinalAttack(me,now);return end
if blocked(me)then finish("Alacrity interrupted by hero state",true);return end
if now-a.at>4 then Pull.alacritySkip(me,now,"bounded invoke/cast timeout");return end
local ab=Pull.call(NPC.GetAbility,me,"invoker_alacrity")
local level=ab and Pull.call(Ability.GetLevel,ab)or 0
local shown=ab and type(level)=="number"and level>0 and Pull.call(Ability.IsHidden,ab)==false
if a.cast then
local cd=Pull.call(Ability.GetCooldown,ab)
local buff=Pull.call(NPC.HasModifier,me,"modifier_invoker_alacrity")
if buff==true or(type(cd)=="number"and cd>a.cd+0.05)then
Diagnostics.emit("ALACRITY_CONFIRMED","self buff/cooldown observed")
s.alacrity=nil;Pull.startFinalAttack(me,now)
elseif now-a.castAt>1 then Pull.alacritySkip(me,now,"self cast not confirmed")end
return
end
if shown then
if Pull.call(Ability.IsCastable,ab,NPC.GetMana(me))~=true then Pull.alacritySkip(me,now,"Alacrity not ready");return end
a.cd=Pull.call(Ability.GetCooldown,ab)or 0;a.cast=true;a.castAt=now
local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin="alacrity_self_cast"
local ok,result=pcall(Ability.CastTarget,ab,me,false,true,false,"iwa_alacrity_v327")
Diagnostics.orderOrigin=previous
Diagnostics.emit("ALACRITY_SELF_CAST","submitted; waiting for confirmation")
if not ok or result==false then Pull.alacritySkip(me,now,"self cast API failed")end
return
end
if now<a.next then return end
if a.step>4 then
if now-a.next>0.8 then Pull.alacritySkip(me,now,"Invoke did not expose Alacrity")end
return
end
local wex=Pull.call(NPC.GetAbility,me,"invoker_wex")
local exort=Pull.call(NPC.GetAbility,me,"invoker_exort")
local invoke=Pull.call(NPC.GetAbility,me,"invoker_invoke")
local wl=wex and Pull.call(Ability.GetLevel,wex)or 0
local el=exort and Pull.call(Ability.GetLevel,exort)or 0
if type(wl)~="number"or wl<1 or type(el)~="number"or el<1 or not invoke
or Pull.call(Ability.IsCastable,invoke,NPC.GetMana(me))~=true then
Pull.alacritySkip(me,now,"Wex/Exort unlearned or Invoke unavailable");return
end
if a.step<=4 then
local cast=a.step<=2 and wex or(a.step==3 and exort or invoke)
local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin="alacrity_orb_invoke"
local ok,result=pcall(Ability.CastNoTarget,cast,false,true,false,"iwa_alacrity_invoke_v327")
Diagnostics.orderOrigin=previous
if not ok or result==false then Pull.alacritySkip(me,now,"orb/Invoke API failed");return end
a.step=a.step+1;a.next=now+0.08
if a.step==5 then Diagnostics.emit("ALACRITY_INVOKE","Wex Wex Exort Invoke submitted")end
elseif now-a.next>0.8 then Pull.alacritySkip(me,now,"Invoke did not expose Alacrity")end
end
function Pull.finalTick(me,now)
local goal=s.spot.final
if not goal then finish("Missing final stand point",true);return end
local gap=distance(Entity.GetAbsOrigin(me),goal)
s.message=string.format("FINAL_MOVE | distance %.1f",gap)
if gap<=20 then
Pull.afterFinal(me,now)
return
end
if gap<s.bestDistance-8 then s.bestDistance=gap;s.progressAt=now end
if Pull.motionStalled(s,me,now,4)then finish("Final stand move stuck",true);return end
move(me,goal,now)
end
local function autoTick()
local now=time()
if not active()then return end
local me=localHero()
if not me or me~=s.hero or not Entity.IsAlive(me)then finish("Cancelled: hero unavailable",false);return end
if now<s.startedAt or now-s.startedAt>C.timeout then finish("Stopped: total timeout",true);return end
if s.phase=="CAST_WAIT"then
local ab=s.castAbility or NPC.GetAbility(me,"invoker_ice_wall")
Pull.castSample(me,ab,now)
if ab and Ability.GetCooldown(ab)>s.castCooldown+0.05 then
Diagnostics.emit("WALL_CONFIRMED","cooldown increased")
s.wallDone=true
if true and s.routeSteps then Pull.nextRoute(me,now)
else finish("Ice Wall cast confirmed",false)end
elseif now-s.castAt>2.5 then
finish("Cast not confirmed; no automatic retry",false)
end
return
end
if s.phase=="ALACRITY_WAIT"then Pull.alacrityTick(me,now);return end
if s.phase=="FINAL_ATTACK_WAIT"then Pull.finalAttackTick(me,now);return end
if blocked(me)then finish("Stopped: stunned, silenced or channeling",true);return end
if s.wallDone and not true then finish("Post-wall pull cancelled",true);return end
if s.phase=="FINAL_MOVE"then Pull.finalTick(me,now);return end
local ab,reason
if not s.wallDone then
ab,reason=iceWall(me)
if not ab then finish(reason,true);return end
end
if s.phase=="PULL_SEARCH"or s.phase=="PULL_APPROACH"or s.phase=="PULL_ATTACK"then
Pull.tick(me,now)
if s.phase=="FINAL_MOVE"then Pull.finalTick(me,now);return end
if not active()or s.phase~="MOVE"then return end
end
local pos=Entity.GetAbsOrigin(me)
local dist=distance(pos,s.spot.pos)
local angle=Pull.call(facingError,me,s.spot)
local posOK=dist<=C.position
s.message=string.format("%s | distance %.0f | angle=%s (not checked)",s.phase,dist,tostring(angle))
if s.phase=="MOVE"then
local innerRadius=math.min(20,C.position*0.35)
if dist<=innerRadius then
stop(me)
s.phase="ARRIVAL_WAIT";s.arrivalAt=now
Diagnostics.emit("ARRIVAL_WAIT","stopped at Ice Wall point; wait="..C.arrivalWaitMs.."ms before turn/cast")
else
if dist<s.bestDistance-8 then s.bestDistance,s.progressAt=dist,now end
if Pull.motionStalled(s,me,now,4)then finish("Stopped: no movement for 4 seconds",true);return end
move(me,s.spot.pos,now)
end
elseif s.phase=="ARRIVAL_WAIT"then
if now-s.arrivalAt<C.arrivalWaitMs/1000 then return end
Diagnostics.emit("ARRIVAL_READY",string.format("waited=%.3f",now-s.arrivalAt))
if not posOK then correctPosition(me,dist,now)
elseif Pull.quickCheck2(me,now)then return
else beginTurn(me,pos,angle,now)end
elseif s.phase=="TURN"then
if not s.turnPoint then finish("Turn endpoint missing",true);return end
local gap=distance(pos,s.turnPoint)
if not posOK then finish("Stopped: short turn left safe casting position",true);return end
if gap<=C.turnArrival then
Diagnostics.emit("TURN_ARRIVED",string.format("remaining=%.2f; cast without facing validation",gap))
Pull.castWall(me,ab,now);return
end
if gap<(s.turnBestGap or C.turnDistance)-1 then
s.turnBestGap=gap;s.turnProgressAt=now
end
if now-s.turnProgressAt>2.5 or now-s.turnAt>4 then
finish("Stopped: short turn endpoint not reached",true);return
end
end
end
local function wrap(a)return(a+180)%360-180 end
local function atan2(y,x)
if math.atan2 then return math.atan2(y,x)end
if x>0 then return math.atan(y/x)end
if x<0 then return math.atan(y/x)+(y>=0 and math.pi or-math.pi)end
if y>0 then return math.pi/2 end
if y<0 then return-math.pi/2 end
return 0
end
local function log(text)
Diagnostics.emit("EVENT",text)
end
function Pull.call(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...)
if ok then return a,b end
return nil
end
function Pull.moveStable(me,goal,now,kind)
local pos=Entity.GetAbsOrigin(me)
local n=s.navMove
local changed=not n or n.phase~=s.phase or n.kind~=kind or distance(n.goal,goal)>8
if changed then
n={goal=Vector(goal.x,goal.y,goal.z),phase=s.phase,kind=kind,
sample=Vector(pos.x,pos.y,pos.z),movedAt=now,sentAt=-math.huge}
s.navMove=n
end
if distance(n.sample,pos)>=8 then n.sample=Vector(pos.x,pos.y,pos.z);n.movedAt=now end
local running=Pull.call(NPC.IsRunning,me)
if not changed and now-n.sentAt<0.45 then return true,nil,false end
if not changed and now-n.movedAt<0.65 and running~=false then return true,nil,false end
if not changed and now-n.movedAt<0.45 then return true,nil,false end
local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin=kind.."_move"
local ok,result=pcall(NPC.MoveTo,me,n.goal)
Diagnostics.orderOrigin=previous
n.sentAt=now
return ok,result,true
end
function Pull.motionStalled(owner,me,now,seconds)
local pos=Entity.GetAbsOrigin(me)
local watch=owner.motionWatch
if not watch or watch.phase~=s.phase then
watch={phase=s.phase,pos=Vector(pos.x,pos.y,pos.z),at=now};owner.motionWatch=watch
end
if distance(watch.pos,pos)>=12 then watch.pos=Vector(pos.x,pos.y,pos.z);watch.at=now end
return now-watch.at>seconds
end
function Pull.mouseDown()
local code=Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_MOUSE1
return code and Pull.call(Input and Input.IsKeyDown,code,true)or false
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
function Pull.describe(ent)
if not ent then return"nil"end
local parts={"index="..tostring(Pull.call(Entity.GetIndex,ent)),
"name="..tostring(Pull.call(NPC.GetUnitName,ent)),
"waiting="..tostring(Pull.call(NPC and NPC.IsWaitingToSpawn,ent)),
"activity="..tostring(Pull.call(NPC and NPC.GetActivity,ent))}
for _,name in ipairs({"INVULNERABLE","ATTACK_IMMUNE","UNSELECTABLE","OUT_OF_GAME","DISARMED","STUNNED","COMMAND_RESTRICTED"})do
parts[# parts+1]=name.."="..tostring(Pull.state(ent,name))
end
return table.concat(parts," ")
end
function Pull.neutral(ent)
if not ent or not Pull.call(Entity and Entity.IsAlive,ent)or not Pull.visible(ent)then return false end
local name=Pull.call(NPC and NPC.GetUnitName,ent)
if type(name)~="string"or not name:match("^npc_dota_neutral_")then return false end
local team=Pull.call(Entity and Entity.GetTeamNum,ent)
return team==4 and Pull.blocked(ent)==nil
end
function Pull.issueAttack(me,now,pos,hp,retry)
local p=s.pull
local player=Players.GetLocal()
if not p or not player then finish("Pull attack: local player unavailable",true);return end
if not retry then
p.hp=hp;p.damaged=false;p.start=Vector(pos.x,pos.y,pos.z)
p.x,p.y,p.at=pos.x,pos.y,now
p.projectileFired=false;p.attackIssuedAt=now;p.attackRetried=false
end
s.phase="PULL_ATTACK"
local path=type(Player.AttackTarget)=="function"and"AttackTarget"or"PrepareUnitOrders"
Diagnostics.emit("ATTACK_SUBMIT","path="..path.." queue=false callback=true execute_fast=true force_minimap=false identifier=iwa_pull_attack_v327"
.." hp="..tostring(hp).." targetXYZ="..Diagnostics.pos(pos).." heroXYZ="..Diagnostics.pos(Entity.GetAbsOrigin(me)))
Diagnostics.emit("ATTACK_HERO_STATE",Pull.describe(me))
Diagnostics.emit("ATTACK_TARGET_STATE",Pull.describe(p.target))
local previous=Diagnostics.orderOrigin
Diagnostics.orderOrigin="explicit_pull_attack"
local ok,result
if path=="AttackTarget"then
ok,result=pcall(Player.AttackTarget,player,me,p.target,false,true,true,"iwa_pull_attack_v327",false)
else
ok,result=pcall(Player.PrepareUnitOrders,player,
Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,p.target,pos,nil,
Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,me,
false,false,true,true,"iwa_pull_attack_v327",false)
end
Diagnostics.orderOrigin=previous
Diagnostics.emit("ATTACK_RETURN","path="..path.." pcall="..tostring(ok).." result="..tostring(result).."; return is NOT engine acceptance")
if not ok or result==false then finish("Auto Pull: attack API failed; inspect log",true);return end
s.message="Attack sent; waiting for our attack projectile to launch"
end
function Pull.approach(me,now)
local p=s.pull
local pos=Pull.call(Entity.GetAbsOrigin,p.target)
local heroPos=Entity.GetAbsOrigin(me)
local hp=Pull.call(Entity.GetHealth,p.target)
local range=Pull.call(NPC and NPC.GetAttackRange,me)
if not pos or type(hp)~="number"or type(range)~="number"or range<1 then
finish("Pull approach: target data or attack range unavailable",true);return
end
local gap=distance(pos,heroPos)
local desired=math.max(1,range-75)
local attackGate=math.max(1,range-40)
if gap<=attackGate then
Diagnostics.emit("APPROACH_READY",string.format("distance=%.1f attackRange=%.1f; submitting one attack",gap,range))
Pull.issueAttack(me,now,pos,hp);return
end
if gap<p.bestGap-10 then p.bestGap=gap;p.approachProgress=now end
if Pull.motionStalled(p,me,now,3)then
finish("Pull approach stuck: not getting closer to neutral",true);return
end
if now<p.nextApproach then return end
local dx,dy=(pos.x-heroPos.x)/gap,(pos.y-heroPos.y)/gap
local travel=gap-desired
if not p.approachGoal or not p.approachTargetPos or distance(pos,p.approachTargetPos)>80
or distance(heroPos,p.approachGoal)<=20 then
p.approachGoal=Vector(heroPos.x+dx*travel,heroPos.y+dy*travel,heroPos.z)
p.approachTargetPos=Vector(pos.x,pos.y,pos.z)
end
local goal=p.approachGoal
if World and type(World.GetGroundZ)=="function"then
local z=Pull.call(World.GetGroundZ,goal.x,goal.y)
if type(z)=="number"and z==z and math.abs(z)<5000 then goal=Vector(goal.x,goal.y,z)end
end
p.nextApproach=now+0.5
local ok,result,issued=Pull.moveStable(me,goal,now,"pull_approach")
if issued then Diagnostics.emit("APPROACH_MOVE",string.format("distance=%.1f desired=%.1f goal=%s pcall=%s result=%s",
gap,desired,Diagnostics.pos(goal),tostring(ok),tostring(result)))end
if not ok or result==false then finish("Pull approach move rejected",true)end
end
function Pull.nextRoute(me,now)
s.routeAt=s.routeAt+1
local step=s.routeSteps[s.routeAt]
s.pull=nil;s.nextOrder=0;s.navMove=nil;s.motionWatch=nil;s.startedAt=now
if type(step)=="number"then Pull.begin(me,s.spot,now,step);return end
if step=="wall"then
s.wallCheckDone=false;s.phase="MOVE"
s.bestDistance=distance(Entity.GetAbsOrigin(me),s.spot.pos);s.progressAt=now
return
end
if step=="final"then
if not s.spot.final then finish("No Final Stand recorded",false);return end
s.phase="FINAL_MOVE";s.bestDistance=distance(Entity.GetAbsOrigin(me),s.spot.final);s.progressAt=now
Pull.finalTick(me,now);return
end
finish("Route complete",false)
end
function Pull.advance(me,now,stage,reason)
Diagnostics.emit("PULL_ADVANCE","stage="..tostring(stage).." reason="..reason)
if reason=="attack projectile launched"then s.routeTargets=(s.routeTargets or 0)+1 end
Pull.nextRoute(me,now)
end
function Pull.findTarget(me,anchor,stage,verbose,ignoreHeroLimit)
local list=Pull.call(NPCs.GetAll)
if type(list)~="table"then finish("Auto Pull: cannot enumerate neutrals",true);return nil end
local target,best
local myPos=Entity.GetAbsOrigin(me)
local counts={total=0,named=0,visible=0,eligible=0,inRadius=0,inHeroRange=0}
local samples={}
for _,ent in pairs(list)do
counts.total=counts.total+1
local name=Pull.call(NPC and NPC.GetUnitName,ent)
local seen=Pull.visible(ent)
local pos=seen and Pull.call(Entity.GetAbsOrigin,ent)or nil
local delta=pos and distance(pos,anchor)
local heroDistance=pos and distance(pos,myPos)
local named=type(name)=="string"and name:match("^npc_dota_neutral_")~=nil
local eligible=Pull.neutral(ent)and not(s.pulledTargets and s.pulledTargets[ent])
if named then counts.named=counts.named+1 end
if named and seen then counts.visible=counts.visible+1 end
if eligible then counts.eligible=counts.eligible+1 end
if delta and delta<=C.pullRadius then
if eligible then counts.inRadius=counts.inRadius+1 end
if eligible and(ignoreHeroLimit or heroDistance<=C.pullMaxRange)then
counts.inHeroRange=counts.inHeroRange+1
if not best or delta<best then target,best=ent,delta end
end
end
if delta and delta<=1000 and type(name)=="string"then
samples[# samples+1]={dist=delta,text=string.format("name=%s team=%s alive=%s visible=%s eligible=%s campDist=%.1f heroDist=%.1f xyz=%s",
name,tostring(Pull.call(Entity.GetTeamNum,ent)),tostring(Pull.call(Entity.IsAlive,ent)),tostring(seen),tostring(eligible),
delta,heroDistance,Diagnostics.pos(pos)).." blocked="..tostring(Pull.blocked(ent)).." index="..tostring(Pull.call(Entity.GetIndex,ent))}
end
end
if verbose then
Diagnostics.emit("PULL_SCAN",string.format("all=%d neutralName=%d visibleNeutral=%d eligible=%d withinCamp=%d withinHero=%d campRadius=%d maxHeroDistance=%d",
counts.total,counts.named,counts.visible,counts.eligible,counts.inRadius,counts.inHeroRange,C.pullRadius,C.pullMaxRange))
table.sort(samples,function(a,b)return a.dist<b.dist end)
for i=1,math.min(# samples,12)do Diagnostics.emit("PULL_CANDIDATE",samples[i].text)end
end
return target
end
function Pull.lockTarget(me,target,stage,now)
local hp=Pull.call(Entity.GetHealth,target)
if type(hp)~="number"then finish("Auto Pull: cannot read neutral HP for confirmation",true);return end
local player=Players.GetLocal()
if not player then finish("Auto Pull: no local player",true);return end
local myPos=Entity.GetAbsOrigin(me)
local pos=Entity.GetAbsOrigin(target)
s.startedAt=now
s.phase="PULL_APPROACH"
s.pull={stage=stage,anchor=stage==2 and s.spot.pull2 or s.spot.pull,target=target,startedAt=now,hp=hp,damaged=false,
x=pos.x,y=pos.y,start=Vector(pos.x,pos.y,pos.z),at=now,projectileFired=false,
heroStart=Vector(myPos.x,myPos.y,myPos.z),nextTelemetry=now,ordersSeen=0,
bestGap=distance(pos,myPos),approachProgress=now,nextApproach=0}
s.message="Pull: approaching neutral before attack"
Pull.approach(me,now)
end
function Pull.begin(me,spot,now,stage)
stage=stage or 1
local anchor=stage==2 and spot.pull2 or spot.pull
Diagnostics.emit("PULL_STAGE","stage="..stage)
if not anchor then
Pull.advance(me,now,stage,"camp not recorded; skip optional pull");return
end
if not NPCs or type(NPCs.GetAll)~="function"then finish("Auto Pull: NPCs.GetAll unavailable",true);return end
if not Player or type(Player.PrepareUnitOrders)~="function"or not Enum or not Enum.UnitOrder
or not Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET then
finish("Auto Pull: explicit attack order API unavailable",true);return
end
local myPos=Entity.GetAbsOrigin(me)
s.phase="PULL_SEARCH";s.startedAt=now
s.pull={stage=stage,anchor=Vector(anchor.x,anchor.y,anchor.z),startedAt=now,
bestSearchGap=distance(myPos,anchor),searchProgressAt=now,nextSearchMove=0,
nextScan=0,nextScanLog=0,ordersSeen=0}
Diagnostics.emit("PULL_SEARCH_BEGIN","stage="..stage.." recordedCamp="..Diagnostics.pos(anchor).."; walk for normal vision if no visible target")
Pull.search(me,now)
end
function Pull.campVisible(anchor)
if not FogOfWar or type(FogOfWar.IsPointVisible)~="function"then return nil end
for _,offset in ipairs({{0,0},{180,0},{-180,0},{0,180},{0,-180}})do
local value=Pull.call(FogOfWar.IsPointVisible,Vector(anchor.x+offset[1],anchor.y+offset[2],anchor.z))
if value==false then return false elseif value~=true then return nil end
end
return true
end
function Pull.quickCheck2(me,now)
if s.wallCheckDone or not s.routeSteps then return false end
s.wallCheckDone=true
if(s.routeTargets or 0)>0 or(s.routeConfigured or 0)==0 then return false end
for i=s.routeAt+1,# s.routeSteps do
local stage=s.routeSteps[i]
local anchor=stage==1 and s.spot.pull or(stage==2 and s.spot.pull2 or nil)
if anchor then
local target=Pull.findTarget(me,anchor,stage,true,true)
if not active()then return true end
if target then return false end
end
end
Diagnostics.emit("EMPTY_ROUTE_END","all configured camps empty; no wall or Final")
finish("All camps empty; ended without Ice Wall or final movement",true);return true
end
function Pull.search(me,now)
local p=s.pull
if not p then return end
if now-p.startedAt>C.searchTimeout then finish("Camp search timed out before verification; stopped",true);return end
if now>=p.nextScan then
p.nextScan=now+0.10
local verbose=now>=p.nextScanLog
if verbose then p.nextScanLog=now+1 end
local target=Pull.findTarget(me,p.anchor,p.stage,verbose)
if s.phase~="PULL_SEARCH"then return end
if target then Pull.lockTarget(me,target,p.stage,now);return end
end
local heroPos=Entity.GetAbsOrigin(me)
local gap=distance(heroPos,p.anchor)
local visible=Pull.campVisible(p.anchor)
local closeLimit=visible==false and C.searchMin or C.searchArrival
s.message=string.format("PULL_SEARCH%d | camp distance %.0f | vision=%s",p.stage,gap,tostring(visible))
if visible==true or gap<=closeLimit+5 then
if not p.visionReadyAt then
stop(me);p.visionReadyAt=now+C.searchWait
Diagnostics.emit("CAMP_VISION_WAIT","stage="..p.stage.." distance="..string.format("%.1f",gap).." vision="..tostring(visible))
end
if now>=p.visionReadyAt then
local target=Pull.findTarget(me,p.anchor,p.stage,true)
if s.phase~="PULL_SEARCH"then return end
if target then Pull.lockTarget(me,target,p.stage,now);return end
if p.stage==1 then s.firstPullEmpty=true end
Diagnostics.emit("PULL_EMPTY","stage="..p.stage.." no attackable target after completed short probe; firstPullEmpty="..tostring(s.firstPullEmpty))
if s.routeConfigured==1 and(s.routeTargets or 0)==0 then
Diagnostics.emit("EMPTY_ROUTE_END","single configured camp empty; end immediately")
finish("All camps empty; ended without Ice Wall or final movement",true);return
end
Pull.advance(me,now,p.stage,"no target after completed short probe")
end
return
end
p.visionReadyAt=nil
if gap<p.bestSearchGap-8 then p.bestSearchGap=gap;p.searchProgressAt=now end
if Pull.motionStalled(p,me,now,4)then finish("Camp search blocked: cannot reach vision position",true);return end
if now>=p.nextSearchMove then
p.nextSearchMove=now+0.25
if not p.searchGoal or(p.searchStopGap==C.searchArrival and distance(heroPos,p.searchGoal)<=20)then
local stopGap=p.searchGoal and C.searchMin or(gap>C.searchArrival+10 and C.searchArrival or C.searchMin)
local travel=math.max(0,gap-stopGap)
p.searchGoal=Vector(heroPos.x+(p.anchor.x-heroPos.x)/gap*travel,heroPos.y+(p.anchor.y-heroPos.y)/gap*travel,p.anchor.z)
p.searchStopGap=stopGap
end
local ok,result,issued=Pull.moveStable(me,p.searchGoal,now,"camp_vision")
if issued then Diagnostics.emit("CAMP_VISION_MOVE","stage="..p.stage.." distance="..string.format("%.1f",gap).." stopGap="..p.searchStopGap.." pcall="..tostring(ok))end
if not ok or result==false then finish("Camp vision movement API failed",true)end
end
end
function Pull.tick(me,now)
local p=s.pull
if not p or not true then finish("Auto Pull cancelled",true);return end
if s.phase=="PULL_SEARCH"then Pull.search(me,now);return end
if s.phase=="PULL_ATTACK"and p.projectileFired then
Diagnostics.emit("PULL_CONFIRMED","our attack projectile launched; no HP/chase wait; delay="
..string.format("%.3f",now-(p.projectileAt or now)).." stage="..tostring(p.stage))
s.pulledTargets=s.pulledTargets or{};s.pulledTargets[p.target]=true
Pull.advance(me,now,p.stage,"attack projectile launched")
return
end
if now-p.startedAt>C.pullTimeout then
log("PULL_FAILED: no matching local attack projectile observed")
finish(s.wallDone and"Pull2 not confirmed: timed out; stopped before final stand"or"Pull1 not confirmed: timed out; no Ice Wall cast",true);return
end
if not Pull.neutral(p.target)then
Diagnostics.emit("PULL_RESCAN","target died or left vision; search recorded camp again")
Pull.begin(me,s.spot,now,p.stage);return
end
local pos=Pull.call(Entity.GetAbsOrigin,p.target)
local hp=Pull.call(Entity.GetHealth,p.target)
if not pos or type(hp)~="number"then finish("Pull target data unavailable",true);return end
if hp<p.hp-0.5 then p.damaged=true end
if s.phase=="PULL_ATTACK"and not p.attackRetried then
local attacking=Pull.call(NPC and NPC.IsAttacking,me)
local elapsed=now-p.attackIssuedAt
if(attacking==false and elapsed>=C.retryDelay)or(attacking==nil and elapsed>=0.5)then
p.attackRetried=true
Diagnostics.emit("ATTACK_RETRY","one extra attack; no windup observed; elapsed="..string.format("%.3f",elapsed))
Pull.issueAttack(me,now,pos,hp,true)
if not active()then return end
end
end
if now>=p.nextTelemetry then
local heroPos=Entity.GetAbsOrigin(me)
Diagnostics.emit("PULL_TELEMETRY",string.format(
"age=%.2f heroXYZ=%s heroMoved=%.1f targetXYZ=%s targetMoved=%.1f distance=%.1f attackRange=%s attacking=%s running=%s hpNow=%.1f hpInitial=%.1f damaged=%s",
now-p.startedAt,Diagnostics.pos(heroPos),distance(heroPos,p.heroStart),Diagnostics.pos(pos),distance(pos,p.start),
distance(heroPos,pos),tostring(Pull.call(NPC and NPC.GetAttackRange,me)),tostring(Pull.call(NPC and NPC.IsAttacking,me)),
tostring(Pull.call(NPC and NPC.IsRunning,me)),hp,p.hp,tostring(p.damaged)))
p.nextTelemetry=now+0.75
end
if s.phase=="PULL_APPROACH"then Pull.approach(me,now);return end
s.message=string.format("PULL_ATTACK | waiting for our projectile | %.1fs",now-p.startedAt)
end
local function pointIndex(spot)
for i,v in ipairs(spots)do if v==spot then return i end end
return 0
end
local function selected(pos)
local index=ui.target:Get()
if index and index>0 and spots[index]then return spots[index]end
return nearest(pos)
end
local function snapshot(me,label,target)
local pos=Entity.GetAbsOrigin(me)
local rot=Entity.GetRotation(me)
local f=rot and rot:GetForward()
if not f or f.x*f.x+f.y*f.y<0.000001 then error("Cannot read facing vector")end
local yaw=(atan2(f.y,f.x)*180/math.pi)%360
local raw=rot.yaw
return{label=label,at=time(),pos=Vector(pos.x,pos.y,pos.z),yaw=yaw,
raw=type(raw)=="number"and raw or nil,fx=f.x,fy=f.y,fz=f.z,
distance=target and distance(pos,target.pos)or nil,
error=target and wrap(yaw-target.yaw)or nil}
end
local function export(spot,prefix)
local anchor=spot.pull and string.format(", pull = Vector(%.3f, %.3f, %.3f)",spot.pull.x,spot.pull.y,spot.pull.z)or""
for _,key in ipairs({"pull2","final"})do
local v=spot[key]
if v then anchor=anchor..string.format(", %s = Vector(%.3f, %.3f, %.3f)",key,v.x,v.y,v.z)end
end
local text=string.format("{pos = Vector(%.3f, %.3f, %.3f), yaw = %.4f%s},",
spot.pos.x,spot.pos.y,spot.pos.z,spot.yaw,anchor)
log((prefix or"")..text)
return text
end
local function diagActive()return false end
local function interrupt(reason)
if active()then finish(reason,true)end
if diagActive()then
if d.phase~="CAPTURE"then stop(d.hero)end
d.phase="DONE";d.reason=reason
end
end
local function refreshTargets()
local names={"Nearest"}
for i=1,# spots do names[# names+1]="Spot "..i end
local index=ui.target:Get()
ui.target:Update(names)
ui.target:Set(math.min(index or 0,# spots))
end
local function pointEditAllowed()
if active()or diagActive()then
debugMessage="Stop the current run before editing points";return false
end
return true
end
local function beginEdit()
confirmation=nil
end
local function completeEdit(message)
d={phase="IDLE",rows={},reason="Point list changed"}
savePoints()
debugMessage=message.." | "..storageStatus
log(debugMessage)
end
local function editPoint(me,calibrate)
if not pointEditAllowed()then return end
local row=snapshot(me,"RECORDED")
local index
if calibrate then
index=ui.target:Get()
if not index or index<1 or not spots[index]then
debugMessage="Select a numbered Spot first; calibration does not use Nearest";return
end
beginEdit()
spots[index]={pos=row.pos,yaw=row.yaw,pull=spots[index].pull,pull2=spots[index].pull2,final=spots[index].final,route=spots[index].route or 0,enabled=spots[index].enabled~=false}
else
for i,spot in ipairs(spots)do
if distance(row.pos,spot.pos)<80 then
ui.target:Set(i)
debugMessage="Near existing Spot "..i.."; no duplicate added. Use Calibrate Selected Spot Here."
return
end
end
if# spots>=64 then debugMessage="Point limit reached (64). Delete unused points first.";return end
beginEdit()
spots[# spots+1]={pos=row.pos,yaw=row.yaw}
index=# spots
refreshTargets()
end
ui.target:Set(index)
captured={row=row,index=index,code=export(spots[index],"Spot "..index..": ")}
completeEdit((calibrate and"Calibrated Spot "or"Added Spot ")..index)
end
local function confirmAction(action,index)
if confirmation and confirmation.action==action and confirmation.index==index
and time()>=confirmation.at and time()-confirmation.at<=5 then
confirmation=nil;return true
end
confirmation={action=action,index=index,at=time()}
debugMessage="CONFIRM: "..action..(index and" Spot "..index or"").."; click the same button again within 5 seconds"
return false
end
function Diagnostics.showPage()
local count=# Diagnostics.pages
if count==0 then debugMessage="Click Export Debug Log first";return end
Diagnostics.page=math.max(1,math.min(Diagnostics.page,count))
local text=string.format("IWA_LOG v3.27 PAGE %d/%d | ",Diagnostics.page,count)..Diagnostics.pages[Diagnostics.page]
ui.logText:Set(text)
debugMessage=string.format("Log page %d/%d: copy Exported Log with Ctrl+A, Ctrl+C%s",Diagnostics.page,count,
ui.logText:Get()==text and""or"; field truncated: copy IWA_LOG_BEGIN..IWA_LOG_END from framework debug.log")
end
function Diagnostics.exportAll()
local entries={
"VERSION=3.21",
"enabled="..tostring(ui.enabled:Get()).." autoPull="..tostring(true).." debug="..tostring(ui.debug:Get()),
"currentPhase="..tostring(s.phase).." currentMessage="..tostring(s.message),
"storage="..tostring(storageStatus),
"APIs NPCs.GetAll="..tostring(NPCs and type(NPCs.GetAll)).." PrepareUnitOrders="..tostring(Player and type(Player.PrepareUnitOrders))
.." ATTACK_TARGET="..tostring(Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET)
.." IsDormant="..tostring(Entity and type(Entity.IsDormant)).." IsVisible="..tostring(NPC and type(NPC.IsVisible))
.." FogOfWar.IsPointVisible="..tostring(FogOfWar and type(FogOfWar.IsPointVisible)),
"POINTS="..packPoints(spots)
}
for _,entry in ipairs(Diagnostics.events)do entries[# entries+1]=entry end
if Log and type(Log.Write)=="function"then
pcall(Log.Write,"[Ice Wall Assist] IWA_LOG_BEGIN v3.27")
for _,entry in ipairs(entries)do pcall(Log.Write,"[Ice Wall Assist] "..entry)end
pcall(Log.Write,"[Ice Wall Assist] IWA_LOG_END")
end
local full=table.concat(entries," || ")
Diagnostics.pages={full};Diagnostics.page=1
local header="IWA_LOG v3.27 PAGE 1/1 | "
ui.logText:Set(header..full)
if ui.logText:Get()~=header..full then
local size=2000
while size>=100 do
local test=string.rep("x",size)
ui.logText:Set("IWA_LOG v3.27 PAGE 999/999 | "..test)
if ui.logText:Get()=="IWA_LOG v3.27 PAGE 999/999 | "..test then break end
size=math.floor(size/2)
end
size=math.max(64,size)
Diagnostics.pages={}
for i=1,# full,size do Diagnostics.pages[# Diagnostics.pages+1]=full:sub(i,i+size-1)end
end
Diagnostics.showPage()
end
local function managePoints(action,me)
if action=="log_export"then Diagnostics.exportAll();return end
if action=="log_prev"then Diagnostics.page=Diagnostics.page-1;Diagnostics.showPage();return end
if action=="log_next"then Diagnostics.page=Diagnostics.page+1;Diagnostics.showPage();return end
if action=="export"then
local text=packPoints(spots)
ui.exportText:Set(text)
log("EXPORT_BEGIN "..# spots.." spots; "..storageStatus)
log(text)
log("local spots = {")
for _,spot in ipairs(spots)do export(spot,"  ")end
log("}");log("EXPORT_END")
local full=ui.exportText:Get()==text
debugMessage=full and"Export ready: click Exported Spots, Ctrl+A, Ctrl+C; paste the entire IWA6 code."
or"Export field truncated; copy EXPORT_BEGIN..EXPORT_END from framework log instead."
return
end
if not pointEditAllowed()then return end
if action=="final_record"then
local index=ui.target:Get()
if not index or index<1 or not spots[index]then debugMessage="Select a numbered Spot first";return end
local pos=Entity.GetAbsOrigin(me)
if distance(pos,spots[index].pos)>2500 then debugMessage="Final stand too far from Ice Wall spot";return end
beginEdit();spots[index].final=Vector(pos.x,pos.y,pos.z)
completeEdit("Recorded final stand for Spot "..index);return
end
if action=="pull2_clear"or action=="final_clear"then
local index=ui.target:Get()
if not index or index<1 or not spots[index]then debugMessage="Select a numbered Spot first";return end
local key=action=="pull2_clear"and"pull2"or"final"
if not confirmAction("clear "..key,index)then return end
beginEdit();spots[index][key]=nil;pullArmed=nil
completeEdit("Cleared "..key.." for Spot "..index);return
end
if action=="pull_record"or action=="pull2_record"then
if pullArmed then pullArmed=nil;debugMessage="Pull recording cancelled";return end
local index=ui.target:Get()
if not index or index<1 or not spots[index]then debugMessage="Select a numbered Spot before recording its camp";return end
pullArmed={index=index,spot=spots[index],field=action=="pull2_record"and"pull2"or"pull"}
debugMessage="Recording "..pullArmed.field.." camp for Spot "..index..": close menu, then LEFT-CLICK the camp. Click this button again to cancel."
return
end
if action=="pull_clear"then
local index=ui.target:Get()
if not index or index<1 or not spots[index]then debugMessage="Select a numbered Spot first";return end
if not confirmAction("clear pull anchor",index)then return end
beginEdit();spots[index].pull=nil;pullArmed=nil
completeEdit("Cleared pull anchor for Spot "..index);return
end
pullArmed=nil
if action=="record"or action=="calibrate"then editPoint(me,action=="calibrate");return end
if action=="delete"then
local index=ui.target:Get()
if not index or index<1 or not spots[index]then debugMessage="Select a numbered Spot to delete (not Nearest)";return end
if# spots<=1 then debugMessage="Keep at least one spot; record a replacement before deleting";return end
if not confirmAction("delete",index)then return end
beginEdit();table.remove(spots,index);captured=nil
refreshTargets();ui.target:Set(math.min(index,# spots))
completeEdit("Deleted Spot "..index.."; later point numbers shifted")
elseif action=="reset"then
if not confirmAction("restore built-ins",nil)then return end
beginEdit();spots=clonePoints(builtins);captured=nil
refreshTargets();ui.target:Set(3)
completeEdit("Restored 11 supplied spots, anchors and route settings; custom edits removed")
end
end
local SpotIcons={size=32,request=nil,swallow=false,cancel=false,texture=nil,loadTried=false,editing=nil,anim={}}
function SpotIcons.beginFrame(me)
SpotIcons.frame={now=time(),dt=Pull.call(GlobalVars and GlobalVars.GetAbsFrameTime),
screen=Pull.call(Render.ScreenSize),captured=Input.IsInputCaptured(),running=active(),heroPos=Entity.GetAbsOrigin(me)}
local label,ready,cd=SpotIcons.readStatus(me)
SpotIcons.frame.label=label;SpotIcons.frame.ready=ready;SpotIcons.frame.cd=cd
end
function SpotIcons.visible(widget,value)
SpotIcons.visibility=SpotIcons.visibility or setmetatable({},{__mode="k"})
if SpotIcons.visibility[widget]==value then return end
if pcall(function()widget:Visible(value)end)then SpotIcons.visibility[widget]=value end
end
function SpotIcons.syncSwitch(debug)
local index=ui.target:Get()
local point=index and index>0 and spots[index]or nil
SpotIcons.visible(ui.spotEnabled,true)
SpotIcons.visible(ui.route,true)
ui.spotEnabled:Disabled(not debug or point==nil)
ui.route:Disabled(not debug or point==nil)
if not point then SpotIcons.editing=nil;return end
if not debug then
SpotIcons.editing=point
ui.spotEnabled:Set(point.enabled~=false);ui.route:Set(point.route or 0)
return
end
if SpotIcons.editing~=point then
SpotIcons.editing=point;ui.spotEnabled:Set(point.enabled~=false);ui.route:Set(point.route or 0)
elseif not active()and not diagActive()and(point.enabled~=false)~=(ui.spotEnabled:Get()==true)then
point.enabled=ui.spotEnabled:Get()==true
savePoints()
Diagnostics.emit("SPOT_ENABLED","spot="..index.." enabled="..tostring(point.enabled))
end
if not active()and(point.route or 0)~=(ui.route:Get()or 0)then
point.route=ui.route:Get()or 0;savePoints()
Diagnostics.emit("SPOT_ROUTE","spot="..index.." route="..point.route)
end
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
function SpotIcons.hit()
for _,point in ipairs(spots)do
local screen,visible=Render.WorldToScreen(point.pos)
if screen and visible and SpotIcons.hover(point,screen)then return point end
end
return nil
end
function SpotIcons.status(point)
if point.enabled==false then return"DISABLED",false,0 end
local me=not SpotIcons.frame and localHero()or nil
local pos=SpotIcons.frame and SpotIcons.frame.heroPos or(me and Entity.GetAbsOrigin(me))
if not(active()and s.spot==point)and pos and distance(pos,point.pos)>C.range then return"TOO FAR",false,0 end
if SpotIcons.frame then return SpotIcons.frame.label,SpotIcons.frame.ready,SpotIcons.frame.cd end
return SpotIcons.readStatus(me)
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
function SpotIcons.syncTools()
local debug=ui.debug:Get()
for _,widget in ipairs(debugWidgets)do SpotIcons.visible(widget,true);widget:Disabled(not debug)end
SpotIcons.syncSwitch(debug)
SpotIcons.visible(ui.toolAction,true);SpotIcons.visible(ui.toolRun,true)
local advanced=debug and ui.more:Get()
ui.toolAction:Disabled(not advanced);ui.toolRun:Disabled(not advanced)
SpotIcons.visible(ui.logPrev,true);SpotIcons.visible(ui.logNext,true)
local paged=debug and# Diagnostics.pages>1
ui.logPrev:Disabled(not paged);ui.logNext:Disabled(not paged)
end
loadPoints()
refreshTargets()
SpotIcons.syncTools()
ui.debug:SetCallback(function()SpotIcons.syncTools()end)
ui.more:SetCallback(function()SpotIcons.syncTools()end)
Diagnostics.emit("LOADED","version=3.27 spots="..# spots.." "..storageStatus)
local function num(n)return n and string.format("%.2f",n)or"nil"end
local function xyz(p)return string.format("%.3f, %.3f, %.3f",p.x,p.y,p.z)end
script.__nexusLogSnapshot=function()Diagnostics.exportAll();return table.concat(Diagnostics.pages," ")end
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
local kinds={move=true,pull1=true,pull2=true,wall=true,hammer=true,alacrity_attack=true,attack=true,attack_walk=true}
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function coord(p)return(type(p)=="table"or type(p)=="userdata")and finite(p.x)and finite(p.y)and finite(p.z)and math.abs(p.x)<=20000 and math.abs(p.y)<=20000 and math.abs(p.z)<=5000 end
local function cp(p)return{x=p.x,y=p.y,z=p.z}end
local function dist(a,b)return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)end
local function raw(r)
local v={enabled=r.enabled~=false,radius=r.radius,nextId=r.nextId,trigger=cp(r.trigger),steps={}}
for i,s in ipairs(r.steps)do v.steps[i]={id=s.id,kind=s.kind,pos=cp(s.pos),yaw=s.yaw,legacyStand=s.legacyStand==true}end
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
table.insert(a.steps,index,{id=a.nextId,kind=kind,pos=cp(pos),yaw=kind=="wall"and yaw or nil});a.nextId=a.nextId+1;return checked(a)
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
local rows={"IWAM3"}
for _,r in ipairs(groups)do
local ok,e=M.validate(r);if not ok then return nil,e end
local f={string.format("%d,%.6f,%d,%.6f,%.6f,%.6f",r.enabled==false and 0 or 1,r.radius,r.nextId,r.trigger.x,r.trigger.y,r.trigger.z)}
for _,s in ipairs(r.steps)do f[# f+1]=string.format("%d,%s,%.6f,%.6f,%.6f,%s,%d",s.id,s.kind,s.pos.x,s.pos.y,s.pos.z,s.yaw and string.format("%.6f",s.yaw%360)or"-",s.legacyStand and 1 or 0)end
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
if text:sub(1,6)~="IWAM3;"then return nil,"invalid header"end
local out={}
for row in(text:sub(7)..";"):gmatch("(.-);")do
local f={};for x in(row.."|"):gmatch("(.-)|")do f[# f+1]=x end
local enabled,radius,id,x,y,z=(f[1]or""):match("^(%d+),([^,]+),(%d+),([^,]+),([^,]+),([^,]+)$")
if enabled~="0"and enabled~="1"then return nil,"invalid group"end
local r={enabled=enabled=="1",radius=tonumber(radius),nextId=tonumber(id),trigger={x=tonumber(x),y=tonumber(y),z=tonumber(z)},steps={}}
for i=2,# f do
local sid,kind,sx,sy,sz,yaw,legacy=f[i]:match("^(%d+),([^,]+),([^,]+),([^,]+),([^,]+),([^,]+),([01])$")
if not sid or(kind~="wall"and yaw~="-")then return nil,"invalid module record"end
r.steps[# r.steps+1]={id=tonumber(sid),kind=kind,pos={x=tonumber(sx),y=tonumber(sy),z=tonumber(sz)},yaw=yaw~="-"and tonumber(yaw)or nil,legacyStand=legacy=="1"}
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
local allowed={move=true,pull1=true,pull2=true,wall=true,hammer=true,alacrity_attack=true,attack=true,attack_walk=true}
local function finite(x)return type(x)=="number"and x==x and math.abs(x)<math.huge end
local function snapshot(route)
local result={steps={}}
for i,s in ipairs(route.steps)do
result.steps[i]={id=s.id,kind=s.kind,pos={x=s.pos.x,y=s.pos.y,z=s.pos.z},yaw=s.yaw,legacyStand=s.legacyStand==true}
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
return setmetatable({route=snapshot(route),handlers=handlers,index=0,phase="ready",timeout=t,timeouts=timeouts},Runner)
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
function Runner:tick(now)
if self.phase=="done"or self.phase=="failed"or self.phase=="cancelled"then return self.phase,self.reason end
if not finite(now)then self:fail("invalid clock");return self.phase,self.reason end
if self.lastNow and now<self.lastNow then self:fail("clock moved backwards");return self.phase,self.reason end
self.lastNow=now
if self.phase=="ready"then
local prev=self.route.steps[self.index];local nextStep=self.route.steps[self.index+1]
if prev and prev.kind=="wall"and nextStep and nextStep.kind=="hammer"then
local wall=self.handlers.wall;local ready=wall and wall.hammerReadyAt and wall.hammerReadyAt()
if finite(ready)and now<ready then return self.phase,self.reason end
end
self.index=self.index+1
local step=self.route.steps[self.index]
if not step then self.phase="done";self.reason="route complete";return self.phase,self.reason end
self.phase="running";self.startedAt=now
local ok,status,reason=pcall(self.handlers[step.kind].begin,step,now)
if not ok then self:fail("begin error: "..tostring(status));return self.phase,self.reason end
if status=="done"then self.phase="ready"
elseif status=="fail"then self:fail(reason)
elseif status~="pending"then self:fail("invalid begin result")end
return self.phase,self.reason
end
local step=self.route.steps[self.index]
if now-self.startedAt>(self.timeouts[step.kind]or self.timeout)then self:fail("step timeout: "..step.kind);return self.phase,self.reason end
local ok,status,reason=pcall(self.handlers[step.kind].tick,step,now)
if not ok then self:fail("tick error: "..tostring(status));return self.phase,self.reason end
if status=="done"then self.phase="ready"
elseif status=="fail"then self:fail(reason)
elseif status~="pending"then self:fail("invalid tick result")end
return self.phase,self.reason
end
return Runner
end)()
Mod.Editor=(function()
return function(Model,api)
assert(Model and api and type(api.save)=="function","editor dependencies missing")
local E={groups={},groupIndex=1,moduleId=nil,debug=false,drag=nil,swallow=false,message="Select TRIGGER or one module; Ctrl+click trigger to run"}
local function clone(groups)
local result={}
for i,g in ipairs(groups)do local c,err=Model.clone(g);if not c then return nil,err end;result[i]=c end
return result
end
local function running()return type(api.running)=="function"and api.running()==true end
local function finite(n)return type(n)=="number"and n==n and math.abs(n)<math.huge end
local function valid(p)return p and finite(p.x)and finite(p.y)and finite(p.z)end
local function find(group,id)
if not group then return nil end
for i,s in ipairs(group.steps)do if s.id==id then return s,i end end
end
local function nowGroups(self)return self.drag and self.drag.preview or self.groups end
local function editable(self)
if not self.debug then return false,"Enable Debug to edit"end
if running()then return false,"Stop active route before editing"end
return true
end
local function persist(self,groups)
local data,err=Model.encode(groups)
if not data then self.message="Not saved: "..tostring(err);return false end
local ok,result=pcall(api.save,data)
if not ok or result~=true then self.message="Save failed; original unchanged";return false end
self.groups=groups;self.message="Saved";return true
end
local function cancelDrag(self)self.drag=nil end
local function yawTo(origin,p)
local dy,dx=p.y-origin.y,p.x-origin.x
if dx*dx+dy*dy<100 then return nil end
if math.atan2 then return(math.atan2(dy,dx)*180/math.pi)%360 end
if dx>0 then return(math.atan(dy/dx)*180/math.pi)%360 end
if dx<0 then return((math.atan(dy/dx)+(dy>=0 and math.pi or-math.pi))*180/math.pi)%360 end
return dy>0 and 90 or 270
end
function E:load(groups)
local c,err=clone(groups)
if not c or# c==0 then self.message="Load failed: "..tostring(err or"no groups");return false end
self.groups=c;self.groupIndex=1;self.moduleId=0;cancelDrag(self);return true
end
function E:setDebug(value)
if not value then cancelDrag(self)end
self.debug=value==true
end
function E:selectGroup(index)
if type(index)~="number"or index%1~=0 or not self.groups[index]then return false end
cancelDrag(self);self.groupIndex=index;self.moduleId=0;return true
end
function E:selectModule(id)
if id~=0 and not find(self.groups[self.groupIndex],id)then return false end
cancelDrag(self);self.moduleId=id;return true
end
function E:exportData()
return Model.encode(self.groups)
end
function E:importData(text)
local ok,err=editable(self);if not ok then self.message=err;return false end
local groups,why=Model.decode(text)
if not groups then self.message="Import rejected: "..tostring(why);return false end
if not persist(self,groups)then return false end
cancelDrag(self);self.groupIndex=1;self.moduleId=0;self.message="Imported and saved"
return true
end
function E:newGroup(pos,yaw,radius)
local ok,err=editable(self);if not ok then self.message=err;return false end
if# self.groups>=64 then self.message="Group limit reached";return false end
local group,why=Model.new(pos,yaw,radius);if not group then self.message=why;return false end
local c=clone(self.groups);c[# c+1]=group
if not persist(self,c)then return false end
cancelDrag(self);self.groupIndex=# c;self.moduleId=0;return true
end
function E:deleteGroup()
local ok,err=editable(self);if not ok then self.message=err;return false end
if# self.groups<=1 then self.message="Keep at least one group";return false end
local groups=clone(self.groups);table.remove(groups,self.groupIndex)
if not persist(self,groups)then return false end
cancelDrag(self);self.groupIndex=math.min(self.groupIndex,# groups);self.moduleId=0
return true
end
function E:setEnabled(enabled)
local ok,err=editable(self);if not ok then self.message=err;return false end
local groups=clone(self.groups);groups[self.groupIndex].enabled=enabled==true
cancelDrag(self);return persist(self,groups)
end
function E:add(kind)
local ok,err=editable(self);if not ok then self.message=err;return false end
local groups=clone(self.groups);local group=groups[self.groupIndex];local a=group.trigger
local yaw=0;for _,step in ipairs(group.steps)do if step.kind=="wall"then yaw=step.yaw;break end end
local new,why=Model.add(group,kind,a,kind=="wall"and yaw or nil)
if not new then self.message=why;return false end
local id=group.nextId;groups[self.groupIndex]=new
if not persist(self,groups)then return false end
cancelDrag(self);self.moduleId=id;return true
end
function E:deleteSelected()
local ok,err=editable(self);if not ok then self.message=err;return false end
local groups=clone(self.groups);local group=groups[self.groupIndex]
local new,why=Model.remove(group,self.moduleId)
if not new then self.message=why;return false end
groups[self.groupIndex]=new
if not persist(self,groups)then return false end
cancelDrag(self);self.moduleId=0;return true
end
function E:reorder(index)
local ok,err=editable(self);if not ok then self.message=err;return false end
local groups=clone(self.groups);local new,why=Model.reorder(groups[self.groupIndex],self.moduleId,index)
if not new then self.message=why;return false end
groups[self.groupIndex]=new;cancelDrag(self);return persist(self,groups)
end
function E:setRadius(radius)
local ok,err=editable(self);if not ok then self.message=err;return false end
local groups=clone(self.groups);local new,why=Model.setRadius(groups[self.groupIndex],radius)
if not new then self.message=why;return false end
groups[self.groupIndex]=new;cancelDrag(self);return persist(self,groups)
end
function E:directionPoint(node)
if not node or node.kind~="wall"then return nil end
local r=node.yaw*math.pi/180
return{x=node.pos.x+160*math.cos(r),y=node.pos.y+160*math.sin(r),z=node.pos.z}
end
function E:scene()
local groups=nowGroups(self)
if not self.debug then
local out={mode="run",triggers={}}
for i,g in ipairs(groups)do out.triggers[# out.triggers+1]={group=i,pos=g.trigger,enabled=g.enabled~=false}end
return out
end
local g=groups[self.groupIndex];local marks={}
for i,node in ipairs(g.steps)do marks[# marks+1]={id=node.id,kind=node.kind,pos=node.pos,yaw=node.yaw,order=i,selected=node.id==self.moduleId}end
local selected=find(g,self.moduleId)
local triggers={}
for i,group in ipairs(groups)do triggers[# triggers+1]={group=i,pos=group.trigger,enabled=group.enabled~=false,selected=i==self.groupIndex,handleSelected=i==self.groupIndex and self.moduleId==0}end
return{mode="debug",group=self.groupIndex,trigger={pos=g.trigger,id=0,selected=self.moduleId==0},triggers=triggers,radius=g.radius,markers=marks,
direction=selected and self:directionPoint(selected)or nil}
end
function E:mouseDown()
local ok,err=editable(self);if not ok then self.message=err;return false end
if self.drag or self.swallow or(type(api.captured)=="function"and api.captured())then return false end
local g=self.groups[self.groupIndex];local node=self.moduleId==0 and{pos=g.trigger,kind="trigger"}or find(g,self.moduleId)
if not node or type(api.mouse)~="function"or type(api.project)~="function"then return false end
local mx,my=api.mouse();if not finite(mx)or not finite(my)then return false end
local options={{handle="position",world=node.pos}}
if node.kind=="wall"then options[# options+1]={handle="direction",world=self:directionPoint(node)}end
local best,dist
for _,opt in ipairs(options)do
local p=api.project(opt.world)
if p and finite(p.x)and finite(p.y)then
local d=(p.x-mx)^2+(p.y-my)^2
if d<=14*14 and(not dist or d<dist)then best=opt.handle;dist=d end
end
end
if not best then return false end
self.drag={group=self.groupIndex,id=self.moduleId,handle=best,preview=clone(self.groups),changed=false}
self.swallow=true;self.message="Dragging locked "..best.." handle";return true
end
function E:mouseMove()
local d=self.drag;if not d then return false end
if not self.debug or running()or self.groupIndex~=d.group or self.moduleId~=d.id or(type(api.captured)=="function"and api.captured())then
cancelDrag(self);self.message="Drag cancelled";return false
end
local p=type(api.worldCursor)=="function"and api.worldCursor()or nil
if not valid(p)then self.message="World cursor unavailable";return true end
local group=d.preview[d.group];local node=find(group,d.id);local changed,why
if d.handle=="direction"then
local yaw=yawTo(node.pos,p);if not yaw then return true end
changed,why=Model.movePoint(group,d.id,node.pos,yaw)
elseif d.id==0 then changed,why=Model.moveTrigger(group,p)
else changed,why=Model.movePoint(group,d.id,p)end
if changed then d.preview[d.group]=changed;d.changed=true;self.message="Dragging "..d.handle
else self.message="Point not moved: "..tostring(why)end
return true
end
function E:mouseUp()
if not self.swallow then return false end
self.swallow=false
local d=self.drag;if not d then return true end
self:mouseMove();d=self.drag
if not d then return true end
cancelDrag(self)
if d.changed then persist(self,d.preview)else self.message="No change"end
return true
end
function E:cancel()cancelDrag(self);self.message="Drag cancelled"end
function E:resetInput()cancelDrag(self);self.swallow=false end
return E
end
end)()
Mod.Window=(function()
return function(E,ctx)
local W={x=20,y=145,w=390,h=590,first=1,visible=8,drag=nil,swallow=false,pendingRelease=false,font=nil,confirm=nil}
local names={move="Move to Point",pull1="Pull",pull2="Pull",wall="Ice Wall",hammer="Meteor Hammer / Starforge",alacrity_attack="Alacrity + Attack",attack="Attack Ground",attack_walk="Orbwalk + Attack"}
local choices={"move","pull1","wall","hammer","alacrity_attack","attack","attack_walk"}
local function time()return type(ctx.now)=="function"and ctx.now()or 0 end
local function group()return E.groups[E.groupIndex]end
local function inside(x,y,a,b,w,h)return x>=a and x<a+w and y>=b and y<b+h end
local function pointer()return ctx.mouse()end
local function norm()
local g=group();local max=math.max(1,# g.steps-W.visible+1)
W.first=math.max(1,math.min(W.first,max))
end
local function rect(x,y,w,h,c,round)Render.FilledRect(Vec2(x,y),Vec2(x+w,y+h),c,round or 8)end
local function border(x,y,w,h,c,round)
if Render and type(Render.Rect)=="function"then Render.Rect(Vec2(x,y),Vec2(x+w,y+h),c,round or 8)end
end
local function text(s,x,y,c,size)if W.font then Render.Text(W.font,size or 13,s,Vec2(x,y),c or Color(231,238,251,255))end end
local function button(label,x,y,w,h,active)
local fill=active and Color(39,111,187,235)or Color(52,59,76,225)
rect(x,y,w,h,fill,8);border(x,y,w,h,Color(150,172,207,35),8)
text(label,x+8,y+5,active and Color(245,250,255,255)or Color(218,227,243,255),13)
end
local function card(node,index,x,y,selected,floating)
local colors={wall=Color(100,190,255,255),pull1=Color(98,219,184,255),pull2=Color(98,219,184,255),move=Color(142,160,255,255),hammer=Color(255,185,106,255),alacrity_attack=Color(206,139,255,255),attack=Color(255,132,149,255),attack_walk=Color(255,132,149,255)}
local accent=colors[node.kind]or Color(155,190,255,255)
rect(x,y,372,24,floating and Color(64,83,111,255)or selected and Color(50,75,108,248)or Color(40,46,61,240),7)
border(x,y,372,24,floating and Color(172,218,255,155)or selected and Color(113,180,248,90)or Color(200,220,255,18),7)
rect(x+6,y+5,3,14,accent,2)
text(string.format("%02d",index),x+17,y+5,Color(148,169,195,255),12)
text(names[node.kind]or node.kind,x+44,y+5,Color(242,246,255,255),13)
text("::",x+347,y+4,Color(153,177,208,255),13)
end
local function rowIndex(y)
local r=math.floor((y-(W.y+159))/26)+1
if r<1 or r>W.visible then return nil end
local i=W.first+r-1;if i># group().steps then return nil end;return i
end
local function dropIndex(mx,my)
local g=group();if not g or# g.steps==0 then return nil end
local left,top=W.x+8,W.y+159
if not inside(mx,my,left-60,top-12,372+120,W.visible*26+24)then return nil end
local row=math.max(1,math.min(W.visible,math.floor((my-top)/26)+1))
return math.min(# g.steps,W.first+row-1)
end
local function confirm(key,fn)
local t=time()
if W.confirm and W.confirm.key==key and t<=W.confirm.untilAt then W.confirm=nil;fn()
else W.confirm={key=key,untilAt=t+5};E.message="Click again within 5 seconds to confirm"end
end
function W:draw()
if not E.debug or not group()then return end
norm();if not self.font then self.font=Render.LoadFont("Arial",0,400)end
local x,y=self.x,self.y;local g=group()
rect(x+2,y+10,self.w,self.h,Color(0,0,0,40),18)
rect(x+1,y+5,self.w,self.h,Color(0,0,0,65),18)
if Render and type(Render.Blur)=="function"then pcall(Render.Blur,Vec2(x,y),Vec2(x+self.w,y+self.h),0.6,0.5,18)end
rect(x,y,self.w,self.h,Color(21,26,39,244),18);border(x,y,self.w,self.h,Color(188,210,255,48),18)
rect(x+8,y+6,self.w-16,22,Color(40,48,66,235),9)
text("ICE WALL  /  ROUTE EDITOR",x+18,y+10,Color(225,240,255,255),13)
text("MOVE",x+342,y+10,Color(139,163,194,255),11)
button("<",x+8,y+34,28,26);button(">",x+40,y+34,28,26)
text("Group "..E.groupIndex.." / "..# E.groups,x+75,y+39,Color(237,242,252,255))
button("New",x+220,y+34,64,26);button("Delete",x+290,y+34,90,26)
button(g.enabled and"Enabled"or"Disabled",x+8,y+65,100,26,g.enabled)
button("-",x+119,y+65,28,26);text("Limit "..math.floor(g.radius),x+152,y+70,Color(176,193,216,255))
button("+",x+254,y+65,28,26);button("Run",x+290,y+65,90,26,true)
button("TRIGGER  |  drag its map icon to reposition",x+8,y+98,372,27,E.moduleId==0)
text("MODULES",x+10,y+133,Color(160,185,215,255),12)
text("HOLD + DRAG TO REORDER",x+190,y+133,Color(130,155,188,255),11)
local display=g.steps
local d=self.drag
if d and d.kind=="row"and d.moved and d.validDrop and d.target then
display={};for i,node in ipairs(g.steps)do display[i]=node end
local src;for i,node in ipairs(display)do if node.id==d.id then src=i;break end end
if src then local node=table.remove(display,src);table.insert(display,d.target,node)end
end
for row=1,self.visible do
local index=self.first+row-1;local node=display[index]
if node then
local ry=y+159+(row-1)*26
if d and d.kind=="row"and d.moved and node.id==d.id then
rect(x+8,ry,372,24,Color(57,102,148,75),7)
border(x+8,ry,372,24,Color(112,190,255,135),7)
text("DROP HERE",x+145,ry+5,Color(155,210,255,220),11)
else card(node,index,x+8,ry,node.id==E.moduleId,false)end
end
end
button("Page up",x+8,y+371,94,26);text(string.format("%d-%d / %d",self.first,math.min(# g.steps,self.first+self.visible-1),# g.steps),x+135,y+377)
button("Page down",x+276,y+371,104,26)
text("ADD MODULE",x+10,y+408,Color(160,185,215,255),12)
for i,kind in ipairs(choices)do
local col=(i-1)%2;local row=math.floor((i-1)/2)
button(names[kind],x+8+col*188,y+428+row*27,184,24)
end
button("Delete selected (twice)",x+8,y+541,200,26)
button("Up",x+214,y+541,74,26);button("Down",x+294,y+541,86,26)
text(tostring(E.message or"Ready"):sub(1,49),x+10,y+572,Color(167,196,228,255),12)
if d and d.kind=="row"and d.moved then
local mx,my=pointer()
if type(mx)=="number"and type(my)=="number"then
local fx=mx-(d.grabX or 15);local fy=my-(d.grabY or 12)-5
rect(fx+7,fy+10,372,24,Color(0,0,0,45),9)
rect(fx+4,fy+6,372,24,Color(0,0,0,85),8)
rect(fx+1,fy+3,372,24,Color(23,48,77,230),8)
card({id=d.id,kind=d.nodeKind},d.origin,fx,fy,true,true)
text("DRAG",fx+305,fy+5,Color(205,231,255,255),11)
end
end
end
function W:mouseDown()
if self.swallow then return true end
if not E.debug or not group()or(type(ctx.captured)=="function"and ctx.captured())then return false end
local mx,my=pointer();if type(mx)~="number"or type(my)~="number"or not inside(mx,my,self.x,self.y,self.w,self.h)then return false end
self.pendingRelease=false;self.swallow=true;self.pollFrames=0;self.sawDown=false;self.upFrames=0
local x,y=self.x,self.y;local g=group()
if inside(mx,my,x,y,self.w,29)then self.drag={kind="window",dx=mx-x,dy=my-y};return true end
if inside(mx,my,x+8,y+34,28,26)then E:selectGroup(math.max(1,E.groupIndex-1));self.first=1
elseif inside(mx,my,x+40,y+34,28,26)then E:selectGroup(math.min(# E.groups,E.groupIndex+1));self.first=1
elseif inside(mx,my,x+220,y+34,64,26)then local p,ang=ctx.heroPose();if p and type(ang)=="number"then E:newGroup(p,ang,1500);self.first=1 else E.message="Hero pose unavailable"end
elseif inside(mx,my,x+290,y+34,90,26)then confirm("group:"..E.groupIndex,function()E:deleteGroup();self.first=1 end)
elseif inside(mx,my,x+8,y+65,100,26)then E:setEnabled(not g.enabled)
elseif inside(mx,my,x+119,y+65,28,26)then E:setRadius(math.max(100,g.radius-250))
elseif inside(mx,my,x+254,y+65,28,26)then E:setRadius(math.min(30000,g.radius+250))
elseif inside(mx,my,x+290,y+65,90,26)then if type(ctx.run)=="function"then ctx.run(E.groupIndex)end
elseif inside(mx,my,x+8,y+98,372,27)then E:selectModule(0)
elseif inside(mx,my,x+8,y+159,372,self.visible*26)then
local i=rowIndex(my);local node=i and g.steps[i]
if node then
E:selectModule(node.id)
self.drag={kind="row",id=node.id,nodeKind=node.kind,group=E.groupIndex,origin=i,target=i,at=time(),startX=mx,startY=my,grabX=mx-(x+8),grabY=my-(y+159+(i-self.first)*26),moved=false,validDrop=true}
E.message="Hold and drag; release to drop (Enter fallback)"
end
elseif inside(mx,my,x+8,y+371,94,26)then self.first=self.first-self.visible;norm()
elseif inside(mx,my,x+276,y+371,104,26)then self.first=self.first+self.visible;norm()
elseif inside(mx,my,x+8,y+428,372,108)then
local col=math.floor((mx-(x+8))/188);local row=math.floor((my-(y+428))/27);local kind=choices[row*2+col+1]
if col<=1 and row<=3 and kind and E:add(kind)then self.first=math.max(1,# group().steps-self.visible+1)end
elseif inside(mx,my,x+8,y+541,200,26)and E.moduleId~=0 then
local id,gi=E.moduleId,E.groupIndex;confirm("module:"..gi..":"..id,function()if E.moduleId==id and E.groupIndex==gi then E:deleteSelected();norm()end end)
elseif E.moduleId~=0 and(inside(mx,my,x+214,y+541,74,26)or inside(mx,my,x+294,y+541,86,26))then
local index;for i,node in ipairs(g.steps)do if node.id==E.moduleId then index=i;break end end
if index then
local delta=mx<x+294 and-1 or 1;local to=math.max(1,math.min(# g.steps,index+delta))
if to~=index then
if E:reorder(to)then E.message="Order saved";self.first=math.min(math.max(1,to-self.visible+1),to);norm()end
else E.message="Already at end of list"end
end
end
return true
end
function W:mouseMove()
if not self.drag then return false end
if not E.debug or(type(ctx.captured)=="function"and ctx.captured())then self.drag=nil;E.message="Drag cancelled: input captured";return true end
local mx,my=pointer();if type(mx)~="number"or type(my)~="number"then return true end
if self.drag.kind=="window"then
self.x=math.max(0,mx-self.drag.dx);self.y=math.max(0,my-self.drag.dy)
elseif self.drag.kind=="row"then
if self.drag.group~=E.groupIndex or E.moduleId~=self.drag.id or(type(ctx.running)=="function"and ctx.running())then self.drag=nil;E.message="Drag cancelled: route active or selection changed";return true end
local d=self.drag
if(mx-d.startX)^2+(my-d.startY)^2>=16 then d.moved=true end
local target=dropIndex(mx,my);d.validDrop=target~=nil
if target then
local t=time()
if d.moved and t-(d.scrollAt or d.at)>0.4 then
if my<self.y+169 then self.first=self.first-1;d.scrollAt=t;norm()
elseif my>self.y+159+self.visible*26-10 then self.first=self.first+1;d.scrollAt=t;norm()end
end
d.target=dropIndex(mx,my)
end
end
return true
end
function W:mouseUp()
if not self.swallow then
if self.pendingRelease then self.pendingRelease=false;return true end
return false
end
self.swallow=false;local d=self.drag;self:mouseMove();local valid=self.drag==d;self.drag=nil
if valid and d and d.kind=="row"and d.group==E.groupIndex and E.moduleId==d.id then
if d.moved and d.validDrop and d.target and d.target~=d.origin then
if E:reorder(d.target)then E.message="Order saved"end
elseif d.moved and not d.validDrop then E.message="Drag cancelled: drop near the list"
else E.message="Module selected"end
end
return true
end
function W:poll()
if not self.swallow or type(ctx.leftDown)~="function"then return end
local down=ctx.leftDown();self.pollFrames=(self.pollFrames or 0)+1
if down==true then self.sawDown=true;self.upFrames=0
elseif down==false and self.sawDown then self.upFrames=(self.upFrames or 0)+1 end
if self.drag then self:mouseMove()end
if down==false and((self.sawDown and(self.upFrames or 0)>=2)
or(not self.drag and not self.sawDown and self.pollFrames>=2))then
if self:mouseUp()then self.pendingRelease=true end
end
end
function W:keyboard(key)
if not self.swallow or not self.drag then return false end
local keys=Enum and Enum.ButtonCode;if not keys then return false end
if key==keys.KEY_ESCAPE then
self.drag=nil;self.swallow=false;self.pendingRelease=true;E.message="Drag cancelled";return true
elseif key==keys.KEY_ENTER or key==keys.KEY_PAD_ENTER then
if self:mouseUp()then self.pendingRelease=true end;return true
end
return false
end
function W:clearPendingRelease()self.pendingRelease=false end
function W:reset()self.drag=nil;self.swallow=false;self.pendingRelease=false;self.confirm=nil;self.pollFrames=0;self.sawDown=false;self.upFrames=0 end
return W
end
end)()
Mod.Backup=(function()
return function(tab,E,ctx)
local panel=tab:Create("Route Backup")
local data=panel:Input("Route Data (Ctrl+A, Ctrl+C / Ctrl+V)","")
local status=panel:Input("Backup Status","")
local untilAt,previous
panel:Button("Export Modular Routes",function()
local s,err=E:exportData()
if not s then status:Set("Export failed: "..tostring(err));return end
data:Set(s)
if data:Get()==s then status:Set("Copy Route Data")
elseif type(ctx.exportLog)=="function"and ctx.exportLog(s)==true then status:Set("Field truncated: join all numbered log parts")
else status:Set("Export truncated and log unavailable")end
end)
panel:Button("Import Modular Routes (press twice)",function()
local s=data:Get();local now=ctx.now()
if not ctx.debug:Get()then status:Set("Enable Debug to import");return end
if type(s)~="string"or s==""then status:Set("Paste complete data first");return end
if untilAt and now<=untilAt and previous==s then
E:importData(s);status:Set(E.message);untilAt=nil;previous=nil
else untilAt=now+5;previous=s;status:Set("Press again within 5 seconds; replaces all groups")end
end)
local presetUntil
panel:Button("Restore Preset Routes (press twice)",function()
local now=ctx.now()
if not ctx.debug:Get()then status:Set("Enable Debug to restore preset");return end
if presetUntil and now<=presetUntil then
E:importData(ctx.presetData);status:Set(E.message);presetUntil=nil
else presetUntil=now+5;status:Set("Press again within 5 seconds; replaces all groups")end
end)
return{refresh=function()E:setDebug(ctx.debug:Get()==true)end}
end
end)()
Mod.Draw=(function()
return function(editor,options)
options=options or{}
local D={font=nil,wallTexture=nil,wallTextureTried=false}
local function call(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...);if ok then return a,b end
end
local function ground(x,y,fallback)
local z=call(World and World.GetGroundZ,x,y)
if type(z)~="number"or z~=z or math.abs(z)>4000 then return fallback end
return z
end
local function proj(x,y,z)
local p,visible=call(Render and Render.WorldToScreen,Vector(x,y,ground(x,y,z)+12))
if p and visible==true then return Vec2(p.x,p.y)end
end
local function line(a,b,c,w)if a and b then Render.Line(a,b,c,w)end end
local function wall(node,selected)
local r=node.yaw*math.pi/180;local fx,fy=math.cos(r),math.sin(r);local rx,ry=-fy,fx
local cx,cy=node.pos.x+fx*200,node.pos.y+fy*200
local near,far,mid={},{},{}
for i=1,7 do
local t=-600+(i-1)*200;local x,y=cx+rx*t,cy+ry*t
near[i]=proj(x-fx*105,y-fy*105,node.pos.z)
far[i]=proj(x+fx*105,y+fy*105,node.pos.z)
mid[i]=proj(x,y,node.pos.z)
end
local edge=selected and Color(88,214,255,220)or Color(88,214,255,115)
local fill=selected and Color(88,214,255,44)or Color(88,214,255,20)
local middle=selected and Color(88,214,255,99)or Color(88,214,255,52)
for i=1,6 do
if near[i]and near[i+1]and far[i]and far[i+1]and type(Render.FilledTriangle)=="function"then
Render.FilledTriangle({near[i],near[i+1],far[i+1]},fill)
Render.FilledTriangle({near[i],far[i+1],far[i]},fill)
end
line(near[i],near[i+1],edge,selected and 2.5 or 1.8)
line(far[i],far[i+1],edge,selected and 2.5 or 1.8)
line(mid[i],mid[i+1],middle,1)
end
line(near[1],far[1],edge,1.8);line(near[7],far[7],edge,1.8)
local center=proj(node.pos.x,node.pos.y,node.pos.z);local prev
for i=0,18 do
local a=i*2*math.pi/18;local p=proj(node.pos.x+math.cos(a)*44,node.pos.y+math.sin(a)*44,node.pos.z)
if prev and p then
if center and type(Render.FilledTriangle)=="function"then Render.FilledTriangle({center,prev,p},fill)end
line(prev,p,edge,1.5)
end
prev=p
end
local function pt(f,side)return proj(node.pos.x+fx*f+rx*side,node.pos.y+fy*f+ry*side,node.pos.z)end
local start,tip,left,right,dot=pt(48,0),pt(118,0),pt(94,-18),pt(94,18),pt(138,0)
line(start,tip,edge,2.5)
if tip and left and right and type(Render.FilledTriangle)=="function"then Render.FilledTriangle({tip,left,right},edge)end
if dot and type(Render.Circle)=="function"then Render.Circle(dot,8,edge,2,0,1,false,20);Render.FilledCircle(dot,3,Color(255,255,255,220))end
end
local function hammer(node,selected,now,radius)
local center=proj(node.pos.x,node.pos.y,node.pos.z)
local edge=selected and Color(255,165,55,230)or Color(255,145,60,105)
local fill=selected and Color(255,120,30,32)or Color(255,120,30,12)
local prev
for i=0,48 do
local a=i*2*math.pi/48
local p=proj(node.pos.x+math.cos(a)*radius,node.pos.y+math.sin(a)*radius,node.pos.z)
if prev and p then
if center and type(Render.FilledTriangle)=="function"then Render.FilledTriangle({center,prev,p},fill)end
line(prev,p,edge,selected and 2 or 1)
end
prev=p
end
if selected then
local pulse=0.16+0.55*((type(now)=="number"and now or 0)*0.45%1)
local inner
for i=0,32 do
local a=i*2*math.pi/32
local p=proj(node.pos.x+math.cos(a)*radius*pulse,node.pos.y+math.sin(a)*radius*pulse,node.pos.z)
if inner and p then line(inner,p,Color(255,195,90,100),1)end
inner=p
end
end
end
function D:draw(now)
local scene=editor:scene();if scene.mode~="debug"then return end
if not self.font then self.font=call(Render and Render.LoadFont,"Arial",0,14)end
if self.font then
Render.Text(self.font,14,"MODULAR EDITOR | "..tostring(editor.message),Vec2(28,105),Color(255,220,100,240))
Render.Text(self.font,14,"Click group icon: select | Shift+click: cycle overlap | Ctrl+click: run",Vec2(28,124),Color(200,220,240,240))
end
local center=scene.trigger.pos
local prev
for i=0,72 do
local a=i*2*math.pi/72
local p=proj(center.x+math.cos(a)*scene.radius,center.y+math.sin(a)*scene.radius,center.z)
if prev and p then line(prev,p,Color(230,190,90,120),1.5)end
prev=p
end
local pulse=1+0.12*math.sin((type(now)=="number"and now or 0)*4)
local hammerRadius
for _,node in ipairs(scene.markers)do
if node.kind=="wall"then wall(node,node.selected)
elseif node.kind=="hammer"then
if not hammerRadius then
hammerRadius=call(options.hammerRadius)
if type(hammerRadius)~="number"or hammerRadius~=hammerRadius or hammerRadius<50 or hammerRadius>3000 then hammerRadius=400 end
end
hammer(node,node.selected,now,hammerRadius)
end
local p=proj(node.pos.x,node.pos.y,node.pos.z)
if p then
local color=node.selected and Color(255,222,100,255)or Color(145,194,220,190)
Render.FilledCircle(p,node.selected and 8*pulse or 6,color)
if node.selected and type(Render.Circle)=="function"then Render.Circle(p,13*pulse,color,2,0,1,false,24)end
local label=(node.kind=="pull1"or node.kind=="pull2")and"Pull"or node.kind
if self.font then Render.Text(self.font,14,string.format("%d %s%s",node.order,label,node.selected and" [LOCKED]"or""),Vec2(p.x+11,p.y-7),color)end
end
end
if not self.wallTextureTried then
self.wallTextureTried=true
local texture=call(Render and Render.LoadImage,"panorama/images/spellicons/invoker_ice_wall_png.vtex_c")
if texture and(type(texture)~="number"or texture>0)then self.wallTexture=texture end
end
local function groupIcon(tr)
local tp=proj(tr.pos.x,tr.pos.y,tr.pos.z);if not tp then return end
local tint=tr.enabled and Color(255,255,255,tr.selected and 255 or 190)or Color(150,150,150,140)
if self.wallTexture and type(Render.Image)=="function"then
Render.Image(self.wallTexture,Vec2(tp.x-10,tp.y-10),Vec2(20,20),tint,4,0,Vec2(0,0),Vec2(1,1),0)
else Render.FilledCircle(tp,9,tr.selected and Color(90,210,255,255)or Color(90,170,200,190))end
if tr.selected and type(Render.Circle)=="function"then
Render.Circle(tp,(tr.handleSelected and 15*pulse or 13),Color(255,222,100,255),2,0,1,false,24)
end
if self.font then Render.Text(self.font,14,"G"..tr.group..(tr.enabled and""or" OFF"),Vec2(tp.x+12,tp.y+8),Color(190,230,255,255))end
end
for _,tr in ipairs(scene.triggers or{})do if not tr.selected then groupIcon(tr)end end
for _,tr in ipairs(scene.triggers or{})do if tr.selected then groupIcon(tr)end end
if scene.direction then
local selected
for _,m in ipairs(scene.markers)do if m.selected then selected=m;break end end
if selected then
local a=proj(selected.pos.x,selected.pos.y,selected.pos.z)
local b=proj(scene.direction.x,scene.direction.y,scene.direction.z)
line(a,b,Color(255,220,100,255),2)
if b then
Render.FilledCircle(b,8,Color(255,220,100,255))
if self.font then Render.Text(self.font,14,"DIRECTION",Vec2(b.x+11,b.y-7),Color(255,220,100,255))end
end
end
end
end
return D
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
if not finite(mana)then return nil,"mana unavailable"end
local seen=false
for _,name in ipairs({"item_starforge","item_meteor_hammer"})do
local it=call(NPC and NPC.GetItem,hero,name,true)
if it then
seen=true
local enabled=call(Item and Item.IsItemEnabled,it)
local castable=call(Ability and Ability.IsCastable,it,mana)
if enabled==true and castable==true then return it,name end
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
if not finite(mana)or call(Ability and Ability.IsCastable,state.item,mana)~=true then return"fail","hammer no longer castable"end
if not order(hero,state.item,state.target)then return"fail","hammer cast order failed"end
state.phase="waiting_channel";state.sentAt=now
return"pending"
end
local function begin(step,now)
local hero=ctx.hero()
if not hero or call(Entity and Entity.IsAlive,hero)~=true or not position(step.pos)then return"fail","hero or hammer target unavailable"end
if type(Ability and Ability.IsChannelling)~="function"then return"fail","item channel API unavailable"end
local it,name=item(hero);if not it then return"fail",name end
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
do
local presetData=[=[IWAM3;1,1500.000000,9,1195.937500,7324.718750,134.000000|7,move,792.656616,7339.958008,134.000000,-,0|1,pull1,488.637299,7674.905273,134.000000,-,0|2,pull2,2041.111084,7957.175293,128.000000,-,0|3,wall,1195.937500,7324.718750,134.000000,104.054838,0|8,move,1166.141113,7454.341797,134.000000,-,0|5,alacrity_attack,1195.937500,7324.718750,134.000000,-,0;1,1500.000000,10,-1506.100220,-7830.234863,134.000000|5,move,-1217.182007,-7880.736328,133.999878,-,0|1,pull1,-741.774048,-7705.219727,134.000000,-,0|2,pull2,-2477.503418,-8199.066406,128.000000,-,0|3,wall,-1777.531250,-7728.750000,134.000000,286.853875,0|7,alacrity_attack,-1673.612549,-7901.261719,134.000000,-,0|8,attack_walk,-1663.484253,-7944.009277,134.000000,-,0;1,1500.000000,12,-7719.476562,-1078.475098,256.000000|7,move,-7830.933594,-939.765259,256.000000,-,0|2,pull2,-8179.627930,-463.900513,256.000000,-,0|3,wall,-7788.834473,-1219.534912,256.000000,184.753750,0|11,move,-7999.329590,-1210.923096,256.000000,-,0|6,alacrity_attack,-7949.504883,-1194.761963,256.000122,-,0|9,attack_walk,-7760.379883,-937.112183,256.000000,-,0;1,1500.000000,5,8376.750000,380.562500,256.000000|1,pull1,8461.458984,1432.430176,256.000000,-,0|2,wall,8376.750000,380.562500,256.000000,165.925280,0|3,pull2,7905.744629,17.087646,256.000000,-,0|4,alacrity_attack,8085.343750,653.812500,256.000000,-,1;1,1500.000000,8,3773.091064,-557.609680,256.000000|7,move,3676.577393,-682.792603,256.000000,-,0|1,pull1,3325.520508,-1205.142700,256.000122,-,0|2,pull2,4093.598145,27.888916,256.000000,-,0|3,wall,3586.812500,-488.781250,256.000000,330.444416,0|5,alacrity_attack,3773.091064,-557.609680,256.000000,-,0|6,attack_walk,3773.091064,-557.609680,256.000000,-,0;1,1500.000000,7,-4837.562988,4605.000000,128.000000|5,move,-4564.088379,4805.152832,128.000000,-,0|1,pull1,-4139.189941,4800.254395,128.000000,-,0|6,move,-4839.361328,4420.458496,128.000000,-,0|2,pull2,-4947.362305,4120.848633,128.000000,-,0|3,wall,-4837.562988,4605.000000,128.000000,329.038271,0|4,alacrity_attack,-4798.375000,4479.812500,128.000000,-,1;1,1500.000000,6,4289.987305,-4374.520508,128.000000|4,move,4358.932129,-4276.492676,128.000000,-,0|1,pull1,4749.552734,-3895.549316,128.000000,-,0|2,wall,4054.625000,-4385.687500,128.000000,333.256705,0|5,move,4221.810059,-4430.085449,128.000000,-,0|3,alacrity_attack,4274.750000,-4451.781250,128.000000,-,1;1,1500.000000,9,-1831.781250,4499.250000,202.968750|7,move,-2101.423340,4246.950195,256.000000,-,0|1,pull1,-2575.856445,3862.604004,255.999878,-,0|2,pull2,-763.383789,4930.796875,134.000000,-,0|3,wall,-1839.232056,4643.594727,134.000000,299.509204,0|8,move,-1752.587524,4403.334473,210.626587,-,0|5,alacrity_attack,-1831.781250,4499.250000,202.968750,-,0;1,1500.000000,12,1270.710693,-4586.451172,256.000000|1,pull1,1882.400146,-4029.904785,256.000000,-,0|11,move,801.657959,-4816.045410,134.000000,-,0|2,pull2,185.485107,-5148.545410,134.000000,-,0|3,wall,1219.172729,-4796.093750,134.000000,129.331544,0|10,move,1037.397095,-4640.428711,134.000000,-,0|6,alacrity_attack,1104.696045,-4620.543945,162.076172,-,0|7,attack_walk,1177.703613,-4469.064941,256.000000,-,0;1,1500.000000,10,-4414.746094,380.997803,256.000000|1,pull1,-4805.433594,-98.420227,256.000122,-,0|2,pull2,-4032.260254,905.501160,256.000000,-,0|3,wall,-4608.590332,549.443726,256.000000,322.007547,0|9,move,-4373.418945,381.166626,256.000000,-,0|6,alacrity_attack,-4257.696777,297.595947,256.000000,-,0|8,attack_walk,-3958.548828,117.985474,256.000000,-,0;1,1500.000000,17,-1671.252197,-3960.226074,128.000000|2,pull1,-1533.215576,-3378.920410,128.000122,-,0|1,wall,-1523.248535,-4339.222168,128.000000,159.129666,0|3,pull2,-2076.167969,-4685.250000,128.000000,-,0|15,move,-1760.630127,-4230.437988,128.000000,-,0|9,alacrity_attack,-1724.360474,-4137.536621,128.000000,-,0|12,attack_walk,-1801.606445,-3999.354248,128.000122,-,0|16,attack_walk,-1609.933105,-4442.507324,128.000000,-,0;1,1500.000000,8,1400.632812,3416.362793,128.000000|2,pull1,1025.393921,2684.003418,128.000000,-,0|7,move,1276.187012,3516.367432,128.000000,-,0|3,pull1,1215.464355,4079.541748,127.999878,-,0|1,wall,1463.530762,3362.617920,128.000000,173.181177,0|6,move,1280.537354,3393.084473,128.000000,-,0|4,alacrity_attack,1265.474854,3371.029053,128.000000,-,0]=]
local H={run=nil,hero=nil,status="Ready",swallow=false,views={},readOnly=false}
H.tracker=Mod.Tracker.new()
local function safeCall(fn,...)
if type(fn)~="function"then return nil end
local ok,a,b=pcall(fn,...);if ok then return a,b end
end
local function activeRun()return H.run and H.run.phase~="done"and H.run.phase~="failed"and H.run.phase~="cancelled"end
local function worldPoint(p)
if not p then return nil end
local z=safeCall(World and World.GetGroundZ,p.x,p.y)
if type(z)~="number"or z~=z or math.abs(z)>4000 then z=p.z end
return Vector(p.x,p.y,z+12)
end
local api={}
function api.running()return activeRun()==true end
function api.captured()return safeCall(Input and Input.IsInputCaptured)==true end
function api.mouse()return safeCall(Input and Input.GetCursorPos)end
function api.project(p)
local v,vis=safeCall(Render and Render.WorldToScreen,worldPoint(p))
if vis==true then return v end
end
function api.worldCursor()return safeCall(Input and Input.GetWorldCursorPos)end
local keys={active="points_independent_trigger_v3_active",slot_A="points_independent_trigger_v3_a",slot_B="points_independent_trigger_v3_b",legacy="points_independent_trigger_v3_unused"}
H.journal=Mod.Journal({
read=function(key,default)
if not Config or type(Config.ReadString)~="function"then return nil end
return Config.ReadString("icewall_assist",keys[key],default)
end,
write=function(key,value)
if not Config or type(Config.WriteString)~="function"then return false end
Config.WriteString("icewall_assist",keys[key],value);return true
end,
validate=function(payload)return Mod.Model.decode(payload)~=nil end
})
function api.save(text)
if H.readOnly then return false end
local ok=H.journal:save(text);return ok==true
end
H.editor=Mod.Editor(Mod.Model,api)
local function loadGroups()
local text,journalReason=H.journal:load()
H.readOnly=H.journal.readOnly==true
if not text and not H.readOnly then
local oldKeys={active="points_modular_draft_active",slot_A="points_modular_draft_slot_a",slot_B="points_modular_draft_slot_b",legacy="points_modular_draft_v1"}
local old=Mod.Journal({read=function(key,default)return Config.ReadString("icewall_assist",oldKeys[key],default)end,
write=function()return false end,validate=function(payload)return Mod.Model.decode(payload)~=nil end})
text,journalReason=old:load();if old.readOnly then H.readOnly=true end
end
local groups,err
if H.readOnly then err=journalReason end
if type(text)=="string"and text~=""then
local why;groups,why=Mod.Model.decode(text)
if not groups then H.readOnly=true;err=why end
else
if type(storageStatus)=="string"and storageStatus:find("Invalid saved data",1,true)then
H.readOnly=true;err="Legacy data invalid; built-ins loaded read-only"
end
if storageStatus=="Using 11 built-in spots; edits will be saved"then
groups,err=Mod.Model.decode(presetData)
if not groups then H.readOnly=true end
else
groups={}
for i,spot in ipairs(spots)do
local g,why=Mod.Model.fromLegacy(spot)
if not g then H.readOnly=true;err="Legacy group "..i..": "..tostring(why);groups=nil;break end
groups[i]=g
end
end
end
if not groups then
H.status="Modular data invalid; read-only: "..tostring(err)
groups={}
for _,spot in ipairs(builtins)do local g=Mod.Model.fromLegacy(spot);if g then groups[# groups+1]=g end end
end
if not H.editor:load(groups)then error("Modular editor load failed")end
if H.readOnly then
H.status="Read-only: "..tostring(err or H.status);H.editor.message=H.status
else H.status="Loaded "..# groups.." modular groups; legacy configuration unchanged"end
end
loadGroups()
for _,page in ipairs(NX.pages)do
if page.id=="icewall"then
for _,control in ipairs(page.controls)do
if control~=ui.enabled and control~=ui.debug then control:Disabled(true)end
end
end
end
ui.debug:SetCallback(function()
local enabled=ui.debug:Get()==true;H.editor:setDebug(enabled)
if not enabled and H.window then H.window:reset()end
end)
local context={}
function context.hero()return localHero()end
function context.player()return safeCall(Players and Players.GetLocal)end
function context.alacritySkipped(reason)
safeCall(Log and Log.Write,"[Ice Wall Modular] Alacrity skipped; attack continues: "..tostring(reason))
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
local function handlers()
return{move=Mod.Move(context),pull1=Mod.Pull(context),pull2=Mod.Pull(context),
wall=Mod.Wall(context,Mod.Move(context)),hammer=Mod.Hammer(context),attack=Mod.Attack(context),
attack_walk=Mod.AttackWalk(context,Mod.Attack(context)),alacrity_attack=Mod.Alacrity(context,Mod.Move(context),Mod.Attack(context))}
end
local uiContext={debug=ui.debug,now=time}
function uiContext.exportLog(text)
if not Log or type(Log.Write)~="function"then return false end
local size=900;local total=math.ceil(# text/size)
if total<1 then return false end
for i=1,total do
local ok,result=pcall(Log.Write,string.format("[Ice Wall Modular Export] PART %d/%d ",i,total)..text:sub((i-1)*size+1,i*size))
if not ok or result==false then return false end
end
return true
end
function uiContext.heroPose()
local hero=context.hero();local p=hero and safeCall(Entity and Entity.GetAbsOrigin,hero)
local rot=hero and safeCall(Entity and Entity.GetRotation,hero)
local dir=rot and safeCall(rot.GetForward,rot)
if not p or not dir or(dir.x*dir.x+dir.y*dir.y)<0.0001 then return nil end
return p,(atan2(dir.y,dir.x)*180/math.pi)%360
end
uiContext.presetData=presetData
H.menu=Mod.Backup(tab,H.editor,uiContext)
H.draw=Mod.Draw(H.editor,{hammerRadius=function()
local hero=context.hero();if not hero then return nil end
local items={}
for _,name in ipairs({"item_starforge","item_meteor_hammer"})do
local it=safeCall(NPC and NPC.GetItem,hero,name,true)
if it then items[# items+1]=it end
end
local chosen
local mana=safeCall(NPC and NPC.GetMana,hero)
for _,it in ipairs(items)do
if safeCall(Item and Item.IsItemEnabled,it)==true and safeCall(Ability and Ability.IsCastable,it,mana)==true then chosen=it;break end
end
chosen=chosen or items[1]
return chosen and safeCall(Ability and Ability.GetLevelSpecialValueFor,chosen,"impact_radius")or nil
end})
local function cancel(reason,stopHero)
if H.prep then H.prep:cancel();H.prep=nil end
if H.run and H.run.phase~="done"and H.run.phase~="failed"and H.run.phase~="cancelled"then H.run:cancel(reason)end
H.status=reason
if stopHero and H.hero then stop(H.hero)end
s.phase="IDLE";s.spot=nil;s.runStartedAt=nil
H.hero=nil;H.tracker:reset(nil)
safeCall(Log and Log.Write,"[Ice Wall Modular] "..reason)
end
local NEUTRAL_START_RADIUS=1500
function H.neutralCheck(trigger)
if not trigger or type(trigger.x)~="number"or type(trigger.y)~="number"then return nil,"trigger position unavailable"end
local all=safeCall(NPCs and NPCs.GetAll)
if type(all)~="table"then return nil,"neutral scan unavailable"end
for _,unit in pairs(all)do
if Pull.neutral(unit)then
local pos=safeCall(Entity and Entity.GetAbsOrigin,unit)
if pos and type(pos.x)=="number"and type(pos.y)=="number"and distance(pos,trigger)<=NEUTRAL_START_RADIUS then return true end
end
end
return false,"no visible neutral creeps within 1500 (or camp in fog)"
end
local function startGroup(i)
local group=H.editor.groups[i];local hero=context.hero()
if not group or group.enabled==false or not hero or safeCall(Entity and Entity.IsAlive,hero)~=true then H.status="Group disabled or Invoker unavailable";return end
local p=safeCall(Entity.GetAbsOrigin,hero)
if not group.trigger or not p or distance(p,group.trigger)>C.range then H.status="TOO FAR";return end
local found,reason=H.neutralCheck(group.trigger)
if found~=true then
H.status="Farm blocked: "..tostring(reason);H.editor.message=H.status
H.blockedGroup=i;H.blockedUntil=time()+3;H.blockedLabel=found==nil and"SCAN UNAVAILABLE"or"NO VISIBLE CREEPS"
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status);return
end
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
H.hero=hero;H.run=runner;H.tracker:reset(hero);QuickCancel.capture()
s.phase="MODULAR";s.spot=H.views[i];s.runStartedAt=time()
if result=="pending"then
H.prep=prep;H.prepGroup=i;H.status="Preparing Ice Wall before route: Group "..i
else
H.prep=nil;H.status="Route started: Group "..i
end
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
end
H.window=Mod.Window(H.editor,{mouse=api.mouse,captured=api.captured,now=time,heroPose=uiContext.heroPose,running=activeRun,
leftDown=function()return safeCall(Input and Input.IsKeyDown,Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_MOUSE1,true)end,run=function(i)
if activeRun()then cancel("Cancelled by editor",true)else startGroup(i)end
end})
function SpotIcons.status(point)
if point.enabled==false then return"DISABLED",false,0 end
if H.blockedGroup==point.group and time()<(H.blockedUntil or 0)then return H.blockedLabel or"FARM BLOCKED",false,0 end
local hero=context.hero();local p=hero and safeCall(Entity.GetAbsOrigin,hero)
if not p or distance(p,point.pos)>C.range then return"TOO FAR",false,0 end
return"READY",true,0
end
local function drawTriggers(hero)
local scene=H.editor:scene();SpotIcons.beginFrame(hero)
for i,tr in ipairs(scene.triggers or{})do
local view=H.views[i]or{};H.views[i]=view;view.pos=tr.pos;view.enabled=tr.enabled;view.group=tr.group
local sp,visible=safeCall(Render.WorldToScreen,Vector(tr.pos.x,tr.pos.y,tr.pos.z))
if sp and visible then SpotIcons.draw(view,sp,Color(0,210,255,255))end
end
SpotIcons.frame=nil
end
function script.OnDraw()
if not ui.enabled:Get()then return end
local hero=context.hero();if not hero or safeCall(Entity and Entity.IsAlive,hero)~=true then return end
if ui.debug:Get()then H.window:poll();H.draw:draw(time());H.window:draw()else drawTriggers(hero)end
end
function script.OnKeyEvent(data)
if not data then return true end
local events=Enum and Enum.EKeyEvent;if not events then return true end
if data.event==events.EKeyEvent_KEY_DOWN and H.window:keyboard(data.key)then return false end
if data.key~=Enum.ButtonCode.KEY_MOUSE1 then return true end
if H.window.swallow and data.event==events.EKeyEvent_KEY_DOWN then return false end
if data.event==events.EKeyEvent_KEY_UP then
if H.window:mouseUp()then return false end
if H.editor:mouseUp()then return false end
if H.swallow then H.swallow=false;return false end
return true
end
if data.event~=events.EKeyEvent_KEY_DOWN then return true end
H.window:clearPendingRelease()
if not ui.enabled:Get()then return true end
if ui.debug:Get()then
if H.window:mouseDown()then return false end
if not api.captured()then
local keys=Enum and Enum.ButtonCode
local ctrl=keys and(safeCall(Input and Input.IsKeyDown,keys.KEY_LCONTROL,true)==true
or safeCall(Input and Input.IsKeyDown,keys.KEY_RCONTROL,true)==true)
local shift=keys and(safeCall(Input and Input.IsKeyDown,keys.KEY_LSHIFT,true)==true
or safeCall(Input and Input.IsKeyDown,keys.KEY_RSHIFT,true)==true)
local scene=H.editor:scene();local mx,my=api.mouse();local hits={}
if type(mx)=="number"and type(my)=="number"then
for _,tr in ipairs(scene.triggers or{})do
local p=api.project(tr.pos)
if p then
local d=(p.x-mx)^2+(p.y-my)^2
if d<=14*14 then hits[# hits+1]={tr=tr,d=d}end
end
end
end
table.sort(hits,function(a,b)
if math.abs(a.d-b.d)>0.01 then return a.d<b.d end
if a.tr.group==scene.group and b.tr.group~=scene.group then return true end
if b.tr.group==scene.group and a.tr.group~=scene.group then return false end
return a.tr.group<b.tr.group
end)
if# hits>0 and(ctrl or shift)then
local target=hits[1].tr
if shift and not ctrl and# hits>1 then
local current
for k,hit in ipairs(hits)do if hit.tr.group==scene.group then current=k;break end end
if current then target=hits[current%# hits+1].tr end
end
H.editor:selectGroup(target.group);H.window.first=1
H.editor.message="Selected Group "..target.group;H.swallow=true
if ctrl then
local i=target.group;local view=H.views[i]or{};H.views[i]=view
view.pos=target.pos;view.enabled=target.enabled;view.group=i
if activeRun()then cancel("Cancelled by debug trigger",true)else startGroup(i)end
end
return false
elseif# hits>0 then
local target=hits[1].tr
if target.group~=scene.group then
H.editor:selectGroup(target.group);H.window.first=1;H.editor.message="Selected Group "..target.group;H.swallow=true;return false
end
if H.editor.moduleId~=0 then
local overlaps=false
for _,node in ipairs(scene.markers or{})do
if node.selected then
local p=api.project(node.pos)
if p and(p.x-mx)^2+(p.y-my)^2<=14*14 then overlaps=true end
if scene.direction then
p=api.project(scene.direction)
if p and(p.x-mx)^2+(p.y-my)^2<=14*14 then overlaps=true end
end
end
end
if not overlaps then H.editor:selectModule(0);H.editor.message="Trigger selected";H.swallow=true;return false end
end
end
end
return not H.editor:mouseDown()
end
if api.captured()then return true end
local hero=context.hero();if not hero or safeCall(Entity and Entity.IsAlive,hero)~=true then return true end
for i=1,# H.editor.groups do
local view=H.views[i]
local sp,vis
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
H.menu.refresh()
if not ui.enabled:Get()then if activeRun()then cancel("Disabled",true)end;if H.window.swallow then H.window:reset()end;return end
if H.editor.drag then H.editor:mouseMove()end
if H.window.drag then H.window:mouseMove()end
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
local found,reason
if group then found,reason=H.neutralCheck(group.trigger)end
if not group or group.enabled==false or not pos or distance(pos,group.trigger)>C.range then
why="start conditions changed while invoking: disabled, unavailable or too far"
H.blockedLabel="TOO FAR OR DISABLED"
elseif found~=true then
why="start conditions changed while invoking: "..tostring(reason)
H.blockedLabel=found==nil and"SCAN UNAVAILABLE"or"NO VISIBLE CREEPS"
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
local preserveCast=failed and failed.kind=="wall"and wall and type(wall.noStopOnFailure)=="function"and wall.noStopOnFailure()
local walk=H.run.handlers.attack_walk
local preserveGround=failed and failed.kind=="attack_walk"and walk and type(walk.noStopOnFailure)=="function"and walk.noStopOnFailure()
H.status="Route stopped: "..tostring(reason);if not preserveCast and not preserveGround then stop(hero)end;s.phase="IDLE";s.spot=nil;s.runStartedAt=nil;H.hero=nil;H.tracker:reset(nil)
safeCall(Log and Log.Write,"[Ice Wall Modular] "..H.status)
end
end
function script.OnGameEnd()cancel("Game ended",false);H.editor:resetInput();H.window:reset();H.swallow=false end
function script.OnUpdateEx()
if Engine and type(Engine.IsInGame)=="function"and not Engine.IsInGame()then
if activeRun()then cancel("Left match",false)end
if H.editor.drag or H.editor.swallow then H.editor:resetInput()end
H.swallow=false;H.window:reset()
end
end
script.__nexusStatus=function()return"Invoker / "..tostring(H.status).." / "..# H.editor.groups.." groups"end
script.__nexusLogSnapshot=function()
local rows={"Ice Wall Modular | status="..tostring(H.status).." | editor="..tostring(H.editor.message).." | readOnly="..tostring(H.readOnly)}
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
local cfg={}
local state={
nextThink=0,
lastTargetIndex=-1,
lastPickupOrderTime=0,
lastReturnOrderTime=0,
awaitingGemAfterPickup=false,
pendingPickupTargetIndex=-1,
}
local function resolveEnumValue(container,names)
if not container then
return nil
end
for i=1,# names do
local value=container[names[i]]
if value~=nil then
return value
end
end
return nil
end
local function getTurboModeValue()
return resolveEnumValue(Enum and Enum.GameMode or nil,{
"DOTA_GAMEMODE_TURBO",
"GAMEMODE_TURBO",
"TURBO",
})
end
local function isTurboMode()
if not(GameRules and GameRules.GetGameMode)then
return false
end
local current=GameRules.GetGameMode()
local turbo=getTurboModeValue()
if turbo~=nil then
return current==turbo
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
local function resolvePickupOrder()
return resolveEnumValue(Enum and Enum.UnitOrder or nil,{
"DOTA_UNIT_ORDER_PICKUP_ITEM",
"PICKUP_ITEM",
})
end
local function resolveIssuer()
return resolveEnumValue(Enum and Enum.PlayerOrderIssuer or nil,{
"DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY",
"PLAYER_ORDER_ISSUER_PASSED_UNIT_ONLY",
"DOTA_ORDER_ISSUER_HERO_ONLY",
"PLAYER_ORDER_ISSUER_HERO_ONLY",
})
end
local function getLocalPlayer(hero)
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
local function getGemPhysical(courierPos,maxDistance)
local list=PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll()or nil
if not list then
return nil
end
local bestPhysical=nil
local bestDistance=math.huge
for i=1,# list do
local physical=list[i]
if physical then
local item=PhysicalItem.GetItem(physical)
if item and Ability.GetName(item)=="item_gem"then
local pos=Entity.GetAbsOrigin(physical)
local dist=courierPos:Distance2D(pos)
if dist<=maxDistance and dist<bestDistance then
bestDistance=dist
bestPhysical=physical
end
end
end
end
return bestPhysical
end
local function courierHasGem(courier)
if NPC.GetItem then
local itemReal=NPC.GetItem(courier,"item_gem",true)
if itemReal then
return true
end
local itemAny=NPC.GetItem(courier,"item_gem",false)
if itemAny then
return true
end
end
if NPC.GetItemByIndex then
for i=0,20 do
local item=NPC.GetItemByIndex(courier,i)
if item and Ability.GetName(item)=="item_gem"then
return true
end
end
end
return false
end
local function hasPhysicalItemByIndex(targetIndex)
if targetIndex==nil or targetIndex<0 then
return false
end
local list=PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll()or nil
if not list then
return false
end
for i=1,# list do
local physical=list[i]
if physical and Entity.GetIndex(physical)==targetIndex then
return true
end
end
return false
end
local function issuePickupOrder(player,orderType,target,pos,issuer,courier)
Player.PrepareUnitOrders(
player,
orderType,
target,
pos,
nil,
issuer,
courier,
false,
false,
false,
false,
"auto_courier_pick_gem",
true
)
end
local function issueReturnToStash(courier,now,minDelay)
if now-state.lastReturnOrderTime<math.max(minDelay,0.6)then
return
end
if not(NPC and NPC.GetAbility and Ability and Ability.CastNoTarget)then
return
end
local returnAbility=NPC.GetAbility(courier,"courier_return_stash_items")
if not returnAbility then
return
end
Ability.CastNoTarget(returnAbility,false,false,true,"auto_courier_return_stash")
state.lastReturnOrderTime=now
end
local function initMenu()
local root=Menu and Menu.Create and Menu.Create("Scripts","Utility")or nil
if not root then
return
end
local tab=root:Create("Courier Gem")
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
local function makeSliderInt(container,name,min,max,default,fmt)
if container and container.SliderInt then
return container:SliderInt(name,min,max,default)
end
if container and container.Slider then
return container:Slider(name,min,max,default,fmt)
end
if container and container.SliderFloat then
return container:SliderFloat(name,min,max,default)
end
return nil
end
cfg.enabled=group.Switch and group:Switch("Enable",false)or nil
cfg.anyMode=group.Switch and group:Switch("Work in any game mode",false)or nil
cfg.maxDistance=makeSliderInt(group,"Search distance",1000,20000,18000,"%d")
if not cfg.enabled or not cfg.anyMode or not cfg.maxDistance then
return
end
local function updateControls()
local enabled=cfg.enabled:Get()
if cfg.anyMode.Disabled then
cfg.anyMode:Disabled(not enabled)
end
if cfg.maxDistance.Disabled then
cfg.maxDistance:Disabled(not enabled)
end
end
if cfg.enabled.SetCallback then
cfg.enabled:SetCallback(updateControls,true)
end
end
function script.OnUpdate()
if not cfg.enabled or not cfg.anyMode or not cfg.maxDistance then
return
end
local now=GameRules.GetGameTime()
if now<state.nextThink then
return
end
state.nextThink=now+0.10
if not cfg.enabled:Get()then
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
if not cfg.anyMode:Get()and not isTurboMode()then
state.lastTargetIndex=-1
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
return
end
local hero=Heroes.GetLocal()
if not hero or not Entity.IsAlive(hero)then
return
end
local courier=Couriers.GetLocal and Couriers.GetLocal()or nil
if not courier or not Entity.IsAlive(courier)then
return
end
local minDelay=0.8
if state.awaitingGemAfterPickup then
if courierHasGem(courier)then
issueReturnToStash(courier,now,minDelay)
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
return
end
if not hasPhysicalItemByIndex(state.pendingPickupTargetIndex)then
if NPC and NPC.GetAbility and Ability and Ability.CastNoTarget then
local returnAbility=NPC.GetAbility(courier,"courier_return_stash_items")
if returnAbility then
Ability.CastNoTarget(returnAbility,false,false,true,"auto_courier_return_canceled")
state.lastReturnOrderTime=now
end
end
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
end
return
end
local player=getLocalPlayer(hero)
if not player then
return
end
local orderType=resolvePickupOrder()
local issuer=resolveIssuer()
if orderType==nil or issuer==nil then
return
end
local gemPhysical=getGemPhysical(Entity.GetAbsOrigin(courier),cfg.maxDistance:Get())
if not gemPhysical then
state.lastTargetIndex=-1
return
end
local targetIndex=Entity.GetIndex(gemPhysical)
if state.lastTargetIndex==targetIndex and(now-state.lastPickupOrderTime)<minDelay then
return
end
issuePickupOrder(player,orderType,gemPhysical,Entity.GetAbsOrigin(gemPhysical),issuer,courier)
state.lastTargetIndex=targetIndex
state.lastPickupOrderTime=now
state.awaitingGemAfterPickup=true
state.pendingPickupTargetIndex=targetIndex
end
function script.OnGameEnd()
state.nextThink=0
state.lastTargetIndex=-1
state.lastPickupOrderTime=0
state.lastReturnOrderTime=0
state.awaitingGemAfterPickup=false
state.pendingPickupTargetIndex=-1
end
initMenu()
script.__nexusStatus=function()return NX.L("宝石目标索引：","Gem target index: ")..tostring(state.lastTargetIndex or-1).."  /  "..(state.awaitingGemAfterPickup and NX.L("等待拾取确认","Awaiting pickup")or NX.L("扫描就绪","Scanning ready"))end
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
local invokerAlacrityTab=Menu.Create("Heroes","Hero List","Invoker"):Create("Alacrity")
local alacrityPage=invokerAlacrityTab:Create("Main")
ui.alacrity=alacrityPage:Switch("Auto Alacrity on Push Spirits",true)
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
local logs=tab:Create("Logs")
logs:Button("Export Debug Log",function()F.exportLog()end)
ui.logPage=logs:Input("Log Page / Copy Instructions","Click Export Debug Log")
ui.logText=logs:Input("Exported Log","")
logs:Button("Previous Log Page",function()F.showLogPage(-1)end)
logs:Button("Next Log Page",function()F.showLogPage(1)end)
function F.showLogPage(delta)
if not S.logPages then S.message="Click Export Debug Log first";return end
S.logPage=math.max(1,math.min(# S.logPages,(S.logPage or 1)+(delta or 0)))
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
local full=table.concat(rows," || "):gsub("[\r\n]"," ")
S.logSnapshot=full;S.logPage=1
local size=math.max(64,# full)
repeat
S.logPages={};for i=1,# full,size do S.logPages[# S.logPages+1]=full:sub(i,i+size-1)end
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
local pts={};for _,p in ipairs(points)do pts[# pts+1]=F.copy(p)end
if# pts<2 then return end
if pts[1].x+pts[1].y>pts[# pts].x+pts[# pts].y then
local rev={};for i=# pts,1,-1 do rev[# rev+1]=pts[i]end;pts=rev
end
local cum={0};for i=2,# pts do cum[i]=cum[i-1]+F.dist(pts[i-1],pts[i])end
return{pts=pts,cum=cum,length=cum[# cum]}
end
function F.project(path,p)
local best,s=math.huge,0
for i=1,# path.pts-1 do
local a,b=path.pts[i],path.pts[i+1];local x,y=b.x-a.x,b.y-a.y
local l=x*x+y*y;local t=l>0 and math.max(0,math.min(1,((p.x-a.x)*x+(p.y-a.y)*y)/l))or 0
local q=Vector(a.x+x*t,a.y+y*t,0);local d=F.dist(q,p)
if d<best then best=d;s=path.cum[i]+(path.cum[i+1]-path.cum[i])*t end
end
return s,best
end
function F.at(path,s)
s=math.max(0,math.min(path.length,s))
for i=1,# path.pts-1 do
if s<=path.cum[i+1]then
local a,b=path.pts[i],path.pts[i+1]
local t=(s-path.cum[i])/math.max(0.01,path.cum[i+1]-path.cum[i])
return F.ground(Vector(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z+(b.z-a.z)*t))
end
end
return F.ground(path.pts[# path.pts])
end
function F.paths()
for _,manager in ipairs({LaneGroupsManager or{},LaneCreepsManager or{}})do
for _,g in pairs(manager.all_groups or manager.list or{})do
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
local best,lane=math.huge,2
for i,p in ipairs(S.paths)do local _,d=F.project(p,pos);if d<best then best,lane=d,i end end
return lane
end
function F.sameLane(p,lane)
local _,d=F.project(S.paths[lane],p)
return d<1600 and F.nearestLane(p)==lane
end
function F.offscreen(pos)
local p,visible=F.call(Render.WorldToScreen,pos)
if not p or visible~=true then return true end
local size=F.call(Render.ScreenSize)
return size and(p.x<0 or p.y<0 or p.x>size.x or p.y>size.y)or false
end
function F.order(u,kind,goal,target,now,urgent)
local hero=Heroes.GetLocal();local player=Players.GetLocal();local pid=player and F.call(Player.GetPlayerID,player)
if not ui.enable:Get()or not F.owned(u.ent,hero,pid)or not F.canAutomate(u,now)then return false end
if u.role~="push"and
(kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE or kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET)then return false end
local pos=Entity.GetAbsOrigin(u.ent)
local off=F.offscreen(pos)
local old=u.order
local same=old and old.kind==kind and old.target==target and(target~=nil or F.dist(old.goal,goal)<90)and old.off==off
if old and not urgent and now-old.at<C.orderMin then return false end
if same and not urgent then
if kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET then
if F.call(NPC.IsAttacking,u.ent)==true or F.call(NPC.IsRunning,u.ent)==true or now-old.at<C.attackRefresh then return false end
end
if kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET and now-old.at<C.moveRefresh then return false end
end
local player=Players.GetLocal();if not player then return false end
S.sending=true
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,target,goal,nil,
Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,u.ent,
false,false,false,false,C.tag,off)
S.sending=false
if ok and result~=false then
u.order={kind=kind,target=target,goal=F.copy(goal),at=now,off=off}
F.log("ORDER",string.format("unit=%s kind=%s minimap=%s callback=false",tostring(F.call(Entity.GetIndex,u.ent)),tostring(kind),tostring(off)))
return true
end
F.log("ORDER_FAILED",tostring(result));return false
end
function F.move(u,p,now,urgent)return F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,p,nil,now,urgent)end
function F.holdFire(u,now,reason)
if(u.lastHoldAt or-10)>now-0.10 then return end
local attacking=F.call(NPC.IsAttacking,u.ent)==true
local hold=u.order and u.order.kind==Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
if not hold or attacking then
if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,Entity.GetAbsOrigin(u.ent),nil,now,true)then
u.lastHoldAt=now;u.mode="hold";u.swingUntil=nil
end
end
if reason then u.status=reason end
end
function F.scan(now)
local h=Heroes.GetLocal();local player=Players.GetLocal()
if not h or not player then return end
local team=Entity.GetTeamNum(h);local pid=F.call(Player.GetPlayerID,player)
local w={allies={},enemies={},heroes={},towers={},buildings={},team=team,hero=h}
local list=F.call(NPCs.GetAll)or{}
for _,e in pairs(list)do
if F.alive(e)then
local name=F.name(e);local et=Entity.GetTeamNum(e)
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
local present=false;for _,v in ipairs(w.heroes)do if v.ent==e then present=true;break end end
if not present then w.heroes[# w.heroes+1]={ent=e,pos=Entity.GetAbsOrigin(e)}end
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
function F.crossTower(from,to,w,allowEscape)
local dx,dy=to.x-from.x,to.y-from.y
local len=dx*dx+dy*dy
if len<1 then return end
for _,t in ipairs(w.towers)do
local escaping=allowEscape and F.dist(from,t.pos)<F.towerRadius(t)and F.dist(to,t.pos)>F.towerRadius(t)+50
if not F.towerSafe(t,w)and not escaping then
local k=math.max(0,math.min(1,((t.pos.x-from.x)*dx+(t.pos.y-from.y)*dy)/len))
local closest=Vector(from.x+dx*k,from.y+dy*k,0)
if F.dist(closest,t.pos)<F.towerRadius(t)then return t end
end
end
end
function F.retreat(u,now,reason)
local path=S.paths[u.lane];local pos=Entity.GetAbsOrigin(u.ent);local s=F.project(path,pos)
local goal=F.at(path,s-u.dir*1100)
if u.threat and F.dist(goal,u.threat)<F.dist(pos,u.threat)+100 then
local dx,dy=pos.x-u.threat.x,pos.y-u.threat.y;local len=math.max(1,math.sqrt(dx*dx+dy*dy))
goal=F.ground(Vector(pos.x+dx/len*1000,pos.y+dy/len*1000,pos.z))
end
u.status=reason
local changed=u.mode~="retreat";u.mode="retreat"
F.move(u,goal,now,changed)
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
local best,score
for _,a in ipairs(w.allies)do
if F.regularAlliedCreep(a.ent,w)then
local d=F.dist(Entity.GetAbsOrigin(a.ent),t.pos)
if d<=F.towerAttackRadius(t)and(not score or d<score)then best,score=a,d end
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
local path=u.lane and S.paths[u.lane]
if not path then return false end
local endpoint=u.dir==1 and path.pts[# path.pts]or path.pts[1]
local progress=F.project(path,pos)
local remaining=u.dir==1 and path.length-progress or progress
return remaining<=900 and F.dist(pos,endpoint)<=1800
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
local reach=F.attackReach(u.ent,b.ent)
if reach and distance<=reach then return true end
if distance<=1000 then
if u.siegeObjective==b.ent and u.siegeCommitted then return true end
if u.siegeHitTarget==b.ent and now-(u.siegeHitAt or-100)<2 then return true end
if F.towerAlliedCreep(b,w)then return true end
end
return false
end
function F.pushTowerTarget(u,w)
if u.role~="push"then return end
local now=F.now();local pos=Entity.GetAbsOrigin(u.ent);local best,score
local nearbyWave=F.pushNearbyWave(u,w)
local laneEnd=F.atEnemyLaneEnd(u,pos)
local seen={}
for _,list in ipairs({w.buildings or{},w.towers or{}})do
for _,b in ipairs(list)do
if not seen[b.ent]then
seen[b.ent]=true
local distance=F.dist(pos,b.pos)
local rejected=u.siegeRejected and(u.siegeRejected[b.ent]or 0)>now
local core=F.isBaseObjective(b.ent)
local seekRange=core and laneEnd and 4500 or 2000
if distance<=seekRange and not rejected and F.buildingAttackable(b.ent,w)
and(core or not nearbyWave or F.siegeFollowsWave(u,b,w,now))then
local value=distance-(u.siegeObjective==b.ent and 350 or 0)
if not score or value<score then best,score=b,value end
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
local reach=F.attackReach(u.ent,b.ent)
if not reach then return nil,"missing attack range"end
local hull=F.call(NPC.GetHullRadius,b.ent)or 80
local inner=math.max(120,hull+55)
local radius=math.max(inner,reach-65)
local points={}
for _,r in ipairs({radius,math.max(inner,radius*0.65)})do
for i=0,23 do
local angle=i*math.pi/12
local p=F.ground(Vector(b.pos.x+math.cos(angle)*r,b.pos.y+math.sin(angle)*r,b.pos.z))
if F.dist(p,b.pos)<=reach-20 and F.siegeLevel(p,b)
and F.siegeCandidateAllowed(u,p,now)then
points[# points+1]={pos=p,score=F.dist(pos,p)}
end
end
end
table.sort(points,function(a,c)return a.score<c.score end)
local goal,best
for i=1,math.min(6,# points)do
local row=points[i];local cost=row.score
if cost and(not best or cost<best)then goal,best=row.pos,cost end
end
if goal then u.siegeGoal=F.copy(goal);u.siegeGoalAt=now;return goal end
return nil,"no valid same-height attack position candidate"
end
function F.pushSiege(u,w,now,b)
local pos=Entity.GetAbsOrigin(u.ent);local reach=F.attackReach(u.ent,b.ent)
local inReach=reach and F.dist(pos,b.pos)<=reach
local level=F.siegeLevel(pos,b)
local waveCommit=F.dist(pos,b.pos)<=1000 and F.call(NPC.IsTower,b.ent)==true and F.towerAlliedCreep(b,w)~=nil
local hitCommit=u.siegeHitTarget==b.ent and now-(u.siegeHitAt or-100)<2 and F.dist(pos,b.pos)<=1000
if u.siegeObjective~=b.ent then
F.clearSiege(u);u.siegeObjective=b.ent
F.log("PUSH_SIEGE_TARGET",string.format("unit=%s building=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,b.ent))))
end
if inReach or waveCommit or hitCommit then u.siegeCommitted=true end
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
u.towerEvade=nil;u.towerThreat=nil;u.towerResetPending=nil
u.fleeUntil=nil;u.threat=nil
if not inReach or not level then
local goal,reason=F.siegeStandPoint(u,b,now)
if not goal then F.rejectSiege(u,b,now,reason);return false end
if not u.siegeMotionPos or F.dist(pos,u.siegeMotionPos)>50 then
u.siegeMotionPos=F.copy(pos);u.siegeMotionAt=now
end
u.siegeApproachAt=u.siegeApproachAt or now
if now-(u.siegeMotionAt or now)>3 or now-u.siegeApproachAt>15 then
F.rejectSiege(u,b,now,"approach blocked or timed out");return false
end
local changed=u.mode~="siegeApproach"or not u.order or F.dist(u.order.goal,goal)>90
u.mode="siegeApproach";u.status=not level and"Push: climb to building high ground"or"Push: approach enemy structure"
u.siegeResetPending=nil
F.move(u,goal,now,changed);return true
end
u.siegeMotionPos=nil;u.siegeMotionAt=nil;u.siegeApproachAt=nil
local resume=u.siegeResetPending;u.siegeResetPending=nil
local aggressor=F.pushTowerAggressor(u,w,now)
local recipient=aggressor and F.towerAlliedCreep(aggressor,w)or nil
local winding=(u.pushWindupUntil or 0)>now
local readySoon=u.pushNextAttackAt and u.pushNextAttackAt<=now+0.12
if not resume and recipient and not winding and not readySoon and now-(u.siegeResetAt or-100)>=2.5 then
if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,recipient.pos,recipient.ent,now,true)then
u.siegeResetPending=true;u.siegeResetAt=now;u.mode="siegeReset"
u.status="Push: allied-creep aggro reset; remain under tower"
F.log("PUSH_SIEGE_RESET",tostring(F.call(Entity.GetIndex,u.ent)));return true
end
end
local changed=resume or u.mode~="siege"or not u.order or u.order.target~=b.ent
u.mode="siege";u.status="Push: enemy structure priority"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,b.pos,b.ent,now,changed)
return true
end
function F.recordTowerAggro(source,target,now)
local u=target and S.units[target]
if u and u.role=="push"and source and F.call(NPC.IsTower,source)==true then
u.towerThreat={ent=source,untilAt=now+1.2}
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
function F.pushCoverTowerBlocked(u,w,from,to)
for _,t in ipairs(w.towers)do
local target=Tower and F.call(Tower.GetAttackTarget,t.ent)
local attacking=target==u.ent or(u.towerEvade and u.towerEvade==t.ent)
if attacking and F.dist(to,t.pos)+20<F.dist(from,t.pos)then return t end
end
end
function F.pushEvadeTower(u,w,now,tower)
local pos=Entity.GetAbsOrigin(u.ent)
local newThreat=u.towerEvade~=tower.ent
if newThreat then u.towerResetCount=0;u.towerResetAt=nil end
u.towerEvade=tower.ent;u.coverThreatSource=tower.ent
local goal=F.findAllyCover(u,w,now,tower.pos,false)
local recipient=F.towerAlliedCreep(tower,w)
if recipient and(u.towerResetCount or 0)<2 and now-(u.towerResetAt or-10)>=1 then
if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,recipient.pos,recipient.ent,now,true)then
u.towerResetCount=(u.towerResetCount or 0)+1;u.towerResetAt=now
u.towerResetPending=true;u.mode="towerReset"
u.status="Push: attempt tower aggro reset on allied creep"
F.log("PUSH_TOWER_RESET",string.format("unit=%s ally=%s attempt=%d",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,recipient.ent)),u.towerResetCount))
return
end
end
local resetPending=u.towerResetPending;u.towerResetPending=nil
local usingCover=goal~=nil
if not goal then
local length=F.dist(pos,tower.pos)
local dx,dy
if length>1 then dx,dy=(pos.x-tower.pos.x)/length,(pos.y-tower.pos.y)/length
else
local path=S.paths[u.lane]
local back=path and F.at(path,F.project(path,pos)-u.dir*400)or Entity.GetAbsOrigin(w.hero)
length=math.max(1,F.dist(back,tower.pos));dx,dy=(back.x-tower.pos.x)/length,(back.y-tower.pos.y)/length
end
local radius=F.towerRadius(tower)+140
goal=F.ground(Vector(tower.pos.x+dx*radius,tower.pos.y+dy*radius,pos.z))
end
local urgent=newThreat or resetPending or u.mode~="towerEvade"
u.mode="towerEvade"
local text=usingCover and"Push: tower targets spirit; behind allied creep"or"Push: tower targets spirit; leave attack range"
u.status=text
if F.dist(pos,goal)<=45 then F.holdFire(u,now,text)else F.move(u,goal,now,urgent)end
if now-(u.lastTowerEvadeLog or-10)>1 then
u.lastTowerEvadeLog=now
F.log("PUSH_TOWER_AGGRO",string.format("unit=%s tower=%s cover=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,tower.ent)),tostring(usingCover)))
end
end
function F.pushCreepCover(u,w,now)
local risk=F.laneRisk(u,w,now)
u.laneRisk=risk.reason
if risk.heroRisk and F.alive(w.hero)then
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
return false
end
if not risk.threat then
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
local oldCover=u.coverCreep
u.coverThreatSource=risk.source
local goal=F.findAllyCover(u,w,now,risk.pos,false)
local usingCover=goal~=nil
if not goal then
local path=S.paths[u.lane];local pos=Entity.GetAbsOrigin(u.ent)
if path then goal=F.at(path,F.project(path,pos)-u.dir*450)end
if risk.pos and(not goal or F.dist(goal,risk.pos)<F.dist(pos,risk.pos)+80)then
local length=math.max(1,F.dist(pos,risk.pos))
goal=F.ground(Vector(pos.x+(pos.x-risk.pos.x)/length*400,pos.y+(pos.y-risk.pos.y)/length*400,pos.z))
end
goal=goal or F.copy(pos)
end
local pos=Entity.GetAbsOrigin(u.ent)
if F.pushCoverTowerBlocked(u,w,pos,goal)then
F.holdFire(u,now,"Push: cover moves closer to attacking tower; waiting");return true
end
local urgent=not u.pushCoverActive or oldCover~=u.coverCreep
u.pushCoverActive=true;u.pushCoverWaitUntil=nil
local label=usingCover and"Push: behind allied creep; waiting for aggro switch"or"Push: drop creep aggro (no allied cover)"
u.status=label;u.mode="pushCover"
if F.dist(pos,goal)<=45 then F.holdFire(u,now,label)
else F.move(u,goal,now,urgent)end
if now-(u.lastPushCoverLog or-10)>1 then
u.lastPushCoverLog=now
F.log("PUSH_COVER_RETREAT",tostring(F.call(Entity.GetIndex,u.ent)).." "..label)
end
return true
end
function F.recordSiegeLock(record,target,now,evidence)
if not record or record.role~="push"or not F.canAutomate(record,now)or not target then return false end
if record.siegeObjective~=target or not F.alive(target)or not F.visible(target)then return false end
if F.call(NPC.IsTower,target)~=true and F.call(NPC.IsBarracks,target)~=true and not F.isCoreTower(target)then return false end
if Entity.GetTeamNum(target)==Entity.GetTeamNum(record.ent)or Entity.GetTeamNum(target)==4 then return false end
if not record.siegeLock or record.siegeLock.ent~=target then
record.siegeLock={ent=target,confirmedAt=now,evidence=evidence}
F.log("SIEGE_LOCK",string.format("unit=%s structure=%s evidence=%s",tostring(F.call(Entity.GetIndex,record.ent)),tostring(F.call(Entity.GetIndex,target)),evidence))
end
return true
end
function F.lockedSiegeTarget(record,w)
local lock=record.siegeLock;if not lock then return end
local pos=F.call(Entity.GetAbsOrigin,lock.ent)
local reach=F.attackReach(record.ent,lock.ent)
if record.siegeObjective~=lock.ent or not pos or not F.buildingAttackable(lock.ent,w)
or F.dist(Entity.GetAbsOrigin(record.ent),pos)>math.max(1000,(reach or 0)+150)then
record.siegeLock=nil
F.log("SIEGE_UNLOCK","unit="..tostring(F.call(Entity.GetIndex,record.ent)).." target invalid, changed or too far")
return
end
return{ent=lock.ent,pos=pos}
end
function F.think(u,w,now)
if not F.canAutomate(u,now)then return end
u.retired=nil;u.safeGoal=nil
local pos=Entity.GetAbsOrigin(u.ent);local path=S.paths[u.lane]
local pressure=u.heroPressure
local locked=F.lockedSiegeTarget(u,w)
if locked and F.pushSiege(u,w,now,locked)then
if u.mode=="siege"then u.status="Push: confirmed tower / barracks lock; finish siege"end
return
end
if pressure and now<pressure.untilAt then
F.clearSiege(u);F.clearLaneCover(u)
u.pushCoverActive=nil;u.pushCoverWaitUntil=nil;u.siegeResetPending=nil;u.towerResetPending=nil
u.threat=pressure.pos
F.retreat(u,now,"Retreat: confirmed enemy hero attack")
return
end
u.heroPressure=nil;u.threat=nil;u.fleeUntil=nil
local building=F.pushTowerTarget(u,w)
local clearTarget=building and not F.pushNearbyWave(u,w)and F.pushEnemyWave(u,w)or nil
if clearTarget then
local changed=u.mode~="clearWave"or not u.order or u.order.target~=clearTarget.ent
F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
u.towerEvade=nil;u.towerResetPending=nil;u.siegeResetPending=nil
u.mode="clearWave";u.status="Push: tank and clear enemy wave before building"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,clearTarget.pos,clearTarget.ent,now,changed)
return
end
if building and F.pushSiege(u,w,now,building)then return end
local hadReset=u.siegeResetPending
F.clearSiege(u)
if hadReset then F.holdFire(u,now,"Push: end allied reset; no eligible building")end
local aggressor=F.pushTowerAggressor(u,w,now)
if aggressor then F.pushEvadeTower(u,w,now,aggressor);return end
if u.towerEvade then
if u.towerResetPending then F.holdFire(u,now,"Push: end allied-creep aggro reset")end
u.towerResetPending=nil;u.towerResetCount=nil;u.towerResetAt=nil
u.towerEvade=nil;F.clearLaneCover(u);u.coverRejected=nil
F.log("PUSH_TOWER_CLEAR",tostring(F.call(Entity.GetIndex,u.ent)).." tower no longer observed targeting spirit")
end
if F.pushCreepCover(u,w,now)then return end
local wave,wd
for _,a in ipairs(w.allies)do
local d=F.dist(pos,a.pos)
if d<=C.waveNear and F.sameLane(a.pos,u.lane)and(not wd or d<wd)then wave,wd=a,d end
end
local target,td
for _,e in ipairs(w.enemies)do
local d=F.dist(pos,e.pos)
if d<1100 and F.sameLane(e.pos,u.lane)and not F.unsafe(e.pos,w)and not F.crossTower(pos,e.pos,w)and(not td or d<td)then target,td=e,d end
end
local progress=F.project(path,pos)
local goal
if wave then
local front=F.project(path,wave.pos)
for _,a in ipairs(w.allies)do
if F.dist(a.pos,wave.pos)<650 and F.sameLane(a.pos,u.lane)then
local s=F.project(path,a.pos)
if(s-front)*u.dir>0 then front=s end
end
end
goal=F.at(path,front-u.dir*200)
u.status="Pushing with allied wave"
if target and(F.project(path,target.pos)-front)*u.dir>650 then target=nil end
else goal=F.at(path,progress+u.dir*600);u.status="Solo lane clear"end
if target then
u.mode="attack"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,target.pos,target.ent,now,false);return
end
if wave then
if F.dist(pos,goal)>180 then u.mode="move";F.move(u,goal,now,false)
elseif u.mode~="hold"then u.mode="hold";F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,pos,nil,now,false)end
else
u.mode="push"
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,goal,nil,now,false)
end
end
function F.coverDamage(source,target)
local raw=F.call(NPC.GetTrueDamage,source)
if type(raw)~="number"or raw<=0 then return nil end
local armor=F.call(NPC.GetPhysicalArmorValue,target,false)
local mult=F.call(NPC.GetArmorDamageMultiplier,target)
if type(armor)=="number"then mult=1-0.06*armor/(1+0.06*math.abs(armor))end
if type(mult)~="number"or mult<=0 then return nil end
return raw*mult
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
local dynamic=F.call(Entity.GetField,e,"m_iAttackRange")
if type(dynamic)=="number"and dynamic>0 then return dynamic+bonus,"LIVE_ATTACK_RANGE_FIELD",base,bonus end
end
local total=base+bonus
if total>0 then return total,"API_BASE_PLUS_BONUS",base,bonus end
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
local known={305,360,415,470,525,580,635,690,745}
value=known[math.floor(level)]
if value then return value,"FORGE_QUAS_TABLE_"..tostring(level),base,bonus end
end
end
return nil,"NO_VALID_RANGE",base,bonus
end
function F.attackReach(source,target)
local range=F.effectiveRange(source)
if not range then return end
local a=F.call(NPC.GetHullRadius,source)
local b=F.call(NPC.GetHullRadius,target)
a=type(a)=="number"and math.max(0,a)or 0
b=type(b)=="number"and math.max(0,b)or 0
return range+a+b+2
end
function F.observeLaneHealth(w,now)
local function sample(e)
local hp=F.call(Entity.GetHealth,e)
if type(hp)~="number"then return end
local old=S.healthHistory[e]
if old and now>old.at then
local loss=old.hp-hp
if loss>0 then old.rate=loss/math.max(0.03,now-old.at);old.hurt=now end
if now-(old.hurt or-10)>1 then old.rate=0 end
old.hp=hp;old.at=now
else S.healthHistory[e]={hp=hp,at=now,rate=0}end
end
if F.alive(w.hero)then sample(w.hero)end
for e in pairs(S.units)do sample(e)end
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
local source=data.unit
if F.call(NPC.IsLaneCreep,source)~=true or not F.visible(source)then return end
local w=S.world;if not w then return end
local pos=Entity.GetAbsOrigin(source)
if not F.nearManagedSpirit(pos,1500)then return end
local target=F.call(NPC.FindFacingNPC,source,source,Enum.TeamType and Enum.TeamType.TEAM_ENEMY,20,1100)
if not target or not F.alive(target)or not F.visible(target)or Entity.GetTeamNum(target)==Entity.GetTeamNum(source)then return end
local now=F.now();local point=math.max(0.03,tonumber(data.castpoint)or F.attackPoint(source)or 0.3)
local old=S.creepIntent[source]
if old and now-(old.animationAt or-10)<point*0.7 then return end
S.creepIntent[source]={target=target,untilAt=now+1.8,animationAt=now,evidence="facing_estimate"}
end
function F.heroHasNearbyLaneCreep(w)
if not F.alive(w.hero)then return false end
local hp=Entity.GetAbsOrigin(w.hero)
for _,ally in ipairs(w.allies)do
if F.alive(ally.ent)and Entity.GetTeamNum(ally.ent)==Entity.GetTeamNum(w.hero)
and F.call(NPC.IsLaneCreep,ally.ent)==true
and F.dist(Entity.GetAbsOrigin(ally.ent),hp)<=1000 then return true end
end
return false
end
function F.laneRisk(u,w,now)
local pos=Entity.GetAbsOrigin(u.ent);local heroPos=Entity.GetAbsOrigin(w.hero)
local result={reason="clear"};local nearest=math.huge
local heroHasCreeps=F.heroHasNearbyLaneCreep(w)
local hurt=S.healthHistory[u.ent]
for _,v in ipairs(w.enemies)do
if F.alive(v.ent)and F.visible(v.ent)and F.dist(v.pos,pos)<1100 then
local intent=S.creepIntent[v.ent]
local current=intent and intent.untilAt>=now and intent.target
local threat=current==u.ent
local heroTarget=current==w.hero
if hurt and now-(hurt.hurt or-10)<0.8 and F.dist(v.pos,pos)<800 then threat=true end
local alternative=false
local spiritD=F.dist(v.pos,pos);local heroD=F.dist(v.pos,heroPos)
for _,ally in ipairs(w.allies)do
if ally.ent~=current and F.alive(ally.ent)and F.dist(v.pos,ally.pos)<math.min(spiritD,heroD)+100 then
local ahp=F.call(Entity.GetHealth,ally.ent)or 0
if ahp>(F.coverDamage(v.ent,ally.ent)or 0)*1.5 then alternative=true;break end
end
end
local heroRisk=not heroHasCreeps and(heroTarget or(threat and not alternative and heroD<800))
if threat or heroTarget then
if spiritD<nearest or heroRisk then
result.pos=v.pos;result.source=v.ent;nearest=spiritD
end
result.threat=result.threat or threat
result.heroRisk=result.heroRisk or heroRisk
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
function F.allyCoverPoint(u,ally,w,threat,critical)
local e=ally.ent
if not F.regularAlliedCreep(e,w)then return end
if u.towerEvade then
local towerPos=Entity.GetAbsOrigin(u.towerEvade)
if F.dist(Entity.GetAbsOrigin(e),towerPos)>F.towerAttackRadius({ent=u.towerEvade})then return end
end
local pos=Entity.GetAbsOrigin(u.ent);local ap=Entity.GetAbsOrigin(e)
if F.dist(pos,ap)>850 or F.dist(ap,threat)>1000 then return end
local health=F.call(Entity.GetHealth,e);local maximum=F.call(Entity.GetMaxHealth,e)
local hit=F.coverDamage(u.coverThreatSource or u.ent,e)
if type(health)~="number"or health<=0 then return end
if type(maximum)=="number"and maximum>0 and health/maximum<0.25 then return end
if hit and health<=hit*1.25 then return end
local length=F.dist(ap,threat);if length<60 then return end
local dx,dy=(ap.x-threat.x)/length,(ap.y-threat.y)/length
local goal=F.ground(Vector(ap.x+dx*170,ap.y+dy*170,ap.z))
local px,py=pos.x-ap.x,pos.y-ap.y
if px*dx+py*dy>=90 and math.abs(px*dy-py*dx)<200 then goal=F.copy(pos)end
if F.dist(goal,threat)+20<F.dist(pos,threat)then return end
if u.role=="push"and u.lane and not F.sameLane(ap,u.lane)then return end
if u.role=="push"then
if F.pushCoverTowerBlocked(u,w,pos,goal)then return end
elseif F.unsafe(goal,w)or F.crossTower(pos,goal,w,true)then return end
if u.role~="push"then
for _,v in ipairs(w.heroes)do
if F.dist(goal,v.pos)<(critical and C.heroDanger or 450)then return end
end
end
return goal
end
function F.findAllyCover(u,w,now,threat,critical)
if not threat then return end
u.coverRejected=u.coverRejected or{}
for e,untilAt in pairs(u.coverRejected)do if untilAt<=now or not F.alive(e)then u.coverRejected[e]=nil end end
if u.coverCreep and u.coverArrivedAt and now-u.coverArrivedAt>=0.8 then
u.coverRejected[u.coverCreep]=now+2
F.log("PUSH_COVER_RETRY",tostring(F.call(Entity.GetIndex,u.ent)).." still targeted behind previous cover")
F.clearLaneCover(u)
end
local best,bestGoal,bestScore
for _,a in ipairs(w.allies)do
if(u.coverRejected[a.ent]or 0)<=now then
local goal=F.allyCoverPoint(u,a,w,threat,critical)
if goal then
local score=F.dist(Entity.GetAbsOrigin(u.ent),goal)+F.dist(a.pos,threat)*0.15
if a.ent==u.coverCreep then score=score-100 end
if not bestScore or score<bestScore then best,bestGoal,bestScore=a.ent,goal,score end
end
end
end
if best then
if best~=u.coverCreep then
u.coverCreep=best;u.coverSince=now;u.coverArrivedAt=nil;u.walkGoal=nil;u.walkStarted=nil
F.log("PUSH_COVER",string.format("unit=%s behind allied creep=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,best))))
end
u.coverGoal=F.copy(bestGoal)
if F.dist(Entity.GetAbsOrigin(u.ent),bestGoal)<=45 then u.coverArrivedAt=u.coverArrivedAt or now end
return bestGoal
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
local front=F.call(Entity.GetForwardPosition,hero,100)
if not front then
local rotation=F.call(Entity.GetRotation,hero)
local vector=rotation and F.call(rotation.GetForward,rotation)
if vector then front=Vector(pos.x+vector.x*100,pos.y+vector.y*100,pos.z)end
end
local distance=front and F.dist(front,pos)or 0
if distance>0.01 then dx,dy=(front.x-pos.x)/distance,(front.y-pos.y)/distance end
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
local fog,known=0,0
if not FogOfWar or type(FogOfWar.IsPointVisible)~="function"then return 0,0 end
for i=0,8 do
local point=goal
if i>0 then
local a=(i-1)*math.pi/4
point=F.ground(Vector(goal.x+math.cos(a)*500,goal.y+math.sin(a)*500,goal.z))
end
local visible=F.call(FogOfWar.IsPointVisible,point)
if type(visible)=="boolean"then
known=known+1;if not visible then fog=fog+(i==0 and 3 or 1)end
end
end
return fog,known
end
function F.scoutJunction(goal,now)
if not GridNav or type(GridNav.IsTraversable)~="function"then return 0 end
S.scoutJunctions=S.scoutJunctions or{}
local key=tostring(math.floor(goal.x/192))..":"..tostring(math.floor(goal.y/192))
local cached=S.scoutJunctions[key]
if cached and now-cached.at<10 then return cached.branches end
local open={};local known=true
for i=1,16 do
local a=(i-1)*math.pi/8;local clear=true
for _,radius in ipairs({160,320,480})do
local point=F.ground(Vector(goal.x+math.cos(a)*radius,goal.y+math.sin(a)*radius,goal.z))
local traversable=F.call(GridNav.IsTraversable,point)
if type(traversable)~="boolean"then known=false;clear=false;break end
if not traversable then clear=false;break end
end
open[i]=clear
end
local branches=0
if known then
for i=1,16 do if open[i]and not open[(i+14)%16+1]then branches=branches+1 end end
end
S.scoutJunctions[key]={at=now,branches=branches}
return branches
end
function F.scoutLaneDistance(point,w)
local distance=math.huge
for _,path in ipairs(S.paths)do
local _,d=F.project(path,point);distance=math.min(distance,d)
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
function F.scoutRouteAcceptable(path,w)
if not path or# path==0 then return false end
local total,onLane,stretch,longest=0,0,0,0
for i=2,# path do
local a,b=path[i-1],path[i];local distance=F.dist(a,b)
local steps=math.max(1,math.ceil(distance/120))
for j=1,steps do
local t=(j-0.5)/steps;local point=Vector(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z or 0)
local length=distance/steps;total=total+length
if F.scoutLaneDistance(point,w)<C.scoutLaneMargin then
onLane=onLane+length;stretch=stretch+length;longest=math.max(longest,stretch)
else stretch=0 end
end
end
return longest<=1100 and(total<=1100 or onLane/math.max(1,total)<=0.60)
end
function F.scoutRouteCandidate(u,goal,w)
return F.scoutRouteAcceptable({Entity.GetAbsOrigin(u.ent),goal},w)
end
function F.scoutElevation(goal)
local z=F.siegeGroundHeight(goal);local lower=0;local low=z;local highPoint
for _,radius in ipairs({320,640})do
for i=0,7 do
local a=i*math.pi/4
local point=F.ground(Vector(goal.x+math.cos(a)*radius,goal.y+math.sin(a)*radius,z))
local height=F.siegeGroundHeight(point)
if z-height>=64 then lower=lower+1;low=math.min(low,height)end
if height-z>=64 and(not highPoint or height>highPoint.z)then highPoint=Vector(point.x,point.y,height)end
end
end
local elevated=lower>=3 and z-low>=64
return elevated,z,math.max(0,z-low),highPoint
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
local sector=360/math.max(1,count)
local offsets={0,-0.32,0.32,-0.16,0.16}
local angle=count==1 and(90+step*60)or(90+(index-1)*sector+offsets[step%5+1]*sector)
local radii={2100,2450,1700,2250,1900};local radius=radii[step%5+1]
S.scoutVisits=S.scoutVisits or{}
for key,row in pairs(S.scoutJunctions or{})do if now-row.at>30 then S.scoutJunctions[key]=nil end end
for key,at in pairs(S.scoutVisits)do if now-at>120 then S.scoutVisits[key]=nil end end
u.scoutRejected=u.scoutRejected or{}
for key,untilAt in pairs(u.scoutRejected)do if untilAt<=now then u.scoutRejected[key]=nil end end
local candidates={};local seen={}
local function consider(goal)
local hpDistance=F.dist(hp,goal)
local fineKey=tostring(math.floor(goal.x/100))..":"..tostring(math.floor(goal.y/100))
if seen[fineKey]or hpDistance>C.scoutRadius-30 or hpDistance<650 then return end
seen[fineKey]=true
local key=F.scoutCell(goal)
if u.scoutRejected[key]or not F.scoutOffLane(goal,w)or not F.scoutGoalSafe(u,goal,w)then return end
local visited=S.scoutVisits[key]
local fog,known=F.scoutFogScore(goal)
local branches=F.scoutJunction(goal,now)
local junction=branches>=3 and branches<=6
local elevated,height,drop=F.scoutElevation(goal)
local highBonus=elevated and(700+math.min(256,drop))or 0
local score=fog*1000+highBonus+(junction and 450 or 0)+hpDistance*0.15-F.dist(pos,goal)*0.025
-(visited and math.max(0,90-(now-visited))*10 or 0)
for _,other in pairs(S.units)do
if other~=u and other.role=="scout"and other.scoutGoal and F.dist(goal,other.scoutGoal)<650 then score=score-600 end
end
candidates[# candidates+1]={goal=goal,score=score,fog=fog,known=known,branches=branches,junction=junction,
elevated=elevated,height=height,drop=drop,laneDistance=F.scoutLaneDistance(goal,w)}
end
for _,scale in ipairs({1,0.80,0.60})do
for _,offset in ipairs(count==1 and{0,-45,45,-90,90,180}or{0,-18,18})do
local r=math.min(C.scoutRadius-50,radius*scale)
local a=(angle+offset)*math.pi/180
local fx,fy=dx*math.cos(a)-dy*math.sin(a),dy*math.cos(a)+dx*math.sin(a)
local goal=F.ground(Vector(hp.x+fx*r,hp.y+fy*r,hp.z))
consider(goal)
local _,_,_,higher=F.scoutElevation(goal)
if higher then consider(higher)end
end
end
table.sort(candidates,function(a,b)return a.score>b.score end)
for _,row in ipairs(candidates)do
if F.scoutRouteCandidate(u,row.goal,w)then return row.goal,row end
end
end
function F.scoutThink(u,w,now,attackAnimation)
local pos=Entity.GetAbsOrigin(u.ent);local goal=u.scoutGoal
if attackAnimation and(not goal or not F.alive(w.hero)or F.dist(pos,goal)<=120)then
if now-(u.scoutCancelAt or-10)>=0.15 then
u.scoutCancelAt=now
F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,pos,nil,now,true)
end
u.status="Scout: hold vision, no attacks";return
end
if not goal or not F.alive(w.hero)then
u.mode="scoutWait";F.holdFire(u,now,"Scout: wait for hero, no attacks");return
end
local attacking=attackAnimation or F.call(NPC.IsAttacking,u.ent)==true
if u.scoutNoGoal then
u.mode="scoutWait";F.holdFire(u,now,"Scout: waiting for reachable off-lane route");return
end
local nearGoal=F.dist(pos,goal)<=120
local offLane=nearGoal and F.scoutOffLane(pos,w)
local info=u.scoutGoalInfo
local onHigh=not info or not info.elevated or F.siegeGroundHeight(pos)>=(info.height or 0)-32
if nearGoal and not offLane then u.scoutReplan=true end
if nearGoal and offLane and onHigh then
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
local changed=u.mode~="scoutPatrol"
local cancel=attacking and now-(u.scoutCancelAt or-10)>=0.15
if cancel then u.scoutCancelAt=now end
u.mode="scoutPatrol";u.status="Scout: off-lane fog / high ground, no attacks"
local old=u.order
if changed or cancel or not old or old.kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or F.dist(old.goal,goal)>110 then
F.move(u,goal,now,changed or cancel)
end
end
function F.recordHeroPressure(source,target,now,evidence)
local record=target and S.units[target]
if not record or record.role~="push"or not source then return end
if F.call(NPC.IsHero,source)~=true and F.call(Entity.IsHero,source)~=true then return end
local team=F.call(Entity.GetTeamNum,source)
if not team or team==4 or team==Entity.GetTeamNum(target)then return end
local pos=F.visible(source)and F.call(Entity.GetAbsOrigin,source)or nil
record.heroPressure={source=source,pos=pos and F.copy(pos),untilAt=now+C.heroAttackRetreat,evidence=evidence}
if now>=(record.heroPressureLogAt or-100)then
record.heroPressureLogAt=now+0.5
F.log("HERO_ATTACK_CONFIRMED",string.format("unit=%s source=%s evidence=%s",tostring(F.call(Entity.GetIndex,target)),tostring(F.call(Entity.GetIndex,source)),evidence))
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
local own=S.units[data.source]
if own and own.role=="push"then
F.recordSiegeLock(own,data.target,now,"directed structure attack projectile")
local point=F.attackPoint(own.ent)or 0.3
own.pushNextAttackAt=now+math.max(0.05,(F.call(NPC.GetSecondsPerAttack,own.ent,false)or 1.35)-point)
own.pushWindupUntil=nil
end
end
function script.OnProjectile(data)pcall(F.projectile,data)end
function script.OnProjectileLoc(data)pcall(F.projectile,data)end
function script.OnEntityHurt(data)
if not ui.enable:Get()or S.released or not data or not data.source or not data.target then return end
F.recordTowerAggro(data.source,data.target,F.now())
if(tonumber(data.damage)or 0)>0 then F.recordHeroPressure(data.source,data.target,F.now(),"sourced hero damage")end
local own=S.units[data.source]
if own and own.role=="push"and F.isSiegeBuilding(data.target)and(data.damage or 0)>0 then
own.siegeHitTarget=data.target;own.siegeHitAt=F.now()
F.recordSiegeLock(own,data.target,F.now(),"confirmed structure damage")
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
local ga=Enum.GameActivity;local activity=data.activity
return ga and activity and((ga.ACT_DOTA_ATTACK and activity==ga.ACT_DOTA_ATTACK)
or(ga.ACT_DOTA_ATTACK2 and activity==ga.ACT_DOTA_ATTACK2))or false
end
function script.OnUnitAnimation(data)
if not ui.enable:Get()or S.released or not data or not data.unit or not F.isAttackAnimation(data)then return end
F.creepAnimation(data)
local own=S.units[data.unit];local now=F.now()
if not own or not F.canAutomate(own,now)or Input.IsInputCaptured()then return end
if own.role=="push"and own.order and own.order.kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET then
local target=own.order.target
local reach=target and F.attackReach(own.ent,target)
local targetPos=target and F.call(Entity.GetAbsOrigin,target)
if targetPos and reach and F.dist(Entity.GetAbsOrigin(own.ent),targetPos)<=reach+10
and F.siegeLevel(Entity.GetAbsOrigin(own.ent),{pos=targetPos})then
F.recordSiegeLock(own,target,now,"structure order plus in-range attack animation")
end
end
if own.role=="scout"then
if S.world then F.scoutThink(own,S.world,now,true)end
elseif own.role=="push"and now>=(own.pushNextAttackAt or 0)-0.08 then
local point=math.max(0.03,tonumber(data.castpoint)or F.attackPoint(own.ent)or 0.3)
own.pushWindupUntil=now+point
own.pushNextAttackAt=now+math.max(point,F.call(NPC.GetSecondsPerAttack,own.ent,false)or 1.35)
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
local pos=Entity.GetAbsOrigin(e);local offset=F.call(NPC.GetHealthBarOffset,e)or 150
local screen,visible=Render.WorldToScreen(Vector(pos.x,pos.y,pos.z+offset+35))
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
function F.owned(e,h,pid)
if not e or e==h or not h or not F.alive(e)or F.call(Entity.IsNPC,e)~=true then return false end
if F.call(Entity.IsDormant,e)==true or Entity.GetTeamNum(e)~=Entity.GetTeamNum(h)then return false end
local name=F.name(e):lower()
if F.call(NPC.IsCourier,e)==true or F.call(NPC.IsWard,e)==true or F.call(NPC.IsStructure,e)==true
or F.call(NPC.IsWaitingToSpawn,e)==true then return false end
if F.call(NPC.IsMeepoClone,e)==true or F.call(NPC.HasModifier,e,"modifier_arc_warden_tempest_double")==true then return false end
for _,part in ipairs({"courier","observer_ward","sentry_ward","serpent_ward","healing_ward","plague_ward","death_ward","nether_ward","tombstone","techies_land_mine","techies_stasis_trap","techies_remote_mine"})do
if name:find(part,1,true)then return false end
end
local illusion=F.call(NPC.IsIllusion,e)==true
if(F.call(NPC.IsHero,e)==true or F.call(Entity.IsHero,e)==true)and not illusion then return false end
local controllable=F.call(Entity.IsControllableByPlayer,e,pid)
if controllable==nil then controllable=F.call(NPC.IsControllableByPlayer,e,pid)end
if controllable~=true then return false end
local player=Players.GetLocal();local owner=e;local seen={}
for _=1,8 do
if not owner or seen[owner]then break end;seen[owner]=true
owner=F.call(NPC.GetOwnerNPC,owner)or F.call(Entity.GetOwner,owner)
if owner==h or(player and owner==player)then return true end
end
local root=F.call(Entity.RecursiveGetOwner,e)
return root==h or(player~=nil and root==player)
end
function F.newRecord(e,role,now)
if role~="push"and role~="scout"then return end
local h=Heroes.GetLocal();local team=Entity.GetTeamNum(h)
if# S.paths==0 then F.paths()end
local u={ent=e,role=role,lane=F.nearestLane(Entity.GetAbsOrigin(e)),dir=team==2 and 1 or-1,
status=role=="push"and"Pushing lane"or"Scouting"}
if F.name(e)=="npc_dota_invoker_forged_spirit"then
local q=F.call(NPC.GetAbility,h,"invoker_quas");u.summonQuas=q and F.call(Ability.GetLevel,q)
end
if role=="scout"then u.scoutReplan=true;u.scoutStep=0 end
S.units[e]=u;return u
end
function F.resolveEntity(v)
if type(v)=="number"then return F.call(Entity.Get,v)end
return v
end
function F.selected()
local p=Players.GetLocal();local selected=p and F.call(Player.GetSelectedUnits,p)
return type(selected)=="table"and selected or{}
end
function F.deselectAssigned(player,snapshot,assigned)
local retained={};local seen={}
for _,v in ipairs(snapshot)do
local e=F.resolveEntity(v)
if not assigned[e]and not seen[e]then
if not e or F.call(Entity.IsNPC,e)~=true then
F.log("SELECTION_WARNING","Cannot resolve retained selection; selection unchanged")
return false
end
seen[e]=true;retained[# retained+1]=e
end
end
if type(Player.ClearSelectedUnits)~="function"or(# retained>0 and type(Player.AddSelectedUnit)~="function")then
F.log("SELECTION_WARNING","Required selection API unavailable; task assigned but selection unchanged")
return false
end
local ok,result=pcall(Player.ClearSelectedUnits,player)
if not ok or result==false then F.log("SELECTION_WARNING","Clear selection failed: "..tostring(result));return false end
local complete=true
for _,e in ipairs(retained)do
local added,value=pcall(Player.AddSelectedUnit,player,e)
if not added or value==false then complete=false;F.log("SELECTION_WARNING","Restore selection failed: "..tostring(value))end
end
return complete
end
function F.assignSelected(role,now)
if role~="push"and role~="scout"then return end
if F.call(Input.IsInputCaptured)==true then return end
local h=F.hero();local p=Players.GetLocal();local pid=p and F.call(Player.GetPlayerID,p)
if not h or not p then return end
local count=0;local seen={};local snapshot={}
for _,v in ipairs(F.selected())do snapshot[# snapshot+1]=v end
for _,v in ipairs(snapshot)do
local e=F.resolveEntity(v)
if not seen[e]and F.owned(e,h,pid)then
seen[e]=true;F.newRecord(e,role,now);count=count+1
F.log("ASSIGN",tostring(F.call(Entity.GetIndex,e)).." "..role)
end
end
if count>0 then F.deselectAssigned(p,snapshot,seen)end
S.message=count>0 and string.format("%d selected units: %s",count,role:upper())or"No eligible owned units selected"
end
function F.release(e,reason)
local record=S.units[e];if not record then return false end
S.units[e]=nil
if next(S.units)==nil then F.reset()end
S.message="Unit control released"
F.log("RELEASE",string.format("unit=%s role=%s reason=%s",tostring(F.call(Entity.GetIndex,e)),tostring(record.role),tostring(reason or"collect")))
return true
end
local ALACRITY_ENEMY_RADIUS=1200
function F.enemyHeroNearby(hero,radius)
local heroPos=F.call(Entity.GetAbsOrigin,hero)
if not heroPos then return false end
local heroes=F.call(Heroes.GetAll)or{}
for _,e in pairs(heroes)do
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
local acts={U.DOTA_UNIT_ORDER_MOVE_TO_POSITION,U.DOTA_UNIT_ORDER_MOVE_TO_TARGET,U.DOTA_UNIT_ORDER_ATTACK_MOVE,
U.DOTA_UNIT_ORDER_ATTACK_TARGET,U.DOTA_UNIT_ORDER_STOP,U.DOTA_UNIT_ORDER_HOLD_POSITION,
U.DOTA_UNIT_ORDER_CAST_POSITION,U.DOTA_UNIT_ORDER_CAST_TARGET,U.DOTA_UNIT_ORDER_CAST_TARGET_TREE,
U.DOTA_UNIT_ORDER_CAST_NO_TARGET,U.DOTA_UNIT_ORDER_CAST_TOGGLE,U.DOTA_UNIT_ORDER_CAST_TOGGLE_AUTO}
local actionable=false;for _,k in pairs(acts)do if k~=nil and data.order==k then actionable=true;break end end
if not actionable then return end
local I=Enum.PlayerOrderIssuer
if I.DOTA_ORDER_ISSUER_HERO_ONLY~=nil and data.orderIssuer==I.DOTA_ORDER_ISSUER_HERO_ONLY then return end
local h=F.hero();local pid=player and F.call(Player.GetPlayerID,player);local seen={}
local list={};local npc=F.resolveEntity(data.npc)
if npc and F.call(Entity.IsNPC,npc)==true then list[1]=npc
elseif type(data.npc)=="table"then list=data.npc
elseif data.npc==nil and data.orderIssuer~=I.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY then list=F.selected()end
for _,v in pairs(list)do
local e=F.resolveEntity(v)
if not seen[e]and S.units[e]and F.owned(e,h,pid)then
seen[e]=true
F.release(e,"manual takeover")
end
end
end
local ALACRITY_ORB_INTERVAL=0.12
local ALACRITY_RESPONSE_WAIT=0.8
local ALACRITY_TIMEOUT=5
local function alacrityTargetable(unit,selfCast)
local state=Enum and Enum.ModifierState
if not state then return true end
if F.call(NPC.HasState,unit,state.MODIFIER_STATE_INVULNERABLE)==true then return false end
if F.call(NPC.HasState,unit,state.MODIFIER_STATE_OUT_OF_GAME)==true then return false end
if F.call(NPC.HasState,unit,state.MODIFIER_STATE_UNTARGETABLE)==true then return false end
local key=selfCast and state.MODIFIER_STATE_UNTARGETABLE_SELF or state.MODIFIER_STATE_UNTARGETABLE_ALLIED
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
local best,bestDist
for e,u in pairs(S.units)do
if u.role=="push"and F.alive(e)and F.call(NPC.HasModifier,e,"modifier_invoker_alacrity")~=true then
local pos=F.call(Entity.GetAbsOrigin,e)
local d=pos and F.dist(heroPos,pos)
if d and d<=range and alacrityTargetable(e,false)then
if not bestDist or d<bestDist then best,bestDist=e,d end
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
local wex,exort,wexStacks=0,0,0
local mods=F.call(NPC.GetModifiers,hero)or{}
for _,modifier in pairs(mods)do
local name=F.call(Modifier.GetName,modifier)
if name=="modifier_invoker_wex_instance"then wex=wex+1;wexStacks=F.call(Modifier.GetStackCount,modifier)or wexStacks
elseif name=="modifier_invoker_exort_instance"then exort=exort+1
elseif name=="modifier_invoker_quas_instance"then return false end
end
if wex+exort>0 then return exort==1 and(wex==2 or(wex==1 and wexStacks==2))end
return nil
end
function F.getAlacrityRecipe(hero)
local wex=F.call(NPC.GetAbility,hero,"invoker_wex")
local exort=F.call(NPC.GetAbility,hero,"invoker_exort")
if wex and exort and(F.call(Ability.GetLevel,wex)or 0)>0 and(F.call(Ability.GetLevel,exort)or 0)>0 then
return{wex,wex,exort}
end
return nil
end
function F.clearAlacrity()
S.alacrity=nil
end
function F.invokeAlacrity(hero,invoke,now)
local request=S.alacrity
local player=Players.GetLocal()
if not request or request.hero~=hero or not player then return false,"request or player unavailable"end
if not request.invokePlan then
if not F.canCastAlacrity(hero,invoke)then return false,"Invoke unavailable"end
local recipe=F.getAlacrityRecipe(hero)
if not recipe then return false,"Wex or Exort unavailable"end
for _,orb in ipairs(recipe)do if not F.canCastAlacrity(hero,orb)then return false,"orb unavailable"end end
request.invokePlan={recipe[1],recipe[2],recipe[3],invoke}
request.invokeIndex=1;request.orbNextAt=now
end
if now<request.orbNextAt then return true end
if request.orbLastAt and now-request.orbLastAt>1 then return false,"orb sequence interrupted"end
local ab=request.invokePlan[request.invokeIndex]
if not ab or not F.canCastAlacrity(hero,ab)then return false,"orb or Invoke no longer castable"end
local origin=F.call(Entity.GetAbsOrigin,hero)
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
if not origin or not order or not issuer or not Player or type(Player.PrepareUnitOrders)~="function"then return false,"order API unavailable"end
local ok,result=pcall(Player.PrepareUnitOrders,player,order,nil,origin,ab,issuer,hero,false,false,false,false,C.tag,false)
if not ok or result==false then return false,"orb or Invoke order failed"end
request.orbLastAt=now;request.orbNextAt=now+ALACRITY_ORB_INTERVAL
request.invokeIndex=request.invokeIndex+1
if request.invokeIndex># request.invokePlan then
request.invokePlan=nil;request.orbLastAt=nil;request.awaitInvokeUntil=now+2
F.log("ALACRITY","Invoke order sent; waiting for Alacrity")
end
return true
end
function F.castAlacrityOn(hero,ability,target,now)
local player=Players.GetLocal()
local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET
local issuer=Enum and Enum.PlayerOrderIssuer and Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY
local origin=F.call(Entity.GetAbsOrigin,hero)
if not player or not order or not issuer or not origin or not Player or type(Player.PrepareUnitOrders)~="function"then return false end
local ok,result=pcall(Player.PrepareUnitOrders,player,order,target,origin,ability,issuer,hero,false,false,false,false,C.tag,false)
if not ok or result==false then F.log("ALACRITY","cast order failed");return false end
F.log("ALACRITY","cast order target="..tostring(F.call(Entity.GetIndex,target)))
return true
end
function F.alacrityTick(hero,now)
if not ui.enable:Get()or not ui.alacrity:Get()or NX.heroBusy()then F.clearAlacrity();return end
if not hero or not F.alive(hero)then F.clearAlacrity();return end
if F.call(NPC.GetUnitName,hero)~="npc_dota_hero_invoker"then F.clearAlacrity();return end
if F.call(NPC.IsStunned,hero)==true or F.call(NPC.IsSilenced,hero)==true or F.call(NPC.IsChannellingAbility,hero)==true then F.clearAlacrity();return end
if F.enemyHeroNearby(hero,ALACRITY_ENEMY_RADIUS)then F.clearAlacrity();return end
local request=S.alacrity
if request and request.hero~=hero then F.clearAlacrity();request=nil end
if not request then
if now<(S.alacrityRetryAfter or 0)then return end
local target=F.findAlacrityTarget(hero,F.getPreparedAlacrity(hero))
if not target then return end
request={hero=hero,target=target,nextAt=now,deadline=now+ALACRITY_TIMEOUT}
S.alacrity=request
F.log("ALACRITY","start target="..tostring(F.call(Entity.GetIndex,target)))
end
if now>=request.deadline then F.log("ALACRITY","timeout");F.clearAlacrity();return end
local target=request.target
if not target or not F.alive(target)or F.call(NPC.HasModifier,target,"modifier_invoker_alacrity")==true then F.clearAlacrity();return end
local prepared=F.getPreparedAlacrity(hero)
if not prepared then
local named=F.call(NPC.GetAbility,hero,"invoker_alacrity")
if named and F.call(Ability.IsHidden,named)==false then prepared=named end
end
if prepared then
request.invokePlan=nil;request.orbLastAt=nil;request.awaitInvokeUntil=nil
if not F.canCastAlacrity(hero,prepared)then return end
local fresh=F.findAlacrityTarget(hero,prepared)
if fresh then
request.target=fresh;target=fresh
if now>=(request.nextAt or 0)then
F.castAlacrityOn(hero,prepared,target,now)
request.nextAt=now+ALACRITY_RESPONSE_WAIT
end
else request.nextAt=now+0.5 end
return
end
local hidden=F.call(NPC.GetAbility,hero,"invoker_alacrity")
local hiddenCd=hidden and F.call(Ability.GetCooldown,hidden)
if type(hiddenCd)=="number"and hiddenCd==hiddenCd and hiddenCd>0 then
request.invokePlan=nil;request.orbLastAt=nil;request.awaitInvokeUntil=nil;return
end
if request.awaitInvokeUntil then
if now<=request.awaitInvokeUntil then return end
F.log("ALACRITY","Invoke not confirmed; retry deferred")
S.alacrityRetryAfter=now+3;F.clearAlacrity();return
end
if not F.findAlacrityTarget(hero,nil)then F.clearAlacrity();return end
local invoke=F.call(NPC.GetAbility,hero,"invoker_invoke")
if not invoke or(F.call(Ability.GetLevel,invoke)or 0)<1 then return end
local cd=F.call(Ability.GetCooldown,invoke)
if type(cd)=="number"and cd>0 then request.invokePlan=nil;request.orbLastAt=nil;return end
if now<(request.nextAt or 0)then return end
local ok,why=F.invokeAlacrity(hero,invoke,now)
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
function F.ownedNearby(hero,pid,radius)
local out={}
local heroPos=F.call(Entity.GetAbsOrigin,hero)
if not heroPos then return out end
local list=F.call(NPCs.GetAll)or{}
local seen={}
for _,e in pairs(list)do
if e and not seen[e]and F.owned(e,hero,pid)then
seen[e]=true
local pos=F.call(Entity.GetAbsOrigin,e)
if pos and F.dist(heroPos,pos)<=radius then out[# out+1]=e end
end
end
return out
end
function F.collectAndClear(hero,player,pid,now)
if now-(S.lastCollectAt or-10)<0.3 then return false end
local radius=ui.collectRadius:Get()
if not F.hasManagedNear(hero,radius)then
S.message="Collect: no managed unit within radius"
return false
end
local list=F.ownedNearby(hero,pid,radius)
if hero and F.alive(hero)then list[# list+1]=hero end
if# list==0 then
S.message="Collect: no owned units within radius"
return false
end
S.lastCollectAt=now
F.clearAlacrity()
local selected=0
if type(Player.ClearSelectedUnits)=="function"then
local ok,result=pcall(Player.ClearSelectedUnits,player)
if ok and result~=false then
for _,e in ipairs(list)do
if type(Player.AddSelectedUnit)=="function"then
local added,value=pcall(Player.AddSelectedUnit,player,e)
if added and value~=false then selected=selected+1 end
end
end
else
F.log("COLLECT_WARNING","Clear selection failed: "..tostring(result))
end
else
F.log("COLLECT_WARNING","Selection API unavailable; state still cleared")
end
local cleared=0
for _ in pairs(S.units)do cleared=cleared+1 end
S.units={}
S.creepIntent={}
S.healthHistory={}
S.world=nil
S.nextScan=0
S.nextThink=0
S.scoutMotion=nil
S.scoutVisits={}
S.scoutJunctions={}
S.message=string.format("Collected %d nearby units; cleared %d Push/Scout states",selected,cleared)
F.log("COLLECT",string.format("selected=%d cleared=%d radius=%d",selected,cleared,radius))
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
local replan=u.scoutReplan or not u.scoutGoal or not u.scoutAnchor
or F.dist(hp,u.scoutAnchor)>450 or u.scoutCount~=count
or(u.scoutArrivedAt and now-u.scoutArrivedAt>=(u.scoutWatchSeconds or 3))
or now>=(u.scoutExpires or 0)
if not replan and now>=(u.scoutSafetyAt or 0)then
u.scoutSafetyAt=now+0.5
replan=not F.scoutGoalSafe(u,u.scoutGoal,w)or F.dist(u.scoutGoal,hp)>C.scoutRadius
or(not u.scoutNoGoal and not F.scoutOffLane(u.scoutGoal,w))
end
if replan then
local goal,info=F.pickScoutGoal(u,w,now,dx,dy,i,count)
u.scoutGoalInfo=info;u.scoutWatchSeconds=info and info.elevated and(info.junction and 7 or 5)or(info and info.junction and 6 or 3)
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
for e,record in pairs(S.units)do
F.log("RESET",string.format("unit=%s role=%s reason=%s",tostring(F.call(Entity.GetIndex,e)),tostring(record.role),reason))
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
local now=F.now();local pid=F.call(Player.GetPlayerID,player)
for e in pairs(S.units)do
if not F.owned(e,h,pid)then
local reason=string.format("eligibility lost alive=%s dormant=%s control=%s",tostring(F.call(Entity.IsAlive,e)),tostring(F.call(Entity.IsDormant,e)),tostring(F.call(Entity.IsControllableByPlayer,e,pid)))
F.release(e,reason)
end
end
if F.call(Input.IsInputCaptured)==true then return end
local collect=F.call(ui.collect.IsPressed,ui.collect)==true
if collect and F.collectAndClear(h,player,pid,now)then return end
local push=F.call(ui.push.IsPressed,ui.push)==true
local scout=F.call(ui.scout.IsPressed,ui.scout)==true
if push~=scout then F.assignSelected(push and"push"or"scout",now)end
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
local cursorCaster={}
local group=Menu.Create("Items","Item List","Cursor Cast"):Create("Main")
local ui={}
ui.enabled=group:Switch("Enable",true)
ui.force=group:Switch("Force Staff and Upgrades",true)
ui.force:ToolTip("Face the cursor before self-casting Force Staff, Hurricane Pike or Caduceus. Casts on other units are unchanged.")
ui.cookie=group:Switch("Snapfire: Firesnap Cookie",true)
ui.cookie:ToolTip("Face the cursor before self-casting Firesnap Cookie. Casts on other units are unchanged.")
local targetAbilities={item_force_staff="force",item_hurricane_pike="force",item_caduceus="force",snapfire_firesnap_cookie="cookie"}
local pending,sending=nil,false
local function clear()pending=nil end
local function valid(ent)
return ent~=nil and type(ent)~="number"and not Entity.IsDormant(ent)
end
local function time()return GlobalVars.GetCurTime()end
local function channeling(me)
return NPC.IsChannellingAbility(me)or NPC.HasModifier(me,"modifier_teleporting")
end
local function enabled(ability)
local family=targetAbilities[Ability.GetName(ability)]
return ui.enabled:Get()and((family=="force"and ui.force:Get())or(family=="cookie"and ui.cookie:Get()))
end
local function order(player,me,kind,target,pos,ability,queue)
sending=true
local ok,result=pcall(Player.PrepareUnitOrders,player,kind,target,pos,ability,Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY,me,queue)
sending=false
if not ok or result==false then error("Cursor Cast order submission failed: "..tostring(result))end
end
local function begin(orders)
if sending then return true end
if not ui.enabled:Get()then clear();return true end
if not orders then return true end
if pending and(not orders.identifier or orders.identifier=="")and
(not orders.npc or orders.npc==pending.hero or orders.npc==Entity.GetIndex(pending.hero))and
(orders.order==Enum.UnitOrder.DOTA_UNIT_ORDER_STOP or orders.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or orders.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION)then
clear();return true
end
if orders.order~=Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET then return true end
if not valid(orders.ability)or not enabled(orders.ability)then return true end
local me=Heroes.GetLocal()
if not valid(me)or not Entity.IsAlive(me)then return true end
if orders.npc and orders.npc~=me and orders.npc~=Entity.GetIndex(me)then return true end
local target=orders.target
local selfTarget=(target==me)or(type(target)=="number"and target==Entity.GetIndex(me))
if not selfTarget then return true end
if not Ability.IsCastable(orders.ability,NPC.GetMana(me))then return true end
if channeling(me)then clear();return false end
local player=Players.GetLocal();local cursor=Input.GetWorldCursorPos()
if not player or not cursor then clear();return true end
pending={hero=me,ability=orders.ability,pos=Vector(cursor.x,cursor.y,cursor.z),deadline=time()+0.5}
if not NPC.IsStunned(me)then
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,nil,Vector(0,0,0),nil,false)
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION,nil,pending.pos,nil,false)
end
return false
end
function cursorCaster.OnPrepareUnitOrders(orders)
local ok,result=pcall(begin,orders)
if not ok then clear();sending=false;return true end
return result
end
local function update()
if not pending then return end
local p=pending
if not ui.enabled:Get()or not valid(p.ability)or not enabled(p.ability)then clear();return end
local me=Heroes.GetLocal()
if me~=p.hero or not valid(me)or not Entity.IsAlive(me)then clear();return end
if channeling(me)then clear();return end
if NPC.IsStunned(me)then p.deadline=time()+0.5;return end
if time()>p.deadline or not Ability.IsCastable(p.ability,NPC.GetMana(me))then clear();return end
local player=Players.GetLocal();local origin=Entity.GetAbsOrigin(me);local rotation=Entity.GetRotation(me)
local mouse=Input.GetWorldCursorPos()
if not player or not origin or not rotation or not mouse then return end
local dx,dy=mouse.x-p.pos.x,mouse.y-p.pos.y
if dx*dx+dy*dy>900 then
p.pos=Vector(mouse.x,mouse.y,mouse.z)
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION,nil,p.pos,nil,false)
end
local f=rotation:GetForward();if not f then return end
local fx,fy=f.x,f.y;local tx,ty=p.pos.x-origin.x,p.pos.y-origin.y
local fl=math.sqrt(fx*fx+fy*fy);local tl=math.sqrt(tx*tx+ty*ty)
if fl<0.0001 then return end
local dot=tl<1 and 1 or(fx*tx+fy*ty)/(fl*tl)
if dot>0.96 then
local ability=p.ability
clear()
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,nil,Vector(0,0,0),nil,false)
order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET,me,Vector(0,0,0),ability,true)
end
end
function cursorCaster.OnUpdate()
local ok,err=pcall(update)
if not ok then clear();sending=false;if Log and Log.Write then pcall(Log.Write,"[Cursor Cast] "..tostring(err))end end
end
function cursorCaster.OnGameEnd()clear();sending=false end
ui.enabled:SetCallback(function()if not ui.enabled:Get()then clear()end end)
ui.force:SetCallback(function()if pending and not enabled(pending.ability)then clear()end end)
ui.cookie:SetCallback(function()if pending and not enabled(pending.ability)then clear()end end)
return cursorCaster
end)
NX.sidebar={selected=read("sidebar_selected","heroes"),enabled={},drawn=false,armed=false,wasOpen=false,firstOpen=false,eatMouse=false,mode="navigation",imageHandles={},imageSources={},frameCalls=0,paintCalls=0}
NX.categoryDefs={
{id="heroes",label="Heroes",entry="icewall",section="Hero List",fallback="H"},
{id="equipment",label="Items",entry="armlet",section="Item List",fallback="I"},
{id="courier",label="Courier",entry="courier",section="Courier List",fallback="C"},
{id="units",label="Units",entry="units",section="Unit List",fallback="U"}
}
local function definition(id)
for i,c in ipairs(NX.categoryDefs)do if c.id==id then return c,i end end
end
if not definition(NX.sidebar.selected)then NX.sidebar.selected="heroes"end
local anyCategory=false
for _,c in ipairs(NX.categoryDefs)do NX.sidebar.enabled[c.id]=read("sidebar_filter/"..c.id,"1")~="0";if NX.sidebar.enabled[c.id]then anyCategory=true end end
if not anyCategory then NX.sidebar.enabled.heroes=true;write("sidebar_filter/heroes","1")end
function NX.loadSidebarImages()
for _,c in ipairs(NX.categoryDefs)do
local handle,path=NX.gameImage(c.id)
NX.sidebar.imageHandles[c.id]=handle;NX.sidebar.imageSources[c.id]=path
end
end
local function supportsVisible(handle)
if not handle then return false end
local ok,result=pcall(function()if type(handle.Visible)~="function"then return false end;handle:Visible(true);return true end)
return ok and result==true
end
function NX.detectSidebarFiltering()
local sections,entries=true,true
for _,c in ipairs(NX.categoryDefs)do
if not supportsVisible(NX.sections[c.id])then sections=false end
if not supportsVisible(NX.entries[c.entry])then entries=false end
if c.id=="equipment"and not supportsVisible(NX.entries.cursor)then entries=false end
end
NX.sidebar.mode=sections and"sections"or entries and"entries"or"navigation"
if NX.sidebar.mode=="navigation"then
safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_MODE=navigation; native section/list-entry Visible is unavailable. Category icons OPEN entries; they do not hide the list.")
else safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_MODE="..NX.sidebar.mode.."; native sidebar visibility setters accepted the capability probe (visual result still needs host verification).")end
end
function NX.restoreSidebar()
for _,c in ipairs(NX.categoryDefs)do
pcall(function()NX.sections[c.id]:Visible(true)end)
pcall(function()NX.entries[c.entry]:Visible(true)end)
if c.id=="equipment"then pcall(function()NX.entries.cursor:Visible(true)end)end
end
end
function NX.applySidebarFilters()
if NX.sidebar.mode=="navigation"then return false end
local ok=true
for _,c in ipairs(NX.categoryDefs)do
local handle=NX.sidebar.mode=="sections"and NX.sections[c.id]or NX.entries[c.entry]
local success=pcall(function()handle:Visible(NX.sidebar.enabled[c.id])end)
if not success then ok=false end
if NX.sidebar.mode=="entries"and c.id=="equipment"then
if not pcall(function()NX.entries.cursor:Visible(NX.sidebar.enabled.equipment)end)then ok=false end
end
end
if not ok then NX.restoreSidebar();NX.sidebar.mode="navigation";safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_FILTER failed; requested all native entries visible and switched to navigation mode.")end
return ok
end
function NX.openSidebarCategory(id,source)
local c=definition(id);if not c then return false end
if NX.sidebar.opening then return true end
NX.sidebar.opening=true
if NX.sidebar.mode~="navigation"and not NX.sidebar.enabled[id]then NX.sidebar.enabled[id]=true;write("sidebar_filter/"..id,"1");NX.applySidebarFilters()end
local target=NX.sidebarDefaultTabs[id]
local ok,err=pcall(function()assert(target,"missing native category tab");target:Open()end)
if not ok then NX.sidebar.opening=false;NX.sidebar.armed=false;safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_OPEN error="..tostring(err));return false end
NX.sidebar.selected=id;NX.sidebar.armed=true;NX.sidebar.railPending=false;write("sidebar_selected",id)
NX.sidebar.opening=false
return true
end
function NX.clickSidebarCategory(id)
local c=definition(id);if not c then return false end
if NX.sidebar.mode=="navigation"then return NX.openSidebarCategory(id,"footer-navigation")end
local enabledCount=0;for _,other in ipairs(NX.categoryDefs)do if NX.sidebar.enabled[other.id]then enabledCount=enabledCount+1 end end
if NX.sidebar.enabled[id]and enabledCount<=1 then return NX.openSidebarCategory(id,"keep-last-category")end
NX.sidebar.enabled[id]=not NX.sidebar.enabled[id];write("sidebar_filter/"..id,NX.sidebar.enabled[id]and"1"or"0")
if not NX.applySidebarFilters()then return NX.openSidebarCategory(id,"filter-fallback")end
if NX.sidebar.enabled[id]then return NX.openSidebarCategory(id,"footer-filter")end
if NX.sidebar.selected==id then
for _,other in ipairs(NX.categoryDefs)do if NX.sidebar.enabled[other.id]then return NX.openSidebarCategory(other.id,"remaining-filter")end end
end
return true
end
function NX.sidebarGeometry()
local p=safe(HOST_MENU.Pos);local z=safe(HOST_MENU.Size)
if not p or not z then return nil end
local ok,x,y,w,h=pcall(function()return p.x,p.y,z.x,z.y end)
if not ok or type(x)~="number"or type(y)~="number"or type(w)~="number"or type(h)~="number"then return nil end
local scale=safe(HOST_MENU.Scale);scale=type(scale)=="number"and scale/100 or 1;scale=math.max(.5,math.min(3,scale))
if w<240*scale or h<120*scale then return nil end
return{x=x+62*scale,y=y+h-44*scale,w=146*scale,h=32*scale,s=scale,mx=x,my=y,mw=w,mh=h}
end
local function cursorXY()
local a,b=safe(HOST_INPUT and HOST_INPUT.GetCursorPos)
if type(a)=="number"then return a,b or-99999 end
if a then local ok,x,y=pcall(function()return a.x,a.y end);if ok then return x,y end end
return-99999,-99999
end
local function inside(x,y,r)return x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h end
function NX.disarmSidebar()NX.sidebar.armed=false;NX.sidebar.drawn=false end
local function footerFont()
if NX.sidebar.font then return NX.sidebar.font end
local flag=Enum.FontCreate and Enum.FontCreate.FONTFLAG_ANTIALIAS or 0
local font=safe(Render.LoadFont,"Inter",flag,500)
if type(font)=="number"and font<=0 then font=nil end
NX.sidebar.font=font;return font
end
local function text(font,size,str,x,y,color)if font then Render.Text(font,size,str,Vec2(x,y),color)end end
local function drawFooter(g)
local f=NX.sidebar;local font=footerFont();local mx,my=cursorXY();local hover
Render.FilledRect(Vec2(g.x,g.y),Vec2(g.x+g.w,g.y+g.h),Color(18,20,24,255),4*g.s)
for i,c in ipairs(NX.categoryDefs)do
local x=g.x+(i-1)*g.w/# NX.categoryDefs;local r={x=x,y=g.y,w=g.w/# NX.categoryDefs,h=g.h}
local on=f.mode=="navigation"and f.selected==c.id or f.mode~="navigation"and f.enabled[c.id]
if on then Render.FilledRect(Vec2(x+2*g.s,g.y+2*g.s),Vec2(x+g.w/# NX.categoryDefs-2*g.s,g.y+g.h-2*g.s),Color(72,31,36,255),3*g.s)end
local h=f.imageHandles[c.id];local tint=on and Color(255,255,255,255)or Color(255,255,255,170)
if h and type(Render.Image)=="function"then
Render.Image(h,Vec2(x+(g.w/# NX.categoryDefs-21*g.s)/2,g.y+5*g.s),Vec2(21*g.s,21*g.s),tint)
elseif font then text(font,15*g.s,c.fallback,x+12*g.s,g.y+7*g.s,tint)
else Render.FilledRect(Vec2(x+13*g.s,g.y+12*g.s),Vec2(x+23*g.s,g.y+22*g.s),tint)end
if on then Render.FilledRect(Vec2(x+10*g.s,g.y+g.h-2*g.s),Vec2(x+g.w/# NX.categoryDefs-10*g.s,g.y+g.h),Color(239,77,86,255))end
if inside(mx,my,r)then hover=c end
end
if hover and font then
local suffix=f.mode=="navigation"and" - open"or f.enabled[hover.id]and" - shown"or" - hidden"
local label=hover.label..suffix;local width=math.max(100*g.s,# label*6.3*g.s)
Render.FilledRect(Vec2(g.x,g.y-26*g.s),Vec2(g.x+width,g.y-3*g.s),Color(22,24,30,255),3*g.s)
text(font,12*g.s,label,g.x+7*g.s,g.y-22*g.s,Color(245,245,248,255))
end
f.paintCalls=f.paintCalls+1;f.drawn=true
end
function NX.sidebarFrame()
local f=NX.sidebar;f.frameCalls=f.frameCalls+1;f.drawn=false
local opened=safe(HOST_MENU.Opened)==true
if not opened then f.wasOpen=false;return end
if not f.wasOpen then
if not f.firstOpen or(f.armed and not f.railPending)then NX.openSidebarCategory(f.selected,"menu-open")end
f.firstOpen=true
end
f.wasOpen=true
if NX.rootSelectionGetter then
local selected=safe(NX.rootSelectionGetter,NX.rootNative)
if type(selected)=="boolean"then
if selected then f.armed=true;f.railPending=false else NX.disarmSidebar();return end
end
end
if f.railPending then return end
if not f.armed then return end
local g=NX.sidebarGeometry();if not g then return end
safe(Render.ResetGlobalAlpha)
if type(Render.ResetGlobalAlpha)~="function"then safe(Render.SetGlobalAlpha,1)end
local clip=false;local screen=safe(Render.ScreenSize)
if screen and type(Render.PushClip)=="function"then clip=pcall(Render.PushClip,Vec2(0,0),screen,false)end
local ok,err=pcall(function()drawFooter(g)end)
if clip then safe(Render.PopClip)end
safe(Render.ResetGlobalAlpha)
if not ok then NX.disarmSidebar();NX.error(nil,"stock-footer",err)end
end
function NX.sidebarKey(data)
if not data then return true end
local E=Enum.EKeyEvent or{};if data.key~=BC.KEY_MOUSE1 then return true end
local down=data.event==E.EKeyEvent_KEY_DOWN;local up=data.event==E.EKeyEvent_KEY_UP;local f=NX.sidebar
if up and f.eatMouse then f.eatMouse=false;return false end
if not down or safe(HOST_MENU.Opened)~=true or not f.armed then return true end
local g=NX.sidebarGeometry();if not g then return true end
local x,y=cursorXY()
if x>=g.mx and x<g.mx+48*g.s and y>=g.my and y<g.my+g.mh then
f.railPending=true;f.drawn=false;return true
end
if f.railPending or not f.drawn or not inside(x,y,g)then return true end
local index=math.min(# NX.categoryDefs,math.floor((x-g.x)/(g.w/# NX.categoryDefs))+1)
NX.clickSidebarCategory(NX.categoryDefs[index].id);f.eatMouse=true;return false
end
function NX.initializeSidebar()
NX.sidebarDefaultTabs={heroes=NX.tabs["icewall/Main Settings"],equipment=NX.tabs["armlet/Main Settings"],courier=NX.tabs["courier/Main Settings"],units=NX.tabs["units/Main Settings"]}
NX.loadSidebarImages();NX.detectSidebarFiltering();NX.applySidebarFilters()
local root=safe(NX.entries.icewall.Parent,NX.entries.icewall);root=root and safe(root.Parent,root)
NX.rootNative=root
if root then
local good,method=pcall(function()return root.IsSelected end)
if good and type(method)=="function"and type(safe(method,root))=="boolean"then NX.rootSelectionGetter=method;NX.rootSelectionGetterName="IsSelected"end
end
local ok,err=pcall(function()
local entry=HOST_MENU.Create("Scripts","Scripts","Assistant Suite")
local handle,path=NX.gameImage("equipment");entry:Image(path)
local launcher=entry:Create("Navigation"):Create("Open Module",Enum.GroupSide.Left);NX.launcher=launcher
for _,c in ipairs(NX.categoryDefs)do local id=c.id;launcher:Button(c.label,function()NX.openSidebarCategory(id,"launcher")end)end
end)
if not ok then safe(Log and Log.Write,"[DOTA2 Assistant Suite] LAUNCHER_ERROR "..tostring(err))end
end
function NX.initializeInvokerLogs()
local tab=NX.entries.icewall:Create("Logs");NX.tabs["icewall/Logs"]=tab
local group=tab:Create("Ice Wall Assist",Enum.GroupSide.Left)
local L={pages={},page=1};NX.invokerLogs=L
local function show(delta)
if# L.pages==0 then L.status:Set("Click Export Ice Wall Log first");return end
L.page=math.max(1,math.min(# L.pages,L.page+(delta or 0)))
local text=string.format("INVOKER_LOG PAGE %d/%d | ",L.page,# L.pages)..L.pages[L.page]
L.text:Set(text)
L.status:Set(string.format("Page %d/%d | Ctrl+A, Ctrl+C%s",L.page,# L.pages,L.text:Get()==text and""or" | TRUNCATED: use INVOKER_LOG_BEGIN..END in framework log"))
end
local function split(full,size)
local pages={};local i=1
while i<=# full do
local last=math.min(# full,i+size-1)
while last<# full and last>=i and full:byte(last+1)>=128 and full:byte(last+1)<192 do last=last-1 end
if last<i then last=math.min(# full,i+size-1)end
pages[# pages+1]=full:sub(i,last);i=last+1
end
return pages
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
local logParts=split(L.snapshot,1500)
for i,part in ipairs(logParts)do safe(Log and Log.Write,string.format("[Invoker Logs] PART %d/%d | ",i,# logParts)..part)end
local size=2000
repeat
L.pages=split(L.snapshot,size);local allFit=true
for i,part in ipairs(L.pages)do
local text=string.format("INVOKER_LOG PAGE %d/%d | ",i,# L.pages)..part
L.text:Set(text);if L.text:Get()~=text then allFit=false;break end
end
if allFit or size<=32 then break end
size=math.max(32,math.floor(size/2))
until false
L.page=1;show(0)
end
group:Button("Export Ice Wall Log",function()local ok,err=pcall(L.export);if not ok then L.status:Set("Export failed: "..tostring(err));NX.error(nil,"invoker-log-export",err)end end)
L.status=group:Input("Log Page / Copy Instructions","Click Export Ice Wall Log")
L.text=group:Input("Exported Invoker Log (Ctrl+A, Ctrl+C)","")
group:Button("Previous Log Page",function()show(-1)end)
group:Button("Next Log Page",function()show(1)end)
L.show=show
end
local script={}
local function dispatch(name,...)
if not NX.initializedAll and name~="OnGameEnd"then return true end
local veto=false
for _,page in ipairs(NX.modules)do
local fn=page.module[name]
if type(fn)=="function"and name:sub(1,7)~="__nexus"then
local ok,value=invoke(page,name,fn,...)
if ok and value==false then veto=true;if name=="OnPrepareUnitOrders"or name=="OnKeyEvent"then break end end
end
end
return not veto
end
local eventNames={}
for _,page in ipairs(NX.modules)do for name,fn in pairs(page.module)do if type(fn)=="function"and name:match("^On")then eventNames[name]=true end end end
for name in pairs(eventNames)do local event=name;script[event]=function(...)return dispatch(event,...)end end
function script.OnFrame()
NX.pollNative()
local ok,err=pcall(NX.sidebarFrame);if not ok then NX.disarmSidebar();NX.error(nil,"stock-sidebar-frame",err)end
return dispatch("OnFrame")
end
function script.OnUpdate()NX.pollNative();return dispatch("OnUpdate")end
function script.OnDraw(...)return dispatch("OnDraw",...)end
function script.OnKeyEvent(data)
local ok,value=pcall(NX.sidebarKey,data)
if not ok then NX.error(nil,"category-input",value)elseif value==false then return false end
return dispatch("OnKeyEvent",data)
end
function script.OnGameEnd(...)return dispatch("OnGameEnd",...)end
NX.refreshLanguage()
NX.initializeInvokerLogs()
NX.initializeSidebar()
NX.initializedAll=(# NX.modules==5)
safe(Log and Log.Write,"[DOTA2 Assistant Suite] 2.1.6 initialized: "..# NX.modules.."/5 modules, "..# NX.controls.." module settings/actions; generic Unit Controller; Ice Wall logs; Cursor Cast supports Caduceus; no suite master. Sidebar mode="..NX.sidebar.mode..".")
script.__nexus=NX
return script
