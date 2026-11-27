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
        local hero=F.hero();if hero then F.start(hero,now) else S.message="A living Invoker is required" end
    end
    F.summon(now)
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
return script
