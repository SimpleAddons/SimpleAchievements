from pathlib import Path
from lupa.lua51 import LuaRuntime
ROOT = Path(__file__).resolve().parents[1]
files=['Registry.lua','Artwork.lua','Core.lua','Tracking.lua','Network.lua','UI.lua']
def client(name, guid, old_catalog=False, default_sharing=False):
 l=LuaRuntime(); l.globals().test_name=name;l.globals().test_guid=guid
 l.execute('''
 ns={}; frames={}; UIParent={}; Minimap={GetWidth=function()return 140 end,GetHeight=function()return 140 end,GetCenter=function()return 100,100 end,GetEffectiveScale=function()return 1 end}; GetCursorPosition=function()return 173,100 end; GameTooltip={Hide=function()end}; UISpecialFrames={}; SlashCmdList={}; now=1797986400; tick=100; timers={}; sent={}; messageLog={}; Enum={TooltipDataType={Unit=1}}; STANDARD_TEXT_FONT='mock'
 GetServerTime=function()return now end; GetTime=function()return tick end; time=os.time; date=os.date; UnitGUID=function(unit)return unit=='player' and test_guid or nil end; GetUnitName=function()return test_name end; UnitName=GetUnitName; UnitClass=function()return 'Hunter','HUNTER' end; UnitFactionGroup=function()return 'Alliance' end; UnitLevel=function()return 30 end; GetNormalizedRealmName=function()return 'Realm' end; GetMoney=function()return 1100000 end; GetPVPLifetimeStats=function()return 120 end; IsInInstance=function()return false,'none' end; GetSubZoneText=function()return 'Trade District' end; GetGuildInfo=function()return 'Guild' end; IsInGuild=function()return true end; IsInGroup=function()return false end; IsInRaid=function()return false end; InCombatLockdown=function()return false end; GetInventoryItemQuality=function()return 3 end; C_Map={GetBestMapForUnit=function()return 1453 end}; C_SkillInfo={GetSkillLineInfoByID=function(id)return {rank=150} end}; C_QuestLog={GetAllCompletedQuestIDs=function()return {1,2,3,4,5,6,7,8,9,10} end}; UnitIsPVP=function()return true end; C_Spell={GetSpellName=function(id)return 'Spell'..id end}; LOOT_ITEM_SELF='You receive loot: %s.'; LOOT_ITEM_SELF_MULTIPLE='You receive loot: %sx%d.'; LOOT_ITEM_CREATED_SELF='You create: %s.'; LOOT_ITEM_CREATED_SELF_MULTIPLE='You create: %sx%d.'; C_Item={GetItemInfo=function(id)return 'Item','link',id==10 and 4 or 3 end}; C_ChatInfo={RegisterAddonMessagePrefix=function()return 0 end,IsAddonMessagePrefixRegistered=function()return true end,SendAddonMessage=function(p,m,r,t)sent[#sent+1]={prefix=p,msg=m,road=r,target=t};return 0 end}; C_Timer={After=function(d,fn)timers[#timers+1]=fn end,NewTicker=function()end}
 local m={};function m:SetScript(k,v)self.scripts[k]=v end;function m:SetPoint(...)self.point={...}end;function m:SetSize(w,h)self.w=w;self.h=h end;function m:SetWidth(w)self.w=w end;function m:GetWidth()return self.w end;function m:SetHeight(h)self.h=h end;function m:SetTexture(t)self.texture=t end;function m:SetDesaturated(v)self.desaturated=v end;function m:SetBackdropBorderColor(...)self.border={...}end;function m:SetAlpha(v)self.alpha=v end;function m:SetChecked(v)self.checked=v end;function m:GetChecked()return self.checked end;function m:SetText(t)self.text=t end;function m:GetText()return self.text or '' end;function m:SetShown(v)assert(type(v)=='boolean','shown must be boolean');self.shown=v end;function m:Show()self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self)end end;function m:Hide()self.shown=false end;function m:IsShown()return self.shown end;function m:CreateTexture()return CreateFrame('Texture')end;function m:CreateMaskTexture()return CreateFrame('MaskTexture')end;function m:AddMaskTexture(mask)self.mask=mask end;function m:CreateFontString()return CreateFrame('FontString')end;function m:RegisterEvent(e)self.events[e]=true end;function m:UnregisterEvent(e)self.events[e]=nil end;function m:HasFocus()return false end;function m:GetFrameLevel()return 1 end
 function CreateFrame(k,n,p) local f=setmetatable({kind=k,parent=p,scripts={},events={},shown=true}, {__index=function(_,key)return m[key] or (type(key)=="string" and key:match("^[A-Z]") and function()end or nil) end}); frames[#frames+1]=f;if n then _G[n]=f end;return f end
 function fire(e,...) for _,f in ipairs(frames)do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...)end end end
 function step()tick=tick+4;now=now+4;for _,f in ipairs(frames)do if f.scripts.OnUpdate then f.scripts.OnUpdate(f,4) end end end
 function flush()local q=timers;timers={};for _,f in ipairs(q)do f()end end
 function click(text)for _,f in ipairs(frames)do if f.kind=='Button' and f.text==text and f.scripts.OnClick then f.scripts.OnClick(f);return end end;error('button not found '..text)end
 ''')
 for fn in files: l.execute('assert(loadstring(...))("SimpleAchievements",ns)',(ROOT / fn).read_text(encoding='utf8'))
 if old_catalog==3:
    l.execute('''local season=ns.SeasonID(); SimpleAchievementsDB={schema=3,revision=7,stats={bosses=2},sets={bosses={['party:2747']=true,['raid:1084']=true}},earned={},seasons={[season]={stats={},points=0,completed=0,categories={}}},peers={old={catalog=3}},settings={share=false,autoSync=false,shareGuild=false,shareDetails=false}}''')
 elif old_catalog:
    l.execute('''local season=ns.SeasonID(); SimpleAchievementsDB={schema=1,stats={profit=100000,athsales=15},earned={profit_1={points=5,season=season,at=now},profit_10={points=10,season=season,at=now},athsales_10={points=5,season=season,at=now}},seasons={[season]={stats={profit=100000,athsales=15},points=20,completed=3,categories={economy=20}}},peers={old={catalog=1}},tracked={profit_100=true}}''')
 l.execute('fire("ADDON_LOADED","SimpleAchievements"); fire("PLAYER_ENTERING_WORLD",true,false); flush(); SlashCmdList.SIMPLEACHIEVEMENTS("")')
 if not default_sharing:
    l.execute('ns.SetSharing(false)')
 return l
legacy=client('Legacy','Player-1-L',old_catalog=True)
legacy.execute('''assert(ns.db.schema==4 and ns.catalogVersion==4); assert(not ns.db.earned.profit_1 and not ns.db.earned.profit_10 and not ns.db.stats.profit and not ns.db.tracked.profit_100); assert(ns.db.earned.athsales_10 and ns.db.stats.athsales==15); local s=ns.CurrentSeason(); assert(s.categories.economy==5 and not s.stats.profit and not ns.db.peers.old); assert(ns.byID.categories_1.description=='Complete 1 full standard achievement category.' and ns.byID.guild_1.name=='Join a Guild'); print('Catalog migration and wording passed')''')
A=client('Alice','Player-1-A');B=client('Bob','Player-1-B')
A.execute('''assert(ns.db.stats.level==30 and ns.db.earned.level_30 and ns.db.earned.quests_10 and ns.db.stats.wealth==1100000,'retroactive'); assert(ns.db.earned.level_30.retro and not ns.db.earned.level_30.season,'retro awards exclude season'); print('retro passed'); click('Achievements'); click('Statistics'); click('Leaderboards'); click('Champions'); click('Seasons'); click('Activity'); click('Settings'); click('Overview'); print('tabs passed'); fire('PARTY_KILL',test_guid,'Creature-123'); fire('QUEST_TURNED_IN',11,100,10000); fire('CHAT_MSG_LOOT','You receive loot: |cffa335ee|Hitem:10|h[Item]|h|r.'); assert(ns.db.stats.kills==1 and ns.db.stats.turnins==1 and ns.db.stats.epicloot==1 and ns.db.earned.epicloot_1,'game events'); flush(); ns.Track('kills_10'); assert(ns.db.tracked.kills_10,'track'); ns.SetSharing(true); ns.Sync('Bob'); for i=1,8 do step() end; assert(#sent>=4,'sent packets')''')
B.execute('ns.SetSharing(true)')
for i in range(1,5):
 p=A.globals().sent[i]; assert len(p['msg'].encode())<=250; print('packet',i,len(p['msg'])); B.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Alice')
B.execute('''local ranking=ns.Rank(nil,'overall','Realm'); assert(#ranking==2,'known players'); local stat=ns.Rank(nil,'kills','Realm'); assert(#stat==2 and stat[1].profile.name=='Alice' and stat[1].value==1,'stat rank'); assert(ns.network.received==4,'received packets'); click('Leaderboards'); click('Champions'); ns.SetSharing(false); step(); assert(#sent==0,'privacy'); print('Full mock initialization, all eight UI tabs, retroactive awards, live event handling, tracking, two-client rank synchronization and privacy passed')''')
print('Achievement definitions',A.eval('#ns.definitions'))


B.execute('ns.SetSharing(true); ns.RequestProfile(ns.db.peers["Player-1-A:0"]); for i=1,3 do step() end; assert(#sent==1)')
request=B.globals().sent[1]; A.globals().fire('CHAT_MSG_ADDON',request['prefix'],request['msg'],request['road'],'Bob'); A.execute('for i=1,4 do step() end')
for i in (6,7):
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
local count=0;for _,def in ipairs(ns.definitions) do if def.hidden then count=count+1 end end; assert(count==26 and #ns.definitions==366)
print('Hidden event combinations and catalog count passed')
''')

secret.execute('''local button; for _,frame in ipairs(frames) do if frame.parent==Minimap and frame.kind=='Button' then button=frame break end end; assert(button and button.scripts.OnDragStart); button.scripts.OnDragStart(button); button.scripts.OnDragStop(button); assert(math.abs(ns.db.settings.minimapAngle)<.001 and button.point[4]>0); print('Minimap drag and saved position passed')''')

pve=client('Adventurer','Player-1-PVE')
pve.execute('''
local function earned(id) assert(ns.db.earned[id], 'missing PvE achievement: '..id) end
fire('PARTY_KILL','Player-1-Other','Creature-0-1-0-2-448-000001'); assert(not ns.db.earned.hunt448_1)
fire('PARTY_KILL',test_guid,'Creature-0-1-0-2-448-000002'); earned('hunt448_1')
local score=ns.CurrentSeason().points
fire('PARTY_KILL',test_guid,'Creature-0-1-0-2-448-000002'); assert(ns.CurrentSeason().points==score)
UnitGUID=function(unit) return unit=='player' and test_guid or unit=='party1' and 'Player-1-Friend' or unit=='pet' and 'Pet-1-MyPet' or nil end
IsInGroup=function()return true end; GetNumSubgroupMembers=function()return 1 end
UnitInRange=function()return false end
fire('PARTY_KILL','Player-1-Friend','Creature-0-1-0-2-412-000001'); assert(not ns.db.earned.hunt412_1)
UnitInRange=function()return true end
fire('PARTY_KILL','Player-1-Friend','Creature-0-1-0-2-412-000001'); earned('hunt412_1'); assert(ns.db.stats.kills==2)
fire('PARTY_KILL','Pet-1-MyPet','Creature-0-1-0-2-522-000001'); earned('hunt522_1')
local kind='raid'; IsInInstance=function()return true,kind end
fire('ENCOUNTER_END',1084,'Onyxia',0,40,0); assert(not ns.db.earned.encounter1084_1)
fire('ENCOUNTER_END',1084,'Onyxia',0,40,1); earned('encounter1084_1')
score=ns.CurrentSeason().points
fire('BOSS_KILL',1084,'Onyxia'); assert(ns.CurrentSeason().points==score and ns.db.stats.raidboss==1)
fire('BOSS_KILL',3488,'Umbrinoth'); earned('encounter3488_1'); assert(ns.byID.encounter3488_1.hidden)
kind='party'; fire('BOSS_KILL',2747,'Edwin VanCleef'); earned('encounter2747_1')
print('Named outdoor and group kills, pet kills, successful encounters and deduplication passed')
''')
migrated=client('Veteran','Player-1-Veteran',old_catalog=3)
migrated.execute('''assert(ns.db.earned.encounter2747_1.retro and ns.db.earned.encounter1084_1.retro and not ns.db.earned.encounter2747_1.season and not ns.db.earned.encounter1084_1.season and not ns.CurrentSeason().stats.encounter2747 and not ns.CurrentSeason().stats.encounter1084 and not ns.db.peers.old); print('Historical named encounters and catalog migration passed')''')



cards=client('Collector','Player-1-Cards')
cards.execute('''
local seen={}
for _,def in ipairs(ns.definitions) do
    assert(def.icon and not seen[def.icon:lower()], "art must be unique: "..def.id)
    seen[def.icon:lower()]=true
end
for _,goal in ipairs(ns.seasonGoals) do
    assert(goal.icon and not seen[goal.icon:lower()], "season artwork must be unique: "..goal.id)
    seen[goal.icon:lower()]=true
end
local styles={{'level_10','Bronze'},{'hunt448_1','Silver'},{'encounter3337_1','Gold'},{'encounter1084_1','Platinum'},{'kills_100000','Legendary'},{'categories_1','Feat of Strength'},{'barefish_1','Hidden'}}
for _,style in ipairs(styles) do assert(ns.CardRarity(ns.byID[style[1]]).name==style[2]) end
local panel=SimpleAchievementsPanel
click('Achievements')
local earned=panel.rows[1]; local locked=panel.rows[4]
assert(earned.card.active and earned.card.unlocked and not earned.card.picture.desaturated and not earned.icon:IsShown())
assert(locked.card.active and not locked.card.unlocked and locked.card.picture.desaturated)
assert(earned.card.picture.texture:find(ns.byID.level_10.icon,1,true))
assert(locked.card.picture.texture:find(ns.byID.level_40.icon,1,true))
assert(earned.border[1]~=locked.border[1] or earned.border[2]~=locked.border[2])
assert(panel.rows[1].h==56 and panel.rows[2].point[5]==panel.rows[1].point[5]-61 and not panel.rows[7]:IsShown())
panel.next.scripts.OnClick(panel.next); assert(panel.rows[1].def.id=='mounts_1')
panel.prev.scripts.OnClick(panel.prev); assert(panel.rows[1].def.id=='level_10')
click('Statistics'); assert(not panel.rows[1].card.active and panel.rows[1].icon:IsShown() and panel.rows[1].h==50 and panel.rows[7]:IsShown())
click('Seasons'); assert(panel.rows[2].card.active and panel.rows[2].card.picture.desaturated)
click('Settings'); ns.db.settings.duration=3
for i=1,20 do step() end
local total=ns.Summary().points
for _,style in ipairs(styles) do
    panel.settings.preview.scripts.OnClick(panel.settings.preview)
    local popup=SimpleAchievementsToast
    assert(popup:IsShown() and popup.card.rarity.name==style[2] and not popup.card.picture.desaturated)
    if style[2]=='Hidden' then assert(popup.name:GetText()=='Hidden Achievement') end
    step()
end
assert(ns.Summary().points==total)
print('All 376 unique artwork assignments, locked and earned cards, row reuse, seasonal cards, seven popup rarity previews, and no preview awards passed')
''')



# Forever can expose blank realm strings even when GUIDs contain a valid realm.
sender=client('Danny Demeato','Player-6933-ABCDEF')
receiver=client('Scruffy City','Player-6933-AABBCC')
sender.execute('GetNormalizedRealmName=function()return "" end; GetRealmName=function()return "" end; ns.SetSharing(true); assert(ns.Identity().realm=="Realm-6933"); ns.Sync("Scruffy City"); for i=1,8 do step() end; assert(#sent==5)')
receiver.execute('GetNormalizedRealmName=function()return "" end; GetRealmName=function()return "" end; ns.SetSharing(true); assert(not ns.db.settings.autoSync)')
for i in range(1,6):
 p=sender.globals().sent[i]; payload=p['msg']
 if payload.startswith('S|'):
  fields=payload.split('|'); fields[8]=''; payload='|'.join(fields)
 receiver.globals().fire('CHAT_MSG_ADDON',p['prefix'],payload,p['road'],'Danny Demeato-Realm')
receiver.execute('assert(#ns.Rank(nil,"overall","Realm")==2 and ns.db.peers["Player-6933-ABCDEF:0"].direct); for i=1,8 do step() end; assert(#sent==4)')
for i in range(1,5):
 p=receiver.globals().sent[i]; sender.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Scruffy City-Realm')
sender.execute('assert(#ns.Rank(nil,"overall","Realm")==2); for i=1,8 do step() end; assert(#sent==5,"no response loop")')
receiver.execute('sent={}; ns.db.settings.channel=true; IsInGroup=function()return true end; ns.Sync(); for i=1,8 do step() end; assert(#sent>=4 and sent[1].road=="PARTY")')
receiver.execute('sent={}; for _,p in pairs(ns.db.peers) do p.whisperAt=nil; p.whisperSender=nil end; C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return true end; ns.Sync(); for i=1,8 do step() end; assert(#sent==0 and ns.network.status=="No direct peers connected yet")')
receiver.execute('C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return false end; C_ChatInfo.InChatMessagingLockdown=function()return true end; ns.Sync(); step(); assert(ns.network.status=="Game messaging temporarily locked" and #sent==0); C_ChatInfo.InChatMessagingLockdown=function()return false end; step(); assert(ns.network.status=="Ready")')
receiver.execute('C_ChatInfo.SendAddonMessage=function()return 12 end; ns.Sync("Offline"); step(); assert(ns.network.status=="Peer offline (WHISPER)")')
print('Blank realm identifiers, two-way manual sync, no reply loop, supported group routing, game restrictions and send errors passed')

left=client('Direct Left','Player-6933-111111')
right=client('Direct Right','Player-6933-222222')
for client_instance in (left,right):
 client_instance.execute('C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return true end; ns.SetSharing(true); ns.Sync(nil,true); step(); assert(#sent==0)')
left.execute('ns.Sync("Direct Right"); for i=1,8 do step() end; assert(#sent==5 and ns.network.status=="Awaiting peer reply")')
for i in range(1,6):
 p=left.globals().sent[i]; assert p['road']=='WHISPER'; right.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Direct Left-Realm')
right.execute('assert(#ns.Rank(nil,"overall","Realm")==2 and ns.db.peers["Player-6933-111111:0"].whisperAt); for i=1,8 do step() end; assert(#sent==4)')
for i in range(1,5):
 p=right.globals().sent[i]; assert p['road']=='WHISPER'; left.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Direct Right-Realm')
left.execute('assert(#ns.Rank(nil,"overall","Realm")==2 and ns.db.peers["Player-6933-222222:0"].whisperAt); sent={}; ns.Sync(nil,true); for i=1,10 do step() end; assert(#sent>=5 and sent[1].road=="WHISPER" and sent[1].target=="Direct Right-Realm")')
left.execute('sent={}; C_ChatInfo.SendAddonMessage=function()return 11 end; ns.Sync("Direct Right"); for i=1,10 do step() end; assert(#sent==0 and not ns.db.peers["Player-6933-222222:0"].whisperAt and ns.network.status=="Game messaging restricted (WHISPER)")')
print('Restricted-realm manual peer exchange, reply, rotating confirmed peer sync and refusal handling passed')

discoverer=client('Explorer One','Player-6933-ABC001')
discovered=client('Explorer Two','Player-6933-ABC002')
discoverer.execute('''
C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return true end
GetUnitName=function(unit) return unit=="player" and test_name or unit=="nameplate1" and "Explorer Two" end
UnitName=GetUnitName
UnitGUID=function(unit) return unit=="player" and test_guid or unit=="nameplate1" and "Player-6933-ABC002" end
C_FriendList={SendWho=function()error("Automatic discovery must never call SendWho") end}
ns.SetSharing(true); ns.db.settings.autoSync=true
for i=1,12 do step() end
assert(#sent==1 and sent[1].target=="Explorer Two" and sent[1].msg:sub(1,2)=="H|")
assert(ns.network.discoverySent==1 and ns.db.discoveryAttempts.explorertwo)
for i=1,12 do step() end; assert(#sent==1,"no repeated discovery")
''')
discovered.execute('C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return true end; ns.SetSharing(true)')
p=discoverer.globals().sent[1]; discovered.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Explorer One-Realm')
discovered.execute('for i=1,8 do step() end; assert(#sent==5 and sent[5].msg:sub(1,2)=="R|")')
for i in range(1,6):
 p=discovered.globals().sent[i]; discoverer.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Explorer Two-Realm')
discoverer.execute('assert(#ns.Rank(nil,"overall","Realm")==2); for i=1,8 do step() end; assert(#sent==5)')
for i in range(2,6):
 p=discoverer.globals().sent[i]; discovered.globals().fire('CHAT_MSG_ADDON',p['prefix'],p['msg'],p['road'],'Explorer One-Realm')
discovered.execute('assert(#ns.Rank(nil,"overall","Realm")==2); for i=1,8 do step() end; assert(#sent==5,"no response loop")')
print('Automatic discovery of a previously unknown nearby player and two-way leaderboard exchange passed')

who=client('Zone Searcher','Player-6933-ABC003')
who.execute('''
C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return true end
GetRealZoneText=function()return "Elwynn Forest" end
local found={{fullName=test_name,area="Elwynn Forest"},{fullName="Unknown Hero",area="Elwynn Forest"},{fullName="Other Zone",area="Duskwood"},{fullName="Another Hero",area="Elwynn Forest"}}
whoQueries=0; whoMode=false
C_FriendList={SendWho=function(query)assert(query=='z-"Elwynn Forest"'); whoQueries=whoQueries+1 end,
 SetWhoToUi=function(enabled)whoMode=enabled end,GetNumWhoResults=function()return #found end,GetWhoInfo=function(i)return found[i] end}
ns.SetSharing(true); assert(not ns.db.settings.autoSync)
click("Leaderboards"); click("Find players"); assert(whoQueries==1 and whoMode)
fire("WHO_LIST_UPDATE"); assert(not whoMode)
step(); assert(#sent==1 and sent[1].target=="Unknown Hero" and sent[1].msg:sub(1,2)=="H|")
for i=1,8 do step() end
assert(#sent==2 and sent[2].target=="Another Hero" and whoQueries==1)
for i=1,15 do step() end; assert(#sent==2 and whoQueries==1)
''')
print('Player-clicked Who search, stranger discovery, pacing and excluded other-zone/self matches passed')

roster=client('Roster Explorer','Player-6933-ABC004')
roster.execute('''
C_ChatInfo.AreOutgoingAddonChatMessagesRestricted=function()return true end
C_FriendList={GetNumFriends=function()return 3 end,GetFriendInfoByIndex=function(i)
 return ({ {name="Offline Friend",guid="Player-6933-10",connected=false},
 {name="Online Friend",guid="Player-6933-11",connected=true},{name="Ignored Friend",guid="Player-6933-12",connected=true} })[i]
end,IsIgnored=function(name)return name=="Ignored Friend" end}
IsInGuild=function()return true end
GetNumGuildMembers=function()return 1 end
GetGuildRosterInfo=function()return "Guild Member","Rank",1,30,"Hunter","Zone","","",true,0,"HUNTER",0,0,false,false,0,"Player-6933-13" end
IsInGroup=function()return true end; GetNumSubgroupMembers=function()return 1 end
UnitGUID=function(unit)return unit=="player" and test_guid or unit=="party1" and "Player-6933-14" end
GetUnitName=function(unit)return unit=="player" and test_name or unit=="party1" and "Party Member" end
UnitName=GetUnitName
ns.SetSharing(true); ns.db.settings.autoSync=true
for i=1,28 do step() end
assert(#sent==3 and sent[1].target=="Party Member" and sent[2].target=="Online Friend" and sent[3].target=="Guild Member")
ns.db.settings.autoSync=false; for i=1,20 do step() end; assert(#sent==3)
''')
print('Automatic party, online friend and guild discovery, ignored/offline exclusion and opt-out passed')

fresh=client('New Adventurer','Player-6933-ABC005',default_sharing=True)
fresh.execute('''
assert(ns.db.settings.share and ns.db.settings.autoSync and ns.db.settings.shareGuild and ns.db.settings.shareDetails)
local panel,tracker=SimpleAchievementsPanel,SimpleAchievementsTracker
assert(panel.overview:IsShown() and tracker.h==48 and not tracker.bodyPaper:IsShown()); assert(panel.headerRankIcon.mask.texture:find("RankMask") and panel.overview.heroIcon.mask.texture:find("RankMask")); assert(panel.overview.points.point[2]==531 and panel.overview.rank.point[2]==531 and panel.overview.season.point[2]==531)
click("Settings")
for _,key in ipairs({"share","autoSync","shareGuild","shareDetails"}) do assert(panel.settings.checks[key]:GetChecked()) end
click("Achievements"); assert(panel.rows[1].progress.h==8 and panel.rows[1].action.point[3]==-23); SlashCmdList.SIMPLEACHIEVEMENTS(""); assert(not panel:IsShown())
SlashCmdList.SIMPLEACHIEVEMENTS(""); assert(panel:IsShown() and panel.overview:IsShown())
ns.Track("kills_10"); ns.Refresh(); assert(tracker.h==108 and tracker.bodyPaper:IsShown() and tracker.rows[1]:IsShown())
tracker.collapse.scripts.OnClick(tracker.collapse); assert(tracker.h==48 and not tracker.bodyPaper:IsShown() and not tracker.rows[1]:IsShown())
click("Achievements"); tracker.open.scripts.OnClick(tracker.open); assert(panel.overview:IsShown())
click("Settings"); panel.settings.checks.share:SetChecked(false)
panel.settings.checks.share.scripts.OnClick(panel.settings.checks.share)
assert(not ns.db.settings.share and not ns.db.settings.autoSync)
for i=1,20 do step() end; assert(#sent==0)
''')
old_preferences=client('Private Adventurer','Player-6933-ABC006',old_catalog=3,default_sharing=True)
old_preferences.execute('assert(not ns.db.settings.share and not ns.db.settings.autoSync and not ns.db.settings.shareGuild and not ns.db.settings.shareDetails)')
print('Overview opening, scroll tracker expansion and collapse, default sharing and preserved opt-out passed')
