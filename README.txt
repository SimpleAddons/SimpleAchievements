SimpleAchievements 0.2.2 | World of Warcraft Forever 1.60.1

GETTING STARTED
Open the journal with /sa or /simpleachievements. Use the category list and
search to find achievements, click Track to pin up to five objectives, and
use the Nearly done filter to find your closest unlocks. Permanent points and
completed achievements are stored per character. The optional account
overview combines unique local achievements across your characters.
Prestige ranks are earned from lifetime points, with the next rank's progress
displayed in the journal header and a promotion popup when a rank is reached.

The journal contains 278 permanent achievement definitions across 14 categories,
including 25 hidden achievements and Feats of Strength, plus 10 repeatable
seasonal objectives. Seasonal competitions use fixed 90-day UTC boundaries.
Previously available game-recorded milestones are imported without seasonal
points. Event-based counters track new gameplay events.

COMMUNITY RANKINGS
The addon is standalone and uses its own statistics and SavedVariables.
It has no dependency on or data sharing with the other SimpleAddons.

Shared leaderboards are opt-in. In Settings, enable Participate in shared
rankings, optionally enable automatic hidden sync, and join the ranking
channel if desired. Otherwise the addon can use your guild or group, or a
named character in the Leaderboards peer field. Press Sync for a manual
exchange. Automatic sync is off until you enable it. All synchronization
uses C_ChatInfo.SendAddonMessage, not ordinary chat commands or simulated
keyboard input. Transmissions are paced, paused in combat and when the game
restricts messaging, and bounded in size and queue length.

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
