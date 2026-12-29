# Where Terminal's world data comes from

Terminal reads most of what it shows from the game while you play: your bags, spells, quests, the Group Finder,
flight masters' maps. A few things the game doesn't tell an addon, and Terminal carries them: where flight masters
stand, where dungeon entrances are, zones' level ranges, the fishing skill a zone needs, and .wowamp's tracks.
This page says where each of those comes from, so every value can be checked and made again.

The tables that come from data are written by a script, `tests/gen_data.py`, never typed in by hand. Each sits in
its Lua file between two marker lines (`-- generated: tests/gen_data.py <name>` ... `-- end of generated: <name>`):

```
python tests/gen_data.py all        # make every table again from its sources
python tests/gen_data.py --check    # change nothing; FAIL for a table that differs from its sources
```

The script keeps what it downloads in a cache (`TERMINAL_GAMEDATA`, default `~/.cache/terminal-gamedata`), so a
second run works offline.

What Terminal decides for itself stays in the Lua files, and the script reads it from there: which instances
WoW Forever has and in which zone, the zones' level ranges, which tracks each radio station plays.

## The game's own data

Blizzard's client tables (DB2), exported per build by [wago.tools](https://wago.tools/db2). Terminal uses the
build WoW Forever runs, **1.60.1.71619** (product `wowf`), and one classic table from WoW Classic Era
**1.15.8.66129**. URLs take the form `https://wago.tools/db2/<Table>/csv?build=<build>`.

Blizzard's interface code for the same build, [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source)
(branch `forever`, 1.60.1 (71619)), shows which of these the game itself uses: its world map draws zone levels
with `C_Map.GetMapLevels` and its Group Finder lists activities with `C_LFGList.GetActivityInfoTable`.

## Flight points

`FL.POINTS` in `Providers/Integrations/Flights.lua`, from `gen_data.py flights`.

| What | Source |
|---|---|
| The flight masters, their names ("Ratchet, The Barrens") | `TaxiNodes` (1.60.1.71619): `Name_lang` |
| Who flies from each: Alliance, Horde or both | `TaxiNodes.Flags`: 1 Alliance, 2 Horde |
| Where each stands | `TaxiNodes.Pos_0/Pos_1` on `ContinentID`, placed on the zone's map through `UiMapAssignment` (each zone map's region in world coordinates) and `UiMap` (`Type` 3: zones) |

A node is a flight master when it has an Alliance or a Horde flag and isn't a transport, a quest's path or one of
the data's left-overs (names starting "Transport", "Quest Path", "Generic", "zzOLD"). Six more nodes in the data
aren't flight masters a character learns in WoW Forever's world and are left out by their id: Nighthaven in
Moonglade (62, 63), whose flight master flies druids only, and the Eastern Plaguelands' four towers (84-87:
Plaguewood, Northpass, Eastwall and Crown Guard Tower). A point shows on its place's own map (a capital's), else its zone's
map, else the smallest map it's on. Each line in the table names its `TaxiNodes` id.

What a character has learned is read in the game, from flight masters' maps (see Flights.lua).

## Dungeon and raid entrances

`I.INSTANCES`, `I.ACTIVITY_LEVELS` and `I.RUNBACK` in `Providers/Integrations/Entrances.lua`.

| What | Source |
|---|---|
| Which instances WoW Forever has, their names, the zone each door is in | Terminal's own list (`I.INSTANCES`), by the game's map id (`Map.ID`) |
| Where each door is | Read in the game from [Questie](https://github.com/Questie/Questie)'s dungeon list (`ZoneDB:GetDungeonLocation`) or, without Questie, [QuestieDB](https://github.com/Questie/QuestieDB)'s (`LibQuestieDB.Support`), through their public interfaces. Nothing of theirs is copied into Terminal |
| ... without either | The spot the game sends your ghost to beside the entrance: `Map.Corpse_0/Corpse_1` on `CorpseMapID` (1.60.1.71619), used only when it lies in the instance's own zone (`gen_data.py instances`: `I.RUNBACK`) |
| Levels | Read in the game from its Group Finder: `C_LFGList.GetActivityInfoTable(activity)`: `minLevel` to `maxLevelSuggestion`, over the instance's activities |
| ... as the build carries them | `GroupFinderActivity.MinLevel`, `MaxLevelSuggestion` (1.60.1.71619), `gen_data.py instances`: `I.ACTIVITY_LEVELS` |

An instance with no door known yet (no Questie or QuestieDB, and no ghost spot in its zone) keeps its name and
levels, so questions and lockouts still know it, but gets no row until a door is known.

## Shorthand's places

`PLACES` in `Search/Shorthand.lua` (0.69.6): what "brd", "sw", "bb" stand for on a client in another language.

| What | Source |
|---|---|
| The shorthand and its English names | Terminal's own list (`Search/Shorthand.lua`), what players call these places |
| Each place's id | The client build's tables (1.60.1.71619), by the English name: an instance (`Map.ID`, `InstanceType` 1-3, `MapName_lang`), a zone map (`UiMap.ID`, `Type` 3, `Name_lang`), else an area (`AreaTable.ID`, `AreaName_lang`); `gen_data.py shorthand` |
| Its name in the client's language | Read in the game: `GetRealZoneText(map)`, `C_Map.GetMapInfo(ui).name`, `C_Map.GetAreaInfo(area)` |

## Zone levels

`Z.LEVELS` in `Providers/Zones.lua`: Terminal's own list, kept by hand from these sources.

| Zones | Source |
|---|---|
| The classic zones | warcraft.wiki.gg, [Zones by level (Classic)](https://warcraft.wiki.gg/wiki/Zones_by_level_(Classic)), revision 6885680 (2026-09-24) |
| Riverglades: 35-45 | warcraft.wiki.gg, [Riverglades](https://warcraft.wiki.gg/wiki/Riverglades), revision 6933832 (2026-10-23) |
| Zephras Isle: 1-12 | warcraft.wiki.gg, [Zephras Isle](https://warcraft.wiki.gg/wiki/Zephras_Isle), revision 6901937 (2026-10-06) |
| Mount Hyjal: 60 | warcraft.wiki.gg, [Mount Hyjal (Forever)](https://warcraft.wiki.gg/wiki/Mount_Hyjal_(Forever)), revision 6912075 (2026-10-13) |
| Shen'dralas | No published range yet: not listed until there is one |

A second view of the same zones comes from the game: its Group Finder's "Quests & Zones" activities
(`GroupFinderActivity`, 1.60.1.71619) suggest a band for each zone, a little wider than the ranges above (about two
levels below, up to five above). Terminal shows the ranges above.

## Fishing skill

`Z.FISHING` in `Providers/Zones.lua`, from `gen_data.py fishing`.

| What | Source |
|---|---|
| The skill a zone needs | Mangos Zero's `skill_fishing_base_level` ([mangosArchives/Mangos-Zero-database-old](https://github.com/mangosArchives/Mangos-Zero-database-old/blob/develop/zp_world/skill_fishing_base_level.sql)), one number per classic area id; the skill is that number, or 1 where it is lower |
| A higher one in places | The same table's numbers for a zone's own parts (isles, lakes, coves: `AreaTable.ParentAreaID`), where higher |
| The classic area ids, by zone name | `AreaTable` (WoW Classic Era 1.15.8.66129) |

The game client doesn't carry these (the server decides them), so a server project's table is the source.
WoW Forever's own zones have none there yet, so they show no fishing skill.

## Cooking fires

`I.COOKING_FIRE_IDS` in `Providers/Integrations/Objects.lua`, from `gen_data.py cookingfires`, for "nearest cooking fire"
and `@cookingfire`.

| What | Source |
|---|---|
| Which objects you can cook at | Mangos Zero's `gameobject_template` ([mangosArchives/Mangos-Zero-database-old](https://github.com/mangosArchives/Mangos-Zero-database-old/blob/develop/zp_world/gameobject_template.sql)): every object of type 8 (a spell focus) whose focus (`data0`) is 4, the Cooking Fire focus that cooking recipes ask for |
| Where they stand, and their names | QuestieDB's objects, read in game through its public interface (`LibQuestieDB.Object`) |

The client doesn't say which objects are a cooking fire (the server decides), and QuestieDB's objects carry only a name,
spawns and a zone. Names can't tell: some objects named Campfire, Brazier or Bonfire are only scenery. So the ids come
from a server project's table. Fires WoW Forever added or changed aren't in it.

## .wowamp's tracks

`Terminal_Extras/WowampStations.lua`, from `gen_data.py music`. Which tracks each station plays is Terminal's own.

| What | Source |
|---|---|
| Each track is a sound of the game | `SoundKitEntry.FileDataID` (1.60.1.71619); a file not there is dropped |
| Its length in seconds | Measured from the file itself (`https://wago.tools/api/casc/<file id>?download`), with ffprobe or mutagen |
| Its title | Made from the file's name, as the [wowdev community listfile](https://github.com/wowdev/wow-listfile) (`verified-listfile-withcapitals.csv`) gives it: "stormwind01-moment.mp3" becomes "Stormwind 01 (moment)" |

The files are only downloaded to be measured: none is shipped.

## Console settings

`ns.CVAR_LIST` in `Providers/CVarList.lua`, from `gen_data.py cvars`, for `@cvar`. WoW Forever doesn't let an addon
list the console settings (`C_Console.GetAllCommands` fails), so Terminal carries their names and asks the game for
each one's value: only settings this client has are shown.

| What | Source |
|---|---|
| The settings' names | Blizzard's interface code for this build ([Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source), branch `forever`, 1.60.1 (71619)): every setting it reads or sets by name (`GetCVar`, `SetCVar`, `C_CVar.*`, `Settings.SetupCVar*`, `Settings.RegisterCVarSetting`, `CVarCallbackRegistry`, and `cvar = "..."` in its settings tables) |
| What each one is | The options panel's own label and tooltip for it, where it has them (`Settings.SetupCVarCheckbox(category, "autoLootDefault", AUTO_LOOT_DEFAULT_TEXT, OPTION_TOOLTIP_AUTO_LOOT_DEFAULT)`): Terminal keeps only the strings' global names and reads the text in the game, in its language |

Settings Blizzard's own code never names aren't listed: the game would still have them, but Terminal has no source
for their names.

## Legacy and PvP ranks

`LG.CHALLENGES`, `LG.REWARDS` and the ids above them in `Providers/Legacy.lua`, from `gen_data.py legacy`, for
`@legacy`, `@legacyreward`, `@pvprank` and their questions ("legacy points", "my pvp rank"). Only ids are carried: every
name and text is the game's, read in the client's language when a list is made.

| What | Source |
|---|---|
| The ids Blizzard's own windows use: the Legacy reward track (major faction 2802), Legacy Points (trait currency 4225), the Legacy Tree's three trees (1187-1189), each class's challenge category | Blizzard's interface code for this build ([Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source), branch `forever`, 1.60.1 (71619)): `Blizzard_APIDocumentationGenerated/LegacyConstantsDocumentation.lua` (`Constants.LegacyConsts`) |
| The PvP rank (major faction 2800) | The same code's `Blizzard_UIPanels_Game/Camelot/PVPRankFrame.lua` (`PVP_RANK_POINTS_FACTION_ID`) |
| The challenges: which achievements, their category, the points each gives | DB2 `TraitCurrencySource`: every row of trait currency 4225 with an `AchievementID` (131 rows), each checked against its `Achievement` row (its `Reward_lang` says "Earn N Legacy Point(s)." for the same N; no other achievement says it gives Legacy Points) and given its `Category` (all in `Achievement_Category` 15577-15620: classes, professions, dungeons, raids, adventure, PvP ranks, reputations, season journey) |
| The tree's system | DB2 `TraitTree`: the three trees' `TraitSystemID` (45) |
| The rewards: what each track gives at which level | DB2 `RenownRewards`, `CovenantID` 48 (the Legacy rewards: each description says to claim it from Innkeeper Wiley in Ratchet; `Level` is the points needed) and 46 (the PvP ranks: named "Rank N Rewards" at `Level` N), with their icon, item, spell, mount and player condition (the two sides' Black War Mounts) |
| Who gives the Legacy rewards | The Legacy rewards' `Description_lang` ("Visit Innkeeper Wiley in Ratchet to claim your reward."): one NPC and town for all four |
| The Legacy rank, PvP rank and Rank Points currencies | DB2 `CurrencyTypes`, by name: "Renown - Legacy Rank" (3485), "Renown - PvP Rank" (3473), "Rank Points" (3468) |

| The perks a craft's profit counts (`LG.PERKS`: Master Chef, Bartering, 1.16.1) | DB2 `TraitNode` (the professions tree, 1187), `TraitNodeXTraitNodeEntry`, `TraitNodeEntry` (ranks), `TraitDefinition` (spell), `Spell` (the text is checked: "Your cooking recipes have a $s1% chance to create an extra result.", "Reduces the gold price of items from all vendors by $s1%."), and the percentage at each rank from `TraitDefinitionEffectPoints` and its `CurvePoint` rows: 10-50%, 5-10% |

Some challenges are in `Achievement` twice, under two ids (61499-62054 and 63969-64033, flags differ): both are
carried, and the game decides: the one its category lists (`GetAchievementInfo(category, i)`, as the Legacy window
reads them) is shown. In the game the points, the rewards' names and the tree are read as Blizzard's Legacy window reads
them: `C_MajorFactions.GetCurrentRenownLevel(2802)`, `C_MajorFactions.GetRenownRewardsForLevel`, `C_Traits` (config by
tree, tree nodes, entries, definitions); the PvP rank as the character window's PvP pane does
(`C_MajorFactions.GetMajorFactionProgressionInfo(2800)`).

## Vendors' mats

`AN.VENDOR` in `Search/Questions/AuctionValues.lua`, from `gen_data.py vendormats` (1.16.1): what one of a craft's mats
costs at a vendor, for what vendors sell in any number (thread, vials, dyes, flux, spices, water).

| What | Source |
|---|---|
| Which items: a mat of a craft that 3 or more vendors sell without a limit | [Mangos Zero](https://github.com/mangosArchives/Mangos-Zero-database-old)'s `npc_vendor` (`maxcount` 0); the crafts' mats from DB2 `SkillLineAbility` and `SpellReagents`. Winter Veil's three (17194, 17196, 17202) are left out: sold only while it's on |
| What one costs | DB2 `ItemSparse` of WoW Forever's client: `BuyPrice` over `VendorStackCount` (Mild Spices: 10 copper for 5), before any discount |

The auction house's cut (`CP.CUT`, 5%): DB2 `AuctionHouse`, `ConsignmentRate` 5 in every Alliance and Horde one (15 in
Blackwater's, the neutral ones).

What Forever added (Holy Salts, Exquisite Spices) isn't in Mangos Zero: its price is known once you've had a vendor's
window open that sells it, or from TradeSkillMaster.

## Area types (biomes)

`BI.GROUPS` and `BI.PARENTS` in `Search/Questions/Biome.lua`, from `gen_data.py biomes` (1.9.3), for "what biome am i
in", "what biome is <zone or subzone>" and `bonus:here`. Only ids are carried: every name is the game's, read in the
client's language with `C_Map.GetAreaInfo`.

| What | Source |
|---|---|
| Which spells work only inside a list of areas | DB2 `SpellCastingRequirements` (1.60.1.71619): `RequiredAreasID`, an area group |
| The areas of each list | DB2 `AreaGroupMember`: `AreaID` by `AreaGroupID` |
| Which area type a list is | The text of the spells needing it, DB2 `Spell` (`Description_lang`, `AuraDescription_lang`): "This effect is doubled in Marsh and Swamp areas.", "In a Stronghold or City, ..."; only area words right after "in" count (not "in Stormwind City"). A list two area types name stops the script. Nine lists are named: Forest and Grassland (9161), Swamp (9162), Wasteland (9163), Haunted (9202), Mountainous (9165), Snowy (9164), Desert (9097), Strongholds and Cities (9326), Cavernous or Underground (9324). No spell of the Volcanic type needs a list. |
| The area each area is in (Goldshire in Elwynn Forest) | DB2 `AreaTable`: `ParentAreaID` of every named area |

A place counts as an area type when it, or an area it's in, is on that type's list. Some areas on the lists have no
row in `AreaTable` at this build (the script's comments count them): the game has no name for them, so Terminal can't
tell when you're in one. Forever Codex's biome page (forever-codex.com/gear/biomes, from build 1.60.1.70245) lists the
same zones: its counts of named and unnamed areas per type were compared and agree; nothing was taken from it.

## Lockboxes

`LB.BOXES`, `LB.SKILL_LINE` and `LB.PICK_LOCK` in `Providers/Lockboxes.lua`, from `gen_data.py locks` (1.10.1), for
`@lockbox` and "lockboxes i can open". Only ids and skills are carried: the boxes' names are the game's.

| What | Source |
|---|---|
| The lock Pick Lock opens | DB2 `LockType` (1.60.1.71619): the one whose `CursorName` is `PickLock` (1, "Pick Lock") |
| Pick Lock, and its skill | DB2 `SpellEffect`: the spell whose Open Lock effect (33) names that lock type (1804); DB2 `SkillLineAbility`: the skill line teaching it (633, `SkillLine` "Lockpicking"). The script stops unless there is exactly one of each. |
| The items, and the skill each needs | DB2 `ItemSparse`: `LockID`; DB2 `Lock`: the `Skill_N` of the slot whose `Type_N` is 2 (a lock type) and `_Index_N` that lock type. Items named "Deprecated...", "Test...", "[DNT]..." and locks past 300 (no character reaches them: Rogue's Diary's 5000) are left out. |
| The locked chests of the world (`LB.CHESTS`, 1.16.10: `@footlocker`, "where can i level lockpicking") | Mangos Zero's `gameobject_template`: type 3 (a chest), `data0` its lock, whose skill is the client's own `Lock` as above. Left out: those with a quest (`data8`), and seven holding one quest's item and nothing else (`QUEST_CHESTS`, by QuestieDB's objectDrops). Where each stands is QuestieDB's, read in game. |
| Your Lockpicking | the game, live: `C_SkillInfo.GetSkillLineInfoByID(633)` (its rank, and with gear's bonus) |
| The colour of a lock at your skill | CMaNGOS (mangos-classic) `Player::UpdateGatherSkill`: Lockpicking is a gathering skill, its chance of a point `SkillGainChance(skill, lock + 100, lock + 50, lock + 25)`: orange below the lock's skill +25 (every time), yellow to +50 (often), green to +100 (seldom), grey after; a lock needing 1 counts as 5. The chances themselves are the server's settings: Terminal says only the colours. |

## Craftsman's Writs

`WR.DATA` in `Providers/Writs.lua`, from `gen_data.py writs` (1.16.8), for `@writ` and "craftsman's writs". Only ids and
levels are carried: the names are the game's.

| What | Source |
|---|---|
| The Writs, their quests, the level to use one | DB2 `ItemSparse` (1.60.1.71619): the items named "Craftsman's Writ: ...", `StartQuestID`, `RequiredLevel` (10, 20, 35). The Argent Dawn's old ones ("Craftsman's Writ - ...") are left out |
| What each asks for, and the craft | The item of that name a profession's spell makes: DB2 `SpellEffect` (Create Item), `SkillLineAbility`; of two named alike the first one made; a few Writs spell it another way (the closest name, printed by the script). Checked 2026-12-28 against QuestieDB's objectives: all 150 the same item |
| The tiers' names | The sealed Writs' (Journeyman, Expert, Artisan) |
| How many it asks for, the money it pays | the game, live: `C_QuestLog.GetQuestObjectives` and `GetQuestLogRewardMoney`, once `RequestLoadQuestByID` has the quest. The 12 Writs seen in a client's quest cache all ask for one, and carry no quest money: gaming sites report "up to" 1g, 2g 50s and 6g since the hotfix of 8 December 2026, not found in the game's data, so Terminal doesn't say it |
| Done | the game's record: `C_QuestLog.IsQuestFlaggedCompleted` |
| Who takes it, the reputation | QuestieDB, live (`finishedBy`, `reputationReward`) |

## Camp features

`FEATURES` in `Providers/Camping.lua`, from `gen_data.py camps` (1.16.11), for `@camp` and "camp features". Only ids, skills
and tiers: what each gives is the game's own text, asked at runtime.

| What | Where from |
|---|---|
| Which items | DB2 `ItemSparse`, `ItemXItemEffect`, `ItemEffect` (1.60.1.71619): the ones a profession's spell makes (`SpellEffect`, `SkillLineAbility`) whose use spell says "All camping features share a cooldown" (`Spell`), and the campfires' kits |
| Skill, blueprint | the "Blueprint: ..." item teaching the recipe and its `RequiredSkillRank`; without one, the trainers' first (20) |
| Tier | the place spell's subtext ("Tier 2") |
| The short words of the rows | written by hand from those spells' texts |

## Consumables

`CN.DATA` in `Providers/Consumables.lua`, from `gen_data.py consumables` (1.15.13), for `@supply` and "best consumables".
Only ids and numbers are carried: the items' names are the game's. No ranking is stored: which is best is worked out in
the game, for your level, class, professions, weapon and stat weights.

| What | Source |
|---|---|
| Which items | DB2 `Item` (1.60.1.71619): class 0 (consumables), 7 (trade goods: only the oils filed there, 1.15.15) and 12 (Juju and the like, quest items that give a stat); the use spell through `ItemXItemEffect`, `ItemEffect` (`TriggerType` 0) |
| What each does | DB2 `SpellEffect` of that spell and of those it triggers: healing (effect 10), mana (30), regeneration while seated (auras 84 and 85, per 5 seconds, times `SpellDuration`), a bandage's ticks (aura 8), stats (auras 29, 13, 34, 57, 69, 85, 99, 124, 135, 161, 290, 418, 674). Aura 227 of the "Well Fed" food hands its own amount to the buff it triggers |
| Oils, stones, poisons, lures | the enchant the spell puts on (effects 54, 360): DB2 `SpellItemEnchantment`; the weapons a stone fits: DB2 `SpellEquippedItems` |
| What each needs | DB2 `ItemSparse`: `RequiredLevel`, `AllowableClass`, `RequiredSkill` and its rank, `MinFactionID` and its standing |
| Made by whom | DB2 `SkillLineAbility`, `SkillLine`: a class's skill line (conjured) or a profession's |
| Left out | what works only in some areas (`SpellCastingRequirements`) or only in battlegrounds (`SpellMisc` `Attributes_3` 0x800), items named as tests, resistances |
| Nobody's (1.15.14, flag `x`) | sets made for test characters, by their ids side by side: 287958-287980 and 288896-288900 (level 1 copies of high level potions, food, stones), 289081-289088 (the "Endless" elixirs); and what's made only by a recipe that takes an item the client has no more or names as deprecated (DB2 `SpellReagents`: Crystal Infused Bandage). Never listed unless you have one, though QuestieDB names droppers for four of them |
| Counted beside each other (1.15.15) | flag `g`: the Blasted Lands' by the cooldown category they share (103), drinks by their spell's Inebriate effect (100), what a hit sets off (aura 42 on you, its chance from `SpellAuraOptions`), a mage's scrolls for a weapon by their class. Only the flasks' texts name a limit ("You can only have the effect of one flask at a time") |
| Hyjal's flasks (1.15.15) | flag `h`: aura 4's points in per cent, of what the empty aura after it says (54 hit, 290 crit, 240 expertise, 342 haste) |
| Only a closed raid's (1.15.15, flag `x`) | made by a recipe that wants the Zandalar Tribe's favor (`ItemSparse` `MinFactionID` 270, Zul'Gurub: the Brilliant oils, Major Troll's Blood); by hand Deadly Poison V (Ruins of Ahn'Qiraj) and Dirge's Kickin' Chimaerok Chops (QuestieDB: quest 8586, the Brood of Nozdormu's chain). Live, a quest wanting either standing gives nothing. Wowhead's raid page names Onyxia's Lair as the only returning raid at launch: look again when another opens |
| Known without Questie (1.15.15, flag `o`) | Rumsey Rum Black Label and Dark, Scroll of Cat Familiar, Scroll of Imbue Greater Frost: their Wowhead pages have a source, QuestieDB none |
| Another season's | items past 100000 that WoW Classic Era's `ItemSparse` (1.15.8.66129) has too: Season of Discovery's. Listed only when Questie knows where one is from, or you have it |
| Where each is from | live: Questie's item data while it's installed |

Checked by hand on December 26, 2026 (1.15.14), nothing taken from them: Wowhead's item pages (each of those four says
"This item is not available to players"; the other new items asked about have a source), and the picks for every
specialization at 60 against the guides of Skycoach, RankedBoost and Warcraft Tavern.

Again for 1.15.15, by hand, nothing taken from them: Wowhead's "Enchants & Consumables" guides of 19 specializations. They
settled how the buffs count together ("Elixirs / Juju, limit: 1 per buff type"), that Fortitude, Arcane Intellect and
Divine Spirit take the place of an elixir's Stamina, Intellect and Spirit, and what the list hadn't.

The amounts are the averages the client states. The durations of the stat elixirs are the server's to change (a hotfix
of December 11, 2026 made them an hour): Terminal doesn't say them.

## Items by what they do

`IU.DATA` in `Providers/ItemUses.lua`, from `gen_data.py uses` (1.16.12), for `@itemuse`, `does:` and "items that let me walk
on water". Only ids and numbers: what an item does in full is its own tooltip.

| What | Where from |
|---|---|
| What it does | DB2 `ItemEffect` (`TriggerType` 0 used, 1 worn) and `SpellEffect` of its spell and those it triggers (1.60.1.71619): auras 104 water walking, 82 water breathing, 58 swimming, 105 slow fall, 31 speed, 18 and 16 invisible, 17 and 19 seeing it, 44 and 45 tracking, 56 and 36 another shape, 74 reflection, 39 immunity, 12 stun, 26 root, 7 fear, 77 immunity to a mechanic; effects 252 teleport, 18 and 113 resurrect, 33 open a lock, 38 and 108 dispel |
| What a script does | `USE_MORE`, by hand from the item's own text in `Spell` (the engineers' transporters, soulstones, the Alarm-O-Bot) and, for Noggenfogger Elixir, the spells of its name |
| Left out | quest items (but the three of `USE_KEPT`), recipes, books, mounts, what works in some areas only (`SpellCastingRequirements`), items named as tests or unused |
| Lasts, level, skill, classes | `SpellDuration`, `ItemSparse`; the side, by the item's name (the client marks none) |
| Where it is from | asked at runtime as the consumables': Questie, and `SkillLineAbility` for what's crafted |

## Damage rotations

`RO.LISTS` in `Providers/Rotations.lua` (1.16.16), for `@rotation` and "fury warrior rotation": the order each of the 20
damage specs casts in, on one target and on several, and when its cooldowns go. It is written by hand, in Terminal's own
words: which spell, in which place, on what condition. No guide's text is carried, and Enter on a row gives the guide's
address, where the reasons are.

| What | Source |
|---|---|
| The order and the conditions | Wowhead's WoW Forever guides, `wowhead.com/forever/guide/classes/<class>/<spec>/rotation-cooldowns-pve-dps`, each opened one at a time in a browser and read on 29 December 2026, no script (the player's own choice of source). `date` in each list is the guide's "Updated" |
| Checked against | Method's, `method.gg/wow-forever/class-guides/<spec>-<class>/rotation-and-playstyle`, the same day. They agree on what is cast; where the order or a number differs (Fury's Execute before Whirlwind, Arms' Overpower first, a few rage and mana limits) Wowhead's is kept |
| The spells' ids | `gen_data.py rotations`: DB2 `SpellName`, `Spell` (the rank), `SkillLineAbility` (the class), `TraitDefinition` (talents), `SpellCooldowns`. A name the class doesn't have in the client's build stops it |
| Names, icons, tooltips, what you know | the game, live |

To bring a list up to date: read its guide again, change the steps and the `date`, then `python tests/gen_data.py rotations`.

## Not used

- Wowhead: its robots.txt doesn't allow automated reading, and it has no public interface. (Single pages are looked at by
  hand to check a doubt; the rotations' order above is the one thing taken from it, read by hand.)
- Other addons' tables: Terminal doesn't copy another addon's data. Where another addon has what Terminal needs
  (Questie's dungeon doors), Terminal reads it in the game through that addon's public interface, and says so in chat
  when it can't. OneForAll - Forever has no interface: its tables (Library Books, hunter pets, the armory, the
  Merchant's Favor recipes, boats and roads, drop chances, gear value, the reagents' skinning, fishing and disenchanting
  sources, the raid bosses' abilities) are read in the game from its namespace, each
  checked first, while it's installed (Providers/Integrations/OneForAll/OneForAll.lua), never copied into Terminal.
  AtlasLoot's token data (what a token turns into) is read through its `AtlasLoot.Data.Token` functions in the game,
  and its item sets (without OneForAll, 1.4.9) through `AtlasLoot.Data.ItemSet` and its set pages; a dungeon set's class
  is read from the columns those pages lay the classes in (Providers/Integrations/OneForAll/Armory.lua's A.ClassGrid).
  The Library Books without OneForAll (1.4.7) are QuestieDB's own quests and objects, picked out by their shape (a
  quest a Librarian or the Special sort's object starts), read in the game; QuestieDB's base data (`Quest.GetRaw`)
  gives the sort its WoW Forever corrections change. Their reward tiers (1.5.2) are the quests a Librarian gives that
  start at no object and are of the Special sort; how many books each takes is the number in its objectives text (its
  WoW Forever correction in English, QuestieDB's translation on another client language: 1.5.7), else its level.
  Auction house prices come from TradeSkillMaster's `TSM_API` (1.5.1) and Auctionator's `Auctionator.API.v1`, and
  DungeonJournal's sources and favourites from its namespace global (1.5.3), all read in the game while installed.
