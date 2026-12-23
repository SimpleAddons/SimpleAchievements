local _,ns=...
local panel,tracker,toast,profile,mini
local tab,category,filter,sort,query,page="Overview","all","All","Catalog","",1
local boardKind,boardFilter,boardSeason,boardGroup,boardPage="overall","Realm",nil,"Points",1
local statsSeason,championHistory,activityFirst=false,false,false
local ROWS,CARD_ROWS=7,6
local CARD_HEIGHT,CARD_STEP=56,61
local BODY_TOP=-128
local RANK_WIDTH=302
local paper="Interface\\AddOns\\SimpleAchievements\\Media\\Parchment"
local journalArt="Interface\\AddOns\\SimpleAchievements\\Media\\Journal"
local leatherButton="Interface\\AddOns\\SimpleAchievements\\Media\\LeatherButton"
local greenButton="Interface\\AddOns\\SimpleAchievements\\Media\\GreenButton"
local heroArt="Interface\\AddOns\\SimpleAchievements\\Media\\Hero"
local prestigeRail="Interface\\AddOns\\SimpleAchievements\\Media\\PrestigeRail"
local prestigeFill="Interface\\AddOns\\SimpleAchievements\\Media\\PrestigeFill"
local rankMask="Interface\\AddOns\\SimpleAchievements\\Media\\RankMask"
local scrollArt="Interface\\AddOns\\SimpleAchievements\\Media\\Scroll"
local toastArt="Interface\\AddOns\\SimpleAchievements\\Media\\ToastBanner"
local toastHalo="Interface\\AddOns\\SimpleAchievements\\Media\\ToastHalo"
local toastMask="Interface\\AddOns\\SimpleAchievements\\Media\\ToastMask"
local TOAST_WIDTH,TOAST_HEIGHT=630,210
local brass={.56,.34,.13}
local boldFace="Interface\\AddOns\\SimpleAchievements\\Media\\PT_Serif-Web-Bold.ttf"
local defaultFace=STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local locale=GetLocale and GetLocale() or "enUS"
if locale=="koKR" or locale=="zhCN" or locale=="zhTW" or locale=="jaJP" then boldFace=defaultFace end
local textColor={.035,.035,.035}
local cream={1,.94,.79}
local completedIcon="|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14:0:0|t "
local toastQueue={}
local popupSounds={ {"Achievement",12891},{"Level up",888},{"Bell",12867} }

local function font(parent,size,color,align)
    local text=parent:CreateFontString(nil,"OVERLAY")
    if text:SetFont(boldFace,size,"")==false then text:SetFont(defaultFace,size,"") end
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
    local texture=parent:CreateTexture(nil,"BACKGROUND"); texture:SetTexture(paper)
    texture:SetVertexColor(r,g,b,a); texture:SetAllPoints(); return texture
end
local function styled(frame,color)
    frame:SetBackdrop({bgFile=paper,edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10})
    local r,g,b,a=unpack(color or brass)
    frame:SetBackdropColor(1,1,1,1); frame:SetBackdropBorderColor(r,g,b,a or 1)
end
local function paperRow(frame)
    frame:SetBackdrop({bgFile=paper,edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    frame:SetBackdropColor(.94,.94,.92,1); frame:SetBackdropBorderColor(.66,.45,.22,1)
    local top=frame:CreateTexture(nil,"BORDER"); top:SetColorTexture(1,.94,.75,.68)
    top:SetPoint("TOPLEFT",2,-2); top:SetPoint("TOPRIGHT",-2,-2); top:SetHeight(1)
    local bottom=frame:CreateTexture(nil,"BORDER"); bottom:SetColorTexture(.31,.18,.065,.30)
    bottom:SetPoint("BOTTOMLEFT",2,2); bottom:SetPoint("BOTTOMRIGHT",-2,2); bottom:SetHeight(2)
    local left=frame:CreateTexture(nil,"BORDER"); left:SetColorTexture(1,.94,.75,.38)
    left:SetPoint("TOPLEFT",2,-2); left:SetPoint("BOTTOMLEFT",2,2); left:SetWidth(1)
    local right=frame:CreateTexture(nil,"BORDER"); right:SetColorTexture(.31,.18,.065,.26)
    right:SetPoint("TOPRIGHT",-2,-2); right:SetPoint("BOTTOMRIGHT",-2,2); right:SetWidth(1)
end
-- Preserve the crafted brass end caps at different button widths.
local function buttonSkin(frame,width,height)
    local cap=math.min(height*.32,width/2)
    local left=frame:CreateTexture(nil,"BACKGROUND")
    left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT"); left:SetWidth(cap); left:SetTexCoord(0,.045,0,1)
    local right=frame:CreateTexture(nil,"BACKGROUND")
    right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT"); right:SetWidth(cap); right:SetTexCoord(.955,1,0,1)
    local middle=frame:CreateTexture(nil,"BACKGROUND")
    middle:SetPoint("TOPLEFT",left,"TOPRIGHT"); middle:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT")
    middle:SetTexCoord(.045,.955,0,1)
    frame.skin={left,middle,right}
end
local function skinColor(frame,path,shade)
    if frame.skinPath~=path then
        for _,tex in ipairs(frame.skin) do tex:SetTexture(path) end
        frame.skinPath=path
    end
    for _,tex in ipairs(frame.skin) do tex:SetVertexColor(shade,shade,shade,1) end
end
local function paintButton(btn)
    local disabled=not btn.selected and btn:IsEnabled()==false
    local shade=btn.pressed and .70 or disabled and .62 or btn.hovered and 1 or .92
    skinColor(btn,btn.selected and greenButton or leatherButton,shade)
    btn.caption:SetTextColor(unpack(disabled and {.82,.70,.49} or cream))
end
local function button(parent,title,w,h,x,y,handler)
    local btn=CreateFrame("Button",nil,parent,"BackdropTemplate")
    btn:SetSize(w,h); btn:SetPoint("TOPLEFT",x,y)
    buttonSkin(btn,w,h)
    btn.caption=font(btn,12,cream,"CENTER"); btn.caption:SetPoint("CENTER")
    btn.caption:SetWidth(w-6); btn.caption:SetWordWrap(false); btn:SetFontString(btn.caption)
    btn:SetText(title); btn:SetScript("OnClick",handler)
    btn:SetScript("OnEnter",function(self) self.hovered=true; paintButton(self) end)
    btn:SetScript("OnLeave",function(self) self.hovered=false; self.pressed=false; paintButton(self) end)
    btn:SetScript("OnMouseDown",function(self) self.pressed=true; paintButton(self) end)
    btn:SetScript("OnMouseUp",function(self) self.pressed=false; paintButton(self) end)
    btn:SetScript("OnEnable",paintButton); btn:SetScript("OnDisable",paintButton)
    paintButton(btn)
    return btn
end
local function selectButton(btn,selected)
    btn.selected=selected; btn:SetEnabled(not selected); paintButton(btn)
end
local function buttonText(btn,text) btn:SetText(text) end
local function icon(parent,name,size,x,y)
    local texture=parent:CreateTexture(nil,"ARTWORK")
    texture:SetSize(size,size); texture:SetPoint("TOPLEFT",x,y)
    texture:SetTexture("Interface\\Icons\\"..(name or "INV_Misc_Book_09")); texture:SetTexCoord(.07,.93,.07,.93)
    return texture
end
local function setIcon(texture,name) texture:SetTexture("Interface\\Icons\\"..(name or "INV_Misc_Book_09")) end
local function roundedRankIcon(parent,name,size,x,y)
    local texture=icon(parent,name,size,x,y)
    local mask=parent.CreateMaskTexture and parent:CreateMaskTexture(nil,"ARTWORK")
    if mask then
        mask:SetTexture(rankMask,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(texture); texture:AddMaskTexture(mask)
    end
    return texture
end
local function gradient(texture,orientation,r,g,b,from,to)
    if CreateColor then
        texture:SetGradient(orientation,CreateColor(r,g,b,from),CreateColor(r,g,b,to))
    elseif texture.SetGradientAlpha then
        texture:SetGradientAlpha(orientation,r,g,b,from,r,g,b,to)
    end
end

-- Each achievement displays one clean piece of artwork and its rarity border.
local function buildCard(frame,width,height)
    local card={frame=frame,width=width,compact=height<100}
    card.picture=icon(frame,"INV_Misc_Book_09",height-14,7,-7)
    card.picture:SetDrawLayer("ARTWORK",2)
    card.edges={}
    local function edge(point,x,y,w,h,orientation,reverse)
        local tex=frame:CreateTexture(nil,"ARTWORK",nil,3)
        tex:SetColorTexture(1,1,1,1); tex:SetPoint(point,x,y); tex:SetSize(w,h)
        card.edges[#card.edges+1]={tex=tex,orientation=orientation,reverse=reverse}
    end
    local edgeSize=card.compact and 3 or 7
    edge("TOPLEFT",1,-1,width-2,edgeSize,"VERTICAL",false)
    edge("BOTTOMLEFT",1,1,width-2,edgeSize,"VERTICAL",true)
    edge("TOPLEFT",1,-1,edgeSize,height-2,"HORIZONTAL",true)
    edge("TOPRIGHT",-1,-1,edgeSize,height-2,"HORIZONTAL",false)
    card.sparks={}
    for i=1,3 do
        local spark=frame:CreateTexture(nil,"OVERLAY")
        spark:SetTexture("Interface\\Cooldown\\star4"); spark:SetBlendMode("ADD"); spark:SetSize(14,14)
        card.sparks[i]=spark
    end
    card.sparks[1]:SetPoint("TOPLEFT",height-12,2)
    card.sparks[2]:SetPoint("TOPRIGHT",-5,1)
    card.sparks[3]:SetPoint("BOTTOMRIGHT",-28,-1)
    return card
end

local function animateCard(card,clock,animated)
    if not card.active then return end
    local rarity=card.rarity
    local motion=rarity.motion
    local unlocked=card.unlocked
    local base=rarity.glow*(unlocked and (card.compact and .65 or 1) or .16)
    local pulse=1
    if animated and unlocked then
        if motion=="pulse" then pulse=.68+.32*math.sin(clock*2.2)^2
        elseif motion=="sparkle" then pulse=.82+.18*math.sin(clock*3)^2
        elseif motion=="flare" then pulse=.55+.45*math.sin(clock*2.5)^2
        elseif motion=="arcane" then pulse=.65+.35*math.sin(clock*1.8)^2
        elseif motion=="aura" then pulse=.48+.52*math.sin(clock*1.2)^2 end
    end
    for _,edge in ipairs(card.edges) do edge.tex:SetAlpha(base*pulse) end
    for i,spark in ipairs(card.sparks) do
        local show=unlocked and (motion=="shimmer" and i==1 or motion=="sparkle" or motion=="flare" or motion=="arcane" and i<3)
        spark:SetShown(show==true)
        if show then
            if motion=="shimmer" then
                spark:ClearAllPoints(); spark:SetPoint("TOPLEFT",8+(card.width-24)*(animated and (clock*.28)%1 or .5),2)
            end
            spark:SetAlpha(animated and (.12+.88*math.sin(clock*(motion=="shimmer" and 1.2 or 2.1)+i*1.9)^4) or .6)
        end
    end
end

local function showCard(card,def,unlocked)
    card.active=def~=nil; card.unlocked=unlocked==true
    card.picture:SetShown(card.active)
    for _,edge in ipairs(card.edges) do edge.tex:SetShown(card.active) end
    for _,spark in ipairs(card.sparks) do spark:Hide() end
    if not def then return end
    local rarity=ns.CardRarity(def); card.rarity=rarity
    local r,g,b=unpack(rarity.color)
    local tint=unlocked and .98 or .87
    card.frame:SetBackdropColor(tint,tint,tint,1)
    local brightness=unlocked and .72 or .53
    card.frame:SetBackdropBorderColor(r*brightness,g*brightness,b*brightness,1)
    setIcon(card.picture,def.icon)
    card.picture:SetDesaturated(not unlocked)
    card.picture:SetAlpha(unlocked and 1 or .85)
    for _,edge in ipairs(card.edges) do
        gradient(edge.tex,edge.orientation,r,g,b,edge.reverse and 1 or 0,edge.reverse and 0 or 1)
    end
    for _,spark in ipairs(card.sparks) do spark:SetVertexColor(r,g,b) end
    card.sparks[1]:ClearAllPoints(); card.sparks[1]:SetPoint("TOPLEFT",18,2)
    animateCard(card,GetTime(),ns.db.settings.animations)
end
local function line(parent,x,y,width)
    local texture=parent:CreateTexture(nil,"ARTWORK"); texture:SetColorTexture(.55,.34,.13,.65)
    texture:SetSize(width,1); texture:SetPoint("TOPLEFT",x,y)
end
local function sectionRule(parent,x,y,width)
    line(parent,x,y,width)
    local diamond=parent:CreateTexture(nil,"ARTWORK")
    diamond:SetColorTexture(.56,.35,.14,1); diamond:SetSize(5,5)
    diamond:SetPoint("TOPLEFT",x+width/2-2.5,y+2.5); diamond:SetRotation(math.pi/4)
end
local function journalMeter(parent,x,y,w,h)
    local frame=CreateFrame("Frame",nil,parent)
    frame:SetSize(w,h); frame:SetPoint("TOPLEFT",x,y)
    local cap=h/2
    local left=frame:CreateTexture(nil,"BACKGROUND"); left:SetTexture(prestigeRail)
    left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT"); left:SetWidth(cap); left:SetTexCoord(0,.028,0,1)
    local right=frame:CreateTexture(nil,"BACKGROUND"); right:SetTexture(prestigeRail)
    right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT"); right:SetWidth(cap); right:SetTexCoord(.972,1,0,1)
    local middle=frame:CreateTexture(nil,"BACKGROUND"); middle:SetTexture(prestigeRail)
    middle:SetPoint("TOPLEFT",left,"TOPRIGHT"); middle:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT"); middle:SetTexCoord(.028,.972,0,1)
    local inset=math.max(2,math.floor(h*.22))
    local fill=frame:CreateTexture(nil,"ARTWORK"); fill:SetTexture(prestigeFill)
    fill:SetPoint("LEFT",frame,"LEFT",inset,0); fill:SetHeight(h-math.max(2,math.floor(h/3)))
    function frame:SetValue(value,completed)
        local progress=math.max(0,math.min(1,value or 0))
        local width=self:GetWidth() or w
        fill:SetShown(progress>0)
        fill:SetWidth(math.max(1,(width-inset*2)*progress))
        fill:SetDesaturated(completed==true)
        if completed then fill:SetVertexColor(.47,.78,.28,1)
        else fill:SetVertexColor(1,1,1,1) end
    end
    frame:SetValue(0)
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
local function headerButton(parent,handler,size)
    size=size or 23
    local control=CreateFrame("Button",nil,parent,"BackdropTemplate"); control:SetSize(size,size)
    buttonSkin(control,size,size); skinColor(control,leatherButton,.92)
    control:SetScript("OnEnter",function(self) skinColor(self,leatherButton,1) end)
    control:SetScript("OnLeave",function(self) skinColor(self,leatherButton,.92) end)
    control:SetScript("OnClick",handler)
    return control
end
local function closeButton(parent,handler,size)
    local close=headerButton(parent,handler,size)
    close:SetPoint("TOPRIGHT",-8,-8)
    local title=font(close,size and 21 or 19,cream,"CENTER"); title:SetPoint("CENTER",0,0); title:SetText("×")
    return close
end
local function input(parent,width,x,y,placeholder,callback)
    local field=CreateFrame("EditBox",nil,parent,"BackdropTemplate")
    field:SetBackdrop({bgFile=paper,edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    field:SetBackdropColor(1,1,1,1); field:SetBackdropBorderColor(.54,.33,.12,1)
    if field:SetFont(boldFace,12,"")==false then field:SetFont(defaultFace,12,"") end
    field:SetTextColor(unpack(textColor)); field:SetTextInsets(6,6,0,0)
    field:SetSize(width,25); field:SetPoint("TOPLEFT",x,y); field:SetAutoFocus(false); field:SetMaxLetters(60)
    field:SetScript("OnEscapePressed",field.ClearFocus); field:SetScript("OnEnterPressed",field.ClearFocus)
    local hint=label(field,6,-5,width-10,12,textColor,placeholder)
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
local function className(token)
    if type(token)~="string" then return "" end
    local localized=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]
    return localized or (token:sub(1,1):upper()..token:sub(2):lower())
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
        if id then
            local def=ns.byID[id]
            row:SetText(string.format("|TInterface\\Icons\\%s:16:16:0:0|t  %d pts   %s",def.icon,def.points,def.name))
        end
    end
    detail.count:SetText(#ids.." completed  •  "..detail.page.." / "..math.max(1,math.ceil(#ids/9)))
    detail.prev:SetEnabled(detail.page>1); detail.next:SetEnabled(detail.page*9<#ids)
    detail:Show()
end

local function showProfile(data)
    profile.data=data
    profile.detail:Hide(); profile.detail.page=1
    profile.name:SetText(data.name or "Unknown adventurer")
    local detail="Level "..tostring(data.level or "?").."  •  "..(data.faction or "")
    if data.guild and data.guild~="" then detail=detail.."  •  "..data.guild end
    profile.subtitle:SetText(detail)
    local prestige=profilePrestige(data)
    setIcon(profile.heroIcon,prestige and prestige.icon or "INV_Misc_Book_09")
    profile.prestige:SetText(prestige and prestige.name or "Prestige unavailable")
    profile.points:SetText(ns.Short(data.points or 0).." pts")
    profile.completion:SetText((data.completed or 0).." earned")
    profile.updated:SetText("Updated "..dateText(data.at))
    local rank=ns.Rank(data.season,"overall","Realm")
    local pos="—"; for _,row in ipairs(rank) do if row.profile.id==data.id then pos="#"..row.rank break end end
    profile.rank:SetText("Rank "..pos..(data.direct==false and "  •  Relayed" or ""))
    for i,cat in ipairs(ns.categories) do
        profile.rows[i].value:SetText(ns.Short(data.categories[cat[1]] or 0).." pts")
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
    profile=CreateFrame("Frame","SimpleAchievementsProfile",UIParent)
    profile:SetSize(520,436); profile:SetPoint("CENTER",UIParent,"CENTER",0,0); profile:SetFrameStrata("FULLSCREEN_DIALOG")
    local cover=profile:CreateTexture(nil,"BACKGROUND"); cover:SetTexture(journalArt); cover:SetAllPoints()
    profile:SetClampedToScreen(true); profile:EnableMouse(true)
    local close=closeButton(profile,function() profile:Hide() end)
    close:ClearAllPoints(); close:SetPoint("TOPRIGHT",-19,-15)
    label(profile,25,-19,350,14,textColor,"Adventurer profile")
    local hero=CreateFrame("Frame",nil,profile,"BackdropTemplate")
    hero:SetSize(476,102); hero:SetPoint("TOPLEFT",22,-41); paperRow(hero)
    local badge=CreateFrame("Frame",nil,hero); badge:SetSize(74,74); badge:SetPoint("TOPLEFT",12,-14)
    buttonSkin(badge,74,74); skinColor(badge,leatherButton,1)
    profile.heroIcon=roundedRankIcon(badge,ns.prestigeRanks[1].icon,60,7,-7)
    profile.name=label(hero,98,-10,240,19,textColor)
    profile.subtitle=label(hero,98,-35,240,12,textColor)
    profile.prestige=label(hero,98,-58,240,15,textColor)
    profile.updated=label(hero,98,-80,240,10,textColor)
    profile.points=label(hero,342,-10,120,22,textColor,nil,"RIGHT")
    profile.completion=label(hero,342,-40,120,12,textColor,nil,"RIGHT")
    profile.rank=label(hero,342,-66,120,11,textColor,nil,"RIGHT")
    label(profile,25,-153,150,14,textColor,"Category points")
    sectionRule(profile,150,-162,344)
    profile.rows={}
    for i,cat in ipairs(ns.categories) do
        local row=CreateFrame("Frame",nil,profile,"BackdropTemplate")
        row:SetSize(234,21); row:SetPoint("TOPLEFT",22+((i-1)%2)*242,-176-math.floor((i-1)/2)*22)
        paperRow(row); icon(row,cat[3],15,4,-3)
        label(row,25,-4,145,11,textColor,cat[2])
        row.value=label(row,170,-4,58,11,textColor,nil,"RIGHT")
        profile.rows[i]=row
    end
    profile.titles=label(profile,25,-338,470,12,textColor); profile.latest=label(profile,25,-358,470,11,textColor)
    profile.ignore=button(profile,"Ignore record",138,24,357,-383,function()
        local id=profile.data and profile.data.id; if not id then return end
        ns.db.ignored[id]=not ns.db.ignored[id] or nil; profile:Hide(); ns.Refresh()
    end)
    profile.request=button(profile,"View achievements",160,24,25,-383,function()
        if ns.ProfileAchievementIDs(profile.data) then renderProfileDetails()
        else ns.RequestProfile(profile.data); profile.request:SetText("Request sent") end
    end)
    local detail=CreateFrame("Frame",nil,profile,"BackdropTemplate"); detail:SetPoint("TOPLEFT",22,-151); detail:SetSize(476,260)
    detail:SetFrameLevel(profile:GetFrameLevel()+4); paperRow(detail); profile.detail=detail; detail.rows={}
    detail.count=label(detail,12,-8,300,12,textColor)
    for i=1,9 do detail.rows[i]=label(detail,12,-32-(i-1)*21,450,12,textColor) end
    detail.prev=button(detail,"<",36,23,10,-232,function() detail.page=detail.page-1; renderProfileDetails() end)
    detail.next=button(detail,">",36,23,52,-232,function() detail.page=detail.page+1; renderProfileDetails() end)
    button(detail,"Back to profile",122,23,344,-232,function() detail:Hide() end)
    detail:Hide()
    profile:Hide(); table.insert(UISpecialFrames,"SimpleAchievementsProfile")
end

function ns.OnProfileDetails(data)
    if profile and profile:IsShown() and profile.data and profile.data.id==data.id then
        profile.data=data; profile.request:SetText("View achievements"); renderProfileDetails()
    end
end

local function toastBanner(parent)
    local art=parent:CreateTexture(nil,"BACKGROUND")
    art:SetTexture(toastArt); art:SetAllPoints(); art:SetTexCoord(0,1,0,332/512)
    return art
end

local function toastPortrait(parent,name)
    local picture=icon(parent,name,80,94,-64)
    picture:SetDrawLayer("ARTWORK",2)
    if parent.CreateMaskTexture then
        local mask=parent:CreateMaskTexture(nil,"ARTWORK")
        mask:SetTexture(toastMask,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(picture); picture:AddMaskTexture(mask)
    end
    return picture
end

local toastParticleCounts={steady=2,shimmer=3,pulse=4,sparkle=6,flare=8,arcane=7,aura=4}

local function animateToast(frame)
    local card,elapsed=frame.card,frame.elapsed
    local duration=ns.db.settings.duration or 4
    local animated=ns.db.settings.animations
    local rarity=card.rarity
    local reveal=math.min(1,elapsed/.28)
    local fade=math.max(0,math.min(1,(duration-elapsed)/.48))
    local settle=math.max(0,1-math.max(0,elapsed-.28)/.30)
    if animated then
        frame:SetAlpha(reveal*fade)
        frame.content:SetScale((.87+.16*(1-(1-reveal)^3)-.03*(1-settle))*(.97+.03*fade))
    else
        frame:SetAlpha(1); frame.content:SetScale(1)
    end
    local pulse=animated and (.65+.35*math.sin(elapsed*3)^2) or .75
    local intensity=rarity.glow
    local flare=animated and math.max(0,1-elapsed/.65) or 0
    card.halo:SetAlpha(math.min(1,.22+intensity*pulse+flare*.35))
    card.halo:SetSize(142+flare*26,142+flare*26)
    local count=animated and (toastParticleCounts[rarity.motion] or 3) or 0
    for i,spark in ipairs(card.sparks) do
        spark:SetShown(i<=count)
        if i<=count then
            local angle=i*2.399+elapsed*(rarity.motion=="arcane" and 1.35 or .52)
            local radius=54+flare*32+7*math.sin(elapsed*2+i)
            local x,y=134+math.cos(angle)*radius,-104+math.sin(angle)*radius
            if i>4 then
                x,y=205+(i-5)*108+math.sin(elapsed*1.4+i)*13,i%2==0 and -50 or -154
            end
            local size=9+intensity*8+flare*8
            spark:ClearAllPoints(); spark:SetPoint("CENTER",frame.content,"TOPLEFT",x,y)
            spark:SetSize(size,size)
            spark:SetAlpha(math.min(1,(.18+.82*math.sin(elapsed*3.2+i*1.8)^4)*(.5+intensity)+flare*.35))
        end
    end
end

local function buildToast()
    toast=CreateFrame("Frame","SimpleAchievementsToast",UIParent)
    toast:SetSize(TOAST_WIDTH,TOAST_HEIGHT); place(toast,"toastPosition",0,235); toast:SetFrameStrata("FULLSCREEN_DIALOG")
    toast:SetClampedToScreen(true)
    local content=CreateFrame("Frame",nil,toast)
    content:SetSize(TOAST_WIDTH,TOAST_HEIGHT); content:SetPoint("CENTER",toast,"CENTER")
    toast.content=content
    toastBanner(content)
    local card={picture=toastPortrait(content,"INV_Misc_Book_09"),sparks={}}
    toast.card=card
    card.halo=content:CreateTexture(nil,"ARTWORK",nil,1)
    card.halo:SetTexture(toastHalo); card.halo:SetBlendMode("ADD")
    card.halo:SetSize(142,142); card.halo:SetPoint("CENTER",content,"TOPLEFT",134,-104)
    for i=1,8 do
        local spark=content:CreateTexture(nil,"OVERLAY")
        spark:SetTexture("Interface\\Cooldown\\star4"); spark:SetBlendMode("ADD")
        spark:Hide(); card.sparks[i]=spark
    end
    toast.kicker=label(content,209,-63,334,11,textColor,"ACHIEVEMENT EARNED","CENTER")
    toast.name=label(content,206,-78,340,20,textColor,nil,"CENTER")
    toast.name:SetWordWrap(false)
    toast.description=label(content,210,-105,332,11,textColor,nil,"CENTER"); toast.description:SetWordWrap(true)
    toast.description:SetHeight(26); toast.description:SetJustifyV("TOP")
    toast.points=label(content,210,-135,332,12,textColor,nil,"CENTER")
    toast:SetScript("OnUpdate",function(self,delta)
        if not self:IsShown() then return end
        self.elapsed=self.elapsed+delta
        local duration=ns.db.settings.duration or 4
        animateToast(self)
        if self.elapsed>=duration then self:Hide(); ns.NextToast() end
    end)
    toast:Hide()
    toast.anchor=CreateFrame("Frame",nil,UIParent)
    toast.anchor:SetSize(TOAST_WIDTH,TOAST_HEIGHT); place(toast.anchor,"toastPosition",0,235); toast.anchor:SetFrameStrata("FULLSCREEN_DIALOG")
    move(toast.anchor,"toastPosition")
    toastBanner(toast.anchor); toastPortrait(toast.anchor,"INV_Misc_Book_09")
    label(toast.anchor,204,-70,344,16,textColor,"Achievement popup position","CENTER")
    label(toast.anchor,204,-96,344,12,textColor,"Drag the banner to move it.","CENTER")
    button(toast.anchor,"Lock position",125,24,313,-120,function() toast.anchor:Hide(); place(toast,"toastPosition",0,235) end)
    toast.anchor:Hide()
end
function ns.NextToast()
    if not toast or toast:IsShown() or #toastQueue==0 then return end
    if InCombatLockdown and InCombatLockdown() and not ns.db.settings.combatToast then return end
    local def=table.remove(toastQueue,1); local rarity=ns.CardRarity(def)
    local card=toast.card
    card.rarity=rarity
    setIcon(card.picture,def.icon); card.picture:SetDesaturated(false)
    card.halo:SetVertexColor(unpack(rarity.color))
    for _,spark in ipairs(card.sparks) do spark:SetVertexColor(unpack(rarity.color)) end
    toast.name:SetText(def.name); toast.description:SetText(def.description)
    local titleSize=#def.name>34 and 16 or 20
    if toast.name:SetFont(boldFace,titleSize,"")==false then toast.name:SetFont(defaultFace,titleSize,"") end
    local r,g,b=unpack(rarity.color)
    toast.kicker:SetTextColor(r*.42,g*.38,b*.36)
    if def.prestige then
        toast.kicker:SetText("PRESTIGE PROMOTION")
        toast.points:SetText(def.prestige.points.." lifetime points reached")
    else
        toast.kicker:SetText(rarity.name:upper().." ACHIEVEMENT EARNED")
        toast.points:SetText("+"..def.points.." Achievement Points")
    end
    toast.elapsed=0; animateToast(toast); toast:Show()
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
    tracker=CreateFrame("Frame","SimpleAchievementsTracker",UIParent)
    tracker:SetSize(336,48); place(tracker,"trackerPosition",-420,240); tracker:SetFrameStrata("MEDIUM"); move(tracker,"trackerPosition")
    tracker.bodyPaper=CreateFrame("Frame",nil,tracker,"BackdropTemplate"); paperRow(tracker.bodyPaper)
    tracker.bodyPaper:SetPoint("TOPLEFT",12,-42); tracker.bodyPaper:SetPoint("BOTTOMRIGHT",-12,5)
    tracker.bodyPaper:SetFrameLevel(tracker:GetFrameLevel()); tracker.bodyPaper:SetBackdropColor(.97,.95,.90,1)
    tracker.bodyPaper:Hide()
    local scroll=tracker:CreateTexture(nil,"ARTWORK"); scroll:SetTexture(scrollArt)
    scroll:SetPoint("TOPLEFT"); scroll:SetSize(336,48)
    tracker:SetScript("OnDragStart",function(self) if not ns.db.settings.trackerLocked then self:StartMoving() end end)
    tracker.heading=font(tracker,15,textColor)
    tracker.heading:SetPoint("LEFT",tracker,"TOPLEFT",20,-24)
    tracker.heading:SetText("SimpleAchievements")
    local close=closeButton(tracker,function() ns.db.settings.tracker=false; tracker:Hide() end)
    close:ClearAllPoints(); close:SetPoint("TOPRIGHT",-23,-12)
    tracker.collapse=headerButton(tracker,function() ns.db.settings.trackerCollapsed=not ns.db.settings.trackerCollapsed; ns.Refresh() end)
    tracker.collapse:SetPoint("RIGHT",close,"LEFT",-4,0)
    local horizontal=tracker.collapse:CreateTexture(nil,"OVERLAY")
    horizontal:SetColorTexture(cream[1],cream[2],cream[3],1); horizontal:SetSize(11,2); horizontal:SetPoint("CENTER")
    tracker.collapse.vertical=tracker.collapse:CreateTexture(nil,"OVERLAY")
    tracker.collapse.vertical:SetColorTexture(cream[1],cream[2],cream[3],1)
    tracker.collapse.vertical:SetSize(2,11); tracker.collapse.vertical:SetPoint("CENTER")
    tracker.open=button(tracker,"Journal",64,23,0,0,function()
        if panel:IsShown() then selectTab("Overview") else panel:Show() end
    end)
    tracker.open:ClearAllPoints(); tracker.open:SetPoint("RIGHT",tracker.collapse,"LEFT",-7,0)
    tracker.rows={}
    for i=1,5 do
        local row=CreateFrame("Frame",nil,tracker,"BackdropTemplate"); row:SetSize(296,44); row:SetPoint("TOPLEFT",20,-54-(i-1)*48)
        paperRow(row)
        row.card=buildCard(row,296,44)
        row.name=label(row,47,-6,239,13,textColor)
        row.progress=label(row,202,-25,84,11,textColor,nil,"RIGHT")
        row.bar=journalMeter(row,47,-26,147,9); tracker.rows[i]=row
    end
end
local function updateTracker()
    if not tracker then return end
    local visible=ns.db.settings.tracker and (ns.db.settings.trackerCombat or not InCombatLockdown or not InCombatLockdown())
    local selected={}; for id in pairs(ns.db.tracked) do if ns.byID[id] and not ns.db.earned[id] then selected[#selected+1]=ns.byID[id] end end
    table.sort(selected,function(a,b) return a.id<b.id end)
    local collapsed=ns.db.settings.trackerCollapsed
    tracker.collapse.vertical:SetShown(collapsed==true)
    local expanded=not collapsed and #selected>0
    tracker.bodyPaper:SetShown(expanded==true)
    tracker:SetSize(336,expanded and 60+math.min(5,#selected)*48 or 48)
    tracker:SetScale(ns.db.settings.trackerScale or 1); tracker:SetAlpha(ns.db.settings.trackerOpacity or .95)
    for i,row in ipairs(tracker.rows) do
        local def=selected[i]; row:SetShown(not collapsed and def~=nil)
        if def then
            showCard(row.card,def,false)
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
    panel=CreateFrame("Frame","SimpleAchievementsPanel",UIParent,"BackdropTemplate")
    local cover=panel:CreateTexture(nil,"BACKGROUND",nil,-7)
    cover:SetTexture(journalArt); cover:SetVertexColor(.93,.96,1,1); cover:SetAllPoints()
    panel:SetSize(870,620); panel:SetScale(ns.db.settings.scale or 1); place(panel,"journalPosition",0,0); move(panel,"journalPosition")
    panel:SetFrameStrata("DIALOG"); local close=closeButton(panel,function() panel:Hide() end,26)
    close:ClearAllPoints(); close:SetPoint("TOPRIGHT",-26,-31)
    icon(panel,"INV_Misc_Book_09",32,29,-33)
    label(panel,72,-32,420,23,textColor,"SimpleAchievements")
    panel.subtitle=label(panel,73,-58,460,12,textColor,"Your Azeroth journey")
    panel.rankDisplay=CreateFrame("Frame",nil,panel); panel.rankDisplay:SetSize(RANK_WIDTH,24); panel.rankDisplay:SetPoint("TOPLEFT",505,-29)
    panel.headerRankIcon=roundedRankIcon(panel.rankDisplay,ns.prestigeRanks[1].icon,21,0,-1)
    panel.headerPoints=font(panel.rankDisplay,19,textColor,"LEFT"); panel.headerPoints:SetPoint("LEFT",panel.headerRankIcon,"RIGHT",6,0)
    panel.prestigeBar=journalMeter(panel,505,-57,RANK_WIDTH,18)
    panel.prestigeProgress=font(panel.prestigeBar,11,cream,"CENTER"); panel.prestigeProgress:SetPoint("CENTER")
    if panel.prestigeProgress:SetFont(boldFace,11,"OUTLINE")==false then panel.prestigeProgress:SetFont(defaultFace,11,"OUTLINE") end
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
    for i,name in ipairs(tabs) do panel.tabs[name]=button(panel,name,103,26,16+(i-1)*105,-85,function() selectTab(name) end) end
    line(panel,16,-117,838)

    local sidebar=CreateFrame("Frame",nil,panel); sidebar:SetSize(188,477); sidebar:SetPoint("TOPLEFT",16,BODY_TOP)
    panel.sidebar=sidebar; sidebar.title=label(sidebar,7,-5,174,15,textColor,"Categories","CENTER")
    sectionRule(sidebar,10,-24,168)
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

    local body=CreateFrame("Frame",nil,panel); body:SetSize(638,477); body:SetPoint("TOPLEFT",216,BODY_TOP)
    panel.body=body; body.heading=label(body,4,-5,630,19,textColor); body.sub=label(body,5,-30,625,11,textColor)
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
    panel.sync=button(body,"Sync peer",73,25,560,-51,function()
        local sent=ns.Sync(panel.peer:GetText()); ns.Refresh()
        if not sent and ns.network.restriction=="Outgoing addon messages disabled by realm" then panel.peer:SetFocus() end
    end)
    panel.peer=input(body,159,395,-51,"Character name")
    panel.rows={}
    for i=1,ROWS do
        local row=CreateFrame("Button",nil,body,"BackdropTemplate")
        row:SetSize(632,50); row:SetPoint("TOPLEFT",3,-83-(i-1)*52)
        paperRow(row)
        row.icon=roundedRankIcon(row,"INV_Misc_Book_09",36,9,-7)
        row.card=buildCard(row,632,CARD_HEIGHT)
        row.name=label(row,54,-5,405,15,textColor); row.description=label(row,54,-23,390,11,textColor)
        row.progress=journalMeter(row,62,-44,377,8); row.right=label(row,461,-5,163,14,textColor,nil,"RIGHT")
        row.bottom=label(row,448,-26,177,10,textColor,nil,"RIGHT")
        row.action=button(row,"Track",72,23,550,-25,function(self)
            if row.def then ns.Track(row.def.id) end
        end)
        row:SetScript("OnClick",function(self) if self.data then showProfile(self.data) end end)
        row:SetScript("OnEnter",function(self)
            if self.data then self:SetBackdropBorderColor(.38,.24,.10,1)
            elseif self.def and GameTooltip then
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:AddLine(self.def.name,unpack(ns.CardRarity(self.def).color))
                GameTooltip:AddLine(self.def.description,1,1,1,true)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave",function(self)
            if self.data then
                if self.localRow then self:SetBackdropBorderColor(.43,.50,.21,1)
                else self:SetBackdropBorderColor(.66,.45,.22,1) end
            end
            if GameTooltip and self.def then GameTooltip:Hide() end
        end)
        panel.rows[i]=row
    end
    panel.prev=button(body,"<",40,24,5,-450,function() page=page-1; ns.Refresh() end)
    panel.next=button(body,">",40,24,116,-450,function() page=page+1; ns.Refresh() end)
    panel.page=label(body,51,-456,65,12,textColor,nil,"CENTER")
    panel.footer=label(body,168,-456,460,11,textColor,nil,"RIGHT")
    panel.discover=button(body,"Find players",125,24,168,-450,function() ns.FindNearbyPlayers(); ns.Refresh() end)
    panel.empty=label(body,30,-243,576,14,textColor,nil,"CENTER")

    local overview=CreateFrame("Frame",nil,panel); overview:SetPoint("TOPLEFT",16,BODY_TOP); overview:SetSize(838,477); panel.overview=overview
    overview.hero=CreateFrame("Frame",nil,overview,"BackdropTemplate"); overview.hero:SetSize(838,105); overview.hero:SetPoint("TOPLEFT",0,0)
    local heroTexture=overview.hero:CreateTexture(nil,"BACKGROUND"); heroTexture:SetTexture(heroArt); heroTexture:SetAllPoints()
    local badge=CreateFrame("Frame",nil,overview.hero); badge:SetSize(76,76); badge:SetPoint("TOPLEFT",15,-14)
    buttonSkin(badge,76,76); skinColor(badge,leatherButton,1)
    overview.heroIcon=roundedRankIcon(badge,ns.prestigeRanks[1].icon,62,7,-7)
    overview.name=label(overview.hero,100,-15,435,22,textColor)
    overview.details=label(overview.hero,100,-47,435,13,textColor)
    overview.goal=label(overview.hero,100,-70,435,11,textColor)
    overview.points=label(overview.hero,531,-15,268,28,textColor,nil,"RIGHT")
    overview.rank=label(overview.hero,531,-47,268,13,textColor,nil,"RIGHT")
    overview.season=label(overview.hero,531,-70,268,11,textColor,nil,"RIGHT")
    label(overview,12,-120,395,16,textColor,"Category progress")
    label(overview,529,-120,295,16,textColor,"Recent achievements")
    sectionRule(overview,163,-131,343)
    sectionRule(overview,721,-131,103)
    overview.categories={}
    for i,cat in ipairs(ns.categories) do
        local row=CreateFrame("Button",nil,overview,"BackdropTemplate"); row:SetSize(246,40); row:SetPoint("TOPLEFT",8+((i-1)%2)*252,-145-math.floor((i-1)/2)*43)
        paperRow(row)
        icon(row,cat[3],30,6,-5); row.name=label(row,44,-6,130,12,textColor,cat[2]); row.progress=journalMeter(row,44,-26,194,8)
        row.count=label(row,175,-7,63,10,textColor,nil,"RIGHT")
        row:SetScript("OnClick",function() category=cat[1]; selectTab("Achievements") end); overview.categories[i]=row
    end
    overview.recent={}
    for i=1,6 do
        local row=CreateFrame("Frame",nil,overview,"BackdropTemplate"); row:SetSize(299,40); row:SetPoint("TOPLEFT",525,-145-(i-1)*43)
        paperRow(row)
        row.card=buildCard(row,299,40)
        row.name=label(row,44,-6,249,13,textColor); row.when=label(row,44,-23,249,10,textColor); overview.recent[i]=row
    end
    overview.account=label(overview,529,-406,291,11,textColor)
    overview.openTrack=button(overview,"Choose an achievement to track",299,23,525,-422,function() selectTab("Achievements") end)

    local settings=CreateFrame("Frame",nil,panel); settings:SetPoint("TOPLEFT",16,BODY_TOP); settings:SetSize(838,477); panel.settings=settings
    label(settings,8,-5,400,19,textColor,"Personal settings")
    label(settings,432,-5,400,19,textColor,"Community & privacy")
    local options={
        {"notifications","Achievement notifications",1},{"sound","Achievement sound",1},{"animations","Animated cards and popups",1},
        {"tracker","Show objective tracker",1},{"trackerCombat","Tracker during combat",1},{"combatToast","Popups during combat",1},
        {"hideEmptyTracker","Hide empty tracker",1},{"accountView","Show account progress",1},{"minimap","Minimap button",1},
        {"share","Participate in shared rankings",2},{"autoSync","Automatic sync and discovery",2},{"shareGuild","Share guild name",2},
        {"shareDetails","Share statistics and recent achievements",2},{"tooltips","Show known player tooltip info",2}}
    local counters={0,0}; settings.checks={}
    for _,option in ipairs(options) do
        local k,name,col=unpack(option); counters[col]=counters[col]+1
        local x=(col-1)*424+8; local y=-33-(counters[col]-1)*32
        local control=CreateFrame("CheckButton",nil,settings,"UICheckButtonTemplate"); control:SetSize(24,24); control:SetPoint("TOPLEFT",x,y)
        label(settings,x+31,y-5,380,12,textColor,name)
        control:SetScript("OnClick",function(self)
            local enabled=self:GetChecked()==true
            if k=="share" then ns.SetSharing(enabled)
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
    local previewStyles={ns.byID.level_10,ns.byID.hunt448_1,ns.byID.encounter3337_1,ns.byID.encounter1084_1,
        ns.byID.kills_100000,ns.byID.categories_1,
        {name="Hidden Achievement",description="A secret objective has been discovered.",icon="INV_Misc_QuestionMark",points=10,hidden=true}}
    local previewIndex=1
    settings.preview=button(settings,"Preview unlock",181,29,198,-366,function()
        local def=previewStyles[previewIndex]
        previewIndex=previewIndex%#previewStyles+1
        if #toastQueue<30 then toastQueue[#toastQueue+1]=def; ns.NextToast() end
        settings.preview:SetText("Preview: "..ns.CardRarity(previewStyles[previewIndex]).name)
    end)
    settings.position=button(settings,"Move popup",181,27,8,-403,function() place(toast.anchor,"toastPosition",0,235); toast.anchor:Show(); panel:Hide() end)
    settings.lock=button(settings,"Lock tracker",181,27,198,-403,function() ns.db.settings.trackerLocked=not ns.db.settings.trackerLocked; ns.Refresh() end)
    settings.trackScale=button(settings,"Tracker scale",181,27,8,-435,function() ns.db.settings.trackerScale=cycle({.8,.9,1,1.1,1.2},ns.db.settings.trackerScale); ns.Refresh() end)
    settings.trackOpacity=button(settings,"Tracker opacity",181,27,198,-435,function() ns.db.settings.trackerOpacity=cycle({.65,.8,.95,1},ns.db.settings.trackerOpacity); ns.Refresh() end)
    settings.sync=button(settings,"Sync now",181,29,432,-201,function()
        if ns.network.restriction=="Outgoing addon messages disabled by realm" then
            selectTab("Leaderboards"); panel.peer:SetFocus()
        else ns.Sync(); ns.Refresh() end
    end)
    settings.interval=button(settings,"Interval",181,29,622,-201,function() ns.db.settings.syncMinutes=cycle({3,5,10,15},ns.db.settings.syncMinutes); ns.Refresh() end)
    settings.chooseSound=button(settings,"Sound",181,27,432,-234,function() ns.db.settings.soundChoice=cycle({1,2,3},ns.db.settings.soundChoice); ns.Refresh() end)
    settings.unignore=button(settings,"Clear ignored players",181,27,622,-234,function() ns.db.ignored={}; ns.Refresh() end)
    settings.info=font(settings,11,textColor); settings.info:SetPoint("TOPLEFT",432,-270); settings.info:SetSize(390,86); settings.info:SetWordWrap(true); settings.info:SetJustifyV("TOP")
    local privacy=font(settings,11,textColor); privacy:SetPoint("TOPLEFT",432,-359); privacy:SetSize(390,80); privacy:SetWordWrap(true); privacy:SetJustifyV("TOP")
    privacy:SetText("Sharing and automatic discovery are enabled for new characters. Uncheck the options above to control what you share. Rankings use client-reported records; other players may retain previously shared records until they expire.")
    panel:Hide(); panel:SetScript("OnShow",function() selectTab("Overview") end); table.insert(UISpecialFrames,"SimpleAchievementsPanel")
    panel:SetScript("OnUpdate",function(self,delta)
        if not self:IsShown() or not ns.db.settings.animations then return end
        self.cardElapsed=(self.cardElapsed or 0)+delta
        if self.cardElapsed<.05 then return end
        self.cardElapsed=0
        if tab=="Overview" then
            for _,row in ipairs(overview.recent) do if row:IsShown() then animateCard(row.card,GetTime(),true) end end
        elseif tab=="Achievements" or tab=="Activity" or tab=="Seasons" then
            for _,row in ipairs(self.rows) do if row:IsShown() then animateCard(row.card,GetTime(),true) end end
        end
    end)
end

local function renderRow(row,record)
    row:SetShown(record~=nil); row.def=nil; row.data=nil; row.localRow=nil
    if not record then return end
    row.name:SetText(record.name); row.description:SetText(record.description or ""); row.right:SetText(record.right or ""); row.bottom:SetText(record.bottom or "")
    row.name:SetTextColor(unpack(record.color or textColor)); setIcon(row.icon,record.icon)
    local cardDef=record.card or record.def
    local artwork=cardDef~=nil
    row.icon:SetShown(not artwork)
    local textX=artwork and 62 or record.leaderboard and 57 or 54
    row.name:ClearAllPoints(); row.name:SetPoint("TOPLEFT",textX,artwork and -6 or record.leaderboard and -7 or -5); row.name:SetWidth(459-textX)
    row.description:ClearAllPoints(); row.description:SetPoint("TOPLEFT",textX,artwork and -22 or record.leaderboard and -28 or -23); row.description:SetWidth(artwork and 452-textX or 390)
    row.description:SetWordWrap(artwork); row.description:SetHeight(artwork and 22 or 14); row.description:SetJustifyV("TOP")
    row.progress:ClearAllPoints(); row.progress:SetPoint("TOPLEFT",textX,artwork and -44 or -40); row.progress:SetWidth(439-textX)
    row.right:ClearAllPoints(); row.right:SetPoint("TOPLEFT",461,(artwork or record.leaderboard) and -7 or -5)
    row.right:SetWidth(record.leaderboard and 160 or 163)
    row.right:SetTextColor(unpack(textColor))
    row.progress:SetShown(record.progress~=nil)
    if record.progress then row.progress:SetValue(record.completed and 1 or record.progress,record.completed) end
    row.action:SetShown(record.def~=nil and not ns.db.earned[record.def.id]); row.def=record.def; row.data=record.data
    row.bottom:ClearAllPoints(); row.bottom:SetPoint("TOPLEFT",448,artwork and -29 or record.leaderboard and -28 or -26)
    row.bottom:SetWidth(record.def and not ns.db.earned[record.def.id] and 98 or record.leaderboard and 173 or 177)
    row.action:ClearAllPoints(); row.action:SetPoint("TOPLEFT",550,artwork and -23 or -25)
    if row.def then buttonText(row.action,ns.db.tracked[row.def.id] and "Untrack" or "Track") end
    row.localRow=record.localRow
    if record.localRow then
        row:SetBackdropColor(.98,.96,.94,1); row:SetBackdropBorderColor(.43,.50,.21,1)
    else
        row:SetBackdropColor(.94,.94,.92,1); row:SetBackdropBorderColor(.66,.45,.22,1)
    end
    showCard(row.card,cardDef,record.completed==true)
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
            row:SetText(entry[2]); selectButton(row,entry[1]==(tab=="Leaderboards" and boardKind or category))
        end
    end
end
local function updateOverview(summary)
    local o=panel.overview
    local progress=ns.standardCount>0 and summary.standard/ns.standardCount or 0
    local prestige=ns.Prestige(summary.points)
    setIcon(o.heroIcon,prestige.icon)
    o.name:SetText(summary.name)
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
        o.categories[i].count:SetText(count.."/"..total); o.categories[i].progress:SetValue(total>0 and count/total or 0,true)
    end
    local records={}; for id,record in pairs(ns.db.earned) do if ns.byID[id] then records[#records+1]={id=id,record=record} end end
    table.sort(records,function(a,b) if a.record.at==b.record.at then return a.id<b.id end return a.record.at>b.record.at end)
    for i,row in ipairs(o.recent) do
        local entry=records[i]; row:SetShown(entry~=nil)
        if entry then
            local def=ns.byID[entry.id]; showCard(row.card,def,true)
            row.name:SetText(def.name)
            row.when:SetText(dateText(entry.record.at).."  •  +"..def.points.." pts")
        end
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
        local def,earned=entry.def,entry.earned; local rarity=ns.CardRarity(def)
        records[#records+1]={def=def,name=(earned and completedIcon or "")..def.name,description=def.description,icon=def.icon,
            right="+"..def.points.."  "..rarity.name,bottom=earned and dateText(earned.at) or ns.Format(def.stat,ns.Value(def)).." / "..ns.Format(def.stat,ns.RawTarget(def)),
            progress=entry.progress,completed=earned~=nil,color=textColor}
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
        local p=entry.profile; if p.id==me.id then rank=entry.rank end
        local score=boardKind=="completion" and string.format("%.1f%%",100*entry.value/ns.standardCount)
            or boardKind=="guilds" and string.format("%.1f pts",entry.value) or ns.Format(boardKind,entry.value)
        if boardKind=="overall" or ns.categoryByID[boardKind] then score=score.." pts" end
        local description=boardKind=="guilds" and (entry.members.." participants  •  "..entry.total.." total points")
            or ("Level "..(p.level or "?").."  •  "..(p.faction or "")..(p.guild and p.guild~="" and "  •  "..p.guild or ""))
        local movement=entry.movement and entry.movement~=0 and (entry.movement>0 and "  +"..entry.movement or "  -"..math.abs(entry.movement)) or ""
        local prestige=boardKind~="guilds" and profilePrestige(p)
        records[#records+1]={name="#"..entry.rank.."  "..p.name..movement,description=(prestige and prestige.name.."  •  " or "")..description,right=score,bottom=boardKind=="guilds" and "Average points" or dateText(p.at),
            icon=prestige and prestige.icon or (boardKind=="guilds" and "INV_BannerPVP_02" or "INV_Misc_Book_09"),color=textColor,data=boardKind~="guilds" and p or nil,localRow=p.id==me.id,leaderboard=true}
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
    panel.headerPoints:SetText(rank.name.."  •  "..ns.Short(summary.points).." pts")
    setIcon(panel.headerRankIcon,rank.icon)
    local rankWidth=panel.headerPoints:GetStringWidth() or 180
    panel.headerRankIcon:ClearAllPoints()
    panel.headerRankIcon:SetPoint("LEFT",panel.rankDisplay,"LEFT",math.max(0,(RANK_WIDTH-rankWidth-27)/2),0)
    panel.prestigeBar:SetValue(progress)
    panel.prestigeProgress:SetText(nextRank and (summary.points.." / "..nextRank.points.."  •  "..nextRank.name) or "Maximum prestige reached")
    panel.subtitle:SetText("Season "..ns.SeasonID().."  •  "..summary.standard.." / "..ns.standardCount.." achievements completed")
    for name,buttonControl in pairs(panel.tabs) do selectButton(buttonControl,name==tab) end
    local overview,settings=tab=="Overview",tab=="Settings"
    panel.overview:SetShown(overview); panel.settings:SetShown(settings); panel.body:SetShown(not overview and not settings)
    local withSidebar=tab=="Achievements" or tab=="Statistics" or tab=="Leaderboards"
    panel.sidebar:SetShown(withSidebar)
    panel.body:ClearAllPoints(); panel.body:SetPoint("TOPLEFT",withSidebar and 216 or 116,BODY_TOP)
    if overview then ns.RefreshAccount(); updateOverview(summary); return end
    if settings then
        for key,check in pairs(panel.settings.checks) do check:SetChecked(ns.db.settings[key]~=false and ns.db.settings[key]~=nil) end
        panel.settings.checks.minimap:SetChecked(ns.db.settings.minimap~=false)
        panel.settings.scale:SetText("UI scale: "..math.floor(ns.db.settings.scale*100).."%")
        panel.settings.tier:SetText("Minimum: "..ns.tiers[ns.db.settings.minPoints][1])
        panel.settings.duration:SetText("Popup: "..ns.db.settings.duration.."s")
        panel.settings.interval:SetText("Sync: "..ns.db.settings.syncMinutes.." min")
        panel.settings.sync:SetText(ns.network.restriction=="Outgoing addon messages disabled by realm" and "Connect to a peer" or "Sync now")
        panel.settings.lock:SetText(ns.db.settings.trackerLocked and "Unlock tracker" or "Lock tracker")
        panel.settings.trackScale:SetText("Tracker scale: "..math.floor(ns.db.settings.trackerScale*100).."%")
        panel.settings.trackOpacity:SetText("Opacity: "..math.floor(ns.db.settings.trackerOpacity*100).."%")
        panel.settings.chooseSound:SetText("Sound: "..popupSounds[ns.db.settings.soundChoice][1])
        panel.settings.info:SetText("Network: "..ns.network.status.."\nSent "..ns.network.sent.."  •  Received "..ns.network.received.."  •  Rejected "..ns.network.rejected.."\nDiscovery checks: "..ns.network.discoverySent.."  •  Version mismatches: "..ns.network.incompatible.."\nLast receipt: "..(ns.network.last>0 and dateText(ns.network.last) or "Never").."\nCatalog v"..ns.catalogVersion.." · database v"..ns.db.schema.." · "..#ns.definitions.." achievements")
        return
    end
    panel.body.heading:SetText(tab=="Achievements" and (category=="all" and "All achievements" or ns.categoryByID[category][2]) or tab)
    panel.body.sub:SetText(""); panel.footer:SetText("")
    panel.search:SetShown(tab=="Achievements" or tab=="Statistics" or tab=="Leaderboards")
    panel.option:SetShown(tab~="Seasons"); panel.sort:SetShown(tab=="Achievements" or tab=="Leaderboards"); panel.peer:SetShown(tab=="Leaderboards"); panel.sync:SetShown(tab=="Leaderboards")
    local boardLayout=tab=="Leaderboards"
    panel.discover:SetShown(boardLayout)
    panel.footer:ClearAllPoints(); panel.footer:SetPoint("TOPLEFT",boardLayout and 302 or 168,-456); panel.footer:SetWidth(boardLayout and 326 or 460)
    panel.search:SetWidth(boardLayout and 155 or 220)
    panel.option:ClearAllPoints(); panel.option:SetPoint("TOPLEFT",boardLayout and 168 or 234,-51)
    panel.sort:ClearAllPoints(); panel.sort:SetPoint("TOPLEFT",boardLayout and 283 or 350,-51)
    -- Seasons has no search/filter bar, so its list starts directly below the subtitle.
    local cardLayout=tab=="Achievements" or tab=="Seasons" or tab=="Activity"
    local rowsPerPage=cardLayout and CARD_ROWS or ROWS
    local rowStart=tab=="Seasons" and -51 or -83
    local rowStep=cardLayout and CARD_STEP or 52
    if panel.rowStart~=rowStart or panel.rowStep~=rowStep then
        for i,row in ipairs(panel.rows) do
            row:ClearAllPoints()
            row:SetSize(632,cardLayout and CARD_HEIGHT or 50)
            row:SetPoint("TOPLEFT",panel.body,"TOPLEFT",3,rowStart-(i-1)*rowStep)
        end
        panel.rowStart,panel.rowStep=rowStart,rowStep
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
        panel.body.heading:SetText(title)
        panel.body.sub:SetText(ns.network.restriction=="Outgoing addon messages disabled by realm"
            and "Find players in your zone or enter a character name to connect."
            or "Known participating characters only. Click a player to inspect their record.")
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
            records[#records+1]={name=(completed and completedIcon or "")..goal.name,description=ns.stats[goal.stat].label.." this season",right="+"..goal.points.." pts",bottom=ns.Format(goal.stat,value).." / "..ns.Format(goal.stat,goal.target),progress=value/goal.target,completed=completed,color=textColor,icon=goal.icon,card=goal}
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
        for _,entry in ipairs(recent) do local def=ns.byID[entry.id]; if def then records[#records+1]={name=def.name,description=entry.name,right="+"..def.points.." pts",bottom=dateText(entry.at),icon=def.icon,card=def,completed=true} end end
    end
    local pages=math.max(1,math.ceil(#records/rowsPerPage)); page=math.min(pages,math.max(1,page))
    panel.page:SetText(page.." / "..pages); panel.prev:SetEnabled(page>1); panel.next:SetEnabled(page<pages)
    panel.empty:SetShown(#records==0); panel.empty:SetText(tab=="Champions" and "Championships appear as participating players sync." or "No matching records yet.")
    for i,row in ipairs(panel.rows) do
        renderRow(row,i<=rowsPerPage and records[(page-1)*rowsPerPage+i] or nil)
    end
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
