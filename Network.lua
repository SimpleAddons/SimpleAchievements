local _,ns=...
local PREFIX,PROTOCOL="SimpleAchieve1",1
local MAX_AGE=30*86400
local MAX_PEERS=1000
local frame=CreateFrame("Frame")
local queue,partial={},{}
local addPacket,enqueue
local requestThrottle,exchangeThrottle={},{}
local discoveryReplies={}
local lastSend,nextSync=-math.huge,0
local pendingPeer,peerIndex=nil,0
local nextDiscovery,discoveryPaused=0,0
local whoSearch,whoCandidates,lastWho=nil,{},-math.huge
local DISCOVERY_INTERVAL,WHO_DISCOVERY_INTERVAL,DISCOVERY_COOLDOWN=30,6,3600
local REALM_RESTRICTION="Outgoing addon messages disabled by realm"
local CHAT_LOCKDOWN="Game messaging temporarily locked"
local DIRECT_READY="Direct peer sync ready"
local registered=false
ns.network={sent=0,received=0,rejected=0,incompatible=0,last=0,status="Disabled",discoverySent=0}
local digits="0123456789abcdefghijklmnopqrstuvwxyz"

local function code(n)
    n=math.floor(n or 0); if n<0 then return "-"..code(-n) end
    local result=""
    repeat local r=n%36; result=digits:sub(r+1,r+1)..result; n=math.floor(n/36) until n==0
    return result
end
local function decode(value)
    if type(value)~="string" or #value>11 or not value:match("^%-?[%da-z]+$") then return end
    local negative=value:sub(1,1)=="-"; local n=0
    for i=negative and 2 or 1,#value do
        local at=digits:find(value:sub(i,i),1,true); if not at then return end
        n=n*36+at-1; if n>1e13 then return end
    end
    return negative and -n or n
end
local function split(value,separator)
    local parts={}
    for piece in (value..separator):gmatch("(.-)"..separator) do parts[#parts+1]=piece end
    return parts
end
local function clean(value,limit)
    if type(value)~="string" then return "" end
    return value:gsub("[%z\1-\31|,]",""):sub(1,limit)
end
local function validID(id) return type(id)=="string" and #id<=40 and id:match("^Player%-[%w%-]+$")~=nil end
local function key(id,season) return id..":"..tostring(season or 0) end
local function samePlayer(sender,name)
    if type(sender)~="string" or type(name)~="string" then return false end
    local function normalize(value) return value:lower():gsub("[%s%-]","") end
    return normalize(sender)==normalize(name) or normalize(sender:gsub("%-[^-]+$",""))==normalize(name)
end
local function discoveryKey(name)
    return name:lower():gsub("[%s%-_]","")
end
local function profilePayload(profile)
    local categories={}
    for _,cat in ipairs(ns.categories) do categories[#categories+1]=code(profile.categories[cat[1]] or 0) end
    local latest=profile.latest or ""
    local fields={"S",tostring(PROTOCOL),code(profile.catalog),profile.id,code(profile.revision),code(profile.at),code(profile.season or 0),
        clean(profile.name,42),clean(profile.realm,30),clean(profile.class,12),clean(profile.faction,10),clean(profile.guild,32),
        code(profile.level),code(profile.completed),code(profile.standard),table.concat(categories,","),clean(latest,30),code(profile.latestAt or 0)}
    local payload=table.concat(fields,"|")
    if #payload>250 then fields[12]=""; fields[17]=""; fields[18]="0"; payload=table.concat(fields,"|") end
    if #payload<=250 then return payload end
end
local function statsPayload(profile)
    local stats={}
    for _,stat in ipairs(ns.rankedStats) do stats[#stats+1]=code(profile.stats[stat] or 0) end
    local payload=table.concat({"T",tostring(PROTOCOL),code(profile.catalog),profile.id,code(profile.revision),code(profile.at),
        code(profile.season or 0),table.concat(stats,",")},"|")
    if #payload<=250 then return payload end
end
local function localProfile(season)
    local profile=ns.Summary(season)
    if profile then
        local newest=ns.db.activity[#ns.db.activity]
        if newest and ns.db.settings.shareDetails then profile.latest=newest.id; profile.latestAt=newest.at end
    end
    return profile
end
local function earnedBits()
    local bits={}
    for start=1,#ns.definitions,4 do
        local value=0
        for i=0,3 do local def=ns.definitions[start+i]; if def and ns.db.earned[def.id] then value=value+2^i end end
        bits[#bits+1]=string.format("%x",value)
    end
    return table.concat(bits)
end
local function decodeBits(bits)
    if type(bits)~="string" or #bits~=math.ceil(#ns.definitions/4) or not bits:match("^[0-9a-f]+$") then return end
    local ids,points,completed,categories,standard={},0,0,{},0
    for index,def in ipairs(ns.definitions) do
        local value=tonumber(bits:sub(math.floor((index-1)/4)+1,math.floor((index-1)/4)+1),16)
        if math.floor(value/2^((index-1)%4))%2==1 then
            ids[#ids+1]=def.id; points=points+def.points; completed=completed+1
            if not def.feat then standard=standard+1 end
            categories[def.category]=(categories[def.category] or 0)+def.points
        end
    end
    return ids,points,completed,categories,standard
end
function ns.ProfileAchievementIDs(profile)
    local me=ns.Identity()
    if me and profile.id==me.id then return decodeBits(earnedBits()) end
    if profile.earnedBits then return decodeBits(profile.earnedBits) end
end
local function compare(profile,old)
    return not old or profile.revision>old.revision or (profile.revision==old.revision and profile.at>old.at)
end
local function attachStats(profile,part)
    if part and part.revision==profile.revision and part.at==profile.at then profile.stats=part.stats; return true end
end
local function trimCache()
    local now=ns.Now(); local count,oldest,oldestAt=0,nil,math.huge
    for k,profile in pairs(ns.db.peers) do
        if profile.at<now-MAX_AGE then ns.db.peers[k]=nil
        else count=count+1; if profile.at<oldestAt then oldest,oldestAt=k,profile.at end end
    end
    if count>=MAX_PEERS and oldest then ns.db.peers[oldest]=nil end
    local pendingCount=0
    for k,p in pairs(partial) do if GetTime()-p.received>60 then partial[k]=nil else pendingCount=pendingCount+1 end end
    if pendingCount>=64 then partial={} end
end
local function noteFirst(profile)
    local def=ns.byID[profile.latest]
    if not def or not profile.latestAt or profile.latestAt<=0 or profile.latestAt>profile.at then return end
    local previous=ns.db.firstRecords[def.id]
    if not previous or profile.latestAt<previous.at or (profile.latestAt==previous.at and profile.id<previous.id) then
        ns.db.firstRecords[def.id]={id=profile.id,name=profile.name,at=profile.latestAt}
    end
end
local function reject() ns.network.rejected=ns.network.rejected+1 end

local function receive(prefix,payload,road,sender)
    if not ns.db.settings.share or not ns.Readable(prefix) or prefix~=PREFIX or not ns.Readable(payload)
        or not ns.Readable(sender) or not ns.Readable(road) or type(payload)~="string" or type(sender)~="string" or #payload>250 then return end
    -- Ignore obsolete diagnostic packets from earlier builds.
    if payload:sub(1,2)=="P|" then return end
    local f=split(payload,"|")
    if f[2]~=tostring(PROTOCOL) or not validID(f[4]) then reject(); return end
    if decode(f[3])~=ns.catalogVersion then
        ns.network.incompatible=ns.network.incompatible+1; reject()
        if ns.network.incompatible==1 and ns.Refresh then ns.Refresh() end
        return
    end
    local my=ns.Identity(); if not my or f[4]==my.id or ns.db.ignored[f[4]] then return end
    local realm=ns.RealmKey(f[4])
    if not realm or realm~=ns.RealmKey(my.id) then return end
    local revision,at,season=decode(f[5]),decode(f[6]),decode(f[7])
    if not revision or revision<0 or not at or at>ns.Now()+300 or at<ns.Now()-MAX_AGE or not season or season<0 or season>ns.SeasonID() then reject(); return end
    local k=key(f[4],season); local old=ns.db.peers[k]
    if f[1]=="S" and #f==18 then
        local level,completed,standard=decode(f[13]),decode(f[14]),decode(f[15])
        if not level or level<1 or level>100 or not completed or completed<0 or completed>#ns.definitions+(season>0 and #ns.seasonGoals or 0)
            or not standard or standard<0 or standard>ns.standardCount or standard>completed
            or f[8]=="" or f[8]~=clean(f[8],42) or f[9]~=clean(f[9],30)
            or f[10]~=clean(f[10],12) or f[11]~=clean(f[11],10) or f[12]~=clean(f[12],32) then reject(); return end
        local values=split(f[16],","); if #values~=#ns.categories then reject(); return end
        local categories,points={},0
        for i,cat in ipairs(ns.categories) do
            local value=decode(values[i]); if not value or value<0 or value>cat.points+(season>0 and (ns.seasonMax[cat[1]] or 0) or 0) then reject(); return end
            categories[cat[1]]=value; points=points+value
        end
        local p={id=f[4],revision=revision,at=at,season=season>0 and season or nil,catalog=ns.catalogVersion,
            name=f[8],realm=realm,class=f[10],faction=f[11],guild=f[12],level=level,completed=completed,standard=standard,
            points=points,categories=categories,latest=f[17],latestAt=decode(f[18]),direct=samePlayer(sender,f[8]),sender=sender,stats={}}
        if points<completed*5 or points>completed*100 then reject(); return end
        if p.direct and road=="WHISPER" then
            p.whisperAt=ns.Now(); p.whisperSender=sender
            if pendingPeer and (samePlayer(sender,pendingPeer.target) or samePlayer(pendingPeer.target,sender)) then
                pendingPeer=nil
                ns.Print("Leaderboard reply received from "..p.name..".")
            end
        end
        if not compare(p,old) then
            if old and old.revision==revision and old.at==at and p.direct then
                old.direct=true
                if p.whisperAt then old.whisperAt=p.whisperAt; old.whisperSender=p.whisperSender end
                ns.network.received=ns.network.received+1; ns.network.last=ns.Now(); ns.network.status="Records received"
                if ns.Refresh then ns.Refresh() end
            end
            return
        end
        if old and old.points>p.points and season==0 then reject(); return end
        if old and not p.whisperAt then p.whisperAt=old.whisperAt; p.whisperSender=old.whisperSender end
        trimCache()
        attachStats(p,partial[k]); partial[k]=nil
        ns.db.peers[k]=p; noteFirst(p)
    elseif f[1]=="T" and #f==8 then
        local values=split(f[8],","); if #values~=#ns.rankedStats then reject(); return end
        local stats={}
        for i,stat in ipairs(ns.rankedStats) do
            local value=decode(values[i]); if not value or value<0 or value>1e12 then reject(); return end
            stats[stat]=value
        end
        local part={revision=revision,at=at,stats=stats,received=GetTime()}
        if old and attachStats(old,part) then else trimCache(); partial[k]=part end
    elseif f[1]=="H" and #f==8 then
        -- A discovery message carries identity and catalog only. Participants
        -- who enable sharing can reply, establishing a two-way connection.
        if season~=0 or road~="WHISPER" or f[8]=="" or f[8]~=clean(f[8],42)
            or not samePlayer(sender,f[8]) or math.abs(ns.Now()-at)>300 or #queue>10 then return end
        local now=GetTime()
        for id,value in pairs(discoveryReplies) do if now-value>DISCOVERY_COOLDOWN then discoveryReplies[id]=nil end end
        if discoveryReplies[f[4]] then return end
        discoveryReplies[f[4]]=now
        local profile=localProfile()
        if not profile then return end
        enqueue(profile,"WHISPER",sender)
        enqueue(localProfile(ns.SeasonID()),"WHISPER",sender)
        addPacket(table.concat({"R",tostring(PROTOCOL),code(profile.catalog),profile.id,code(profile.revision),code(ns.Now()),"0"},"|"),"WHISPER",sender)
    elseif f[1]=="R" and #f==7 then
        -- Direct exchange requests come from a named peer or an established
        -- participant's opt-in periodic sync.
        if season~=0 or road~="WHISPER" or not old or not samePlayer(sender,old.name) then return end
        local now=GetTime()
        for id,value in pairs(exchangeThrottle) do if now-value>60 then exchangeThrottle[id]=nil end end
        if exchangeThrottle[f[4]] then return end
        exchangeThrottle[f[4]]=now
        enqueue(localProfile(),"WHISPER",sender)
        enqueue(localProfile(ns.SeasonID()),"WHISPER",sender)
    elseif f[1]=="Q" and #f==8 then
        if f[8]~=my.id or season~=0 or road~="WHISPER" or not ns.db.settings.shareDetails then return end
        local now=GetTime()
        for id,value in pairs(requestThrottle) do if now-value>60 then requestThrottle[id]=nil end end
        if requestThrottle[f[4]] then return end
        requestThrottle[f[4]]=now
        local p=localProfile()
        if p then
            addPacket(profilePayload(p),"WHISPER",sender)
            addPacket(table.concat({"D",tostring(PROTOCOL),code(p.catalog),p.id,code(p.revision),code(p.at),"0",earnedBits()},"|"),"WHISPER",sender)
        end
    elseif f[1]=="D" and #f==8 then
        if season~=0 or road~="WHISPER" or not old or old.revision~=revision or old.at~=at or not samePlayer(sender,old.name) then reject(); return end
        local ids,points,completed,categories,standard=decodeBits(f[8])
        if not ids or points~=old.points or completed~=old.completed or standard~=old.standard then reject(); return end
        for _,category in ipairs(ns.categories) do if (categories[category[1]] or 0)~=(old.categories[category[1]] or 0) then reject(); return end end
        old.earnedBits=f[8]
        if ns.OnProfileDetails then ns.OnProfileDetails(old) end
    else reject(); return end
    ns.network.received=ns.network.received+1; ns.network.last=ns.Now(); ns.network.status="Records received"
    if ns.Refresh then ns.Refresh() end
end

local function route(target)
    if target and target~="" then return "WHISPER",target end
    if ns.Safe(IsInRaid) then return "RAID" end
    if ns.Safe(IsInGroup) then return "PARTY" end
    if ns.Safe(IsInGuild) then return "GUILD" end
end
addPacket=function(payload,road,target)
    if not payload or #queue>=16 then return end
    for _,entry in ipairs(queue) do if entry.payload==payload and entry.road==road and entry.target==target then return end end
    local entry={payload=payload,road=road,target=target}
    queue[#queue+1]=entry
    return entry
end
function ns.RequestProfile(profile)
    if not ns.db.settings.share or not registered or not profile or not validID(profile.id) then return end
    local me=localProfile()
    if not me or profile.id==me.id then return end
    local payload=table.concat({"Q",tostring(PROTOCOL),code(me.catalog),me.id,code(me.revision),code(ns.Now()),"0",profile.id},"|")
    addPacket(payload,"WHISPER",profile.direct and profile.sender or profile.name); ns.Print("Requested achievement details from "..profile.name..".")
end
enqueue=function(profile,road,target)
    if not profile then return end
    addPacket(profilePayload(profile),road,target)
    if ns.db.settings.shareDetails and next(profile.stats) then addPacket(statsPayload(profile),road,target) end
end

local function restrictionReason()
    if ns.Safe(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)==true then
        return CHAT_LOCKDOWN
    end
    if ns.Safe(C_ChatInfo and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted)==true then
        return REALM_RESTRICTION
    end
end

local function restrictionStatus(reason)
    return reason==REALM_RESTRICTION and DIRECT_READY or reason
end

local function zoneName()
    local zone=ns.Safe(GetRealZoneText)
    if type(zone)~="string" or zone=="" then zone=ns.Safe(GetZoneText) end
    if type(zone)=="string" and zone~="" then return zone:gsub('[|"\r\n]',"") end
end

local function finishWho()
    whoSearch=nil
    if C_FriendList and C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi,false) end
end

-- WoW requires a hardware event for SendWho. This function is called only
-- from the journal's Find players button, never by automatic discovery.
function ns.FindNearbyPlayers()
    if not ns.db.settings.share then ns.Print("Enable shared rankings first."); return end
    if not registered or not C_FriendList or not C_FriendList.SendWho or not C_FriendList.GetWhoInfo then
        ns.Print("Player search is unavailable."); return
    end
    if (InCombatLockdown and InCombatLockdown()) or restrictionReason()==CHAT_LOCKDOWN or ns.Safe(IsInInstance)==true then
        ns.Print("Find players in the open world, outside combat and chat lockdown."); return
    end
    local now=GetTime()
    if whoSearch or now-lastWho<60 then ns.Print("Wait a moment before starting another player search."); return end
    local zone=zoneName()
    if not zone or zone=="" then ns.Print("Your current zone is unavailable."); return end
    local tag=ns.Readable(WHO_TAG_ZONE) and type(WHO_TAG_ZONE)=="string" and WHO_TAG_ZONE or "z-"
    if tag=="" then tag="z-" end
    whoSearch={zone=zone,deadline=now+12}
    lastWho=now
    whoCandidates={}
    if C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi,true) end
    local origin=Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social or 1
    local ok=pcall(C_FriendList.SendWho,tag..'"'..zone..'"',origin)
    if not ok then
        finishWho(); ns.Print("The game declined the player search."); return
    end
    ns.network.status="Searching current zone"
    ns.Print("Searching for online players in "..zone..".")
end

local function receiveWho()
    if not whoSearch then return end
    local search=whoSearch; finishWho()
    if not ns.db.settings.share or zoneName()~=search.zone then return end
    local count=ns.Number(ns.Safe(C_FriendList.GetNumWhoResults)) or 0
    local now=GetTime()
    local me=ns.Identity()
    if not me then return end
    for i=1,math.min(49,count) do
        local info=ns.Safe(C_FriendList.GetWhoInfo,i)
        if type(info)=="table" and ns.Readable(info.fullName) and type(info.fullName)=="string"
            and not samePlayer(info.fullName,me.name) and not samePlayer(me.name,info.fullName)
            and ns.Readable(info.area) and info.area==search.zone then
            whoCandidates[#whoCandidates+1]={name=info.fullName,expires=now+600}
        end
    end
    nextDiscovery=now
    ns.network.status=#whoCandidates.." zone candidates"
    ns.Print("Found "..#whoCandidates.." readable zone candidates. Checking gradually for other SimpleAchievement users.")
    if ns.Refresh then ns.Refresh() end
end

local function discoverCandidate(automatic)
    local me=ns.Identity()
    if not me then return end
    local now=ns.Now()
    ns.db.discoveryAttempts=ns.db.discoveryAttempts or {}
    local attempted=ns.db.discoveryAttempts
    for name,at in pairs(attempted) do
        if type(at)~="number" or now-at>=DISCOVERY_COOLDOWN then attempted[name]=nil end
    end
    local known={}
    for _,p in pairs(ns.db.peers) do
        if p.whisperAt and p.whisperAt>=now-MAX_AGE or ns.db.ignored[p.id] then
            if type(p.name)=="string" then known[discoveryKey(p.name)]=true end
            if type(p.whisperSender)=="string" then known[discoveryKey(p.whisperSender)]=true end
            known[p.id]=true
        end
    end
    local function eligible(name,id)
        if not ns.Readable(name) or type(name)~="string" or name=="" or name~=clean(name,60) then return end
        if samePlayer(name,me.name) or samePlayer(me.name,name) then return end
        if not ns.Readable(id) then return end
        if type(id)=="string" and id~="" and (id==me.id or known[id] or ns.db.ignored[id] or ns.RealmKey(id)~=me.realm) then return end
        local k=discoveryKey(name)
        if k=="" or known[k] or attempted[k] then return end
        if ns.Safe(C_FriendList and C_FriendList.IsIgnored,name)==true then return end
        return name,k
    end
    -- An explicitly requested Who search can discover strangers beyond the
    -- player's existing social lists. The paced search results expire after
    -- ten minutes, allowing time to check a full Who result list.
    while #whoCandidates>0 do
        local candidate=table.remove(whoCandidates,1)
        if candidate.expires>=GetTime() then
            local name,k=eligible(candidate.name)
            if name then return name,k,true end
        end
    end
    if not automatic then return end
    local function unitCandidate(unit)
        local id=ns.Safe(UnitGUID,unit)
        if not validID(id) or ns.Safe(UnitIsConnected,unit)==false then return end
        local faction=ns.Safe(UnitFactionGroup,unit)
        if type(faction)=="string" and faction~="" and faction~=me.faction then return end
        return eligible(ns.Safe(GetUnitName,unit,true) or ns.Safe(UnitName,unit),id)
    end
    local raid=ns.Safe(IsInRaid)
    local count=raid and ns.Number(ns.Safe(GetNumGroupMembers)) or ns.Number(ns.Safe(GetNumSubgroupMembers))
    if not count then count=math.max(0,(ns.Number(ns.Safe(GetNumGroupMembers)) or 0)-1) end
    for i=1,math.min(40,count) do
        local name,k=unitCandidate((raid and "raid" or "party")..i)
        if name then return name,k end
    end
    for _,unit in ipairs({"target","mouseover"}) do
        local name,k=unitCandidate(unit); if name then return name,k end
    end
    for i=1,40 do
        local name,k=unitCandidate("nameplate"..i); if name then return name,k end
    end
    local friends=ns.Number(ns.Safe(C_FriendList and C_FriendList.GetNumFriends)) or 0
    for i=1,math.min(1000,friends) do
        local info=ns.Safe(C_FriendList.GetFriendInfoByIndex,i)
        if type(info)=="table" and ns.Readable(info.connected) and info.connected==true then
            local name,k=eligible(info.name,info.guid); if name then return name,k end
        end
    end
    if ns.Safe(IsInGuild) and GetGuildRosterInfo then
        local members=ns.Number(ns.Safe(GetNumGuildMembers)) or 0
        for i=1,math.min(1000,members) do
            local ok,name,_,_,_,_,_,_,_,online,_,_,_,_,_,_,_,id=pcall(GetGuildRosterInfo,i)
            if ok and ns.Readable(online) and online==true then
                local candidate,k=eligible(name,id); if candidate then return candidate,k end
            end
        end
    end
end

local function discover(automatic)
    local target,k,manual=discoverCandidate(automatic)
    if not target then return end
    local me=localProfile()
    if not me then return end
    local entry=addPacket(table.concat({"H",tostring(PROTOCOL),code(me.catalog),me.id,code(me.revision),code(ns.Now()),"0",clean(me.name,42)},"|"),"WHISPER",target)
    if entry then
        entry.discoveryAutomatic=not manual
        ns.db.discoveryAttempts[k]=ns.Now()
        return manual
    end
end

local function knownWhisperPeer()
    local ids,now={},ns.Now()
    for id,p in pairs(ns.db.peers) do
        if not p.season and p.whisperAt and p.whisperAt>=now-MAX_AGE and not ns.db.ignored[p.id] then ids[#ids+1]=id end
    end
    if #ids==0 then return end
    table.sort(ids); peerIndex=peerIndex%#ids+1
    local profile=ns.db.peers[ids[peerIndex]]
    return profile.whisperSender or profile.name
end

function ns.Sync(target,automatic)
    if not ns.db.settings.share then if not automatic then ns.Print("Enable leaderboard sharing in Settings first.") end return end
    if not registered then ns.network.status="Messaging unavailable"; return end
    if target then target=target:match("^%s*(.-)%s*$"); if target=="" then target=nil end end
    local restriction=restrictionReason()
    ns.network.restriction=restriction
    if restriction==CHAT_LOCKDOWN then
        ns.network.restriction=restriction; ns.network.status=restriction
        if not automatic then ns.Print(restriction..". Synchronization is paused until the game permits messaging.") end
        return
    end
    if restriction==REALM_RESTRICTION and not target then
        target=knownWhisperPeer()
        if not target then
            if not automatic then
                ns.network.status="No direct peers connected yet"
                ns.Print("Enter an online player's name once they have SimpleAchievement installed and shared rankings enabled.")
            end
            return
        end
    end
    local road,address=route(target)
    if not road then ns.network.status="No route available"; if not automatic then ns.Print("Join a guild or group, or enter a participating peer's character name.") end return end
    local me=localProfile()
    if not me then ns.network.status="Character identity unavailable"; return end
    if road=="WHISPER" and samePlayer(address,me.name) then
        if not automatic then ns.Print("Enter another participating character's name to sync.") end
        return
    end
    enqueue(me,road,address)
    enqueue(localProfile(ns.SeasonID()),road,address)
    if road=="WHISPER" then
        addPacket(table.concat({"R",tostring(PROTOCOL),code(me.catalog),me.id,code(me.revision),code(ns.Now()),"0"},"|"),road,address)
        if not automatic then pendingPeer={target=address} end
    end
    -- Add a single cached remote summary per interval, rotating through known
    -- participants. Never relay received data immediately or respond in bursts.
    local keys={}; for k,p in pairs(ns.db.peers) do if p.at>=ns.Now()-MAX_AGE and not ns.db.ignored[p.id] then keys[#keys+1]=k end end
    table.sort(keys)
    if #keys>0 then ns.relayIndex=(ns.relayIndex or 0)%#keys+1; enqueue(ns.db.peers[keys[ns.relayIndex]],road,address) end
    ns.network.status="Queued via "..road; ns.dirty=false
    if not automatic then ns.Print("Queued enabled leaderboard records via "..road..".") end
    return true
end

function ns.SetSharing(enabled)
    ns.db.settings.share=enabled==true
    if not enabled then
        queue={}; partial={}; pendingPeer=nil; whoCandidates={}; ns.db.settings.autoSync=false; ns.network.status="Disabled"; ns.network.restriction=nil
        if whoSearch then finishWho() end
    else
        ns.network.restriction=restrictionReason()
        ns.network.status=restrictionStatus(ns.network.restriction) or (registered and "Ready" or "Messaging unavailable")
        nextSync=GetTime()+15+math.random(0,30)
        nextDiscovery=GetTime()+10+math.random(0,15)
    end
end

function ns.Rank(season,kind,filter,search)
    local localRecord=localProfile(season)
    if not localRecord then return {} end
    local rows={localRecord}; local now=ns.Now()
    for _,p in pairs(ns.db.peers) do
        if p.season==season and ns.RealmKey(p.id)==ns.RealmKey(localRecord.id) and p.at>=now-MAX_AGE and not ns.db.ignored[p.id] and p.id~=localRecord.id then rows[#rows+1]=p end
    end
    local results={}
    for _,p in ipairs(rows) do
        local valid=not filter or filter=="Realm" or (filter=="Faction" and p.faction==localRecord.faction)
            or (filter=="Guild" and localRecord.guild~="" and p.guild==localRecord.guild)
            or (filter=="Class" and p.class==localRecord.class)
            or (filter=="Friends" and (p.id==localRecord.id or (ns.Safe(C_FriendList and C_FriendList.IsFriend,p.id)==true)))
        if valid then
            local value
            if kind=="overall" or kind=="guilds" then value=p.points
            elseif kind=="completion" then value=p.standard or 0
            elseif ns.categoryByID[kind] then value=p.categories[kind] or 0
            else value=p.stats[kind] end
            if value~=nil then results[#results+1]={profile=p,value=value} end
        end
    end
    if kind=="guilds" then
        local guilds={}
        for _,r in ipairs(results) do
            local p=r.profile
            if p.guild~="" then
                local g=guilds[p.guild] or {profile={id=p.guild,name=p.guild,guild=p.guild,completed=0},value=0,members=0,total=0}
                guilds[p.guild]=g; g.total=g.total+r.value; g.members=g.members+1
            end
        end
        results={}; for _,g in pairs(guilds) do if g.members>=2 then g.value=g.total/g.members; results[#results+1]=g end end
    end
    table.sort(results,function(a,b)
        if a.value~=b.value then return a.value>b.value end
        if (a.profile.completed or 0)~=(b.profile.completed or 0) then return (a.profile.completed or 0)>(b.profile.completed or 0) end
        return a.profile.id<b.profile.id
    end)
    for i,row in ipairs(results) do row.rank=i end
    if not season and kind=="overall" and (not filter or filter=="Realm") then
        ns.db.rankPositions=ns.db.rankPositions or {}
        local positions=ns.db.rankPositions
        local current={}
        for _,row in ipairs(results) do
            local old=positions[row.profile.id]
            local movement=old and (old.rank~=row.rank and old.rank-row.rank or old.movement) or nil
            current[row.profile.id]={rank=row.rank,movement=movement}
            row.movement=movement
        end
        ns.db.rankPositions=current
    end
    if search and search~="" then
        local matched={}; for _,row in ipairs(results) do if row.profile.name:lower():find(search:lower(),1,true) then matched[#matched+1]=row end end
        return matched
    end
    return results
end

function ns.Champions()
    local result={}
    local function winner(kind,title)
        local ranks=ns.Rank(nil,kind,"Realm")
        if #ranks<2 or ranks[1].value<=0 then return end
        local first=ranks[1]; local record={kind=kind,title=title,id=first.profile.id,name=first.profile.name,value=first.value}
        result[#result+1]=record
        local old=ns.db.champions[kind]
        if not old or old.id~=record.id then
            if old then
                old.untilAt=ns.Now(); ns.db.championHistory[#ns.db.championHistory+1]=old
                if #ns.db.championHistory>100 then table.remove(ns.db.championHistory,1) end
            end
            record.since=ns.Now(); ns.db.champions[kind]=record
        else old.value=math.max(old.value,record.value); record.since=old.since end
    end
    winner("overall","Legend of Azeroth")
    for _,cat in ipairs(ns.categories) do if cat[1]~="general" then winner(cat[1],cat[4]) end end
    return result
end

function ns.OnSeasonClosed(id)
    local ranks=ns.Rank(id,"overall","Realm")
    if #ranks>=2 and ranks[1].value>0 then
        local me=ns.Identity(); local season=ns.db.seasons[id]
        season.knownWinner=ranks[1].profile.name; season.knownScore=ranks[1].value
        if me and ranks[1].profile.id==me.id then season.badge="First among known participants" end
    end
end

function ns.InitNetwork()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix and C_ChatInfo.SendAddonMessage then
        local result=ns.Safe(C_ChatInfo.RegisterAddonMessagePrefix,PREFIX)
        registered=result==0 or result==true or ns.Safe(C_ChatInfo.IsAddonMessagePrefixRegistered,PREFIX)==true
    end
    -- Retire the old custom-channel option. Forever can reject this transport
    -- even when the client successfully joins the channel.
    if ns.db.settings.channel then
        ns.db.settings.channel=false
        local channel=ns.Safe(GetChannelName,"SimpleAchievements")
        if type(channel)=="number" and channel>0 and LeaveChannelByName then pcall(LeaveChannelByName,"SimpleAchievements") end
    end
    ns.network.restriction=ns.db.settings.share and restrictionReason() or nil
    ns.network.status=ns.db.settings.share and (not registered and "Unavailable" or restrictionStatus(ns.network.restriction) or "Ready") or "Disabled"
    nextSync=GetTime()+15+math.random(0,30)
    nextDiscovery=GetTime()+10+math.random(0,15)
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:RegisterEvent("WHO_LIST_UPDATE")
end

frame:SetScript("OnEvent",function(_,event,...)
    if not ns.db then return end
    if event=="CHAT_MSG_ADDON" then receive(...) end
    if event=="WHO_LIST_UPDATE" then receiveWho() end
end)
local elapsed,lastChampions=0,0
local sendErrors={[1]="Invalid prefix",[2]="Invalid message",[3]="Addon messages throttled",[4]="Invalid chat type",
    [5]="Not in group",[6]="Peer name required",[7]="Invalid channel",[8]="Channel throttled",[9]="Game send error",
    [10]="Not in guild",[11]="Game messaging restricted",[12]="Peer offline"}

frame:SetScript("OnUpdate",function(_,delta)
    if not ns.db or not ns.db.settings.share or not registered then return end
    elapsed=elapsed+delta; if elapsed<.2 then return end; elapsed=0
    local now=GetTime()
    if whoSearch and now>=whoSearch.deadline then
        finishWho(); ns.network.status="Player search timed out"
        if ns.Refresh then ns.Refresh() end
    end
    if pendingPeer and pendingPeer.deadline and now>=pendingPeer.deadline then
        ns.network.status="No reply from "..pendingPeer.target
        ns.Print(ns.network.status..". Check that the peer is online, using the compatible addon, and sharing rankings.")
        pendingPeer=nil
        if ns.Refresh then ns.Refresh() end
    end
    if now-lastChampions>=60 then lastChampions=now; ns.Champions() end
    if InCombatLockdown and InCombatLockdown() then return end
    local restriction=restrictionReason()
    if restriction~=ns.network.restriction then
        ns.network.restriction=restriction; ns.network.status=restrictionStatus(restriction) or "Ready"
        if ns.Refresh then ns.Refresh() end
    end
    if restriction==CHAT_LOCKDOWN then return end
    if restriction==REALM_RESTRICTION then
        -- The restricted client has demonstrated that targeted WHISPER can
        -- deliver. Never use a broadcast transport while that flag is set.
        for i=#queue,1,-1 do if queue[i].road~="WHISPER" then table.remove(queue,i) end end
    end
    if ns.db.settings.autoSync and now>=nextSync and #queue==0 then
        nextSync=now+math.max(60,(ns.db.settings.syncMinutes or 5)*60)+math.random(0,30)
        ns.Sync(nil,true)
        if ns.Refresh then ns.Refresh() end
    end
    if #queue==0 and now>=nextDiscovery and now>=discoveryPaused and (ns.db.settings.autoSync or #whoCandidates>0) then
        local inside=ns.Safe(IsInInstance)
        if inside~=true then
            local manual=discover(ns.db.settings.autoSync)
            nextDiscovery=now+(manual and WHO_DISCOVERY_INTERVAL or DISCOVERY_INTERVAL)
        end
    end
    if #queue==0 or now-lastSend<3 then return end
    local entry=table.remove(queue,1); lastSend=now
    if entry.discoveryAutomatic and not ns.db.settings.autoSync then return end
    local ok,result=pcall(C_ChatInfo.SendAddonMessage,PREFIX,entry.payload,entry.road,entry.target)
    if ok and ns.Readable(result) and (result==0 or result==true) then
        ns.network.sent=ns.network.sent+1; ns.network.status="Sent via "..entry.road
        if entry.payload:sub(1,2)=="H|" then
            ns.network.discoverySent=ns.network.discoverySent+1; ns.network.status="Discovery check sent"
        end
        if pendingPeer and entry.road=="WHISPER" and entry.target==pendingPeer.target and entry.payload:sub(1,2)=="R|" then
            pendingPeer.deadline=now+30
            ns.network.status="Awaiting peer reply"
        end
    else
        local code=ok and ns.Number(result)
        ns.network.status=(code and sendErrors[code] or "Send unavailable").." ("..entry.road..")"
        if code==3 or code==8 then
            entry.retries=(entry.retries or 0)+1
            if entry.retries<=2 then table.insert(queue,1,entry) end
        else
            for i=#queue,1,-1 do if queue[i].road==entry.road and queue[i].target==entry.target then table.remove(queue,i) end end
            if pendingPeer and entry.road=="WHISPER" and entry.target==pendingPeer.target then
                pendingPeer=nil; ns.Print("Peer sync: "..ns.network.status..".")
            end
            if entry.road=="WHISPER" and (code==4 or code==7 or code==11) then
                if entry.payload:sub(1,2)=="H|" then
                    discoveryPaused=now+600
                    ns.network.status="Discovery paused by game"
                end
                for _,p in pairs(ns.db.peers) do
                    if p.whisperSender==entry.target or p.name==entry.target then p.whisperAt=nil; p.whisperSender=nil end
                end
            end
        end
        lastSend=now+15
    end
    if ns.Refresh then ns.Refresh() end
end)
