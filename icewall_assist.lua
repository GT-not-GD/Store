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
return script
