local _, ns = ...
ns.schema = 4
ns.catalogVersion = 4
ns.categories = {
    {"general", "General", "INV_Misc_Book_09", "Legend of Azeroth"},
    {"combat", "Combat", "INV_Sword_04", "The Slayer"},
    {"explore", "Exploration", "INV_Misc_Map_01", "The Explorer"},
    {"quests", "Quests", "INV_Misc_Book_07", "The Adventurer"},
    {"dungeons", "Dungeons & Raids", "INV_Misc_Key_14", "The Conqueror"},
    {"pvp", "PvP", "INV_BannerPVP_02", "The Warlord"},
    {"professions", "Professions", "INV_Misc_Note_01", "The Artisan"},
    {"gathering", "Gathering", "INV_Misc_Herb_16", "The Harvester"},
    {"fishing", "Fishing", "Trade_Fishing", "The Angler"},
    {"economy", "Wealth & Economy", "INV_Misc_Coin_01", "The Mogul"},
    {"collection", "Loot & Collections", "INV_Misc_Bag_10", "The Collector"},
    {"social", "Social", "INV_Misc_GroupNeedMore", "The Ally"},
    {"misc", "Miscellaneous", "INV_Misc_Bone_01", "The Unfortunate"},
    {"feats", "Feats of Strength", "INV_Crown_01", "The Immortal"},
}
ns.categoryByID, ns.definitions, ns.byID, ns.byStat, ns.stats, ns.statOrder = {}, {}, {}, {}, {}, {}
ns.tiers = { [5]={"Bronze",.77,.51,.28}, [10]={"Silver",.78,.82,.89}, [25]={"Gold",1,.77,.25},
    [50]={"Platinum",.52,.88,.98}, [100]={"Legendary",1,.49,.16} }
ns.prestigeRanks={
    {name="Recruit",points=0,icon="INV_Shield_04",color={.77,.82,.87}},
    {name="Adventurer",points=250,icon="INV_Misc_Map_01",color={.55,.86,.55}},
    {name="Veteran",points=500,icon="INV_Shield_05",color={.46,.73,.99}},
    {name="Elite",points=1000,icon="INV_Sword_04",color={.72,.52,.98}},
    {name="Master",points=2000,icon="INV_Misc_Gem_01",color={1,.78,.36}},
    {name="Champion",points=3000,icon="INV_BannerPVP_02",color={1,.62,.28}},
    {name="Legendary",points=4000,icon="INV_Crown_01",color={1,.48,.20}},
    {name="Immortal",points=5000,icon="INV_Misc_Gem_Diamond_02",color={.98,.88,.56}},
}
function ns.Prestige(points)
    points=math.max(0,points or 0)
    local index=1
    for i,rank in ipairs(ns.prestigeRanks) do
        if points<rank.points then break end
        index=i
    end
    local rank,nextRank=ns.prestigeRanks[index],ns.prestigeRanks[index+1]
    local progress=nextRank and (points-rank.points)/(nextRank.points-rank.points) or 1
    return rank,nextRank,progress
end
for i, category in ipairs(ns.categories) do category.index=i; category.total=0; category.points=0; ns.categoryByID[category[1]]=category end

function ns.Stat(id, label, category, format, retro)
    local stat = { id=id, label=label, category=category, format=format, retro=retro == true }
    ns.stats[id]=stat; ns.statOrder[#ns.statOrder+1]=stat
end

local function series(category, stat, milestones, names, description, points, options)
    local group=ns.categoryByID[category]
    for i, target in ipairs(milestones) do
        local id=stat.."_"..target
        local wording=type(description)=="table" and description[target==1 and 1 or 2] or description
        local def={id=id, name=names[i], description=wording:format(target), category=category,
            stat=stat, target=target, points=points and points[i] or ({5,10,25,50,100,100})[i],
            icon=options and options.icon or group[3], hidden=options and options.hidden or false,
            feat=category=="feats", retro=ns.stats[stat].retro}
        assert(not ns.byID[id], "Duplicate achievement "..id)
        ns.definitions[#ns.definitions+1]=def; ns.byID[id]=def
        ns.byStat[stat]=ns.byStat[stat] or {}; table.insert(ns.byStat[stat],def)
        if not def.feat then group.total=group.total+1 end
        group.points=group.points+def.points
    end
end

ns.Stat("level","Highest level","general",nil,true)
series("general","level",{10,20,30,40,50,60},{"The Journey Begins","A Name Worth Knowing","Rising Hero","Adventurer of Renown","Azeroth's Veteran","Journey's Summit"},"Reach level %d.",{5,5,10,10,25,50})
ns.Stat("mounts","Mounts collected","general",nil,true)
series("general","mounts",{1,3,5,10},{"Saddle Up","Stable Hand","Riding in Style","The Grand Stable"},{"Collect %d mount.","Collect %d mounts."})
ns.Stat("riding","Riding skill","general",nil,true)
series("general","riding",{75,150},{"A Rider's Tale","Master of the Reins"},"Reach %d riding skill.",{10,25})
ns.Stat("exalted","Exalted factions","general",nil,true)
series("general","exalted",{1,3,5,10},{"Honorary Ally","Diplomat","Ambassador","Azeroth's Envoy"},{"Reach Exalted with %d faction.","Reach Exalted with %d factions."})
ns.Stat("playhours","Tracked hours online","general")
series("general","playhours",{10,50,100,250,500},{"Settling In","Adventuring Spirit","Dedicated Adventurer","A World of Memories","A Life in Azeroth"},"Spend %d hours logged in.")

ns.Stat("kills","Personal enemy kills","combat")
series("combat","kills",{10,100,1000,10000,50000,100000},{"A Blade Unbloodied","First Blood","A Thousand Cuts","The Long Grind","Relentless","The Executioner"},"Record %d personal or pet killing blows on enemies.",{5,5,10,25,50,100})
ns.Stat("elites","Elite enemies killed","combat")
series("combat","elites",{10,50,100,500},{"Against the Odds","Elite Hunter","A Formidable Foe","Giant Slayer"},"Defeat %d elite enemies.")
ns.Stat("rares","Rare enemies killed","combat")
series("combat","rares",{1,10,50,100},{"Lucky Encounter","Rare Hunter","One of a Kind","Master Tracker"},{"Defeat %d rare enemy.","Defeat %d rare enemies."})
ns.Stat("creaturetypes","Creature types defeated","combat")
series("combat","creaturetypes",{3,5,8},{"Diverse Foes","Azeroth's Bestiary","Master of the Hunt"},"Defeat enemies of %d different creature types.",{5,10,25})
ns.Stat("killstreak","Best enemy kill streak","combat")
series("combat","killstreak",{25,100,250,500},{"Unbroken","Steel Resolve","The Last One Standing","Untouchable"},"Record %d personal enemy kills without dying.")

ns.Stat("zones","Unique maps visited","explore")
series("explore","zones",{5,10,20,35,50},{"The Open Road","Wanderer","Cartographer","Across the Continents","World Traveler"},"Visit %d different outdoor maps.")
ns.Stat("locations","Unique locations visited","explore")
series("explore","locations",{10,25,50,100,200,400},{"Off the Beaten Path","Wandering Soul","Trailblazer","Far and Wide","Explorer's Legacy","The World is Yours"},"Discover %d distinct named locations while adventuring.",{5,5,10,25,50,100})
ns.Stat("capitals","Faction cities visited","explore")
series("explore","capitals",{1,2,3},{"City Lights","Roads of Civilization","Citizen of the World"},{"Visit %d major faction city.","Visit %d different major faction cities."},{5,10,25})

ns.Stat("quests","Unique quests completed","quests",nil,true)
series("quests","quests",{10,50,100,250,500,1000,2000},{"Helping Hand","Local Hero","Quest Seeker","A Story to Tell","The Adventurer","Loremaster's Path","An Epic Chronicle"},"Complete %d different quests.",{5,5,10,10,25,50,100})
ns.Stat("turnins","Quests turned in","quests")
series("quests","turnins",{25,100,500,1000},{"Always a Task","The Questing Life","Mission Accomplished","Unending Journey"},"Turn in %d quests.")

ns.Stat("dungeonboss","Dungeon boss victories","dungeons")
series("dungeons","dungeonboss",{1,10,25,50,100,500,1000},{"Into the Depths","Dungeon Delver","Boss Breaker","Deep Explorer","Dungeon Vanguard","The Conqueror","Dungeon Legend"},{"Defeat %d dungeon boss.","Defeat %d dungeon bosses."},{5,5,10,10,25,50,100})
ns.Stat("raidboss","Raid boss victories","dungeons")
series("dungeons","raidboss",{1,10,25,50,100},{"Stepping into Legend","Raid Ready","Raid Veteran","Titan Breaker","Raid Champion"},{"Defeat %d raid boss.","Defeat %d raid bosses."})
ns.Stat("bosses","Unique dungeon and raid bosses","dungeons")
series("dungeons","bosses",{5,10,25,50,75},{"The Boss List","Many Foes","Conquest Record","A Formidable Collection","No Boss Left Behind"},"Defeat %d different dungeon or raid bosses.")

ns.Stat("hk","Lifetime honorable kills","pvp",nil,true)
series("pvp","hk",{10,100,1000,10000,50000},{"For the Faction","Honorable Service","The Warlord's Path","Battle Hardened","Immortal Warrior"},"Earn %d honorable kills.")
ns.Stat("pvpkills","World PvP killing blows","pvp")
series("pvp","pvpkills",{1,10,100,500,1000},{"First Duel of Fate","World Warrior","Enemy of the Faction","Azeroth's Menace","World PvP Legend"},{"Land %d personal killing blow in world PvP.","Land %d personal killing blows in world PvP."})
ns.Stat("pvpstreak","Best world PvP streak","pvp")
series("pvp","pvpstreak",{3,5,10,25},{"Triple Threat","On a Roll","Unstoppable Force","The One They Fear"},"Score %d world PvP killing blows without dying.")
ns.Stat("pvpclasses","Opposing player classes defeated","pvp")
series("pvp","pvpclasses",{3,5,8},{"Battlefield Variety","Class Dismissed","Master of Matchups"},"Defeat players of %d different confirmed classes in world PvP.",{5,10,25})
ns.Stat("bgwins","Battleground wins","pvp")
series("pvp","bgwins",{1,5,10,25,50,100,1000},{"Victorious","Battlefield Regular","Victory March","Field Commander","Banner Raiser","Champion of War","The Grand Marshal"},{"Win %d battleground.","Win %d battlegrounds."},{5,5,10,10,25,50,100})
ns.Stat("bgs","Battlegrounds completed","pvp")
series("pvp","bgs",{10,50,100,250},{"To Battle!","Battlefield Veteran","Warfront Regular","Campaign Veteran"},"Complete %d battlegrounds.")

ns.professions={{171,"Alchemy","INV_Potion_02"},{164,"Blacksmithing","Trade_BlackSmithing"},
    {333,"Enchanting","Trade_Engraving"},{202,"Engineering","Trade_Engineering"},{165,"Leatherworking","INV_Misc_ArmorKit_17"},
    {197,"Tailoring","Trade_Tailoring"},{185,"Cooking","INV_Misc_Food_15"},{129,"First Aid","Spell_Holy_SealOfSacrifice"},
    {182,"Herbalism","Trade_Herbalism"},{186,"Mining","Trade_Mining"},{393,"Skinning","INV_Misc_Pelt_Wolf_01"},{356,"Fishing","Trade_Fishing"}}
for _, profession in ipairs(ns.professions) do
    local id,name,icon=unpack(profession)
    local category=(id==356 and "fishing") or ((id==182 or id==186 or id==393) and "gathering") or "professions"
    local stat="skill"..id
    ns.Stat(stat,name.." skill",category,nil,true)
    series(category,stat,{75,150,225,300},{name.." Apprentice",name.." Journeyman",name.." Expert",name.." Artisan"},
        "Reach %d "..name.." skill.",{5,10,10,25},{icon=icon})
end
ns.Stat("crafts","Items crafted","professions")
series("professions","crafts",{10,100,1000,10000},{"Handmade","Craftsperson","Master Manufacturer","The Artisan"},"Craft %d items.")
for _, data in ipairs({{"herbs","Herbalism harvests","Gather herbs %d times.","The Green Thumb","Herbalist","Master Herbalist","Botanist of Legend"},
    {"mining","Mining harvests","Mine ore %d times.","Strike the Earth","Prospector","Master Prospector","Ore Baron"},
    {"skinning","Creatures skinned","Skin %d creatures.","Tanner's Touch","The Butcher","Master Skinner","Hidebound Legend"}}) do
    ns.Stat(data[1],data[2],"gathering")
    series("gathering",data[1],{25,100,1000,10000},{data[4],data[5],data[6],data[7]},data[3])
end
ns.Stat("fish","Fishing catches","fishing")
series("fishing","fish",{10,100,500,1000,10000,50000},{"A Line in the Water","Gone Fishing","Hooked","The Reel Deal","Just One More Cast","The Angler"},"Make %d successful fishing catches.",{5,5,10,25,50,100})
ns.Stat("fishzones","Fishing locations","fishing")
series("fishing","fishzones",{3,10,25,40},{"New Waters","Coastal Caster","Azeroth's Waters","World Angler"},"Record catches in %d different outdoor maps.")

ns.Stat("wealth","Peak gold balance","economy","gold",true)
series("economy","wealth",{1,10,50,100,500,1000,10000},{"Pocket Change","A Copper Saved","Comfortable","Filthy Rich","A Golden Future","The Tycoon","Gold Hoarder"},"Hold at least %d gold at one time.",{5,5,10,10,25,50,100})
ns.Stat("athsales","Auction sales recorded","economy")
series("economy","athsales",{10,100,1000,10000},{"Open for Business","Merchant","Auction Regular","Market Magnate"},"Record %d successful auction sale invoices.")
ns.Stat("auctiongold","Net auction sale gold","economy","gold")
series("economy","auctiongold",{10,100,1000,10000},{"Market Debut","Gold Rush","The Merchant","Azeroth's Broker"},"Receive %d gold in auction sale proceeds after deposit adjustments.")
ns.Stat("questgold","Quest reward gold","economy","gold")
series("economy","questgold",{10,100,500,1000},{"Honest Work","Reward Collector","Quest Fortune","Earned Every Coin"},"Earn %d gold in quest rewards.")

ns.Stat("rareloot","Rare items looted","collection")
series("collection","rareloot",{1,10,25,100,500},{"Something Blue","A Bit of Luck","Rare Collector","Treasure Hunter","Blue Rhapsody"},{"Loot %d rare-quality item.","Loot %d rare-quality items."})
ns.Stat("epicloot","Epic items looted","collection")
series("collection","epicloot",{1,5,10,25,100},{"Against All Odds","Purple Haze","Epic Collector","Treasured Legacy","The Collector"},{"Loot %d epic-quality item.","Loot %d epic-quality items."})
ns.Stat("uniqueitems","Distinct items looted","collection")
series("collection","uniqueitems",{25,100,250,500,1000},{"A Growing Collection","Pack Rat","Museum Keeper","Collector of Curiosities","Living Archive"},"Loot %d different items.")
ns.Stat("rareequip","Best rare-or-better equipped slots","collection",nil,true)
series("collection","rareequip",{3,6,10},{"Dressed to Impress","Rare Wardrobe","A Hero's Attire"},"Wear rare-or-better gear in %d tracked equipment slots.",{5,10,25})
ns.Stat("epicequip","Best epic-or-better equipped slots","collection",nil,true)
series("collection","epicequip",{1,5,10},{"Epic Elegance","Purple Panoply","Legendary Look"},{"Wear epic-or-better gear in %d equipment slot.","Wear epic-or-better gear in %d equipment slots."},{5,10,50})

ns.Stat("guild","Guild membership","social",nil,true)
series("social","guild",{1},{"Join a Guild"},"Join a guild.",{5})
ns.Stat("groupboss","Group boss victories","social")
series("social","groupboss",{5,25,100,250},{"Strength in Numbers","United We Stand","Together We Triumph","Fellowship of Champions"},"Defeat %d dungeon or raid bosses while grouped.")
ns.Stat("guildboss","Boss victories with guildmates","social")
series("social","guildboss",{5,25,100},{"Guild Bond","Guild Vanguard","For the Guild"},"Defeat %d bosses with at least one confirmed guildmate.",{5,10,25})
ns.Stat("groupquests","Group quest turn-ins","social")
series("social","groupquests",{10,50,100},{"Shared Adventures","Companion's Path","Allied Aid"},"Turn in %d quests while in a group.",{5,10,25})

ns.Stat("deaths","Deaths recorded","misc")
series("misc","deaths",{1,10,50,100,500},{"A Minor Setback","Back to the Graveyard","Professional Corpse","Leroy Jenkins","Death's Regular"},{"Die once.","Die %d times."})
ns.Stat("deathzones","Death locations","misc")
series("misc","deathzones",{5,10,25},{"A Traveling Ghost","Graveyard Tour","Death Across Azeroth"},"Die in %d different maps.",{5,10,25})
series("misc","deathzones",{13},{"Lucky Thirteen"},"Die in %d different maps.",{10},{hidden=true})
series("misc","locations",{77},{"Secret Wanderer"},"Visit %d distinct named locations.",{10},{hidden=true})
series("misc","uniqueitems",{77},{"The Odd Collector"},"Loot %d different items.",{10},{hidden=true})
ns.Stat("categories","Completed standard categories","feats")
series("feats","categories",{1,3,6,10},{"Master of One","Versatile Legend","Many Paths, One Hero","Legend of Azeroth"},{"Complete %d full standard achievement category.","Complete %d full standard achievement categories."},{25,50,100,100})
ns.Stat("standard","Standard achievements earned","feats")
series("feats","standard",{25,50,100,150},{"The Dedicated","Completionist's Path","Living Legend","Beyond the Ordinary"},"Earn %d standard achievements.",{10,25,50,100})

-- Odd milestones are deliberately absent from the journal until earned.
local function secret(stat, target, name, description, points, icon)
    series("misc",stat,{target},{name},description,{points},{hidden=true,icon=icon})
end
local function secretStat(id,label)
    ns.Stat(id,label,"misc")
    ns.stats[id].hidden=true
end
secret("deaths",42,"The Answer Is Death","Die %d times.",10,"INV_Misc_Bone_01")
secret("fish",123,"The Codfather","Make %d successful fishing catches.",10,"Trade_Fishing")
secret("herbs",42,"Touch Grass (Literally)","Gather herbs %d times.",10,"INV_Misc_Herb_16")
secret("mining",66,"Rock Bottom","Mine ore %d times.",10,"INV_Pick_02")
secret("skinning",23,"A Very Specific Hobby","Skin %d creatures.",10,"INV_Misc_Pelt_Wolf_01")
secret("crafts",69,"Some Assembly Required","Craft %d items.",10,"INV_Misc_Gear_01")
secret("rareloot",13,"Feeling Blue","Loot %d rare-quality items.",10,"INV_Misc_Gem_01")
secret("playhours",42,"What Day Is It?","Spend %d hours logged in.",10,"INV_Misc_PocketWatch_01")
secretStat("capitaldeaths","Deaths in major cities")
secret("capitaldeaths",1,"Isn't This a Safe Zone?","Die in a major faction city.",10,"INV_Misc_Bone_01")
secretStat("deathcluster","Deaths in one map within five minutes")
secret("deathcluster",3,"This Is Fine","Die %d times in the same map within five minutes.",10,"Spell_Fire_Fire")
secretStat("fishdeaths","Deaths during fishing attempts")
secret("fishdeaths",1,"The Fish Won","Die during or immediately after a fishing attempt.",10,"INV_Misc_Fish_02")
secretStat("barefish","Fishing catches without chest, leg or foot gear")
secret("barefish",1,"Fishing in Your Underpants","Catch a fish with your chest, legs and feet slots empty.",10,"Trade_Fishing")
secretStat("fishstreak","Best catches between deaths")
secret("fishstreak",13,"One More Cast, I Swear","Make %d successful fishing catches without dying.",10,"Trade_Fishing")
secretStat("weakfoes","Level-one creatures defeated at level ten or higher")
secret("weakfoes",25,"Pick on Someone Your Own Size","Defeat %d level-one creatures while level 10 or higher.",10,"INV_Sword_04")
secretStat("unarmedkills","Personal kills with empty weapon slots")
secret("unarmedkills",1,"Hands Rated E for Everyone","Defeat an enemy with your main-hand and off-hand slots empty.",10,"INV_Gauntlets_06")
secretStat("junkitems","Poor-quality items looted")
secret("junkitems",50,"It's Not Junk, It's a Lifestyle","Loot %d poor-quality items.",10,"INV_Misc_Bag_10")
secretStat("junktypes","Distinct poor-quality items looted")
secret("junktypes",17,"Curator of Questionable Objects","Loot %d different poor-quality items.",10,"INV_Misc_Bag_10")
secretStat("graveepic","Epic items looted shortly after death")
secret("graveepic",1,"Well, That Was Worth It","Loot an epic item within ten minutes of dying in the same map.",25,"INV_Misc_Gem_Amethyst_01")
secretStat("exactchange","Exact change milestone")
secret("exactchange",1,"Exact Change, Please","Hold exactly 42 silver and 42 copper.",10,"INV_Misc_Coin_01")
secretStat("broke","Empty purse after owning gold")
secret("broke",1,"Financially Irresponsible","Reach zero copper after having at least one gold.",10,"INV_Misc_Coin_02")
secretStat("barecity","Major cities visited without chest, leg or foot gear")
secret("barecity",1,"Dress Code? Never Heard of It","Visit a major faction city with your chest, legs and feet slots empty.",10,"INV_Misc_Map_01")
secretStat("travelrush","Distinct outdoor maps visited within ten minutes")
secret("travelrush",5,"Are We There Yet?","Visit %d outdoor maps within ten minutes.",10,"INV_Misc_Map_01")

-- Specific PvE milestones use NPC IDs for outdoor enemies and DungeonEncounter
-- IDs for group encounters. The latter are from the Forever 1.60.1.71542
-- DungeonEncounter table (https://wago.tools/db2/DungeonEncounter).
ns.namedCreatures, ns.namedEncounters, ns.namedEncounterNames = {}, {}, {}
local function namedMilestone(category, stat, achievement, target, place, points, icon, hidden)
    ns.Stat(stat,target,category)
    ns.stats[stat].hidden=true
    local verb=target:match(" encounter$") and "Complete " or "Defeat "
    series(category,stat,{1},{achievement},verb..target.." in "..place..".",{points},{icon=icon,hidden=hidden})
end

for _, entry in ipairs({
    {448,"Hogger's Last Stand","Hogger","Elwynn Forest",10,"INV_Axe_04"},
    {330,"Royal Bacon","Princess","Elwynn Forest",5,"INV_Misc_Food_14"},
    {327,"Give Me Back My Necklace","Goldtooth","Elwynn Forest",5,"INV_Misc_Gem_01"},
    {1388,"Mountain of Trouble","Vagash","Dun Morogh",10,"INV_Misc_Pelt_Bear_Ruin_02"},
    {1210,"Ogre and Out","Chok'sul","Loch Modan",10,"INV_Mace_03"},
    {3205,"Hex Appeal","Zalazane","Durotar",5,"Spell_Shadow_Curse"},
    {3203,"Fizzle Out","Fizzle Darkstorm","Durotar",5,"Spell_Shadow_ShadowBolt"},
    {3068,"Pretty in Pink","Mazzranache","Mulgore",10,"INV_Feather_01"},
    {3475,"The White Ghost","Echeyakee","The Barrens",10,"Ability_Hunter_Pet_Cat"},
    {5828,"Who Needs a Crown?","Humar the Pridelord","The Barrens",25,"Ability_Hunter_Pet_Cat"},
    {412,"Stitched Shut","Stitches","Duskwood",25,"INV_Misc_Bone_01"},
    {522,"Rest in Pieces","Mor'Ladim","Duskwood",10,"INV_Sword_04"},
    {334,"The Stonewatch Falls","Gath'Ilzogg","Redridge Mountains",10,"INV_Sword_04"},
    {345,"Pork Chop","Bellygrub","Redridge Mountains",5,"INV_Misc_Food_14"},
    {731,"The Tiger King","King Bangalash","Stranglethorn Vale",25,"Ability_Hunter_Pet_Cat"},
    {1559,"Going Bananas","King Mukla","Stranglethorn Vale",25,"INV_Misc_Food_23"},
    {6584,"Extinction Event","King Mosh","Un'Goro Crater",25,"Ability_Hunter_Pet_Devilsaur"},
    {7846,"Dragon on the Loose","Teremus the Devourer","the Blasted Lands",50,"INV_Misc_Head_Dragon_01"},
}) do
    local id,achievement,target,place,points,icon=unpack(entry)
    local stat="hunt"..id
    namedMilestone("combat",stat,achievement,target,place,points,icon)
    ns.namedCreatures[id]=stat
end

function ns.EncounterName(name)
    return name:lower():gsub("^the ",""):gsub(" encounter$","")
end
local function encounter(id, achievement, target, place, points, icon, kind, hidden)
    local stat="encounter"..id
    namedMilestone("dungeons",stat,achievement,target,place,points,icon,hidden)
    local data={stat=stat,kind=kind}
    ns.namedEncounters[id]=data
    ns.namedEncounterNames[ns.EncounterName(target)]=data
end

-- A tour of iconic classic dungeons and Forever's new dungeons.
for _, entry in ipairs({
    {3496,"The Last Dirge","Durgen Dirgehammer","the Hall of Thanes"},
    {2733,"Spitfire","Taragaman the Hungerer","Ragefire Chasm"},
    {2735,"Bazzalan's Demise","Bazzalan","Ragefire Chasm"},
    {3354,"Ruins Reclaimed","Rath'mael","the Ruins of Lordaeron"},
    {587,"Shell Shocked","Kresh","Wailing Caverns"},
    {592,"A Nightmare Ends","Mutanus the Devourer","Wailing Caverns"},
    {2745,"No More Smite","Mr. Smite","the Deadmines"},
    {2746,"What's Cooking?","Cookie","the Deadmines"},
    {2747,"Defias Dethroned","Edwin VanCleef","the Deadmines"},
    {2755,"Keep Your Distance","Archmage Arugal","Shadowfang Keep"},
    {2760,"Prison Breaker","Bazil Thredd","the Stockade"},
    {2911,"Darkwater Rising","Twilight Lord Kelris","Blackfathom Deeps"},
    {2910,"Deep Sea Menace","Aku'mai","Blackfathom Deeps"},
    {3482,"Digging Up Trouble","the Relic Guardian","Excavation Site: Wetlands"},
    {3303,"A Shadow of His Former Self","the Shade of the Archmage","the City of Dalaran"},
    {2778,"Cutting Through the Thorns","Charlga Razorflank","Razorfen Kraul"},
    {2772,"Out of Order","Mekgineer Thermaplugg","Gnomeregan"},
    {447,"Spell Interrupted","Arcanist Doan","Scarlet Monastery"},
    {448,"Whirlwind Worries","Herod","Scarlet Monastery"},
    {450,"No Second Chances","High Inquisitor Whitemane","Scarlet Monastery"},
    {3479,"Serpent in the Sea","Min'loth the Serpent","the Drowned City"},
    {2785,"Cold Case Closed","Amnennar the Coldbringer","Razorfen Downs"},
    {3451,"New Management","Overseer Mugg","Krol'dok Stronghold"},
    {554,"Ancient History","Archaedas","Uldaman"},
    {594,"Ring the Gong","Gahz'rilla","Zul'Farrak"},
    {600,"Sand in Your Boots","Chief Ukorz Sandscalp","Zul'Farrak"},
    {429,"Beauty Is Only Skin Deep","Princess Theradras","Maraudon"},
    {3409,"No More Bars","Blazeroar","Alcaz Prison"},
    {3583,"An Offering Rejected","the Avatar of Hakkar","Sunken Temple"},
    {3584,"The Green Dream Ends","the Shade of Eranikus","Sunken Temple"},
    {230,"Still Standing","the Ring of Law encounter","Blackrock Depths"},
    {2790,"The Emperor Falls","Emperor Dagran Thaurissan","Blackrock Depths"},
    {2792,"Catch That Imp!","Pusillin","Dire Maul"},
    {368,"The Ogre King","King Gordok","Dire Maul"},
    {361,"A Prince Among Ruins","Prince Tortheldrin","Dire Maul"},
    {3063,"Blackhand's End","Warchief Rend Blackhand","Blackrock Spire"},
    {3068,"The Beast Within","the Beast","Blackrock Spire"},
    {3069,"General Disarray","General Drakkisath","Blackrock Spire"},
    {3070,"The Last Summoning","Lord Valthalak","Blackrock Spire"},
    {3334,"Bleakhoof and Beyond","Varrox Bleakhoof","Blackmaw Hold"},
    {3336,"Spirit Released","the Unbound Spirit","Blackmaw Hold"},
    {3504,"Ape Supremacy","King Op","the Shaper's Terrace"},
    {3502,"The Shaper's Last Word","Nanaya","the Shaper's Terrace"},
    {478,"Behind the Scarlet Mask","Balnazzar","Stratholme"},
    {484,"The Baron's Final Ride","Baron Rivendare","Stratholme"},
    {2804,"Illusion Shattered","Jandice Barov","Scholomance"},
    {2801,"School's Out","Darkmaster Gandling","Scholomance"},
}) do
    encounter(entry[1],entry[2],entry[3],entry[4],10,"INV_Misc_Key_14","party")
end

encounter(1084,"Onyxia's Last Breath","Onyxia","Onyxia's Lair",50,"INV_Misc_Head_Dragon_01","raid")
for _, entry in ipairs({
    {3337,"Summit Showdown","Bandalar, Summit Guardian","Hyjal Summit",25},
    {3338,"From the Gloom","Old Gloomlurker","Hyjal Summit",25},
    {3339,"A Battle Out of Time","the Time-Lost Battalion","Hyjal Summit",25},
    {3340,"Storm's End","Sylvestris and Stormwraith","Hyjal Summit",25},
    {3341,"Light After the Eclipse","the Priestess of the Eclipse","Hyjal Summit",25},
    {3342,"Ala'ro Awakened","the Restoration of Ala'ro encounter","Hyjal Summit",25},
    {3343,"The Hunter Hunted","Tracker Stillwind","Hyjal Summit",25},
    {3344,"Rot No More","the Ancient of Decay","Hyjal Summit",25},
    {3345,"Abyssal Reckoning","Gharalis the Abyssal","Hyjal Summit",25},
    {3346,"Haunting Silence","Kathris the Haunted","Hyjal Summit",25},
    {3347,"Thorns of the Crown","the Council of Thorns","Hyjal Summit",25},
    {3348,"Dreambreaker","Nythus the Dreambound","Hyjal Summit",25},
    {3349,"A Kingdom Reclaimed","the Wild King","Hyjal Summit",50},
    {3491,"A Cold Welcome","Chillhowl","the Barrow Deeps",25},
    {3483,"The Well Runs Dry","the Well of Sorrow","the Barrow Deeps",25},
    {3484,"Crystal Clear","Amethrax","the Barrow Deeps",25},
    {3489,"Web of Defeat","Khalith the Dreadspinner","the Barrow Deeps",25},
    {3486,"Tangled Up","Elder Tangleclaw","the Barrow Deeps",25},
    {3485,"Twice the Torment","the Torment of the Sayaad encounter","the Barrow Deeps",25},
    {3487,"A Broken Song","Del'lynar Songwood","the Barrow Deeps",25},
    {3490,"Breaking the Darkhallow","Sonya Darkhallow","the Barrow Deeps",50},
    {3488,"Beyond the Raven's Door","Umbrinoth","the Barrow Deeps",50,true},
}) do
    encounter(entry[1],entry[2],entry[3],entry[4],entry[5],"INV_Misc_Trophy_01","raid",entry[6])
end

-- Statistical standings use a compact, stable field order for transport.
ns.rankedStats={"kills","hk","wealth","fish","herbs","mining","skinning","locations","quests","dungeonboss","crafts","deaths","rareloot","epicloot","athsales"}
ns.seasonGoals={
    {id="season_kills",stat="kills",target=1000,name="Season of Battle",category="combat",points=25},
    {id="season_quests",stat="turnins",target=100,name="Season of Adventure",category="quests",points=25},
    {id="season_bosses",stat="dungeonboss",target=50,name="Conquest Campaign",category="dungeons",points=25},
    {id="season_hk",stat="hk",target=500,name="Call to Arms",category="pvp",points=25},
    {id="season_crafts",stat="crafts",target=250,name="Artisan's Season",category="professions",points=25},
    {id="season_herbs",stat="herbs",target=250,name="Green Season",category="gathering",points=25},
    {id="season_mining",stat="mining",target=250,name="Prospecting Season",category="gathering",points=25},
    {id="season_fish",stat="fish",target=250,name="Season of the Angler",category="fishing",points=25},
    {id="season_auction",stat="athsales",target=100,name="Trading Season",category="economy",points=25},
    {id="season_loot",stat="rareloot",target=50,name="Treasure Season",category="collection",points=25},
}
ns.seasonMax={}; for _,goal in ipairs(ns.seasonGoals) do ns.seasonMax[goal.category]=(ns.seasonMax[goal.category] or 0)+goal.points end
ns.standardCount=0
for _, def in ipairs(ns.definitions) do if not def.feat then ns.standardCount=ns.standardCount+1 end end
