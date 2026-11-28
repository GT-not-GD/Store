-- DOTA2 · Assistant Suite 1.9.1-rc1 | Native module settings; no root-entry icon workaround; no suite master.
-- Disable all older suite copies and the standalone modules, including forcecookies.lua before loading.
local NX={version="1.9.1-rc1",name="DOTA2 · Assistant Suite",pages={},modules={},errors={},controls={},lang="en"}
local HOST_MENU,HOST_INPUT=Menu,Input
local BC=Enum.ButtonCode
local CFG="nexus_suite_v1"
local function safe(fn,...) if type(fn)~="function" then return nil end;local ok,a,b,c=pcall(fn,...);if ok then return a,b,c end end
local function read(k,d) local v=safe(Config and Config.ReadString,CFG,k,d);return type(v)=="string" and v or d end
local function write(k,v) safe(Config and Config.WriteString,CFG,k,tostring(v)) end
NX.lang="en" -- English-only; ignore legacy language preferences.
local function now() return safe(GlobalVars and GlobalVars.GetRealTime) or os.clock() end
function NX.error(page,where,err)
 local msg=tostring(err);local key=(page and page.id or "ui")..where..msg
 if NX.lastErrorKey~=key or now()-(NX.lastErrorAt or 0)>5 then
  NX.lastErrorKey=key;NX.lastErrorAt=now();NX.errors[#NX.errors+1]={module=page and page.title or "DOTA2 · Assistant Suite",where=where,message=msg}
  if #NX.errors>32 then table.remove(NX.errors,1) end
  safe(Log and Log.Write,"[DOTA2 Assistant Suite] "..(page and page.id or "ui").." / "..where..": "..msg)
 end
 if page then page.lastError=where..": "..msg end
end
local function invoke(page,where,fn,...)
 local ok,a,b=pcall(fn,...);if not ok then NX.error(page,where,a);return false,nil end;return true,a,b
end
-- Literal strings are translated only for display; stable IDs and native item names are unchanged.
local EN_ITEMS={item_magic_stick="Magic Stick",item_magic_wand="Magic Wand",item_holy_locket="Holy Locket",item_faerie_fire="Faerie Fire",item_famango="Famango",item_great_famango="Great Famango",item_greater_famango="Greater Famango",item_mekansm="Mekansm",item_guardian_greaves="Guardian Greaves",item_cheese="Cheese",item_pavise="Pavise",item_solar_crest="Solar Crest",item_glimmer_cape="Glimmer Cape",item_crimson_guard="Crimson Guard",item_pipe="Pipe of Insight",item_ash_legion_shield="Ash Legion Shield",item_manta="Manta Style",item_bottle="Bottle / Illusion",chaos_knight_phantasm="Chaos Knight / Phantasm",naga_siren_mirror_image="Naga Siren / Mirror Image",phantom_lancer_doppelwalk="Phantom Lancer / Doppelganger",terrorblade_conjure_image="Terrorblade / Conjure Image",spectre_haunt="Spectre / Haunt"}
function NX.t(en) en=tostring(en or "");return EN_ITEMS[en] or en end
function NX.L(_,en) return en end
function NX.save(c)
 if c.kind=="button" or c.kind=="input" or c.transient then return end
 local v
 if c.kind=="multi" then local out={};for i,it in ipairs(c.items) do out[i]=c.value[it.id] and "1" or "0" end;v=table.concat(out,"")
 elseif c.kind=="switch" then v=c.value and "1" or "0" else v=tostring(c.value) end
 write(c.id,v)
end
local Methods={}
function Methods:Set(value)
 if self.kind=="button" then return self end
 if self.kind=="switch" then value=value==true
 elseif self.kind=="slider" then value=math.max(self.min,math.min(self.max,tonumber(value) or self.min));if self.integer then value=math.floor(value+0.5) end
 elseif self.kind=="combo" then value=math.max(0,math.min(math.max(0,#self.items-1),tonumber(value) or 0))
 elseif self.kind=="input" then value=tostring(value or "")
 elseif self.kind=="multi" and type(value)~="table" then return self end
 local changed=self.value~=value;self.value=value
 if changed then NX.save(self);if NX.syncNative and not self.acceptNative then NX.syncNative(self) end;self.acceptNative=nil;if self.callback and not self.inCallback then self.inCallback=true;invoke(self.page,"setting:"..self.label,self.callback,self);self.inCallback=false end end
 return self
end
function Methods:SetCallback(fn,immediate) self.callback=fn;if immediate and fn then invoke(self.page,"init:"..self.label,fn,self) end;return self end
function Methods:Name(v) if v then self.display=v;return self end;return self.display or self.label end
function Methods:Type() return self.kind end
function Methods:List() return self.items end
function Methods:Parent() return self.parent or self end
local function node(page,path,label,parent) return setmetatable({page=page,path=path,label=label,parent=parent,visible=true}, {__index=Methods}) end
local function control(parent,kind,label,default,opts)
 local p=parent.page;local id=p.id.."/"..parent.path.."/"..label
 local c=node(p,parent.path,label,parent);c.id=id;c.kind=kind;c.group=parent.label;c.value=default
 if opts then for k,v in pairs(opts) do c[k]=v end end
 local saved=read(id,"");c.hasSaved=saved~=""
 if kind=="multi" then
  c.items={};c.value={}
  for i,it in ipairs(opts.entries or {}) do local key=type(it)=="table" and it[1] or it;local checked=type(it)=="table" and it[3]~=false or type(it)~="table"
   c.items[i]={id=key,label=key,image=type(it)=="table" and it[2] or nil};c.value[key]=saved~="" and saved:sub(i,i)=="1" or saved=="" and checked
  end
 elseif saved~="" and kind~="button" and kind~="input" then
  if kind=="switch" then c.value=saved=="1" elseif kind=="slider" or kind=="combo" or kind=="bind" then c.value=tonumber(saved) or default end
 end
 if kind=="slider" then c.value=math.max(c.min,math.min(c.max,c.value)) end
 if kind=="combo" then c.value=math.max(0,math.min(math.max(0,#c.items-1),c.value)) end
 p.controls[#p.controls+1]=c;NX.controls[#NX.controls+1]=c
 if not p.primary and kind=="switch" and (label=="Enable" or label=="Enable Auto Toggle") then p.primary=c end
 if NX.mount then NX.mount(c) end
 return c
end
function Methods:Create(label) return node(self.page,self.path.."/"..label,label,self) end
function Methods:Switch(label,default,icon) return control(self,"switch",label,default,{icon=icon}) end
function Methods:Slider(label,min,max,default,fmt) return control(self,"slider",label,default,{min=min,max=max,fmt=fmt,integer=min%1==0 and max%1==0 and default%1==0}) end
Methods.SliderInt=Methods.Slider;Methods.SliderFloat=Methods.Slider
function Methods:Combo(label,items,default) return control(self,"combo",label,default or 0,{items=items}) end
function Methods:Bind(label,default) return control(self,"bind",label,default or BC.KEY_NONE) end
function Methods:Input(label,default) return control(self,"input",label,default or "") end
function Methods:Button(label,fn) return control(self,"button",label,nil,{action=fn}) end
function Methods:MultiSelect(label,entries) return control(self,"multi",label,{}, {entries=entries}) end
Methods.MultiCombo=Methods.MultiSelect
function NX.menu(page)
 local m={}
 function m.Create(...) local args={...};return node(page,table.concat(args,"/"),args[#args] or page.title) end
 function m.Find(...) return m.Create(...) end
 function m.Style(k) return safe(HOST_MENU and HOST_MENU.Style,k) end
 setmetatable(m,{__index=HOST_MENU});return m
end
-- Native grouped left sidebar and native settings; no custom list renderer.
NX.groups={};NX.tabs={};NX.entries={};NX.groupLabels={};NX.sections={}
local function callNative(c,method,...)
 local h=c and c.native
 if not h or type(h[method])~="function" then return nil end
 local ok,a,b=pcall(h[method],h,...)
 if not ok then NX.error(c.page,"native:"..method,a);return nil end
 return a,b
end
local function same(a,b)
 if type(a)~="table" or type(b)~="table" then return a==b end
 for k,v in pairs(a) do if b[k]~=v then return false end end
 for k,v in pairs(b) do if a[k]~=v then return false end end
 return true
end
function NX.pull(c)
 if not c.native or c.syncing or c.kind=="button" then return end
 local value
 if c.kind=="multi" then
  value={};for _,it in ipairs(c.items) do local v=callNative(c,"Get",it.id);if type(v)~="boolean" then return end;value[it.id]=v end
 else
  value=callNative(c,"Get");if value==nil then return end
  if c.kind=="bind" then
   local secondary=callNative(c,"Get",1)
   if secondary~=nil and secondary~=c.secondary then c.secondary=secondary;write(c.id.."/secondary",secondary) end
  end
 end
 if not same(c.value,value) then
  c.acceptNative=true;c:Set(value);c.acceptNative=nil
 end
end
function NX.syncNative(c)
 if not c.native then return end
 c.syncing=true
 if c.kind=="multi" then local enabled={};for _,it in ipairs(c.items) do if c.value[it.id] then enabled[#enabled+1]=it.id end end;callNative(c,"Set",enabled)
 elseif c.kind=="bind" then callNative(c,"Set",c.value,c.secondary or BC.KEY_NONE)
 else callNative(c,"Set",c.value) end
 c.syncing=false
end
function Methods:Get(key)
 NX.pull(self)
 if self.kind=="multi" and key~=nil then return self.value[key]==true end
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
function Methods:ForceLocalization(v) self.display=v;callNative(self,"ForceLocalization",NX.t(v));return self end
function Methods:Icon(v) self.icon=v;callNative(self,"Icon",v);return self end
function Methods:Image(v) self.image=v;callNative(self,"Image",v);return self end
function Methods:MouseBinding(...) callNative(self,"MouseBinding",...);return self end
function Methods:Properties(...) callNative(self,"Properties",...);return self end
function Methods:IsPressed() return not NX.blocksInput() and callNative(self,"IsPressed")==true end
function Methods:IsDown() return not NX.blocksInput() and callNative(self,"IsDown")==true end
function Methods:IsToggled() return not NX.blocksInput() and callNative(self,"IsToggled")==true end
function Methods:Update(items)
 self.items=items or {}
 if self.kind=="combo" then
  local index=math.max(0,math.min(#self.items-1,self.value or 0));local translated={}
  for i,label in ipairs(self.items) do translated[i]=NX.t(label) end
  self.syncing=true;callNative(self,"Update",translated,index);callNative(self,"Set",index);self.syncing=false
  if self.value~=index then self:Set(index) end
 end
 return self
end
function Methods:UpdateToolTips(tips)
 self.itemTips=tips;local translated={}
 for k,v in pairs(tips or {}) do translated[k]=NX.t(k)~=k and NX.t(k) or NX.t(v) end
 callNative(self,"UpdateToolTips",translated);return self
end
function Methods:Gear(label)
 local n=self:Create(label or self.label);n.gearOwner=self;return n
end
-- Prefer installed Umbrella/Dota images. No generated SVG or external assets.
NX.nativeImagePaths={
 heroes={"panorama/images/heroes/icons/npc_dota_hero_invoker_png.vtex_c"},
 equipment={"~/items_square/berserkers_sabatons_png.png","panorama/images/items/berserkers_sabatons_png.vtex_c","~/items_square/armlet_png.png","panorama/images/items/armlet_png.vtex_c"},
 courier={"panorama/images/items/gem_png.vtex_c"},
 cursor={"~/items_square/force_staff_png.png","panorama/images/items/force_staff_png.vtex_c"}
}
NX.nativeImageCache={}
function NX.gameImage(id)
 local cached=NX.nativeImageCache[id]
 if cached then return cached.handle,cached.path end
 local paths=assert(NX.nativeImagePaths[id],"unknown game image")
 for _,path in ipairs(paths) do
  local handle=safe(Render and Render.LoadImage,path)
  if type(handle)=="number" and handle>0 then NX.nativeImageCache[id]={handle=handle,path=path};return handle,path end
 end
 NX.nativeImageCache[id]={path=paths[1]};return nil,paths[1]
end
local function getEntry(id)
 local key=id=="forge" and "icewall" or id
 if NX.entries[key] then NX.entries[id]=NX.entries[key];return NX.entries[key] end
 local names={icewall={"Hero List","Invoker","heroes"},armlet={"Item List","Armlet & Sabatons","equipment"},courier={"Courier List","Courier Gem","courier"},cursor={"Item List","Cursor Cast","cursor"}}
 local n=assert(names[key],"unknown module category")
 local entry=assert(HOST_MENU.Create(NX.name,n[1],n[2]),"Native sidebar entry creation failed")
 NX.entries[key]=entry;NX.entries[id]=entry;NX.sections[n[3]=="cursor" and "equipment" or n[3]]=safe(entry.Parent,entry)
 local _,path=NX.gameImage(n[3]);entry:Image(path)
 return entry
end
local forgeMain={Enable=true,["Summon and Push Lane"]=true,["Release Spirit Control"]=true,["Toggle Follow / Push"]=true,["Show Spirit Status"]=true,Debug=true}
local function nativeGroup(c)
 local parent=c.parent
 if parent.nativeGroup then return parent.nativeGroup end
 if parent.gearOwner then
  if not parent.native then parent.native=assert(parent.gearOwner.native:Gear(parent.label));NX.groupLabels[#NX.groupLabels+1]={native=parent.native,label=parent.label} end
  return parent.native
 end
 local id=c.page.id;local tab,group,side
 if id=="armlet" then
  if c.group=="Auto Toggle Controls" then tab="Main Settings";group=c.group;side="Left"
  elseif c.group=="Toggle Threshold Settings" then tab="Auto Usage";group=c.group;side="Left"
  else tab="Auto Usage";group=c.group;side="Right" end
 elseif id=="icewall" then
  if c.group=="Main" then tab="Main Settings";group="Ice Wall Assist";side="Left"
  else tab="Ice Wall Tools";group="Debug Tools";side="Left"
   if c.label=="Export All Spots" or c.label=="Exported Spots (Ctrl+A, Ctrl+C)" then group="Spot Export";side="Right" end
  end
 elseif id=="forge" then
  if forgeMain[c.label] then tab="Main Settings";group="Forge Spirit";side="Right"
  else tab="Forge Logs";group="Forge Debug Logs";side="Left" end
 elseif id=="courier" then tab="Main Settings";group="Settings";side="Left"
 elseif id=="cursor" then tab="Main Settings";group="Cast toward Cursor";side="Left" end
 assert(tab and group,"Unknown native layout route: "..tostring(id))
 local entry=getEntry(id);local entryKey=(id=="forge") and "icewall" or id
 local tabKey=entryKey.."/"..tab
 if not NX.tabs[tabKey] then NX.tabs[tabKey]=entry:Create(tab) end
 local key=tabKey.."/"..group
 if not NX.groups[key] then
  NX.groups[key]=NX.tabs[tabKey]:Create(group,Enum.GroupSide[side])
  NX.groupLabels[#NX.groupLabels+1]={native=NX.groups[key],label=group}
  NX.groups[key]:ForceLocalization(NX.t(group))
 end
 return NX.groups[key]
end
local legacyLogLabels={
 icewall={["Export Debug Log"]=true,["Previous Log Page"]=true,["Next Log Page"]=true,["Exported Log (Ctrl+A, Ctrl+C)"]=true},
 forge={["Copy All Debug Log"]=true,["Export Debug Log"]=true,["Log Page / Copy Instructions"]=true,["Exported Log"]=true,["Previous Log Page"]=true,["Next Log Page"]=true}
}
function NX.mount(c)
 if legacyLogLabels[c.page.id] and legacyLogLabels[c.page.id][c.label] then c.legacyLog=true;return end
 local group=nativeGroup(c);local kind=c.kind;local h
 if kind=="switch" then h=group:Switch(c.label,c.value,c.icon)
 elseif kind=="slider" then h=group:Slider(c.label,c.min,c.max,c.value,c.fmt)
 elseif kind=="combo" then local labels={};for i,v in ipairs(c.items) do labels[i]=NX.t(v) end;h=group:Combo(c.label,labels,c.value)
 elseif kind=="bind" then h=group:Bind(c.label,c.value)
 elseif kind=="input" then h=group:Input(c.label,c.value)
 elseif kind=="button" then h=group:Button(c.label,function() if c.action then invoke(c.page,"button:"..c.label,c.action,c) end end)
 elseif kind=="multi" then
  local entries={};for i,it in ipairs(c.items) do entries[i]={it.id,it.image,c.value[it.id]} end
  h=group:MultiSelect(c.label,entries,true)
 end
 assert(h,"Umbrella native widget creation failed: "..c.label);c.native=h
 if kind=="bind" then c.secondary=tonumber(read(c.id.."/secondary","")) or callNative(c,"Get",1) or BC.KEY_NONE end
 -- Legacy explicit preferences migrate once into this handle; all subsequent edits
 -- write the same stable legacy key, so native and old preferences cannot diverge.
 if c.hasSaved and kind~="button" then NX.syncNative(c) end
 callNative(c,"ForceLocalization",NX.t(c.display or c.label))
 if kind~="button" then
  NX.pull(c)
  h:SetCallback(function() if not c.syncing then NX.pull(c) end end)
 end
end
function NX.refreshLanguage()
 for _,g in ipairs(NX.groupLabels) do safe(g.native.ForceLocalization,g.native,NX.t(g.label)) end
 for _,c in ipairs(NX.controls) do
  callNative(c,"ForceLocalization",NX.t(c.display or c.label))
  if c.tip then callNative(c,"ToolTip",NX.t(c.tip)) end
  if c.kind=="combo" then c:Update(c.items) end
  if c.itemTips then c:UpdateToolTips(c.itemTips) end
 end
end
function NX.pollNative()
 -- Fallback for hosts that omit widget-change callbacks; never poll physical keys.
 for _,c in ipairs(NX.controls) do NX.pull(c) end
end
function NX.blocksInput() return safe(HOST_INPUT and HOST_INPUT.IsInputCaptured)==true end
function NX.input() return HOST_INPUT end
function NX.heroBusy()
 local page=NX.pages[2];return page and page.module and safe(page.module.__nexusBusy)==true
end
function NX.add(id,title,tagline,version,loader)
 local page={id=id,title=title,tagline=tagline,version=version,controls={},index=#NX.pages+1}
 NX.pages[#NX.pages+1]=page
 local ok,mod=pcall(loader,NX.menu(page),NX.input())
 if not ok or type(mod)~="table" then page.loadError=tostring(mod);NX.error(page,"load",mod)
 else page.module=mod;NX.modules[#NX.modules+1]=page end
 return page
end
-- Only the three module categories remain. No Settings/General or suite controls.
getEntry("icewall");getEntry("armlet");getEntry("courier")

-- ================== EMBEDDED ARMLET ==================
NX.add("armlet","Armlet & Sabatons","Confirmed threats. Controlled recovery.","v4.0",function(Menu,Input)
-- Armlet & Sabatons Auto Toggle v4.0 (automatic low-HP activation).
-- Keep only one copy loaded. Status messages do not depend on Cycle Log.
local SUPPORT_BUILD = "ArmletSabatons-v4.0"
local function supportLog(message)
    if Log and Log.Write then pcall(Log.Write, "[" .. SUPPORT_BUILD .. "] " .. message) end
end
supportLog("LOADED: Armlet & Sabatons Auto Toggle; threshold caps: Armlet 500 HP / Sabatons 600 HP")

local SABATONS = "item_berserkers_sabatons"
local ARMLET = "item_armlet"
local TAB_NAME = "Armlet & Sabatons"
local CONFIG = "sabatons_threshold"
local ITEM_IMAGES = "panorama/images/items/"
local SQUARE_ITEM_IMAGES = "~/items_square/"
local SPELL_IMAGES = "panorama/images/spellicons/"
local SABATONS_IMAGE = ITEM_IMAGES .. "berserkers_sabatons_png.vtex_c"
local TOGGLE_INTERVAL = 0.05
local TOGGLE_COOLDOWN = 0.036
local CYCLE_TIMEOUT = 3.5
local CYCLE_PAUSE = 1.0
local CAST_WAIT = 0.35
local MIN_HP_THRESHOLD = 200
-- Keep the original script's 20 HP per strength conversion.
local HP_PER_STRENGTH = 20
local SABATONS_BONUS_HP = 30 * HP_PER_STRENGTH
local ARMLET_BONUS_HP = 25 * HP_PER_STRENGTH
local MAX_HP_THRESHOLD = SABATONS_BONUS_HP
local TOGGLE_DRAIN = 45
local THREAT_INTERVAL = 0.10
local LOWER_DELAY = 1.1
local RECENT_DAMAGE_WINDOW = 0.75
local PROJECTILE_GRACE = 0.06
local RECOVERY_TIMEOUT = 1.0
local MIN_RECOVERY_TIME = 0.55
local INITIAL_RECOVERY_ESTIMATE = 0.65
local MAX_FORECAST_WINDOW = 1.5
local MIN_PROTECTION_WINDOW = 0.40
local HEALTH_RAMP_GUARD = 0.16
local VIPER_POISON = "viper_poison_attack"
local VIPER_POISON_MODIFIER = "modifier_viper_poison_attack_slow"
local russian = Localizer.Get("Miscellaneous") == "Прочее"

local healing = {
	{ name = "item_magic_stick", menuOrder = 5, charges = true },
	{ name = "item_magic_wand", menuOrder = 4, charges = true },
	{ name = "item_holy_locket", menuOrder = 3, charges = true, selfCast = true },
	{ name = "item_faerie_fire", menuOrder = 6 },
	{ name = "item_famango", menuOrder = 7 },
	{ name = "item_great_famango", menuOrder = 8 },
	{ name = "item_greater_famango", menuOrder = 9 },
	{ name = "item_mekansm", menuOrder = 2 },
	{ name = "item_guardian_greaves", menuOrder = 1 },
	{ name = "item_cheese", menuOrder = 10 },
}

local shields = {
	{ name = "item_pavise", menuOrder = 5, selfCast = true },
	{ name = "item_solar_crest", menuOrder = 4, selfCast = true },
	{ name = "item_glimmer_cape", menuOrder = 1, selfCast = true },
	{ name = "item_crimson_guard", menuOrder = 3 },
	{ name = "item_pipe", menuOrder = 2 },
	{ name = "item_ash_legion_shield", menuOrder = 6 },
}

local beforeCast = {
	{ name = "item_manta" },
	{ name = "item_bottle", icon = "bottle_illusion" },
	{ name = "chaos_knight_phantasm" },
	{ name = "naga_siren_mirror_image" },
	{ name = "phantom_lancer_doppelwalk" },
	{ name = "terrorblade_conjure_image" },
	{ name = "spectre_haunt" },
}

local function itemIcon(name)
	local square = SQUARE_ITEM_IMAGES .. name .. "_png.png"
	local handle = Render.LoadImage(square)
	return handle and handle > 0 and square or ITEM_IMAGES .. name .. "_png.vtex_c"
end

local function makeSelection(group, label, choices)
	local entries, tooltips = {}, {}
	for index, choice in ipairs(choices) do
		local name = choice.name
		local itemName = name:match("^item_(.+)$")
		local path = itemName and itemIcon(choice.icon or itemName) or SPELL_IMAGES .. name .. "_png.vtex_c"
		entries[choice.menuOrder or index] = { name, path, true }
		tooltips[name] = itemName and GameLocalizer.FindItem(name) or GameLocalizer.FindAbility(name)
	end
	local widget = group:MultiSelect(label, entries, true)
	widget:UpdateToolTips(tooltips)
	return widget
end

local ui = {}
do
	local group = Menu.Create("Miscellaneous", "In Game", TAB_NAME, "Main", "Auto Toggle Controls")
	local main = group:Parent()
	main:Parent():Image(SABATONS_IMAGE)
	main:Image(SABATONS_IMAGE)
	ui.enabled = group:Switch("Enable Auto Toggle", true, "\u{f00c}")
	ui.enabled:ToolTip("Automatically cycles an already-active Armlet or Sabatons off and back on at low HP, subject to safety checks. Activate the item manually, or enable Auto Enable When Targeted or Hurt. Selected pre-cast actions may also enable it. If both items are found in the usable inventory, Sabatons takes priority. This is not a guarantee of survival.")
	ui.safeEnable = group:Switch("Auto Enable When Targeted or Hurt", true, "\u{f21e}")
	ui.safeEnable:ToolTip("While the item is OFF, attempt to enable it if confirmed-target incoming damage would leave HP at or below Auto Enable Safety HP, or a recent enemy hit has already left HP at or below that value. Nearby enemies and potential attacks alone NEVER trigger this opener. Melee damage is covered after a hit unless a reliable incoming event exists. Does not guarantee survival.")
	ui.safeHp = group:Slider("Auto Enable Safety HP", 50, MAX_HP_THRESHOLD, 200, "%d HP")
	ui.safeHp:ToolTip("Default 200 HP. Uses current HP minus tracked incoming damage, or actual HP after a recent enemy hit. No minimum hit damage or DPS requirement. Independent of Toggle HP Threshold, Adaptive Threshold, and Extra Damage Buffer. Existing toggle cycles and recovery take priority.")
	ui.indicator = group:Switch("Show Status Indicator", true, "\u{f2d0}")
	ui.threshold = group:Slider("Toggle HP Threshold", MIN_HP_THRESHOLD, MAX_HP_THRESHOLD, 300, "%d HP")
	if ui.threshold:Get() < MIN_HP_THRESHOLD then
		ui.threshold:Set(MIN_HP_THRESHOLD)
	end
	ui.threshold:Icon("\u{f21e}")
	ui.threshold:ToolTip("Current HP at or below this value permits an off/on cycle, subject to safety checks. Armlet cap: 500 HP; Sabatons cap: 600 HP. These are upper limits, not fixed trigger values. The slider range remains 200-600. Adaptive Threshold calculates the current trigger automatically.")
	ui.healing = makeSelection(group, "Healing Items for Toggle Cycles", healing)
	ui.healing:Icon("\u{f004}")
	ui.shields = makeSelection(group, "Shield Items for Toggle Cycles", shields)
	ui.shields:Icon("\u{f132}")
	ui.beforeCast = makeSelection(group, "Enable Item Before Selected Casts", beforeCast)
	ui.beforeCast:Icon("\u{f890}")
	ui.cancelAttack = group:Switch("Cancel Attack for Toggle Cycle", true, itemIcon("blade_mail"))

	local thresholdGroup = Menu.Create("Miscellaneous", "In Game", TAB_NAME, "Auto Threshold", "Toggle Threshold Settings")
	thresholdGroup:Parent():Icon("\u{f021}")
	ui.autoThreshold = thresholdGroup:Switch("Adaptive Threshold", true, "\u{f021}")
	ui.margin = thresholdGroup:Slider("Extra Damage Buffer", 0, 200, 60, "%d HP")
	ui.margin:ToolTip("Extra HP added to the estimated threat when calculating the adaptive toggle threshold, subject to the current item's threshold cap.")
	ui.radius = thresholdGroup:Slider("Threat Search Radius", 300, 2000, 1200)
	local overlay = Menu.Create("Miscellaneous", "In Game", TAB_NAME, "Auto Threshold", "Status & Notifications")
	ui.survival = overlay:Switch("Survival Chance", true, "\u{f21e}")
	ui.notices = overlay:Switch("Threshold Change Notifications", true, "\u{f0f3}")
	local noticeOptions = ui.notices:Gear("Threshold Notification Settings")
	ui.noticeSeconds = noticeOptions:Slider("Notification Duration", 1.0, 5.0, 2.5, "%.1f s")
	local pillOptions = ui.indicator:Gear("Status Indicator Appearance")
	ui.pillScale = pillOptions:Slider("Indicator Scale", 80, 160, 100, "%d%%")
	ui.pillBlur = pillOptions:Switch("Blur Indicator Background", true)
	ui.pillCompact = pillOptions:Switch("Compact Indicator", true)
	ui.trace = overlay:Switch("Toggle Cycle Log", true, "\u{f15c}")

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

local orderType = Enum.UnitOrder
local castOrders = {
	[orderType.DOTA_UNIT_ORDER_CAST_NO_TARGET] = true,
	[orderType.DOTA_UNIT_ORDER_CAST_TARGET] = true,
	[orderType.DOTA_UNIT_ORDER_CAST_POSITION] = true,
}
local preCastNames = {}
for _, choice in ipairs(beforeCast) do
	preCastNames[choice.name] = true
end

local manualThreshold = Config.ReadInt(CONFIG, "manual_hp_threshold", 0)
if manualThreshold < MIN_HP_THRESHOLD or manualThreshold > MAX_HP_THRESHOLD then
	manualThreshold = math.max(MIN_HP_THRESHOLD, math.min(MAX_HP_THRESHOLD, ui.threshold:Get()))
	Config.WriteInt(CONFIG, "manual_hp_threshold", manualThreshold)
end

local state
local syncingThresholdSlider = false

local function thresholdLimit()
	if state and state.item and Ability.GetName(state.item) == ARMLET then
		return ARMLET_BONUS_HP
	end
	return MAX_HP_THRESHOLD
end

local function clampThreshold(value)
	return math.max(MIN_HP_THRESHOLD, math.min(thresholdLimit(), value))
end

local function syncThresholdSlider()
	local value = clampThreshold(ui.autoThreshold:Get() and state.autoThreshold or manualThreshold)
	if ui.threshold:Get() ~= value then
		syncingThresholdSlider = true
		ui.threshold:Set(value)
		syncingThresholdSlider = false
	end
end

local function reset()
	state = {
		nextCycleAt = 0,
		nextScanAt = 0,
		autoThreshold = MIN_HP_THRESHOLD,
		commandWindow = 0.2,
		retryInterval = 0.2,
		protectionWindow = MIN_PROTECTION_WINDOW,
		roundTrip = 0,
		projectiles = {},
		attackCadence = {},
		recentDamage = 0,
		recentUntil = 0,
		poisonStacks = 0,
		poisonDps = 0,
		estimatedDamage = 0,
		recoveryEstimate = INITIAL_RECOVERY_ESTIMATE,
		forecastWindow = 0,
		healthLosses = {},
		viewClock = 0,
	}
	syncThresholdSlider()
end
reset()

ui.threshold:SetCallback(function()
	if syncingThresholdSlider then return end
	if ui.autoThreshold:Get() then
		syncThresholdSlider()
		return
	end
	local value = clampThreshold(ui.threshold:Get())
	if value ~= manualThreshold then
		manualThreshold = value
		Config.WriteInt(CONFIG, "manual_hp_threshold", manualThreshold)
	end
	syncThresholdSlider()
end)

ui.autoThreshold:SetCallback(function()
	ui.threshold:Disabled(ui.autoThreshold:Get())
	syncThresholdSlider()
end, true)

local function isEnabled()
	return ui.enabled:Get()
end

local function threshold()
	if ui.autoThreshold:Get() then
		return clampThreshold(state.autoThreshold)
	end
	return clampThreshold(manualThreshold)
end

local function trace(event, now, hp)
	if not ui.trace:Get() then return end
	Log.Write(("[ArmletSabatons] t=%.2f %s hp=%d threshold=%d forecast=%d near=%d shots=%d recent=%d poison_dps=%d stacks=%d window=%.2f guard=%.2f next_impact=%.2f projected_attack=%s hurt_events=%d")
		:format(now, event, math.floor(hp), threshold(), math.ceil(state.estimatedDamage),
			math.ceil(state.nearbyDamage or 0), math.ceil(state.shotDamage or 0), math.ceil(state.observedDamage or 0),
			math.ceil(state.poisonDps), state.poisonStacks, state.forecastWindow, state.protectionWindow,
			state.nextImpact and state.nextImpact - now or -1, state.nextImpactProjected and "yes" or "no", state.hurtEvents or 0))
end

local function localToggleItem()
	local hero = Heroes.GetLocal()
	if hero and Entity.IsAlive(hero) then
		-- Prefer the upgraded item; use Armlet if Sabatons is not present.
		local item = NPC.GetItem(hero, SABATONS, true) or NPC.GetItem(hero, ARMLET, true)
		return hero, item
	end
end

local function track(hero, item, now)
	if state.hero ~= hero or state.item ~= item or (state.now and now < state.now) then
		reset()
		state.hero, state.item = hero, item
		syncThresholdSlider()
	end
	state.now = now
end

local function canUseItems(hero)
	return not NPC.IsStunned(hero)
		and not NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_MUTED)
		and not NPC.HasState(hero, Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
end

local function canCast(hero, item)
	return Item.IsItemEnabled(item) and Ability.IsCastable(item, NPC.GetMana(hero))
end

local function spellDamage(hero, ability, physical)
	local damage = math.max(0, Ability.GetDamage(ability))
	local damageType = Ability.GetDamageType(ability)
	if damageType == Enum.DamageTypes.DAMAGE_TYPE_PHYSICAL then
		return damage * physical
	end
	if damageType == Enum.DamageTypes.DAMAGE_TYPE_MAGICAL then
		return damage * NPC.GetMagicalArmorDamageMultiplier(hero)
	end
	return damage
end

local function nearbyThreat(hero, now, window)
	local physical = NPC.GetArmorDamageMultiplier(hero)
	local attacks, strongestAttack, strongestCast, pendingPoison = 0, 0, 0, 0
	local enemies = Entity.GetUnitsInRadius(hero, ui.radius:Get(), Enum.TeamType.TEAM_ENEMY, false, true)
	for _, enemy in ipairs(enemies) do
		if Entity.IsAlive(enemy) and not NPC.IsStunned(enemy) then
			local attackRange = NPC.GetAttackRange(enemy) + NPC.GetAttackRangeBonus(enemy) + 80
			if not NPC.HasState(enemy, Enum.ModifierState.MODIFIER_STATE_DISARMED)
				and NPC.IsEntityInRange(enemy, hero, attackRange) then
				local hits = math.max(1, math.min(6, math.ceil(window * NPC.GetAttacksPerSecond(enemy))))
				local damage = NPC.GetTrueMaximumDamage(enemy) * physical * hits
				attacks = attacks + damage
				strongestAttack = math.max(strongestAttack, damage)
				if NPC.GetUnitName(enemy) == "npc_dota_hero_viper" then
					local poison = NPC.GetAbility(enemy, VIPER_POISON)
					local last = state.lastViperProjectile
					if poison and (Ability.GetAutoCastState(poison) or (last and last.source == enemy and now - last.time <= 1.3)) then
						local maxStacks = NPC.HasShard(enemy) and 8 or 6
						local added = math.max(0, math.min(hits, maxStacks - state.poisonStacks))
						pendingPoison = math.max(pendingPoison, added * 4 * Ability.GetLevel(poison)
							* NPC.GetMagicalArmorDamageMultiplier(hero))
					end
				end
			end
			if NPC.IsHero(enemy) then
				for slot = 0, 7 do
					local ability = NPC.GetAbilityByIndex(enemy, slot)
					if ability and Ability.IsInAbilityPhase(ability) then
						strongestCast = math.max(strongestCast, spellDamage(hero, ability, physical))
					end
				end
			end
		end
	end
	return math.max(strongestAttack + 0.35 * (attacks - strongestAttack), strongestCast), pendingPoison
end

local function projectilesDue(now, horizon)
	local damage, due = 0, false
	local firstTime, firstDamage
	for key, shot in pairs(state.projectiles) do
		if now > shot.impactAt + PROJECTILE_GRACE then
			state.projectiles[key] = nil
		elseif shot.impactAt <= now + horizon then
			damage = damage + shot.damage
			due = true
			if not firstTime or shot.impactAt < firstTime then
				firstTime, firstDamage = shot.impactAt, shot.damage
			end
		end
	end
	return damage, due, firstTime, firstDamage
end

local function observePoison(hero, now)
	local poison = NPC.GetModifier(hero, VIPER_POISON_MODIFIER)
	if not poison then
		state.poisonStacks, state.poisonDps, state.poisonEnds = 0, 0, nil
		state.lastPoisonTick, state.nextPoisonTick = nil, nil
		state.poisonApplication = nil
		return
	end

	local ability = Modifier.GetAbility(poison)
	local level = ability and Ability.GetLevel(ability) or 4
	local caster = Modifier.GetCaster(poison)
	local talent = caster and Entity.IsEntity(caster) and NPC.GetAbility(caster, "special_bonus_unique_viper_7")
	local perStack = 4 * math.max(1, math.min(level, 4))
	if talent and Ability.GetLevel(talent) > 0 then perStack = perStack * 1.15 end
	state.poisonStacks = math.max(1, Modifier.GetStackCount(poison))
	state.poisonDps = perStack * state.poisonStacks * NPC.GetMagicalArmorDamageMultiplier(hero)
	local expiry = Modifier.GetDieTime(poison)
	state.poisonEnds = expiry > now and expiry or nil
end

local function upcomingDamage(now)
	local horizon = state.protectionWindow
	local damage, due, firstTime, firstDamage = projectilesDue(now, horizon)
	local projected = false
	local tick = state.nextPoisonTick
	if state.poisonDps > 0 and tick and tick >= now - PROJECTILE_GRACE and tick <= now + horizon
		and (not state.poisonEnds or tick <= state.poisonEnds) then
		damage, due = damage + state.poisonDps, true
		if not firstTime or tick < firstTime then firstTime, firstDamage = tick, state.poisonDps end
	end
	for source, cadence in pairs(state.attackCadence) do
		if now > cadence.launchAt + cadence.interval + 0.16 or not Entity.IsEntity(source) or not Entity.IsAlive(source) then
			state.attackCadence[source] = nil
		elseif cadence.confirmed or NPC.IsAttacking(source) then
			local impactAt = cadence.launchAt + cadence.interval + cadence.travel
			if impactAt >= now - PROJECTILE_GRACE and impactAt <= now + horizon
				and NPC.IsEntityInRange(source, state.hero, cadence.range) then
				damage, due = damage + cadence.damage, true
				if not firstTime or impactAt < firstTime then
					firstTime, firstDamage, projected = impactAt, cadence.damage, true
				end
			end
		end
	end
	return damage, due, firstTime, firstDamage, projected
end

local function recordDamage(amount, now)
	if now >= state.recentUntil then state.recentDamage = 0 end
	state.recentDamage = math.max(amount, state.recentDamage)
	state.recentUntil = now + RECENT_DAMAGE_WINDOW
	state.nextScanAt = math.min(now, state.nextScanAt)
end

local function recordPoisonTick(now)
	local previous = state.lastPoisonTick
	local interval = previous and now - previous
	state.nextPoisonTick = interval and interval >= 0.8 and interval <= 1.2 and now + interval or nil
	state.lastPoisonTick = now
end

local function identifyDamageFromHealth(loss, now)
	local last = state.lastImpact
	if last and now - last.time < TOGGLE_COOLDOWN then return end

	local selected, closest
	for key, shot in pairs(state.projectiles) do
		local delay = math.abs(shot.impactAt - now)
		if shot.attack and shot.damage > 0 and delay <= math.max(0.12, state.commandWindow * 0.5)
			and math.abs(loss - shot.damage) <= math.max(12, shot.damage * 0.35)
			and (not closest or delay < closest) then
			selected, closest = key, delay
		end
	end

	if selected and (not state.nextPoisonTick or math.abs(state.nextPoisonTick - now) > 0.08) then
		state.lastImpact = { source = state.projectiles[selected].source, time = now }
		state.projectiles[selected] = nil
	elseif not selected and state.poisonDps > 0 and math.abs(loss - state.poisonDps) <= math.max(8, state.poisonDps * 0.25)
		and (not state.lastPoisonTick or now - state.lastPoisonTick > 0.3) then
		recordPoisonTick(now)
	end
end

local function observe(hero, active, now, health, maxHealth)
	local previous = state.healthSample
	state.healthSample = { time = now, health = health, maximum = maxHealth, active = active }
	if active and previous and previous.active and previous.maximum == maxHealth and not state.cycle and not state.recovery then
		local elapsed = now - previous.time
		local loss = previous.health - health - TOGGLE_DRAIN * elapsed
		if elapsed > 0 and elapsed <= 0.3 and loss >= 6 then
			recordDamage(loss, now)
			state.healthLosses[#state.healthLosses + 1] = { time = now, damage = loss }
			identifyDamageFromHealth(loss, now)
		end
	end

	if now < state.nextScanAt then return end
	state.nextScanAt = now + THREAT_INTERVAL
	local outgoing = math.max(0, NetChannel.GetAvgLatency(Enum.Flow.FLOW_OUTGOING))
	local incoming = math.max(0, NetChannel.GetAvgLatency(Enum.Flow.FLOW_INCOMING))
	local scheduling = math.min(0.1, GlobalVars.GetAbsFrameTime()) + GlobalVars.GetIntervalPerTick()
	state.roundTrip = outgoing + incoming
	state.commandWindow = 2 * outgoing + incoming + 2 * scheduling + TOGGLE_COOLDOWN
	state.retryInterval = math.max(0.10, state.roundTrip + 2 * scheduling + TOGGLE_COOLDOWN)
	state.protectionWindow = math.max(MIN_PROTECTION_WINDOW, state.commandWindow + state.retryInterval + HEALTH_RAMP_GUARD)

	observePoison(hero, now)
	state.forecastWindow = math.min(MAX_FORECAST_WINDOW, state.commandWindow + state.recoveryEstimate + 0.1)
	local shotDamage = projectilesDue(now, state.forecastWindow)
	local nearbyDamage, pendingPoison = nearbyThreat(hero, now, state.forecastWindow)
	local observedDamage = 0
	while #state.healthLosses > 0 and state.healthLosses[1].time < now - MAX_FORECAST_WINDOW do
		table.remove(state.healthLosses, 1)
	end
	for _, loss in ipairs(state.healthLosses) do
		if now - loss.time <= state.forecastWindow then observedDamage = observedDamage + loss.damage end
	end
	if now < state.recentUntil then observedDamage = math.max(observedDamage, state.recentDamage) end
	local poisonWindow = math.max(1, state.forecastWindow)
	if state.poisonEnds then poisonWindow = math.min(poisonWindow, state.poisonEnds - now) end
	local poisonDamage = state.poisonDps * poisonWindow
	local threat = math.max(observedDamage, math.max(nearbyDamage, shotDamage) + poisonDamage + pendingPoison)
	state.nearbyDamage, state.shotDamage, state.observedDamage = nearbyDamage, shotDamage, observedDamage
	state.pendingPoison = pendingPoison
	state.estimatedDamage = threat
	if not ui.autoThreshold:Get() then return end
	local target = math.ceil((threat + state.poisonDps + ui.margin:Get()) / 10) * 10
	target = clampThreshold(target)
	if target >= state.autoThreshold or (state.lowerAt and now >= state.lowerAt) then
		local changed = target ~= state.autoThreshold
		state.autoThreshold = target
		state.lowerAt = nil
		if changed then syncThresholdSlider() end
		if changed and (not state.lastThresholdLog or now - state.lastThresholdLog >= 0.25) then
			trace("threshold", now, health)
			state.lastThresholdLog = now
		end
	elseif not state.lowerAt then
		state.lowerAt = now + LOWER_DELAY
	end
end

local function canStartCycle(now, health)
	if health > threshold() then
		state.nextImpact, state.nextImpactDamage, state.nextImpactProjected = nil, nil, false
		return false
	end
	local _, due, firstTime, firstDamage, projected = upcomingDamage(now)
	state.nextImpact, state.nextImpactDamage = firstTime, firstDamage
	state.nextImpactProjected = projected
	return not due or firstDamage >= health
end

local function castSelected(hero, choices, selection)
	for _, choice in ipairs(choices) do
		if selection:Get(choice.name) then
			local item = NPC.GetItem(hero, choice.name, true)
			if item and canCast(hero, item) and (not choice.charges or Item.GetCurrentCharges(item) > 0) then
				if choice.selfCast then
					Ability.CastTarget(item, hero)
				else
					Ability.CastNoTarget(item)
				end
				return true
			end
		end
	end
	return false
end

local function emergencySupport(hero, health, now)
	if state.poisonDps + (state.pendingPoison or 0) <= 0 or health > threshold() or now < (state.nextSupportAt or 0) then return false end
	local damage, due = upcomingDamage(now)
	if not due or math.max(damage, state.estimatedDamage) < health or not canUseItems(hero) then return false end
	if castSelected(hero, healing, ui.healing) or castSelected(hero, shields, ui.shields) then
		state.nextSupportAt = now + 0.45
		trace("emergency_support", now, health)
		return true
	end
	return false
end

local function updateNotice()
	if not ui.notices:Get() then
		state.lastDisplayedThreshold, state.notice = nil, nil
		return
	end
	local current = threshold()
	local previous = state.lastDisplayedThreshold
	if previous and current ~= previous then
		state.notice = {
			value = current,
			glyph = current > previous and "\u{f062}" or "\u{f063}",
			expires = state.viewClock + ui.noticeSeconds:Get(),
		}
	end
	state.lastDisplayedThreshold = current
end

local function finishCycle(now)
	state.cycle = nil
	state.nextCycleAt = now + CYCLE_PAUSE
end

local function updateCycle(hero, item, active, enabled, now, health, maxHealth)
	local cycle = state.cycle
	if active and cycle.offSeenAt then
		trace(cycle.onAttempts > 0 and "on_confirmed" or "on_observed_without_order", now, health)
		finishCycle(now)
		state.nextCycleAt = now + TOGGLE_INTERVAL
		state.recovery = { targetHealth = cycle.maxHealth, started = now, deadline = now + RECOVERY_TIMEOUT }
		if enabled and not state.pending and canUseItems(hero) and health < maxHealth then
			castSelected(hero, healing, ui.healing)
		end
		return
	end
	if now >= cycle.deadline and (active or not cycle.offSent or cycle.onAttempts >= 3) then
		trace("cycle_timeout", now, health)
		finishCycle(now)
		return
	end

	if not cycle.offSent then
		if not enabled or not active or health > threshold() then
			state.cycle = nil
			return
		end
		if not canStartCycle(now, health) then return end
	end

	if not cycle.offSent then
		if now < cycle.nextOrderAt or not canUseItems(hero) or not canCast(hero, item) then return end
		if not cycle.shieldTried then
			cycle.shieldTried = true
			if castSelected(hero, shields, ui.shields) then
				cycle.nextOrderAt = now + TOGGLE_INTERVAL
				return
			end
		end
		cycle.offSent = true
		cycle.maxHealth = maxHealth
		cycle.nextOrderAt = now + TOGGLE_COOLDOWN
		Ability.Toggle(item, false, false, true)
		trace("off_sent", now, health)
	elseif not active and cycle.onAttempts < 3 then
		if not cycle.offSeenAt then
			cycle.offSeenAt = now
			trace("off_confirmed", now, health)
		end
		if now < cycle.nextOrderAt then return end
		local blocked
		if not canUseItems(hero) then
			blocked = "on_wait_control"
		elseif not canCast(hero, item) then
			blocked = "on_wait_item"
		elseif now - cycle.offSeenAt + state.roundTrip < TOGGLE_COOLDOWN then
			blocked = "on_wait_toggle_lock"
		end
		if blocked then
			if blocked ~= cycle.blocked then trace(blocked, now, health) end
			cycle.blocked = blocked
			return
		end
		cycle.blocked = nil
		cycle.onAttempts = cycle.onAttempts + 1
		cycle.nextOrderAt = now + state.retryInterval
		cycle.deadline = math.max(cycle.deadline, cycle.nextOrderAt)
		Ability.Toggle(item, false, false, true)
		trace("on_sent_" .. cycle.onAttempts, now, health)
	end
end

local function replayCast(hero)
	local pending = state.pending
	state.pending = nil
	local order = pending.order
	if not Entity.IsEntity(order.ability) or Ability.GetOwner(order.ability) ~= hero then
		return
	end
	if order.target and not Entity.IsEntity(order.target) then
		return
	end
	Player.PrepareUnitOrders(
		order.player, order.order, order.target, order.position, order.ability,
		Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY, hero, order.queue, order.showEffects
	)
end

local function acknowledgeProjectile(source, ability, poisonAttack, now)
	local last = state.lastImpact
	if last and last.source == source and now - last.time < TOGGLE_COOLDOWN then return end
	local selected, earliest
	for key, shot in pairs(state.projectiles) do
		local matches = poisonAttack and shot.poisonAttack
			or (not poisonAttack and (shot.ability == ability or (shot.attack and not ability)))
		if shot.source == source and matches
			and math.abs(shot.impactAt - now) <= math.max(0.24, state.commandWindow)
			and (not earliest or shot.impactAt < earliest) then
			selected, earliest = key, shot.impactAt
		end
	end
	if selected then
		state.projectiles[selected] = nil
		state.lastImpact = { source = source, time = now }
	end
end

-- Opening an OFF item is separate from the normal OFF/ON cycle.
-- Send only one toggle per request; blindly retrying a delayed toggle could turn it OFF.
-- Only events already directed at this hero are used for the first activation.
-- Do NOT use nearbyThreat, estimatedDamage, attackCadence, or historical damage here.
local function confirmedOpeningThreat(now)
	local horizon = math.max(0.4, math.min(MAX_FORECAST_WINDOW, state.forecastWindow or 0.4))
	local damage, latestShot, poisonTick = 0, 0, 0
	for _, shot in pairs(state.projectiles) do
		if shot.impactAt >= now and shot.impactAt <= now + horizon and shot.damage > 0 then
			damage = damage + shot.damage
			latestShot = math.max(latestShot, shot.openingSerial or 0)
		end
	end
	-- The existing script recognizes Viper poison and its observed tick schedule.
	-- Other unrecognized damage-over-time is handled by actual damage events.
	local tick = state.nextPoisonTick
	if (state.poisonDps or 0) > 0 and tick and tick >= now and tick <= now + horizon
		and (not state.poisonEnds or tick <= state.poisonEnds) then
		damage = damage + state.poisonDps
		poisonTick = tick
	end
	local token = tostring(latestShot) .. ":" .. tostring(poisonTick)
	return damage, token
end

local function emergencyAutoEnable(hero, item, active, enabled, now, health, maxHealth)
	local damage, threatToken = confirmedOpeningThreat(now)
	state.confirmedOpeningDamage = damage
	local pending = state.emergencyOpening
	if pending then
		if active then
			state.emergencyOpening = nil
			state.recovery = {
				targetHealth = pending.maxHealth + thresholdLimit(),
				started = now,
				deadline = now + RECOVERY_TIMEOUT,
			}
			state.nextCycleAt = math.max(state.nextCycleAt, now + MIN_RECOVERY_TIME)
			trace("auto_enable_confirmed_" .. pending.reason, now, health)
		elseif not enabled or not ui.safeEnable:Get() or now >= pending.deadline then
			state.emergencyOpening = nil
			trace(enabled and ui.safeEnable:Get() and "auto_enable_timeout" or "auto_enable_cancelled", now, health)
		end
		return true
	end
	if active then
		state.lastOffDamage = nil
		if damage > 0 then state.lastEmergencyThreatToken = threatToken end
		return false
	end
	if not enabled or not ui.safeEnable:Get() then
		state.lastOffDamage = nil
		return false
	end
	local safeHp = math.max(50, ui.safeHp:Get())
	local hit = state.lastOffDamage
	local hurtTrigger = hit and now >= hit.time and now - hit.time <= 1.5
		and hit.serial > (state.lastEmergencyHitSerial or 0) and health <= safeHp
	local incomingTrigger = damage > 0 and health - damage <= safeHp
		and threatToken ~= state.lastEmergencyThreatToken
	if not hurtTrigger and not incomingTrigger then return false end
	if health <= 0 or state.cycle or state.recovery or state.pending
		or now < (state.nextEmergencyAttemptAt or 0)
		or not canUseItems(hero) or not canCast(hero, item) then
		return false
	end
	local reason = hurtTrigger and "hurt_low_hp" or "targeted_incoming"
	if hit then state.lastEmergencyHitSerial = hit.serial end
	if damage > 0 then state.lastEmergencyThreatToken = threatToken end
	state.nextEmergencyAttemptAt = now + 2.0
	state.emergencyOpening = { maxHealth = maxHealth, deadline = now + 1.5, reason = reason }
	Ability.Toggle(item, false, false, true)
	trace("auto_enable_sent_" .. reason, now, health)
	return true
end

local supportNextReport = 0
local function reportSupport(hero, item, detail)
    local clock = os.clock()
    if clock < supportNextReport then return end
    supportNextReport = clock + 3
    if not hero or not item then
        supportLog("STATUS: No living local hero, or no supported item found in the usable inventory. Keep Armlet or Sabatons in the main inventory.")
        return
    end
    supportLog(("STATUS item=%s hp=%s forecast=%s confirmed_incoming=%s threshold=%s limit=%s master=%s enabled=%s active=%s can_use=%s can_cast=%s cycle=%s recovery=%s pending=%s paused=%s stage=%s")
        :format(tostring(Ability.GetName(item)), tostring(Entity.GetHealth(hero)), tostring(state.estimatedDamage or 0), tostring(state.confirmedOpeningDamage or 0),
            tostring(threshold()), tostring(thresholdLimit()), tostring(ui.enabled:Get()),
            tostring(isEnabled()), tostring(Ability.GetToggleState(item)),
            tostring(canUseItems(hero)), tostring(canCast(hero, item)),
            tostring(state.cycle ~= nil), tostring(state.recovery ~= nil),
            tostring(state.pending ~= nil), tostring(GameRules.IsPaused()), detail or "update"))
end

local script = {}

function script.OnUpdate()
	local hero, item = localToggleItem()
	if not item then
		reportSupport(hero, item, "lookup")
		if state.item then
			local formerHero = Heroes.GetLocal()
			local death = formerHero and not Entity.IsAlive(formerHero)
			trace(death and "hero_died" or "item_lost", GameRules.GetGameTime(),
				death and 0 or (state.healthSample and state.healthSample.health or 0))
			reset()
		end
		return
	end

	local now = GameRules.GetGameTime()
	track(hero, item, now)
	if GameRules.IsPaused() then reportSupport(hero, item, "paused"); return end

	local enabled = isEnabled()
	local active = Ability.GetToggleState(item)
	local health, maxHealth = Entity.GetHealth(hero), Entity.GetMaxHealth(hero)
	if state.recovery then
		local elapsed = now - state.recovery.started
		if elapsed >= MIN_RECOVERY_TIME and maxHealth >= state.recovery.targetHealth - 1 then
			local measured = elapsed
			state.recoveryEstimate = 0.7 * state.recoveryEstimate + 0.3 * measured
			trace("recovered", now, health)
			state.recovery = nil
		elseif now >= state.recovery.deadline then
			trace("recovery_timeout", now, health)
			state.recovery = nil
		end
	end
	observe(hero, active, now, health, maxHealth)
	if enabled then updateNotice() else state.lastDisplayedThreshold, state.notice = nil, nil end
	local openingHandled = emergencyAutoEnable(hero, item, active, enabled, now, health, maxHealth)
	reportSupport(hero, item, "update")
	if openingHandled then return end
	if state.pending and (not state.cycle or not state.cycle.offSent)
		and (active or now >= state.pending.deadline or not enabled) then
		replayCast(hero)
		return
	end

	if state.cycle then
		updateCycle(hero, item, active, enabled, now, health, maxHealth)
		return
	end

	if enabled and active and not state.pending and emergencySupport(hero, health, now) then return end
	local startAllowed = canStartCycle(now, health)
	local waiting = enabled and active and health <= threshold() and not startAllowed
	if waiting and not state.waiting then trace("waiting_impact", now, health) end
	state.waiting = waiting
	if state.pending or state.recovery or not enabled or not active or now < state.nextCycleAt or not startAllowed
		or not canUseItems(hero) or not canCast(hero, item) then
		return
	end

	state.cycle = { deadline = now + CYCLE_TIMEOUT, nextOrderAt = now, onAttempts = 0 }
	if ui.cancelAttack:Get() and state.estimatedDamage < health and NPC.IsAttacking(hero) then
		local player = Players.GetLocal()
		if player then
			Player.HoldPosition(player, hero)
			state.cycle.nextOrderAt = now + TOGGLE_INTERVAL
			return
		end
	end
	updateCycle(hero, item, active, enabled, now, health, maxHealth)
end

local function rememberAttack(source, now, travel, damage)
	local attacksPerSecond = NPC.GetAttacksPerSecond(source)
	if attacksPerSecond <= 0 then return end
	local interval = 1 / attacksPerSecond
	local previous = state.attackCadence[source]
	local elapsed = previous and now - previous.launchAt
	if elapsed and elapsed < TOGGLE_COOLDOWN then return end
	local confirmed = elapsed and elapsed >= interval * 0.65 and elapsed <= interval * 1.55
	if confirmed then interval = (interval + elapsed) / 2 end
	state.attackCadence[source] = {
		launchAt = now,
		interval = interval,
		travel = travel,
		damage = damage,
		confirmed = confirmed,
		range = NPC.GetAttackRange(source) + NPC.GetAttackRangeBonus(source) + 80,
	}
end

function script.OnProjectile(projectile)
	local hero, item = localToggleItem()
	local source = projectile.source
	if not item or projectile.target ~= hero or not source or not projectile.moveSpeed or projectile.moveSpeed <= 0
		or Entity.IsSameTeam(source, hero) then
		return
	end
	local now = GameRules.GetGameTime()
	track(hero, item, now)
	local physical = NPC.GetArmorDamageMultiplier(hero)
	local isPoisonAttack = projectile.ability and Ability.GetName(projectile.ability) == VIPER_POISON
	local isAttack = projectile.isAttack or isPoisonAttack
	if isPoisonAttack then state.lastViperProjectile = { source = source, time = now } end
	local damage = 0
	if isAttack then
		damage = NPC.GetTrueMaximumDamage(source) * physical
	elseif projectile.ability then
		damage = spellDamage(hero, projectile.ability, physical)
	end
	local distance = Entity.GetAbsOrigin(source):Distance2D(Entity.GetAbsOrigin(hero))
	local travel = distance / projectile.moveSpeed
	if isAttack then rememberAttack(source, now, travel, damage) end
	local key = projectile.handle ~= 0 and projectile.handle or projectile.particleSystemHandle
	local shot = {
		impactAt = now + travel,
		damage = damage,
		source = source,
		ability = projectile.ability,
		attack = isAttack,
		poisonAttack = isPoisonAttack,
	}
	state.openingShotSerial = (state.openingShotSerial or 0) + 1
	shot.openingSerial = state.openingShotSerial
	state.projectiles[key and key ~= 0 and key or shot] = shot
	state.nextScanAt = math.min(now, state.nextScanAt)
end

function script.OnEntityHurt(event)
	local hero, item = localToggleItem()
	if not item or event.target ~= hero or not event.source or (event.damage or 0) <= 0 or Entity.IsSameTeam(event.source, hero) then
		return
	end
	local now = GameRules.GetGameTime()
	track(hero, item, now)
	state.hurtEvents = (state.hurtEvents or 0) + 1
	-- Only damage received while the item was genuinely OFF can arm the fallback.
	-- Hits during a normal OFF/ON cycle must not create a second opening request.
	if isEnabled() and ui.safeEnable:Get() and not Ability.GetToggleState(item)
		and not state.cycle and not state.recovery and not state.pending and not state.emergencyOpening then
		state.lastOffDamage = { time = now, serial = state.hurtEvents }
	end
	recordDamage(event.damage, now)
	if event.ability and Ability.GetName(event.ability) == VIPER_POISON then
		if not state.lastPoisonTick or now - state.lastPoisonTick > 0.3 then recordPoisonTick(now) end
	else
		acknowledgeProjectile(event.source, event.ability, false, now)
	end
end

local function poisonApplied(entity, modifier)
	if entity ~= state.hero or Modifier.GetName(modifier) ~= VIPER_POISON_MODIFIER then return end
	local stacks = Modifier.GetStackCount(modifier)
	local expiry = Modifier.GetDieTime(modifier)
	local previous = state.poisonApplication
	if not previous or stacks > previous.stacks or expiry > previous.expiry + 0.01 then
		local now = GameRules.GetGameTime()
		local source = Modifier.GetCaster(modifier)
		if source then acknowledgeProjectile(source, nil, true, now) end
		state.nextScanAt = math.min(now, state.nextScanAt)
	end
	state.poisonApplication = { stacks = stacks, expiry = expiry }
end

script.OnModifierCreate = poisonApplied
script.OnModifierUpdate = poisonApplied

function script.OnPrepareUnitOrders(order)
	local hero, item = localToggleItem()
	if not item or order.npc ~= hero or not order.player or order.queue or GameRules.IsPaused() then
		return true
	end

	local now = GameRules.GetGameTime()
	track(hero, item, now)
	local previous = state.pending
	state.pending = nil

	if state.emergencyOpening or not isEnabled() or not castOrders[order.order] or not order.ability or Ability.GetToggleState(item)
		or Ability.GetOwner(order.ability) ~= hero then
		return true
	end
	local name = Ability.GetName(order.ability)
	if not preCastNames[name] or not ui.beforeCast:Get(name) or not canUseItems(hero) or not canCast(hero, item) then
		return true
	end
	if name == "item_bottle" and Bottle.GetRuneType(order.ability) ~= Enum.RuneType.DOTA_RUNE_ILLUSION then
		return true
	end

	local deadline = previous and previous.deadline or now + CAST_WAIT
	if now >= deadline then return true end

	state.pending = {
		deadline = deadline,
		order = {
			player = order.player,
			order = order.order,
			target = order.target,
			position = order.position,
			ability = order.ability,
			queue = order.queue,
			showEffects = order.showEffects,
		},
	}
	if not previous and not state.cycle then
		Ability.Toggle(item, false, false, true)
	end
	return false
end

local fonts = {
	normal = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.NORMAL),
	bold = Render.LoadFont("Inter", Enum.FontCreate.FONTFLAG_ANTIALIAS, Enum.FontWeight.BOLD),
	icon = Render.LoadFont("FontAwesomeEx", Enum.FontCreate.FONTFLAG_ANTIALIAS, 400),
}
local corners = Enum.DrawFlags.RoundCornersAll
local pill = {
	x = Config.ReadFloat(CONFIG, "pill_x", 0.5),
	y = Config.ReadFloat(CONFIG, "pill_y", 0.09),
	alpha = 0,
	contentAlpha = 1,
	background = 184,
	mode = "status",
}
local colors = {
	accent = { 239, 59, 59 },
	normal = { 245, 245, 245 },
	label = { 175, 175, 175 },
	good = { 111, 214, 111 },
	mid = { 236, 190, 84 },
	bad = { 232, 98, 90 },
}

local function rgba(rgb, alpha)
	return Color(rgb[1], rgb[2], rgb[3], math.floor(alpha + 0.5))
end

local function survivalChance(hero)
	if not hero then return 0 end
	local health = Entity.GetHealth(hero)
	if health <= 0 then return 0 end
	local budget = math.min(health, threshold())
	if state.nextImpact and state.nextImpact >= state.now - PROJECTILE_GRACE and state.nextImpactDamage >= budget then
		return 0
	end
	local damage = state.estimatedDamage
	if damage <= 0 then return 100 end
	local ratio = damage / math.max(1, budget)
	local base = 100 / (1 + math.exp(11 * (ratio - 1)))
	local timing = math.max(0.3, math.min(1, 1 - (state.commandWindow - 0.15) * 1.2))
	return math.max(1, math.floor(base * timing + 0.5))
end

local function pillParts(compact, displayedChance, chance)
	if pill.mode == "notice" and pill.notice then
		local parts = { { font = fonts.icon, text = pill.notice.glyph, color = colors.accent, gap = 8 } }
		if not compact then
			parts[#parts + 1] = {
				font = fonts.normal,
				text = russian and "Toggle threshold set to" or "Toggle threshold set to",
				color = colors.label,
				gap = 5,
			}
		end
		parts[#parts + 1] = { font = fonts.bold, text = tostring(pill.notice.value), color = colors.normal }
		return parts
	end

	local parts = { { font = fonts.icon, text = "\u{f21e}", color = colors.accent, gap = 8 } }
	if not compact then
		parts[#parts + 1] = { font = fonts.normal, text = russian and "Toggle HP" or "Toggle HP", color = colors.label, gap = 5 }
	end
	parts[#parts + 1] = { font = fonts.bold, text = tostring(threshold()), color = colors.normal, gap = 10 }
	if ui.survival:Get() then
		parts[#parts + 1] = { separator = true, gap = 10 }
		if not compact then
			parts[#parts + 1] = { font = fonts.normal, text = russian and "Survival chance" or "Survival chance", color = colors.label, gap = 5 }
		end
		local color = chance < 25 and colors.bad or chance < 60 and colors.mid or colors.good
		parts[#parts + 1] = { font = fonts.bold, text = ("%d%%"):format(displayedChance), color = color }
		if chance < 25 then
			parts[#parts].gap = 5
			parts[#parts + 1] = { font = fonts.icon, text = chance == 0 and "\u{f54c}" or "\u{f071}", color = color }
		end
	end
	return parts
end

function script.OnDraw()
	local dt = math.max(0, math.min(0.1, GlobalVars.GetAbsFrameTime()))
	state.viewClock = state.viewClock + dt
	local hero, item = localToggleItem()
	local visible = item and isEnabled() and ui.indicator:Get()
	pill.alpha = pill.alpha + ((visible and 1 or 0) - pill.alpha) * (1 - math.exp(-dt * 18))
	if not visible and pill.alpha < 0.01 then
		pill.alpha, pill.width, pill.bounds = 0, nil, nil
		pill.chance = nil
		return
	end

	local notice = state.notice
	local wanted = notice and ui.notices:Get() and state.viewClock < notice.expires and "notice" or "status"
	if wanted == "notice" then pill.notice = notice end
	local modeChanged = wanted ~= pill.mode
	pill.contentAlpha = pill.contentAlpha + ((modeChanged and 0 or 1) - pill.contentAlpha) * (1 - math.exp(-dt * 30))
	if modeChanged and pill.contentAlpha < 0.05 then pill.mode = wanted end

	local primary = Menu.Style("primary")
	if primary then colors.accent = { primary.r, primary.g, primary.b } end
	local targetBackground = pill.mode == "notice" and 220 or 184
	pill.background = pill.background + (targetBackground - pill.background) * (1 - math.exp(-dt * 12))

	local scale = ui.pillScale:Get() / 100
	local height = math.floor(17 * scale + 0.5) * 2
	local chance = survivalChance(hero)
	pill.chance = pill.chance or chance
	pill.chance = pill.chance + (chance - pill.chance) * (1 - math.exp(-dt * 8))
	if math.abs(chance - pill.chance) < 0.5 then pill.chance = chance end
	local parts = pillParts(ui.pillCompact:Get(), math.floor(pill.chance + 0.5), chance)
	local targetWidth = 26 * scale
	for _, part in ipairs(parts) do
		part.size = (part.font == fonts.icon and 14 or 13) * scale
		part.extent = part.separator and Vec2(1, 16 * scale) or Render.TextSize(part.font, part.size, part.text)
		targetWidth = targetWidth + part.extent.x + (part.gap or 0) * scale
	end
	if not pill.width then pill.width = targetWidth end
	pill.width = pill.width + (targetWidth - pill.width) * (1 - math.exp(-dt * 20))

	local screen = Render.ScreenSize()
	if pill.drag then
		local mx, my = Input.GetCursorPos()
		pill.x = math.max(0, math.min(1, (mx - pill.drag.dx) / screen.x))
		pill.y = math.max(0, math.min(1, (my - pill.drag.dy) / screen.y))
	end
	local x = math.max(0, math.min(screen.x - pill.width, screen.x * pill.x - pill.width / 2))
	local y = math.max(0, math.min(screen.y - height, screen.y * pill.y))
	local topLeft, bottomRight = Vec2(x, y), Vec2(x + pill.width, y + height)
	pill.bounds = visible and { x = x, y = y, w = pill.width, h = height } or nil
	local rounding = 6 * scale
	if ui.pillBlur:Get() then Render.Blur(topLeft, bottomRight, 1, pill.alpha * pill.alpha, rounding, corners) end
	Render.FilledRect(topLeft, bottomRight, rgba({ 22, 22, 22 }, pill.alpha * pill.background), rounding, corners)
	Render.Rect(topLeft, bottomRight, rgba({ 38, 38, 38 }, pill.alpha * 255), rounding, corners, 1)
	Render.FilledRect(Vec2(x, y + 8 * scale), Vec2(x + 2.5 * scale, y + height - 8 * scale),
		rgba(colors.accent, pill.alpha * 255), scale, corners)

	local cursor = x + 12 * scale
	local center = y + height / 2
	local opacity = pill.contentAlpha * pill.alpha * 255
	Render.PushClip(topLeft, bottomRight, true)
	for _, part in ipairs(parts) do
		local pos = Vec2(cursor, center - part.extent.y / 2)
		if part.separator then
			Render.FilledRect(pos, Vec2(pos.x + 1, pos.y + part.extent.y), rgba({ 44, 44, 48 }, opacity))
		else
			Render.Text(part.font, part.size, part.text, pos, rgba(part.color, opacity))
		end
		cursor = cursor + part.extent.x + (part.gap or 0) * scale
	end
	Render.PopClip()
end

function script.OnKeyEvent(event)
	if event.key ~= Enum.ButtonCode.KEY_MOUSE1 then return true end
	local bounds = pill.bounds
	if event.event == Enum.EKeyEvent.EKeyEvent_KEY_DOWN and bounds and not Input.IsInputCaptured()
		and Input.IsCursorInRect(bounds.x, bounds.y, bounds.w, bounds.h) then
		local mx, my = Input.GetCursorPos()
		pill.drag = { dx = mx - (bounds.x + bounds.w / 2), dy = my - bounds.y }
		return false
	end
	if event.event == Enum.EKeyEvent.EKeyEvent_KEY_UP and pill.drag then
		pill.drag = nil
		Config.WriteFloat(CONFIG, "pill_x", pill.x)
		Config.WriteFloat(CONFIG, "pill_y", pill.y)
		return false
	end
	return true
end

function script.OnGameEnd()
	reset()
end

script.__nexusStatus=function()
 local hero,item=localToggleItem()
 if not item then return NX.L("等待可用装备 · 臂章 / 战靴","Waiting for usable Armlet / Sabatons") end
 return (Ability.GetName(item)==ARMLET and NX.L("臂章","Armlet") or NX.L("战靴","Sabatons")).."  /  "..NX.L("血量 ","HP ")..tostring(Entity.GetHealth(hero)).."  /  "..NX.L("切换血线 ","Toggle HP ")..tostring(threshold()).."  /  "..(Ability.GetToggleState(item) and NX.L("装备已开启","Item ON") or NX.L("装备已关闭","Item OFF"))
end
return script

end)


-- ================== EMBEDDED ICEWALL ==================
NX.add("icewall","Ice Wall Assist","Precision routes for Invoker.","v3.27",function(Menu,Input)
-- Ice Wall Assist v3.27 -- eleven user presets, bounded vision probing and one attack retry.
-- Only this file should be loaded. Disable older standalone versions.
-- Saves point edits with Config.ReadString/WriteString (verified by readback).
local script = {}
local C = {position=100, angle=8, timeout=25, range=800,
    turnDistance=50, turnArrival=5, turnGraceMs=80, settleMs=30, arrivalWaitMs=120,
    pullRadius=450, pullMaxRange=1600, pullTimeout=8, searchArrival=500, searchMin=350, searchWait=0.12, retryDelay=0.18, searchTimeout=15}
-- Bounded in-memory logs are always captured, including failed start attempts.
-- No game-memory dumps, credentials, account data or filesystem assumptions.
local Diagnostics={events={},limit=200,sequence=0,pages={},page=1,lastPhase=nil,lastStatusAt=-100}
function Diagnostics.emit(tag,message)
    local t=0
    if GameRules and type(GameRules.GetGameTime)=="function" then
        local ok,value=pcall(GameRules.GetGameTime)
        if ok and type(value)=="number" then t=value end
    end
    Diagnostics.sequence=Diagnostics.sequence+1
    local raw=tostring(message or ""):gsub("[\r\n]"," ")
    local line=string.format("%04d t=%.3f [%s] %s",Diagnostics.sequence,t,tag,raw:sub(1,1200))
    Diagnostics.events[#Diagnostics.events+1]=line
    if #Diagnostics.events>Diagnostics.limit then table.remove(Diagnostics.events,1) end
    if Log and type(Log.Write)=="function" then pcall(Log.Write,"[Ice Wall Assist] "..line) end
end
function Diagnostics.pos(p)
    if not p then return "nil" end
    local ok,value=pcall(function() return string.format("%.2f,%.2f,%.2f",p.x,p.y,p.z) end)
    return ok and value or "unreadable"
end
local tab = Menu.Create("Heroes", "Hero List", "Invoker", "Ice Wall Assist")
local main = tab:Create("Main")
local ui = {}
ui.enabled = main:Switch("Enable", true)
ui.debug = main:Switch("Debug", false)
ui.autoPull = main:Switch("Auto Pull Before Ice Wall (Experimental)", false)
local tools = tab:Create("Debug Tools")
ui.target = tools:Combo("Debug Target", {"Nearest", "Spot 1", "Spot 2", "Spot 3", "Spot 4", "Spot 5", "Spot 6", "Spot 7", "Spot 8", "Spot 9", "Spot 10", "Spot 11"}, 0)
ui.spotEnabled=tools:Switch("Selected Spot Enabled",true)
ui.route=tools:Combo("Selected Spot Route",{"Pull1 > Ice Wall > Pull2 > Final","Pull1 > Pull2 > Ice Wall > Final"},0)
local pendingAction
local function actionButton(label,action)
    return tools:Button(label,function() pendingAction=action end)
end
-- Three common action buttons; rarely used operations are collapsed into Advanced.
ui.recordKind=tools:Combo("Record Type",{"New Ice Wall Spot","Update Selected Ice Wall Pose","Pull1 Camp (click map)","Pull2 Camp (click map)","Final Stand Here"},0)
ui.recordButton=tools:Button("Record / Apply",function()
    pendingAction=({"record","calibrate","pull_record","pull2_record","final_record"})[(ui.recordKind:Get() or 0)+1]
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
    pendingAction=({"delete","pull_clear","pull2_clear","final_clear","reset"})[(ui.toolAction:Get() or 0)+1]
end)
local debugWidgets={ui.target,ui.recordKind,ui.recordButton,ui.exportButton,ui.exportText,
    ui.logExport,ui.logText,ui.more}
-- Latest eleven user-exported points, camps and final stands; Config takes precedence.
local spots = {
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
local s = {phase="IDLE",message="Ready"}
local d = {phase="IDLE",rows={},reason="Ready"}
local captured
local font
local held = {}
local visibleDebug
local debugMessage = "Point management ready. Select a numbered target before calibrating/deleting."
local storageStatus = "Storage not initialized"
local confirmation
local pullArmed
local mouseHeld=false
local Pull={} -- optional engine calls are feature-tested; no unverified attack callbacks
-- One-shot runs: snapshot held input at launch; only a NEW key/button press cancels.
-- Releasing the launch key or continuing to hold a launch modifier never cancels/restarts.
local QuickCancel={keys={},down={}}
function QuickCancel.capture()
    QuickCancel.keys={}; QuickCancel.down={}
    local seen={}
    local function add(code,name)
        if type(code)~="number" or code%1~=0 or code<0 or seen[code]
            or code==(Enum and Enum.ButtonCode and Enum.ButtonCode.KEY_NONE) then return end
        seen[code]=true
        QuickCancel.keys[#QuickCancel.keys+1]={code=code,name=name}
        local ok,value=pcall(Input.IsKeyDown,code,true)
        QuickCancel.down[code]=ok and value==true
    end
    for name,code in pairs((Enum and Enum.ButtonCode) or {}) do
        if type(name)=="string" and (name:match("^KEY_") or name:match("^MOUSE_"))
            and not name:match("COUNT") and not name:match("FIRST") and not name:match("LAST")
            and not name:match("INVALID") and not name:match("NONE") then add(code,name) end
    end
end
function QuickCancel.poll()
    local pressed
    for _,key in ipairs(QuickCancel.keys) do
        local ok,value=pcall(Input.IsKeyDown,key.code,true)
        local down=ok and value==true
        if down and not QuickCancel.down[key.code] and not pressed then pressed=key.name end
        QuickCancel.down[key.code]=down
    end
    return pressed
end
local function clonePoints(list)
    local out={}
    for i,spot in ipairs(list) do
        out[i]={pos=Vector(spot.pos.x,spot.pos.y,spot.pos.z),yaw=spot.yaw,
            pull=spot.pull and Vector(spot.pull.x,spot.pull.y,spot.pull.z) or nil,
            pull2=spot.pull2 and Vector(spot.pull2.x,spot.pull2.y,spot.pull2.z) or nil,
            final=spot.final and Vector(spot.final.x,spot.final.y,spot.final.z) or nil,
            route=spot.route or 0,enabled=spot.enabled~=false}
    end
    return out
end
local builtins=clonePoints(spots)
local function packPoints(list)
    local rows={"IWA6"}
    for _,spot in ipairs(list) do
        local anchor=spot.pull and string.format("%.6f,%.6f,%.6f",spot.pull.x,spot.pull.y,spot.pull.z) or "-,-,-"
        local second=spot.pull2 and string.format("%.6f,%.6f,%.6f",spot.pull2.x,spot.pull2.y,spot.pull2.z) or "-,-,-"
        local final=spot.final and string.format("%.6f,%.6f,%.6f",spot.final.x,spot.final.y,spot.final.z) or "-,-,-"
        rows[#rows+1]=string.format("%.6f,%.6f,%.6f,%.6f,%s,%s,%s,%s,%s",spot.pos.x,spot.pos.y,spot.pos.z,spot.yaw,anchor,second,final,spot.enabled==false and "0" or "1",tostring(spot.route or 0))
    end
    return table.concat(rows,";")
end
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function validXYZ(x,y,z)
    return finite(x) and finite(y) and finite(z) and math.abs(x)<=20000 and math.abs(y)<=20000 and math.abs(z)<=5000
end
local function unpackPoints(text)
    local version=text:sub(1,5)
    if version~="IWA1;" and version~="IWA2;" and version~="IWA3;" and version~="IWA4;" and version~="IWA5;" and version~="IWA6;" then return nil end
    local out={}
    for row in (text:sub(6)..";"):gmatch("(.-);") do
        local fields={}
        for value in (row..","):gmatch("(.-),") do fields[#fields+1]=value end
        local expected=({["IWA1;"]=4,["IWA2;"]=7,["IWA3;"]=13,["IWA4;"]=16,["IWA5;"]=17,["IWA6;"]=15})[version]
        if #fields~=expected then return nil end
        local x,y,z,yaw=tonumber(fields[1]),tonumber(fields[2]),tonumber(fields[3]),tonumber(fields[4])
        if not validXYZ(x,y,z) or not finite(yaw) then return nil end
        local spot={pos=Vector(x,y,z),yaw=yaw%360}
        for i,key in ipairs({"pull","pull2","final"}) do
            local offset=5+(i-1)*3
            if #fields>=offset+2 and not (fields[offset]=="-" and fields[offset+1]=="-" and fields[offset+2]=="-") then
                local ax,ay,az=tonumber(fields[offset]),tonumber(fields[offset+1]),tonumber(fields[offset+2])
                if not validXYZ(ax,ay,az) then return nil end
                spot[key]=Vector(ax,ay,az)
            end
        end
        -- Validate, but discard the retired IWA4/IWA5 item-target triple.
        if version=="IWA4;" or version=="IWA5;" then
            if not (fields[14]=="-" and fields[15]=="-" and fields[16]=="-")
                and not validXYZ(tonumber(fields[14]),tonumber(fields[15]),tonumber(fields[16])) then return nil end
        end
        local enabledIndex=version=="IWA5;" and 17 or (version=="IWA6;" and 14)
        if enabledIndex then
            if fields[enabledIndex]~="0" and fields[enabledIndex]~="1" then return nil end
            spot.enabled=fields[enabledIndex]=="1"
        end
        spot.route=version=="IWA6;" and tonumber(fields[15]) or 0
        if spot.route~=0 and spot.route~=1 and spot.route~=2 then return nil end
        if spot.route==2 then spot.route=0 end -- retired third route migrates to the default
        out[#out+1]=spot
        if #out>64 then return nil end
    end
    return #out>0 and out or nil
end
local function savePoints()
    local text=packPoints(spots)
    local ok,result=pcall(function()
        if not Config or not Config.WriteString or not Config.ReadString then return false end
        Config.WriteString("icewall_assist","points_v6",text)
        return Config.ReadString("icewall_assist","points_v6","")==text
    end)
    local saved=ok and result
    storageStatus=saved and "SAVED TO CONFIG" or "NOT SAVED: memory only; copy coordinates/log before reload"
    return saved
end
local function loadPoints()
    local ok,text=pcall(function()
        if not Config or not Config.ReadString then return nil end
        local value=Config.ReadString("icewall_assist","points_v6","")
        if value=="" then value=Config.ReadString("icewall_assist","points_v5","") end
        if value=="" then value=Config.ReadString("icewall_assist","points_v4","") end
        if value=="" then value=Config.ReadString("icewall_assist","points_v3","") end
        if value=="" then value=Config.ReadString("icewall_assist","points_v2","") end
        if value=="" then value=Config.ReadString("icewall_assist","points_v1","") end
        return value
    end)
    if not ok or text==nil then storageStatus="Config unavailable: memory-only mode"; return end
    if text=="" then storageStatus="Using 11 built-in spots; edits will be saved"; return end
    local loaded=unpackPoints(text)
    if loaded then spots=loaded; storageStatus="Loaded saved points from Config"
    else storageStatus="Invalid saved data; using built-ins (not overwritten)" end
end
local function time() return GameRules.GetGameTime() end
local function distance(a, b)
    local dx, dy = a.x - b.x, a.y - b.y
    return math.sqrt(dx * dx + dy * dy)
end
local function nearest(pos,enabledOnly)
    local best, dist
    for _, spot in ipairs(spots) do
        local d = distance(pos, spot.pos)
        if (not enabledOnly or spot.enabled~=false) and (not dist or d<dist) then best,dist=spot,d end
    end
    return best, dist
end
local function active() return s.phase ~= "IDLE" end
local function localHero()
    local me = Heroes.GetLocal()
    if me and NPC.GetUnitName(me) == "npc_dota_hero_invoker" then return me end
end
local function stop(me)
    s.navMove=nil
    if not me or not Entity.IsAlive(me) then return end
    local player = Players.GetLocal()
    if not player then return end
    local previous=Diagnostics.orderOrigin
    Diagnostics.orderOrigin="script_stop"
    Player.PrepareUnitOrders(player, Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,
        nil, Entity.GetAbsOrigin(me), nil,
        Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
        me, false, false, true, true, "iwa_stop_v327", false)
    Diagnostics.orderOrigin=previous
end
local function finish(message, issueStop, forceStop)
    Diagnostics.emit("FINISH","phase="..tostring(s.phase).." reason="..tostring(message))
    local me = s.hero
    -- Never interrupt an already dispatched cast with a STOP order.
    local canStop = issueStop and (s.phase ~= "CAST_WAIT" or forceStop)
    s.phase = "IDLE"
    s.hero, s.spot, s.pull = nil, nil, nil
    s.runStartedAt=nil
    s.wallDone, s.dual, s.firstTarget = nil, nil, nil
    s.firstPullEmpty=nil; s.wallCheckDone=nil; s.wallSkipped=nil
    s.castAbility=nil; s.castNextSample=nil; s.castOrdersSeen=0
    s.alacrity=nil;s.routeSteps=nil;s.routeAt=nil; s.finalAttackAt=nil; s.finalProjectile=nil; s.finalTarget=nil
    s.message = message
    if canStop then stop(me) end
end
local function facingError(me, spot)
    local rotation = Entity.GetRotation(me)
    if not rotation then return nil end
    local forward = rotation:GetForward()
    if not forward then return nil end
    local length = math.sqrt(forward.x * forward.x + forward.y * forward.y)
    if length < 0.0001 then return nil end
    local rad = spot.yaw * math.pi / 180
    local dot = (forward.x * math.cos(rad) + forward.y * math.sin(rad)) / length
    return math.acos(math.max(-1, math.min(1, dot))) * 180 / math.pi
end
local function iceWall(me)
    local ab = NPC.GetAbility(me, "invoker_ice_wall")
    if not ab or Ability.GetLevel(ab) < 1 or Ability.IsHidden(ab) then
        return nil, "Ice Wall not invoked: invoke it first"
    end
    if not Ability.IsCastable(ab, NPC.GetMana(me)) then
        return nil, "Ice Wall unavailable (cooldown / mana / state)"
    end
    return ab
end
local function blocked(me)
    return NPC.IsStunned(me) or NPC.IsSilenced(me) or NPC.IsChannellingAbility(me)
end
local function move(me, pos, now)
    if now < (s.nextOrder or 0) then return end
    s.nextOrder = now + 0.15
    Pull.moveStable(me,pos,now,"position")
end
local function settle(me, now)
    stop(me)
    s.phase = "SETTLE"
    s.settleAt = now
    s.stableAt = nil
end
local function beginTurn(me, pos, angle, now)
    local rad = s.spot.yaw * math.pi / 180
    s.turnPoint = Vector(pos.x + math.cos(rad) * C.turnDistance,
        pos.y + math.sin(rad) * C.turnDistance, pos.z)
    s.phase = "TURN"
    s.turnAt, s.turnProgressAt, s.lastTurnError = now, now, angle
    s.turnGraceUntil = now + C.turnGraceMs / 1000
    s.turnBestGap=C.turnDistance
    Diagnostics.emit("TURN_MOVE","distance="..C.turnDistance.."; cast on endpoint arrival, no facing-angle check")
    -- Commit to ONE fixed target. Rebuilding it every tick can reset turn/path processing.
    NPC.MoveTo(me, s.turnPoint)
end
local function correctPosition(me, dist, now)
    s.retries = s.retries + 1
    if s.retries > 3 then finish("Stopped: alignment failed after 3 corrections", true); return end
    s.phase, s.bestDistance, s.progressAt, s.nextOrder = "MOVE", dist, now, 0
    s.stableAt = nil
end
local function start(me, now, forcedSpot)
    Diagnostics.emit("START_REQUEST","enabled="..tostring(ui.enabled:Get()).." autoPull="..tostring(ui.autoPull:Get()).." hero="..tostring(me~=nil))
    if not me or not Entity.IsAlive(me) then
        s.message = "A living local Invoker is required"
        return
    end
    if blocked(me) then s.message = "Cannot start: stunned, silenced or channeling"; return end
    local ab, reason = iceWall(me)
    if not ab then s.message = reason; return end
    local spot=forcedSpot
    local dist=spot and distance(Entity.GetAbsOrigin(me),spot.pos)
    if not spot then s.message="No enabled Ice Wall spots"; return end
    if spot.enabled==false then s.message="This spot is disabled"; return end
    if dist>C.range then
        s.message="TOO FAR";Diagnostics.emit("START_BLOCKED",string.format("TOO FAR distance=%.1f limit=%d",dist,C.range));return
    end
    local index=0
    for i,v in ipairs(spots) do if v==spot then index=i;break end end
    Diagnostics.emit("SPOT_SELECTED",string.format("spot=%d heroXYZ=%s spotXYZ=%s yaw=%.4f distance=%.1f anchor=%s autoPull=%s",
        index,Diagnostics.pos(Entity.GetAbsOrigin(me)),Diagnostics.pos(spot.pos),spot.yaw,dist,Diagnostics.pos(spot.pull),tostring(ui.autoPull:Get())))
    if ui.autoPull:Get() and spot.pull2 and not spot.final then
        s.message="Pull2 needs a Final Stand point; record it first"
        Diagnostics.emit("BLOCKED",s.message); return
    end
    QuickCancel.capture()
    Diagnostics.emit("ONE_SHOT","Input latched at launch; key release does not stop; new key/button cancels")
    s.navMove=nil;s.motionWatch=nil
    s.hero, s.spot = me, spot
    s.runStartedAt=now -- whole-run clock; phase timeouts may reset s.startedAt
    s.firstPullEmpty=false; s.wallCheckDone=false; s.wallSkipped=false
    s.wallDone=false; s.dual=ui.autoPull:Get() and spot.pull2~=nil; s.firstTarget=nil
    s.phase, s.message = "MOVE", "Moving to locked spot"
    s.startedAt, s.nextOrder = now, 0
    s.retries, s.stableAt = 0, nil
    s.turnGraceUntil, s.turnPoint = nil, nil
    s.progressAt, s.bestDistance = now, dist
    s.lastTurnError, s.turnProgressAt = nil, now
    if ui.autoPull:Get() then
        s.routeSteps=spot.route==1 and {1,2,"wall","final"} or {1,"wall",2,"final"}
        s.routeAt=0;s.routeTargets=0;s.pulledTargets={};s.routeConfigured=(spot.pull and 1 or 0)+(spot.pull2 and 1 or 0)
        Pull.nextRoute(me,now)
    end
end
function Pull.castWall(me,ab,now)
    -- The short move has reached its endpoint. Do NOT enqueue a STOP here:
    -- execute_fast orders may be inserted ahead of an already queued fast STOP.
    -- Casting itself replaces any remaining movement; a late STOP can cancel its cast point.
    s.castAt, s.castCooldown = now, Ability.GetCooldown(ab)
    s.castAbility=ab; s.castNextSample=now; s.castOrdersSeen=0
    s.phase="CAST_WAIT"; s.message="Cast API submitted; not yet confirmed"
    Diagnostics.emit("WALL_CAST","short-turn endpoint reached; no facing validation; no post-turn settle delay; NO_PRECAST_STOP"
        .." ability="..tostring(Pull.call(Ability.GetName,ab)).." index="..tostring(Pull.call(Entity.GetIndex,ab)))
    Pull.castSample(me,ab,now)
    local previous=Diagnostics.orderOrigin
    Diagnostics.orderOrigin="icewall_cast"
    local ok,result=pcall(Ability.CastNoTarget,ab,false,true,true,"iwa_wall_v327")
    Diagnostics.orderOrigin=previous
    Diagnostics.emit("WALL_CAST_RETURN","pcall="..tostring(ok).." result="..tostring(result).."; NOT proof of execution")
    if not ok or result==false then finish("Ice Wall cast API failed; inspect log",false) end
end
function Pull.castSample(me,ab,now)
    if now<(s.castNextSample or 0) then return end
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
    local range=Pull.call(NPC.GetAttackRange,me) or 600
    local bonus=Pull.call(NPC.GetAttackRangeBonus,me) or 0
    local list=Pull.call(NPCs and NPCs.GetAll)
    local best,gap
    if type(list)=="table" then
        for _,ent in pairs(list) do
            if Pull.neutral(ent) then
                local pos=Pull.call(Entity.GetAbsOrigin,ent)
                local d=pos and distance(pos,heroPos)
                if d and d<=range+bonus and (not gap or d<gap) then best,gap=ent,d end
            end
        end
    end
    return best
end
function Pull.startFinalAttack(me,now)
    local order=Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE
    local player=Players.GetLocal()
    if not order or not player then finish("Final reached; attack-move API unavailable",true); return end
    local pos=Entity.GetAbsOrigin(me)
    local target=Pull.finalAttackTarget(me)
    local toward=target and Entity.GetAbsOrigin(target) or s.spot.pull2 or s.spot.pull
    local dx,dy=toward and toward.x-pos.x or 1,toward and toward.y-pos.y or 0
    local len=math.sqrt(dx*dx+dy*dy)
    if len<1 then dx,dy,len=1,0,1 end
    -- A-ground exactly on the current stand point can be a no-op; use a small
    -- nonzero direction, limited to 40 units rather than walking into the camp.
    local goal=Vector(pos.x+dx/len*40,pos.y+dy/len*40,pos.z)
    s.phase="FINAL_ATTACK_WAIT"; s.finalAttackAt=now; s.finalProjectile=false; s.finalTarget=target
    s.finalFallback=false; s.castOrdersSeen=0
    local previous=Diagnostics.orderOrigin; Diagnostics.orderOrigin="final_attack_move"
    local ok,result=pcall(Player.PrepareUnitOrders,player,order,nil,goal,nil,
        Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,me,
        false,false,true,true,"iwa_final_attack_v327",false)
    Diagnostics.orderOrigin=previous
    Diagnostics.emit("FINAL_ATTACK_MOVE","goal="..Diagnostics.pos(goal).." offset=40 pcall="..tostring(ok).." result="..tostring(result).."; awaiting attack state")
    if not ok or result==false then finish("Final attack-move API failed",false) end
end
function Pull.finalAttackTick(me,now)
    if s.finalProjectile then finish("Final attack projectile observed; route complete",false); return end
    local age=now-s.finalAttackAt
    local attacking=Pull.call(NPC.IsAttacking,me)
    if age>=0.15 and attacking==true then
        Diagnostics.emit("FINAL_ATTACK_STATE","hero attacking; leaving order active")
        finish("Final hero attacking; route complete",false); return
    end
    if age>=0.18 and not s.finalFallback then
        s.finalFallback=true
        local target=Pull.finalAttackTarget(me)
        if target then
            s.finalTarget=target
            local player=Players.GetLocal()
            local previous=Diagnostics.orderOrigin; Diagnostics.orderOrigin="final_attack_target_fallback"
            local ok,result
            if type(Player.AttackTarget)=="function" then
                ok,result=pcall(Player.AttackTarget,player,me,target,false,true,true,"iwa_final_target_v327",false)
            else
                ok,result=pcall(Player.PrepareUnitOrders,player,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,
                    target,Entity.GetAbsOrigin(target),nil,Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,
                    me,false,false,true,true,"iwa_final_target_v327",false)
            end
            Diagnostics.orderOrigin=previous
            Diagnostics.emit("FINAL_ATTACK_FALLBACK","nearby visible neutral, within attack range; pcall="..tostring(ok).." result="..tostring(result))
        else Diagnostics.emit("FINAL_ATTACK_STATE","no visible attackable neutral in range; attack-move left active") end
    end
    if age>=0.8 then finish("Final attack order left active; no projectile observed yet",false) end
end
-- Final: invoke Wex-Wex-Exort if necessary, self-cast Alacrity, then A-ground.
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
    if blocked(me) then finish("Alacrity interrupted by hero state",true);return end
    if now-a.at>4 then Pull.alacritySkip(me,now,"bounded invoke/cast timeout");return end
    local ab=Pull.call(NPC.GetAbility,me,"invoker_alacrity")
    local level=ab and Pull.call(Ability.GetLevel,ab) or 0
    local shown=ab and type(level)=="number" and level>0 and Pull.call(Ability.IsHidden,ab)==false
    if a.cast then
        local cd=Pull.call(Ability.GetCooldown,ab)
        local buff=Pull.call(NPC.HasModifier,me,"modifier_invoker_alacrity")
        if buff==true or (type(cd)=="number" and cd>a.cd+0.05) then
            Diagnostics.emit("ALACRITY_CONFIRMED","self buff/cooldown observed")
            s.alacrity=nil;Pull.startFinalAttack(me,now)
        elseif now-a.castAt>1 then Pull.alacritySkip(me,now,"self cast not confirmed") end
        return
    end
    if shown then
        if Pull.call(Ability.IsCastable,ab,NPC.GetMana(me))~=true then Pull.alacritySkip(me,now,"Alacrity not ready");return end
        a.cd=Pull.call(Ability.GetCooldown,ab) or 0;a.cast=true;a.castAt=now
        local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin="alacrity_self_cast"
        local ok,result=pcall(Ability.CastTarget,ab,me,false,true,false,"iwa_alacrity_v327")
        Diagnostics.orderOrigin=previous
        Diagnostics.emit("ALACRITY_SELF_CAST","submitted; waiting for confirmation")
        if not ok or result==false then Pull.alacritySkip(me,now,"self cast API failed") end
        return
    end
    if now<a.next then return end
    if a.step>4 then
        if now-a.next>0.8 then Pull.alacritySkip(me,now,"Invoke did not expose Alacrity") end
        return
    end
    local wex=Pull.call(NPC.GetAbility,me,"invoker_wex")
    local exort=Pull.call(NPC.GetAbility,me,"invoker_exort")
    local invoke=Pull.call(NPC.GetAbility,me,"invoker_invoke")
    local wl=wex and Pull.call(Ability.GetLevel,wex) or 0
    local el=exort and Pull.call(Ability.GetLevel,exort) or 0
    if type(wl)~="number" or wl<1 or type(el)~="number" or el<1 or not invoke
        or Pull.call(Ability.IsCastable,invoke,NPC.GetMana(me))~=true then
        Pull.alacritySkip(me,now,"Wex/Exort unlearned or Invoke unavailable");return
    end
    if a.step<=4 then
        local cast=a.step<=2 and wex or (a.step==3 and exort or invoke)
        -- Separate orders avoid execute_fast reversing the required orb sequence.
        local previous=Diagnostics.orderOrigin;Diagnostics.orderOrigin="alacrity_orb_invoke"
        local ok,result=pcall(Ability.CastNoTarget,cast,false,true,false,"iwa_alacrity_invoke_v327")
        Diagnostics.orderOrigin=previous
        if not ok or result==false then Pull.alacritySkip(me,now,"orb/Invoke API failed");return end
        a.step=a.step+1;a.next=now+0.08
        if a.step==5 then Diagnostics.emit("ALACRITY_INVOKE","Wex Wex Exort Invoke submitted") end
    elseif now-a.next>0.8 then Pull.alacritySkip(me,now,"Invoke did not expose Alacrity") end
end
function Pull.finalTick(me,now)
    local goal=s.spot.final
    if not goal then finish("Missing final stand point",true); return end
    local gap=distance(Entity.GetAbsOrigin(me),goal)
    s.message=string.format("FINAL_MOVE | distance %.1f",gap)
    if gap<=20 then
        Pull.afterFinal(me,now)
        return
    end
    if gap<s.bestDistance-8 then s.bestDistance=gap; s.progressAt=now end
    if Pull.motionStalled(s,me,now,4) then finish("Final stand move stuck",true); return end
    move(me,goal,now)
end
local function autoTick()
    local now = time()
    if not active() then return end
    local me = localHero()
    if not me or me ~= s.hero or not Entity.IsAlive(me) then finish("Cancelled: hero unavailable", false); return end
    if now < s.startedAt or now - s.startedAt > C.timeout then finish("Stopped: total timeout", true); return end

    if s.phase == "CAST_WAIT" then
        local ab = s.castAbility or NPC.GetAbility(me, "invoker_ice_wall")
        Pull.castSample(me,ab,now)
        -- A cooldown increase confirms use; merely entering ability phase does not.
        if ab and Ability.GetCooldown(ab) > s.castCooldown + 0.05 then
            Diagnostics.emit("WALL_CONFIRMED","cooldown increased")
            s.wallDone=true
            if ui.autoPull:Get() and s.routeSteps then Pull.nextRoute(me,now)
            else finish("Ice Wall cast confirmed",false) end
        elseif now - s.castAt > 2.5 then
            finish("Cast not confirmed; no automatic retry", false)
        end
        return
    end
    if s.phase=="ALACRITY_WAIT" then Pull.alacrityTick(me,now); return end
    if s.phase=="FINAL_ATTACK_WAIT" then Pull.finalAttackTick(me,now); return end
    if blocked(me) then finish("Stopped: stunned, silenced or channeling", true); return end
    if s.wallDone and not ui.autoPull:Get() then finish("Post-wall pull cancelled",true); return end
    if s.phase=="FINAL_MOVE" then Pull.finalTick(me,now); return end
    local ab,reason
    if not s.wallDone then
        ab,reason=iceWall(me)
        if not ab then finish(reason,true); return end
    end
    if s.phase=="PULL_SEARCH" or s.phase=="PULL_APPROACH" or s.phase=="PULL_ATTACK" then
        Pull.tick(me,now)
        -- Once the projectile is confirmed, run normal positioning in THIS update.
        if s.phase=="FINAL_MOVE" then Pull.finalTick(me,now); return end
        if not active() or s.phase~="MOVE" then return end
    end
    local pos = Entity.GetAbsOrigin(me)
    local dist = distance(pos, s.spot.pos)
    -- Facing is diagnostic only in this experimental endpoint-based version.
    local angle = Pull.call(facingError,me,s.spot)
    local posOK = dist <= C.position
    s.message = string.format("%s | distance %.0f | angle=%s (not checked)",s.phase,dist,tostring(angle))

    if s.phase == "MOVE" then
        -- Do NOT stop at the outer casting radius: leave room for turning drift.
        local innerRadius = math.min(20, C.position * 0.35)
        -- Always reach the spot first, then perform the fixed short turn movement.
        if dist <= innerRadius then
            stop(me)
            s.phase="ARRIVAL_WAIT"; s.arrivalAt=now
            Diagnostics.emit("ARRIVAL_WAIT","stopped at Ice Wall point; wait="..C.arrivalWaitMs.."ms before turn/cast")
        else
            if dist < s.bestDistance - 8 then s.bestDistance, s.progressAt = dist, now end
            if Pull.motionStalled(s,me,now,4) then finish("Stopped: no movement for 4 seconds", true); return end
            move(me, s.spot.pos, now)
        end
    elseif s.phase == "ARRIVAL_WAIT" then
        if now-s.arrivalAt<C.arrivalWaitMs/1000 then return end
        -- Re-read position after the brief stop; facing does not gate this test version.
        Diagnostics.emit("ARRIVAL_READY",string.format("waited=%.3f",now-s.arrivalAt))
        if not posOK then correctPosition(me,dist,now)
        elseif Pull.quickCheck2(me,now) then return
        else beginTurn(me,pos,angle,now) end
    elseif s.phase == "TURN" then
        if not s.turnPoint then finish("Turn endpoint missing",true); return end
        local gap=distance(pos,s.turnPoint)
        if not posOK then finish("Stopped: short turn left safe casting position",true); return end
        if gap<=C.turnArrival then
            Diagnostics.emit("TURN_ARRIVED",string.format("remaining=%.2f; cast without facing validation",gap))
            Pull.castWall(me,ab,now); return
        end
        if gap<(s.turnBestGap or C.turnDistance)-1 then
            s.turnBestGap=gap; s.turnProgressAt=now
        end
        if now-s.turnProgressAt>2.5 or now-s.turnAt>4 then
            finish("Stopped: short turn endpoint not reached",true); return
        end
        -- One fixed move target; no repeated orders or angle gate.
    end
end

local function wrap(a) return (a+180)%360-180 end
local function atan2(y,x)
    if math.atan2 then return math.atan2(y,x) end
    if x>0 then return math.atan(y/x) end
    if x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) end
    if y>0 then return math.pi/2 end
    if y<0 then return -math.pi/2 end
    return 0
end
local function log(text)
    Diagnostics.emit("EVENT",text)
end
-- Pull controller: approach -> one direct attack -> observed local attack projectile -> MOVE.
-- OnProjectile only latches evidence; OnUpdate handles cancellation before acting on it.
-- Do not use IsAttacking/animation start: moving then can cancel the attack windup.
function Pull.call(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b=pcall(fn,...)
    if ok then return a,b end
    return nil
end
-- Reuse an executing move instead of restarting it every control tick.
-- No tower avoidance and no path solver: the game still routes to the stable goal.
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
-- Progress is actual displacement, not monotonically decreasing straight-line gap.
-- This permits legitimate detours; existing phase/run timeouts still bound loops.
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
    return code and Pull.call(Input and Input.IsKeyDown,code,true) or false
end
function Pull.visible(ent)
    local dormant=Pull.call(Entity and Entity.IsDormant,ent)
    if dormant==true then return false end
    local visible=Pull.call(NPC and NPC.IsVisible,ent)
    if visible==false then return false end
    return dormant==false or visible==true
end
-- State checks are optional on older framework builds; unknown is logged, not guessed.
function Pull.state(ent,name)
    local code=Enum and Enum.ModifierState and Enum.ModifierState["MODIFIER_STATE_"..name]
    if code==nil then return nil end
    return Pull.call(NPC and NPC.HasState,ent,code)
end
function Pull.blocked(ent)
    if Pull.call(NPC and NPC.IsWaitingToSpawn,ent)==true then return "waiting_to_spawn" end
    for _,name in ipairs({"INVULNERABLE","ATTACK_IMMUNE","UNSELECTABLE","OUT_OF_GAME"}) do
        if Pull.state(ent,name)==true then return name end
    end
    return nil
end
function Pull.describe(ent)
    if not ent then return "nil" end
    local parts={"index="..tostring(Pull.call(Entity.GetIndex,ent)),
        "name="..tostring(Pull.call(NPC.GetUnitName,ent)),
        "waiting="..tostring(Pull.call(NPC and NPC.IsWaitingToSpawn,ent)),
        "activity="..tostring(Pull.call(NPC and NPC.GetActivity,ent))}
    for _,name in ipairs({"INVULNERABLE","ATTACK_IMMUNE","UNSELECTABLE","OUT_OF_GAME","DISARMED","STUNNED","COMMAND_RESTRICTED"}) do
        parts[#parts+1]=name.."="..tostring(Pull.state(ent,name))
    end
    return table.concat(parts," ")
end
function Pull.neutral(ent)
    if not ent or not Pull.call(Entity and Entity.IsAlive,ent) or not Pull.visible(ent) then return false end
    local name=Pull.call(NPC and NPC.GetUnitName,ent)
    -- Do not attack lane creeps, Roshan, wards or player units.
    if type(name)~="string" or not name:match("^npc_dota_neutral_") then return false end
    local team=Pull.call(Entity and Entity.GetTeamNum,ent)
    return team==4 and Pull.blocked(ent)==nil
end
function Pull.issueAttack(me,now,pos,hp,retry)
    local p=s.pull
    local player=Players.GetLocal()
    if not p or not player then finish("Pull attack: local player unavailable",true); return end
    if not retry then
        p.hp=hp; p.damaged=false; p.start=Vector(pos.x,pos.y,pos.z)
        p.x,p.y,p.at=pos.x,pos.y,now
        p.projectileFired=false; p.attackIssuedAt=now; p.attackRetried=false
    end
    s.phase="PULL_ATTACK"
    local path=type(Player.AttackTarget)=="function" and "AttackTarget" or "PrepareUnitOrders"
    Diagnostics.emit("ATTACK_SUBMIT","path="..path.." queue=false callback=true execute_fast=true force_minimap=false identifier=iwa_pull_attack_v327"
        .." hp="..tostring(hp).." targetXYZ="..Diagnostics.pos(pos).." heroXYZ="..Diagnostics.pos(Entity.GetAbsOrigin(me)))
    Diagnostics.emit("ATTACK_HERO_STATE",Pull.describe(me))
    Diagnostics.emit("ATTACK_TARGET_STATE",Pull.describe(p.target))
    local previous=Diagnostics.orderOrigin
    Diagnostics.orderOrigin="explicit_pull_attack"
    -- Current documented signatures: force a direct entity attack, not a minimap order.
    -- One bounded retry is allowed only if the attack failed to enter its windup.
    local ok,result
    if path=="AttackTarget" then
        ok,result=pcall(Player.AttackTarget,player,me,p.target,false,true,true,"iwa_pull_attack_v327",false)
    else
        ok,result=pcall(Player.PrepareUnitOrders,player,
            Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,p.target,pos,nil,
            Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY,me,
            false,false,true,true,"iwa_pull_attack_v327",false)
    end
    Diagnostics.orderOrigin=previous
    Diagnostics.emit("ATTACK_RETURN","path="..path.." pcall="..tostring(ok).." result="..tostring(result).."; return is NOT engine acceptance")
    if not ok or result==false then finish("Auto Pull: attack API failed; inspect log",true); return end
    s.message="Attack sent; waiting for our attack projectile to launch"
end
function Pull.approach(me,now)
    local p=s.pull
    local pos=Pull.call(Entity.GetAbsOrigin,p.target)
    local heroPos=Entity.GetAbsOrigin(me)
    local hp=Pull.call(Entity.GetHealth,p.target)
    local range=Pull.call(NPC and NPC.GetAttackRange,me)
    if not pos or type(hp)~="number" or type(range)~="number" or range<1 then
        finish("Pull approach: target data or attack range unavailable",true); return
    end
    local gap=distance(pos,heroPos)
    local desired=math.max(1,range-75)
    local attackGate=math.max(1,range-40)
    -- Separate arrival gate from move goal: avoid floating-point / path-stop boundary stalls.
    if gap<=attackGate then
        Diagnostics.emit("APPROACH_READY",string.format("distance=%.1f attackRange=%.1f; submitting one attack",gap,range))
        Pull.issueAttack(me,now,pos,hp); return
    end
    if gap<p.bestGap-10 then p.bestGap=gap; p.approachProgress=now end
    if Pull.motionStalled(p,me,now,3) then
        finish("Pull approach stuck: not getting closer to neutral",true); return
    end
    if now<p.nextApproach then return end
    -- NPC.MoveTo is already used by the working Ice Wall positioning controller.
    local dx,dy=(pos.x-heroPos.x)/gap,(pos.y-heroPos.y)/gap
    local travel=gap-desired
    if not p.approachGoal or not p.approachTargetPos or distance(pos,p.approachTargetPos)>80
        or distance(heroPos,p.approachGoal)<=20 then
        p.approachGoal=Vector(heroPos.x+dx*travel,heroPos.y+dy*travel,heroPos.z)
        p.approachTargetPos=Vector(pos.x,pos.y,pos.z)
    end
    local goal=p.approachGoal
    if World and type(World.GetGroundZ)=="function" then
        local z=Pull.call(World.GetGroundZ,goal.x,goal.y)
        if type(z)=="number" and z==z and math.abs(z)<5000 then goal=Vector(goal.x,goal.y,z) end
    end
    p.nextApproach=now+0.5
    local ok,result,issued=Pull.moveStable(me,goal,now,"pull_approach")
    if issued then Diagnostics.emit("APPROACH_MOVE",string.format("distance=%.1f desired=%.1f goal=%s pcall=%s result=%s",
        gap,desired,Diagnostics.pos(goal),tostring(ok),tostring(result))) end
    if not ok or result==false then finish("Pull approach move rejected",true) end
end
-- A hidden/empty camp is searched by walking the hero to the recorded location.
-- Only currently visible and attackable neutrals can become attack targets.
function Pull.nextRoute(me,now)
    s.routeAt=s.routeAt+1
    local step=s.routeSteps[s.routeAt]
    s.pull=nil;s.nextOrder=0;s.navMove=nil;s.motionWatch=nil;s.startedAt=now
    if type(step)=="number" then Pull.begin(me,s.spot,now,step);return end
    if step=="wall" then
        s.wallCheckDone=false;s.phase="MOVE"
        s.bestDistance=distance(Entity.GetAbsOrigin(me),s.spot.pos);s.progressAt=now
        return
    end
    if step=="final" then
        if not s.spot.final then finish("No Final Stand recorded",false);return end
        s.phase="FINAL_MOVE";s.bestDistance=distance(Entity.GetAbsOrigin(me),s.spot.final);s.progressAt=now
        Pull.finalTick(me,now);return
    end
    finish("Route complete",false)
end
function Pull.advance(me,now,stage,reason)
    Diagnostics.emit("PULL_ADVANCE","stage="..tostring(stage).." reason="..reason)
    if reason=="attack projectile launched" then s.routeTargets=(s.routeTargets or 0)+1 end
    Pull.nextRoute(me,now)
end
function Pull.findTarget(me,anchor,stage,verbose,ignoreHeroLimit)
    local list=Pull.call(NPCs.GetAll)
    if type(list)~="table" then finish("Auto Pull: cannot enumerate neutrals",true); return nil end
    local target,best
    local myPos=Entity.GetAbsOrigin(me)
    local counts={total=0,named=0,visible=0,eligible=0,inRadius=0,inHeroRange=0}
    local samples={}
    for _,ent in pairs(list) do
        counts.total=counts.total+1
        local name=Pull.call(NPC and NPC.GetUnitName,ent)
        local seen=Pull.visible(ent)
        -- Do not use stale hidden unit positions to select or navigate to a target.
        local pos=seen and Pull.call(Entity.GetAbsOrigin,ent) or nil
        local delta=pos and distance(pos,anchor)
        local heroDistance=pos and distance(pos,myPos)
        local named=type(name)=="string" and name:match("^npc_dota_neutral_")~=nil
        local eligible=Pull.neutral(ent) and not (s.pulledTargets and s.pulledTargets[ent])
        if named then counts.named=counts.named+1 end
        if named and seen then counts.visible=counts.visible+1 end
        if eligible then counts.eligible=counts.eligible+1 end
        if delta and delta<=C.pullRadius then
            if eligible then counts.inRadius=counts.inRadius+1 end
            if eligible and (ignoreHeroLimit or heroDistance<=C.pullMaxRange) then
                counts.inHeroRange=counts.inHeroRange+1
                if not best or delta<best then target,best=ent,delta end
            end
        end
        -- Show nearest candidates even when name/team/visibility filtering rejects them.
        if delta and delta<=1000 and type(name)=="string" then
            samples[#samples+1]={dist=delta,text=string.format("name=%s team=%s alive=%s visible=%s eligible=%s campDist=%.1f heroDist=%.1f xyz=%s",
                name,tostring(Pull.call(Entity.GetTeamNum,ent)),tostring(Pull.call(Entity.IsAlive,ent)),tostring(seen),tostring(eligible),
                delta,heroDistance,Diagnostics.pos(pos)).." blocked="..tostring(Pull.blocked(ent)).." index="..tostring(Pull.call(Entity.GetIndex,ent))}
        end
    end
    if verbose then
    Diagnostics.emit("PULL_SCAN",string.format("all=%d neutralName=%d visibleNeutral=%d eligible=%d withinCamp=%d withinHero=%d campRadius=%d maxHeroDistance=%d",
        counts.total,counts.named,counts.visible,counts.eligible,counts.inRadius,counts.inHeroRange,C.pullRadius,C.pullMaxRange))
    table.sort(samples,function(a,b) return a.dist<b.dist end)
    for i=1,math.min(#samples,12) do Diagnostics.emit("PULL_CANDIDATE",samples[i].text) end
    end
    return target
end
function Pull.lockTarget(me,target,stage,now)
    local hp=Pull.call(Entity.GetHealth,target)
    if type(hp)~="number" then finish("Auto Pull: cannot read neutral HP for confirmation",true); return end
    local player=Players.GetLocal()
    if not player then finish("Auto Pull: no local player",true); return end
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
        Pull.advance(me,now,stage,"camp not recorded; skip optional pull"); return
    end
    if not NPCs or type(NPCs.GetAll)~="function" then finish("Auto Pull: NPCs.GetAll unavailable",true); return end
    if not Player or type(Player.PrepareUnitOrders)~="function" or not Enum or not Enum.UnitOrder
        or not Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET then
        finish("Auto Pull: explicit attack order API unavailable",true); return
    end
    local myPos=Entity.GetAbsOrigin(me)
    s.phase="PULL_SEARCH"; s.startedAt=now
    s.pull={stage=stage,anchor=Vector(anchor.x,anchor.y,anchor.z),startedAt=now,
        bestSearchGap=distance(myPos,anchor),searchProgressAt=now,nextSearchMove=0,
        nextScan=0,nextScanLog=0,ordersSeen=0}
    Diagnostics.emit("PULL_SEARCH_BEGIN","stage="..stage.." recordedCamp="..Diagnostics.pos(anchor).."; walk for normal vision if no visible target")
    Pull.search(me,now)
end
-- Require vision over the camp center and its nearby spawn area before calling it empty.
function Pull.campVisible(anchor)
    if not FogOfWar or type(FogOfWar.IsPointVisible)~="function" then return nil end
    for _,offset in ipairs({{0,0},{180,0},{-180,0},{0,180},{0,-180}}) do
        local value=Pull.call(FogOfWar.IsPointVisible,Vector(anchor.x+offset[1],anchor.y+offset[2],anchor.z))
        if value==false then return false elseif value~=true then return nil end
    end
    return true
end
function Pull.quickCheck2(me,now)
    if s.wallCheckDone or not s.routeSteps then return false end
    s.wallCheckDone=true
    if (s.routeTargets or 0)>0 or (s.routeConfigured or 0)==0 then return false end
    -- Camps already pulled were empty. Check any post-wall camp here, without fog veto.
    for i=s.routeAt+1,#s.routeSteps do
        local stage=s.routeSteps[i]
        local anchor=stage==1 and s.spot.pull or (stage==2 and s.spot.pull2 or nil)
        if anchor then
            local target=Pull.findTarget(me,anchor,stage,true,true)
            if not active() then return true end
            if target then return false end
        end
    end
    Diagnostics.emit("EMPTY_ROUTE_END","all configured camps empty; no wall or Final")
    finish("All camps empty; ended without Ice Wall or final movement",true);return true
end
function Pull.search(me,now)
    local p=s.pull
    if not p then return end
    if now-p.startedAt>C.searchTimeout then finish("Camp search timed out before verification; stopped",true); return end
    if now>=p.nextScan then
        p.nextScan=now+0.10
        local verbose=now>=p.nextScanLog
        if verbose then p.nextScanLog=now+1 end
        local target=Pull.findTarget(me,p.anchor,p.stage,verbose)
        if s.phase~="PULL_SEARCH" then return end
        if target then Pull.lockTarget(me,target,p.stage,now); return end
    end
    local heroPos=Entity.GetAbsOrigin(me)
    local gap=distance(heroPos,p.anchor)
    local visible=Pull.campVisible(p.anchor)
    local closeLimit=visible==false and C.searchMin or C.searchArrival
    s.message=string.format("PULL_SEARCH%d | camp distance %.0f | vision=%s",p.stage,gap,tostring(visible))
    -- Stop immediately when the camp is visible, even if much farther than 500.
    -- Never walk to camp center: hidden terrain probing is capped at 350 distance.
    if visible==true or gap<=closeLimit+5 then
        if not p.visionReadyAt then
            stop(me); p.visionReadyAt=now+C.searchWait
            Diagnostics.emit("CAMP_VISION_WAIT","stage="..p.stage.." distance="..string.format("%.1f",gap).." vision="..tostring(visible))
        end
        if now>=p.visionReadyAt then
            local target=Pull.findTarget(me,p.anchor,p.stage,true)
            if s.phase~="PULL_SEARCH" then return end
            if target then Pull.lockTarget(me,target,p.stage,now); return end
            -- A completed bounded probe with no valid target is a skipped/empty
            -- Pull1 for route decisions; do not lose this flag to a fog-grid test.
            if p.stage==1 then s.firstPullEmpty=true end
            Diagnostics.emit("PULL_EMPTY","stage="..p.stage.." no attackable target after completed short probe; firstPullEmpty="..tostring(s.firstPullEmpty))
            if s.routeConfigured==1 and (s.routeTargets or 0)==0 then
                Diagnostics.emit("EMPTY_ROUTE_END","single configured camp empty; end immediately")
                finish("All camps empty; ended without Ice Wall or final movement",true); return
            end
            Pull.advance(me,now,p.stage,"no target after completed short probe")
        end
        return
    end
    p.visionReadyAt=nil
    if gap<p.bestSearchGap-8 then p.bestSearchGap=gap; p.searchProgressAt=now end
    if Pull.motionStalled(p,me,now,4) then finish("Camp search blocked: cannot reach vision position",true); return end
    if now>=p.nextSearchMove then
        p.nextSearchMove=now+0.25
        if not p.searchGoal or (p.searchStopGap==C.searchArrival and distance(heroPos,p.searchGoal)<=20) then
            local stopGap=p.searchGoal and C.searchMin or (gap>C.searchArrival+10 and C.searchArrival or C.searchMin)
            local travel=math.max(0,gap-stopGap)
            p.searchGoal=Vector(heroPos.x+(p.anchor.x-heroPos.x)/gap*travel,heroPos.y+(p.anchor.y-heroPos.y)/gap*travel,p.anchor.z)
            p.searchStopGap=stopGap
        end
        local ok,result,issued=Pull.moveStable(me,p.searchGoal,now,"camp_vision")
        if issued then Diagnostics.emit("CAMP_VISION_MOVE","stage="..p.stage.." distance="..string.format("%.1f",gap).." stopGap="..p.searchStopGap.." pcall="..tostring(ok)) end
        if not ok or result==false then finish("Camp vision movement API failed",true) end
    end
end
function Pull.tick(me,now)
    local p=s.pull
    if not p or not ui.autoPull:Get() then finish("Auto Pull cancelled",true); return end
    if s.phase=="PULL_SEARCH" then Pull.search(me,now); return end
    if s.phase=="PULL_ATTACK" and p.projectileFired then
        Diagnostics.emit("PULL_CONFIRMED","our attack projectile launched; no HP/chase wait; delay="
            ..string.format("%.3f",now-(p.projectileAt or now)).." stage="..tostring(p.stage))
        s.pulledTargets=s.pulledTargets or {};s.pulledTargets[p.target]=true
        Pull.advance(me,now,p.stage,"attack projectile launched")
        return
    end
    if now-p.startedAt>C.pullTimeout then
        log("PULL_FAILED: no matching local attack projectile observed")
        finish(s.wallDone and "Pull2 not confirmed: timed out; stopped before final stand" or "Pull1 not confirmed: timed out; no Ice Wall cast",true); return
    end
    if not Pull.neutral(p.target) then
        Diagnostics.emit("PULL_RESCAN","target died or left vision; search recorded camp again")
        Pull.begin(me,s.spot,now,p.stage); return
    end
    local pos=Pull.call(Entity.GetAbsOrigin,p.target)
    local hp=Pull.call(Entity.GetHealth,p.target)
    if not pos or type(hp)~="number" then finish("Pull target data unavailable",true); return end
    if hp<p.hp-0.5 then p.damaged=true end
    if s.phase=="PULL_ATTACK" and not p.attackRetried then
        local attacking=Pull.call(NPC and NPC.IsAttacking,me)
        local elapsed=now-p.attackIssuedAt
        if (attacking==false and elapsed>=C.retryDelay) or (attacking==nil and elapsed>=0.5) then
            p.attackRetried=true
            Diagnostics.emit("ATTACK_RETRY","one extra attack; no windup observed; elapsed="..string.format("%.3f",elapsed))
            Pull.issueAttack(me,now,pos,hp,true)
            if not active() then return end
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
    if s.phase=="PULL_APPROACH" then Pull.approach(me,now); return end
    s.message=string.format("PULL_ATTACK | waiting for our projectile | %.1fs",now-p.startedAt)
end

-- Documented OnProjectile fields: source, target and isAttack.
-- Sending an order, turning, or beginning an attack animation is NOT sufficient.
function script.OnProjectile(data)
    local ok,err=pcall(function()
        if s.phase=="FINAL_ATTACK_WAIT" and data and data.isAttack==true and data.source==s.hero then
            s.finalProjectile=true
            Diagnostics.emit("FINAL_ATTACK_PROJECTILE","local hero attack launched")
            return
        end
        local p=s.pull
        if s.phase~="PULL_ATTACK" or not p or p.projectileFired or not data then return end
        if data.isAttack~=true or data.source~=s.hero or data.target~=p.target then return end
        if not ui.enabled:Get() or not ui.autoPull:Get() then return end
        local now=time()
        if not p.attackIssuedAt or now<p.attackIssuedAt then return end
        p.projectileFired=true; p.projectileAt=now
        Diagnostics.emit("ATTACK_PROJECTILE",string.format("source=local_hero targetMatchesPull=true isAttack=true elapsed=%.3f speed=%s handle=%s",
            now-p.attackIssuedAt,tostring(data.moveSpeed),tostring(data.handle)))
    end)
    if not ok then Diagnostics.emit("PROJECTILE_CALLBACK_ERROR",tostring(err)) end
end

local function pointIndex(spot)
    for i,v in ipairs(spots) do if v==spot then return i end end
    return 0
end
local function selected(pos)
    local index=ui.target:Get()
    if index and index>0 and spots[index] then return spots[index] end
    return nearest(pos)
end
local function snapshot(me,label,target)
    local pos=Entity.GetAbsOrigin(me)
    local rot=Entity.GetRotation(me)
    local f=rot and rot:GetForward()
    if not f or f.x*f.x+f.y*f.y<0.000001 then error("Cannot read facing vector") end
    local yaw=(atan2(f.y,f.x)*180/math.pi)%360
    local raw=rot.yaw
    return {label=label,at=time(),pos=Vector(pos.x,pos.y,pos.z),yaw=yaw,
        raw=type(raw)=="number" and raw or nil,fx=f.x,fy=f.y,fz=f.z,
        distance=target and distance(pos,target.pos) or nil,
        error=target and wrap(yaw-target.yaw) or nil}
end
local function export(spot,prefix)
    local anchor=spot.pull and string.format(", pull = Vector(%.3f, %.3f, %.3f)",spot.pull.x,spot.pull.y,spot.pull.z) or ""
    for _,key in ipairs({"pull2","final"}) do
        local v=spot[key]
        if v then anchor=anchor..string.format(", %s = Vector(%.3f, %.3f, %.3f)",key,v.x,v.y,v.z) end
    end
    local text=string.format("{pos = Vector(%.3f, %.3f, %.3f), yaw = %.4f%s},",
        spot.pos.x,spot.pos.y,spot.pos.z,spot.yaw,anchor)
    log((prefix or "")..text)
    return text
end
local function diagActive() return false end
local function interrupt(reason)
    if active() then finish(reason,true) end
    if diagActive() then
        if d.phase~="CAPTURE" then stop(d.hero) end
        d.phase="DONE"; d.reason=reason
    end
end
local function refreshTargets()
    local names={"Nearest"}
    for i=1,#spots do names[#names+1]="Spot "..i end
    local index=ui.target:Get()
    ui.target:Update(names)
    ui.target:Set(math.min(index or 0,#spots))
end
local function pointEditAllowed()
    if active() or diagActive() then
        debugMessage="Stop the current run before editing points"; return false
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
    if not pointEditAllowed() then return end
    local row=snapshot(me,"RECORDED")
    local index
    if calibrate then
        index=ui.target:Get()
        if not index or index<1 or not spots[index] then
            debugMessage="Select a numbered Spot first; calibration does not use Nearest"; return
        end
        beginEdit()
        spots[index]={pos=row.pos,yaw=row.yaw,pull=spots[index].pull,pull2=spots[index].pull2,final=spots[index].final,route=spots[index].route or 0,enabled=spots[index].enabled~=false}
    else
        -- Nearby captures are usually accidental repeats: use calibration instead.
        for i,spot in ipairs(spots) do
            if distance(row.pos,spot.pos)<80 then
                ui.target:Set(i)
                debugMessage="Near existing Spot "..i.."; no duplicate added. Use Calibrate Selected Spot Here."
                return
            end
        end
        if #spots>=64 then debugMessage="Point limit reached (64). Delete unused points first."; return end
        beginEdit()
        spots[#spots+1]={pos=row.pos,yaw=row.yaw}
        index=#spots
        refreshTargets()
    end
    ui.target:Set(index)
    captured={row=row,index=index,code=export(spots[index],"Spot "..index..": ")}
    completeEdit((calibrate and "Calibrated Spot " or "Added Spot ")..index)
end
local function confirmAction(action,index)
    if confirmation and confirmation.action==action and confirmation.index==index
        and time()>=confirmation.at and time()-confirmation.at<=5 then
        confirmation=nil; return true
    end
    confirmation={action=action,index=index,at=time()}
    debugMessage="CONFIRM: "..action..(index and " Spot "..index or "").."; click the same button again within 5 seconds"
    return false
end
function Diagnostics.showPage()
    local count=#Diagnostics.pages
    if count==0 then debugMessage="Click Export Debug Log first"; return end
    Diagnostics.page=math.max(1,math.min(Diagnostics.page,count))
    local text=string.format("IWA_LOG v3.27 PAGE %d/%d | ",Diagnostics.page,count)..Diagnostics.pages[Diagnostics.page]
    ui.logText:Set(text)
    debugMessage=string.format("Log page %d/%d: copy Exported Log with Ctrl+A, Ctrl+C%s",Diagnostics.page,count,
        ui.logText:Get()==text and "" or "; field truncated: copy IWA_LOG_BEGIN..IWA_LOG_END from framework debug.log")
end
function Diagnostics.exportAll()
    local entries={
        "VERSION=3.21",
        "enabled="..tostring(ui.enabled:Get()).." autoPull="..tostring(ui.autoPull:Get()).." debug="..tostring(ui.debug:Get()),
        "currentPhase="..tostring(s.phase).." currentMessage="..tostring(s.message),
        "storage="..tostring(storageStatus),
        "APIs NPCs.GetAll="..tostring(NPCs and type(NPCs.GetAll)).." PrepareUnitOrders="..tostring(Player and type(Player.PrepareUnitOrders))
            .." ATTACK_TARGET="..tostring(Enum and Enum.UnitOrder and Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET)
            .." IsDormant="..tostring(Entity and type(Entity.IsDormant)).." IsVisible="..tostring(NPC and type(NPC.IsVisible))
            .." FogOfWar.IsPointVisible="..tostring(FogOfWar and type(FogOfWar.IsPointVisible)),
        "POINTS="..packPoints(spots)
    }
    for _,entry in ipairs(Diagnostics.events) do entries[#entries+1]=entry end
    -- Direct output: do not recursively add the exported dump back into its own buffer.
    if Log and type(Log.Write)=="function" then
        pcall(Log.Write,"[Ice Wall Assist] IWA_LOG_BEGIN v3.27")
        for _,entry in ipairs(entries) do pcall(Log.Write,"[Ice Wall Assist] "..entry) end
        pcall(Log.Write,"[Ice Wall Assist] IWA_LOG_END")
    end
    local full=table.concat(entries," || ")
    Diagnostics.pages={full}; Diagnostics.page=1
    local header="IWA_LOG v3.27 PAGE 1/1 | "
    ui.logText:Set(header..full)
    if ui.logText:Get()~=header..full then
        -- Find an accepted page size instead of silently losing the end of the report.
        local size=2000
        while size>=100 do
            local test=string.rep("x",size)
            ui.logText:Set("IWA_LOG v3.27 PAGE 999/999 | "..test)
            if ui.logText:Get()=="IWA_LOG v3.27 PAGE 999/999 | "..test then break end
            size=math.floor(size/2)
        end
        size=math.max(64,size)
        Diagnostics.pages={}
        for i=1,#full,size do Diagnostics.pages[#Diagnostics.pages+1]=full:sub(i,i+size-1) end
    end
    Diagnostics.showPage()
end
local function managePoints(action,me)
    if action=="log_export" then Diagnostics.exportAll(); return end
    if action=="log_prev" then Diagnostics.page=Diagnostics.page-1;Diagnostics.showPage();return end
    if action=="log_next" then Diagnostics.page=Diagnostics.page+1;Diagnostics.showPage();return end
    if action=="export" then
        local text=packPoints(spots)
        ui.exportText:Set(text)
        log("EXPORT_BEGIN "..#spots.." spots; "..storageStatus)
        log(text)
        log("local spots = {")
        for _,spot in ipairs(spots) do export(spot,"  ") end
        log("}"); log("EXPORT_END")
        local full=ui.exportText:Get()==text
        debugMessage=full and "Export ready: click Exported Spots, Ctrl+A, Ctrl+C; paste the entire IWA6 code."
            or "Export field truncated; copy EXPORT_BEGIN..EXPORT_END from framework log instead."
        return
    end
    if not pointEditAllowed() then return end
    if action=="final_record" then
        local index=ui.target:Get()
        if not index or index<1 or not spots[index] then debugMessage="Select a numbered Spot first"; return end
        local pos=Entity.GetAbsOrigin(me)
        if distance(pos,spots[index].pos)>2500 then debugMessage="Final stand too far from Ice Wall spot"; return end
        beginEdit(); spots[index].final=Vector(pos.x,pos.y,pos.z)
        completeEdit("Recorded final stand for Spot "..index); return
    end
    if action=="pull2_clear" or action=="final_clear" then
        local index=ui.target:Get()
        if not index or index<1 or not spots[index] then debugMessage="Select a numbered Spot first"; return end
        local key=action=="pull2_clear" and "pull2" or "final"
        if not confirmAction("clear "..key,index) then return end
        beginEdit(); spots[index][key]=nil; pullArmed=nil
        completeEdit("Cleared "..key.." for Spot "..index); return
    end
    if action=="pull_record" or action=="pull2_record" then
        if pullArmed then pullArmed=nil; debugMessage="Pull recording cancelled"; return end
        local index=ui.target:Get()
        if not index or index<1 or not spots[index] then debugMessage="Select a numbered Spot before recording its camp"; return end
        pullArmed={index=index,spot=spots[index],field=action=="pull2_record" and "pull2" or "pull"}
        debugMessage="Recording "..pullArmed.field.." camp for Spot "..index..": close menu, then LEFT-CLICK the camp. Click this button again to cancel."
        return
    end
    if action=="pull_clear" then
        local index=ui.target:Get()
        if not index or index<1 or not spots[index] then debugMessage="Select a numbered Spot first"; return end
        if not confirmAction("clear pull anchor",index) then return end
        beginEdit(); spots[index].pull=nil; pullArmed=nil
        completeEdit("Cleared pull anchor for Spot "..index); return
    end
    pullArmed=nil
    if action=="record" or action=="calibrate" then editPoint(me,action=="calibrate"); return end
    if action=="delete" then
        local index=ui.target:Get()
        if not index or index<1 or not spots[index] then debugMessage="Select a numbered Spot to delete (not Nearest)"; return end
        if #spots<=1 then debugMessage="Keep at least one spot; record a replacement before deleting"; return end
        if not confirmAction("delete",index) then return end
        beginEdit(); table.remove(spots,index); captured=nil
        refreshTargets(); ui.target:Set(math.min(index,#spots))
        completeEdit("Deleted Spot "..index.."; later point numbers shifted")
    elseif action=="reset" then
        if not confirmAction("restore built-ins",nil) then return end
        beginEdit(); spots=clonePoints(builtins); captured=nil
        refreshTargets(); ui.target:Set(3)
        completeEdit("Restored 11 supplied spots, anchors and route settings; custom edits removed")

    end
end
local SpotIcons={size=32,request=nil,swallow=false,cancel=false,texture=nil,loadTried=false,editing=nil,anim={}}
-- Draw-only snapshot: never reused by input callbacks or combat logic.
function SpotIcons.beginFrame(me)
    SpotIcons.frame={now=time(),dt=Pull.call(GlobalVars and GlobalVars.GetAbsFrameTime),
        screen=Pull.call(Render.ScreenSize),captured=Input.IsInputCaptured(),running=active(),heroPos=Entity.GetAbsOrigin(me)}
    local label,ready,cd=SpotIcons.readStatus(me)
    SpotIcons.frame.label=label;SpotIcons.frame.ready=ready;SpotIcons.frame.cd=cd
end
function SpotIcons.visible(widget,value)
    SpotIcons.visibility=SpotIcons.visibility or setmetatable({},{__mode="k"})
    if SpotIcons.visibility[widget]==value then return end
    if pcall(function() widget:Visible(value) end) then SpotIcons.visibility[widget]=value end
end
function SpotIcons.syncSwitch(debug)
    local index=ui.target:Get()
    local point=index and index>0 and spots[index] or nil
    SpotIcons.visible(ui.spotEnabled,debug and point~=nil)
    SpotIcons.visible(ui.route,debug and point~=nil)
    if not point then SpotIcons.editing=nil; return end
    if SpotIcons.editing~=point then
        SpotIcons.editing=point; ui.spotEnabled:Set(point.enabled~=false);ui.route:Set(point.route or 0)
    elseif not active() and not diagActive() and (point.enabled~=false)~=(ui.spotEnabled:Get()==true) then
        point.enabled=ui.spotEnabled:Get()==true
        savePoints()
        Diagnostics.emit("SPOT_ENABLED","spot="..index.." enabled="..tostring(point.enabled))
    end
    if not active() and (point.route or 0)~=(ui.route:Get() or 0) then
        point.route=ui.route:Get() or 0;savePoints()
        Diagnostics.emit("SPOT_ROUTE","spot="..index.." route="..point.route)
    end
end
function SpotIcons.animation(point)
    local an=SpotIcons.anim[point]
    if not an then an={w=32,to=32,from=32,t=1,hover=false,last=time(),a=0,open=0}; SpotIcons.anim[point]=an end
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
    if not SpotIcons.frame then captured=Input.IsInputCaptured() end
    if type(Input.IsCursorInRect)~="function" or captured then return false end
    local an=SpotIcons.animation(point)
    local pad=an.hover and 6 or 0
    return Pull.call(Input.IsCursorInRect,SpotIcons.left(screen,an.w)-pad,screen.y-16-pad,an.w+pad*2,32+pad*2)==true
end
function SpotIcons.hit()
    for _,point in ipairs(spots) do
        local screen,visible=Render.WorldToScreen(point.pos)
        if screen and visible and SpotIcons.hover(point,screen) then return point end
    end
    return nil
end
function SpotIcons.status(point)
    if point.enabled==false then return "DISABLED",false,0 end
    local me=not SpotIcons.frame and localHero() or nil
    local pos=SpotIcons.frame and SpotIcons.frame.heroPos or (me and Entity.GetAbsOrigin(me))
    if not (active() and s.spot==point) and pos and distance(pos,point.pos)>C.range then return "TOO FAR",false,0 end
    if SpotIcons.frame then return SpotIcons.frame.label,SpotIcons.frame.ready,SpotIcons.frame.cd end
    return SpotIcons.readStatus(me)
end
function SpotIcons.readStatus(me)
    local ab=me and Pull.call(NPC.GetAbility,me,"invoker_ice_wall")
    local level=ab and Pull.call(Ability.GetLevel,ab)
    local cd=ab and Pull.call(Ability.GetCooldown,ab) or 0
    if type(cd)~="number" then cd=0 end
    if not ab or type(level)~="number" or level<1 or Pull.call(Ability.IsHidden,ab)==true then
        return "NO ICE WALL",false,cd
    end
    if cd>0.05 then return string.format("CD %.1fs",cd),false,cd end
    if Pull.call(Ability.IsCastable,ab,Pull.call(NPC.GetMana,me))~=true then return "NOT READY",false,cd end
    return "FARM",true,cd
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
    -- Bounded FIFO: cooldown/timer strings must not grow a match-long cache.
    local cache=SpotIcons.widthCache
    if not cache then cache={rows={},next=1};SpotIcons.widthCache=cache end
    local key=tostring(handle).."/"..size.."/"..text
    if cache[key]~=nil then return cache[key] end
    local measured=Pull.call(Render.TextSize,handle,size,text)
    local width=measured and measured.x or #text*size*0.55
    local old=cache.rows[cache.next]
    if old then cache[old]=nil end
    cache.rows[cache.next]=key;cache.next=cache.next%128+1;cache[key]=width
    return width
end
function SpotIcons.approach(current,target,dt,speed)
    return current+(target-current)*(1-math.exp(-dt*speed))
end
function SpotIcons.ring(center,radius,color,thickness)
    if type(Render.PolyLine)=="function" then
        local points={}
        if not SpotIcons.unitRing then
            SpotIcons.unitRing={}
            for i=0,63 do
                local angle=i/64*2*math.pi
                SpotIcons.unitRing[i+1]={x=math.cos(angle),y=math.sin(angle)}
            end
        end
        -- PolyLine closes this contour itself (same 64 unique vertices as auto_stack).
        -- Repeating vertex zero at 2*pi can create a degenerate closing join.
        for i=0,63 do
            local unit=SpotIcons.unitRing[i+1]
            points[i+1]=Vec2(center.x+unit.x*radius,center.y+unit.y*radius)
        end
        Render.PolyLine(points,color,thickness)
    elseif type(Render.Circle)=="function" then Render.Circle(center,radius,color,thickness,0,1,false,64) end
end
function SpotIcons.draw(point,screen,color)
    if not SpotIcons.loadTried and type(Render.LoadImage)=="function" then
        SpotIcons.loadTried=true
        SpotIcons.texture=Pull.call(Render.LoadImage,"panorama/images/spellicons/invoker_ice_wall_png.vtex_c")
        if not SpotIcons.texture then Diagnostics.emit("ICON_LOAD_FAILED","Ice Wall texture; using clickable circle fallback") end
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
    local dt=(frame and frame.dt) or (now-an.last)
    dt=math.max(0,math.min(0.1,dt));an.last=now
    local over=SpotIcons.hover(point,screen)
    if not over then an.suppress=false end
    local busy=active() and s.spot==point
    an.hover=over and not busy and not an.suppress
    local label,ready,cd=SpotIcons.status(point)
    local elapsed=busy and math.max(0,now-(s.runStartedAt or now)) or 0
    local timer=busy and string.format("%.1fs",elapsed) or nil
    if busy then label="framing" end
    local f=SpotIcons.fonts()
    local labelW=SpotIcons.textWidth(f.bold,12,label)
    local timerW=busy and math.max(SpotIcons.textWidth(f.regular,11,"000.0s"),SpotIcons.textWidth(f.regular,11,timer)) or 0
    local contentW=labelW+(busy and (8+1+8+timerW) or 0)
    local pressAge=an.clicked and now-an.clicked or 100
    -- Brief click contraction, then auto_stack-style open status row while running.
    local showRow=(busy and pressAge>=0.15) or (not busy and an.hover)
    local target=showRow and (32+6+contentW+12) or 32
    if target~=an.to then an.from=an.w;an.to=target;an.t=0 end
    an.t=math.min(1,an.t+dt/0.15)
    an.w=an.from+(an.to-an.from)*(1-(1-an.t)^3)
    an.open=SpotIcons.approach(an.open or 0,showRow and 1 or 0,dt,26)
    local enabled=point.enabled~=false
    local idle=enabled and 0.70 or 0.70*0.65
    an.a=SpotIcons.approach(an.a or 0,(busy or an.hover) and 1 or idle,dt,20)
    SpotIcons.palette=SpotIcons.palette or {disabled={150,154,160},cooldown={232,98,90},ready={111,214,111}}
    local rgb=not enabled and SpotIcons.palette.disabled or ((cd>0.05 or label=="TOO FAR") and SpotIcons.palette.cooldown or SpotIcons.palette.ready)
    an.rgb=an.rgb or {rgb[1],rgb[2],rgb[3]}
    for i=1,3 do an.rgb[i]=SpotIcons.approach(an.rgb[i],rgb[i],dt,18) end
    local function a(v) return math.floor(v*an.a+0.5) end
    local function ringColor(alpha) return Color(math.floor(an.rgb[1]+0.5),math.floor(an.rgb[2]+0.5),math.floor(an.rgb[3]+0.5),a(alpha)) end
    local scale=1
    if pressAge>=0 and pressAge<0.24 then scale=1-0.13*math.sin(pressAge/0.24*math.pi) end
    local width,height=an.w*scale,32*scale
    local left=SpotIcons.left(screen,width)
    local iconX=left+16*scale
    local center=Vec2(iconX,screen.y)
    local flags=Enum.DrawFlags and Enum.DrawFlags.RoundCornersAll or 0
    if type(Render.FilledRect)=="function" then
        Render.FilledRect(Vec2(left,screen.y-height/2),Vec2(left+width,screen.y+height/2),Color(14,16,18,a(184)),height/2,flags)
    else Render.FilledCircle(center,16*scale,Color(14,16,18,a(184))) end
    if pressAge>=0 and pressAge<0.42 and type(Render.Circle)=="function" then
        local k=pressAge/0.42
        Render.Circle(center,17+k*20,an.blocked and Color(232,98,90,a(150*(1-k))) or ringColor(190*(1-k)),2,0,1,false,48)
    end
    local iconSize=24*scale
    if SpotIcons.texture and type(Render.Image)=="function" then
        Render.Image(SpotIcons.texture,Vec2(iconX-iconSize/2,screen.y-iconSize/2),Vec2(iconSize,iconSize),
            Color(255,255,255,a(enabled and 255 or 170)),iconSize/2,flags,SpotIcons.uv0,SpotIcons.uv1,enabled and 0 or 1)
    else Render.FilledCircle(center,10*scale,ringColor(255)) end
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
        local clipped=type(Render.PushClip)=="function" and type(Render.PopClip)=="function"
        if clipped then Render.PushClip(Vec2(tx,screen.y-height/2),Vec2(left+width-6,screen.y+height/2)) end
        local bad=not busy and not ready
        Render.Text(f.bold,12,label,Vec2(tx,screen.y-6),busy and Color(111,214,111,alpha) or (bad and Color(232,98,90,alpha) or Color(240,240,242,alpha)))
        if busy then
            local dividerX=tx+labelW+8
            if type(Render.FilledRect)=="function" then
                Render.FilledRect(Vec2(dividerX,screen.y-7),Vec2(dividerX+1,screen.y+7),Color(255,255,255,math.floor(a(46)*an.open)))
            end
            Render.Text(f.regular,11,timer,Vec2(dividerX+9,screen.y-5.5),Color(111,214,111,alpha))
        end
        if clipped then Render.PopClip() end
    end
end
-- Same mouse down/up swallowing pattern as the user-supplied auto_stack reference.
function script.OnKeyEvent(data)
    if not data or data.key~=Enum.ButtonCode.KEY_MOUSE1 then return true end
    local events=Enum and Enum.EKeyEvent
    if not events then return true end
    if data.event==events.EKeyEvent_KEY_UP and SpotIcons.swallow then SpotIcons.swallow=false; return false end
    if data.event~=events.EKeyEvent_KEY_DOWN then return true end
    if SpotIcons.swallow then return false end
    if not ui.enabled:Get() or Input.IsInputCaptured() or pullArmed or diagActive() then return true end
    local me=localHero()
    if not me or not Entity.IsAlive(me) then return true end
    local point=SpotIcons.hit()
    if not point then return true end
    SpotIcons.swallow=true
    local an=SpotIcons.animation(point)
    an.clicked=time(); an.blocked=false
    if active() then SpotIcons.cancel=true; SpotIcons.request=nil
    else
        local label,ready=SpotIcons.status(point)
        if not ready then
            an.blocked=true; s.message=label
            Diagnostics.emit("ICON_BLOCKED",label)
        else
            an.suppress=true; an.hover=false; an.from=an.w;an.to=32;an.t=0
            SpotIcons.request=point
        end
    end
    return false
end
loadPoints()
refreshTargets()
Diagnostics.emit("LOADED","version=3.27 spots="..#spots.." "..storageStatus)
local function update()
    local iconRequest=SpotIcons.request; SpotIcons.request=nil
    if SpotIcons.cancel then
        SpotIcons.cancel=false
        if active() then finish("Cancelled by icon click",true,true) end
        return
    end
    if active() then
        local key=QuickCancel.poll()
        if key then
            Diagnostics.emit("QUICK_CANCEL","new input="..key.." phase="..s.phase)
            -- A submitted but not yet executed cast is also interruptible by explicit user cancellation.
            -- An Ice Wall that has already executed cannot be undone.
            finish("Cancelled by manual input: "..key,true,true)
            return
        end
    end
    local mouse=Pull.mouseDown()
    local clicked=mouse and not mouseHeld
    mouseHeld=mouse
    local debug=ui.debug:Get()
    local action=pendingAction; pendingAction=nil
    for _,widget in ipairs(debugWidgets) do SpotIcons.visible(widget,debug) end
    SpotIcons.syncSwitch(debug)
    local advanced=debug and ui.more:Get()
    SpotIcons.visible(ui.toolAction,advanced);SpotIcons.visible(ui.toolRun,advanced)
    local paged=debug and #Diagnostics.pages>1
    SpotIcons.visible(ui.logPrev,paged);SpotIcons.visible(ui.logNext,paged)
    -- Logs must remain exportable when the master switch is off or the hero is dead.
    if debug and (action=="log_export" or action=="log_prev" or action=="log_next") then
        managePoints(action,nil); return
    end
    if not ui.enabled:Get() then
        pullArmed=nil; interrupt("Disabled"); return
    end
    if not debug then
        pullArmed=nil
        if diagActive() then interrupt("Debug disabled") end
    end
    -- Button callbacks work even with the menu open. Bind captures remain disabled in text inputs.
    if debug and action then
        local actor=localHero()
        if actor and Entity.IsAlive(actor) then managePoints(action,actor) end
        return
    end
    if Input.IsInputCaptured() then
        if active() then interrupt("Input captured") end
        -- Diagnostic was started from a menu button: let it wait for the menu to close.
        return
    end
    local me=localHero()
    if not me or not Entity.IsAlive(me) then
        pullArmed=nil; interrupt("Hero unavailable"); return
    end
    if pullArmed then
        if clicked then
            local ok,pos=pcall(Input.GetWorldCursorPos)
            local target=spots[pullArmed.index]
            if ok and pos and target==pullArmed.spot and validXYZ(pos.x,pos.y,pos.z) then
                if distance(pos,target.pos)>2500 then debugMessage="Camp more than 2500 from its Ice Wall spot; not recorded"; return end
                target[pullArmed.field or "pull"]=Vector(pos.x,pos.y,pos.z)
                local index=pullArmed.index; pullArmed=nil
                completeEdit("Recorded pull camp for Spot "..index)
            else pullArmed=nil; debugMessage="Could not record camp position" end
        end
        return
    end
    if iconRequest then
        local valid=false
        for _,point in ipairs(spots) do if point==iconRequest then valid=true;break end end
        if valid and iconRequest.enabled~=false and not active() then
            Diagnostics.emit("ICON_START","starting clicked spot (not nearest)")
            start(me,time(),iconRequest)
        end
    end
    if active() then autoTick() end
end
-- Both hooks are observations only, NOT proof of server acceptance or damage.
function Diagnostics.traceOrder(stage,data)
    if not data then return end
    local p=s.pull
    local pulling=(s.phase=="PULL_SEARCH" or s.phase=="PULL_ATTACK" or s.phase=="PULL_APPROACH") and p~=nil
    local manual=ui.debug:Get() and Diagnostics.manualUntil and time()<=Diagnostics.manualUntil
    local casting=s.phase=="CAST_WAIT" or s.phase=="ALACRITY_WAIT" or s.phase=="FINAL_ATTACK_WAIT"
    if not pulling and not manual and not casting then return end
    if casting then
        s.castOrdersSeen=(s.castOrdersSeen or 0)+1
        if s.castOrdersSeen>40 then return end
    end
    if data.npc and data.npc~=(s.hero or localHero()) then return end
    if pulling then
        if p.ordersSeen>=40 then return end
        p.ordersSeen=p.ordersSeen+1
    end
    local name=tostring(data.order)
    if Enum and Enum.UnitOrder then
        for key,value in pairs(Enum.UnitOrder) do if value==data.order then name=key;break end end
    end
    Diagnostics.emit(stage,string.format("order=%s source=%s npcIndex=%s targetIndex=%s targetMatchesPull=%s targetName=%s issuer=%s queue=%s pos=%s identifier=%s abilityName=%s abilityIndex=%s matchesWall=%s",
        name,Diagnostics.orderOrigin or "other_or_manual",tostring(Pull.call(Entity.GetIndex,data.npc)),
        tostring(Pull.call(Entity.GetIndex,data.target)),tostring(p and data.target==p.target),
        tostring(Pull.call(NPC and NPC.GetUnitName,data.target)),tostring(data.orderIssuer),tostring(data.queue),
        Diagnostics.pos(data.position),tostring(data.identifier),tostring(Pull.call(Ability.GetName,data.ability)),
        tostring(Pull.call(Entity.GetIndex,data.ability)),tostring(data.ability~=nil and data.ability==s.castAbility)))
    if manual and data.order==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET and data.target then
        Diagnostics.manualTarget=data.target
        Diagnostics.emit("MANUAL_ATTACK_TARGET",Pull.describe(data.target))
    end
end
function script.OnPrepareUnitOrders(data)
    pcall(Diagnostics.traceOrder,"UNIT_ORDER",data)
    return true
end
function script.OnAddUnitOrder(data)
    pcall(Diagnostics.traceOrder,"ADD_UNIT_ORDER",data)
    return true
end
function script.OnUpdate()
    local ok,err=pcall(update)
    if not ok then
        Diagnostics.emit("RUNTIME_ERROR",tostring(err))
        pcall(interrupt,"Runtime error")
        s.phase="IDLE"; d.phase="DONE"
        s.message="Runtime error: "..tostring(err)
        debugMessage=s.message
        log(s.message)
    end
    local t=time()
    if Diagnostics.lastPhase~=s.phase or (active() and (t<Diagnostics.lastStatusAt or t-Diagnostics.lastStatusAt>=0.75))
        or (s.phase=="IDLE" and Diagnostics.lastMessage~=s.message) then
        Diagnostics.emit("STATUS","phase="..tostring(s.phase).." "..tostring(s.message))
        Diagnostics.lastPhase=s.phase;Diagnostics.lastMessage=s.message;Diagnostics.lastStatusAt=t
    end
end
local function num(n) return n and string.format("%.2f",n) or "nil" end
local function xyz(p) return string.format("%.3f, %.3f, %.3f",p.x,p.y,p.z) end
local function draw()
    if not ui.enabled:Get() then return end
    local debug=ui.debug:Get()
    local me=localHero()
    if not me or not Entity.IsAlive(me) then return end
    SpotIcons.beginFrame(me)
    local pos=Entity.GetAbsOrigin(me)
    local chosen=s.spot or (diagActive() and spots[d.index]) or (debug and nearest(pos))
    if debug and not font then font=Render.LoadFont("Arial",0,14) end
    do -- Icons are always shown while Enable is on.
        for index,spot in ipairs(spots) do
            -- Production: Ice Wall markers only. Debug: all saved anchors and labels.
            if debug then
                for _,key in ipairs({"pull","pull2","final"}) do
                    local point=spot[key]
                    if point then
                        local pt,vis=Render.WorldToScreen(point)
                        if pt and vis then
                            local color=key=="pull" and Color(255,180,60,240)
                                or key=="pull2" and Color(255,100,160,240)
                                or Color(100,255,130,240)
                            local label=key=="pull" and "Pull1" or key=="pull2" and "Pull2"
                                or "Final"
                            Render.FilledCircle(Vec2(pt.x,pt.y),5,color)
                            if font then Render.Text(font,14,label.." #"..index,Vec2(pt.x+9,pt.y),color) end
                        end
                    end
                end
            end
            local a,visible=Render.WorldToScreen(spot.pos)
            if visible and a then
                local color=spot==chosen and Color(0,210,255,255) or Color(150,150,150,220)
                SpotIcons.draw(spot,a,color)
                if debug then
                    local rad=spot.yaw*math.pi/180
                    local b,bvis=Render.WorldToScreen(Vector(spot.pos.x+math.cos(rad)*140,spot.pos.y+math.sin(rad)*140,spot.pos.z))
                    if bvis and b then Render.Line(Vec2(a.x,a.y),Vec2(b.x,b.y),color,2) end
                end
                if debug and font then Render.Text(font,14,string.format("#%d %.2f deg",index,spot.yaw),Vec2(a.x+12,a.y),color) end
            end
        end
    end
    if not debug or not font then return end
    local y=105
    local function line(text,color)
        Render.Text(font,14,text,Vec2(29,y+1),Color(0,0,0,255))
        Render.Text(font,14,text,Vec2(28,y),color or Color(255,255,255,255))
        y=y+19
    end
    line("ICE WALL ASSIST v3.27 | DEBUG",Color(0,230,255,255))
    line("AUTO: "..s.phase.." | "..s.message)
    line("Click an Ice Wall icon or FARM to run. Any NEW key or mouse button cancels.")
    line(debugMessage)
    if pullArmed then line("RECORDING "..(pullArmed.field or "pull")..": close menu and left-click the camp",Color(255,200,80,255)) end
    line(storageStatus..string.format(" | %d spots",#spots))
    local target=selected(pos)
    line(string.format("Debug target #%d: XYZ %s | yaw %.4f",pointIndex(target),xyz(target.pos),target.yaw))
    line(target.pull and ("Pull camp XYZ "..xyz(target.pull)) or "Pull1 camp: NOT RECORDED")
    line(target.pull2 and ("Pull2 camp XYZ "..xyz(target.pull2)) or "Pull2: OFF (single pull)")
    line(target.final and ("Final stand XYZ "..xyz(target.final)) or "Final stand: NOT RECORDED")
    line("Route mode: "..tostring(target.route or 0).." | Final: self Alacrity then attack ground")
    if captured then
        local row=captured.row
        line(string.format("RECORDED #%d XYZ %s | yaw %.4f | raw %s",captured.index,xyz(row.pos),row.yaw,num(row.raw)),Color(255,225,120,255))
        line(captured.code)
    end
    if d.spot then
        line(string.format("DIAGNOSTIC #%d | %s | %s",d.index,d.phase,d.reason),Color(255,225,120,255))
        line("Locked XYZ "..xyz(d.spot.pos)..string.format(" | yaw %.4f",d.spot.yaw))
        local last=d.rows[#d.rows]
        if last then
            line("LAST XYZ "..xyz(last.pos).." | raw "..num(last.raw).." | forward yaw "..num(last.yaw))
            line(string.format("Forward XY %.6f, %.6f | offset XYZ %s",last.fx,last.fy,
                xyz({x=last.pos.x-d.spot.pos.x,y=last.pos.y-d.spot.pos.y,z=last.pos.z-d.spot.pos.z})))
        end
        line("Snapshot           elapsed    distance    rawYaw    forwardYaw    signedError")
        for _,row in ipairs(d.rows) do
            line(string.format("%-16s %6.2fs    %7.2f    %s    %s    %s",row.label,
                row.at-d.startedAt,row.distance,num(row.raw),num(row.yaw),num(row.error)))
        end
        if d.phase=="DONE" then line("DATA FROZEN. Screenshot now. Calibration is NOT applied automatically.") end
    end
end
function script.OnDraw()
    local ok,err=pcall(draw)
    SpotIcons.frame=nil -- always release, including errors; clicks must query fresh readiness
    if not ok and debugMessage~="Draw error: "..tostring(err) then
        debugMessage="Draw error: "..tostring(err); log(debugMessage)
    end
end
function script.OnGameEnd()
    s={phase="IDLE",message="Ready"}
    if diagActive() then d.phase="DONE"; d.reason="Game ended" end
    held={}; pullArmed=nil; mouseHeld=false
    SpotIcons.request=nil; SpotIcons.cancel=false; SpotIcons.swallow=false; SpotIcons.editing=nil; SpotIcons.anim={}
    SpotIcons.frame=nil;SpotIcons.widthCache=nil;SpotIcons.visibility=nil
end
function script.OnUpdateEx()
    if not Engine.IsInGame() then
        pullArmed=nil
        SpotIcons.request=nil; SpotIcons.cancel=false; SpotIcons.swallow=false
        s={phase="IDLE",message="Ready"}
        if diagActive() then d.phase="DONE"; d.reason="Left match" end
    end
end
script.__nexusStatus=function() return "Invoker  /  "..tostring(s.phase).."  /  "..tostring(#spots)..NX.L(" 组点位"," spots").."  /  "..tostring(s.message or "") end
script.__nexusLogSnapshot=function() Diagnostics.exportAll();return table.concat(Diagnostics.pages," ") end
script.__nexusBusy=function() return s.phase and s.phase~="IDLE" end
script.__nexusStop=function() pendingAction=nil;script.OnGameEnd() end
return script

end)


-- ================== EMBEDDED COURIER ==================
NX.add("courier","Courier Gem","Let your courier handle the recovery.","v1.0",function(Menu,Input)
local script = {}

local cfg = {}

local state = {
    nextThink = 0,
    lastTargetIndex = -1,
    lastPickupOrderTime = 0,
    lastReturnOrderTime = 0,
    awaitingGemAfterPickup = false,
    pendingPickupTargetIndex = -1,
}

local function resolveEnumValue(container, names)
    if not container then
        return nil
    end
    for i = 1, #names do
        local value = container[names[i]]
        if value ~= nil then
            return value
        end
    end
    return nil
end

local function getTurboModeValue()
    return resolveEnumValue(Enum and Enum.GameMode or nil, {
        "DOTA_GAMEMODE_TURBO",
        "GAMEMODE_TURBO",
        "TURBO",
    })
end

local function isTurboMode()
    if not (GameRules and GameRules.GetGameMode) then
        return false
    end

    local current = GameRules.GetGameMode()
    local turbo = getTurboModeValue()
    if turbo ~= nil then
        return current == turbo
    end

    if Enum and Enum.GameMode then
        for name, value in pairs(Enum.GameMode) do
            if value == current and type(name) == "string" and string.find(string.upper(name), "TURBO", 1, true) then
                return true
            end
        end
    end

    return false
end

local function resolvePickupOrder()
    return resolveEnumValue(Enum and Enum.UnitOrder or nil, {
        "DOTA_UNIT_ORDER_PICKUP_ITEM",
        "PICKUP_ITEM",
    })
end

local function resolveIssuer()
    return resolveEnumValue(Enum and Enum.PlayerOrderIssuer or nil, {
        "DOTA_ORDER_ISSUER_PASSED_UNIT_ONLY",
        "PLAYER_ORDER_ISSUER_PASSED_UNIT_ONLY",
        "DOTA_ORDER_ISSUER_HERO_ONLY",
        "PLAYER_ORDER_ISSUER_HERO_ONLY",
    })
end

local function getLocalPlayer(hero)
    if Players and Players.GetLocal then
        local player = Players.GetLocal()
        if player then
            return player
        end
    end

    if Hero and Hero.GetPlayer and hero then
        local ok, player = pcall(Hero.GetPlayer, hero)
        if ok and player then
            return player
        end
    end

    return nil
end

local function getGemPhysical(courierPos, maxDistance)
    local list = PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll() or nil
    if not list then
        return nil
    end

    local bestPhysical = nil
    local bestDistance = math.huge

    for i = 1, #list do
        local physical = list[i]
        if physical then
            local item = PhysicalItem.GetItem(physical)
            if item and Ability.GetName(item) == "item_gem" then
                local pos = Entity.GetAbsOrigin(physical)
                local dist = courierPos:Distance2D(pos)
                if dist <= maxDistance and dist < bestDistance then
                    bestDistance = dist
                    bestPhysical = physical
                end
            end
        end
    end

    return bestPhysical
end

local function courierHasGem(courier)
    if NPC.GetItem then
        local itemReal = NPC.GetItem(courier, "item_gem", true)
        if itemReal then
            return true
        end

        local itemAny = NPC.GetItem(courier, "item_gem", false)
        if itemAny then
            return true
        end
    end

    if NPC.GetItemByIndex then
        for i = 0, 20 do
            local item = NPC.GetItemByIndex(courier, i)
            if item and Ability.GetName(item) == "item_gem" then
                return true
            end
        end
    end

    return false
end

local function hasPhysicalItemByIndex(targetIndex)
    if targetIndex == nil or targetIndex < 0 then
        return false
    end

    local list = PhysicalItems and PhysicalItems.GetAll and PhysicalItems.GetAll() or nil
    if not list then
        return false
    end

    for i = 1, #list do
        local physical = list[i]
        if physical and Entity.GetIndex(physical) == targetIndex then
            return true
        end
    end

    return false
end

local function issuePickupOrder(player, orderType, target, pos, issuer, courier)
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

local function issueReturnToStash(courier, now, minDelay)
    if now - state.lastReturnOrderTime < math.max(minDelay, 0.6) then
        return
    end

    if not (NPC and NPC.GetAbility and Ability and Ability.CastNoTarget) then
        return
    end

    local returnAbility = NPC.GetAbility(courier, "courier_return_stash_items")
    if not returnAbility then
        return
    end

    Ability.CastNoTarget(returnAbility, false, false, true, "auto_courier_return_stash")
    state.lastReturnOrderTime = now
end

local function initMenu()
    local root = Menu and Menu.Create and Menu.Create("Scripts", "Utility") or nil
    if not root then
        return
    end

    local tab = root:Create("Courier Gem")
    if not tab or not tab.Create then
        return
    end

    local main = tab:Create("Main")
    if not main or not main.Create then
        return
    end

    local group = main:Create("Settings")
    if not group then
        return
    end

    local function makeSliderInt(container, name, min, max, default, fmt)
        if container and container.SliderInt then
            return container:SliderInt(name, min, max, default)
        end
        if container and container.Slider then
            return container:Slider(name, min, max, default, fmt)
        end
        if container and container.SliderFloat then
            return container:SliderFloat(name, min, max, default)
        end
        return nil
    end

    cfg.enabled = group.Switch and group:Switch("Enable", false) or nil
    cfg.anyMode = group.Switch and group:Switch("Work in any game mode", false) or nil
    cfg.maxDistance = makeSliderInt(group, "Search distance", 1000, 20000, 18000, "%d")

    if not cfg.enabled or not cfg.anyMode or not cfg.maxDistance then
        return
    end

    local function updateControls()
        local enabled = cfg.enabled:Get()
        if cfg.anyMode.Disabled then
            cfg.anyMode:Disabled(not enabled)
        end
        if cfg.maxDistance.Disabled then
            cfg.maxDistance:Disabled(not enabled)
        end
    end

    if cfg.enabled.SetCallback then
        cfg.enabled:SetCallback(updateControls, true)
    end
end

function script.OnUpdate()
    if not cfg.enabled or not cfg.anyMode or not cfg.maxDistance then
        return
    end

    local now = GameRules.GetGameTime()
    if now < state.nextThink then
        return
    end
    state.nextThink = now + 0.10

    if not cfg.enabled:Get() then
        state.lastTargetIndex = -1
        state.awaitingGemAfterPickup = false
        state.pendingPickupTargetIndex = -1
        return
    end

    if not Engine.IsInGame() then
        state.lastTargetIndex = -1
        state.awaitingGemAfterPickup = false
        state.pendingPickupTargetIndex = -1
        return
    end

    if not cfg.anyMode:Get() and not isTurboMode() then
        state.lastTargetIndex = -1
        state.awaitingGemAfterPickup = false
        state.pendingPickupTargetIndex = -1
        return
    end

    local hero = Heroes.GetLocal()
    if not hero or not Entity.IsAlive(hero) then
        return
    end

    local courier = Couriers.GetLocal and Couriers.GetLocal() or nil
    if not courier or not Entity.IsAlive(courier) then
        return
    end

    local minDelay = 0.8

    if state.awaitingGemAfterPickup then
        -- If the courier managed to pick up the gem
        if courierHasGem(courier) then
            issueReturnToStash(courier, now, minDelay)
            state.awaitingGemAfterPickup = false
            state.pendingPickupTargetIndex = -1
            return
        end

        -- If the item disappeared from the ground before the courier picked it up (someone else took it)
        if not hasPhysicalItemByIndex(state.pendingPickupTargetIndex) then
            -- Force the return-home order, ignoring the order-rate timer (minDelay)
            if NPC and NPC.GetAbility and Ability and Ability.CastNoTarget then
                local returnAbility = NPC.GetAbility(courier, "courier_return_stash_items")
                if returnAbility then
                    Ability.CastNoTarget(returnAbility, false, false, true, "auto_courier_return_canceled")
                    state.lastReturnOrderTime = now
                end
            end

            -- Reset the waiting state only after sending the order
            state.awaitingGemAfterPickup = false
            state.pendingPickupTargetIndex = -1
        end

        return
    end

    local player = getLocalPlayer(hero)
    if not player then
        return
    end

    local orderType = resolvePickupOrder()
    local issuer = resolveIssuer()
    if orderType == nil or issuer == nil then
        return
    end

    local gemPhysical = getGemPhysical(Entity.GetAbsOrigin(courier), cfg.maxDistance:Get())
    if not gemPhysical then
        state.lastTargetIndex = -1
        return
    end

    local targetIndex = Entity.GetIndex(gemPhysical)
    if state.lastTargetIndex == targetIndex and (now - state.lastPickupOrderTime) < minDelay then
        return
    end

    issuePickupOrder(player, orderType, gemPhysical, Entity.GetAbsOrigin(gemPhysical), issuer, courier)
    state.lastTargetIndex = targetIndex
    state.lastPickupOrderTime = now
    state.awaitingGemAfterPickup = true
    state.pendingPickupTargetIndex = targetIndex
end

function script.OnGameEnd()
    state.nextThink = 0
    state.lastTargetIndex = -1
    state.lastPickupOrderTime = 0
    state.lastReturnOrderTime = 0
    state.awaitingGemAfterPickup = false
    state.pendingPickupTargetIndex = -1
end

initMenu()

script.__nexusStatus=function() return NX.L("宝石目标索引：","Gem target index: ")..tostring(state.lastTargetIndex or -1).."  /  "..(state.awaitingGemAfterPickup and NX.L("等待拾取确认","Awaiting pickup") or NX.L("扫描就绪","Scanning ready")) end
return script

end)


-- ================== EMBEDDED FORGE ==================
NX.add("forge","Forge Spirit","One summon. Two ways to command.","v1.36",function(Menu,Input)
-- Forge Spirit Lane Assist v1.36: PUSH / FOLLOW only.
-- Standalone, one-shot summon, no hero/camera/cursor movement.
local script={}
local tab=Menu.Create("Heroes","Hero List","Invoker","Forge Spirit Lane Assist")
local main=tab:Create("Main")
local ui={}
ui.enable=main:Switch("Enable",true)
ui.key=main:Bind("Summon and Push Lane",Enum.ButtonCode.KEY_NONE)
ui.stop=main:Bind("Release Spirit Control",Enum.ButtonCode.KEY_NONE)
ui.mode=main:Bind("Toggle Follow / Push",Enum.ButtonCode.KEY_NONE)
ui.status=main:Switch("Show Spirit Status",true)
ui.debug=main:Switch("Debug",false)
local F={}
local S={released=false,units={},paths={},towers={},buildings={},nextScan=0,nextThink=0,logs={},
    creepIntent={},healthHistory={},message="Ready: PUSH / FOLLOW",sending=false}
local C={heroLeash=1000,escortDistance=600,scoutRadius=2500,scoutLaneMargin=400,scan=0.20,think=0.10,waveNear=1300,heroDanger=900,
    manualPause=4,orderMin=0.35,moveRefresh=1.5,attackRefresh=2,tag="forge_lane_v136"}
function F.call(fn,...)
    if type(fn)~="function" then return nil end
    local ok,a,b=pcall(fn,...);if ok then return a,b end
end

function F.now() return GameRules.GetGameTime() end

function F.log(tag,text)
    local row=string.format("[Forge Lane] %.2f %s %s",F.now(),tag,tostring(text or ""))
    S.logs[#S.logs+1]=row;if #S.logs>160 then table.remove(S.logs,1) end
    if ui.debug:Get() and Log and Log.Write then pcall(Log.Write,row) end
end
main:Button("Copy All Debug Log",function() F.exportLog();F.copyAllLog() end)
main:Button("Export Debug Log",function() F.exportLog();F.copyAllLog() end)
ui.logPage=main:Input("Log Page / Copy Instructions","Click Copy All Debug Log")
ui.logText=main:Input("Exported Log","")
main:Button("Previous Log Page",function() F.showLogPage(-1) end)
main:Button("Next Log Page",function() F.showLogPage(1) end)
function F.showLogPage(delta)
    if not S.logPages then S.message="Click Export Debug Log first";return end
    S.logPage=math.max(1,math.min(#S.logPages,(S.logPage or 1)+(delta or 0)))
    local text=string.format("FORGE_LOG v1.36 PAGE %03d/%03d | ",S.logPage,#S.logPages)..S.logPages[S.logPage]
    ui.logText:Set(text)
    local ok=ui.logText:Get()==text
    ui.logPage:Set(string.format("Page %d/%d | Ctrl+A, Ctrl+C%s",S.logPage,#S.logPages,ok and "" or " | WARNING: field truncated"))
    S.message=ok and "Log is ready in Exported Log; Ctrl+A, Ctrl+C" or "Log field truncated; smaller pages required"
end

function F.exportLog()
    local rows={"FORGE_LOG_BEGIN v1.36",string.format("time=%.3f enabled=%s released=%s",F.now(),tostring(ui.enable:Get()),tostring(S.released)),"status="..S.message}
    for e,u in pairs(S.units) do
        local pos=F.call(Entity.GetAbsOrigin,e)
        rows[#rows+1]=string.format("UNIT id=%s role=%s mode=%s xyz=%s status=%s target=%s followGoal=%s",
            tostring(F.call(Entity.GetIndex,e)),u.role,tostring(u.mode),pos and string.format("%.1f,%.1f,%.1f",pos.x,pos.y,pos.z) or "nil",tostring(u.status),
            tostring(u.order and u.order.target and F.call(Entity.GetIndex,u.order.target)),u.followGoal and string.format("%.1f,%.1f",u.followGoal.x,u.followGoal.y) or "nil")
    end
    for _,row in ipairs(S.logs) do rows[#rows+1]=row end
    rows[#rows+1]="FORGE_LOG_END"
    local full=table.concat(rows," || "):gsub("[\r\n]"," ")
    S.logSnapshot=full;S.logPage=1
    local size=math.max(64,#full)
    repeat
        S.logPages={};for i=1,#full,size do S.logPages[#S.logPages+1]=full:sub(i,i+size-1) end
        local text=string.format("FORGE_LOG v1.36 PAGE %03d/%03d | ",1,#S.logPages)..S.logPages[1]
        ui.logText:Set(text)
        if ui.logText:Get()==text or size<=64 then break end
        size=math.max(64,math.floor(size/2))
    until false
    F.showLogPage(0)
end

function F.jsQuote(text)
    return '"'..text:gsub('[%z\1-\31\\"]',function(c)
        if c=='"' then return '\\"' end
        if c=='\\' then return '\\\\' end
        return string.format('\\u%04x',string.byte(c))
    end)..'"'
end

function F.copyAllLog()
    local full=S.logSnapshot
    if not full then return end
    if not Engine or type(Engine.RunScript)~="function" then
        S.message="Copy failed: Engine.RunScript unavailable";ui.logPage:Set(S.message);return
    end
    local js="(function(){var text="..F.jsQuote(full)..[[;
        var root=$.GetContextPanel();
        var status=root.FindChildTraverse('ForgeLaneClipboardStatus');
        if(!status){status=$.CreatePanel('Label',root,'ForgeLaneClipboardStatus');status.visible=false;}
        try {
            $.DispatchEvent('CopyStringToClipboard',text,'Forge Spirit Log');
            status.text='REQUESTED';
            var entry=$.CreatePanel('TextEntry',root,'');
            entry.visible=false;entry.maxchars=text.length+1;
            $.DispatchEvent('TextEntryInsertFromClipboard',entry);
            $.Schedule(0.05,function(){
                if(entry.text===text)status.text='VERIFIED';
                entry.DeleteAsync(0);
            });
        }catch(e){status.text='ERROR: '+String(e);}
    })();]]
    local hud=Panorama and F.call(Panorama.GetPanelByName,"Hud",false)
    local ok,result=pcall(Engine.RunScript,js,hud or "Dashboard")
    if not ok or result~=true then
        S.message="Copy failed: Panorama script was not executed"
    else
        S.copyPending=true;S.copyRequestedAt=F.now()
        S.message="Full log copy requested; paste with Ctrl+V"
    end
    ui.logPage:Set(S.message)
end

function F.copyStatus()
    if not S.copyPending then return end
    local panel=Panorama and F.call(Panorama.GetPanelByName,"ForgeLaneClipboardStatus",false)
    local text=panel and F.call(panel.GetText,panel)
    if text=="VERIFIED" then
        S.message="All log copied (clipboard read-back verified)";S.copyPending=nil
    elseif text and text:find("ERROR:",1,true)==1 then
        S.message="Copy failed: "..text;S.copyPending=nil
    elseif F.now()-(S.copyRequestedAt or 0)>1 then
        S.message="Copy event sent; clipboard read-back unavailable. Try Ctrl+V";S.copyPending=nil
    else return end
    ui.logPage:Set(S.message)
end

function F.copy(p) return Vector(p.x,p.y,p.z or 0) end

function F.dist(a,b) local x,y=a.x-b.x,a.y-b.y;return math.sqrt(x*x+y*y) end

function F.name(e) return F.call(NPC.GetUnitName,e) or "" end

function F.alive(e) return e and F.call(Entity.IsAlive,e)==true end

function F.visible(e)
    if F.call(Entity.IsDormant,e)==true then return false end
    return F.call(NPC.IsVisible,e)~=false
end

function F.hero()
    local h=Heroes.GetLocal()
    if F.alive(h) and F.name(h)=="npc_dota_hero_invoker" then return h end
end

function F.owned(e,h,pid)
    if not F.alive(e) or F.name(e)~="npc_dota_invoker_forged_spirit" then return false end
    if Entity.GetTeamNum(e)~=Entity.GetTeamNum(h) then return false end
    local control=F.call(Entity.IsControllableByPlayer,e,pid)
    if control==nil then control=F.call(NPC.IsControllableByPlayer,e,pid) end
    if control==false then return false end
    local owner=F.call(NPC.GetOwnerNPC,e) or F.call(Entity.GetOwner,e)
    -- Require positive ownership evidence; team alone must not capture another Invoker's spirits.
    return owner==h or (owner and F.call(Entity.GetOwner,owner)==h) or
        (pid~=nil and F.call(Entity.RecursiveGetOwner,e)==Players.GetLocal() and control==true)
end

function F.ground(p)
    local z=World and F.call(World.GetGroundZ,p.x,p.y)
    return Vector(p.x,p.y,type(z)=="number" and z or p.z or 0)
end

function F.build(points)
    local pts={};for _,p in ipairs(points) do pts[#pts+1]=F.copy(p) end
    if #pts<2 then return end
    if pts[1].x+pts[1].y>pts[#pts].x+pts[#pts].y then
        local rev={};for i=#pts,1,-1 do rev[#rev+1]=pts[i] end;pts=rev
    end
    local cum={0};for i=2,#pts do cum[i]=cum[i-1]+F.dist(pts[i-1],pts[i]) end
    return {pts=pts,cum=cum,length=cum[#cum]}
end

function F.project(path,p)
    local best,s=math.huge,0
    for i=1,#path.pts-1 do
        local a,b=path.pts[i],path.pts[i+1];local x,y=b.x-a.x,b.y-a.y
        local l=x*x+y*y;local t=l>0 and math.max(0,math.min(1,((p.x-a.x)*x+(p.y-a.y)*y)/l)) or 0
        local q=Vector(a.x+x*t,a.y+y*t,0);local d=F.dist(q,p)
        if d<best then best=d;s=path.cum[i]+(path.cum[i+1]-path.cum[i])*t end
    end
    return s,best
end

function F.at(path,s)
    s=math.max(0,math.min(path.length,s))
    for i=1,#path.pts-1 do
        if s<=path.cum[i+1] then
            local a,b=path.pts[i],path.pts[i+1]
            local t=(s-path.cum[i])/math.max(0.01,path.cum[i+1]-path.cum[i])
            return F.ground(Vector(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t,a.z+(b.z-a.z)*t))
        end
    end
    return F.ground(path.pts[#path.pts])
end

function F.paths()
    -- Same optional live lane-path sources as the supplied units_autofarm reference.
    for _,manager in ipairs({LaneGroupsManager or {},LaneCreepsManager or {}}) do
        for _,g in pairs(manager.all_groups or manager.list or {}) do
            if g.lane and g.lane_path and #g.lane_path>1 and not S.livePaths then S.livePaths={} end
            if g.lane and g.lane_path and #g.lane_path>1 and not S.livePaths[g.lane] then
                S.livePaths[g.lane]=F.build(g.lane_path)
            end
        end
    end
    -- Standalone fallback corridors, not exact navmesh waypoints. Engine resolves local terrain.
    if not S.fallback then
        local function P(x,y) return Vector(x,y,128) end
        S.fallback={
            F.build({P(-6000,-4800),P(-6500,-1800),P(-6500,3500),P(-5700,5700),P(-2000,5900),P(4800,5800)}),
            F.build({P(-5400,-4900),P(-3300,-3000),P(-1100,-900),P(900,700),P(3100,2800),P(5200,4700)}),
            F.build({P(-4800,-6000),P(-1600,-6400),P(3600,-6300),P(5900,-5200),P(6200,-1500),P(6000,4800)})}
    end
    S.paths={}
    for i,p in ipairs(S.fallback) do S.paths[i]=(S.livePaths and S.livePaths[i]) or p end
    S.pathSource=S.livePaths and "live lane paths + fallback" or "fallback lane corridors"
end

function F.nearestLane(pos)
    local best,lane=math.huge,2
    for i,p in ipairs(S.paths) do local _,d=F.project(p,pos);if d<best then best,lane=d,i end end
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
    return size and (p.x<0 or p.y<0 or p.x>size.x or p.y>size.y) or false
end

function F.order(u,kind,goal,target,now,urgent)
    if not F.alive(u.ent) or (u.pauseUntil or 0)>now then return false end
    if u.role=="follow" and u.followTask=="scout" and
        (kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE or kind==Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET) then return false end
    local pos=Entity.GetAbsOrigin(u.ent)
    local off=F.offscreen(pos) -- unit off camera => force_minimap, with no camera change
    local old=u.order
    local same=old and old.kind==kind and old.target==target and (target~=nil or F.dist(old.goal,goal)<90) and old.off==off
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
        false,false,true,false,C.tag,off)
    S.sending=false
    if ok and result~=false then
        u.order={kind=kind,target=target,goal=F.copy(goal),at=now,off=off}
        F.log("ORDER",string.format("unit=%s kind=%s minimap=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(kind),tostring(off)))
        return true -- submitted, not evidence of server acceptance
    end
    F.log("ORDER_FAILED",tostring(result));return false
end

function F.move(u,p,now,urgent) return F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,p,nil,now,urgent) end

function F.release()
    S.units={};S.pending=nil;S.discovery=nil;S.session=nil;S.released=true
    S.creepIntent={};S.healthHistory={};S.followMotion=nil;S.scoutVisits={};S.scoutJunctions={}
    S.message="Spirit control released (no STOP orders)";F.log("RELEASE","manual release")
end

function F.learned(ab) return ab and (F.call(Ability.GetLevel,ab) or 0)>0 end

function F.ready(ab,h) return F.learned(ab) and F.call(Ability.IsCastable,ab,NPC.GetMana(h))==true end

function F.start(h,now)
    S.released=false
    if S.pending then S.message="Summon already in progress";return end
    if F.call(NPC.IsStunned,h) or F.call(NPC.IsSilenced,h) or F.call(NPC.IsChannellingAbility,h) then
        S.message="Cannot summon in current hero state";return
    end
    local player=Players.GetLocal();if not player then return end
    F.paths()
    local ab=NPC.GetAbility(h,"invoker_forge_spirit")
    if ab and (F.call(Ability.GetCooldown,ab) or 0)>0.05 then S.message="Forge Spirit is on cooldown";return end
    local old={};local pid=F.call(Player.GetPlayerID,player)
    for _,e in pairs(F.call(NPCs.GetAll) or {}) do if F.owned(e,h,pid) then old[e]=true end end
    S.pending={hero=h,at=now,step=1,next=now,before=old,pid=pid,cast=false,new={}}
    S.message="Invoking Forge Spirit";F.log("SUMMON_BEGIN","one-shot Exort Exort Quas Invoke")
end

function F.summon(now)
    local p=S.pending;if not p then return end
    local h=F.hero()
    if h~=p.hero or Input.IsInputCaptured() or F.call(NPC.IsStunned,h) or F.call(NPC.IsSilenced,h) or F.call(NPC.IsChannellingAbility,h) then
        S.pending=nil;S.message="Summon cancelled: hero/input unavailable";return
    end
    if now-p.at>6 then S.pending=nil;S.message="Summon timeout; no automatic retry";F.log("SUMMON_TIMEOUT",S.message);return end
    local ab=NPC.GetAbility(h,"invoker_forge_spirit")
    if p.cast then return end -- new spirit discovery below confirms the summon
    if F.learned(ab) and F.call(Ability.IsHidden,ab)==false then
        if not F.ready(ab,h) then S.pending=nil;S.message="Forge Spirit unavailable (mana/cooldown)";return end
        S.sending=true
        local ok,result=pcall(Ability.CastNoTarget,ab,false,true,false,C.tag)
        S.sending=false
        if not ok or result==false then S.pending=nil;S.message="Summon order failed";return end
        p.cast=true;p.castAt=now;S.message="Waiting for newly summoned spirits"
        F.log("SUMMON_ORDER","submitted, waiting for new owned units");return
    end
    if now<p.next then return end
    if p.step>4 then
        if now-p.next>1 then S.pending=nil;S.message="Invoke not confirmed; stopped" end
        return
    end
    local ex=NPC.GetAbility(h,"invoker_exort");local q=NPC.GetAbility(h,"invoker_quas");local inv=NPC.GetAbility(h,"invoker_invoke")
    if not F.learned(ex) or not F.learned(q) or not F.ready(inv,h) then
        S.pending=nil;S.message="Need learned Exort/Quas and ready Invoke";return
    end
    local cast=p.step<=2 and ex or (p.step==3 and q or inv)
    S.sending=true
    local ok,result=pcall(Ability.CastNoTarget,cast,false,true,false,C.tag)
    S.sending=false
    if not ok or result==false then S.pending=nil;S.message="Orb/Invoke order failed";return end
    p.step=p.step+1;p.next=now+0.08
end

function F.holdFire(u,now,reason)
    if (u.pauseUntil or 0)>now or (S.manualPauses and (S.manualPauses[u.ent] or 0)>now) then return end
    if (u.lastHoldAt or -10)>now-0.10 then return end
    local attacking=F.call(NPC.IsAttacking,u.ent)==true
    local hold=u.order and u.order.kind==Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
    if not hold or attacking then
        if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,Entity.GetAbsOrigin(u.ent),nil,now,true) then
            u.lastHoldAt=now;u.mode="hold";u.swingUntil=nil
        end
    end
    if reason then u.status=reason end
end

function F.adopt(e,lane,session,team,role)
    local u=S.units[e] or {ent=e}
    u.lane=lane;u.session=session;u.status="Joining lane";u.dir=team==2 and 1 or -1;u.screenOnly=nil;u.role=role or "push"
    u.pauseUntil=math.max(u.pauseUntil or 0,S.manualPauses and S.manualPauses[e] or 0)
    S.units[e]=u
    if not u.summonQuas then
        local q=F.call(NPC.GetAbility,Heroes.GetLocal(),"invoker_quas")
        u.summonQuas=F.call(Ability.GetLevel,q)
    end

end

function F.scan(now)
    local h=Heroes.GetLocal();local player=Players.GetLocal()
    if not h or not player then return end
    local team=Entity.GetTeamNum(h);local pid=F.call(Player.GetPlayerID,player)
    local w={allies={},enemies={},heroes={},towers={},buildings={},team=team,hero=h}
    local list=F.call(NPCs.GetAll) or {}
    for _,e in pairs(list) do
        if F.alive(e) then
            local name=F.name(e);local et=Entity.GetTeamNum(e)
            if not S.released and F.owned(e,h,pid) and not S.units[e] then
                local lane=F.nearestLane(Entity.GetAbsOrigin(e))
                F.adopt(e,lane,0,team,"follow")
                S.units[e].status="Following hero"
            end
            if F.owned(e,h,pid) and S.pending and S.pending.cast and not S.pending.before[e] then
                S.pending.new[e]=true
                S.pending.firstSeen=S.pending.firstSeen or now
            end
            if F.visible(e) then
                local pos=Entity.GetAbsOrigin(e)
                if F.call(NPC.IsLaneCreep,e)==true then
                    local target=et==team and w.allies or (et~=4 and w.enemies or nil)
                    if target then target[#target+1]={ent=e,pos=pos} end
                elseif F.call(NPC.IsHero,e)==true and et~=team and et~=4 and F.call(NPC.IsIllusion,e)~=true then
                    w.heroes[#w.heroes+1]={ent=e,pos=pos}
                end
                if et~=team and et~=4 and F.isSiegeBuilding(e) then
                    S.buildings[e]={ent=e,pos=F.copy(pos)}
                    if F.call(NPC.IsTower,e)==true then S.towers[e]=S.buildings[e] end
                end
            end
        end
    end
    -- Towers are static: retain observed locations through fog; never retain hidden hero positions.
    for e,t in pairs(S.towers) do
        if F.alive(e) then w.towers[#w.towers+1]=t else S.towers[e]=nil end
    end
    for e,b in pairs(S.buildings) do
        if F.alive(e) then w.buildings[#w.buildings+1]=b else S.buildings[e]=nil end
    end
    if Heroes.GetAll then
        for _,e in pairs(F.call(Heroes.GetAll) or {}) do
            if F.alive(e) and F.visible(e) and Entity.GetTeamNum(e)~=team and F.call(NPC.IsIllusion,e)~=true then
                local present=false;for _,v in ipairs(w.heroes) do if v.ent==e then present=true;break end end
                if not present then w.heroes[#w.heroes+1]={ent=e,pos=Entity.GetAbsOrigin(e)} end
            end
        end
    end
    S.world=w
    local p=S.pending
    if p and p.firstSeen and now-p.firstSeen>=0.25 then
        local sumX,sumY,n=0,0,0
        for e in pairs(p.new) do
            if F.owned(e,h,pid) then local pos=Entity.GetAbsOrigin(e);sumX=sumX+pos.x;sumY=sumY+pos.y;n=n+1 end
        end
        if n>0 then
            local lane=F.nearestLane(Vector(sumX/n,sumY/n,0))
            S.session=(S.session or 0)+1
            for e in pairs(p.new) do
                if F.owned(e,h,pid) then
                    F.adopt(e,lane,S.session,team)
                end
            end
            -- Brief late-spawn grace joins a second spirit to the same lane.
            S.discovery={before=p.before,untilAt=now+1.5,lane=lane,session=S.session}
            S.pending=nil;S.message="Spirits pushing lane "..lane
            F.log("SUMMON_CONFIRMED","count="..n.." lane="..lane.." source="..S.pathSource)
        end
    end
    local d=S.discovery
    if d and now<=d.untilAt then
        for _,e in pairs(list) do
            if not d.before[e] and not S.units[e] and F.owned(e,h,pid) then
                F.adopt(e,d.lane,d.session,team)
            end
        end
    elseif d then S.discovery=nil end
end

function F.towerRadius(t) return math.max(700,F.call(NPC.GetAttackRange,t.ent) or 700)+150 end

function F.towerSafe(t,w)
    local target=Tower and F.call(Tower.GetAttackTarget,t.ent)
    if not target or not F.alive(target) or Entity.GetTeamNum(target)~=w.team or F.call(NPC.IsLaneCreep,target)~=true then return false end
    local count=0
    for _,a in ipairs(w.allies) do if F.dist(a.pos,t.pos)<1000 then count=count+1 end end
    return count>=2
end

function F.unsafe(pos,w)
    for _,t in ipairs(w.towers) do if F.dist(pos,t.pos)<F.towerRadius(t) and not F.towerSafe(t,w) then return t end end
end

function F.crossTower(from,to,w,allowEscape)
    local dx,dy=to.x-from.x,to.y-from.y
    local len=dx*dx+dy*dy
    if len<1 then return end
    for _,t in ipairs(w.towers) do
        local escaping=allowEscape and F.dist(from,t.pos)<F.towerRadius(t) and F.dist(to,t.pos)>F.towerRadius(t)+50
        if not F.towerSafe(t,w) and not escaping then
            local k=math.max(0,math.min(1,((t.pos.x-from.x)*dx+(t.pos.y-from.y)*dy)/len))
            local closest=Vector(from.x+dx*k,from.y+dy*k,0)
            if F.dist(closest,t.pos)<F.towerRadius(t) then return t end
        end
    end
end

function F.retreat(u,now,reason)
    local path=S.paths[u.lane];local pos=Entity.GetAbsOrigin(u.ent);local s=F.project(path,pos)
    local goal=F.at(path,s-u.dir*1100)
    -- If already off lane, do not accidentally move closer to the known threat.
    if u.threat and F.dist(goal,u.threat)<F.dist(pos,u.threat)+100 then
        local dx,dy=pos.x-u.threat.x,pos.y-u.threat.y;local len=math.max(1,math.sqrt(dx*dx+dy*dy))
        goal=F.ground(Vector(pos.x+dx/len*1000,pos.y+dy/len*1000,pos.z))
    end
    u.status=reason
    local changed=u.mode~="retreat";u.mode="retreat"
    F.move(u,goal,now,changed)
end

function F.regularAlliedCreep(e,w)
    local name=string.lower(F.name(e) or "")
    return F.alive(e) and F.visible(e) and Entity.GetTeamNum(e)==w.team
        and F.call(NPC.IsLaneCreep,e)==true
        and not string.find(name,"siege",1,true) and not string.find(name,"catapult",1,true)
end

function F.towerAttackRadius(t)
    local r=F.call(NPC.GetAttackRange,t.ent)
    return type(r)=="number" and r>0 and r or 700
end

function F.towerAlliedCreep(t,w)
    local best,score
    for _,a in ipairs(w.allies) do
        if F.regularAlliedCreep(a.ent,w) then
            local d=F.dist(Entity.GetAbsOrigin(a.ent),t.pos)
            if d<=F.towerAttackRadius(t) and (not score or d<score) then best,score=a,d end
        end
    end
    return best
end

function F.isSiegeBuilding(e)
    return F.call(NPC.IsTower,e)==true or F.call(NPC.IsBarracks,e)==true
end

function F.buildingAttackable(e,w)
    if not F.alive(e) or not F.visible(e) or not F.isSiegeBuilding(e) then return false end
    local team=F.call(Entity.GetTeamNum,e)
    if team==w.team or team==4 then return false end
    local states=Enum.ModifierState or {}
    for _,key in ipairs({"MODIFIER_STATE_INVULNERABLE","MODIFIER_STATE_ATTACK_IMMUNE","MODIFIER_STATE_OUT_OF_GAME"}) do
        if states[key]~=nil and F.call(NPC.HasState,e,states[key])==true then return false end
    end
    return true
end

function F.pushNearbyWave(u,w)
    local pos=Entity.GetAbsOrigin(u.ent);local best,distance
    for _,a in ipairs(w.allies) do
        if F.alive(a.ent) and F.visible(a.ent) and Entity.GetTeamNum(a.ent)==w.team
            and F.call(NPC.IsLaneCreep,a.ent)==true and F.dist(pos,a.pos)<=C.waveNear
            and (not u.lane or F.sameLane(a.pos,u.lane)) then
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
        if u.siegeHitTarget==b.ent and now-(u.siegeHitAt or -100)<2 then return true end
        if F.towerAlliedCreep(b,w) then return true end
    end
    return false
end

function F.pushTowerTarget(u,w)
    if u.role~="push" then return end
    local now=F.now();local pos=Entity.GetAbsOrigin(u.ent);local best,score
    local nearbyWave=F.pushNearbyWave(u,w)
    local seen={}
    for _,list in ipairs({w.buildings or {},w.towers or {}}) do
        for _,b in ipairs(list) do
            if not seen[b.ent] then
                seen[b.ent]=true
                local distance=F.dist(pos,b.pos)
                local rejected=u.siegeRejected and (u.siegeRejected[b.ent] or 0)>now
                if distance<=2000 and not rejected and F.buildingAttackable(b.ent,w)
                    and (not nearbyWave or F.siegeFollowsWave(u,b,w,now)) then
                    -- Keep an active objective rather than oscillating between adjacent racks.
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
    return type(z)=="number" and z or p.z or 0
end

function F.siegeLevel(pos,b)
    return math.abs(F.siegeGroundHeight(pos)-F.siegeGroundHeight(b.pos))<=64
end

function F.clearSiege(u)
    u.siegeObjective=nil;u.siegeCommitted=nil;u.siegeGoal=nil;u.siegeGoalAt=nil
    u.siegeMotionPos=nil;u.siegeMotionAt=nil;u.siegeApproachAt=nil
    u.siegeResetPending=nil;u.siegeResetAt=nil
    u.siegeHitTarget=nil;u.siegeHitAt=nil
end

function F.rejectSiege(u,b,now,reason)
    u.siegeRejected=u.siegeRejected or {};u.siegeRejected[b.ent]=now+5
    F.log("PUSH_SIEGE_BLOCKED",tostring(F.call(Entity.GetIndex,u.ent)).." "..reason)
    F.clearSiege(u)
end

function F.siegeStandPoint(u,b,now)
    local pos=Entity.GetAbsOrigin(u.ent)
    if u.siegeGoal and now-(u.siegeGoalAt or 0)<1 and F.dist(pos,u.siegeGoal)>45 then return u.siegeGoal end
    local reach=F.attackReach(u.ent,b.ent)
    if not reach then return nil,"missing attack range" end
    local hull=F.call(NPC.GetHullRadius,b.ent) or 80
    local inner=math.max(120,hull+55)
    local radius=math.max(inner,reach-65)
    local points={}
    -- Search both attack rings; ground Z, not model origin, distinguishes base high ground.
    for _,r in ipairs({radius,math.max(inner,radius*0.65)}) do
        for i=0,23 do
            local angle=i*math.pi/12
            local p=F.ground(Vector(b.pos.x+math.cos(angle)*r,b.pos.y+math.sin(angle)*r,b.pos.z))
            if F.dist(p,b.pos)<=reach-20 and F.siegeLevel(p,b)
                and (not GridNav or F.call(GridNav.IsTraversable,p)~=false) then
                points[#points+1]={pos=p,score=F.dist(pos,p)}
            end
        end
    end
    table.sort(points,function(a,c) return a.score<c.score end)
    local goal,best
    for i=1,math.min(6,#points) do
        local row=points[i];local cost=row.score
        if GridNav and type(GridNav.BuildPath)=="function" then
            local path=F.call(GridNav.BuildPath,pos,row.pos,false)
            if type(path)~="table" or #path==0 or F.dist(path[#path],row.pos)>100 then cost=nil
            else
                cost=0;local previous=pos
                for _,step in ipairs(path) do cost=cost+F.dist(previous,step);previous=step end
            end
        end
        if cost and (not best or cost<best) then goal,best=row.pos,cost end
    end
    if goal then u.siegeGoal=F.copy(goal);u.siegeGoalAt=now;return goal end
    return nil,"no reachable same-height attack position"
end

function F.pushSiege(u,w,now,b,danger)
    local pos=Entity.GetAbsOrigin(u.ent);local reach=F.attackReach(u.ent,b.ent)
    local inReach=reach and F.dist(pos,b.pos)<=reach
    local level=F.siegeLevel(pos,b)
    local waveCommit=F.dist(pos,b.pos)<=1000 and F.call(NPC.IsTower,b.ent)==true and F.towerAlliedCreep(b,w)~=nil
    local hitCommit=u.siegeHitTarget==b.ent and now-(u.siegeHitAt or -100)<2 and F.dist(pos,b.pos)<=1000
    -- Outside attack reach, without a wave/hit commitment, hero danger still
    -- preserves the spirit for the next wave. Within reach it NEVER retreats.
    local committed=u.siegeObjective==b.ent and u.siegeCommitted and F.dist(pos,b.pos)<=1000
    if danger and not inReach and not waveCommit and not hitCommit and not committed then return false end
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
        local changed=u.mode~="siegeApproach" or not u.order or F.dist(u.order.goal,goal)>90
        u.mode="siegeApproach";u.status=not level and "Push: climb to building high ground" or "Push: approach tower / barracks"
        u.siegeResetPending=nil
        F.move(u,goal,now,changed);return true
    end
    u.siegeMotionPos=nil;u.siegeMotionAt=nil;u.siegeApproachAt=nil
    -- Enemy hero present => no deaggro distractions, attack structure all-out.
    -- Otherwise use one brief allied ATTACK_TARGET intent only after observed
    -- tower targeting. Never move behind creeps or exit the tower during siege.
    local resume=u.siegeResetPending;u.siegeResetPending=nil
    local aggressor=not danger and F.pushTowerAggressor(u,w,now) or nil
    local recipient=aggressor and F.towerAlliedCreep(aggressor,w) or nil
    local winding=(u.pushWindupUntil or 0)>now
    local readySoon=u.pushNextAttackAt and u.pushNextAttackAt<=now+0.12
    if not resume and recipient and not winding and not readySoon and now-(u.siegeResetAt or -100)>=2.5 then
        if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,recipient.pos,recipient.ent,now,true) then
            u.siegeResetPending=true;u.siegeResetAt=now;u.mode="siegeReset"
            u.status="Push: allied-creep aggro reset; remain under tower"
            F.log("PUSH_SIEGE_RESET",tostring(F.call(Entity.GetIndex,u.ent)));return true
        end
    end
    local changed=resume or u.mode~="siege" or not u.order or u.order.target~=b.ent
    u.mode="siege";u.status=danger and "Push: FULL SIEGE (ignore enemy hero)" or "Push: tower / barracks priority"
    F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,b.pos,b.ent,now,changed)
    return true
end

function F.recordTowerAggro(source,target,now)
    local u=target and S.units[target]
    if u and u.role=="push" and source and F.call(NPC.IsTower,source)==true then
        u.towerThreat={ent=source,untilAt=now+1.2}
    end
end

function F.pushTowerAggressor(u,w,now)
    for _,t in ipairs(w.towers) do
        if F.alive(t.ent) then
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
    -- Inside tower range alone is allowed. Only an actually targeting tower
    -- prevents a cover move that would step still closer toward its attack source.
    for _,t in ipairs(w.towers) do
        local target=Tower and F.call(Tower.GetAttackTarget,t.ent)
        local attacking=target==u.ent or (u.towerEvade and u.towerEvade==t.ent)
        if attacking and F.dist(to,t.pos)+20<F.dist(from,t.pos) then return t end
    end
end

function F.pushEvadeTower(u,w,now,tower)
    local pos=Entity.GetAbsOrigin(u.ent)
    local newThreat=u.towerEvade~=tower.ent
    if newThreat then u.towerResetCount=0;u.towerResetAt=nil end
    u.towerEvade=tower.ent;u.coverThreatSource=tower.ent
    local goal=F.findAllyCover(u,w,now,tower.pos,false)
    -- A-click an allied creep is an ATTACK_TARGET order, not a selection or
    -- FOLLOW order. Only attempt on actual observed tower aggro. One update
    -- later replace it with cover MOVE/HOLD, never leave an ally attack running.
    local recipient=F.towerAlliedCreep(tower,w)
    if recipient and (u.towerResetCount or 0)<2 and now-(u.towerResetAt or -10)>=1 then
        if F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,recipient.pos,recipient.ent,now,true) then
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
            local back=path and F.at(path,F.project(path,pos)-u.dir*400) or Entity.GetAbsOrigin(w.hero)
            length=math.max(1,F.dist(back,tower.pos));dx,dy=(back.x-tower.pos.x)/length,(back.y-tower.pos.y)/length
        end
        local radius=F.towerRadius(tower)+140
        goal=F.ground(Vector(tower.pos.x+dx*radius,tower.pos.y+dy*radius,pos.z))
    end
    local urgent=newThreat or resetPending or u.mode~="towerEvade"
    u.mode="towerEvade"
    local text=usingCover and "Push: tower targets spirit; behind allied creep" or "Push: tower targets spirit; leave attack range"
    u.status=text
    if F.dist(pos,goal)<=45 then F.holdFire(u,now,text) else F.move(u,goal,now,urgent) end
    if now-(u.lastTowerEvadeLog or -10)>1 then
        u.lastTowerEvadeLog=now
        F.log("PUSH_TOWER_AGGRO",string.format("unit=%s tower=%s cover=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(F.call(Entity.GetIndex,tower.ent)),tostring(usingCover)))
    end
end

function F.pushCreepCover(u,w,now)
    local risk=F.laneRisk(u,w,now)
    u.laneRisk=risk.reason
    if risk.heroRisk and F.alive(w.hero) then
        F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
        -- Keep tanking/attacking in front rather than exposing the hero.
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
        if (u.pushCoverWaitUntil or 0)>now then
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
        -- No usable ally: a short local escape along the assigned lane, not home.
        local path=S.paths[u.lane];local pos=Entity.GetAbsOrigin(u.ent)
        if path then goal=F.at(path,F.project(path,pos)-u.dir*450) end
        if risk.pos and (not goal or F.dist(goal,risk.pos)<F.dist(pos,risk.pos)+80) then
            local length=math.max(1,F.dist(pos,risk.pos))
            goal=F.ground(Vector(pos.x+(pos.x-risk.pos.x)/length*400,pos.y+(pos.y-risk.pos.y)/length*400,pos.z))
        end
        goal=goal or F.copy(pos)
    end
    local pos=Entity.GetAbsOrigin(u.ent)
    if F.pushCoverTowerBlocked(u,w,pos,goal) then
        F.holdFire(u,now,"Push: cover moves closer to attacking tower; waiting");return true
    end
    for _,v in ipairs(w.heroes) do
        if F.dist(goal,v.pos)<C.heroDanger then F.holdFire(u,now,"Push: cover near enemy hero; waiting");return true end
    end
    local urgent=not u.pushCoverActive or oldCover~=u.coverCreep
    u.pushCoverActive=true;u.pushCoverWaitUntil=nil
    local label=usingCover and "Push: behind allied creep; waiting for aggro switch" or "Push: drop creep aggro (no allied cover)"
    u.status=label;u.mode="pushCover"
    if F.dist(pos,goal)<=45 then F.holdFire(u,now,label)
    else F.move(u,goal,now,urgent) end
    if now-(u.lastPushCoverLog or -10)>1 then
        u.lastPushCoverLog=now
        F.log("PUSH_COVER_RETREAT",tostring(F.call(Entity.GetIndex,u.ent)).." "..label)
    end
    return true
end

function F.think(u,w,now)
    -- PUSH never retires merely for low health; discard legacy withdrawal state.
    u.retired=nil;u.safeGoal=nil
    if (u.pauseUntil or 0)>now then u.status="Manual control";return end
    local pos=Entity.GetAbsOrigin(u.ent);local path=S.paths[u.lane]
    local danger
    for _,e in ipairs(w.heroes) do if F.dist(pos,e.pos)<C.heroDanger then danger=e.pos;break end end
    -- A reachable tower/barracks takes precedence over hero/creep/tower retreat.
    local building=F.pushTowerTarget(u,w)
    local clearTarget=building and not F.pushNearbyWave(u,w) and F.pushEnemyWave(u,w) or nil
    if clearTarget then
        -- Tank enemy CREEPS in this exception. Enemy-hero danger retains the
        -- normal approach safety rule; close committed siege keeps its exception.
        local reach=F.attackReach(u.ent,building.ent)
        local close=reach and F.dist(pos,building.pos)<=reach
        if not danger or close or (u.siegeCommitted and F.dist(pos,building.pos)<=1000) then
            local changed=u.mode~="clearWave" or not u.order or u.order.target~=clearTarget.ent
            F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
            u.towerEvade=nil;u.towerResetPending=nil;u.siegeResetPending=nil;u.fleeUntil=nil;u.threat=nil
            u.mode="clearWave";u.status="Push: tank and clear enemy wave before building"
            F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,clearTarget.pos,clearTarget.ent,now,changed)
            return
        end
        u.fleeUntil=now+2;u.threat=F.copy(danger);F.retreat(u,now,"Retreat: enemy hero danger");return
    end
    if building and F.pushSiege(u,w,now,building,danger) then return end
    local hadReset=u.siegeResetPending
    F.clearSiege(u)
    if hadReset then F.holdFire(u,now,"Push: end allied reset; no eligible building") end
    if danger then
        F.clearLaneCover(u);u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
        u.towerEvade=nil;u.towerResetPending=nil;u.towerResetCount=nil;u.towerResetAt=nil;u.fleeUntil=now+2;u.threat=F.copy(danger)
    end
    if (u.fleeUntil or 0)>now then F.retreat(u,now,"Retreat: enemy hero danger");return end
    u.threat=nil
    local aggressor=F.pushTowerAggressor(u,w,now)
    if aggressor then F.pushEvadeTower(u,w,now,aggressor);return end
    if u.towerEvade then
        if u.towerResetPending then F.holdFire(u,now,"Push: end allied-creep aggro reset") end
        u.towerResetPending=nil;u.towerResetCount=nil;u.towerResetAt=nil
        u.towerEvade=nil;F.clearLaneCover(u);u.coverRejected=nil
        F.log("PUSH_TOWER_CLEAR",tostring(F.call(Entity.GetIndex,u.ent)).." tower no longer observed targeting spirit")
    end
    if F.pushCreepCover(u,w,now) then return end
    local wave,wd
    for _,a in ipairs(w.allies) do
        local d=F.dist(pos,a.pos)
        if d<=C.waveNear and F.sameLane(a.pos,u.lane) and (not wd or d<wd) then wave,wd=a,d end
    end
    local target,td
    for _,e in ipairs(w.enemies) do
        local d=F.dist(pos,e.pos)
        if d<1100 and F.sameLane(e.pos,u.lane) and not F.unsafe(e.pos,w) and not F.crossTower(pos,e.pos,w) and (not td or d<td) then target,td=e,d end
    end
    local progress=F.project(path,pos)
    local goal
    if wave then
        local front=F.project(path,wave.pos)
        for _,a in ipairs(w.allies) do
            if F.dist(a.pos,wave.pos)<650 and F.sameLane(a.pos,u.lane) then
                local s=F.project(path,a.pos)
                if (s-front)*u.dir>0 then front=s end
            end
        end
        goal=F.at(path,front-u.dir*200)
        u.status="Pushing with allied wave"
        -- Don't run far ahead of the available wave just to chase a creep.
        if target and (F.project(path,target.pos)-front)*u.dir>650 then target=nil end
    else goal=F.at(path,progress+u.dir*600);u.status="Solo lane clear" end
    if target then
        u.mode="attack"
        F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_TARGET,target.pos,target.ent,now,false);return
    end
    if wave then
        if F.dist(pos,goal)>180 then u.mode="move";F.move(u,goal,now,false)
        elseif u.mode~="hold" then u.mode="hold";F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,pos,nil,now,false) end
    else
        u.mode="push"
        F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,goal,nil,now,false)
    end
end

function F.coverDamage(source,target)
    local raw=F.call(NPC.GetTrueDamage,source)
    if type(raw)~="number" or raw<=0 then return nil end
    local armor=F.call(NPC.GetPhysicalArmorValue,target,false)
    local mult=F.call(NPC.GetArmorDamageMultiplier,target)
    if type(armor)=="number" then mult=1-0.06*armor/(1+0.06*math.abs(armor)) end
    if type(mult)~="number" or mult<=0 then return nil end
    return raw*mult
end

function F.unitNumber(e,key)
    if not S.unitKV and KV_LIB and type(KV_LIB.GetKV)=="function" then
        local all=F.call(KV_LIB.GetKV,KV_LIB,"npc_units")
        if type(all)=="table" then S.unitKV=all.DOTAUnits or all end
    end
    local rows=S.unitKV
    if not rows then return end
    local name=F.name(e);local seen={}
    for _=1,8 do
        if seen[name] then return end;seen[name]=true
        local row=rows[name];if type(row)~="table" then return end
        local n=tonumber(row[key]);if n then return n end
        name=row.include_keys_from;if type(name)~="string" then return end
    end
end

function F.attackPoint(e)
    local point=F.call(NPC.GetAttackAnimPoint,e)
    if type(point)~="number" or point<=0 then point=F.unitNumber(e,"AttackAnimationPoint") end
    if type(point)~="number" or point<=0 then return nil end
    local speed=F.call(NPC.GetAttackSpeed,e,false)
    if type(speed)=="number" and speed>10 then return math.max(0.03,point*100/speed) end
    local base=F.call(NPC.GetAttackTime,e)
    local interval=F.call(NPC.GetSecondsPerAttack,e,false)
    if type(base)=="number" and base>0 and type(interval)=="number" and interval>0 then point=point*interval/base end
    return point
end

function F.effectiveRange(e)
    -- The API exposes BASE range and BONUS range separately. Forged spirits can
    -- legitimately report base=0 while their usable range is entirely in bonus.
    local base=F.call(NPC.GetAttackRange,e)
    local bonus=F.call(NPC.GetAttackRangeBonus,e)
    base=type(base)=="number" and base==base and base or 0
    bonus=type(bonus)=="number" and bonus==bonus and bonus or 0
    if F.name(e)=="npc_dota_invoker_forged_spirit" then
        local dynamic=F.call(Entity.GetField,e,"m_iAttackRange")
        if type(dynamic)=="number" and dynamic>0 then return dynamic+bonus,"LIVE_ATTACK_RANGE_FIELD",base,bonus end
    end
    local total=base+bonus
    if total>0 then return total,"API_BASE_PLUS_BONUS",base,bonus end
    -- Prefer live unit metadata over invented fixed ranges if an API is unavailable.
    local kv=F.unitNumber(e,"AttackRange")
    if type(kv)=="number" and kv>0 and kv+bonus>0 then return kv+bonus,"LIVE_KV_PLUS_BONUS",base,bonus end
    if F.name(e)=="npc_dota_invoker_forged_spirit" then
        local u=S.units[e]
        local h=Heroes.GetLocal();local q=h and F.call(NPC.GetAbility,h,"invoker_quas")
        local level=(u and u.summonQuas) or (q and F.call(Ability.GetLevel,q))
        local ab=h and F.call(NPC.GetAbility,h,"invoker_forge_spirit")
        if ab and type(level)=="number" and level>=1 then
            -- Forge Spirit range is a Quas-indexed ability special, not unit base range.
            local value=F.call(Ability.GetSpecialValueFor,ab,"spirit_attack_range",math.floor(level)-1)
            if type(value)=="number" and value>0 then
                if u then u.forgeRange=u.forgeRange or value end
                return (u and u.forgeRange or value),"FORGE_SPECIAL_QUAS_"..tostring(level),base,bonus
            end
            -- Explicit versioned fallback, never pretend this is a live API value.
            -- odota/dotaconstants abilities.json: invoker_forge_spirit.spirit_attack_range.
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
    -- Attack range is not an inner arrival radius. Normal autoattacks stop at
    -- the range edge; subtracting 15 here made PUSH attacks never qualify.
    -- Match the reference's center-distance check with actual collision hulls.
    local a=F.call(NPC.GetHullRadius,source)
    local b=F.call(NPC.GetHullRadius,target)
    a=type(a)=="number" and math.max(0,a) or 0
    b=type(b)=="number" and math.max(0,b) or 0
    return range+a+b+2 -- numerical boundary tolerance only; no chase extension
end

function F.observeLaneHealth(w,now)
    local function sample(e)
        local hp=F.call(Entity.GetHealth,e)
        if type(hp)~="number" then return end
        local old=S.healthHistory[e]
        if old and now>old.at then
            local loss=old.hp-hp
            if loss>0 then old.rate=loss/math.max(0.03,now-old.at);old.hurt=now end
            if now-(old.hurt or -10)>1 then old.rate=0 end
            old.hp=hp;old.at=now
        else S.healthHistory[e]={hp=hp,at=now,rate=0} end
    end
    if F.alive(w.hero) then sample(w.hero) end
    for e in pairs(S.units) do sample(e) end
    for e in pairs(S.healthHistory) do if not F.alive(e) then S.healthHistory[e]=nil end end
    for e,r in pairs(S.creepIntent) do if r.untilAt<now or not F.alive(e) or not F.alive(r.target) then S.creepIntent[e]=nil end end

end

function F.nearManagedSpirit(pos,radius)
    for e in pairs(S.units) do
        if F.alive(e) and F.dist(pos,Entity.GetAbsOrigin(e))<=radius then return true end
    end
    return false
end

function F.creepAnimation(data)
    if not ui.enable:Get() or S.released or not data or not data.unit or not F.isAttackAnimation(data) then return end
    local source=data.unit
    if F.call(NPC.IsLaneCreep,source)~=true or not F.visible(source) then return end
    local w=S.world;if not w then return end
    local pos=Entity.GetAbsOrigin(source)
    if not F.nearManagedSpirit(pos,1500) then return end
    local target=F.call(NPC.FindFacingNPC,source,source,Enum.TeamType and Enum.TeamType.TEAM_ENEMY,20,1100)
    if not target or not F.alive(target) or not F.visible(target) or Entity.GetTeamNum(target)==Entity.GetTeamNum(source) then return end
    local now=F.now();local point=math.max(0.03,tonumber(data.castpoint) or F.attackPoint(source) or 0.3)
    local old=S.creepIntent[source]
    if old and now-(old.animationAt or -10)<point*0.7 then return end
    S.creepIntent[source]={target=target,untilAt=now+1.8,animationAt=now,evidence="facing_estimate"}

end

function F.heroHasNearbyLaneCreep(w)
    if not F.alive(w.hero) then return false end
    local hp=Entity.GetAbsOrigin(w.hero)
    for _,ally in ipairs(w.allies) do
        if F.alive(ally.ent) and Entity.GetTeamNum(ally.ent)==Entity.GetTeamNum(w.hero)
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
    for _,v in ipairs(w.enemies) do
        if F.alive(v.ent) and F.visible(v.ent) and F.dist(v.pos,pos)<1100 then
            local intent=S.creepIntent[v.ent]
            local current=intent and intent.untilAt>=now and intent.target
            local threat=current==u.ent
            local heroTarget=current==w.hero
            if hurt and now-(hurt.hurt or -10)<0.8 and F.dist(v.pos,pos)<800 then threat=true end
            local alternative=false
            local spiritD=F.dist(v.pos,pos);local heroD=F.dist(v.pos,heroPos)
            for _,ally in ipairs(w.allies) do
                if ally.ent~=current and F.alive(ally.ent) and F.dist(v.pos,ally.pos)<math.min(spiritD,heroD)+100 then
                    local ahp=F.call(Entity.GetHealth,ally.ent) or 0
                    if ahp>(F.coverDamage(v.ent,ally.ent) or 0)*1.5 then alternative=true;break end
                end
            end
            -- Estimate who would be exposed if this spirit kited away.
            local heroRisk=not heroHasCreeps and (heroTarget or (threat and not alternative and heroD<800))
            if threat or heroTarget then
                if spiritD<nearest or heroRisk then
                    result.pos=v.pos;result.source=v.ent;nearest=spiritD
                end
                result.threat=result.threat or threat
                result.heroRisk=result.heroRisk or heroRisk
            end
        end
    end
    result.reason=result.heroRisk and "SHIELD HERO" or (result.threat and "CREEP AGGRO" or "clear")
    return result
end

function F.clearLaneCover(u)
    if u.coverGoal then u.walkGoal=nil;u.walkStarted=nil end
    u.coverCreep=nil;u.coverGoal=nil;u.coverSince=nil;u.coverArrivedAt=nil
end

function F.allyCoverPoint(u,ally,w,threat,critical)
    local e=ally.ent
    if not F.regularAlliedCreep(e,w) then return end
    -- A tower cannot transfer its attacks to a creep outside its real range.
    if u.towerEvade then
        local towerPos=Entity.GetAbsOrigin(u.towerEvade)
        if F.dist(Entity.GetAbsOrigin(e),towerPos)>F.towerAttackRadius({ent=u.towerEvade}) then return end
    end
    local pos=Entity.GetAbsOrigin(u.ent);local ap=Entity.GetAbsOrigin(e)
    if F.dist(pos,ap)>850 or F.dist(ap,threat)>1000 then return end
    local health=F.call(Entity.GetHealth,e);local maximum=F.call(Entity.GetMaxHealth,e)
    local hit=F.coverDamage(u.coverThreatSource or u.ent,e)
    if type(health)~="number" or health<=0 then return end
    if type(maximum)=="number" and maximum>0 and health/maximum<0.25 then return end
    if hit and health<=hit*1.25 then return end
    local length=F.dist(ap,threat);if length<60 then return end
    local dx,dy=(ap.x-threat.x)/length,(ap.y-threat.y)/length
    local goal=F.ground(Vector(ap.x+dx*170,ap.y+dy*170,ap.z))
    -- Already behind this creep? Wait here rather than walk forward into aggro.
    local px,py=pos.x-ap.x,pos.y-ap.y
    if px*dx+py*dy>=90 and math.abs(px*dy-py*dx)<200 then goal=F.copy(pos) end
    if F.dist(goal,threat)+20<F.dist(pos,threat) then return end
    if u.role=="push" and u.lane and not F.sameLane(ap,u.lane) then return end
    if u.role=="push" then
        if F.pushCoverTowerBlocked(u,w,pos,goal) then return end
    elseif F.unsafe(goal,w) or F.crossTower(pos,goal,w,true) then return end
    for _,v in ipairs(w.heroes) do
        if F.dist(goal,v.pos)<((critical or u.role=="push") and C.heroDanger or 450) then return end
    end
    return goal
end

function F.findAllyCover(u,w,now,threat,critical)
    if not threat then return end
    u.coverRejected=u.coverRejected or {}
    for e,untilAt in pairs(u.coverRejected) do if untilAt<=now or not F.alive(e) then u.coverRejected[e]=nil end end
    if u.coverCreep and u.coverArrivedAt and now-u.coverArrivedAt>=0.8 then
        -- Aggro still present after waiting behind this creep: try another cover.
        u.coverRejected[u.coverCreep]=now+2
        F.log("PUSH_COVER_RETRY",tostring(F.call(Entity.GetIndex,u.ent)).." still targeted behind previous cover")
        F.clearLaneCover(u)
    end
    local best,bestGoal,bestScore
    for _,a in ipairs(w.allies) do
        if (u.coverRejected[a.ent] or 0)<=now then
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
    -- Keep the current valid creep to avoid thrashing between nearby attackers.
    local previous=u.mode=="clearWave" and u.order and u.order.target
    for _,v in ipairs(w.enemies) do
        if F.alive(v.ent) and F.visible(v.ent) and F.call(NPC.IsLaneCreep,v.ent)==true
            and Entity.GetTeamNum(v.ent)~=w.team then
            local current=F.call(Entity.GetAbsOrigin,v.ent)
            local d=current and F.dist(pos,current)
            if d and d<=1000 then
                if v.ent==previous then return {ent=v.ent,pos=current} end
                if not dist or d<dist then best={ent=v.ent,pos=current};dist=d end
            end
        end
    end
    return best
end
-- Documented Entity forward-position/rotation APIs; movement delta is a fallback
-- and takes priority while walking, so scouts lead the actual travel direction.
function F.followDirection(hero,now)
    local pos=Entity.GetAbsOrigin(hero);local previous=S.followMotion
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
            if vector then front=Vector(pos.x+vector.x*100,pos.y+vector.y*100,pos.z) end
        end
        local distance=front and F.dist(front,pos) or 0
        if distance>0.01 then dx,dy=(front.x-pos.x)/distance,(front.y-pos.y)/distance end
    end
    dx=dx or (previous and previous.dx) or (Entity.GetTeamNum(hero)==2 and 0.7071 or -0.7071)
    dy=dy or (previous and previous.dy) or dx
    S.followMotion={pos=F.copy(pos),at=now,dx=dx,dy=dy}
    return dx,dy
end
function F.followGoalSafe(u,goal,w)
    if GridNav and F.call(GridNav.IsTraversable,goal)==false then return false end
    if F.unsafe(goal,w) or F.crossTower(Entity.GetAbsOrigin(u.ent),goal,w,true) then return false end
    for _,v in ipairs(w.heroes) do if F.dist(goal,v.pos)<450 then return false end end
    return true
end
function F.scoutCell(pos)
    return tostring(math.floor(pos.x/400))..":"..tostring(math.floor(pos.y/400))
end
-- Visibility is local-team terrain visibility, never hidden-unit information.
function F.scoutFogScore(goal)
    local fog,known=0,0
    if not FogOfWar or type(FogOfWar.IsPointVisible)~="function" then return 0,0 end
    for i=0,8 do
        local point=goal
        if i>0 then
            local a=(i-1)*math.pi/4
            point=F.ground(Vector(goal.x+math.cos(a)*500,goal.y+math.sin(a)*500,goal.z))
        end
        local visible=F.call(FogOfWar.IsPointVisible,point)
        if type(visible)=="boolean" then
            known=known+1;if not visible then fog=fog+(i==0 and 3 or 1) end
        end
    end
    return fog,known
end
-- Estimate road junctions by separated walkable corridors. Wide open terrain
-- has one continuous opening, not a fictitious many-way intersection.
function F.scoutJunction(goal,now)
    if not GridNav or type(GridNav.IsTraversable)~="function" then return 0 end
    S.scoutJunctions=S.scoutJunctions or {}
    local key=tostring(math.floor(goal.x/192))..":"..tostring(math.floor(goal.y/192))
    local cached=S.scoutJunctions[key]
    if cached and now-cached.at<10 then return cached.branches end
    local open={};local known=true
    for i=1,16 do
        local a=(i-1)*math.pi/8;local clear=true
        for _,radius in ipairs({160,320,480}) do
            local point=F.ground(Vector(goal.x+math.cos(a)*radius,goal.y+math.sin(a)*radius,goal.z))
            local traversable=F.call(GridNav.IsTraversable,point)
            if type(traversable)~="boolean" then known=false;clear=false;break end
            if not traversable then clear=false;break end
        end
        open[i]=clear
    end
    local branches=0
    if known then
        for i=1,16 do if open[i] and not open[(i+14)%16+1] then branches=branches+1 end end
    end
    S.scoutJunctions[key]={at=now,branches=branches}
    return branches
end
-- Prefer actual lane paths when available, otherwise the retained lane
-- corridors plus currently visible creeps. These are geometric estimates.
function F.scoutLaneDistance(point,w)
    local distance=math.huge
    for _,path in ipairs(S.paths) do
        local _,d=F.project(path,point);distance=math.min(distance,d)
    end
    return distance
end
function F.scoutOffLane(point,w)
    if F.scoutLaneDistance(point,w)<C.scoutLaneMargin then return false end
    for _,list in ipairs({w.allies,w.enemies}) do
        for _,row in ipairs(list) do
            if F.alive(row.ent) and F.visible(row.ent) then
                local pos=F.call(Entity.GetAbsOrigin,row.ent)
                if pos and F.dist(point,pos)<500 then return false end
            end
        end
    end
    return true
end
function F.scoutRouteAcceptable(path,w)
    if not path or #path==0 then return false end
    local total,onLane,stretch,longest=0,0,0,0
    for i=2,#path do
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
    -- Allow leaving/crossing the lane, never a prolonged lane-road patrol.
    return longest<=1100 and (total<=1100 or onLane/math.max(1,total)<=0.60)
end
function F.scoutReachable(u,goal,w)
    local pos=Entity.GetAbsOrigin(u.ent)
    local path
    if GridNav and type(GridNav.BuildPath)=="function" then
        path=F.call(GridNav.BuildPath,pos,goal,false)
        if type(path)~="table" or #path==0 or F.dist(path[#path],goal)>=150 then return false end
        if F.dist(path[1],pos)>1 then
            local full={pos};for _,point in ipairs(path) do full[#full+1]=point end;path=full
        end
    else path={pos,goal} end
    return F.scoutRouteAcceptable(path,w)
end
function F.scoutElevation(goal)
    local z=F.siegeGroundHeight(goal);local lower=0;local low=z;local highPoint
    for _,radius in ipairs({320,640}) do
        for i=0,7 do
            local a=i*math.pi/4
            local point=F.ground(Vector(goal.x+math.cos(a)*radius,goal.y+math.sin(a)*radius,z))
            local height=F.siegeGroundHeight(point)
            if z-height>=64 then lower=lower+1;low=math.min(low,height) end
            if height-z>=64 and (not highPoint or height>highPoint.z) then highPoint=Vector(point.x,point.y,height) end
        end
    end
    -- A small single depression should not turn ordinary terrain into a hill.
    local elevated=lower>=3 and z-low>=64
    return elevated,z,math.max(0,z-low),highPoint
end
function F.scoutFallbackGoal(u,w,dx,dy)
    local hp=Entity.GetAbsOrigin(w.hero)
    for _,radius in ipairs({750,1100,1500}) do
        for i=0,11 do
            local a=i*math.pi/6
            local goal=F.ground(Vector(hp.x+(dx*math.cos(a)-dy*math.sin(a))*radius,
                hp.y+(dy*math.cos(a)+dx*math.sin(a))*radius,hp.z))
            if F.scoutOffLane(goal,w) and F.followGoalSafe(u,goal,w) and F.scoutReachable(u,goal,w) then return goal end
        end
    end
end
function F.pickScoutGoal(u,w,now,dx,dy,index,count)
    local hp=Entity.GetAbsOrigin(w.hero);local pos=Entity.GetAbsOrigin(u.ent)
    local step=u.scoutStep or 0
    local sector=360/math.max(1,count)
    local offsets={0,-0.32,0.32,-0.16,0.16}
    local angle=count==1 and (90+step*60) or (90+(index-1)*sector+offsets[step%5+1]*sector)
    local radii={2100,2450,1700,2250,1900};local radius=radii[step%5+1]
    S.scoutVisits=S.scoutVisits or {}
    for key,row in pairs(S.scoutJunctions or {}) do if now-row.at>30 then S.scoutJunctions[key]=nil end end
    for key,at in pairs(S.scoutVisits) do if now-at>120 then S.scoutVisits[key]=nil end end
    u.scoutRejected=u.scoutRejected or {}
    for key,untilAt in pairs(u.scoutRejected) do if untilAt<=now then u.scoutRejected[key]=nil end end
    local candidates={};local seen={}
    local function consider(goal)
        local hpDistance=F.dist(hp,goal)
        local fineKey=tostring(math.floor(goal.x/100))..":"..tostring(math.floor(goal.y/100))
        if seen[fineKey] or hpDistance>C.scoutRadius-30 or hpDistance<650 then return end
        seen[fineKey]=true
        local key=F.scoutCell(goal)
        if u.scoutRejected[key] or not F.scoutOffLane(goal,w) or not F.followGoalSafe(u,goal,w) then return end
        local visited=S.scoutVisits[key]
        local fog,known=F.scoutFogScore(goal)
        local branches=F.scoutJunction(goal,now)
        local junction=branches>=3 and branches<=6
        local elevated,height,drop=F.scoutElevation(goal)
        local highBonus=elevated and (700+math.min(256,drop)) or 0
        -- Coverage first; with comparable darkness choose a reachable off-lane
        -- hill / road-junction overlook, never a lane or unreachable cliff top.
        local score=fog*1000+highBonus+(junction and 450 or 0)+hpDistance*0.15-F.dist(pos,goal)*0.025
            -(visited and math.max(0,90-(now-visited))*10 or 0)
        for _,other in pairs(S.units) do
            if other~=u and other.followTask=="scout" and other.followGoal and F.dist(goal,other.followGoal)<650 then score=score-600 end
        end
        candidates[#candidates+1]={goal=goal,score=score,fog=fog,known=known,branches=branches,junction=junction,
            elevated=elevated,height=height,drop=drop,laneDistance=F.scoutLaneDistance(goal,w)}
    end
    for _,scale in ipairs({1,0.80,0.60}) do
        for _,offset in ipairs(count==1 and {0,-45,45,-90,90,180} or {0,-18,18}) do
            local r=math.min(C.scoutRadius-50,radius*scale)
            local a=(angle+offset)*math.pi/180
            local fx,fy=dx*math.cos(a)-dy*math.sin(a),dy*math.cos(a)+dx*math.sin(a)
            local goal=F.ground(Vector(hp.x+fx*r,hp.y+fy*r,hp.z))
            consider(goal)
            -- Sample the actual higher side near each seed, not the unit model Z.
            local _,_,_,higher=F.scoutElevation(goal)
            if higher then consider(higher) end
        end
    end
    table.sort(candidates,function(a,b) return a.score>b.score end)
    for _,row in ipairs(candidates) do
        if F.scoutReachable(u,row.goal,w) then return row.goal,row end
    end
end
function F.followFormation(w,now)
    local group={}
    for e,u in pairs(S.units) do if u.role=="follow" and F.alive(e) then group[#group+1]=u end end
    table.sort(group,function(a,b) return (F.call(Entity.GetIndex,a.ent) or 0)<(F.call(Entity.GetIndex,b.ent) or 0) end)
    if not F.alive(w.hero) then for _,u in ipairs(group) do u.followGoal=nil end;return end
    local hp=Entity.GetAbsOrigin(w.hero);local dx,dy=F.followDirection(w.hero,now)
    for i,u in ipairs(group) do
        u.followSlot=i
        local task=i==1 and "escort" or "scout"
        if u.followTask~=task then
            u.followTask=task;u.followGoal=nil;u.scoutAnchor=nil;u.scoutStep=0;u.scoutArrivedAt=nil;u.scoutReplan=true
        end
        if task=="escort" then
            local goal
            for _,scale in ipairs({1,0.75,0.5,0.25}) do
                local candidate=F.ground(Vector(hp.x+dx*C.escortDistance*scale,hp.y+dy*C.escortDistance*scale,hp.z))
                if F.followGoalSafe(u,candidate,w) then goal=candidate;break end
            end
            u.followGoal=goal or F.ground(F.copy(hp))
        elseif (u.pauseUntil or 0)<=now then
            local count=#group-1
            local replan=u.scoutReplan or not u.followGoal or not u.scoutAnchor
                or F.dist(hp,u.scoutAnchor)>450 or u.scoutCount~=count
                or (u.scoutArrivedAt and now-u.scoutArrivedAt>=(u.scoutWatchSeconds or 3))
                or now>=(u.scoutExpires or 0)
            if not replan and now>=(u.scoutSafetyAt or 0) then
                u.scoutSafetyAt=now+0.5
                replan=not F.followGoalSafe(u,u.followGoal,w) or F.dist(u.followGoal,hp)>C.scoutRadius
                    or (not u.scoutNoGoal and not F.scoutOffLane(u.followGoal,w))
            end
            if replan then
                local goal,info=F.pickScoutGoal(u,w,now,dx,dy,i-1,count)
                u.scoutGoalInfo=info
                u.scoutWatchSeconds=info and info.elevated and (info.junction and 7 or 5) or (info and info.junction and 6 or 3)
                u.scoutStep=(u.scoutStep or 0)+1;u.scoutCount=count
                u.scoutAnchor=F.copy(hp);u.scoutArrivedAt=nil;u.scoutReplan=nil
                u.scoutExpires=now+(goal and 20 or 2);u.scoutSafetyAt=now+0.5
                if not goal then goal=F.scoutFallbackGoal(u,w,dx,dy) end
                u.scoutNoGoal=goal==nil
                u.followGoal=goal or F.copy(Entity.GetAbsOrigin(u.ent))
                u.scoutProgressPos=F.copy(Entity.GetAbsOrigin(u.ent));u.scoutProgressAt=now
                F.log("SCOUT_WAYPOINT",string.format("unit=%s range=%.0f slot=%d/%d step=%d",tostring(F.call(Entity.GetIndex,u.ent)),F.dist(hp,u.followGoal),i-1,count,u.scoutStep))
                F.log("SCOUT_VISION",string.format("unit=%s fogWeight=%s visibilitySamples=%s roadBranches=%s watchSeconds=%s elevated=%s groundZ=%s laneDistance=%s",tostring(F.call(Entity.GetIndex,u.ent)),tostring(info and info.fog),tostring(info and info.known),tostring(info and info.branches),tostring(u.scoutWatchSeconds),tostring(info and info.elevated),tostring(info and info.height),tostring(info and info.laneDistance)))
            end
        end
    end
end
function F.scoutThink(u,w,now,attackAnimation)
    local pos=Entity.GetAbsOrigin(u.ent);local goal=u.followGoal
    -- Animation may precede IsAttacking updating on the client.
    if attackAnimation and (not goal or not F.alive(w.hero) or F.dist(pos,goal)<=120) then
        if now-(u.scoutCancelAt or -10)>=0.15 then
            u.scoutCancelAt=now
            F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION,pos,nil,now,true)
        end
        u.status="Scout: hold vision, no attacks";return
    end
    if not goal or not F.alive(w.hero) then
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
            u.scoutArrivedAt=now;S.scoutVisits=S.scoutVisits or {};S.scoutVisits[F.scoutCell(pos)]=now
        end
        u.mode="scoutWatch"
        F.holdFire(u,now,u.scoutGoalInfo and u.scoutGoalInfo.elevated and "Scout: watch from off-lane high ground" or
            (u.scoutGoalInfo and u.scoutGoalInfo.junction and "Scout: watch off-lane junction" or "Scout: watch newly revealed area"))
        return
    end
    if not u.scoutProgressPos or F.dist(pos,u.scoutProgressPos)>70 then u.scoutProgressPos=F.copy(pos);u.scoutProgressAt=now end
    if now-(u.scoutProgressAt or now)>4 then
        u.scoutRejected=u.scoutRejected or {};u.scoutRejected[F.scoutCell(goal)]=now+15
        u.scoutReplan=true;u.scoutProgressAt=now
    end
    local changed=u.mode~="scoutPatrol"
    local cancel=attacking and now-(u.scoutCancelAt or -10)>=0.15
    if cancel then u.scoutCancelAt=now end
    u.mode="scoutPatrol";u.status="Scout: off-lane fog / high ground, no attacks"
    local old=u.order
    if changed or cancel or not old or old.kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or F.dist(old.goal,goal)>110 then
        F.move(u,goal,now,changed or cancel)
    end
end
function F.followThink(u,w,now)
    if (u.pauseUntil or 0)>now then u.status="Follow: manual control";return end
    local pos=Entity.GetAbsOrigin(u.ent)
    local attacking=F.call(NPC.IsAttacking,u.ent)==true
    if not F.alive(w.hero) or not u.followGoal then
        if u.followTask=="scout" then F.scoutThink(u,w,now);return end
        u.status="Follow: waiting for hero; attacks allowed"
        if not attacking and (not u.order or u.order.kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE) then
            F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,pos,nil,now,true)
        end
        return
    end
    local hp=Entity.GetAbsOrigin(w.hero);local heroDistance=F.dist(pos,hp)
    local scout=u.followTask=="scout"
    local leash=scout and C.scoutRadius or C.heroLeash
    if heroDistance>leash then u.followReturning=true end
    if u.followReturning and heroDistance<=(scout and C.scoutRadius-300 or C.escortDistance+100) then u.followReturning=nil end
    if u.followReturning then
        -- Recall overrides chasing only outside the hero-centered patrol leash.
        local radius=scout and 1750 or C.escortDistance
        local length=math.max(1,heroDistance)
        local goal
        for _,r in ipairs({radius,radius*0.6,200}) do
            local candidate=F.ground(Vector(hp.x+(pos.x-hp.x)/length*r,hp.y+(pos.y-hp.y)/length*r,hp.z))
            if F.followGoalSafe(u,candidate,w) then goal=candidate;break end
        end
        goal=goal or F.ground(F.copy(hp))
        local urgent=u.mode~="followReturn" or now-(u.lastFollowUrgent or -10)>=0.5
        if urgent then u.lastFollowUrgent=now end
        u.mode="followReturn";u.status=scout and "Scout: return inside hero2500" or "Escort: catch up with hero"
        F.move(u,goal,now,urgent);return
    end
    if scout then F.scoutThink(u,w,now);return end
    -- The escort still fights normally; only scouts have a no-attack role.
    if attacking then
        u.status="Escort: fighting near hero";return
    end
    local mode="escortFollow"
    local changed=u.mode~=mode
    u.mode=mode;u.status="Escort: ahead of hero600"
    -- Attack-move permits normal acquisition and fighting along the route.
    -- At an unchanged endpoint do not refresh orders into repeated windup resets.
    local old=u.order
    local needs=changed or not old or old.kind~=Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE
        or F.dist(old.goal,u.followGoal)>110
    if needs then F.order(u,Enum.UnitOrder.DOTA_UNIT_ORDER_ATTACK_MOVE,u.followGoal,nil,now,changed) end
end
function F.toggleMode(now)
    S.released=false
    if #S.paths==0 then F.paths() end
    F.scan(now)
    local anyPush=false;local sx,sy,n=0,0,0
    for e,u in pairs(S.units) do
        anyPush=anyPush or u.role=="push"
        local pos=Entity.GetAbsOrigin(e);sx=sx+pos.x;sy=sy+pos.y;n=n+1
    end
    local role=anyPush and "follow" or "push"
    local lane=n>0 and F.nearestLane(Vector(sx/n,sy/n,0)) or 2
    for _,u in pairs(S.units) do
        F.clearLaneCover(u);F.clearSiege(u)
        u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
        u.towerEvade=nil;u.towerThreat=nil;u.towerResetPending=nil;u.towerResetCount=nil;u.towerResetAt=nil
        u.fleeUntil=nil;u.threat=nil;u.siegeRejected=nil;u.followGoal=nil;u.followTask=nil;u.followReturning=nil;u.scoutReplan=nil
        u.pushWindupUntil=nil;u.pushNextAttackAt=nil;u.order=nil;u.mode=nil
        u.role=role;u.lane=lane;u.status=role=="push" and "Pushing lane" or "Following hero"
        local kind=role=="follow" and Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or Enum.UnitOrder.DOTA_UNIT_ORDER_HOLD_POSITION
        F.order(u,kind,Entity.GetAbsOrigin(u.ent),nil,now,true)
    end
    S.message=role=="push" and "All spirits: PUSH" or "All spirits: FOLLOW (escort + scouts2500)"
    F.log("MODE",S.message)
end
function F.projectile(data)
    if not ui.enable:Get() or S.released or not data or not data.isAttack or not data.source or not data.target then return end
    local now=F.now();F.recordTowerAggro(data.source,data.target,now)
    if F.call(NPC.IsLaneCreep,data.source)==true and F.visible(data.source)
        and F.nearManagedSpirit(Entity.GetAbsOrigin(data.source),1500) then
        S.creepIntent[data.source]={target=data.target,untilAt=now+1.8,evidence="projectile_confirmed"}
    end
    local own=S.units[data.source]
    if own and own.role=="push" then
        local point=F.attackPoint(own.ent) or 0.3
        own.pushNextAttackAt=now+math.max(0.05,(F.call(NPC.GetSecondsPerAttack,own.ent,false) or 1.35)-point)
        own.pushWindupUntil=nil
    end
end
function script.OnProjectile(data) pcall(F.projectile,data) end
function script.OnProjectileLoc(data) pcall(F.projectile,data) end
function script.OnEntityHurt(data)
    if not ui.enable:Get() or S.released or not data or not data.source or not data.target then return end
    F.recordTowerAggro(data.source,data.target,F.now())
    local own=S.units[data.source]
    if own and own.role=="push" and F.isSiegeBuilding(data.target) and (data.damage or 0)>0 then
        own.siegeHitTarget=data.target;own.siegeHitAt=F.now()
    end
    if F.call(NPC.IsLaneCreep,data.source)==true and F.visible(data.source)
        and F.nearManagedSpirit(Entity.GetAbsOrigin(data.source),1500) then
        S.creepIntent[data.source]={target=data.target,untilAt=F.now()+1.5,evidence="hurt_confirmed"}
    end
end
function F.isAttackAnimation(data)
    if not data then return false end
    local name=tostring(data.sequenceName or ""):lower()
    if name~="" then return name:find("attack",1,true)~=nil end
    local ga=Enum.GameActivity;local activity=data.activity
    return ga and activity and ((ga.ACT_DOTA_ATTACK and activity==ga.ACT_DOTA_ATTACK)
        or (ga.ACT_DOTA_ATTACK2 and activity==ga.ACT_DOTA_ATTACK2)) or false
end
function script.OnUnitAnimation(data)
    if not ui.enable:Get() or S.released or not data or not data.unit or not F.isAttackAnimation(data) then return end
    F.creepAnimation(data)
    local own=S.units[data.unit];local now=F.now()
    if not own or (own.pauseUntil or 0)>now or Input.IsInputCaptured() then return end
    if own.role=="follow" and own.followTask=="scout" then
        if S.world then F.scoutThink(own,S.world,now,true) end
    elseif own.role=="push" and now>=(own.pushNextAttackAt or 0)-0.08 then
        local point=math.max(0.03,tonumber(data.castpoint) or F.attackPoint(own.ent) or 0.3)
        own.pushWindupUntil=now+point
        own.pushNextAttackAt=now+math.max(point,F.call(NPC.GetSecondsPerAttack,own.ent,false) or 1.35)
    end
end
function F.manual(data)
    if S.sending or not data or data.identifier==C.tag then return end
    local list={}
    if S.units[data.npc] then list[1]=data.npc
    elseif type(data.npc)=="table" then for _,e in pairs(data.npc) do if S.units[e] then list[#list+1]=e end end end
    if data.npc==nil then
        local player=data.player or Players.GetLocal()
        for _,e in pairs((player and F.call(Player.GetSelectedUnits,player)) or {}) do if S.units[e] then list[#list+1]=e end end
    end
    for _,e in ipairs(list) do
        local u=S.units[e];F.clearLaneCover(u);F.clearSiege(u)
        u.coverRejected=nil;u.pushCoverActive=nil;u.pushCoverWaitUntil=nil
        u.towerEvade=nil;u.towerThreat=nil;u.towerResetPending=nil;u.towerResetCount=nil;u.towerResetAt=nil
        u.pauseUntil=F.now()+C.manualPause;u.order=nil;u.mode=nil
        S.manualPauses=S.manualPauses or {};S.manualPauses[e]=u.pauseUntil
    end
end
function script.OnPrepareUnitOrders(data) pcall(F.manual,data);return true end
function script.OnAddUnitOrder(data) pcall(F.manual,data);return true end
function F.reset()
    S.units={};S.manualPauses={};S.creepIntent={};S.healthHistory={};S.followMotion=nil;S.scoutVisits={};S.scoutJunctions={}
    S.pending=nil;S.discovery=nil;S.world=nil;S.paths={};S.towers={};S.buildings={};S.livePaths=nil;S.fallback=nil
    S.nextScan=0;S.nextThink=0;S.session=nil;S.released=false;S.message="Ready: PUSH / FOLLOW"
end
function script.OnGameEnd() F.reset() end
function F.update()
    if not Engine.IsInGame() then F.reset();return end
    if not ui.enable:Get() then if S.pending or next(S.units) then F.release() end;return end
    local now=F.now()
    if F.call(ui.stop.IsPressed,ui.stop)==true then F.release();return end
    if F.call(ui.mode.IsPressed,ui.mode)==true and not Input.IsInputCaptured() then F.toggleMode(now) end
    if F.call(ui.key.IsPressed,ui.key)==true and not Input.IsInputCaptured() then
        local hero=F.hero();if hero then if not NX.heroBusy() then F.start(hero,now) else S.message="Ice Wall route active; press summon again after completion" end else S.message="A living Invoker is required" end
    end
    if not NX.heroBusy() then F.summon(now) end
    if S.released and not S.pending then return end
    if #S.paths==0 then F.paths() end
    if now>=S.nextScan then S.nextScan=now+C.scan;F.scan(now) end
    if not S.world or Input.IsInputCaptured() then return end
    F.observeLaneHealth(S.world,now)
    if now<S.nextThink then return end
    S.nextThink=now+C.think
    local hero=Heroes.GetLocal();local player=Players.GetLocal();local pid=player and F.call(Player.GetPlayerID,player)
    F.followFormation(S.world,now)
    for e,u in pairs(S.units) do
        if not hero or not F.owned(e,hero,pid) then S.units[e]=nil
        elseif u.role=="follow" then F.followThink(u,S.world,now)
        else F.think(u,S.world,now) end
    end
end
function script.OnUpdate()
    pcall(F.copyStatus)
    local ok,err=pcall(F.update)
    if not ok then
        S.sending=false;S.pending=nil;S.units={};S.discovery=nil;S.released=true
        S.message="Runtime error: "..tostring(err);F.log("ERROR",S.message)
    end
end
function script.OnDraw()
    if not ui.enable:Get() then return end
    pcall(function()
        if not F.font then F.font=Render.LoadFont("Inter",0,400) end
        if ui.status:Get() then
            for e,u in pairs(S.units) do
                if F.alive(e) then
                    local pos=Entity.GetAbsOrigin(e);local offset=F.call(NPC.GetHealthBarOffset,e) or 150
                    local screen,visible=Render.WorldToScreen(Vector(pos.x,pos.y,pos.z+offset+35))
                    if screen and visible then
                        local text=(u.role=="push" and "PUSH" or (u.followTask=="scout" and "FOLLOW | SCOUT" or "FOLLOW | ESCORT"))..((u.pauseUntil or 0)>F.now() and " | MANUAL" or "")
                        local size=F.call(Render.TextSize,F.font,13,text);local x=screen.x-(size and size.x/2 or #text*3.2)
                        Render.Text(F.font,13,text,Vec2(x+1,screen.y+1),Color(0,0,0,220))
                        Render.Text(F.font,13,text,Vec2(x,screen.y),u.role=="push" and Color(255,195,100,245) or Color(111,214,111,245))
                    end
                end
            end
        end
        if ui.debug:Get() then
            Render.Text(F.font,10,"Forge Lane v1.36 | "..S.message,Vec2(25,210),Color(111,214,111,240))
            local y=224
            for _,u in pairs(S.units) do Render.Text(F.font,10,u.role.." | "..u.status,Vec2(25,y),Color(235,235,235,230));y=y+12 end
        end
    end)
end
script.__nexusLogSnapshot=function() F.exportLog();return S.logSnapshot end
script.__nexusStatus=function() return tostring(S.message or "Ready") end
return script

end)


-- ================== EMBEDDED CURSOR ==================
NX.add("cursor","Cursor Cast","Self-cast toward your mouse.","v1.0-suite",function(Menu,Input)
-- Adapted from GT-not-GD/Store forcecookies.lua. Native suite controls;
-- add Caduceus, numeric self targets, explicit order filtering and pending cleanup.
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
local function clear() pending=nil end
local function valid(ent)
 return ent~=nil and type(ent)~="number" and not Entity.IsDormant(ent)
end
local function time() return GlobalVars.GetCurTime() end
local function channeling(me)
 return NPC.IsChannellingAbility(me) or NPC.HasModifier(me,"modifier_teleporting")
end
local function enabled(ability)
 local family=targetAbilities[Ability.GetName(ability)]
 return ui.enabled:Get() and ((family=="force" and ui.force:Get()) or (family=="cookie" and ui.cookie:Get()))
end
local function order(player,me,kind,target,pos,ability,queue)
 sending=true
 local ok,result=pcall(Player.PrepareUnitOrders,player,kind,target,pos,ability,Enum.PlayerOrderIssuer.DOTA_ORDER_ISSUER_HERO_ONLY,me,queue)
 sending=false
 if not ok or result==false then error("Cursor Cast order submission failed: "..tostring(result)) end
end
local function begin(orders)
 if sending then return true end
 if not ui.enabled:Get() then clear();return true end
 if not orders then return true end
 -- A new local manual move/stop cancels the pending redirect; internal orders
 -- bypass this path via sending, and unrelated units' orders cannot cancel it.
 if pending and (not orders.identifier or orders.identifier=="") and
    (not orders.npc or orders.npc==pending.hero or orders.npc==Entity.GetIndex(pending.hero)) and
    (orders.order==Enum.UnitOrder.DOTA_UNIT_ORDER_STOP or orders.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION or orders.order==Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION) then
  clear();return true
 end
 -- Do not redirect STOP/move/toggle/other orders that happen to carry a handle.
 if orders.order~=Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET then return true end
 if not valid(orders.ability) or not enabled(orders.ability) then return true end
 local me=Heroes.GetLocal()
 if not valid(me) or not Entity.IsAlive(me) then return true end
 -- Never rotate/cast for somebody else's ordered unit.
 if orders.npc and orders.npc~=me and orders.npc~=Entity.GetIndex(me) then return true end
 local target=orders.target
 local selfTarget=(target==me) or (type(target)=="number" and target==Entity.GetIndex(me))
 if not selfTarget then return true end
 if not Ability.IsCastable(orders.ability,NPC.GetMana(me)) then return true end
 -- Preserve the upstream protection: do not break channels/teleports.
 if channeling(me) then clear();return false end
 local player=Players.GetLocal();local cursor=Input.GetWorldCursorPos()
 if not player or not cursor then clear();return true end
 pending={hero=me,ability=orders.ability,pos=Vector(cursor.x,cursor.y,cursor.z),deadline=time()+0.5}
 if not NPC.IsStunned(me) then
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
 if not ui.enabled:Get() or not valid(p.ability) or not enabled(p.ability) then clear();return end
 local me=Heroes.GetLocal()
 if me~=p.hero or not valid(me) or not Entity.IsAlive(me) then clear();return end
 if channeling(me) then clear();return end
 if NPC.IsStunned(me) then p.deadline=time()+0.5;return end
 if time()>p.deadline or not Ability.IsCastable(p.ability,NPC.GetMana(me)) then clear();return end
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
 local dot=tl<1 and 1 or (fx*tx+fy*ty)/(fl*tl)
 if dot>0.96 then
  local ability=p.ability
  -- Synchronous callback recursion bypass; clear before issuing queued cast.
  clear()
  order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_STOP,nil,Vector(0,0,0),nil,false)
  order(player,me,Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_TARGET,me,Vector(0,0,0),ability,true)
 end
end
function cursorCaster.OnUpdate()
 local ok,err=pcall(update)
 if not ok then clear();sending=false;if Log and Log.Write then pcall(Log.Write,"[Cursor Cast] "..tostring(err)) end end
end
function cursorCaster.OnGameEnd() clear();sending=false end
ui.enabled:SetCallback(function() if not ui.enabled:Get() then clear() end end)
ui.force:SetCallback(function() if pending and not enabled(pending.ability) then clear() end end)
ui.cookie:SetCallback(function() if pending and not enabled(pending.ability) then clear() end end)
return cursorCaster

end)

-- Stock-image category footer; no suite settings/diagnostic page.
NX.sidebar={selected=read("sidebar_selected","heroes"),enabled={},drawn=false,armed=false,wasOpen=false,firstOpen=false,eatMouse=false,mode="navigation",imageHandles={},imageSources={},frameCalls=0,paintCalls=0}
NX.categoryDefs={
 {id="heroes",label="Heroes",entry="icewall",section="Hero List",fallback="H"},
 {id="equipment",label="Items",entry="armlet",section="Item List",fallback="I"},
 {id="courier",label="Courier",entry="courier",section="Courier List",fallback="C"}
}
local function definition(id)
 for i,c in ipairs(NX.categoryDefs) do if c.id==id then return c,i end end
end
if not definition(NX.sidebar.selected) then NX.sidebar.selected="heroes" end
local anyCategory=false
for _,c in ipairs(NX.categoryDefs) do NX.sidebar.enabled[c.id]=read("sidebar_filter/"..c.id,"1")~="0";if NX.sidebar.enabled[c.id] then anyCategory=true end end
-- Old releases could leave only Settings enabled. Recover a real module category.
if not anyCategory then NX.sidebar.enabled.heroes=true;write("sidebar_filter/heroes","1") end
function NX.loadSidebarImages()
 for _,c in ipairs(NX.categoryDefs) do
  local handle,path=NX.gameImage(c.id)
  NX.sidebar.imageHandles[c.id]=handle;NX.sidebar.imageSources[c.id]=path
 end
end
local function supportsVisible(handle)
 if not handle then return false end
 local ok,result=pcall(function() if type(handle.Visible)~="function" then return false end;handle:Visible(true);return true end)
 return ok and result==true
end
function NX.detectSidebarFiltering()
 local sections,entries=true,true
 for _,c in ipairs(NX.categoryDefs) do
  if not supportsVisible(NX.sections[c.id]) then sections=false end
  if not supportsVisible(NX.entries[c.entry]) then entries=false end
  if c.id=="equipment" and not supportsVisible(NX.entries.cursor) then entries=false end
 end
 NX.sidebar.mode=sections and "sections" or entries and "entries" or "navigation"
 if NX.sidebar.mode=="navigation" then
  safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_MODE=navigation; native section/list-entry Visible is unavailable. Category icons OPEN entries; they do not hide the list.")
 else safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_MODE="..NX.sidebar.mode.."; native sidebar visibility setters accepted the capability probe (visual result still needs host verification).") end
end
function NX.restoreSidebar()
 for _,c in ipairs(NX.categoryDefs) do
  pcall(function() NX.sections[c.id]:Visible(true) end)
  pcall(function() NX.entries[c.entry]:Visible(true) end)
  if c.id=="equipment" then pcall(function() NX.entries.cursor:Visible(true) end) end
 end
end
function NX.applySidebarFilters()
 if NX.sidebar.mode=="navigation" then return false end
 local ok=true
 for _,c in ipairs(NX.categoryDefs) do
  local handle=NX.sidebar.mode=="sections" and NX.sections[c.id] or NX.entries[c.entry]
  local success=pcall(function() handle:Visible(NX.sidebar.enabled[c.id]) end)
  if not success then ok=false end
  if NX.sidebar.mode=="entries" and c.id=="equipment" then
   if not pcall(function() NX.entries.cursor:Visible(NX.sidebar.enabled.equipment) end) then ok=false end
  end
 end
 if not ok then NX.restoreSidebar();NX.sidebar.mode="navigation";safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_FILTER failed; requested all native entries visible and switched to navigation mode.") end
 return ok
end
function NX.openSidebarCategory(id,source)
 local c=definition(id);if not c then return false end
 if NX.sidebar.opening then return true end
 NX.sidebar.opening=true
 if NX.sidebar.mode~="navigation" and not NX.sidebar.enabled[id] then NX.sidebar.enabled[id]=true;write("sidebar_filter/"..id,"1");NX.applySidebarFilters() end
 local target=NX.sidebarDefaultTabs[id]
 local ok,err=pcall(function() assert(target,"missing native category tab");target:Open() end)
 if not ok then NX.sidebar.opening=false;NX.sidebar.armed=false;safe(Log and Log.Write,"[DOTA2 Assistant Suite] SIDEBAR_OPEN error="..tostring(err));return false end
 NX.sidebar.selected=id;NX.sidebar.armed=true;NX.sidebar.railPending=false;write("sidebar_selected",id)
 NX.sidebar.opening=false
 return true
end
function NX.clickSidebarCategory(id)
 local c=definition(id);if not c then return false end
 if NX.sidebar.mode=="navigation" then return NX.openSidebarCategory(id,"footer-navigation") end
 local enabledCount=0;for _,other in ipairs(NX.categoryDefs) do if NX.sidebar.enabled[other.id] then enabledCount=enabledCount+1 end end
 if NX.sidebar.enabled[id] and enabledCount<=1 then return NX.openSidebarCategory(id,"keep-last-category") end
 NX.sidebar.enabled[id]=not NX.sidebar.enabled[id];write("sidebar_filter/"..id,NX.sidebar.enabled[id] and "1" or "0")
 if not NX.applySidebarFilters() then return NX.openSidebarCategory(id,"filter-fallback") end
 if NX.sidebar.enabled[id] then return NX.openSidebarCategory(id,"footer-filter") end
 if NX.sidebar.selected==id then
  for _,other in ipairs(NX.categoryDefs) do if NX.sidebar.enabled[other.id] then return NX.openSidebarCategory(other.id,"remaining-filter") end end
 end
 return true
end
function NX.sidebarGeometry()
 local p=safe(HOST_MENU.Pos);local z=safe(HOST_MENU.Size)
 if not p or not z then return nil end
 local ok,x,y,w,h=pcall(function() return p.x,p.y,z.x,z.y end)
 if not ok or type(x)~="number" or type(y)~="number" or type(w)~="number" or type(h)~="number" then return nil end
 local scale=safe(HOST_MENU.Scale);scale=type(scale)=="number" and scale/100 or 1;scale=math.max(.5,math.min(3,scale))
 if w<240*scale or h<120*scale then return nil end
 return {x=x+62*scale,y=y+h-44*scale,w=146*scale,h=32*scale,s=scale,mx=x,my=y,mw=w,mh=h}
end
local function cursorXY()
 local a,b=safe(HOST_INPUT and HOST_INPUT.GetCursorPos)
 if type(a)=="number" then return a,b or -99999 end
 if a then local ok,x,y=pcall(function() return a.x,a.y end);if ok then return x,y end end
 return -99999,-99999
end
local function inside(x,y,r) return x>=r.x and y>=r.y and x<r.x+r.w and y<r.y+r.h end
function NX.disarmSidebar() NX.sidebar.armed=false;NX.sidebar.drawn=false end
local function footerFont()
 if NX.sidebar.font then return NX.sidebar.font end
 local flag=Enum.FontCreate and Enum.FontCreate.FONTFLAG_ANTIALIAS or 0
 local font=safe(Render.LoadFont,"Inter",flag,500)
 if type(font)=="number" and font<=0 then font=nil end
 NX.sidebar.font=font;return font
end
local function text(font,size,str,x,y,color) if font then Render.Text(font,size,str,Vec2(x,y),color) end end
local function drawFooter(g)
 local f=NX.sidebar;local font=footerFont();local mx,my=cursorXY();local hover
 Render.FilledRect(Vec2(g.x,g.y),Vec2(g.x+g.w,g.y+g.h),Color(18,20,24,255),4*g.s)
 for i,c in ipairs(NX.categoryDefs) do
  local x=g.x+(i-1)*g.w/#NX.categoryDefs;local r={x=x,y=g.y,w=g.w/#NX.categoryDefs,h=g.h}
  local on=f.mode=="navigation" and f.selected==c.id or f.mode~="navigation" and f.enabled[c.id]
  if on then Render.FilledRect(Vec2(x+2*g.s,g.y+2*g.s),Vec2(x+g.w/#NX.categoryDefs-2*g.s,g.y+g.h-2*g.s),Color(72,31,36,255),3*g.s) end
  local h=f.imageHandles[c.id];local tint=on and Color(255,255,255,255) or Color(255,255,255,170)
  if h and type(Render.Image)=="function" then
   Render.Image(h,Vec2(x+(g.w/#NX.categoryDefs-21*g.s)/2,g.y+5*g.s),Vec2(21*g.s,21*g.s),tint)
  elseif font then text(font,15*g.s,c.fallback,x+12*g.s,g.y+7*g.s,tint)
  else Render.FilledRect(Vec2(x+13*g.s,g.y+12*g.s),Vec2(x+23*g.s,g.y+22*g.s),tint) end
  if on then Render.FilledRect(Vec2(x+10*g.s,g.y+g.h-2*g.s),Vec2(x+g.w/#NX.categoryDefs-10*g.s,g.y+g.h),Color(239,77,86,255)) end
  if inside(mx,my,r) then hover=c end
 end
 if hover and font then
  local suffix=f.mode=="navigation" and " - open" or f.enabled[hover.id] and " - shown" or " - hidden"
  local label=hover.label..suffix;local width=math.max(100*g.s,#label*6.3*g.s)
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
  if not f.firstOpen or (f.armed and not f.railPending) then NX.openSidebarCategory(f.selected,"menu-open") end
  f.firstOpen=true
 end
 f.wasOpen=true
 if NX.rootSelectionGetter then
  local selected=safe(NX.rootSelectionGetter,NX.rootNative)
  if type(selected)=="boolean" then
   if selected then f.armed=true;f.railPending=false else NX.disarmSidebar();return end
  end
 end
 if f.railPending then return end
 if not f.armed then return end
 local g=NX.sidebarGeometry();if not g then return end
 -- Do not depend on Menu.Alpha or a previous script's global alpha/clip state.
 safe(Render.ResetGlobalAlpha)
 if type(Render.ResetGlobalAlpha)~="function" then safe(Render.SetGlobalAlpha,1) end
 local clip=false;local screen=safe(Render.ScreenSize)
 if screen and type(Render.PushClip)=="function" then clip=pcall(Render.PushClip,Vec2(0,0),screen,false) end
 local ok,err=pcall(function() drawFooter(g) end)
 if clip then safe(Render.PopClip) end
 safe(Render.ResetGlobalAlpha)
 if not ok then NX.disarmSidebar();NX.error(nil,"stock-footer",err) end
end
function NX.sidebarKey(data)
 if not data then return true end
 local E=Enum.EKeyEvent or {};if data.key~=BC.KEY_MOUSE1 then return true end
 local down=data.event==E.EKeyEvent_KEY_DOWN;local up=data.event==E.EKeyEvent_KEY_UP;local f=NX.sidebar
 if up and f.eatMouse then f.eatMouse=false;return false end
 if not down or safe(HOST_MENU.Opened)~=true or not f.armed then return true end
 local g=NX.sidebarGeometry();if not g then return true end
 local x,y=cursorXY()
 if x>=g.mx and x<g.mx+48*g.s and y>=g.my and y<g.my+g.mh then
  -- No documented selected-root getter exists. Do NOT guess that this is a
  -- different root: leave the session untouched on DOWN and stop footer input
  -- until native navigation explicitly confirms the suite again.
  f.railPending=true;f.drawn=false;return true
 end
 if f.railPending or not f.drawn or not inside(x,y,g) then return true end
 local index=math.min(#NX.categoryDefs,math.floor((x-g.x)/(g.w/#NX.categoryDefs))+1)
 NX.clickSidebarCategory(NX.categoryDefs[index].id);f.eatMouse=true;return false
end
function NX.initializeSidebar()
 NX.sidebarDefaultTabs={heroes=NX.tabs["icewall/Main Settings"],equipment=NX.tabs["armlet/Main Settings"],courier=NX.tabs["courier/Main Settings"]}
 NX.loadSidebarImages();NX.detectSidebarFiltering();NX.applySidebarFilters()
 local root=safe(NX.entries.icewall.Parent,NX.entries.icewall);root=root and safe(root.Parent,root)
 NX.rootNative=root
 if root then
  local good,method=pcall(function() return root.IsSelected end)
  if good and type(method)=="function" and type(safe(method,root))=="boolean" then NX.rootSelectionGetter=method;NX.rootSelectionGetterName="IsSelected" end
 end
 -- Existing native access shortcut: module navigation only.
 -- Deleted General/master/diagnostic/test controls are not recreated here.
 local ok,err=pcall(function()
  local entry=HOST_MENU.Create("Scripts","Scripts","Assistant Suite")
  local handle,path=NX.gameImage("equipment");entry:Image(path)
  local launcher=entry:Create("Navigation"):Create("Open Module",Enum.GroupSide.Left);NX.launcher=launcher
  for _,c in ipairs(NX.categoryDefs) do local id=c.id;launcher:Button(c.label,function() NX.openSidebarCategory(id,"launcher") end) end
 end)
 if not ok then safe(Log and Log.Write,"[DOTA2 Assistant Suite] LAUNCHER_ERROR "..tostring(err)) end
end

-- One native Invoker log export surface; legacy module log controls stay in memory.
function NX.initializeInvokerLogs()
 local tab=NX.entries.icewall:Create("Logs");NX.tabs["icewall/Logs"]=tab
 local group=tab:Create("Ice Wall + Forge Spirit",Enum.GroupSide.Left)
 local L={pages={},page=1};NX.invokerLogs=L
 local function show(delta)
  if #L.pages==0 then L.status:Set("Click Export Combined Log first");return end
  L.page=math.max(1,math.min(#L.pages,L.page+(delta or 0)))
  local text=string.format("INVOKER_LOG PAGE %d/%d | ",L.page,#L.pages)..L.pages[L.page]
  L.text:Set(text)
  L.status:Set(string.format("Page %d/%d | Ctrl+A, Ctrl+C%s",L.page,#L.pages,L.text:Get()==text and "" or " | TRUNCATED: use INVOKER_LOG_BEGIN..END in framework log"))
 end
 local function split(full,size)
  local pages={};local i=1
  while i<=#full do
   local last=math.min(#full,i+size-1)
   -- Do not start a page in the middle of a UTF-8 character.
   while last<#full and last>=i and full:byte(last+1)>=128 and full:byte(last+1)<192 do last=last-1 end
   if last<i then last=math.min(#full,i+size-1) end
   pages[#pages+1]=full:sub(i,last);i=last+1
  end
  return pages
 end
 function L.export()
  local rows={"INVOKER_LOG_BEGIN suite="..NX.version}
  for _,page in ipairs(NX.modules) do
   if page.id=="icewall" or page.id=="forge" then
    rows[#rows+1]="--- "..page.title.." ---"
    local ok,text=pcall(page.module.__nexusLogSnapshot)
    rows[#rows+1]=ok and tostring(text) or ("SNAPSHOT_ERROR: "..tostring(text))
   end
  end
  rows[#rows+1]="INVOKER_LOG_END"
  L.snapshot=table.concat(rows,"\n")
  -- Full fallback is never silently reduced to one truncated UI field.
  local logParts=split(L.snapshot,1500)
  for i,part in ipairs(logParts) do safe(Log and Log.Write,string.format("[Invoker Logs] PART %d/%d | ",i,#logParts)..part) end
  local size=2000
  repeat
   L.pages=split(L.snapshot,size);local allFit=true
   for i,part in ipairs(L.pages) do
    local text=string.format("INVOKER_LOG PAGE %d/%d | ",i,#L.pages)..part
    L.text:Set(text);if L.text:Get()~=text then allFit=false;break end
   end
   if allFit or size<=32 then break end
   size=math.max(32,math.floor(size/2))
  until false
  L.page=1;show(0)
 end
 group:Button("Export Combined Log",function() local ok,err=pcall(L.export);if not ok then L.status:Set("Export failed: "..tostring(err));NX.error(nil,"invoker-log-export",err) end end)
 L.status=group:Input("Log Page / Copy Instructions","Click Export Combined Log")
 L.text=group:Input("Exported Invoker Log (Ctrl+A, Ctrl+C)","")
 group:Button("Previous Log Page",function() show(-1) end)
 group:Button("Next Log Page",function() show(1) end)
 L.show=show
end

-- Native filtering does not enable/disable modules or gate gameplay.
local script={}
local function dispatch(name,...)
 if not NX.initializedAll and name~="OnGameEnd" then return true end
 local veto=false
 for _,page in ipairs(NX.modules) do
  local fn=page.module[name]
  if type(fn)=="function" and name:sub(1,7)~="__nexus" then
   local ok,value=invoke(page,name,fn,...)
   if ok and value==false then veto=true;if name=="OnPrepareUnitOrders" or name=="OnKeyEvent" then break end end
  end
 end
 return not veto
end
local eventNames={}
for _,page in ipairs(NX.modules) do for name,fn in pairs(page.module) do if type(fn)=="function" and name:match("^On") then eventNames[name]=true end end end
for name in pairs(eventNames) do local event=name;script[event]=function(...) return dispatch(event,...) end end
function script.OnFrame()
 NX.pollNative()
 local ok,err=pcall(NX.sidebarFrame);if not ok then NX.disarmSidebar();NX.error(nil,"stock-sidebar-frame",err) end
 return dispatch("OnFrame")
end
function script.OnUpdate() NX.pollNative();return dispatch("OnUpdate") end
function script.OnDraw(...) return dispatch("OnDraw",...) end
function script.OnKeyEvent(data)
 local ok,value=pcall(NX.sidebarKey,data)
 if not ok then NX.error(nil,"category-input",value) elseif value==false then return false end
 return dispatch("OnKeyEvent",data)
end
function script.OnGameEnd(...) return dispatch("OnGameEnd",...) end
NX.refreshLanguage()
NX.initializeInvokerLogs()
NX.initializeSidebar()
NX.initializedAll=(#NX.modules==5) -- Initialization safety only; not a user master switch.
safe(Log and Log.Write,"[DOTA2 Assistant Suite] 1.9.1-rc1 initialized: "..#NX.modules.."/5 modules, "..#NX.controls.." module settings/actions; unified Invoker logs; Cursor Cast supports Caduceus; no suite master. Sidebar mode="..NX.sidebar.mode..".")
script.__nexus=NX
return script
