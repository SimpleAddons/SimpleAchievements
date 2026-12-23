local addon, ns = ...
local frame=CreateFrame("Frame")
local epoch, seasonLength=1796083200,90*86400 -- December 1, 2026 UTC; globally fixed 90-day seasons.
local defaults={ notifications=true, sound=true, animations=true, minPoints=5, duration=4,
    scale=1, tracker=true, trackerCombat=false, share=true, autoSync=true, shareGuild=true,
    shareDetails=true, tooltips=false, channel=false, syncMinutes=5, accountView=false, minimap=true,
    trackerScale=1, trackerOpacity=.95, trackerLocked=false, soundChoice=1 }

function ns.Readable(value) return not (issecretvalue and issecretvalue(value)) end
function ns.Safe(fn,...)
    if type(fn)~="function" then return end
    local ok,result=pcall(fn,...)
    if ok and ns.Readable(result) then return result end
end
function ns.Number(value)
    if ns.Readable(value) and type(value)=="number" and value==value and math.abs(value)<1e15 then return value end
end
function ns.Now() return ns.Safe(GetServerTime) or time() end
function ns.SeasonID(at) return math.max(1,math.floor(((at or ns.Now())-epoch)/seasonLength)+1) end
function ns.SeasonDates(id) return epoch+(id-1)*seasonLength,epoch+id*seasonLength end
function ns.Short(value)
    if value>=1000000 then return string.format("%.1fm",value/1000000) end
    if value>=10000 then return string.format("%.1fk",value/1000) end
    return tostring(math.floor(value+.5))
end
function ns.Format(stat, value)
    value=value or 0
    if ns.stats[stat] and ns.stats[stat].format=="gold" then return string.format("%.2fg",value/10000) end
    return ns.Short(value)
end
function ns.RawTarget(def) return ns.stats[def.stat].format=="gold" and def.target*10000 or def.target end
function ns.Value(def) return ns.db.stats[def.stat] or 0 end
function ns.Print(message) print("|cffffca6bSimpleAchievements|r "..message) end
function ns.RealmKey(id)
    local realm=type(id)=="string" and id:match("^Player%-(%d+)%-")
    return realm and ("Realm-"..realm) or nil
end
function ns.Identity()
    local id=ns.Safe(UnitGUID,"player")
    if type(id)~="string" or not id:match("^Player%-[%w%-]+$") then return end
    local name=ns.Safe(GetUnitName,"player",true) or ns.Safe(UnitName,"player")
    local ok,_,class=pcall(UnitClass,"player")
    local realm=ns.RealmKey(id)
    if not realm then return end
    local guild=ns.Safe(GetGuildInfo,"player") or ""
    local faction=ns.Safe(UnitFactionGroup,"player") or ""
    if type(name)~="string" or name=="" then return end
    return {id=id,name=name,realm=realm,class=ok and ns.Readable(class) and class or "",faction=faction,
        guild=guild,level=ns.Number(ns.Safe(UnitLevel,"player")) or 1}
end

local function countEarned()
    local total, categories=0,{}
    for _, category in ipairs(ns.categories) do categories[category[1]]=0 end
    for id in pairs(ns.db.earned) do
        local def=ns.byID[id]
        if def and not def.feat then total=total+1; categories[def.category]=categories[def.category]+1 end
    end
    local complete=0
    for _, category in ipairs(ns.categories) do
        if category.total>0 and categories[category[1]]>=category.total then complete=complete+1 end
    end
    return total,complete
end

function ns.CurrentSeason()
    local id=ns.SeasonID()
    local prior=ns.db.currentSeason
    if prior and prior~=id and ns.db.seasons[prior] then
        ns.db.seasons[prior].closed=true
        ns.db.seasons[prior].closedAt=ns.Now()
        if ns.OnSeasonClosed then ns.OnSeasonClosed(prior) end
    end
    ns.db.currentSeason=id
    ns.db.seasons[id]=ns.db.seasons[id] or { stats={}, points=0, categories={}, completed=0 }
    local season=ns.db.seasons[id]
    season.stats=season.stats or {}; season.categories=season.categories or {}; season.goals=season.goals or {}
    return season,id
end

local function evaluateSeason(season,stat)
    for _,goal in ipairs(ns.seasonGoals) do
        if goal.stat==stat and not season.goals[goal.id] and (season.stats[stat] or 0)>=goal.target then
            season.goals[goal.id]=ns.Now(); season.points=season.points+goal.points; season.completed=season.completed+1
            season.categories[goal.category]=(season.categories[goal.category] or 0)+goal.points
            if ns.Notify then ns.Notify({id=goal.id,name=goal.name,description="Seasonal objective completed!",icon=goal.icon,points=goal.points}) end
        end
    end
end

local pendingRefresh=false
function ns.Changed()
    ns.db.revision=(ns.db.revision or 0)+1
    ns.db.updated=ns.Now()
    ns.dirty=true
    if not pendingRefresh and C_Timer then
        pendingRefresh=true
        C_Timer.After(.15,function()
            pendingRefresh=false
            if ns.Refresh then ns.Refresh() end
        end)
    elseif not C_Timer and ns.Refresh then ns.Refresh() end
end

local evaluatingMeta=false
function ns.LifetimePoints()
    local points=0
    for id,record in pairs(ns.db.earned) do
        local def=ns.byID[id]
        if def then points=points+(record.points or def.points) end
    end
    return points
end
local function award(def, historical)
    if ns.db.earned[def.id] then return end
    local previousRank=not historical and ns.Prestige(ns.LifetimePoints())
    local at=ns.Now()
    local season,id=ns.CurrentSeason()
    ns.db.earned[def.id]={at=at,retro=historical==true,season=not historical and id or nil,points=def.points}
    if not historical then
        season.points=season.points+def.points
        season.completed=season.completed+1
        season.categories[def.category]=(season.categories[def.category] or 0)+def.points
        if ns.Notify then ns.Notify(def) end
        local rank=ns.Prestige(ns.LifetimePoints())
        if rank.points>previousRank.points and ns.NotifyPrestige then ns.NotifyPrestige(rank) end
        ns.db.activity[#ns.db.activity+1]={id=def.id,at=at}
        if #ns.db.activity>100 then table.remove(ns.db.activity,1) end
        local identity=ns.Identity() or ns.db.identity
        local previous=ns.db.firstRecords[def.id]
        if identity and (not previous or at<previous.at or (at==previous.at and identity.id<previous.id)) then
            ns.db.firstRecords[def.id]={id=identity.id,name=identity.name,at=at}
        end
    end
    ns.db.tracked[def.id]=nil
    ns.Changed()
end

function ns.Evaluate(stat,historical)
    local earned=false
    for _,def in ipairs(ns.byStat[stat] or {}) do
        if not ns.db.earned[def.id] and ns.Value(def)>=ns.RawTarget(def) then award(def,historical); earned=true end
    end
    if earned and not evaluatingMeta then
        evaluatingMeta=true
        local count,complete=countEarned()
        ns.db.stats.standard=count; ns.db.stats.categories=complete
        ns.Evaluate("standard",historical); ns.Evaluate("categories",historical)
        evaluatingMeta=false
    end
end

function ns.Increment(stat, amount, historical)
    if not ns.stats[stat] or not ns.Number(amount) or amount==0 then return end
    local season=ns.CurrentSeason()
    ns.db.stats[stat]=(ns.db.stats[stat] or 0)+amount
    if not historical then season.stats[stat]=(season.stats[stat] or 0)+amount; evaluateSeason(season,stat) end
    ns.Evaluate(stat,historical); ns.Changed()
end

function ns.Peak(stat,value,historical)
    if not ns.stats[stat] or not ns.Number(value) or value<0 then return end
    local old=ns.db.stats[stat] or 0
    if value>old then
        ns.db.stats[stat]=value
        if not historical then
            local season=ns.CurrentSeason()
            if ns.stats[stat].format=="gold" or stat=="level" or stat:match("^skill") or stat=="killstreak" or stat=="pvpstreak" then
                season.stats[stat]=math.max(season.stats[stat] or 0,value)
            else season.stats[stat]=(season.stats[stat] or 0)+value-old end
            evaluateSeason(season,stat)
        end
        ns.Evaluate(stat,historical); ns.Changed()
    end
end

function ns.Unique(stat, key, historical)
    if type(key)~="string" and type(key)~="number" then return end
    ns.db.sets[stat]=ns.db.sets[stat] or {}
    local set=ns.db.sets[stat]
    if set[key] then return false end
    set[key]=true
    ns.Peak(stat,(ns.db.stats[stat] or 0)+1,historical)
    return true
end

function ns.Summary(seasonID)
    local identity=ns.Identity() or ns.db.identity
    if not identity then return end
    local profile={}
    for key,value in pairs(identity) do profile[key]=value end
    profile.realm=ns.RealmKey(profile.id) or profile.realm
    profile.guild=ns.db.settings.shareGuild and profile.guild or ""
    profile.revision=ns.db.revision or 0; profile.at=ns.db.updated or ns.Now(); profile.catalog=ns.catalogVersion
    profile.categories={}; profile.stats={}; profile.points=0; profile.completed=0; profile.standard=0
    if seasonID then
        local season=ns.db.seasons[seasonID] or {stats={},categories={},points=0,completed=0}
        profile.season=seasonID; profile.points=season.points or 0; profile.completed=season.completed or 0
        for key,value in pairs(season.categories) do profile.categories[key]=value end
        for _,key in ipairs(ns.rankedStats) do profile.stats[key]=math.floor(season.stats[key] or 0) end
    else
        for id,record in pairs(ns.db.earned) do
            local def=ns.byID[id]
            if def then
                local points=record.points or def.points
                profile.points=profile.points+points; profile.completed=profile.completed+1
                if not def.feat then profile.standard=profile.standard+1 end
                profile.categories[def.category]=(profile.categories[def.category] or 0)+points
            end
        end
        for _,key in ipairs(ns.rankedStats) do profile.stats[key]=math.floor(ns.db.stats[key] or 0) end
    end
    return profile
end

function ns.RefreshAccount()
    if not ns.db or not ns.account then return end
    local profile=ns.Summary()
    if not profile then return end
    local ids={}; for id in pairs(ns.db.earned) do ids[id]=true end
    ns.account.characters[profile.id]={profile=profile,earned=ids}
end

function ns.AccountSummary()
    local unique,points,completed,characters={},0,0,0
    for _,char in pairs(ns.account.characters) do
        characters=characters+1
        for id in pairs(char.earned) do
            if ns.byID[id] and not unique[id] then unique[id]=true; completed=completed+1; points=points+ns.byID[id].points end
        end
    end
    return points,completed,characters
end

function ns.Track(id)
    if not ns.byID[id] or ns.db.earned[id] then return end
    if ns.db.tracked[id] then ns.db.tracked[id]=nil
    else
        local count=0; for _ in pairs(ns.db.tracked) do count=count+1 end
        if count>=5 then ns.Print("Track up to five achievements at a time.") return end
        ns.db.tracked[id]=true
    end
    if ns.Refresh then ns.Refresh() end
end

local function migrateCatalog(db)
    if db.schema>=ns.schema then return end
    if db.schema<2 then
        local retired={profit_1=5,profit_10=10,profit_100=25,profit_1000=50}
        for id,points in pairs(retired) do
            local record=db.earned[id]
            local season=record and record.season and db.seasons[record.season]
            if season then
                local earnedPoints=record.points or points
                season.points=math.max(0,(season.points or 0)-earnedPoints)
                season.completed=math.max(0,(season.completed or 0)-1)
                season.categories=season.categories or {}
                season.categories.economy=math.max(0,(season.categories.economy or 0)-earnedPoints)
            end
            db.earned[id]=nil; db.tracked[id]=nil; db.firstRecords[id]=nil
        end
        for i=#db.activity,1,-1 do if retired[db.activity[i].id] then table.remove(db.activity,i) end end
        db.stats.profit=nil; db.purchaseLots=nil
        for _,season in pairs(db.seasons) do if season.stats then season.stats.profit=nil end end
    end
    -- Catalog definitions and the statistical packet layout changed. Cached
    -- rankings are incompatible until those players update and sync again.
    for key,profile in pairs(db.peers) do if profile.catalog~=ns.catalogVersion then db.peers[key]=nil end end
    db.rankPositions={}; db.champions={}
    db.stats.standard,db.stats.categories=countEarned()
    db.schema=ns.schema; db.revision=db.revision+1; db.updated=ns.Now()
    return true
end

local function initialize()
    SimpleAchievementsDB=SimpleAchievementsDB or {}
    ns.db=SimpleAchievementsDB
    local db=ns.db
    local newSettings=db.settings==nil
    db.schema=db.schema or 1; db.created=db.created or ns.Now(); db.updated=db.updated or db.created
    db.stats=db.stats or {}; db.earned=db.earned or {}; db.sets=db.sets or {}; db.activity=db.activity or {}
    db.tracked=db.tracked or {}; db.seasons=db.seasons or {}; db.peers=db.peers or {}; db.ignored=db.ignored or {}
    db.champions=db.champions or {}; db.championHistory=db.championHistory or {}; db.firstRecords=db.firstRecords or {}
    db.settings=db.settings or {}; db.revision=db.revision or 0; db.recentDeaths=db.recentDeaths or {}
    local upgraded=migrateCatalog(db)
    for key,value in pairs(defaults) do if db.settings[key]==nil then db.settings[key]=value end end
    SimpleAchievementsAccountDB=SimpleAchievementsAccountDB or {schema=1,characters={}}
    ns.account=SimpleAchievementsAccountDB; ns.account.characters=ns.account.characters or {}
    ns.CurrentSeason()
    db.identity=ns.Identity() or db.identity
    if upgraded then
        for _,stat in ipairs(ns.statOrder) do if db.stats[stat.id] then ns.Evaluate(stat.id,true) end end
    end
    if ns.InitUI then ns.InitUI() end
    if ns.InitNetwork then ns.InitNetwork() end
    if ns.InitTracking then ns.InitTracking() end
    ns.RefreshAccount()
    ns.Print("Type /sa to open your achievement journal.")
    if newSettings then ns.Print("Shared rankings and automatic discovery are enabled. You can change sharing in Settings.") end
end

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent",function(self,event,name)
    if event=="ADDON_LOADED" and name==addon then initialize(); self:UnregisterEvent("ADDON_LOADED")
    elseif event=="PLAYER_LOGOUT" and ns.db then ns.RefreshAccount() end
end)
