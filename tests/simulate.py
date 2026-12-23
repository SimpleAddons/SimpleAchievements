from pathlib import Path
from lupa.lua51 import LuaRuntime
ROOT = Path(__file__).resolve().parents[1]
files=['Registry.lua','Core.lua','Tracking.lua','Network.lua','UI.lua']
def client(name, guid, old_catalog=False):
 l=LuaRuntime(); l.globals().test_name=name;l.globals().test_guid=guid
 l.execute('''
 ns={}; frames={}; UIParent={}; Minimap={GetWidth=function()return 140 end,GetHeight=function()return 140 end,GetCenter=function()return 100,100 end,GetEffectiveScale=function()return 1 end}; GetCursorPosition=function()return 173,100 end; GameTooltip={Hide=function()end}; UISpecialFrames={}; SlashCmdList={}; now=1797986400; tick=100; timers={}; sent={}; messageLog={}; Enum={TooltipDataType={Unit=1}}; STANDARD_TEXT_FONT='mock'
 GetServerTime=function()return now end; GetTime=function()return tick end; time=os.time; date=os.date; UnitGUID=function(unit)return unit=='player' and test_guid or nil end; GetUnitName=function()return test_name end; UnitName=GetUnitName; UnitClass=function()return 'Hunter','HUNTER' end; UnitFactionGroup=function()return 'Alliance' end; UnitLevel=function()return 30 end; GetNormalizedRealmName=function()return 'Realm' end; GetMoney=function()return 1100000 end; GetPVPLifetimeStats=function()return 120 end; IsInInstance=function()return false,'none' end; GetSubZoneText=function()return 'Trade District' end; GetGuildInfo=function()return 'Guild' end; IsInGuild=function()return true end; IsInGroup=function()return false end; IsInRaid=function()return false end; InCombatLockdown=function()return false end; GetInventoryItemQuality=function()return 3 end; C_Map={GetBestMapForUnit=function()return 1453 end}; C_SkillInfo={GetSkillLineInfoByID=function(id)return {rank=150} end}; C_QuestLog={GetAllCompletedQuestIDs=function()return {1,2,3,4,5,6,7,8,9,10} end}; UnitIsPVP=function()return true end; C_Spell={GetSpellName=function(id)return 'Spell'..id end}; LOOT_ITEM_SELF='You receive loot: %s.'; LOOT_ITEM_SELF_MULTIPLE='You receive loot: %sx%d.'; LOOT_ITEM_CREATED_SELF='You create: %s.'; LOOT_ITEM_CREATED_SELF_MULTIPLE='You create: %sx%d.'; C_Item={GetItemInfo=function(id)return 'Item','link',id==10 and 4 or 3 end}; C_ChatInfo={RegisterAddonMessagePrefix=function()return 0 end,IsAddonMessagePrefixRegistered=function()return true end,SendAddonMessage=function(p,m,r,t)sent[#sent+1]={prefix=p,msg=m,road=r,target=t};return 0 end}; C_Timer={After=function(d,fn)timers[#timers+1]=fn end,NewTicker=function()end}
 local m={};function m:SetScript(k,v)self.scripts[k]=v end;function m:SetPoint(...)self.point={...}end;function m:SetSize(w,h)self.w=w;self.h=h end;function m:SetText(t)self.text=t end;function m:GetText()return self.text or '' end;function m:SetShown(v)assert(type(v)=='boolean','shown must be boolean');self.shown=v end;function m:Show()self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self)end end;function m:Hide()self.shown=false end;function m:IsShown()return self.shown end;function m:CreateTexture()return CreateFrame('Texture')end;function m:CreateFontString()return CreateFrame('FontString')end;function m:RegisterEvent(e)self.events[e]=true end;function m:UnregisterEvent(e)self.events[e]=nil end;function m:HasFocus()return false end;function m:GetFrameLevel()return 1 end
 function CreateFrame(k,n,p) local f=setmetatable({kind=k,parent=p,scripts={},events={},shown=true}, {__index=function(_,key)return m[key] or (type(key)=="string" and key:match("^[A-Z]") and function()end or nil) end}); frames[#frames+1]=f;if n then _G[n]=f end;return f end
 function fire(e,...) for _,f in ipairs(frames)do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...)end end end
 function step()tick=tick+4;now=now+4;for _,f in ipairs(frames)do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,4) end end end
 function flush()local q=timers;timers={};for _,f in ipairs(q)do f()end end
 function click(text)for _,f in ipairs(frames)do if f.kind=='Button' and f.text==text and f.scripts.OnClick then f.scripts.OnClick(f);return end end;error('button not found '..text)end
 ''')
 for fn in files: l.execute('assert(loadstring(...))("SimpleAchievements",ns)',(ROOT / fn).read_text(encoding='utf8'))
 if old_catalog:
    l.execute('''local season=ns.SeasonID(); SimpleAchievementsDB={schema=1,stats={profit=100000,athsales=15},earned={profit_1={points=5,season=season,at=now},profit_10={points=10,season=season,at=now},athsales_10={points=5,season=season,at=now}},seasons={[season]={stats={profit=100000,athsales=15},points=20,completed=3,categories={economy=20}}},peers={old={catalog=1}},tracked={profit_100=true}}''')
 l.execute('fire("ADDON_LOADED","SimpleAchievements"); fire("PLAYER_ENTERING_WORLD",true,false); flush(); SlashCmdList.SIMPLEACHIEVEMENTS("")')
 return l
legacy=client('Legacy','Player-1-L',old_catalog=True)
legacy.execute('''assert(ns.db.schema==3 and ns.catalogVersion==3); assert(not ns.db.earned.profit_1 and not ns.db.earned.profit_10 and not ns.db.stats.profit and not ns.db.tracked.profit_100); assert(ns.db.earned.athsales_10 and ns.db.stats.athsales==15); local s=ns.CurrentSeason(); assert(s.categories.economy==5 and not s.stats.profit and not ns.db.peers.old); assert(ns.byID.categories_1.description=='Complete 1 full standard achievement category.' and ns.byID.guild_1.name=='Join a Guild'); print('Catalog migration and wording passed')''')
A=client('Alice','Player-1-A');B=client('Bob','Player-1-B')
A.execute('''assert(ns.db.stats.level==30 and ns.db.earned.level_30 and ns.db.earned.quests_10 and ns.db.stats.wealth==1100000,'retroactive'); assert(ns.db.earned.level_30.retro and not ns.db.earned.level_30.season,'retro awards exclude season'); print('retro passed'); click('Achievements'); click('Statistics'); click('Leaderboards'); click('Champions'); click('Seasons'); click('Activity'); click('Settings'); click('Overview'); print('tabs passed'); fire('PARTY_KILL',test_guid,'Creature-123'); fire('QUEST_TURNED_IN',11,100,10000); fire('CHAT_MSG_LOOT','You receive loot: |cffa335ee|Hitem:10|h[Item]|h|r.'); assert(ns.db.stats.kills==1 and ns.db.stats.turnins==1 and ns.db.stats.epicloot==1 and ns.db.earned.epicloot_1,'game events'); flush(); ns.Track('kills_10'); assert(ns.db.tracked.kills_10,'track'); ns.SetSharing(true); ns.Sync('Bob'); for i=1,8 do step() end; assert(#sent>=4,'sent packets')''')
B.execute('ns.SetSharing(true)')
for i in range(1,5):
 p=A.globals().sent[i]; assert len(p['msg'].encode())<=250; print('packet',i,len(p['msg'])); B.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Alice')
B.execute('''local ranking=ns.Rank(nil,'overall','Realm'); assert(#ranking==2,'known players'); local stat=ns.Rank(nil,'kills','Realm'); assert(#stat==2 and stat[1].profile.name=='Alice' and stat[1].value==1,'stat rank'); assert(ns.network.received==4,'received packets'); click('Leaderboards'); click('Champions'); ns.SetSharing(false); step(); assert(#sent==0,'privacy'); print('Full mock initialization, all eight UI tabs, retroactive awards, live event handling, tracking, two-client rank synchronization and privacy passed')''')
print('Achievement definitions',A.eval('#ns.definitions'))


B.execute('ns.SetSharing(true); ns.RequestProfile(ns.db.peers["Player-1-A:0"]); for i=1,3 do step() end; assert(#sent==1)')
request=B.globals().sent[1]; A.globals().fire('CHAT_MSG_ADDON',request['prefix'],request['msg'],request['road'],'Bob'); A.execute('for i=1,4 do step() end')
for i in (5,6):
 p=A.globals().sent[i]; B.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Alice')
B.execute('assert(ns.db.peers["Player-1-A:0"].earnedBits,"profile details"); assert(#ns.ProfileAchievementIDs(ns.db.peers["Player-1-A:0"])>0)')
C=client('Carol','Player-1-C'); C.execute('ns.SetSharing(true)')
for i in (2,1,2):
 p=A.globals().sent[i]; C.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Alice')
C.execute('assert(ns.db.peers["Player-1-A:0"].stats.kills==1,"out of order and duplicate"); local old=ns.network.rejected; fire("CHAT_MSG_ADDON","SimpleAchieve1","S|999|1|Player-9-X","WHISPER","Untrusted"); assert(ns.network.rejected==old+1,"malformed")')
B.execute('ns.Sync("Carol"); for i=1,10 do step() end')
C.execute('ns.db.peers={}')
for i in range(2,int(B.eval('#sent'))+1):
 p=B.globals().sent[i]; C.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Bob')
C.execute('assert(ns.db.peers["Player-1-A:0"] and not ns.db.peers["Player-1-A:0"].direct,"relay")')
A.execute('local id=ns.SeasonID(); ns.Increment("kills",1000); assert(ns.db.seasons[id].goals.season_kills); local life=ns.Summary().points; now=now+90*86400; ns.CurrentSeason(); assert(ns.SeasonID()>id and ns.db.seasons[id].closed and ns.Summary().points==life,"rollover"); assert(ns.CurrentSeason().points==0,"new season")')
print('On-demand profile validation, reordered and duplicate messages, malformed rejection, third-peer relay, repeatable seasonal goals, and season rollover passed')


secret=client('Secret','Player-1-Hidden')
secret.execute('''
local function earned(id) assert(ns.db.earned[id], 'missing hidden achievement: '..id) end
GetInventoryItemID=function() return nil end
GetNumLootItems=function() return 1 end
GetMoney=function() return 4242 end
fire('PLAYER_MONEY'); earned('exactchange_1')
GetMoney=function() return 0 end
fire('PLAYER_MONEY'); earned('broke_1')
fire('ZONE_CHANGED'); earned('barecity_1')
fire('PARTY_KILL',test_guid,'Creature-1'); earned('unarmedkills_1')
fire('UNIT_SPELLCAST_CHANNEL_START','player','Cast-1',7620); fire('LOOT_READY'); fire('LOOT_OPENED'); earned('barefish_1'); assert(ns.db.stats.fish==1)
fire('UNIT_SPELLCAST_CHANNEL_START','player','Cast-2',7620); fire('PLAYER_DEAD'); earned('fishdeaths_1'); earned('capitaldeaths_1'); assert(ns.db.fishingStreak==0)
fire('PLAYER_DEAD'); fire('PLAYER_DEAD'); earned('deathcluster_3')
fire('CHAT_MSG_LOOT','You receive loot: |cffa335ee|Hitem:10|h[Item]|h|r.'); earned('graveepic_1')
C_Item.GetItemInfo=function() return 'Junk','link',0 end
fire('CHAT_MSG_LOOT','You receive loot: |cff9d9d9d|Hitem:99|h[Junk]|h|rx50.'); earned('junkitems_50'); assert(ns.db.stats.junktypes==1)
local count=0;for _,def in ipairs(ns.definitions) do if def.hidden then count=count+1 end end; assert(count==25 and #ns.definitions==278)
print('Hidden event combinations and catalog count passed')
''')

secret.execute('''local button; for _,frame in ipairs(frames) do if frame.parent==Minimap and frame.kind=='Button' then button=frame break end end; assert(button and button.scripts.OnDragStart); button.scripts.OnDragStart(button); button.scripts.OnDragStop(button); assert(math.abs(ns.db.settings.minimapAngle)<.001 and button.point[4]>0); print('Minimap drag and saved position passed')''')
