SimpleAchievements 0.4.11 | World of Warcraft Forever 1.60.1

GETTING STARTED
Open the journal with /sa or /simpleachievements to start on Overview. Use the category list and
search to find achievements, click Track to pin up to five objectives, and
use the Nearly done filter to find your closest unlocks. Permanent points and
completed achievements are stored per character. The optional account
overview combines unique local achievements across your characters.
Prestige ranks are earned from lifetime points, with the next rank's progress
displayed in the journal header and a promotion popup when a rank is reached.

The Adventurer's Journal uses textured parchment, stitched leather and brass
corners, ink-colored lettering, forest-green selected buttons, and matching
achievement cards, profile panels, tracker, and unlock notifications. Custom
beveled leather buttons, engraved parchment header art and embossed borders
carry the journal's fantasy styling through its controls and panels.
Bold black PT Serif lettering is supplied under the SIL Open Font License
(see Media/PT-Serif-OFL.txt). Each achievement card shows a single icon.
The main journal has rounded transparent corners and a custom inset
brass-edged prestige meter. The compact objective tracker is a rolled scroll
that expands to reveal pinned achievements.
Rank portraits are rounded and journal milestones use the same styled meter.

ACHIEVEMENT CARDS
Every permanent achievement and seasonal objective has individually selected
game artwork. Locked cards are desaturated and earned cards reveal full color.
Bronze, Silver, Gold, Platinum, Legendary, Feats of Strength and hidden
achievements have distinct borders and lighting. Animated cards and popups
can be disabled in Settings, and Preview unlock cycles through all seven styles.
Unlock notifications feature a winged medallion, parchment banner, and animated
rarity-specific halos and glints.

The journal contains 366 permanent achievement definitions across 14 categories,
including 26 hidden achievements and Feats of Strength, plus 10 repeatable
seasonal objectives. Seasonal competitions use fixed 90-day UTC boundaries.
Previously available game-recorded milestones are imported without seasonal
points. Event-based counters track new gameplay events.

NAMED PVE MILESTONES
Combat includes 18 named outdoor targets, from Hogger to Teremus the Devourer.
Dungeons & Raids includes 47 named dungeon encounters and 23 raid encounters,
covering the classic dungeons, Forever's new dungeons, Onyxia's Lair, Hyjal
Summit, and the Barrow Deeps. The named outdoor achievements use readable NPC
GUIDs and confirmed personal, pet, or nearby group killing blows. Encounter
achievements use successful boss events. Previously recorded encounter IDs
are credited as lifetime milestones, without seasonal points. The catalog
version has changed, so peer rankings require players on a compatible version.

COMMUNITY RANKINGS
The addon is standalone and uses its own statistics and SavedVariables.
It has no dependency on or data sharing with the other SimpleAddons.

Shared rankings, automatic sync and discovery, guild name sharing and
achievement statistics sharing are enabled by default for new characters.
Players can disable any of these in Settings, and previously saved choices
are preserved.
The addon uses your group or guild, or a named character in the Leaderboards
peer field. Press Sync to exchange records. A direct peer sync requests a
reply from the participating peer, even if their automatic sync is off.
Custom ranking channels have been retired due to Forever transport restrictions.
Realm matching uses the realm component of each player GUID because the
character realm name can be blank. The Settings panel shows send and receive
counts, version mismatches, and game messaging errors. All synchronization
uses C_ChatInfo.SendAddonMessage, not ordinary chat commands or simulated
keyboard input. Transmissions are paced, paused in combat and when the game
restricts messaging, and bounded in size and queue length.
The network status distinguishes realm-wide outgoing restrictions from
temporary game messaging lockdown. A successful self-whisper test confirmed
that some Forever realms permit the targeted whisper route even when the
realm flag reports a restriction. Enter an online participating character's
name in the Leaderboards Peer field and click Sync to attempt a direct
exchange. The addon checks actual send results and confirms a received reply.
When broadcasts are restricted, automatic sync rotates through confirmed
direct whisper peers at the chosen interval. With Automatic sync and discovery
enabled, it also checks readable nearby players, group members, online
character friends and guildmates one at a time, issuing at most one small
discovery message every 30 seconds and no repeat checks for an hour.
The Find players button runs a player-initiated Who search for the current
zone, then checks its results one at a time at six-second intervals,
including players you have never met.
WoW requires a player action for Who queries; the addon never runs them from
a timer. Discovery requests contain no achievement statistics, and only
compatible participating addons respond. Temporary chat lockdown still pauses
all sends. Discovery attempts are cached locally for the cooldown period.

The rankings represent known participating characters, not official realm
rankings. Players must run a compatible addon version. Records are cached
for up to 30 days, relayed gradually, and can be ignored locally. Category
champions require two known participants; ties use points, completed
achievements, then stable character identity. Guild rankings show average
points for guilds with at least two known participants. Detailed achievement
lists can be requested from a peer who enables sharing details. Clients can
report their own records, so these standings cannot be made cheat-proof.
Disabling sharing stops future sends. Previously shared records can remain
in other players' caches until they expire.

TRACKING NOTES
Game-recorded level, gold balance, honorable kills, completed quest IDs,
reputation, learned skills, mount journal and equipped quality can be recovered
where the client exposes them. Combat kills use readable personal or pet
killing blows; elite/rare classification requires a readable unit record.
Exploration counts visited maps and named locations rather than assuming a
zone is fully uncovered. Dungeon and raid statistics count confirmed boss
events rather than estimating entire instance completions. Battleground wins
are recorded after the result becomes readable. Fishing counts recorded catches,
gathering counts successful harvests and skinning, and crafting/loot count readable
game messages. Auction sale totals count successful seller mail.
Unidentified gameplay events, unavailable APIs, and secret game data are omitted.
The first release does not award guessed dungeon-specific completion, duel-win,
or full-map exploration achievements.

DEVELOPMENT VERIFICATION
Lua 5.1 syntax and simulated game-event tests passed, including all journal
tabs, progression, retroactive awards, tracking, three-client leaderboard
relay, duplicate and out-of-order packets, malformed packet rejection,
on-demand profile details, privacy opt-out, and seasonal rollover. The live
Forever 1.60.1 build 71619 transport probe received both self-whisper and
private custom-channel echoes. A real second-client exchange and gameplay
verification are still needed before a public release.
