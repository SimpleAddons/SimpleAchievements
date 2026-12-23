local _,ns=...
local events=CreateFrame("Frame")
local safe,num,read=ns.Safe,ns.Number,ns.Readable
local gatheredSpells={[2366]="herbs",[2368]="herbs",[3570]="herbs",[11993]="herbs",
    [2575]="mining",[2576]="mining",[3564]="mining",[10248]="mining",
    [8613]="skinning",[8617]="skinning",[8618]="skinning",[10768]="skinning"}
local gatherNames,seenCasts,units,seenBoss={}, {}, {}, {}
local lootPatterns,craftPatterns,pendingQuality,seenLoot={}, {}, {}, {}
local fishing,fishLootAt,fishMap,fishCounted,fishStarted
local currentKillStreak,currentPvPStreak=0,0
local lastTick,seconds=0,0
local mailbox,scanQueued=false,false
local worldReady=false
local capitalMaps={[84]=true,[85]=true,[87]=true,[88]=true,[89]=true,[90]=true,[1453]=true,[1454]=true,[1455]=true,[1456]=true,[1457]=true,[1458]=true}

local function context()
    local ok,_,kind=pcall(IsInInstance)
    if ok and read(kind) then return kind end
end
local function mapID() return num(safe(C_Map and C_Map.GetBestMapForUnit,"player")) end
local function emptySlot(slot)
    if not GetInventoryItemID then return false end
    local ok,id=pcall(GetInventoryItemID,"player",slot)
    return ok and read(id) and id==nil
end
local function barelyDressed()
    return emptySlot(5) and emptySlot(7) and emptySlot(8)
end
local function playerGUID(unit)
    local id=safe(UnitGUID,unit)
    if type(id)=="string" then return id end
end
local function rememberUnit(unit)
    if not read(unit) or type(unit)~="string" then return end
    local id=playerGUID(unit)
    if id and id:match("^Creature%-") then
        local class=safe(UnitClassification,unit)
        if type(class)=="string" then units[id]={class=class,kind=safe(UnitCreatureType,unit),level=num(safe(UnitLevel,unit)),at=GetTime()} end
    end
end

local function nearbyGroupKiller(attacker)
    if not safe(IsInGroup) then return false end
    local raid=safe(IsInRaid)
    local count=raid and num(safe(GetNumGroupMembers)) or num(safe(GetNumSubgroupMembers))
    if not count then count=math.max(0,(num(safe(GetNumGroupMembers)) or 0)-1) end
    for i=1,count do
        local member=(raid and "raid" or "party")..i
        local pet=(raid and "raidpet" or "partypet")..i
        if (attacker==playerGUID(member) or attacker==playerGUID(pet)) and safe(UnitInRange,member)==true then return true end
    end
    return false
end

local function kill(attacker,victim)
    if not read(attacker) or not read(victim) or type(attacker)~="string" or type(victim)~="string" then return end
    local personal=attacker==playerGUID("player") or attacker==playerGUID("pet")
    local creatureID=tonumber(victim:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    local named=creatureID and ns.namedCreatures[creatureID]
    if named and context()=="none" and (personal or nearbyGroupKiller(attacker)) then ns.Peak(named,1) end
    if not personal then return end
    if victim:match("^Player%-") and context()=="none" and victim~=playerGUID("player") then
        ns.Increment("pvpkills",1); currentPvPStreak=currentPvPStreak+1; ns.Peak("pvpstreak",currentPvPStreak)
        if GetPlayerInfoByGUID then
            local ok,_,class=pcall(GetPlayerInfoByGUID,victim)
            if ok and read(class) and type(class)=="string" and class~="" then ns.Unique("pvpclasses",class) end
        end
    elseif victim:match("^Creature%-") then
        ns.Increment("kills",1); currentKillStreak=currentKillStreak+1; ns.Peak("killstreak",currentKillStreak)
        if attacker==playerGUID("player") and emptySlot(16) and emptySlot(17) then ns.Peak("unarmedkills",1) end
        rememberUnit("target"); rememberUnit("mouseover"); rememberUnit("focus")
        local info=units[victim]
        if info and GetTime()-info.at<=120 then
            if info.class=="elite" or info.class=="rareelite" or info.class=="worldboss" then ns.Increment("elites",1) end
            if info.class=="rare" or info.class=="rareelite" then ns.Increment("rares",1) end
            if type(info.kind)=="string" and info.kind~="" then ns.Unique("creaturetypes",info.kind) end
            if info.level==1 and (num(safe(UnitLevel,"player")) or 0)>=10 then ns.Increment("weakfoes",1) end
        end
        units[victim]=nil
    end
end

local function explore()
    if context()~="none" then return end
    local id=mapID()
    if not id then return end
    ns.Unique("zones",id)
    local sub=safe(GetSubZoneText)
    if type(sub)=="string" and sub~="" then ns.Unique("locations",id..":"..sub) end
    if capitalMaps[id] then
        ns.Unique("capitals",id)
        if barelyDressed() then ns.Peak("barecity",1) end
    end
    local visited=ns.db.recentMaps or {}; ns.db.recentMaps=visited
    local now=ns.Now(); visited[id]=now; local count=0
    for map,at in pairs(visited) do
        if now-at>600 then visited[map]=nil else count=count+1 end
    end
    ns.Peak("travelrush",count)
end

local function querySkills(historical)
    if not C_SkillInfo or not C_SkillInfo.GetSkillLineInfoByID then return end
    for _,profession in ipairs(ns.professions) do
        local info=safe(C_SkillInfo.GetSkillLineInfoByID,profession[1])
        if type(info)=="table" then ns.Peak("skill"..profession[1],num(info.rank) or 0,historical) end
    end
    local riding=safe(C_SkillInfo.GetSkillLineInfoByID,762)
    if type(riding)=="table" then ns.Peak("riding",num(riding.rank) or 0,historical) end
end
local function money(historical)
    local amount=num(safe(GetMoney))
    if not amount or amount<0 then return end
    if amount==4242 then ns.Peak("exactchange",1,historical) end
    if not historical and amount==0 and (ns.db.stats.wealth or 0)>=10000 then ns.Peak("broke",1) end
    ns.Peak("wealth",amount,historical)
    local season=ns.CurrentSeason()
    season.stats.wealth=math.max(season.stats.wealth or 0,amount)
end
local function snapshot(historical)
    ns.Peak("level",num(safe(UnitLevel,"player")) or 0,historical)
    money(historical)
    ns.Peak("hk",num(safe(GetPVPLifetimeStats)) or 0,historical)
    if safe(IsInGuild) then ns.Peak("guild",1,historical) end
    local rare,epic,known=0,0,0
    for slot=1,17 do
        if slot~=4 then
            local quality=num(safe(GetInventoryItemQuality,"player",slot))
            if quality then known=known+1; if quality>=3 then rare=rare+1 end; if quality>=4 then epic=epic+1 end end
        end
    end
    if known>0 then ns.Peak("rareequip",rare,historical); ns.Peak("epicequip",epic,historical) end
    querySkills(historical)
end

local function snapshotJournal(historical,part)
    if (not part or part=="quests") and C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs then
        local ids=safe(C_QuestLog.GetAllCompletedQuestIDs)
        if type(ids)=="table" then
            local set=ns.db.sets.quests or {}; ns.db.sets.quests=set
            local count=0
            for _,id in ipairs(ids) do if num(id) and id>0 and not set[id] then set[id]=true end end
            for _ in pairs(set) do count=count+1 end
            ns.Peak("quests",count,true) -- the game may expose previously completed hidden quests later.
        end
    end
    if (not part or part=="mounts") and C_MountJournal and C_MountJournal.GetMountIDs then
        local ids=safe(C_MountJournal.GetMountIDs)
        if type(ids)=="table" then
            for _,id in ipairs(ids) do
                if num(id) then
                    local ok,_,_,_,_,_,_,_,_,_,_,collected=pcall(C_MountJournal.GetMountInfoByID,id)
                    if ok and read(collected) and collected==true then ns.Unique("mounts",id,historical) end
                end
            end
        end
    end
    if (not part or part=="reputation") and C_Reputation and C_Reputation.GetNumFactions then
        for index=1,num(safe(C_Reputation.GetNumFactions)) or 0 do
            local data=safe(C_Reputation.GetFactionDataByIndex,index)
            if type(data)=="table" and num(data.factionID) and data.factionID>0 and num(data.reaction) and data.reaction>=8 then
                ns.Unique("exalted",data.factionID,historical)
            end
        end
    end
end

local function namedEncounter(kind,id,name,historical)
    local data=ns.namedEncounters[id]
    if not data and read(name) and type(name)=="string" then data=ns.namedEncounterNames[ns.EncounterName(name)] end
    if data and data.kind==kind then ns.Peak(data.stat,1,historical) end
end

local function boss(id,name)
    if not num(id) or id<=0 then return end
    local kind=context()
    if kind~="party" and kind~="raid" then return end
    namedEncounter(kind,id,name,false)
    if seenBoss[id] and GetTime()-seenBoss[id]<15 then return end
    seenBoss[id]=GetTime()
    ns.Increment(kind=="raid" and "raidboss" or "dungeonboss",1)
    ns.Unique("bosses",kind..":"..id)
    if safe(IsInGroup) then ns.Increment("groupboss",1) end
    local myGuild=safe(GetGuildInfo,"player")
    if type(myGuild)=="string" then
        local raid=safe(IsInRaid)
        local count=num(safe(GetNumGroupMembers)) or 0
        for i=1,count do
            local unit=(raid and "raid" or "party")..i
            if playerGUID(unit) and playerGUID(unit)~=playerGUID("player") and safe(GetGuildInfo,unit)==myGuild then
                ns.Increment("guildboss",1); break
            end
        end
    end
end

local function bgState()
    if context()~="pvp" then ns.db.bgMatch=nil return end
    local state=num(safe(C_PvP and C_PvP.GetActiveMatchState))
    local match=ns.db.bgMatch
    if not match or match.map~=mapID() or (match.finished and state and state>0 and state<5) then ns.db.bgMatch={map=mapID()} end
end
local function bgFinish(winner)
    if context()~="pvp" then return end
    bgState()
    local match=ns.db.bgMatch
    if not match or match.finished then return end
    local side=num(safe(GetBattlefieldArenaFaction))
    if not side and C_PvP and C_PvP.GetScoreInfoByPlayerGuid then
        local id=playerGUID("player")
        local score=id and safe(C_PvP.GetScoreInfoByPlayerGuid,id)
        if type(score)=="table" then side=num(score.faction) end
    end
    winner=num(winner) or num(safe(C_PvP and C_PvP.GetActiveMatchWinner))
    -- Keep the pending completion until both faction and winner become readable.
    if winner~=0 and winner~=1 then return end
    if side~=0 and side~=1 then return end
    match.finished=true
    ns.Increment("bgs",1); if side==winner then ns.Increment("bgwins",1) end
end

local function parseFormat(format)
    if type(format)~="string" then return end
    local parts,indices,pos={"^"},{},1
    while pos<=#format do
        local first,last,index,kind=format:find("%%(%d*)%$?([sd])",pos)
        parts[#parts+1]=(first and format:sub(pos,first-1) or format:sub(pos)):gsub("([^%w%s])","%%%1")
        if not first then break end
        parts[#parts+1]=kind=="d" and "(%d+)" or "(.+)"
        indices[#indices+1]=tonumber(index) or #indices+1; pos=last+1
    end
    parts[#parts+1]="$"; return {pattern=table.concat(parts),indices=indices}
end
local function parse(message,patterns)
    if not read(message) or type(message)~="string" then return end
    for _,pattern in ipairs(patterns) do
        local captures={message:match(pattern.pattern)}
        if #captures>0 then
            local fields={}; for i,index in ipairs(pattern.indices) do fields[index]=captures[i] end
            local link=fields[1]; local id=type(link)=="string" and tonumber(link:match("item:(%d+)"))
            if id then return id,link,math.max(1,tonumber(fields[2]) or 1) end
        end
    end
end
local function quality(id,link)
    local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
    if fn then
        local ok,_,_,q=pcall(fn,id)
        if ok and num(q) then return q end
    end
    local color=link:match("|c(%x%x%x%x%x%x%x%x)")
    if color and color:lower()=="ff0070dd" then return 3 end
    if color and color:lower()=="ffa335ee" then return 4 end
end
local function countQuality(q,count,id)
    if q==3 then ns.Increment("rareloot",count)
    elseif q==4 then ns.Increment("epicloot",count)
    elseif q==0 then ns.Increment("junkitems",count); ns.Unique("junktypes",id) end
end
local function recordCatch()
    fishCounted=true; ns.Increment("fish",1)
    if fishMap then ns.Unique("fishzones",fishMap) end
    if barelyDressed() then ns.Peak("barefish",1) end
    ns.db.fishingStreak=(ns.db.fishingStreak or 0)+1
    ns.Peak("fishstreak",ns.db.fishingStreak)
end
local function fishingWindow()
    return fishing and not fishCounted and ((fishLootAt and fishLootAt>0 and GetTime()-fishLootAt<5)
        or (fishLootAt==0 and fishStarted and GetTime()-fishStarted<35))
end
local function loot(message,lineID)
    if num(lineID) and lineID>0 and seenLoot[lineID] then return end
    local _,_,created=parse(message,craftPatterns)
    if created then if num(lineID) and lineID>0 then seenLoot[lineID]=GetTime() end; ns.Increment("crafts",created) return end
    local id,link,count=parse(message,lootPatterns)
    if not id then return end
    if num(lineID) and lineID>0 then seenLoot[lineID]=GetTime() end
    ns.Unique("uniqueitems",id)
    local q=quality(id,link)
    if q then
        countQuality(q,count,id)
        local death=ns.db.lastDeath
        if q==4 and death and death.map==mapID() and ns.Now()-death.at>=0 and ns.Now()-death.at<=600 then ns.Peak("graveepic",1) end
    elseif C_Item and C_Item.RequestLoadItemDataByID then
        pendingQuality[id]=(pendingQuality[id] or 0)+count; pcall(C_Item.RequestLoadItemDataByID,id)
    end
    if fishingWindow() then
        recordCatch()
    end
end
local function spellName(id) return safe(C_Spell and C_Spell.GetSpellName,id) end
local function isFishing(id)
    if not num(id) then return false end
    return id==7620 or id==7731 or id==7732 or id==18248 or (spellName(7620) and spellName(id)==spellName(7620))
end
local function castSucceeded(unit,castID,id)
    if not read(unit) or unit~="player" or not num(id) then return end
    local name=spellName(id)
    local stat=gatheredSpells[id] or (name and gatherNames[name])
    if stat and read(castID) and type(castID)=="string" and not seenCasts[castID] then
        seenCasts[castID]=GetTime(); ns.Increment(stat,1)
    end
end

-- Only actual successful auction sale mail counts.
local function invoice(index)
    local ok,_,_,_,subject,attached,_,days=pcall(GetInboxHeaderInfo,index)
    if not ok or not read(subject) or type(subject)~="string" or not num(attached) or not num(days) then return end
    local success,kind,name,_,bid,buyout,deposit,fee,_,_,_,count=pcall(GetInboxInvoiceInfo,index)
    if not success or not read(kind) or kind~="seller" or not read(name) or type(name)~="string" or attached<=0 then return end
    if not num(bid) or not num(buyout) or not num(deposit) or not num(fee) then return end
    local expiry=math.floor(ns.Now()+days*86400+.5)
    local qty=num(count) or tonumber(subject:match("%((%d+)%)"))
    local proceeds=math.max(0,attached-deposit)
    if not qty or qty<=0 then return end
    return {proceeds=proceeds,expiry=expiry,
        signature=table.concat({kind,name,bid,buyout,deposit,fee,attached,qty},"\031")}
end
local function reconcileMail()
    if not mailbox or not GetInboxInvoiceInfo then return end
    ns.db.mailSeen=ns.db.mailSeen or {}
    local seen=ns.db.mailSeen
    local count=num(safe(GetInboxNumItems)) or 0
    local invoices,claimed={},{}
    for i=#seen,1,-1 do if seen[i].expiry<ns.Now()-86400 then table.remove(seen,i) end end
    for index=1,count do local data=invoice(index); if data then invoices[#invoices+1]=data end end
    for _,data in ipairs(invoices) do
        local duplicate=false
        for i,record in ipairs(seen) do
            if not claimed[i] and record.signature==data.signature and math.abs(record.expiry-data.expiry)<=120 then claimed[i]=true; duplicate=true; break end
        end
        if not duplicate then
            seen[#seen+1]={signature=data.signature,expiry=data.expiry}; claimed[#seen]=true
            local historical=data.expiry-30*86400<ns.db.created
            ns.Increment("athsales",1,historical); ns.Increment("auctiongold",data.proceeds,historical)
        end
    end
end
local function queueMail()
    reconcileMail()
    if scanQueued or not C_Timer then return end
    scanQueued=true; C_Timer.After(.5,function() scanQueued=false; reconcileMail() end)
end

local function death()
    ns.Increment("deaths",1); currentKillStreak,currentPvPStreak=0,0
    if fishing and ((fishLootAt and fishLootAt>0 and GetTime()-fishLootAt<=5)
        or (fishLootAt==0 and fishStarted and GetTime()-fishStarted<=35)) then ns.Peak("fishdeaths",1) end
    fishing=nil; ns.db.fishingStreak=0
    local id=mapID()
    if id then
        ns.Unique("deathzones",id)
        if capitalMaps[id] then ns.Peak("capitaldeaths",1) end
        local now=ns.Now(); ns.db.lastDeath={map=id,at=now}
        local recent=ns.db.recentDeaths; local count=1
        for i=#recent,1,-1 do
            if now-recent[i].at>300 then table.remove(recent,i)
            elseif recent[i].map==id then count=count+1 end
        end
        recent[#recent+1]={map=id,at=now}
        ns.Peak("deathcluster",count)
    end
end

function ns.InitTracking()
    -- Previously recorded encounter IDs are already confirmed victories.
    -- Import them as lifetime milestones without adding seasonal points.
    for key in pairs(ns.db.sets.bosses or {}) do
        if type(key)=="string" then
            local kind,id=key:match("^(%a+):(%d+)$")
            if id then namedEncounter(kind,tonumber(id),nil,true) end
        end
    end
    for id,stat in pairs(gatheredSpells) do local name=spellName(id); if name then gatherNames[name]=stat end end
    for _,key in ipairs({"LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_SELF"}) do local p=parseFormat(_G[key]); if p then lootPatterns[#lootPatterns+1]=p end end
    for _,key in ipairs({"LOOT_ITEM_CREATED_SELF_MULTIPLE","LOOT_ITEM_CREATED_SELF"}) do local p=parseFormat(_G[key]); if p then craftPatterns[#craftPatterns+1]=p end end
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LOGOUT","PLAYER_LEVEL_UP","PLAYER_MONEY","PLAYER_EQUIPMENT_CHANGED","SKILL_LINES_CHANGED","PLAYER_GUILD_UPDATE",
        "UPDATE_FACTION","NEW_MOUNT_ADDED","PLAYER_PVP_KILLS_CHANGED","QUEST_TURNED_IN","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS",
        "PARTY_KILL","PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT","NAME_PLATE_UNIT_ADDED","PLAYER_DEAD","BOSS_KILL","ENCOUNTER_END",
        "PVP_MATCH_COMPLETE","UPDATE_BATTLEFIELD_SCORE","PVP_MATCH_STATE_CHANGED","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_CHANNEL_START",
        "UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_START","LOOT_READY","LOOT_OPENED","CHAT_MSG_LOOT","ITEM_DATA_LOAD_RESULT","MAIL_SHOW","MAIL_INBOX_UPDATE","MAIL_CLOSED"}) do
        pcall(events.RegisterEvent,events,event)
    end
    lastTick=GetTime()
end

events:SetScript("OnEvent",function(_,event,a,b,c,d,e,...)
    if not ns.db then return end
    if event=="PLAYER_ENTERING_WORLD" then
        ns.db.identity=ns.Identity() or ns.db.identity; snapshot(true); snapshotJournal(true); explore(); bgState()
        worldReady=true; lastTick=GetTime(); fishing=nil
        if C_Timer then C_Timer.After(2,function() snapshot(true); snapshotJournal(true) end) end
        ns.Changed()
    elseif event=="PLAYER_LOGOUT" and worldReady then
        ns.db.playSeconds=(ns.db.playSeconds or 0)+math.max(0,GetTime()-lastTick)
        ns.Peak("playhours",math.floor(ns.db.playSeconds/3600)); ns.RefreshAccount(); worldReady=false
    elseif event=="PLAYER_LEVEL_UP" then ns.Peak("level",num(a) or 0,false)
    elseif event=="PLAYER_MONEY" then money(false)
    elseif event=="PLAYER_EQUIPMENT_CHANGED" or event=="SKILL_LINES_CHANGED" or event=="PLAYER_GUILD_UPDATE" then snapshot(false)
    elseif event=="UPDATE_FACTION" then snapshotJournal(false,"reputation")
    elseif event=="NEW_MOUNT_ADDED" then snapshotJournal(false,"mounts")
    elseif event=="PLAYER_PVP_KILLS_CHANGED" then
        ns.Peak("hk",num(safe(GetPVPLifetimeStats)) or 0,false)
        if C_Timer then C_Timer.After(.5,function() ns.Peak("hk",num(safe(GetPVPLifetimeStats)) or 0,false) end) end
    elseif event=="QUEST_TURNED_IN" then
        if num(a) and a>0 then ns.Unique("quests",a); ns.Increment("turnins",1); if num(c) and c>0 then ns.Increment("questgold",c) end
            if safe(IsInGroup) then ns.Increment("groupquests",1) end end
    elseif event=="ZONE_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED_INDOORS" then explore()
    elseif event=="PARTY_KILL" then kill(a,b)
    elseif event=="PLAYER_TARGET_CHANGED" then rememberUnit("target")
    elseif event=="UPDATE_MOUSEOVER_UNIT" then rememberUnit("mouseover")
    elseif event=="NAME_PLATE_UNIT_ADDED" then rememberUnit(a)
    elseif event=="PLAYER_DEAD" then death()
    elseif event=="BOSS_KILL" then boss(a,b)
    elseif event=="ENCOUNTER_END" and read(e) and e==1 then boss(a,b)
    elseif event=="PVP_MATCH_COMPLETE" then bgFinish(a); if C_Timer then C_Timer.After(1,function() bgFinish(a) end) end
    elseif event=="PVP_MATCH_STATE_CHANGED" then bgState()
    elseif event=="UPDATE_BATTLEFIELD_SCORE" and safe(C_PvP and C_PvP.GetActiveMatchState)==5 then bgFinish()
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then castSucceeded(a,b,c)
    elseif event=="UNIT_SPELLCAST_CHANNEL_START" and read(a) and a=="player" then
        if isFishing(c) then fishing=true; fishStarted=GetTime(); fishLootAt=0; fishMap=mapID(); fishCounted=false else fishing=nil end
    elseif event=="UNIT_SPELLCAST_CHANNEL_STOP" and read(a) and a=="player" and isFishing(c) then fishLootAt=GetTime()
    elseif event=="UNIT_SPELLCAST_START" and read(a) and a=="player" and not isFishing(c) then fishing=nil
    elseif event=="LOOT_READY" or event=="LOOT_OPENED" then
        if fishingWindow() then
            local count=num(safe(GetNumLootItems)) or 0
            if count>0 then recordCatch() end
        end
    elseif event=="CHAT_MSG_LOOT" then loot(a,select(6,...))
    elseif event=="ITEM_DATA_LOAD_RESULT" and num(a) and pendingQuality[a] and read(b) and b then
        local q=quality(a,""); if q then countQuality(q,pendingQuality[a],a); pendingQuality[a]=nil end
    elseif event=="MAIL_SHOW" then mailbox=true; queueMail()
    elseif event=="MAIL_INBOX_UPDATE" then queueMail()
    elseif event=="MAIL_CLOSED" then mailbox=false end
end)

events:SetScript("OnUpdate",function()
    if not worldReady then return end
    local now=GetTime()
    if now-lastTick<30 then return end
    seconds=seconds+math.max(0,now-lastTick); lastTick=now
    ns.db.playSeconds=(ns.db.playSeconds or 0)+seconds; seconds=0
    ns.Peak("playhours",math.floor(ns.db.playSeconds/3600))
    for id,at in pairs(seenCasts) do if now-at>60 then seenCasts[id]=nil end end
    for id,at in pairs(seenLoot) do if now-at>60 then seenLoot[id]=nil end end
    for id,info in pairs(units) do if now-info.at>120 then units[id]=nil end end
    for id,at in pairs(seenBoss) do if now-at>60 then seenBoss[id]=nil end end
    ns.CurrentSeason(); ns.RefreshAccount()
end)
