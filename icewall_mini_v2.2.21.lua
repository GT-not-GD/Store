local NX={version="2.2.21",name="Ice Wall Mini",pages={},modules={},errors={},controls={},lang="en"}
local HOST_MENU,HOST_INPUT=Menu,Input
local BC=Enum.ButtonCode
local CFG="icewall_standalone_mini_ui_v1"
local function safe(fn,...)if type(fn)~="function"then return nil end;local ok,a,b,c=pcall(fn,...);if ok then return a,b,c end end
local function read(k,d)local v=safe(Config and Config.ReadString,CFG,k,d);return type(v)=="string"and v or d end
local function write(k,v)safe(Config and Config.WriteString,CFG,k,tostring(v))end
NX.lang="en"
local function now()return safe(GlobalVars and GlobalVars.GetRealTime)or os.clock()end
function NX.error(page,where,err)
local msg=tostring(err);local key=(page and page.id or"ui")..where..msg
if NX.lastErrorKey~=key or now()-(NX.lastErrorAt or 0)>5 then
NX.lastErrorKey=key;NX.lastErrorAt=now();NX.errors[# NX.errors+1]={module=page and page.title or"Ice Wall Mini",where=where,message=msg}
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
visage={"panorama/images/heroes/icons/npc_dota_hero_visage_png.vtex_c"},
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
local names={icewall={"Hero List","Invoker","heroes"},armlet={"Item List","Armlet & Sabatons","equipment"},courier={"Courier List","Courier Gem","courier"},cursor={"Item List","Cursor Cast","cursor"},units={"Unit List","Unit Controller","units"},visage={"Hero List","Visage","heroes"}}
local n=assert(names[key],"unknown module category")
local entry=assert(HOST_MENU.Create(NX.name,n[1],n[2]),"Native sidebar entry creation failed")
NX.entries[key]=entry;NX.entries[id]=entry;NX.sections[n[3]=="cursor"and"equipment"or n[3]]=safe(entry.Parent,entry)
local _,path=NX.gameImage(key=="visage"and"visage"or n[3]);entry:Image(path)
local heroInfo={icewall={"npc_dota_hero_invoker",74,"DOTA_ATTRIBUTE_INTELLECT",2},visage={"npc_dota_hero_visage",92,"DOTA_ATTRIBUTE_ALL",3}}
local info=heroInfo[key]
if info then
local heroID=safe(Engine and Engine.GetHeroIDByName,info[1])
if type(heroID)~="number"or heroID<=0 then heroID=info[2]end
local attribute=safe(function()return Enum.Attributes[info[3]]end)
if type(attribute)~="number"then attribute=info[4]end
local ok,result=pcall(function()if type(entry.LinkHero)~="function"then return false end;return entry:LinkHero(heroID,attribute)~=false end)
NX.heroLink=NX.heroLink or{};NX.heroLink[key]=ok and result==true
if not NX.heroLink[key]then safe(Log and Log.Write,"[DOTA2 Assistant Suite] Hero linking unavailable: "..info[1])end
end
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
elseif id=="visage"then tab="Main Settings";group=c.group=="TP Protection"and"TP Protection"or"Familiar Recall";side="Left"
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
local frame=safe(GlobalVars and GlobalVars.GetFrameCount)
if type(frame)=="number"and frame==frame and frame>=0 and frame<math.huge then
if NX.lastNativePollFrame==frame then return end
NX.lastNativePollFrame=frame
else NX.lastNativePollFrame=nil end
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
return Config.ReadString("icewall_standalone_mini_v1",keys[key],default)
end,
write=function(key,value)
if not Config or type(Config.WriteString)~="function"then return false end
Config.WriteString("icewall_standalone_mini_v1",keys[key],value);return true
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
local script={}
local function dispatch(name,...)
if# NX.modules~=1 then return true end
local page=NX.modules[1];local fn=page.module[name]
if type(fn)~="function"then return true end
local ok,value=invoke(page,name,fn,...);return not(ok and value==false)
end
for _,page in ipairs(NX.modules)do for name,fn in pairs(page.module)do
if type(fn)=="function"and name:match("^On")then local event=name;script[event]=function(...)return dispatch(event,...)end end
end end
function script.OnFrame(...)NX.pollNative();return dispatch("OnFrame",...)end
function script.OnUpdate(...)NX.pollNative();return dispatch("OnUpdate",...)end
NX.refreshLanguage()
script.__nexus=NX
return script
