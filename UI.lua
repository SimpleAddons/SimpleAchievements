local _,ns=...
local panel,tracker,toast,profile,mini
local tab,category,filter,sort,query,page="Overview","all","All","Catalog","",1
local boardKind,boardFilter,boardSeason,boardGroup,boardPage="overall","Realm",nil,"Points",1
local statsSeason,championHistory,activityFirst=false,false,false
local ROWS=7
local dark={.026,.038,.051,.98}
local gold={1,.78,.36}
local textColor={.88,.92,.96}
local muted={.57,.66,.75}
local green={.51,.94,.64}
local completedIcon="|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14:0:0|t "
local toastQueue={}
local popupSounds={ {"Achievement",12891},{"Level up",888},{"Bell",12867} }

local function font(parent,size,color,align)
    local text=parent:CreateFontString(nil,"OVERLAY")
    text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size,"OUTLINE")
    text:SetTextColor(unpack(color or textColor)); text:SetJustifyH(align or "LEFT")
    return text
end
local function label(parent,x,y,w,size,color,text,align)
    local control=font(parent,size,color,align)
    control:SetPoint("TOPLEFT",x,y); control:SetWidth(w); control:SetWordWrap(false)
    if text then control:SetText(text) end
    return control
end
local function fill(parent,r,g,b,a)
    local texture=parent:CreateTexture(nil,"BACKGROUND"); texture:SetColorTexture(r,g,b,a); texture:SetAllPoints(); return texture
end
local function styled(frame,color)
    frame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=15})
    frame:SetBackdropColor(unpack(dark)); frame:SetBackdropBorderColor(unpack(color or {.57,.43,.22,1}))
end
local function button(parent,title,w,h,x,y,handler)
    local btn=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    btn:SetSize(w,h); btn:SetPoint("TOPLEFT",x,y); btn:SetText(title); btn:SetScript("OnClick",handler)
    return btn
end
local function buttonText(btn,text) btn:SetText(text) end
local function icon(parent,name,size,x,y)
    local texture=parent:CreateTexture(nil,"ARTWORK")
    texture:SetSize(size,size); texture:SetPoint("TOPLEFT",x,y)
    texture:SetTexture("Interface\\Icons\\"..(name or "INV_Misc_Book_09")); texture:SetTexCoord(.07,.93,.07,.93)
    return texture
end
local function setIcon(texture,name) texture:SetTexture("Interface\\Icons\\"..(name or "INV_Misc_Book_09")) end
local function line(parent,x,y,width)
    local texture=parent:CreateTexture(nil,"ARTWORK"); texture:SetColorTexture(.62,.48,.26,.8)
    texture:SetSize(width,1); texture:SetPoint("TOPLEFT",x,y)
end
local function bar(parent,x,y,w,h)
    local frame=CreateFrame("StatusBar",nil,parent)
    frame:SetSize(w,h); frame:SetPoint("TOPLEFT",x,y); frame:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    frame:SetStatusBarColor(.73,.51,.18,1); frame:SetMinMaxValues(0,1); frame:SetValue(0)
    local background=frame:CreateTexture(nil,"BACKGROUND"); background:SetAllPoints(); background:SetColorTexture(.08,.12,.16,1)
    return frame
end
local function move(frame,setting)
    frame:SetClampedToScreen(true); frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",frame.StartMoving)
    frame:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing(); local x,y=self:GetCenter(); local cx,cy=UIParent:GetCenter()
        if x and y and cx and cy then ns.db.settings[setting]={x=x-cx,y=y-cy} end
    end)
end
local function place(frame,setting,x,y)
    local saved=ns.db.settings[setting] or {}; frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"CENTER",saved.x or x,saved.y or y)
end
local function headerButton(parent,handler)
    local control=CreateFrame("Button",nil,parent,"BackdropTemplate"); control:SetSize(23,23)
    control:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    control:SetBackdropColor(.12,.065,.035,.96); control:SetBackdropBorderColor(.58,.44,.24,.95)
    control:SetScript("OnClick",handler)
    return control
end
local function closeButton(parent,handler)
    local close=headerButton(parent,handler)
    close:SetPoint("TOPRIGHT",-8,-8)
    local title=font(close,17,gold,"CENTER"); title:SetPoint("CENTER"); title:SetText("X")
    return close
end
local function input(parent,width,x,y,placeholder,callback)
    local field=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    field:SetSize(width,25); field:SetPoint("TOPLEFT",x,y); field:SetAutoFocus(false); field:SetMaxLetters(60)
    field:SetScript("OnEscapePressed",field.ClearFocus); field:SetScript("OnEnterPressed",field.ClearFocus)
    local hint=label(field,6,-5,width-10,12,muted,placeholder)
    field:SetScript("OnTextChanged",function(self,userInput)
        local text=self:GetText(); hint:SetShown(text=="" and not self:HasFocus())
        if userInput and callback then callback(text) end
    end)
    field:SetScript("OnEditFocusGained",function() hint:Hide() end)
    field:SetScript("OnEditFocusLost",function(self) hint:SetShown(self:GetText()=="") end)
    return field
end
local function cycle(values,current)
    for i,v in ipairs(values) do if v==current then return values[i%#values+1] end end
    return values[1]
end
local function selectTab(name)
    tab=name; page=1; query=""; if panel then panel.search:SetText("") end
    ns.Refresh()
end
local function dateText(at) return type(at)=="number" and date("%b %d, %Y",at) or "—" end
local function classColor(profileData)
    local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[profileData.class]
    if c then return c.r,c.g,c.b end
    return unpack(textColor)
end
local function className(token)
    if type(token)~="string" then return "" end
    local localized=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]
    return localized or (token:sub(1,1):upper()..token:sub(2):lower())
end
local function prestigeText(rank)
    local r,g,b=unpack(rank.color)
    return string.format("|TInterface\\Icons\\%s:16:16:0:0|t |cff%02x%02x%02x%s|r",rank.icon,
        math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5),rank.name)
end
local function profilePrestige(data)
    if not data.season then return ns.Prestige(data.points) end
    local me=ns.Identity()
    if me and data.id==me.id then return ns.Prestige(ns.LifetimePoints()) end
    local lifetime=ns.db.peers[data.id..":0"]
    if lifetime then return ns.Prestige(lifetime.points) end
end

local function renderProfileDetails()
    local ids=ns.ProfileAchievementIDs(profile.data)
    if not ids then return end
    local detail=profile.detail
    detail.page=math.max(1,math.min(detail.page or 1,math.max(1,math.ceil(#ids/9))))
    for i,row in ipairs(detail.rows) do
        local id=ids[(detail.page-1)*9+i]; row:SetShown(id~=nil)
        if id then local def=ns.byID[id]; row:SetText("|cffd1b76c"..def.points.." pts|r   "..def.name) end
    end
    detail.count:SetText(#ids.." completed  •  "..detail.page.." / "..math.max(1,math.ceil(#ids/9)))
    detail.prev:SetEnabled(detail.page>1); detail.next:SetEnabled(detail.page*9<#ids)
    detail:Show()
end

local function showProfile(data)
    profile.data=data
    profile.detail:Hide(); profile.detail.page=1
    profile.name:SetText(data.name or "Unknown adventurer"); profile.name:SetTextColor(classColor(data))
    local detail="Level "..tostring(data.level or "?").."  •  "..(data.faction or "")
    if data.guild and data.guild~="" then detail=detail.."  •  "..data.guild end
    profile.subtitle:SetText(detail)
    local prestige=profilePrestige(data)
    profile.points:SetText((prestige and prestigeText(prestige).."  •  " or "")..ns.Short(data.points or 0).." pts")
    profile.completion:SetText((data.completed or 0).." earned  •  Updated "..dateText(data.at))
    local rank=ns.Rank(data.season,"overall","Realm")
    local pos="—"; for _,row in ipairs(rank) do if row.profile.id==data.id then pos="#"..row.rank break end end
    profile.rank:SetText("Known rank "..pos..(data.direct==false and "  •  Relayed record" or ""))
    for i,cat in ipairs(ns.categories) do
        profile.rows[i]:SetText(cat[2].."  |cffffcc66"..tostring(data.categories[cat[1]] or 0).." pts|r")
    end
    local titles={}; for _,champ in ipairs(ns.Champions()) do if champ.id==data.id then titles[#titles+1]=champ.title end end
    profile.titles:SetText(#titles>0 and table.concat(titles,", ") or "No current known championship")
    local latest=ns.byID[data.latest]; profile.latest:SetText(latest and ("Recent: "..latest.name) or "Achievement details are shared only when enabled.")
    profile.ignore:SetShown(data.id~=(ns.Identity() or {}).id)
    profile.ignore:SetText(ns.db.ignored[data.id] and "Unignore" or "Ignore record")
    profile.request:SetText(ns.ProfileAchievementIDs(data) and "View achievements" or "Request achievements")
    profile.request:SetEnabled(not data.season)
    profile:Show()
end

local function buildProfile()
    profile=CreateFrame("Frame","SimpleAchievementsProfile",UIParent,"BackdropTemplate"); styled(profile)
    profile:SetSize(480,385); profile:SetPoint("CENTER",UIParent,"CENTER",0,0); profile:SetFrameStrata("FULLSCREEN_DIALOG")
    profile:SetClampedToScreen(true); profile:EnableMouse(true); closeButton(profile,function() profile:Hide() end)
    profile.name=label(profile,22,-18,435,22,gold); profile.subtitle=label(profile,22,-49,435,12,muted)
    profile.points=label(profile,22,-78,435,23,gold); profile.completion=label(profile,22,-108,435,13,textColor)
    profile.rank=label(profile,22,-130,435,12,green); line(profile,22,-152,436)
    profile.rows={}
    for i=1,#ns.categories do profile.rows[i]=label(profile,22+((i-1)%2)*219,-165-math.floor((i-1)/2)*20,216,12,textColor) end
    profile.titles=label(profile,22,-311,436,12,gold); profile.latest=label(profile,22,-330,436,11,muted)
    profile.ignore=button(profile,"Ignore record",138,24,320,-351,function()
        local id=profile.data and profile.data.id; if not id then return end
        ns.db.ignored[id]=not ns.db.ignored[id] or nil; profile:Hide(); ns.Refresh()
    end)
    profile.request=button(profile,"View achievements",160,24,22,-351,function()
        if ns.ProfileAchievementIDs(profile.data) then renderProfileDetails()
        else ns.RequestProfile(profile.data); profile.request:SetText("Request sent") end
    end)
    local detail=CreateFrame("Frame",nil,profile); detail:SetPoint("TOPLEFT",14,-154); detail:SetSize(452,224)
    detail:SetFrameLevel(profile:GetFrameLevel()+4); fill(detail,.027,.04,.055,1); profile.detail=detail; detail.rows={}
    detail.count=label(detail,8,-5,300,12,gold)
    for i=1,9 do detail.rows[i]=label(detail,9,-27-(i-1)*18,432,12,textColor) end
    detail.prev=button(detail,"<",36,23,8,-197,function() detail.page=detail.page-1; renderProfileDetails() end)
    detail.next=button(detail,">",36,23,50,-197,function() detail.page=detail.page+1; renderProfileDetails() end)
    button(detail,"Back to profile",122,23,322,-197,function() detail:Hide() end)
    detail:Hide()
    profile:Hide(); table.insert(UISpecialFrames,"SimpleAchievementsProfile")
end

function ns.OnProfileDetails(data)
    if profile and profile:IsShown() and profile.data and profile.data.id==data.id then
        profile.data=data; profile.request:SetText("View achievements"); renderProfileDetails()
    end
end

local function buildToast()
    toast=CreateFrame("Frame","SimpleAchievementsToast",UIParent,"BackdropTemplate"); styled(toast,{.96,.70,.24,1})
    toast:SetSize(425,106); place(toast,"toastPosition",0,235); toast:SetFrameStrata("HIGH")
    toast:SetClampedToScreen(true)
    local accent=toast:CreateTexture(nil,"ARTWORK"); accent:SetColorTexture(1,.75,.23,1); accent:SetSize(3,84); accent:SetPoint("LEFT",8,0)
    toast.icon=icon(toast,"INV_Misc_Book_09",66,17,-20)
    toast.kicker=label(toast,94,-11,311,12,gold,"ACHIEVEMENT EARNED")
    toast.name=label(toast,94,-32,311,22,textColor)
    toast.description=label(toast,94,-60,311,11,muted)
    toast.points=label(toast,94,-81,311,13,gold)
    toast:SetScript("OnUpdate",function(self,delta)
        self.elapsed=self.elapsed+delta
        local duration=ns.db.settings.duration or 4
        if ns.db.settings.animations then
            if self.elapsed<.22 then self:SetAlpha(self.elapsed/.22)
            elseif self.elapsed>duration-.55 then self:SetAlpha(math.max(0,(duration-self.elapsed)/.55))
            else self:SetAlpha(1) end
        end
        if self.elapsed>=duration then self:Hide(); ns.NextToast() end
    end)
    toast:Hide()
    toast.anchor=CreateFrame("Frame",nil,UIParent,"BackdropTemplate"); styled(toast.anchor,{.96,.70,.24,1})
    toast.anchor:SetSize(425,106); place(toast.anchor,"toastPosition",0,235); toast.anchor:SetFrameStrata("FULLSCREEN_DIALOG")
    move(toast.anchor,"toastPosition")
    icon(toast.anchor,"INV_Misc_Book_09",54,17,-23)
    label(toast.anchor,84,-20,320,16,gold,"Drag to position achievement popups")
    label(toast.anchor,84,-46,320,12,muted,"This outline marks the notification area.")
    button(toast.anchor,"Lock position",125,24,280,-74,function() toast.anchor:Hide(); place(toast,"toastPosition",0,235) end)
    toast.anchor:Hide()
end
function ns.NextToast()
    if not toast or toast:IsShown() or #toastQueue==0 then return end
    if InCombatLockdown and InCombatLockdown() and not ns.db.settings.combatToast then return end
    local def=table.remove(toastQueue,1); local tier=ns.tiers[def.points] or ns.tiers[5]
    setIcon(toast.icon,def.icon); toast.name:SetText(def.name); toast.description:SetText(def.description)
    if def.prestige then
        toast.kicker:SetText("PRESTIGE PROMOTION")
        toast.points:SetText(def.prestige.points.." lifetime points reached"); toast.points:SetTextColor(unpack(def.prestige.color))
    else
        toast.kicker:SetText(tier[1]:upper().." ACHIEVEMENT EARNED")
        toast.points:SetText("+"..def.points.." Achievement Points"); toast.points:SetTextColor(tier[2],tier[3],tier[4])
    end
    toast.elapsed=0; toast:SetAlpha(ns.db.settings.animations and 0 or 1); toast:Show()
    if ns.db.settings.sound and PlaySound then
        local choice=popupSounds[ns.db.settings.soundChoice or 1] or popupSounds[1]
        local sound=choice==popupSounds[1] and SOUNDKIT and SOUNDKIT.UI_ACHIEVEMENT_EARNED or choice[2]
        pcall(PlaySound,sound or choice[2],"Master")
    end
end
function ns.Notify(def)
    if not ns.db.settings.notifications or def.points<(ns.db.settings.minPoints or 5) then return end
    if #toastQueue>=30 then table.remove(toastQueue,1) end
    toastQueue[#toastQueue+1]=def; ns.NextToast()
end
function ns.NotifyPrestige(rank)
    if not ns.db.settings.notifications then return end
    if #toastQueue>=30 then table.remove(toastQueue,1) end
    toastQueue[#toastQueue+1]={name=rank.name,description="A new lifetime prestige rank!",icon=rank.icon,prestige=rank}
    ns.NextToast()
end

local function buildTracker()
    tracker=CreateFrame("Frame","SimpleAchievementsTracker",UIParent,"BackdropTemplate"); styled(tracker)
    tracker:SetSize(320,38); place(tracker,"trackerPosition",-420,240); tracker:SetFrameStrata("MEDIUM"); move(tracker,"trackerPosition")
    tracker:SetScript("OnDragStart",function(self) if not ns.db.settings.trackerLocked then self:StartMoving() end end)
    tracker.heading=font(tracker,16,gold)
    tracker.heading:SetPoint("LEFT",tracker,"TOPLEFT",12,-19.5)
    tracker.heading:SetText("SimpleAchievements")
    local close=closeButton(tracker,function() ns.db.settings.tracker=false; tracker:Hide() end)
    tracker.collapse=headerButton(tracker,function() ns.db.settings.trackerCollapsed=not ns.db.settings.trackerCollapsed; ns.Refresh() end)
    tracker.collapse:SetPoint("RIGHT",close,"LEFT",-4,0)
    local horizontal=tracker.collapse:CreateTexture(nil,"OVERLAY")
    horizontal:SetColorTexture(gold[1],gold[2],gold[3],1); horizontal:SetSize(11,2); horizontal:SetPoint("CENTER")
    tracker.collapse.vertical=tracker.collapse:CreateTexture(nil,"OVERLAY")
    tracker.collapse.vertical:SetColorTexture(gold[1],gold[2],gold[3],1)
    tracker.collapse.vertical:SetSize(2,11); tracker.collapse.vertical:SetPoint("CENTER")
    tracker.open=button(tracker,"Journal",64,23,0,0,function() panel:Show(); selectTab("Achievements") end)
    tracker.open:ClearAllPoints(); tracker.open:SetPoint("LEFT",tracker.heading,"RIGHT",7,0)
    tracker.rows={}
    for i=1,5 do
        local row=CreateFrame("Frame",nil,tracker); row:SetSize(296,39); row:SetPoint("TOPLEFT",12,-40-(i-1)*40)
        fill(row,.071,.095,.13,.87)
        row.name=label(row,7,-4,279,12,textColor); row.progress=label(row,7,-20,279,11,muted)
        row.bar=bar(row,7,-31,281,4); tracker.rows[i]=row
    end
end
local function updateTracker()
    if not tracker then return end
    local visible=ns.db.settings.tracker and (ns.db.settings.trackerCombat or not InCombatLockdown or not InCombatLockdown())
    local selected={}; for id in pairs(ns.db.tracked) do if ns.byID[id] and not ns.db.earned[id] then selected[#selected+1]=ns.byID[id] end end
    table.sort(selected,function(a,b) return a.id<b.id end)
    local collapsed=ns.db.settings.trackerCollapsed
    tracker.collapse.vertical:SetShown(collapsed==true)
    tracker:SetSize(320,(collapsed or #selected==0) and 38 or 45+math.min(5,#selected)*40)
    tracker:SetScale(ns.db.settings.trackerScale or 1); tracker:SetAlpha(ns.db.settings.trackerOpacity or .95)
    for i,row in ipairs(tracker.rows) do
        local def=selected[i]; row:SetShown(not collapsed and def~=nil)
        if def then
            row.name:SetText(def.name); row.progress:SetText(ns.Format(def.stat,ns.Value(def)).." / "..ns.Format(def.stat,ns.RawTarget(def)))
            row.bar:SetValue(math.min(1,ns.Value(def)/ns.RawTarget(def)))
        end
    end
    tracker:SetShown(visible==true and (#selected>0 or not ns.db.settings.hideEmptyTracker))
end

local function buildMini()
    if not Minimap then return end
    mini=CreateFrame("Button",nil,Minimap); mini:SetSize(30,30)
    local angle=ns.db.settings.minimapAngle or math.rad(225)
    local function position()
        local xRadius=(Minimap:GetWidth() or 140)/2+3
        local yRadius=(Minimap:GetHeight() or 140)/2+3
        mini:ClearAllPoints()
        mini:SetPoint("CENTER",Minimap,"CENTER",math.cos(angle)*xRadius,math.sin(angle)*yRadius)
    end
    local function followCursor()
        local x,y=Minimap:GetCenter()
        local scale=Minimap:GetEffectiveScale()
        if not x or not y or not scale or scale<=0 then return end
        local cursorX,cursorY=GetCursorPosition()
        angle=math.atan2(cursorY/scale-y,cursorX/scale-x)
        position()
    end
    local function stopDrag(self)
        if not self.dragging then return end
        self.dragging=false; self.lastDragStop=GetTime()
        self:SetScript("OnUpdate",nil)
        ns.db.settings.minimapAngle=angle
    end
    position()
    local picture=icon(mini,"INV_Misc_Book_09",21,5,-4)
    local ring=mini:CreateTexture(nil,"OVERLAY"); ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); ring:SetAllPoints()
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnDragStart",function(self)
        self.dragging=true; GameTooltip:Hide()
        followCursor(); self:SetScript("OnUpdate",followCursor)
    end)
    mini:SetScript("OnDragStop",stopDrag)
    mini:SetScript("OnHide",stopDrag)
    mini:SetScript("OnClick",function(self)
        if self.dragging or (self.lastDragStop and GetTime()-self.lastDragStop<.15) then return end
        if panel:IsShown() then panel:Hide() else panel:Show() end
    end)
    mini:SetScript("OnEnter",function(self) GameTooltip:SetOwner(self,"ANCHOR_LEFT"); GameTooltip:SetText("SimpleAchievements"); GameTooltip:AddLine("Click to open the journal",1,1,1); GameTooltip:AddLine("Drag to move around the minimap",1,1,1); GameTooltip:Show() end)
    mini:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

local function buildJournal()
    panel=CreateFrame("Frame","SimpleAchievementsPanel",UIParent,"BackdropTemplate"); styled(panel)
    panel:SetSize(870,596); panel:SetScale(ns.db.settings.scale or 1); place(panel,"journalPosition",0,0); move(panel,"journalPosition")
    panel:SetFrameStrata("DIALOG"); closeButton(panel,function() panel:Hide() end)
    icon(panel,"INV_Misc_Book_09",34,18,-12)
    label(panel,61,-11,420,23,gold,"SimpleAchievements")
    panel.subtitle=label(panel,63,-38,470,12,muted,"Your Azeroth journey")
    panel.headerPoints=label(panel,505,-12,322,19,gold,nil,"CENTER")
    panel.prestigeBar=bar(panel,505,-38,322,16)
    panel.prestigeProgress=font(panel.prestigeBar,10,textColor,"CENTER"); panel.prestigeProgress:SetPoint("CENTER")
    panel.prestigeBar:EnableMouse(true)
    panel.prestigeBar:SetScript("OnEnter",function(self)
        local points=ns.LifetimePoints(); local rank,nextRank=ns.Prestige(points)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText(rank.name.." Prestige",unpack(rank.color))
        GameTooltip:AddLine(nextRank and ((nextRank.points-points).." points to "..nextRank.name) or "Maximum prestige reached",1,1,1)
        GameTooltip:Show()
    end)
    panel.prestigeBar:SetScript("OnLeave",function() GameTooltip:Hide() end)
    panel.tabs={}
    local tabs={"Overview","Achievements","Statistics","Leaderboards","Champions","Seasons","Activity","Settings"}
    for i,name in ipairs(tabs) do panel.tabs[name]=button(panel,name,103,27,16+(i-1)*105,-61,function() selectTab(name) end) end
    line(panel,16,-95,838)

    local sidebar=CreateFrame("Frame",nil,panel); sidebar:SetSize(188,477); sidebar:SetPoint("TOPLEFT",16,-105); fill(sidebar,.052,.072,.095,.92)
    panel.sidebar=sidebar; sidebar.title=label(sidebar,10,-9,168,12,gold,"Categories")
    sidebar.rows={}
    for i=1,15 do
        local row=button(sidebar,"",174,25,7,-31-(i-1)*27,function(self)
            if not self.value then return end
            if tab=="Leaderboards" then boardKind=self.value else category=self.value end
            page=1; ns.Refresh()
        end)
        sidebar.rows[i]=row
    end
    sidebar.group=button(sidebar,"Points",83,25,7,-440,function() boardGroup=cycle({"Points","Statistics"},boardGroup); boardPage=1; boardKind=boardGroup=="Points" and "overall" or ns.rankedStats[1]; page=1; ns.Refresh() end)
    sidebar.more=button(sidebar,"More >",83,25,98,-440,function() boardPage=boardPage==1 and 2 or 1; ns.Refresh() end)

    local body=CreateFrame("Frame",nil,panel); body:SetSize(638,477); body:SetPoint("TOPLEFT",216,-105)
    panel.body=body; body.heading=label(body,4,-5,630,19,gold); body.sub=label(body,5,-30,625,11,muted)
    panel.search=input(body,220,5,-51,"Search…",function(value) query=value; page=1; ns.Refresh() end)
    panel.option=button(body,"All",108,25,234,-51,function()
        if tab=="Achievements" then filter=cycle({"All","Incomplete","Completed","Nearly done"},filter)
        elseif tab=="Leaderboards" then boardFilter=cycle({"Realm","Faction","Guild","Class","Friends"},boardFilter)
        elseif tab=="Statistics" then statsSeason=not statsSeason
        elseif tab=="Champions" then championHistory=not championHistory
        elseif tab=="Activity" then activityFirst=not activityFirst end
        page=1; ns.Refresh()
    end)
    panel.sort=button(body,"Catalog",105,25,350,-51,function()
        if tab=="Achievements" then sort=cycle({"Catalog","Progress","Points"},sort)
        elseif tab=="Leaderboards" then
            if boardKind=="completion" then boardSeason=nil
            elseif not boardSeason then boardSeason=ns.SeasonID() elseif boardSeason>1 then boardSeason=boardSeason-1 else boardSeason=nil end
        end
        page=1; ns.Refresh()
    end)
    panel.sync=button(body,"Sync",73,25,560,-51,function() ns.Sync(panel.peer:GetText()); ns.Refresh() end)
    panel.peer=input(body,96,458,-51,"Peer (optional)")
    panel.rows={}
    for i=1,ROWS do
        local row=CreateFrame("Button",nil,body,"BackdropTemplate")
        row:SetSize(632,50); row:SetPoint("TOPLEFT",3,-83-(i-1)*52)
        row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
        row:SetBackdropColor(.065,.085,.115,.94); row:SetBackdropBorderColor(.11,.16,.21,1)
        row.icon=icon(row,"INV_Misc_Book_09",40,5,-5)
        row.name=label(row,54,-5,405,15,textColor); row.description=label(row,54,-23,390,11,muted)
        row.progress=bar(row,54,-40,385,5); row.right=label(row,461,-5,163,14,gold,nil,"RIGHT")
        row.bottom=label(row,448,-26,177,10,muted,nil,"RIGHT")
        row.action=button(row,"Track",72,23,550,-25,function(self)
            if row.def then ns.Track(row.def.id) end
        end)
        row:SetScript("OnClick",function(self) if self.data then showProfile(self.data) end end)
        row:SetScript("OnEnter",function(self) if self.data then self:SetBackdropBorderColor(.8,.65,.3,1) end end)
        row:SetScript("OnLeave",function(self) if self.data then self:SetBackdropBorderColor(.11,.16,.21,1) end end)
        panel.rows[i]=row
    end
    panel.prev=button(body,"<",40,24,5,-450,function() page=page-1; ns.Refresh() end)
    panel.next=button(body,">",40,24,116,-450,function() page=page+1; ns.Refresh() end)
    panel.page=label(body,51,-456,65,12,muted,nil,"CENTER")
    panel.footer=label(body,168,-456,460,11,muted,nil,"RIGHT")
    panel.empty=label(body,30,-243,576,14,muted,nil,"CENTER")

    local overview=CreateFrame("Frame",nil,panel); overview:SetPoint("TOPLEFT",16,-105); overview:SetSize(838,477); panel.overview=overview
    overview.hero=CreateFrame("Frame",nil,overview,"BackdropTemplate"); overview.hero:SetSize(838,105); overview.hero:SetPoint("TOPLEFT",0,0); styled(overview.hero,{.62,.48,.25,1})
    overview.heroIcon=icon(overview.hero,ns.prestigeRanks[1].icon,68,18,-18)
    overview.name=label(overview.hero,100,-15,435,22,gold)
    overview.details=label(overview.hero,100,-47,435,13,textColor)
    overview.goal=label(overview.hero,100,-70,435,11,muted)
    overview.points=label(overview.hero,550,-15,268,28,gold,nil,"RIGHT")
    overview.rank=label(overview.hero,550,-47,268,13,green,nil,"RIGHT")
    overview.season=label(overview.hero,550,-70,268,11,muted,nil,"RIGHT")
    label(overview,4,-120,395,16,gold,"Category progress")
    label(overview,535,-120,300,16,gold,"Recent achievements")
    overview.categories={}
    for i,cat in ipairs(ns.categories) do
        local row=CreateFrame("Button",nil,overview,"BackdropTemplate"); row:SetSize(253,42); row:SetPoint("TOPLEFT",((i-1)%2)*259,-145-math.floor((i-1)/2)*45)
        row:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1}); row:SetBackdropColor(.06,.082,.11,.95); row:SetBackdropBorderColor(.12,.16,.22,1)
        icon(row,cat[3],30,6,-6); row.name=label(row,44,-7,130,12,textColor,cat[2]); row.progress=bar(row,44,-28,201,5)
        row.count=label(row,175,-8,70,10,muted,nil,"RIGHT")
        row:SetScript("OnClick",function() category=cat[1]; selectTab("Achievements") end); overview.categories[i]=row
    end
    overview.recent={}
    for i=1,6 do
        local row=CreateFrame("Frame",nil,overview); row:SetSize(306,42); row:SetPoint("TOPLEFT",531,-145-(i-1)*45); fill(row,.06,.082,.11,.95)
        row.icon=icon(row,"INV_Misc_Book_09",30,6,-6); row.name=label(row,44,-7,257,13,gold); row.when=label(row,44,-25,257,10,muted); overview.recent[i]=row
    end
    overview.account=label(overview,535,-419,298,11,muted)
    overview.openTrack=button(overview,"Choose an achievement to track",306,23,531,-434,function() selectTab("Achievements") end)

    local settings=CreateFrame("Frame",nil,panel); settings:SetPoint("TOPLEFT",16,-105); settings:SetSize(838,477); panel.settings=settings
    label(settings,8,-5,400,19,gold,"Personal settings")
    label(settings,432,-5,400,19,gold,"Community & privacy")
    local options={
        {"notifications","Achievement notifications",1},{"sound","Achievement sound",1},{"animations","Animated popups",1},
        {"tracker","Show objective tracker",1},{"trackerCombat","Tracker during combat",1},{"combatToast","Popups during combat",1},
        {"hideEmptyTracker","Hide empty tracker",1},{"accountView","Show account progress",1},{"minimap","Minimap button",1},
        {"share","Participate in shared rankings",2},{"autoSync","Automatic hidden sync",2},{"shareGuild","Share guild name",2},
        {"shareDetails","Share statistics and recent achievements",2},{"channel","Join ranking channel",2},{"tooltips","Show known player tooltip info",2}}
    local counters={0,0}; settings.checks={}
    for _,option in ipairs(options) do
        local k,name,col=unpack(option); counters[col]=counters[col]+1
        local x=(col-1)*424+8; local y=-33-(counters[col]-1)*32
        local control=CreateFrame("CheckButton",nil,settings,"UICheckButtonTemplate"); control:SetSize(24,24); control:SetPoint("TOPLEFT",x,y)
        label(settings,x+31,y-5,380,12,textColor,name)
        control:SetScript("OnClick",function(self)
            local enabled=self:GetChecked()==true
            if k=="share" then ns.SetSharing(enabled)
            elseif k=="channel" then if enabled then ns.JoinRankChannel() else ns.LeaveRankChannel() end
            elseif k=="autoSync" and not ns.db.settings.share then ns.Print("Enable shared rankings first.")
            else ns.db.settings[k]=enabled; if k=="shareGuild" or k=="shareDetails" then ns.Changed() end end
            ns.Refresh()
        end)
        settings.checks[k]=control
    end
    settings.scale=button(settings,"UI Scale",181,29,8,-330,function()
        ns.db.settings.scale=cycle({.8,.9,1,1.1,1.2},ns.db.settings.scale); panel:SetScale(ns.db.settings.scale); ns.Refresh()
    end)
    settings.tier=button(settings,"Minimum tier",181,29,198,-330,function() ns.db.settings.minPoints=cycle({5,10,25,50,100},ns.db.settings.minPoints); ns.Refresh() end)
    settings.duration=button(settings,"Popup duration",181,29,8,-366,function() ns.db.settings.duration=cycle({3,4,5,7},ns.db.settings.duration); ns.Refresh() end)
    settings.preview=button(settings,"Preview unlock",181,29,198,-366,function()
        local def=ns.definitions[1]; toastQueue[#toastQueue+1]=def; ns.NextToast()
    end)
    settings.position=button(settings,"Move popup",181,27,8,-403,function() place(toast.anchor,"toastPosition",0,235); toast.anchor:Show(); panel:Hide() end)
    settings.lock=button(settings,"Lock tracker",181,27,198,-403,function() ns.db.settings.trackerLocked=not ns.db.settings.trackerLocked; ns.Refresh() end)
    settings.trackScale=button(settings,"Tracker scale",181,27,8,-435,function() ns.db.settings.trackerScale=cycle({.8,.9,1,1.1,1.2},ns.db.settings.trackerScale); ns.Refresh() end)
    settings.trackOpacity=button(settings,"Tracker opacity",181,27,198,-435,function() ns.db.settings.trackerOpacity=cycle({.65,.8,.95,1},ns.db.settings.trackerOpacity); ns.Refresh() end)
    settings.sync=button(settings,"Sync now",181,29,432,-253,function() ns.Sync(); ns.Refresh() end)
    settings.interval=button(settings,"Interval",181,29,622,-253,function() ns.db.settings.syncMinutes=cycle({3,5,10,15},ns.db.settings.syncMinutes); ns.Refresh() end)
    settings.chooseSound=button(settings,"Sound",181,27,432,-286,function() ns.db.settings.soundChoice=cycle({1,2,3},ns.db.settings.soundChoice); ns.Refresh() end)
    settings.unignore=button(settings,"Clear ignored players",181,27,622,-286,function() ns.db.ignored={}; ns.Refresh() end)
    settings.info=font(settings,11,muted); settings.info:SetPoint("TOPLEFT",432,-322); settings.info:SetSize(390,72); settings.info:SetWordWrap(true); settings.info:SetJustifyV("TOP")
    local privacy=font(settings,11,muted); privacy:SetPoint("TOPLEFT",432,-395); privacy:SetSize(390,80); privacy:SetWordWrap(true); privacy:SetJustifyV("TOP")
    privacy:SetText("Rankings are based on records from known participating players. Shared data is client-reported. Disabling participation stops outgoing synchronization; other players may retain previously shared records until they expire.")
    panel:Hide(); panel:SetScript("OnShow",ns.Refresh); table.insert(UISpecialFrames,"SimpleAchievementsPanel")
end

local function renderRow(row,record)
    row:SetShown(record~=nil); row.def=nil; row.data=nil
    if not record then return end
    row.name:SetText(record.name); row.description:SetText(record.description or ""); row.right:SetText(record.right or ""); row.bottom:SetText(record.bottom or "")
    row.name:SetTextColor(unpack(record.color or textColor)); setIcon(row.icon,record.icon)
    row.progress:SetShown(record.progress~=nil)
    if record.progress then
        if record.completed then
            row.progress:SetStatusBarColor(.28,.78,.42,1)
            row.progress:SetValue(1)
        else
            row.progress:SetStatusBarColor(.73,.51,.18,1)
            row.progress:SetValue(math.max(0,math.min(1,record.progress)))
        end
    end
    row.action:SetShown(record.def~=nil and not ns.db.earned[record.def.id]); row.def=record.def; row.data=record.data
    row.bottom:ClearAllPoints(); row.bottom:SetPoint("TOPLEFT",448,-26)
    row.bottom:SetWidth(record.def and not ns.db.earned[record.def.id] and 98 or 177)
    if row.def then buttonText(row.action,ns.db.tracked[row.def.id] and "Untrack" or "Track") end
    row:SetBackdropColor(record.localRow and .12 or .065,record.localRow and .16 or .085,record.localRow and .20 or .115,.94)
    row:SetBackdropBorderColor(.11,.16,.21,1)
end

local function updateSidebar()
    local s=panel.sidebar; local entries={}
    if tab=="Leaderboards" then
        s.title:SetText("Rankings")
        if boardGroup=="Points" then
            entries={{"overall","Overall points"},{"completion","Completionist"},{"guilds","Guild average"}}
            for _,cat in ipairs(ns.categories) do entries[#entries+1]={cat[1],cat[2]} end
        else for _,stat in ipairs(ns.rankedStats) do entries[#entries+1]={stat,ns.stats[stat].label} end end
        s.group:Show(); s.group:SetText(boardGroup); s.more:Show(); s.more:SetText(boardPage==1 and "More >" or "< Back")
    else
        s.title:SetText("Categories"); s.group:Hide(); s.more:Hide()
        entries={{"all","All categories"}}; for _,cat in ipairs(ns.categories) do entries[#entries+1]={cat[1],cat[2]} end
    end
    local shift=tab=="Leaderboards" and (boardPage-1)*15 or 0
    for i,row in ipairs(s.rows) do
        local entry=entries[i+shift]; row:SetShown(entry~=nil); row.value=entry and entry[1]
        if entry then
            row:SetText(entry[2]); row:SetEnabled(entry[1]~=(tab=="Leaderboards" and boardKind or category))
        end
    end
end
local function updateOverview(summary)
    local o=panel.overview
    local progress=ns.standardCount>0 and summary.standard/ns.standardCount or 0
    local prestige=ns.Prestige(summary.points)
    setIcon(o.heroIcon,prestige.icon)
    o.name:SetText(summary.name); o.name:SetTextColor(classColor(summary))
    o.details:SetText("Level "..summary.level.."  •  "..className(summary.class).."  •  "..summary.faction)
    o.goal:SetText(string.format("%d / %d standard achievements  ·  %.1f%% complete",summary.standard,ns.standardCount,progress*100))
    o.points:SetText(ns.Short(summary.points).." pts")
    local ranks=ns.Rank(nil,"overall","Realm"); local pos="—"
    for _,r in ipairs(ranks) do if r.profile.id==summary.id then pos="#"..r.rank break end end
    o.rank:SetText(#ranks>1 and ("Known rank "..pos.." of "..#ranks) or "Your personal progression")
    local season=ns.CurrentSeason(); o.season:SetText("Season "..ns.SeasonID().."  •  "..season.points.." pts")
    local counts={}; for id in pairs(ns.db.earned) do local def=ns.byID[id]; if def then counts[def.category]=(counts[def.category] or 0)+1 end end
    for i,cat in ipairs(ns.categories) do
        local count=counts[cat[1]] or 0; local total=cat.total
        if total==0 then for _,def in ipairs(ns.definitions) do if def.category==cat[1] then total=total+1 end end end
        o.categories[i].count:SetText(count.."/"..total); o.categories[i].progress:SetValue(total>0 and count/total or 0)
    end
    local records={}; for id,record in pairs(ns.db.earned) do if ns.byID[id] then records[#records+1]={id=id,record=record} end end
    table.sort(records,function(a,b) if a.record.at==b.record.at then return a.id<b.id end return a.record.at>b.record.at end)
    for i,row in ipairs(o.recent) do
        local entry=records[i]; row:SetShown(entry~=nil)
        if entry then local def=ns.byID[entry.id]; setIcon(row.icon,def.icon); row.name:SetText(def.name); row.when:SetText(dateText(entry.record.at).."  •  +"..def.points.." pts") end
    end
    if ns.db.settings.accountView then local points,count,chars=ns.AccountSummary(); o.account:SetText("Account  "..points.." pts  •  "..count.." unique  •  "..chars..(chars==1 and " character" or " characters"))
    else o.account:SetText(#records==0 and "Your first achievement awaits." or "Keep progressing to unlock your next milestone.") end
end

local function achievements(records)
    local selected={}
    for _,def in ipairs(ns.definitions) do
        local earned=ns.db.earned[def.id]; local progress=earned and 1 or math.min(1,ns.Value(def)/ns.RawTarget(def))
        if (category=="all" or category==def.category) and (not def.hidden or earned)
            and (query=="" or (def.name.." "..def.description):lower():find(query:lower(),1,true))
            and (filter=="All" or (filter=="Completed" and earned) or (filter=="Incomplete" and not earned) or (filter=="Nearly done" and not earned and progress>=.7)) then
            selected[#selected+1]={def=def,progress=progress,earned=earned}
        end
    end
    if sort~="Catalog" then table.sort(selected,function(a,b)
        local av,bv=sort=="Points" and a.def.points or a.progress,sort=="Points" and b.def.points or b.progress
        if av==bv then return a.def.id<b.def.id end return av>bv
    end) end
    for _,entry in ipairs(selected) do
        local def,earned=entry.def,entry.earned; local tier=ns.tiers[def.points] or ns.tiers[5]
        records[#records+1]={def=def,name=(earned and completedIcon or "")..def.name,description=def.description,icon=def.icon,
            right="+"..def.points.."  "..tier[1],bottom=earned and dateText(earned.at) or ns.Format(def.stat,ns.Value(def)).." / "..ns.Format(def.stat,ns.RawTarget(def)),
            progress=entry.progress,completed=earned~=nil,color=earned and green or textColor}
    end
end
local function statistics(records)
    local source=statsSeason and ns.CurrentSeason().stats or ns.db.stats
    for _,stat in ipairs(ns.statOrder) do
        local revealed=not stat.hidden
        if not revealed then
            for _,def in ipairs(ns.byStat[stat.id] or {}) do
                if ns.db.earned[def.id] then revealed=true; break end
            end
        end
        if revealed and (category=="all" or category==stat.category) and (query=="" or stat.label:lower():find(query:lower(),1,true)) then
            records[#records+1]={name=stat.label,description=stat.retro and "Character milestone" or "Personal progress",right=ns.Format(stat.id,source[stat.id] or 0),icon=ns.categoryByID[stat.category][3]}
        end
    end
end
local function leaderboards(records)
    if boardKind=="completion" then boardSeason=nil end
    local rows=ns.Rank(boardSeason,boardKind,boardFilter,query); local me=ns.Identity() or {}; local rank
    local all=ns.Rank(boardSeason,boardKind,boardFilter)
    for _,entry in ipairs(all) do if entry.profile.id==me.id then rank=entry.rank break end end
    for _,entry in ipairs(rows) do
        local p=entry.profile; local r,g,b=classColor(p); if p.id==me.id then rank=entry.rank end
        local score=boardKind=="completion" and string.format("%.1f%%",100*entry.value/ns.standardCount)
            or boardKind=="guilds" and string.format("%.1f avg",entry.value) or ns.Format(boardKind,entry.value)
        local description=boardKind=="guilds" and (entry.members.." participants  •  "..entry.total.." total points")
            or ("Level "..(p.level or "?").."  •  "..(p.faction or "")..(p.guild and p.guild~="" and "  •  "..p.guild or ""))
        local movement=entry.movement and entry.movement~=0 and (entry.movement>0 and "  |cff79e6a1+"..entry.movement.."|r" or "  |cffff7566-"..math.abs(entry.movement).."|r") or ""
        local prestige=boardKind~="guilds" and profilePrestige(p)
        records[#records+1]={name="#"..entry.rank.."  "..p.name..movement,description=(prestige and prestigeText(prestige).."  •  " or "")..description,right=score,bottom=boardKind=="guilds" and "Average points" or dateText(p.at),
            icon="INV_Misc_Trophy_01",color={r,g,b},data=boardKind~="guilds" and p or nil,localRow=p.id==me.id}
    end
    return #all..(#all==1 and " known entry" or " known entries")..(rank and "  •  Your rank #"..rank or "")
end

function ns.Refresh()
    if not panel or not ns.db then return end
    updateTracker(); if mini then mini:SetShown(ns.db.settings.minimap~=false) end
    ns.NextToast()
    if not panel:IsShown() then return end
    local summary=ns.Summary(); if not summary then return end
    local rank,nextRank,progress=ns.Prestige(summary.points)
    panel.headerPoints:SetText(prestigeText(rank).."  •  "..ns.Short(summary.points).." pts")
    panel.prestigeBar:SetValue(progress)
    panel.prestigeProgress:SetText(nextRank and (summary.points.." / "..nextRank.points.."  •  "..nextRank.name) or "Maximum prestige reached")
    panel.subtitle:SetText("Season "..ns.SeasonID().."  •  "..summary.standard.." / "..ns.standardCount.." achievements completed")
    for name,buttonControl in pairs(panel.tabs) do buttonControl:SetEnabled(name~=tab) end
    local overview,settings=tab=="Overview",tab=="Settings"
    panel.overview:SetShown(overview); panel.settings:SetShown(settings); panel.body:SetShown(not overview and not settings)
    local withSidebar=tab=="Achievements" or tab=="Statistics" or tab=="Leaderboards"
    panel.sidebar:SetShown(withSidebar)
    panel.body:ClearAllPoints(); panel.body:SetPoint("TOPLEFT",withSidebar and 216 or 116,-105)
    if overview then ns.RefreshAccount(); updateOverview(summary); return end
    if settings then
        for key,check in pairs(panel.settings.checks) do check:SetChecked(ns.db.settings[key]~=false and ns.db.settings[key]~=nil) end
        panel.settings.checks.minimap:SetChecked(ns.db.settings.minimap~=false)
        panel.settings.scale:SetText("UI scale: "..math.floor(ns.db.settings.scale*100).."%")
        panel.settings.tier:SetText("Minimum: "..ns.tiers[ns.db.settings.minPoints][1])
        panel.settings.duration:SetText("Popup: "..ns.db.settings.duration.."s")
        panel.settings.interval:SetText("Sync: "..ns.db.settings.syncMinutes.." min")
        panel.settings.lock:SetText(ns.db.settings.trackerLocked and "Unlock tracker" or "Lock tracker")
        panel.settings.trackScale:SetText("Tracker scale: "..math.floor(ns.db.settings.trackerScale*100).."%")
        panel.settings.trackOpacity:SetText("Opacity: "..math.floor(ns.db.settings.trackerOpacity*100).."%")
        panel.settings.chooseSound:SetText("Sound: "..popupSounds[ns.db.settings.soundChoice][1])
        panel.settings.info:SetText("Network: "..ns.network.status.."\nSent "..ns.network.sent.."  •  Received "..ns.network.received.."  •  Rejected "..ns.network.rejected.."\nLast receipt: "..(ns.network.last>0 and dateText(ns.network.last) or "Never").."\nCatalog v"..ns.catalogVersion.." · database v"..ns.db.schema.." · "..#ns.definitions.." achievements")
        return
    end
    panel.body.heading:SetText(tab=="Achievements" and (category=="all" and "All achievements" or ns.categoryByID[category][2]) or tab)
    panel.body.sub:SetText(""); panel.footer:SetText("")
    panel.search:SetShown(tab=="Achievements" or tab=="Statistics" or tab=="Leaderboards")
    panel.option:SetShown(tab~="Seasons"); panel.sort:SetShown(tab=="Achievements" or tab=="Leaderboards"); panel.peer:SetShown(tab=="Leaderboards"); panel.sync:SetShown(tab=="Leaderboards")
    -- Seasons has no search/filter bar, so its list starts directly below the subtitle.
    local rowStart=tab=="Seasons" and -51 or -83
    if panel.rowStart~=rowStart then
        for i,row in ipairs(panel.rows) do
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",panel.body,"TOPLEFT",3,rowStart-(i-1)*52)
        end
        panel.rowStart=rowStart
    end
    updateSidebar()
    local records={}
    if tab=="Achievements" then
        panel.option:SetText(filter); panel.sort:SetText(sort); panel.body.sub:SetText("Earn permanent points. Track up to five objectives."); achievements(records)
    elseif tab=="Statistics" then
        panel.option:SetText(statsSeason and "This season" or "Lifetime"); panel.body.sub:SetText("Progress recorded independently by SimpleAchievements."); statistics(records)
    elseif tab=="Leaderboards" then
        panel.option:SetText(boardFilter); panel.sort:SetText(boardSeason and "Season "..boardSeason or "Lifetime")
        local title=ns.categoryByID[boardKind] and ns.categoryByID[boardKind][2] or ns.stats[boardKind] and ns.stats[boardKind].label or boardKind=="completion" and "Completionist" or boardKind=="guilds" and "Guild average points" or "Overall points"
        panel.body.heading:SetText(title); panel.body.sub:SetText("Known participating characters only. Click a player to inspect their record.")
        panel.footer:SetText(leaderboards(records).."  •  "..ns.network.status)
    elseif tab=="Champions" then
        panel.option:SetText(championHistory and "History" or "Current"); panel.body.sub:SetText("Addon-exclusive titles require at least two known participants.")
        local champs=championHistory and ns.db.championHistory or ns.Champions()
        for _,champ in ipairs(champs) do records[#records+1]={name=champ.title,description=champ.name,right=ns.Short(champ.value).." pts",bottom=champ.untilAt and dateText(champ.untilAt) or dateText(champ.since),icon="INV_Crown_01"} end
    elseif tab=="Seasons" then
        panel.body.sub:SetText("Fixed 90-day seasons. Repeatable seasonal goals award seasonal points.")
        local current,id=ns.CurrentSeason(); local start,finish=ns.SeasonDates(id)
        records[#records+1]={name="Season "..id.."  •  Active",description=dateText(start).." – "..dateText(finish),right=current.points.." pts",bottom=current.completed.." earned",icon="INV_Crown_01"}
        for _,goal in ipairs(ns.seasonGoals) do
            local value=current.stats[goal.stat] or 0
            local completed=current.goals[goal.id]~=nil
            records[#records+1]={name=(completed and completedIcon or "")..goal.name,description=ns.stats[goal.stat].label.." this season",right="+"..goal.points.." pts",bottom=ns.Format(goal.stat,value).." / "..ns.Format(goal.stat,goal.target),progress=value/goal.target,completed=completed,color=completed and green or textColor,icon=ns.categoryByID[goal.category][3]}
        end
        for _,key in ipairs({"kills","hk","fish","herbs","mining","skinning","quests","dungeonboss","questgold"}) do records[#records+1]={name=ns.stats[key].label,description="Current season",right=ns.Format(key,current.stats[key] or 0),icon=ns.categoryByID[ns.stats[key].category][3]} end
        local prior={}; for number,season in pairs(ns.db.seasons) do if number~=id then prior[#prior+1]=number end end; table.sort(prior,function(a,b) return a>b end)
        for _,number in ipairs(prior) do local season=ns.db.seasons[number]; records[#records+1]={name="Season "..number.."  •  Archived",description=season.badge or (season.knownWinner and "Known leader: "..season.knownWinner or "Your archived progression"),right=(season.points or 0).." pts",icon="INV_Misc_Book_09"} end
    elseif tab=="Activity" then
        panel.option:SetText(activityFirst and "First recorded" or "Recent"); panel.body.sub:SetText("Known activity from this character and shared summaries.")
        local recent={}; if activityFirst then
            for id,entry in pairs(ns.db.firstRecords) do if ns.byID[id] then recent[#recent+1]={id=id,name=entry.name,at=entry.at} end end
        else
            for _,entry in ipairs(ns.db.activity) do recent[#recent+1]={id=entry.id,name=summary.name,at=entry.at} end
            for _,p in pairs(ns.db.peers) do if not p.season and ns.byID[p.latest] and p.latestAt then recent[#recent+1]={id=p.latest,name=p.name,at=p.latestAt} end end
        end
        table.sort(recent,function(a,b) return a.at>b.at end)
        for _,entry in ipairs(recent) do local def=ns.byID[entry.id]; if def then records[#records+1]={name=def.name,description=entry.name,right="+"..def.points.." pts",bottom=dateText(entry.at),icon=def.icon} end end
    end
    local pages=math.max(1,math.ceil(#records/ROWS)); page=math.min(pages,math.max(1,page))
    panel.page:SetText(page.." / "..pages); panel.prev:SetEnabled(page>1); panel.next:SetEnabled(page<pages)
    panel.empty:SetShown(#records==0); panel.empty:SetText(tab=="Champions" and "Championships appear as participating players sync." or "No matching records yet.")
    for i,row in ipairs(panel.rows) do renderRow(row,records[(page-1)*ROWS+i]) end
end

function ns.InitUI()
    buildToast(); buildTracker(); buildProfile(); buildJournal(); buildMini(); ns.Refresh()
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(2,function() if tracker and ns.db then updateTracker(); ns.NextToast() end end) end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Unit,function(tooltip)
            if not ns.db.settings.tooltips or tooltip~=GameTooltip then return end
            local ok,_,unit=pcall(tooltip.GetUnit,tooltip)
            if not ok or not ns.Readable(unit) or type(unit)~="string" then return end
            local id=ns.Safe(UnitGUID,unit); if type(id)~="string" then return end
            local p=ns.db.peers[id..":0"]
            if p and not ns.db.ignored[id] then
                tooltip:AddLine("SimpleAchievements  "..p.points.." pts",1,.77,.32)
                for _,champion in pairs(ns.db.champions) do if champion.id==id then tooltip:AddLine(champion.title,1,.77,.32) end end
            end
        end)
    end
end

SLASH_SIMPLEACHIEVEMENTS1="/sa"
SLASH_SIMPLEACHIEVEMENTS2="/simpleachievements"
SlashCmdList.SIMPLEACHIEVEMENTS=function(message)
    if not panel then return end
    if message=="sync" then ns.Sync(); ns.Refresh()
    elseif message=="settings" then panel:Show(); selectTab("Settings")
    elseif panel:IsShown() then panel:Hide() else panel:Show() end
end
