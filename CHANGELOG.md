# Changelog

## 1.16.23 (in testing)

- **Rotations in sections.** "Fury warrior rotation" lists its steps under headings: Before the pull, Opener, One target,
  Cooldowns, Several targets. Each heading says how to read what's under it, the steps no longer repeat the spec and the
  part on every row, and several targets count from 1 again. With several specs listed, each heading says whose it is.

## 1.16.22 (in testing)

- **The loading wheel's tooltip** says each thing once: two lists waiting for item names showed "Loading item names..."
  twice.

## 1.16.21 (in testing)

- **Plain searches cost less again**: a line is no longer held against every phrase of "items by what they do" when none of
  its words begins one. A search that falls back to close spellings no longer runs over its share of a frame.

## 1.16.20 (in testing)

- **Item names.** Gear from OneForAll's planner and faction rewards take the game's own name once it arrives, and go when the
  server has no such item. `@loot` says when it leaves rows out because their names are still loading. Lists stop saying
  "Loading item names" as soon as Questie names the rest.
- **"-word" on boats, camp features, footlockers and Writs** leaves out what it should: "boat -darkshore" still listed
  Darkshore's.
- **Filters and `.explain`.** The new lists' filters are suggested where they work, and `.explain` says `does:`, `spec:`,
  `part:`, `build:`, `boss:`, `fish:`, `buycost:` and `is:newlook` in words.

## 1.16.19 (in testing)

- **Craftsman's Writs, reviewed.** A row says how many the Writ asks for in words ("asks for 5", or "2/5" with some already
  yours). Enter opens your bags when they are closed, and Shift+Enter opens the map on who takes it.
- **Camp features, reviewed.** "Which camp feature gives strength" answered nothing in Simple mode. Also understood: "camp
  crit", "tier 3 camp features", "who teaches fish bowl". Enter on one whose blueprint you carry did nothing.
- **Lockpicking.** "How do i level lockpicking", "lockpicking spots" and "footlockers i can open" are understood, and the
  list says when Questie is still loading.
- "Which alt has the lowest rested xp" put the most rested first. "Rep with argent dawn" is understood.

## 1.16.18 (in testing)

- **Items by what they do, reviewed.** The other side's battleground boots are no longer listed, armor you cannot wear is
  not called usable, soulstones are a warlock's, and Free Action Potion says it prevents stuns: it frees you of none.
  Recombobulators break polymorph, and the Net-o-Matic holds in place.
- "Do i have anything to walk on water" looks in your bank too; "what breaks fear", "how can i run faster" and "which
  disguises do i have" are understood; "what spell cures poison" is about spells again. New: `is:owned`.
- **Looks you miss, reviewed.** "I need to look at my quests" and "look up new recipes" are no longer taken for it; "missing
  transmog by boss" counts by boss. A piece the game has not loaded yet is corrected as soon as it is.

## 1.16.17 (in testing)

- **Rotations, reviewed.** "Mage aoe", "how to play fury warrior", "affliction warlock dps", "what should i cast as a
  frost mage" and "rogue rotation on 3 targets" are understood; "fire mage opener" shows what to cast before the pull;
  "tank rotation" says only damage specs have one; "fire warlock" is Destruction.
- "My rotation" follows your talents again when `.weights` holds weights of your own.
- Warlocks: the demon steps say which demon to sacrifice and which to keep out. Arcane's Fireball is Rank 1 in its tooltip
  and link too. Below level 60, the line under the results says the guide is for level 60.

## 1.16.16 (in testing)

- **Damage rotations for every spec.** "My rotation", "fury warrior rotation", "frost mage aoe rotation", "combat rogue
  opener": what each of the 20 damage specs casts first, on one target and on several, with when each step is due and what
  you do not know yet marked. Enter gives the Wowhead guide it follows. Some specs have a second way to play, which the
  line under the results names ("frostfire mage rotation"). In Advanced mode: `@rotation` with `spec:`, `class:`, `part:`
  and `build:`. (A new file: restart the game once.)

## 1.16.15 (in testing)

**Loot that was missing until the game named it**
- The names of WoW Forever's own dungeon loot come only from the server, slowly, and `@loot` left those items out until then
  without saying so: a player's list had 4,686 rows of about 8,200. They are listed by Questie's (or QuestieDB's) name at once,
  and by the game's own as soon as it is in. The looks you are missing in a dungeon are counted over more of its loot, too.
- An item the server says it does not have is not listed, whatever Questie calls it.
- `.selftest` says how many loot items still wait for the game's name.

## 1.16.14 (in testing)

**Craftsman's Writs and lockboxes were empty at first**
- `@writ` and `@lockbox` showed nothing until the game had sent the name of every item in them, up to ten seconds, and did not
  say so. Their names now come from Questie (or QuestieDB) until the game sends its own.
- Without Questie, these lists and `@crate` say "Loading item names..." while they wait, and `.selftest` waits for them instead
  of counting 0 rows.

## 1.16.13 (in testing)

**Looks you do not have yet**
- "Looks im missing from scarlet monastery", "missing transmog", "which dungeon has the most looks im missing", "uncollected
  appearances in my bags": gear whose appearance you have not collected and your class can. The game's own Appearances window
  shows only the ones you have.
- Another item with the same look counts as having it.
- Advanced: is:newlook on `@loot` and your own lists of items, `@loot is:newlook | group by dungeon`.
- `.selftest` checks it: nothing you wear may be said to be a new look.
- A new file: restart the game once after updating, a reload is not enough.

## 1.16.12 (in testing)

**Items by what they do**
- "Items that let me walk on water", "how can i breathe underwater", "what cures poison", "items that break stuns", "items that
  teleport", "how to turn invisible", "disguises": 28 things an item can do, from the game's own data, not from its name.
- Each row says how long it lasts, what it needs and where it comes from. What you carry is first, then what you can use now.
  Only what can be had is listed (with Questie), and only your class's and your side's trinkets.
- "Do i have anything that teleports", "trinkets that break fear", "items i can use to see stealthed players".
- Advanced: `@itemuse`, and the filter does: on your own lists too (`@item does:teleport`).
- A new file: restart the game once after updating, a reload is not enough.

## 1.16.11 (in testing)

**What every camp feature does**
- `@camp` and "camp features" list all of them, not only the ones you know: yours first, then what gives each buff, with the
  amount at your level ("+27 Spirit"), the profession, tier and skill. The tooltip has the game's own text.
- Enter on one you do not know shows where its blueprint drops, or who teaches it.
- "Which camp feature gives crit", "campfire buffs", "what does the fish bowl do", "camp chair", "my camp features".
- Advanced: `@camp` with is:known and is:unknown. In other languages your own camp recipes are found too.

## 1.16.10 (in testing)

**Where to level Lockpicking**
- "Where can i level lockpicking" lists the footlockers and other locked chests that give a skill point at your Lockpicking,
  the surest first: the skill each needs, its zone and how many spots there are. None yet: the next ones, and how much more
  you need.
- "Footlockers", "footlockers in wetlands", "nearest footlocker". Enter shows the spot nearest to you on the map, Shift+Enter
  pins it; the tooltip lists the others.
- Advanced: `@footlocker` with is:skillup, is:openable, sort:need, sort:distance. Needs Questie, which knows where they stand.

## 1.16.9 (in testing)

**Your alts and new reputations, asked plainly**
- "My alts", "my characters", "which alt has the most rested xp", "my highest level alt" list your characters' experience;
  the most rested is by the share of a level, and `sort:rested` sorts by it.
- "Argent dawn reputation" for a faction you haven't met lists the quests that give reputation with it. One you have met
  still shows your standing.
- The client's own "DND FLAG" quests are no longer among the quests giving reputation.

## 1.16.8 (in testing)

**Craftsman's Writs**
- "Craftsman's writs" lists the ones you haven't handed in, the cheapest to fill first: "in your bags", what the mats cost when
  you know the recipe, or what one costs at the auction house, whichever is less.
- "Writs i can craft", "cheapest writs", "alchemy writs", "expert writs", "my writs", "which writs can i turn in" narrow it.
- The tooltip says how many the customer wants (the game's own number), both costs, what the Writ itself sells for, the
  reputation and who takes it (with Questie). Enter shows where to get the item, Shift+Enter who takes it, on the map.
- Advanced: `@writ` with is:todo, is:done, is:carried, is:fillable, is:learned, is:craftable, prof:alchemy, sort:buycost.

## 1.16.7 (in testing)

**What it costs, on the row**
- An item bought with undermine reals, Merchant's Favor or prize tickets shows its cost in every search, "undermine reals" too,
  where the page's name stood twice.
- Sort has "What it costs" for them (it was "Price in tokens"): the cheapest first, picked again the dearest first.
  "Cheapest undermine reals" and "undermine reals by cost" do it in words.

## 1.16.6 (in testing)

**Raid boss abilities** (with OneForAll)
- "Onyxia abilities", "what does bandalar do", "hyjal boss abilities" and "raid boss abilities" list what the bosses of Barrow
  Deeps, Hyjal Summit and Onyxia's Lair cast, each with the game's own text. "Who casts flame breath" finds the boss.
- Enter shows an ability's Wowhead page, Shift+Enter links it in chat.
- A boss OneForAll has no abilities of is said so.
- Advanced: `@bossability`, `boss:onyxia`, `boss:hyjal`.

## 1.16.5 (in testing)

**What a currency buys**
- "What can i buy with undermine reals", "what do prize tickets buy" and "what can i buy with merchant's favor" list what
  AtlasLoot says each buys, the cheapest first, with the price on the row and how many you have at the bottom. They found nothing.
- "What can i buy with 100 reals" lists what that many are enough for.
- An item bought with one of them says its price in its tooltip.
- Advanced: `buywith:undermine_reals`, `buywith:reals:100`, `sort:buywith`.
- AtlasLoot's loot is indexed again once, at your next login.

## 1.16.4 (in testing)

**Fishing in a zone**
- "Fishing skill for feralas", "what can i fish in tanaris" and "fishing here" answer with that zone's fishing skill beside
  yours, then the fish OneForAll knows are caught there. They found nothing.
- "Where to fish stonescale eel" and "where do i catch stonescale eel" list the zones it's caught in, with the skill each needs.

## 1.16.3 (in testing)

**Where to learn a weapon skill**
- "Where to learn swords", "who teaches staves", "where do i learn two-handed maces" and "teach me daggers" list the weapon
  masters who teach it, the nearest first. They offered things called so: Swordsmith Mitts, a scale, a loot page.
- One-handed and two-handed are told apart. "Weapon trainer", "weapon master" and "swords trainer" work in Advanced mode too.

## 1.16.2 (in testing)

**What to cook for profit**
- The answer is easy to see: the best dish is on top in gold, "Best: Barbecued Buzzard Wing", and listed once.
- Rows are short enough not to be cut off: what one craft brings and what 20 of them do, and "to a vendor" where that pays
  more. "What can i craft for profit" too, which marks its best as well.
- The sum behind a row is in its tooltip, line by line: the price, the auction house's cut, the mats, the profit and how many
  sell in a day. The best dish's also has your Master Chef and Bartering ranks and what more ranks would bring.

## 1.16.1 (in testing)

**What to cook for profit**
- New: "what should i cook for profit" (also "chef profit", "most profitable food") names the best dish to cook from the
  recipes you know, with what one brings and what a day of it does, then lists the others in that order: after the mats
  and the auction house's 5% cut, which each row shows.
- The Legacy Tree is counted: Master Chef's chance of one more dish at the rank you have, and Bartering's cheaper spices. A
  line says what the ranks you haven't taken would bring, and how many Legacy Points you have to spend.
- A day is 20 crafts, or as many as sell in one, by TradeSkillMaster's region average: a dish that hardly sells doesn't come
  first for a high price. Auctionator has no sales numbers: with it alone, 20 of each. In Advanced mode: `sort:daily`.
- "What can i craft for profit" and what a craft costs are closer to the truth for every profession: thread, vials, dyes,
  flux and spices count at the vendor's price; one auction far above the usual price no longer makes a craft look rich; and
  what a vendor pays counts when it's more than the auction house.

## 1.16.0

Terminal 1.16: consumables and crafting. What to drink, eat and oil your weapon with for your specialization, and the cheap
way to do it; what a craft costs, what it brings, and what your alts can make; and where items lead: the quests that want
them, the containers that hold them.

**Consumables**
- New: "best consumables" lists the set to be prepared with for your specialization, all of it counting together: flask,
  elixirs, Juju, food, weapon stone or oil, poisons and more, with one or two others beside each pick that do the same. It
  has only what gives you stats, that you can use at your level and that can be had in the game now. Compared with
  Wowhead's class guides.
- "cheap consumables": the same set by what gives the most for its price, with what one of each comes to.
- "best healing potion", "best agility food", "best sharpening stone", "best bandage", and "cheap ..." of each: one kind.
- Judged by your `.weights`, talents or Pawn scale. Where each is from needs Questie or QuestieDB; prices need
  TradeSkillMaster or Auctionator. In Advanced mode: `@supply`, `is:best`, `is:cheap`, `purpose:agility`, `sort:strongest`,
  `sort:buycost`, `buycost:<1g`, `strong:you`.

**Crafting**
- "mats for thorium belt" says what each mat costs and what those needed come to; the footer adds the craft up and what's
  left to buy, with TradeSkillMaster or Auctionator. A mat a vendor sells for less counts at the vendor's price.
- "mats for 5 thorium belts" counts for several, and a craft that makes several at once takes only the casts it needs.
- "raw mats for arcanite reaper" (`> rawmats`) goes down to what's gathered: bars as ore, bolts as cloth.
- "mats for enchant boots agility" lists what an enchant takes, and "what uses strange dust" the enchants that take it.
  **Find mats** is in the right-click menu of enchants, recipes and crafted items.
- "what can i craft for profit" (`@recipe sort:profit`, `profit:>50s`): what one brings on the auction house, less its cut
  and the mats. "cheapest boots enchant", "cheapest way to level tailoring" (`sort:craftcost`, `craftcost:<1g`).
- "which alt can make thorium belt", "what can my alts craft" (`@altrecipe`): your other characters' recipes, once their
  profession windows were opened with Terminal installed.
- Mats are asked of the game first, so a recipe you don't have shows Forever's amounts; some were the old game's.

**Quests and items**
- "what quest needs wool cloth" (`> quests`) lists every quest that asks for an item and the one it starts, with where you
  stand on each. "what uses wool cloth" lists them too.
- "what quests does marshal dughan give": an NPC's quests, given and turned in. "what quest does an unsent letter start".
- "what is in big-mouth clam" (`> contents`): what a clam, a lockbox, a chest or a vein can hold.

**Fixed**
- "quest items i no longer need" could call an item no longer needed that another quest still asks for.
- "who teaches fishing" in Advanced mode gave an enchanting formula, not the fishing trainers.
- "legacy rewards" and the PvP ranks' rewards were missing from their lists.
- "Disenchant" was listed as an enchant.
- `.selftest` could call QuestieDB failed when its list was only still being read.
- "riding trainer" and "where can i learn riding" gave a pair of enchanted gloves in Simple mode, not the riding trainers.

**For this repository**
- Translations: German, French, Spanish, Russian and Chinese for every new text.
- New files since 1.15.0: restart the game after updating (a /reload isn't enough).

## 1.15.0

Terminal 1.15: a review of the whole addon and everything it found. More questions understood in more wordings, the
game's data read from the current client, steadier sharing with friends, flight paths in every language of the game, a
smoother start after login, and `.selftest`, which checks that the game gives Terminal what it needs.

**Questions**
- New: "how do i get to hyjal" (its map, flight points and entrance) and "vendor sells refreshing" (the vendors, nearest
  first; needs Questie or QuestieDB).
- More wordings: "what level do i learn frostbolt", "what level does priest get fortitude", "what level for deadmines",
  "how much xp do i need", "how do i raise my rep with timbermaw", "where does <quest> start", "what quests are in this
  zone", "how do i get bigger bags".
- What you carry: "how many iron bars do i have", "do i have any healing potions" count singular and plural names, and
  "how much ore do i have" lists only ore. "You don't carry ..." is said only of real items; "how many auctions do i
  have" shows your auctions.
- "Where to get ..." finds items only Questie knows from part of their name ("where to get black lotu"), with a pick when
  several fit.
- "raid quests" are quests for raids; "my raid's quests" and "raid quests to share" are your group's.
- "how do i share a quest", "how do i see my mail", "how do i learn new recipes": the game's answer comes before
  Terminal's help.
- "Did you mean" knows every question Terminal answers, catches a slip in a short word ("free kyes"), and offers a
  corrected line only when it leads to something.
- Plain words that only look like a chain ("how do i get timbermaw rep", the quest "Gathering Materials") are searched
  when nothing is called that.

**Searching**
- A step after a `|` takes filters: `| q:rare+`, `| q:rare|epic`, `| is:boe`, `| -q:poor`, `| standing:honored+`.
- Quality (`q:`, `| group by quality`) is known before the game has sent the item, so a list is whole sooner. `-q:rare`
  leaves out items that can't be judged yet, and the footer and `| count` say when item data is still missing.
- `type:bow` no longer lists crossbows. `within:`, `dist:` and `bonus:here` follow you as you type on.
- **Alt+`** writes each everyday word with its own filter.

**Lists**
- Quests to drop: the game is asked first whether a quest can be abandoned, and the chat line says which ones really
  left your log and names any the game kept.
- `@addon`: Enter opens the addon's own minimap button, never another addon's (Atlas opened AtlasLoot).
- Spells: cast time, cost, range and cooldown are read again after a talent, another spec, a level or a new rank; they
  stayed the first ones read, all session.
- Statistics since login no longer count numbers the game sent late as gains. Coins the game writes as icons read as g, s
  and c.
- `@cvar` lists each setting once (five were listed twice), with the current client's words.

**The game's data** is made from the current client (1.60.1.71619): "Played in the WoW: Forever Beta" is no longer a
Legacy challenge to do, Duskwood no longer counts as a swamp for area bonuses, and the last areas without a name have one.

**Smoother**
- What Terminal reads after login is spread over more frames, one thing at a time: Attune's attunements held one frame for
  65 to 80 ms, the `@loot` list for 45 to 70 ms.
- The first question about a faction's reputation or who gives a quest no longer stutters.
- `| group by`, `| sum`, `| except` and `| also` on a long list are worked out over several frames.
- Reputation rewards are made again only when a standing really moved, not after every kill, and a changed action bar
  redoes only its own keybinds.

**Terminal: Share**
- Each place keeps its number for the session: an item moved is sent as that item, not as your whole list again. With more
  items than a friend can be sent, what's in your bags goes first, and it says "sharing 2954 of your 3501 items" once.
- Making, joining or inviting to a group says what you share there, your location too when it's on, and how to change it.
- A friend who crashes or logs out without a goodbye is dropped within about two minutes, not thirty.
- After `.share decline`, the same person's invite stays quiet for ten minutes; `.share settings invites off` ignores
  invites.

**With other addons**
- Flight paths work in every language of the game.
- When a search needs another addon, the footer names every one that would do ("QuestieDB or Questie"), and says when the
  one you have can't be used.
- AtlasLoot: a loot module that couldn't be read is said in `.integrations` and tried again at your next login. Boss
  tooltips and drop chances are there right after login. The loot index is built once more after this update.
- A part that moved in a new version of QuestieDB or OneForAll is said, not quietly empty.

**Commands**
- `.selftest` checks, in the game, what Terminal takes for granted about it, and shows the result in a window to copy. It
  only reads: nothing is opened, pressed or sent.
- `.report` holds the errors Terminal caught itself and what `.selftest` found. No line it or `.debug log` copies carries
  another player's name.
- `.forget <alt>` drops everything Terminal kept of that character, and never of the one you're on: with your own name it
  dropped your mail and auctions.
- `.theme reset` resets the look only. The options panel's "Reset to defaults" still resets everything, and asks first.
- `.bind` says what a key does already before taking it: the same line again binds it. It takes `ctrl+shift+f` as well.
- `.help advanced` and `.filters` open in a window to read.
- New players: Enter on the first hint, "try: .tour", starts the tour. A character with its own key bindings gets
  Terminal's keys too when they're free.
- `.console`: `grep`, `sed`, `awk` and `less` read `\b` and `{2,3}`, `grep -w` works with `^` and `$`, and `awk`, `sort`
  and the other pipe commands no longer hold the game on long lists.

**For this repository**
- A README, `tests/real_addons.py` (Terminal checked against the addons installed on your computer), and more in
  `docs/PROVIDERS.md`: `namesOnly`, `more`, `follows`, `idleDrop`, `secondaryStaysOpen`.
- Translations: German, French, Spanish, Russian and Chinese for every new text.
- A new file (SelfTest.lua) since 1.14.0: restart the game after updating (a /reload isn't enough).

## 1.14.0

Terminal 1.14: your statistics (`@statistic`) and what moved since you logged in; a keybinding helper (free keys,
what a key does, spells on your bars with no key) and copying keybinds between your characters; broken macros; quests
by the experience and money they give, and "will my quests level me". With minimap buttons hidden at every login,
QuestieDB asked for by name, and the fixes of a bug, quality, consistency and speed pass over all of it.

**Your statistics** (`@statistic`, also `@stat`; the player's pick from the December addon survey)
- One row per statistic the Character window's Statistics tab lists (Total deaths, Creatures killed, Gold looted,
  Largest hit dealt, each boss's kills...), with its count and its category; never counted ones greyed. The list and
  counts are the game's own (`GetStatisticsCategoryList`, `GetStatistic`), read again when the game says one moved.
- Questions: "how many times have i died", "how much gold have i looted", "my statistics", "deaths statistics".
  `sort:count` puts the biggest first (money counted in copper), `count:>100` keeps the big ones.
- Enter opens the character window and points at the Statistics tab, or at the statistic (scrolled to) once the tab
  shows; Shift+Enter puts "Total deaths: 42" in the chat box (money as money). Simple mode: Character.
- Since login: a moment after each login (not a /reload) Terminal keeps every counted statistic's number for the
  character (saved data, its own group: "your statistics at login"). A statistic that moved since says so on its row
  ("45 · +3 since login · Deaths"); `is:changed` and `since:login` keep those, `sort:change` puts the biggest move
  first, the bar's Sort offers "Since login". "today's stats", "stats this session", "what have i done today", "how
  many times have i died today".

**A keybinding helper** (the player's pick: "free keys", "spells on my bars without a key", "what's on F")
- The keys nothing is bound to are `@keybind` rows of their own (`is:free`): letters, digits, F1-F12 and the
  punctuation keys, alone and with Shift, Ctrl or Alt. Enter starts Quick Keybind Mode. "free keys", "free ctrl keys".
- What a key does: `bind:ctrl-f` (exactly), `bind:f` (with any modifier). "what's on f", "what does shift 2 do".
- An action button's binding row says what the button holds now (a spell, an item, a macro's name), so "`@keybind`
  fireball" finds the key Fireball is on. `is:unbound`: actions with no key ("unbound keybinds").
- `@spell is:nokey`: spells on your bars that no key presses, a macro counting for every spell it casts. "spells on my
  bars without a key".

**Copy keybinds between characters** (the player's pick)
- Each character's keybinds are kept (saved data, its own group: "your characters' keybinds") at login and a moment
  after they change.
- "copy keybinds from <name>", "compare keybinds with <name>": one row per action that differs, saying theirs and
  yours; Enter copies that one, the top row all of them. Actions of addons this character doesn't have are left as
  yours. Keys moved between actions are let go first, so none is lost; the row says whose key it took.
- "undo keybind copy" puts back yours as they were before this session's first copy. Nothing changes in combat; with
  account-wide keybinds the footer says a copy changes them for every character using them.

**Broken macros** (the player's pick)
- `@macro is:broken`: macros with a `/cast` or `/use` line (`/castsequence`, `/castrandom`, `/userandom` too) naming
  something you neither know nor have: not a spell of yours or your pet's, not an item you carry or wear (by name or
  `item:<id>`), not a mount or toy of yours. Conditions, `!`, a rank and `reset=` are dropped; slot numbers aren't
  names; one reading of macros for this, "spells not on my bars" and `is:nokey`.
- The row says the first line that won't work, in red ("line 2: Pyroblast isn't a spell you know or an item you
  have"); its tooltip lists every one. "broken macros", "macros that don't work".

**Quests by experience and money** (the player's pick)
- `xp:>2000` and `sort:xp` for your quest log (`@quest`) and Questie's quests (`@questie`): the experience each gives
  you now, as its tooltip says it; sorted so, each row says "+3,450 xp". `pays:>1g` and `sort:pays`: the money a quest
  pays, where the game knows it. `sort:money` stays vendor value; `reward:` the quests' reward items.
- Questions: "best xp quests" (the quests you can take now), "best xp quests for level 30", "quests that give 1000
  xp", "best xp quests in duskwood", "my best xp quests", "quests that pay the most". At the level cap the footer says
  quests give no experience and your log sorts by money.
- "will my quests level me", "can i level from my quests": your log by experience, the footer adding up what they
  give against your next level ("Ready to turn in: 2 give 1,650 xp, 1,350 short of level 31 · Your quests: 3 give
  5,100 xp, enough for level 31").

**Minimap buttons hidden at every login** (the player: "a `.minimap hide always` command")
- `.minimap hide always` hides every addon's minimap button now and after every login; `.minimap show` turns it off.
  Also a setting: "Hide minimap buttons at login" (`.set minimapHide on`, the options), which hides them as soon as
  it's turned on. Buttons whose addon has no setting Terminal can reach (ItemSwap's, GlowingBars') no longer come
  back at each login; nothing is hidden in a fight (after it instead).

**QuestieDB asked for by name** (Terminal's issue #1, from QuestieDB's author)
- With QuestieDB 1.1.12 or later, Terminal asks it for its library with `GetLibQuestieDB(6, "Terminal")` (contract
  6) instead of reading its `LibQuestieDB` global, which is going away. If it refuses, `.integrations` says why and
  Terminal reads nothing from it. An older QuestieDB is read through its global. `## OptionalDeps: QuestieDB`.

**Fixed** (a performance, bugs, quality and consistency pass over everything since 1.13.0)
- Statistics: Enter no longer closes the character window open on its Character tab; thousands marks either way;
  "since login" counts from this login at once (not the last session's start); "how much gold do i have", "how many
  quests have i got" are the gold's and items' questions again.
- Keybinds: "open keybinds" opens them again; the copy question needs "copy", "compare" or "import" or a character of
  yours ("the key of karazhan" isn't it); a record read before the bindings loaded isn't kept.
- Quests: "best xp quests for my level" lists quests you can take, not your log; a level compared ("... above my
  level") or a place isn't the experience question; `sort:xp` after a question says each row's amount.
- Broken macros: a condition with a comma or an item name with a comma no longer reads as broken; companion pets'
  names don't count.
- Speed: `is:nokey` reads the bars once a search; a quest's experience is forgotten only on a level up or for that
  quest; spell names for macros are read again only when the spell list is; statistics' numbers and name stems kept.
- The empty prompt's "try:" hints know the new features, each only where it's of use to this character.
- Translations: German, French, Spanish, Russian and Chinese for every new text.
- A new file (Statistics.lua) since 1.13.0: restart the game after updating (a /reload isn't enough).

## 1.13.0

Terminal 1.13: pre-raid BiS lists from OneForAll or AtlasLoot; gear searched by its effects (procs, Use: effects, run
speed, the spell it improves, weapon skills, "dodged or parried"); `.sources`, which addon answers first where two
can; with OneForAll, when the boats and zeppelins leave. With the fixes of a whole-addon bug, quality, consistency and
speed pass.

**Pre-raid BiS lists** (`@bis`; the player: "check against AtlasLoot and OFA and see if you can find their BiS lists",
then "Atlasloot now has BiS lists; use it as a fallback if OFA is not installed")
- OneForAll's lists (6.10 or later, its public API: wowtbc.gg's pre-raid lists for WoW Forever), else AtlasLoot's
  BestInSlot lists (its AtlasLootClassic_BiS module, the latest phase it has), read while installed, never copied.
- `@bis` lists your class's specs, a row per item: its spec, slot, "BiS" or "alternative N", where it drops
  (`@loot`'s boss and instance, or OneForAll's planner) and "worn" or "yours". Every slot's pick first, then every
  first alternative, then the second... (the player: "bis > alt1 > alt2"). Enter links it in chat; `is:done` /
  `is:todo`: whether you have it.
- Your spec: the tree picked in `.weights` (bear is Feral Tank, cat Feral DPS), else your talents'. `is:bis` keeps the
  items on your spec's list on any list (`@loot is:bis`); `spec:fury` another spec; `slot:trinket`, `slot:boots`,
  `slot:2h` on its rows.
- Questions: "my bis", "bis for my spec", "bis i'm missing", "bis trinkets", "best in slot rings", and another class's
  lists, "bis for fire mage".
- The tooltip, the footer and `.integrations` say whose lists they are. AtlasLoot's are read when first asked, out of
  combat (in combat `@bis` says it loads after, and is made again then).

**Gear by what it does** (the player: "searching for 'reduces chance to be dodged and parried' style gear, and also for
gear that gives weapon skill bonuses", then "build for all of those")
- Read from each item's own tooltip with `bonus:` (the same background reading of `@loot`, kept between sessions, read
  again for a new client build), English wording only:
  - `stat:expertise` ("Reduces the chance for your attacks to be dodged or parried by 2%", with a number the percent);
    `stat:weaponskill`, `stat:daggerskill`, `stat:swordskill`... (with a number the points). Set bonuses count.
  - `is:proc` (chance on hit, when struck), `is:onuse` (a Use: effect; a potion's doesn't count), `is:speed` (run,
    mount or swim speed; not attack speed, nor a proc that slows a foe).
  - `affects:renew`: gear whose Equip:, set or Use: line names that spell, ability or school ("Increases the duration
    of your Renew spell"); `affects:mine` one of your spells, `affects:any` any.
- Simple mode: "dodged or parried", "dagger skill", "trinkets with a proc", "boots that increase run speed", "helm with
  a use effect", "helm that improves renew", "improves the duration of renew", "gear that improves my spells".
- The game already reports an Equip line's crit, hit and attack power as stats: `stat:crit` and the rest find them.

**Which addon answers first** (`.sources`; the player: "allow users to specify which sources they prefer for priority
in Terminal; can be a dot setting")
- Where two addons can give the same thing, `.sources` lists the order Terminal asks them in and which one answers now
  (one not installed is passed over): `bis` (OneForAll, AtlasLoot), `prices` (TSM, Auctionator), `upgrades` (Pawn's
  scales, OneForAll's gear value), `itemsets` (OneForAll, AtlasLoot), `books` (OneForAll, QuestieDB).
- `.sources bis atlasloot` puts one first; `.sources bis reset`, `.sources reset` go back. Kept for every character;
  `.weights`, `.integrations` and the tooltips say which one is answering.

**When the boats and zeppelins leave** (with OneForAll; the player: "tied to having OneForAll")
- A boat's, zeppelin's, airship's or the Deeprun Tram's row (`@transport`, "boat to auberdine") says when it leaves
  ("leaves in 1:23") or comes in ("arrives in 4:05"), counting down while it shows; "when does the next boat to
  auberdine leave" asks it. The times are OneForAll's own answer, asked while it's installed.

**OneForAll's public API first**
- Where OneForAll's public API (`OneForAll_API`) covers what Terminal reads, Terminal asks it first: its window's tabs
  in `@panel`, its "Thank players who buff you" option (`.set thankBuffs` leaves thanking to it), the BiS lists.
- A "Terminal" page in OneForAll's window was tried and removed (the player: "I don't think it works that well").

**Fixed**
- `@guild` lists your guild again (the game began handing addons the guild's member roster as a secret value).
- `@loot` no longer lists AtlasLoot's BiS lists as places items drop.
- From the review of the whole addon:
  - Gear and upgrades: a two-hander was an "upgrade" over a weapon whose stats the game hadn't sent; tabards are gear;
    `is:use` means usable again (`is:onuse` is a Use: effect); "chance to resist/dodge/hit" isn't a proc; "dodge or
    parry" no longer means expertise; "ranged weapons with a proc" keeps "ranged"; "(2 Min Cooldown)" isn't a spell.
  - Questions: names with an apostrophe work ("what level is zul'farrak", "onyxia's lair bosses"); "quests near me"
    names the giver; "turn ins near me" points at your side's NPC; "what's new" is no longer the training list; "my
    chains" searches again; "what does hogger drop" right after login waits for Questie instead of showing nothing.
  - Lists: Enter on a lockbox you don't carry shows its sources (the terminal closed); Shift+Enter "track" puts a quest
    on the tracker; percentage-cost spells aren't "free"; the "Achievements" panel row no longer closes Challenges;
    `@book` and `@enchant` have colours of their own; class spells say "Lv 30".
  - Integrations: What's Training's row is pointed at again (its rows moved to a page); `@mailbox`, `@forge`, `@anvil`
    work on other languages; `@attune`'s percent matches Attune (race-blocked and "follow" steps); one bad AtlasLoot
    module no longer leaves "indexing" all session; the saved loot index is per client language.
  - The terminal: Esc on a right-clicked menu closes only the menu; Alt+clicking a chat link gives the terminal its
    focus back; it no longer hides the game's item-comparison tooltips, and its spinner uses its own tooltip; a `!t`
    answer no longer stops the open `bonus:` search refreshing; Simple mode's footer and Why say plain words; Why says
    "didn't pass" and "its initials"; explanations read negated and `&` pieces.
  - Privacy: other players' names no longer reach `.report` or `.debug log`.
  - `.share`: a big snapshot (alts and banks) now arrives (it was sent again forever); an invite you accepted runs out
    after `.share off`; your alts' list isn't rebuilt inside a bag event. The console's `share settings` lists them;
    `awk` can't freeze the game.
  - Taint: with a bag addon that replaces only "toggle bags", Terminal no longer calls the game's bag opener.
  - Speed: repeat searches over `@loot` no longer ask the game for every item again (the item caches were too small);
    weapon skill points no longer rebuild your recipes; "dungeon loot" doesn't read every loot row on a keystroke;
    `.zen` and the pointer watch no longer run every frame.
- Translations: German, French, Spanish, Russian and Chinese for every new text.
- A new file (Bis.lua) and one removed since 1.12.0: restart the game after updating (a /reload isn't enough).

## 1.12.0

Terminal 1.12: a quest's whole chain from any step, and "my quest chains"; the item a recipe makes in a second
tooltip; quests listed before random chests where to get or learn something; `@conv` for `@convergence`. With the
fixes of a bug, quality, consistency and speed pass.

**A quest's whole chain, from any step** (with Questie's data: Questie or QuestieDB; the player, after looking at the
QuestChain addon: "provide users a list of the quest chain from any step in the chain")
- "quest chain for kobold mines" (`<quest> > chain`, also "kobold mines quest chain", "questline for ...", "where does
  ... lead") lists the whole chain the quest is a step of: the quests before it, it, and every quest it leads to on
  and on, yours only (your race, class and side), in the order they open up. Asked of the first step, a middle one or
  the last, it's the same chain.
- Each step says where you stand: "step 3 of 9", done, in your log, "can take now", or what it waits for ("Needs
  Kobold Mines first", "Requires level 20": "why can't i take"'s own reasons). The quest asked says so; two quests
  where taking one shuts the other say "one or the other with ...", side by side.
- Until the chain is begun, its first step's breadcrumbs come first as "optional lead-in" (not counted as steps).
- A last row says how far you are ("3 of 9 done, 1 in your log"), what's next ("Chain done" at the end) and the best
  upgrade still ahead for you ("best for you: Blade of Valor (step 6)", judged as "quest upgrades" judges).
- "my quest chains", "quest chains in my log": each quest in your log that's a step of a chain, "step 2 of 6", how
  many are done and what it ends with, nearest to finishing first; Enter shows its whole chain. A "try:" hint offers it.
- The quests before one alone, what "quest chain for" listed until now, are "quests before ...", "what leads to ...",
  "prereqs for ...", "what do i need before ..." (`<quest> > leadup`); "quests that reward ..." says in its footer
  which is which. Where the data comes from: Questie's (QuestieDB's prerequisites, breadcrumbs, exclusive quests, read
  while it's installed, with WoW Forever's corrections); nothing copied from QuestChain.

**What a recipe makes, and quests before random chests** (the player's report, with "where to learn Copper Chain
Vest" and "recipes i'm missing")
- A recipe's tooltip shows the item it makes in a second tooltip under it: a recipe you don't know ("recipes i'm
  missing", `@recipe is:unknown`) or know, a recipe item ("Plans: Copper Chain Vest"), and every row of "where to learn
  ..." (`> learn`), where you never saw the item's stats before. A row with no tooltip of its own (a quest or a chest
  the recipe comes from) shows the item in its place. Not when the row's tooltip is that item already or has it inside;
  near the bottom of the screen it goes beside the first one.
- "where to learn ..." and "where to get ..." list the quests that reward the recipe or item right after its sellers,
  before the mobs that drop it and the random chests it's found in (Battered Chest, Hidden Strongbox...): a quest's
  reward is a sure thing.

**`@conv` reaches `@convergence`** (the player: "allow `@convergence` as an alias to `@leyline`")
- `@convergence` and `@convergences` already named the Ley Lines and Convergences; typed in part (`@conv`) they found
  nothing, as a list was found by the start of its own name only (`@ley`). Now, when no list's own name starts with
  what's typed, the start of one of its other names finds it, the same way (`@loo` stays `@loot`).

**Fixed**
- Every source of a recipe that isn't a vendor (a chest, a quest, a mob) said "always in stock"; only a seller's
  window says that now.
- From the review: the made item's tooltip, shown alone for a quest's or a chest's row, went away at the list's next
  redraw; "quests that reward ..." still said a quest chain lists the quests before it.
- Translations: German, French, Spanish, Russian and Chinese for every new text (96.0%).
- No new files: a /reload is enough after updating.

## 1.11.0

Terminal 1.11: lockboxes and Lockpicking, the quest items you no longer need, and "hide all minimap buttons"; with
OneForAll, the Skyborne's Ley Lines and Elemental Convergences and the Waylaid Crates for the Merchant's Favor. The
"try:" hints know them, for your character. A mouse resting where the list opens no longer picks a row. With the
fixes of a review and a bug, quality, consistency and speed pass.

**Lockboxes and Lockpicking** (`@lockbox`)
- Every item Pick Lock opens (lockboxes, junkboxes, the locked chests fished up: 24), each with the Lockpicking it
  needs, drawn in its colour at your skill: red (too hard yet), orange (a skill point every time), yellow (often),
  green (seldom), grey (never). The rows say how many you carry ("x2", "x2 · bank"); the tooltip, your bank's and your
  alts' too.
- Enter shows one you carry in your bags, else where to get it (Simple mode writes "where to get Steel Lockbox").
  Shift+Enter picks the lock of one you carry (the game's press: Pick Lock cast on it), or opens it once it's
  unlocked; it says why when it can't.
- "lockboxes i can open", "lockpicking skill ups", "my lockboxes", "lockpicking"; `is:openable`, `is:carried`,
  `is:skillup`, `is:orange`...`is:red`, `sort:need` (the least skill first). In Simple mode's Crafting. "where to
  train lockpicking" is still where to learn it.
- Your rank from the game's skill line, or the Skills list when that gives none. Where the boxes come from: the
  client's tables (ItemSparse's locks, Lock's skills, LockType, SpellEffect, SkillLineAbility at 1.60.1.70532),
  written by `tests/gen_data.py locks`; the colours by the classic gathering rule (CMaNGOS
  `Player::UpdateGatherSkill`: the lock's skill +25, +50, +100). New file `Providers/Lockboxes.lua`.

**Quest items you no longer need** (with Questie's data: Questie or QuestieDB)
- "quest items i no longer need", "useless quest items", "quest items to delete": the quest items in your bags (and
  your bank, with a bag addon that keeps it) whose every quest is done or one you can never take. "quest items i still
  need" lists the others; "my quest items" every one.
- Each item is judged by every quest Questie ties it to (the quests needing it and the one it starts): done, not for
  your race, class or side, or shut for good (an exclusive quest done, the chain gone past it, past its level or
  reputation cap, its breadcrumb's quest done) means no longer needed; in your log, repeatable or daily, or still to
  do keeps it. Only quest items are judged (`is:quest`'s rule, which now also counts an item that starts a quest):
  Linen Cloth a quest once asked for never is.
- The tooltip of a quest item you hold says which, with its quests: "No longer needed: Wanted: Hogger (done)".
- `is:unneeded`, `is:needed` on `@item`, `@gear`, `@mats`, `@consumables` and `@bank`. What's judged is kept until a
  quest is taken, turned in or dropped, or you level. New file `Search/Questions/QuestItems.lua`.

**Skyborne Ley Lines and Elemental Convergences** (`@leyline`, with OneForAll)
- Where the Skyborne draw their racial's power: the High Order (Alliance) read Ley Lines (Read Leyline: health and mana
  regeneration, an hour near one), the Windshapers (Horde) feel Elemental Convergences (Skysight: movement speed, an
  hour near one). Your faction's kind, by zone, named on the rows; both when the game doesn't say your faction.
- Enter opens the map on the spot with its pin, Shift+Enter only pins it. The tooltip has the racial's own text (the
  game's spell) and your blessing, if it's on you, with the minutes left.
- "nearest leyline", "nearest convergence", "leylines in ashenvale", "where are the ley lines": the nearest first
  (`@leyline sort:distance`; also `@leylines`, `@convergence`, `@skyborne`); the footer says whose they are and your
  blessing, or that only the Skyborne can draw on them. In Simple mode's Places; "where is" takes a spot.
- The spots are OneForAll's (its `SKYBORNE_SPOTS`: tr0tsky's "Skyborne Leyline & Convergence Marker", MIT, and the
  spots Wowhead lists, with its own corrections), read while it's installed, never copied; `.integrations` counts
  them. New file `Providers/Integrations/OneForAll/Skyborne.lua`.

**Waylaid Crates for the Merchant's Favor** (`@crate`, with OneForAll)
- Every crate: the Favor it gives, its tier and whether it's gathered or crafted, how many you hold, whether one of
  its bundles is already in your bags and bank ("you can fill it"), and the gold a Favor when the crate and its
  cheapest bundle are bought (Terminal's prices: TSM first, then Auctionator).
- Enter lists what fills it (`> bundles`, Simple mode's "what fills <crate>": each material, how many it takes, how
  many you have, its price, which is cheapest or already enough); Shift+Enter puts its link in the chat box. The
  tooltip has the same, with your Favor.
- "waylaid crates", "crates i can fill" (`is:fillable`), "cheapest crate for favor" (by gold a Favor), "plan for 1000
  favor" (OneForAll's own planner and its prices: the crates and bundles, what to buy, the cost, the Shipping Label's
  first 50; the cheapest crates when its planner isn't there). In Simple mode's Crafting.
- The crates are OneForAll's (its `FAVOR_CRATES`: tiers, the Favor players report, the bundles as Wowhead's WoW
  Forever tooltips show them), read while it's installed, never copied; your Favor is the game's (currency 3402).
  New file `Providers/Integrations/OneForAll/Crates.lua`.

**Hide all minimap buttons** (the player: "go through each minimap button and hide them; preferably by their add-on
options so they don't show up again")
- "hide all minimap buttons" (or `.minimap hide`): every addon's button around the minimap hidden, each the way that
  lasts. LibDBIcon's buttons (most addons': Questie, AtlasLoot, DBM, TSM...) by the addon's own saved setting the
  library keeps with the button, so they stay hidden after a reload; OneForAll's by its own setting (left to its
  button collector when that's on); any other addon's named button until you reload, and Terminal says which.
- "show all minimap buttons" (`.minimap show`) brings back the ones Terminal hid, settings too; "minimap buttons"
  (`@minimap`) lists each, its state coloured as the settings rows', with "Hide all N minimap buttons" leading the
  list when two or more would change; Enter turns one round. `.minimap list` in chat. In Simple mode's Settings.
- Blizzard's own minimap buttons (tracking, calendar, mail, zoom) and map pins are never touched. New file
  `Providers/MinimapButtons.lua`.

**The "try:" hints know the new things, for your character**
- A rogue: "lockboxes i can open (2 in your bags)" when you carry one your skill opens (offered more often), else
  "lockpicking skill ups". A Skyborne: "nearest leyline" (Alliance) or "nearest convergence" (Horde) out in the
  world, more often while your blessing is off. With OneForAll: "crates i can fill" when your bags fill one, else
  "cheapest crate for favor" with prices.
- "quest items i no longer need (3 items)" when you carry some, more often when your bags are nearly full; "hide all
  minimap buttons (5 shown)" when four or more show; "gear with a bonus here" when you carry gear with an area bonus.
- Anyone: "what biome am i in" (out in the world), "how do i send to party"; with their addons, in a city: "library
  books i still need", "favor recipes i don't know", "my class sets", "am i undercut". Advanced mode's hints the same,
  as its syntax.

**Fixed**
- A mouse resting where the list opens no longer picks a row (a CurseForge report: Enter often took the row that came
  up under the pointer instead of the first). The list opening or changing under a pointer that isn't moving leaves
  the selection alone; moving the mouse onto a row still selects it.
- From the review and the pass over the new features: a daily's quest item was "no longer needed" once the daily was
  done today; "show all minimap buttons" showed buttons other addons keep hidden; "quest items i need" and "do not
  need" were read wrong; Simple mode wrote Advanced syntax on Enter for a lockbox or a crate; minimap, skyborne,
  lockpicking and crate no longer narrow a search to those lists ("minimap zoom" finds the keybinding); counts are
  said one way ("x2 · bank"); kind colours kept apart; footers say "1 item" and no "0 items".
- `.explain` and "Why is this here?" name the new lists and filters; the speed check (`tests/perf.py`) measures
  "lockboxes i can open" and "quest items i no longer need".
- Translations: German, French, Spanish, Russian and Chinese for every new text (96.0%).
- Five new files: restart the game after updating (a /reload isn't enough).

## 1.10.0

Terminal 1.10: ask what biome you're in, or what biome any zone, subzone or dungeon is, from the game's own lists of
areas, and find your gear with a bonus where you stand (`bonus:here`); `.zen` lets every mouse button but the left one
through to the world. With the fixes of a bug, quality, consistency and speed pass.

**What biome a place is** (the player: "What biome am I in?", then "I should also be able to ask 'what biome is X' and
get results, where X is a zone / sub-zone name")
- "what biome am i in", "my biome", "biome here": the area types where you stand (Forest and Grassland, Swamp,
  Haunted...), each with how to find your gear for it. "what biome is duskwood", "goldshire biome", "what area type is
  sfk": any zone, subzone or dungeon by name; a subzone takes its zone's (Goldshire is in Elwynn Forest); part of a
  name lists each place it's in (20, and how many more).
- A dungeon and the building outside it the game names alike are told apart: Shadowfang Keep the dungeon is a
  Stronghold, the building in Silverpine Forest is Wasteland (also Stratholme, Dire Maul, Alterac Valley, the Ruins
  of Ahn'Qiraj). Inside the dungeon, "what biome am i in" takes the dungeon's.
- `bonus:here` (Simple mode: "gear with a bonus here", "gear for my biome"): gear whose bonus grows where you stand.
  The line under the search names the area types it took, or says there's none where you are.
- "forest biome", "swamp biomes gear": gear with that area type's bonus (`bonus:forest`), as "forest bonus" was.
- Where it comes from: a bonus "in Haunted areas" is a spell the game lets work only inside a list of areas. Those
  lists are the client's own tables (SpellCastingRequirements, AreaGroupMember, AreaTable at build 1.60.1.70532),
  written by `tests/gen_data.py biomes`; which area type each list is comes from the text of the spells that need it.
  Nine lists: the eight area types, and Strongholds and Cities. The game has no list of Volcanic areas. Only ids are
  carried: the names are the game's, in your client's language. Some areas in the lists have no name in the client,
  so they can't be told by name. New file `Search/Questions/Biome.lua`: a game restart after updating.

**`.zen`: every mouse button but the left one goes to the world** (the player: "if I right click it should allow me
to rotate the camera around just as if Terminal was not open", then "My auto run is one of my other mouse buttons")
- With `.zen` on, the dimmed screen took every click and any of them closed Terminal. The right, middle and side
  buttons (4 and 5) now go through it to the world, as with Terminal closed: hold the right one and the camera turns,
  auto run on a side button runs. Terminal stays open and keeps the keyboard; a left-click outside still closes it.
- Set once out of combat (the game blocks it in combat; `.zen` doesn't dim in combat anyway).

**Fixed in the pass**
- A dungeon and the building outside it were mixed into one answer (above); "forest biome" listed the places named
  like "forest"; an empty `bonus:here` search didn't say why.
- The speed check (`tests/perf.py`) measures the biome question (the first one reads the client's area names, once)
  and `bonus:here`.
- Translations: German, French, Spanish, Russian and Chinese for every new text (95.8%).

## 1.9.0

Terminal 1.9: gear is found and grouped by its bonus, by area type ("biome") or against a creature type, alone or with
the rest of a search; `@loot`'s items are read for bonuses in the background; `.pick` picks someone of your group with
a roll of names; and Terminal no longer relies on the layer or the realm name WoW Forever's November 20 hotfix hid.
With the fixes of a bug, quality, consistency and speed pass.

**Bonus search** (the player: WoW Forever's items with effects by area type, "biome", or against a creature type)
- `bonus:` finds gear by its bonus, read from the item's own tooltip (the game's English text): where it grows,
  `bonus:haunted`, `bonus:swamp`, `bonus:stronghold` (the ten area types; `bonus:area`: any), or what it's against,
  `bonus:undead`, `bonus:beast`, `bonus:troll` (the creature types and the species tooltips name; `bonus:creature`:
  any). `is:bonus` is either. Wordings read: "This effect is doubled in Marsh and Swamp areas", "Increases Spirit by
  16 in Cavernous or Underground areas", "+45 Attack Power when fighting Undead", "against the Naga", set bonuses too.
- `| group by bonus` (also on the bar's Group menu) makes a group per bonus, "Haunted", "Against Undead"; an item with
  two is in both. Enter on a group lists it with its `bonus:` filter.
- Simple mode: "haunted bonus", "haunted gear", "gear for swamp areas", "against undead", "vs beasts", "biome gear",
  "items by bonus". An area type's word alone stays a name ("Volcanic Leggings"). Explained as "with a Haunted bonus".
- Which area types you're standing in isn't answered: the game doesn't say, and which zones are which isn't published.

**Bonuses combine with the rest of a search** (the player: "faction or reputation rewards that deal 2x damage to
trolls, or have a bonus in mountainous areas")
- A faction's rewards take a bonus said in plain words: "argent dawn rewards against trolls", "reputation rewards that
  deal 2x damage to trolls", "faction rewards with a bonus in mountainous areas", "exalted rewards against undead".
  In Advanced syntax they're `@reputation is:reward argent dawn bonus:troll`; the title says the bonus too.
- The words a bonus is said with ("deal 2x damage", "with a bonus", "that have") are no longer searched as names, in
  any list: "trinkets that deal 2x damage to trolls" looks for trinkets with `bonus:troll`. "to trolls" and
  "fighting undead" are read as "against". Tab offers `bonus:`'s values after `@reputation` and `@itemset` too.

**Bonuses in `@loot`** (the player: "why can I not look at `@loot` that has bonuses against trolls / biome?")
- The game has a tooltip only for items it has loaded, and most of AtlasLoot's aren't. Items not loaded yet are now
  asked for in the background, a batch at a time (not in combat), and read as they come in; the search shown is put up
  again as they do, and the footer counts down how many are left ("reading 1,240 items' tooltips for bonuses").
- What was read is kept for the next session of the same client build, so the second time is instant; written at
  logout only when something new was read. A group of its own in `.saved` ("items' bonuses read from their
  tooltips"); `.saved clear bonuses` sticks.
- An item the server never answers is let go for the session (the search no longer ran again every 30 s, and the
  footer's note no longer stayed). In Simple mode, rows without the bonus aren't listed as "the closest" while
  tooltips are read. The game's item-loading event is listened for only while items are awaited.

**`.pick`** (the player: "I like the .pick idea!")
- `.pick` picks someone of your group at random ("who's buying the repairs"): their names roll by on screen, slower
  and slower, and land on the pick, and Terminal says it in the group's chat (party, raid, or instance chat when your
  group is the instance's) as the roll lands on it.
- `.pick quiet` keeps the pick to you. `.pick tacos, pizza, sushi` picks one of those (commas, or words without them);
  outside a group a list is only shown to you. A `.pick` run again mid-roll ends the first.
- While the game holds chat back from addons (an encounter in an instance), the pick is said only to you.
- `.random` and `.choose` say the same. It's a new file: restart the game for it.

**Your layer can't be told any more** (the player: "double check if layering values are undetectable anymore")
- WoW Forever's hotfix of November 20, 2026 hid the layer: every creature's GUID now carries a different server and
  zone number, two standing side by side included (measured by TitanLayer's author on 1.60.1.71037), and Blizzard said
  layer-picking addons would be stopped through API changes. `@layer` read that zone number, so it showed a different,
  meaningless layer for each creature you met.
- `@layer`, "what layer am i on" and "my layer" now say the game hides it, and no creature is read for it.

**Nothing relies on the realm's name** (the player: "fix anything that relies on realm name too")
- Since the same hotfix the game gives no realm name (`GetRealmName()` is empty). Character names are unique across
  Forever's realms, so Terminal goes by the name alone.
- Experience: your bag addon's alts, kept with a realm, are matched to their notes again, by the whole name (the first
  name only when one side has no surname); an alt forgotten with `.forget` before stays forgotten. No "-Realm" is put
  after a name any more (`@xp`, `@lockout`, `@mail` and its warning).
- Upgrades: your `.weights` picks and what each item is usable by are kept by your name; picks kept as `Name@Realm`
  are found again.
- Share: a Battle.net friend whose realm Battle.net still names is told apart by the server in the characters' GUIDs;
  OpenMap keys them once (two hellos, two dots on the map before).
- Console: `/etc/os-release` says "forever", not an empty realm.

**Fixed in the pass**
- With a few alts forgotten before, `@xp` listed nothing and `.forget` failed (the list was changed while walked).
- The bar's Group menu over `@loot` no longer reads a hundred tooltips to check Group by bonus; a `| bonus:x` step no
  longer makes a table per row; tooltip lines without a bonus's words aren't read. The speed check has two new cases.
- `.pick` offers "quiet" only as its first word; your `.weights` picks kept as `Name@Realm` are found when you clear
  your own weights too; the help, examples and docs say what 1.9 changed.

## 1.8.0

Terminal 1.8: Pawn's scales judge your upgrades, Terminal answers "how do I..." with its own help, faction rewards
are found and grouped by what they are, PvP quests track and untrack in one go, and what's new after an update waits
in the empty prompt; with the fixes of a release review.

**Pawn's scales judge upgrades** (a player on CurseForge)
- With Pawn installed, the scales it shows in its tooltips for your character judge `is:upgrade` ("upgrades", "quest
  upgrades", "vendor upgrades"), read as they are now: no exporting and pasting. Two scales shown: an item counts if
  it's an upgrade for either, and its tooltip says which ("An upgrade for: Pawn "Healer"").
- A tree or your own weights picked in `.weights` still come first; `.weights pawn` (or `.weights all`) goes back to
  Pawn's scales. OneForAll's gear value is used when neither Pawn nor `.weights` says. `.weights paste` opens a window
  to paste a Pawn scale string into, Pawn installed or not.
- `.weights` lists Pawn's scales with their weights; `.integrations` has a Pawn line. Read through the functions Pawn
  offers other addons; nothing of Pawn's is copied.

**"How do I...": Terminal's own help as search results**
- Ask "how do i send to party", "what does shift enter do", "how do i make my own command", "how can i change the
  theme": the topics your words name come up as rows, best first, each saying what to do in a line (its tooltip in
  full). Enter writes its example into the prompt; Shift+Left comes back. 25 topics, from sending to chat and filters
  to aliases, themes, tabs and `!t`.
- Answered only when every word fits a topic, so other questions keep their lines ("how many linen do i have", "how do
  i get the scarlet key", "how do i share quests"); "what does ___ do" answers keys and Terminal's commands, not a
  spell's or an item's name. In Simple mode it says things Simple mode's way, with no Advanced syntax.

**Faction rewards: found and grouped by what they are**
- A quartermaster's reward (OneForAll's, and AtlasLoot's faction loot) is found by its type and subtype as the game
  names them: `@faction cenarion tailoring` lists the Cenarion Circle's tailoring patterns, `@rep argent plate` the
  Argent Dawn's plate. It listed nothing before. `type:` filters them too: `@rep is:reward type:tailoring`.
- Group has a new choice, Category: Recipes, Weapons, Gear, Consumables, Pets, Mounts and Other, for any list of items
  (rewards, loot, your bags): `@rep is:reward | group by category`. Step into a group and Subtype splits it further:
  the recipes by profession (Blacksmithing, Enchanting, Tailoring...), gear by Cloth, Leather, Mail or Plate. Category
  takes Type's place in the menu (they said the same); `| group by type` still works typed, and shows in the menu.
- `type:pet` (companion and battle pets) and `type:mount` filter by them too.

**Track or untrack your PvP quests** (a player on CurseForge)
- "untrack pvp quests", "track pvp quests only", "track battleground quests": the PvP quests in your log, beside the
  dungeon, raid and class ones. A PvP quest is one the game tags PvP, one under a battleground's heading in your log
  (the game's own battleground names, in your client's language) or under "Battlegrounds", or, with QuestieDB, one
  whose zone is a battleground. `is:pvp` finds them too: `@quest is:pvp >>> untrack`.

**What's new, in the empty prompt**
- After an update the empty prompt's first suggestion is "try: .changelog (what's new in 1.8.0)": Enter on it opens
  the changelog, Shift+Right writes `.changelog`. Gone once the changelog is opened or you type over it; a fresh
  install gets the tour instead.

**And**
- The options panel has a "Keep your session" checkbox; it was only in "terminal settings" and `.set keepSession`.
- With Terminal bound to a chord whose key types a character (Ctrl+Space on clients where it types a space; Shift and
  a letter), that character is no longer typed into the prompt as it opens, while the chord is held (a player on
  CurseForge).
- With Baganator, your gold no longer lists a "Warband bank" at 0c: WoW Forever has none.
- `.report`'s last trace lines are plain text: one holding an item's link pasted its colour codes.
- New texts translated (German, French, Spanish, Russian, Chinese).

**Release review fixes**
- What's new: typed over and then emptied, the prompt showed it again (and Enter did nothing); once shown, Enter on
  an empty prompt opened the changelog even when it showed Share's invite.
- How-to questions took lines that weren't theirs ("how do i get the scarlet key", "what does fade do"); a how-to
  question cost about 24 times a plain search's ranking on each keystroke; Enter on two topics wrote a command a
  second Enter would have run (`.bind CTRL-SPACE`).
- Pawn: the tooltip named Pawn's scale only for `.weights` picks; with two or three scales shown every row was weighed
  once per scale; `.weights all` and the messages pointing at the paste window said what they did before Pawn.
- A chord's character was dropped even with the chord's keys let go, so a quick first space of your own was lost.
- On other clients the battle pets' family names ("Wasser") were Simple mode's words for `type:pet`.
- PvP quests: with no battleground named, the list was asked again for every quest on every quest log update.

**For add-on authors and testers**
- Every test file passes on its own, and the run fails a file that leaves the game's stand-ins, Terminal's settings,
  its lists or its window changed (`python tests/run_smoke.py <names>`, `--alone`); failures inside a file's checks
  are all counted. `tests/perf.py` checks what a fixed set of searches costs, in Lua instructions, against
  `tests/perf_baseline.json` (over 10% more fails). CI runs both.

## 1.7.0

Terminal 1.7: a new look (cropped, framed icons, Forever's parchment-white names, a quieter kind column, a frame with
some depth), and one answer everywhere: places that answered one question two ways (how a recipe is learned, can you
take a quest, when to train a profession's next rank, a faction's rewards, `!t` answers) now agree, with the fixes of a
release review.

**A new look**
- The result rows' icons are drawn the way the bags draw them: without the icon's own rough edge, in a thin frame, an
  item's in its quality colour from uncommon up.
- The Forever theme's names are parchment-white with the letters you typed in gold (they were white in gold names);
  details are a softer brown-grey. A Forever theme you never tuned takes the new colours; one you tuned stays.
- The kind column is quieter: each row's kind ("Spell", "Quest"...) in the details' colour after a small dot of its own
  colour, the selected row's in its colour; on one line, the column as wide as the longest kind's name in your font.
  The column was a rainbow beside the items' quality colours.
- When you asked for one kind (an `@kind` typed, a question such as "recipes i can learn now", a chain's step, a
  category you picked) and every row is of it, the kind column is hidden: the footer says what they are, and the names
  and details get its room. Plain searches keep it, so it never comes and goes as you type.
- The classic frame (the Forever, Horde and Alliance themes) has the game's stone grain over its colour, faint, and a
  shade darkening toward the bottom. The flat frame stays flat.

**How a recipe is learned: one answer**
- A recipe you don't know (`@recipe is:unknown`) and its "where to learn" are made from one record, so they say the
  same: the Merchant's Favor and its vendor ("Bought with 30 Merchant's Favor", the vendor's own row after it), a
  trainer (one whose window listed it, TrainerSpells' list, or a craft AtlasLoot knows with no recipe item and no
  Favor), and the recipe item with where to get it.
- Fixed: a Favor recipe AtlasLoot knows as a craft (Mrrggl Smrrthle) said "Trainer" on its row and listed trainers in
  "where to learn"; a Favor recipe that also has a recipe item left the Favor out; a recipe only TrainerSpells lists
  said "Trainer" and nothing in "where to learn"; a recipe whose only sellers serve the other faction says "Vendor (the
  other faction only)" on its row, as "where to learn" does.
- A recipe row is drawn in the colour `is:orange`, `is:yellow`, `is:green`, `is:grey` and `is:skillup` judge it by:
  your skill now, as the levelling plan does (they read the window's last colour, and the row was drawn in it). The
  rows are drawn again after a skill-up.

**Can you take a quest: one answer everywhere**
- "can i take <quest>", `is:cantake` and `sort:cantake`, the quests for your level ("quests near me", the zones'
  counts), "quest upgrades" and the quests a standing opens judge a quest by the same rules: your race, class and side
  (a quest only the other faction's NPCs give isn't yours), its level, what it needs (a profession's skill, a
  standing) and what QuestieDB and OneForAll's prerequisites say stands in the way.
- `sort:cantake`'s detail says the level a quest needs, as "can i take" does.
- "What does <quest> unlock" counts OneForAll's chains too, and names only the quest a step really leads to.

**Training a profession's next rank: one answer**
- "what should i do" and the prompt's examples decide the same way when it's time to train a profession's next rank:
  TrainerSpells' next rank when it's installed, else your skill at the top of a rank a trainer teaches past. Fishing,
  Cooking and First Aid at 150 aren't offered a trainer (their next rank is a book, then a quest).
- Both ask for a trainer who can teach that rank ("nearest expert tailoring trainer"): a Journeyman Tailor can't teach
  Expert and is left out, as "where to learn" leaves such trainers out. Any trainer search takes a rank the same way
  (`trainer:tailoring:expert`; apprentice, journeyman, expert or artisan).

**`!t` answers: the asker's, not yours**
- Your own Simple-mode Filter and Sort picks no longer apply to a guildie's `!t` question (with "Rare or better"
  picked, "!t nearest innkeeper" found nothing); they're still yours after.
- "around my level", "above my level" and every `lvl:me` in a `!t` question are the asker's level.

**A faction's rewards: one list**
- "<faction> > rewards" lists AtlasLoot's rewards OneForAll doesn't, as "<faction> rewards" and `@reputation
  is:reward` did: "Argent Dawn > rewards" left out the Mantles of the Dawn.
- A faction OneForAll says isn't in WoW Forever yet (Zandalar Tribe, Brood of Nozdormu, Hydraxian Waterlords) has no
  AtlasLoot rewards listed for it, on any client language.
- A reward's vendor on the map (Enter) is one who'll sell to you, the nearest to where you stand, as "<item> > sources"
  lists them (it was the first OneForAll lists: the Argent Dawn's Hasana in Tirisfal, wherever you stood).

**Smaller answers made to agree**
- `is:upgrade` over `@loot` follows its rule for both addons' rows: loot from dungeons you can enter (OneForAll's quest
  rewards, crafted gear and reputation rewards could be "upgrades", AtlasLoot's never were).
- A boss's drop chance from OneForAll is never put on AtlasLoot's trash row, on any client language (it hid AtlasLoot's
  own rate in the tooltip).
- "skinner" (and "miner", "herbalist"...) finds only trainers who'll teach you, as "skinning trainer" does.
- A quest several NPCs give: its distance, Shift+Enter and map pin go to one of yours, the nearest.
- "who sells pet food" takes the game's answer on what your pet eats first, as "what can my pet eat" does.
- A place in Simple mode ("vendor barrens") takes NPCs there by their zone's name too, as its Alt+` line `in:barrens`
  does.

**Other changes**
- The `trainer:` filter's help names its rank form; docs/PROVIDERS.md says how the kinds' column, its colours and
  icons are drawn for add-on authors.
- The colour filters read your professions once a frame, not once per recipe row; the kind column looks at a list's
  first 200 rows at most and keeps no list it judged.
- Translations: the new texts in German, French, Spanish, Russian and Chinese.

## 1.6.0

Terminal 1.6: auction house prices from TradeSkillMaster, DungeonJournal's pages and favorites, a setting to thank
players who buff you, the Library's reward tiers with their book counts, no freeze after login, and the fixes of a
release review.

**TradeSkillMaster prices**
- With TradeSkillMaster installed, its prices come first and Auctionator's fill in the items TSM has none for; either
  one alone gives every auction house feature ("what should i auction", "am i undercut", `sort:ahvalue`,
  `| sum ahvalue`, `is:auctionable`). Read through TSM's public `TSM_API`: its AuctionDB's minimum buyout, else its
  market value. TSM's prices come from its desktop app.
- `@auction`'s undercut compares your price with what's up now: TSM's minimum buyout (never its 14-day market value)
  or Auctionator's last scan. Each price says whose it is, and "prices from ..." names the addons behind the rows
  shown.
- A copy with a random suffix ("of the Bear") gets a price only from a source that has that copy's own.
- Prices are asked again 10 s after logging in: TSM reads its data after Terminal has loaded.
- The install hints and `.integrations` name both addons, TSM first.

**DungeonJournal**
- With DungeonJournal installed, a row's right-click menu has "Show in Dungeon Journal" whenever it lists the thing:
  an item (a boss's loot or a quest's reward) opens on its page with the item pointed at, a quest on its quest page, a
  dungeon (`@dungeon`) on its own page, on any client language.
- `@favorite` (also `@favourite`, `@favs`, `@fav`): the items you starred in the journal, with the boss or quest each
  comes from. "my favorites" and "dungeon journal favorites" (or "favourites") ask for them; `is:favorite` finds them
  among items, loot and gear too.
- Read through the namespace it keeps as a global, every part checked: a version without one says so once, as every
  integration does, and on its `.integrations` line.

**Thank players who buff you**
- A new setting (`.set thankBuffs on`, or in "terminal settings"), off unless you turn it on: a /thank to a player
  outside your group whose buff (one lasting over a minute) lands on you, each player at most once in 10 minutes.
- Never while the game restricts addons (combat, a boss fight, a keystone dungeon, a PvP match), and never for buffs
  the game reports again after a loading screen or a `/reload`.
- With OneForAll's own "Thank players who buff you" on, Terminal leaves it to OneForAll, as that option is set now.

**Library Books**
- "library book rewards" without OneForAll lists only the Library's three reward tiers, each with how many books it
  takes (on every client language); other librarians' quests were listed by mistake.

**Other changes**
- No short freeze half a minute after logging in: the list of recipes you haven't learned was built in one frame
  (0.2 s with 584 recipes). What Questie says of each recipe's item is now kept for the session and read ahead a few
  milliseconds a frame.
- `is:`'s help names `is:favorite`; `@favorite` has a colour of its own.
- For add-on authors: a list's `prewarm` (docs/PROVIDERS.md) reads ahead of its first build through
  `Terminal.Integrations.RunSliced`.
- 20 new texts translated (German, French, Spanish, Russian, Chinese).

New files: restart the game, not just `/reload`.

## 1.5.0

Terminal 1.5: Library Books and item sets without OneForAll (from Questie and AtlasLoot), a tidier `.integrations`, the
Legacy innkeeper on every client language, faster close spellings and read-ahead, and the fixes of a release review.

**Library Books without OneForAll**
- `@book` with Questie or the QuestieDB addon alone: QuestieDB's own data has WoW Forever's 40 Library Books, read
  while it's installed, never copied: each book's quest (its name, in the client's language), the item, and the world
  object it lies in with its spot (a second zone's spot said as "Also found at"). No list is kept: a book is told by
  its shape among QuestieDB's quests (started by a world object and by an NPC titled "Librarian", or of the Special
  sort with the item it asks for lying in that object; the sort as QuestieDB's base data has it, `Quest.GetRaw`: its
  WoW Forever corrections move the Library quests to your capital). "library books", "books i still need",
  "nearest library book", `is:todo` / `is:done` and Enter's waypoint work as with OneForAll; how far along you are is
  the game's own answer. QuestieDB's quests are read a slice a frame after Questie's own indexing, asked again until
  they can be.
- **library book rewards** lists each reward as an item's own row under its tier (the item's tooltip, its colour,
  Enter as any item). Without OneForAll: the Librarians' reward quests and the items Questie says they give,
  "(claimed)" once turned in; how many books each takes is OneForAll's to say.
- OneForAll's list still comes first when it's installed (a note on each spot, the sets, the reward tiers, books you
  marked done).

**Item sets without OneForAll**
- `@itemset` with AtlasLoot alone: its public set data (`AtlasLoot.Data.ItemSet`), read while it's installed. The sets
  are those of the items in its loot list; a set's name is the game's, its pieces' slots the game's words, where a
  piece comes from its loot rows' boss and place, its bonuses AtlasLoot's lines. Worked out once per AtlasLoot index
  (read ahead while idle); a piece's name is asked for when shown.
- Enter opens AtlasLoot on the page that lists the set, points at it and shows its items, as a click on it does;
  Shift+Enter lists its pieces in Terminal. Where each set is listed is noted with AtlasLoot's index (built again once).
- Whose a set is: AtlasLoot's own set icon for its raid and PvP sets; the dungeon sets, which its data marks with no
  class, by the column AtlasLoot's set pages lay each class in (learned from the pages whose every set it marks, given
  only on pages that fill exactly those columns: the 18 dungeon sets, as its data file's notes say). "my class sets",
  `class:` and "pieces of <set>" work as with OneForAll, whose list still comes first.

**`.integrations`**
- Lists only the addons Terminal found (one installed that failed to start still says so, with why; none: "none").
- The enchants, the Library Books and the item sets get a line each, saying how many and from which addon
  ("Enchants: 312 (`@enchant`): 290 from AtlasLoot, 22 more from OneForAll"); OneForAll's line keeps its factions'
  rewards.

**Other changes**
- Legacy rewards: Innkeeper Wiley is found by QuestieDB's untranslated name on a client in another language (QuestieDB
  translates names there), so Enter on a reward has its waypoint.
- Close spellings of a long word in under half the time: a word is measured only when enough of the typed letters are
  in it (20,000 names: 150-180 ms became 55-70 ms, the same words found).
- Read ahead while idle, a slice a frame: a hunter's pet foods and the loot's tokens and item sets, also when a search
  built their list first; asked for before that's done, the rest is read at once.
- The install hints name the right addon: "OneForAll or Questie" for `@book`, "OneForAll or AtlasLoot" for
  `@itemset` and `> pieces` (OneForAll's parts shared one name, so only the last counted).
- Wording: a book with no spot says "show in chat"; rewards say "Lv N"; a malformed OneForAll books or sets table
  says the other addon's are used instead.
- Under the hood: one shared helper each for spell and item names, your class and the chat-box pair; the four largest
  files split (`Providers/MailRows.lua`, `Search/Steps/ChainLearn.lua` and `ChainRun.lua`,
  `Search/Questions/QuestUpgrades.lua` and `QuestFacts.lua`, `UI/BarMenu.lua`).
- `tests/gen_data.py --check` passes again: the cooking fires' marker line had been merged into a comment.

New files: restart the game, not just `/reload`. AtlasLoot's loot index is built again once.

## 1.4.0

Terminal 1.4: quests you can actually take, WoW Forever's Legacy and PvP ranks, enchants, more places to get things,
hunters' pet food, bosses' levels, alts' currencies, and the fixes of three reviews.

**Quests**
- Quest suggestions ("where should i quest", "quests here", the zone counts, quest upgrades, `is:cantake`) leave out
  quests you can't pick up, by QuestieDB's own fields: prerequisites not done, the other quest of an either-or pair
  done or in your log, past a quest's level cap, a breadcrumb to a quest you've taken, a spell or a standing it
  wants.
- **why can't i take <quest>** (also "can i take", "why isn't <quest> offered"): a row per reason, each acting as the
  quest it names, or "Nothing stops you". Not answered for someone else's `!t` question (your quests aren't theirs).
- **what does <quest> unlock** ("what comes after", "next quest after"; Advanced `<quest> > unlocks`): the next quest
  in its chain, its child quests, where a breadcrumb leads, and the quests that need it.

**Legacy and PvP ranks (WoW Forever)**
- `@legacy` lists every Legacy challenge with your points ("Legacy points: N", to spend), done or still to do, by
  group (a class, a profession, dungeons, raids, PvP, adventure: `cat:mage`, `is:todo`); one only another character
  earned shows not done, as the Legacy window shows it. Enter opens the Legacy window on Challenges (the achievement
  button, pressed by the game), Shift+Enter links it. Asked: **legacy points**, **which legacy points am i missing**,
  **what gives legacy points for mage**, **legacy points for my class**.
- `@legacyreward` (**legacy rewards**): each reward with the points it needs and whether you have them, claimed from
  Innkeeper Wiley in Ratchet (Enter: a waypoint on him). `@legacyperk` (**legacy perks**): the Legacy Tree's perks,
  ranks taken and what each does, all three trees.
- `@pvprank` (**my pvp rank**, **rank points**): your rank and Rank Points, and what each rank unlocks, reached or
  not (**what does pvp rank 11 unlock**, `rank:11`). All four follow the game at once (renown, tree points,
  reputation).
- The challenges and rewards are the client's own tables (achievement categories and renown rewards, written by
  `tests/gen_data.py legacy` from wago.tools' DB2 exports of 1.60.1, evidence in docs/DATA_SOURCES.md); their names
  and what you've done come from the game, in its language, as Blizzard's Legacy window reads them.

**Enchants**
- `@enchant` (enchants, enchantment), with AtlasLoot or OneForAll read at run time: AtlasLoot's Enchanting spells
  that make no item first, then OneForAll's armor kits, spurs, shield spikes, scopes, arcanums and the enchants
  AtlasLoot doesn't list. Each with the slot it goes on (the game's names; OneForAll's masks in any language), what
  it gives (the game's description, asked for when it isn't in yet), how you get it ("Enchanting 80", or OneForAll's
  source) and "You know it" when you do; ones not in WoW Forever yet are greyed. `slot:`, `stat:` and `is:known`
  work on them.
- Asked: **enchants for bracers**, **enchants for my weapon** (by what you hold), **agility enchants**, **enchants i
  can make**. Enter opens a recipe you know as its recipe row does, else where to learn it (`> learn`), or where to
  get the item for an enchant that isn't crafted; Shift+Enter links it. In Simple mode's Crafting category.

**Where to get it, tokens**
- **Where to get** an item (`> sources`) lists more: the containers it comes out of (QuestieDB's `itemDrops`: "where
  to find black pearl": Big-mouth Clam), and with OneForAll the creatures to skin for it, the zones to fish it in,
  the item levels to disenchant for it, the items it's found in, and how it's crafted when nothing else says.
- **what does <token> give** ("what does libram of focus give", "what's in blue sack of gems"; `> rewards`, `> gives`):
  what a token, libram or bag turns into, by AtlasLoot (your class's first for class tokens). The other way round,
  an item made from a token says "From <token> · Gives it" among its sources.

**Hunters, bosses, currencies**
- **what can my pet eat** (`@item is:petfood`: what in your bags your pet eats, by the game's own check, its diet in
  the footer), **nearest pet food vendor** / **who sells pet food** (`@npc sells:petfood`), for a hunter with a pet
  out. "feed pet" is still the spell.
- Bosses (with OneForAll): loot rows' tooltips name the boss's level and creature type, and "Summoned" where it is;
  AtlasLoot's drop rate where OneForAll gives none. **what level is vancleef** finds a boss by part of its name;
  **summoned bosses in blackrock spire** lists those with their instance, level and type (Enter: their loot).
- A currency's tooltip lists your other characters' amounts and the total (Syndicator, as `@stored` counts them).

**Fixes**
- On WoW Forever, Enter on an achievement or a Legacy challenge ran a `/run` line that left the Legacy window
  tainted, or pressed an achievement key Forever doesn't have: it presses the achievement button now.
- From three reviews: `@enchant` lists both addons' enchants together and reads slots in every language; the Legacy
  Tree's perks are read per tree; "<words> level" no longer finds a boss by part of its name; quest suggestions
  and token names cost less per keystroke.

New files: `Providers/Legacy.lua`, `Providers/Integrations/OneForAll/Enchants.lua`, `.../OneForAll/Bosses.lua`,
`.../OneForAll/Reagents.lua`, `Search/Questions/QuestAccess.lua`, `PetFood.lua`, `Tokens.lua`. Restart the game, not
just `/reload`. The AtlasLoot loot index is built again once.

## 1.3.0

Terminal 1.3: friends' places on your world map (Terminal: Share, and OpenMap players), suggestions made for your
professions and Terminal's own settings, a footer that wraps, and the fixes of three reviews.

**Where your friends are (Terminal: Share)**
- `.share settings location on` (off by default): friends you share a group with see where you are, and you see
  theirs: a class-coloured dot on the world map (OpenMap's stitched map too), pointed at for who and where, clicked
  for a waypoint; a row in your searches (**where are my friends**, **where is bob**, `@shared where`), Enter a
  waypoint on them. Sent as you move, never from a dungeon, raid or battleground; stopping, leaving or a loading screen
  says so at once.
- Per group: `.share <group> location on|off|global`, or the **Share your location in <group>** rows; a group's own
  setting wins over the global one. `.share` says which groups share your location.
- `.share settings` (alone: the settings as rows; `list` in chat; `<name> on|off|toggle`).
- `.share settings openmap on` (off by default): guild members and friends who share where they are with the
  [OpenMap](https://github.com/openmap-world/openmap) addon show too, dots and rows alike. Their OpenMap sends places
  only to friends it hears from, so Terminal says hello to it; yours is never sent this way. With OpenMap installed it
  draws its own dots.

**Suggestions**
- The empty prompt's **try:** suggestions name every profession's trainer (with the skill, and more often, when it's
  time to train), and where its crafts are made: the nearest anvil and forge for blacksmiths, a forge for miners, a
  cooking fire, a moonwell for Mooncloth.
- Terminal's own settings and commands you haven't tried come up now and then, each with a short note: `.zen on`,
  `.ask guild on`, `.ask group on`, `.share settings openmap on`, `.share settings location on`, `.share`, `.theme`,
  `.atop`, `.changelog`. Typed as shown, note and all, they work.

**The terminal**
- A footer too long for its line wraps onto up to three lines, the terminal growing downwards, instead of running
  off the right edge.
- `.ask`: a question asked in a chat Terminal doesn't answer in yet says plainly what to type (`.ask group on`).

**Fixes**
- `.zen`: the selection box on your target's party or raid frame (and the ready-check icon) no longer shows through
  the faded interface.
- With Shift+` (or another Shift chord) bound to Terminal, opening it on a kept search no longer types a `~` after
  it (reported on CurseForge).
- From three reviews: friends' dots come back when you reopen the map; a friend's place row goes with them; places
  go out ahead of bags and cost less, and friends on an older Terminal: Share no longer drop you; OpenMap players'
  places in a big guild cost far less, and Battle.net friends just online are found; the footer is laid out only when
  it changes; a `~` typed just after opening isn't dropped; French "nearest forge" finds the forge; Russian
  profession names are suggested.

New files: `Terminal_Share/Dots.lua`, `Terminal_Share/OpenMap.lua`. Restart the game, not just `/reload`.

## 1.2.0

Terminal 1.2: waypoints on TomTom's arrow, Terminal's own settings as rows you can search, your session kept, your
layer, and the fixes of a release review.

**Waypoints and the map**
- With [TomTom](https://www.curseforge.com/wow/addons/tomtom) installed (or an arrow addon that takes TomTom's waypoints, such as Waypoint Tracker), the waypoints Enter and Shift+Enter set go to TomTom's arrow instead of the map pin, and Enter's verb says **show via TomTom**. `.set waypoints map`, `tomtom` or `both`, or the Waypoints button in Options, picks where they go; `.integrations` says which. Map pins sent in chat stay the game's, and in a fight the game's map pin is set instead.
- A waypoint TomTom cleared (you arrived, or right-clicked it away) is left alone, and one of your own TomTom waypoints at the same spot is never taken away.

**Terminal's settings**
- **terminal settings** (or `.set` alone) lists every setting with its value, and everyday words find one (**bigger font**, **cursor**, **zen dimming**, **opacity**, **see through**). Enter turns an on/off one on or off, or lists the values to pick; Shift+Enter puts a changed one back to its default; the terminal stays open, so you can change several. Each tooltip says what the setting does. `.set list` prints them in chat, and in `.console` `set` lists them as before.
- `.set <name> <Tab>` lists values for numbers (a step either way, the default and the ends) and colours (the theme's own) too.
- The addon options panel says that more settings are in Terminal itself.

**Your session, focus and tabs**
- **Keep your session** (on by default, `.set keepSession`): Terminal opens again on the search you left, its results listed and your row selected, after closing it, after a `/reload` and after a new login; your tabs come back too. It keeps searches, not commands: after a `.command` or a `/slash` line it opens empty, so a quick Enter never runs `.reload` again. Off: an empty prompt, as before.
- With `.zen` off, a click outside Terminal leaves it open but out of focus: no cursor, and your keys go to the game (moving, casting, chat). Click it, or press `, to type in it again; a second ` closes it.
- The empty prompt's tips mention Ctrl+T for another tab.

**New**
- **what layer am i on** or **my layer** (Advanced: `@layer`): the layer the creatures you mouse over, target or see a nameplate of are on, read from their GUIDs. One row: the layer's number (the server's, not a "layer 1, 2, 3"), where and from whom it was read, and which of the layers you've met on this map since logging in it is. In a dungeon or raid it says there are none. Enter says it in chat, Shift+Enter puts it in the chat box.
- Right-click a `@loot` row and pick **Find sources**: the search goes on to where to get it (who drops, sells or makes it); Shift+Left goes back.

**Fixes**
- With the game's own bags (no Bagnon or Baganator), showing an item in your bags opened them from Terminal's code, which could leave the bag buttons tainted: eating or drinking from your bags was blocked until a `/reload`. The game opens your bags itself now, on the Enter press, and Terminal only points at the item. In a fight Enter still works when nothing needs opening; Ctrl+Enter keeps Terminal open; bag addons Terminal doesn't know by name (AdiBags, ElvUI's bags, ArkInventory...) open their own window.
- Shift+Enter on a setting already at its default no longer changes it.
- Giving an out-of-focus Terminal the keys back with ` no longer types a `; Ctrl+T in a run opened from a chat link keeps what was on screen.
- Lighter: hovering @stored, loot log or chain item rows no longer scans every bag slot each time.
- Clearer texts in F1, the settings' tooltips and `.set`'s help; GitHub's test runs pass again.

## 1.1.0

Terminal 1.1: OneForAll - Forever's data in your searches, many more plain-word questions that answer as their Advanced
lines do, and a full review's fixes.

**With OneForAll - Forever**
- `@book`: WoW Forever's Library Books, where each is (Enter: on the map) and whether it's to find, in your bags or turned in; "books i still need", "nearest library book", "library book rewards".
- For hunters: every rank of every pet ability is an `@spell` row (`is:ability`, learned or not; Enter: the beasts that teach it), and `@npc` says which beasts you can tame (`is:tameable`): "where to learn bite 4", "tameable cats", "rare pets in the barrens".
- `@reputation` lists what every quartermaster sells, OneForAll's and AtlasLoot's faction loot alike, the standing each needs and whether you can buy it yet (`is:reward`, `is:canbuy`, `standing:`, `sort:standing`): "argent dawn rewards", "what can i buy at honored". `@itemset` has each set's pieces ("my class sets", "pieces of battlegear of might").
- `is:upgrade` ("upgrades") takes OneForAll's verdict, its gear value for your talents, unless you've picked roles. `@loot` has the gear its planner knows (quest rewards, crafted, reputation), each saying where it comes from (`source:quest`, "raid loot", "dungeon gear", "crafted gear"), and its drop chances on AtlasLoot's boss loot.
- A recipe you don't know says when the Merchant's Favor buys it ("favor recipes i don't know"); `@transport` lists boats, zeppelins, the tram and roads ("nearest boat", "zone exits"); `@panel` opens its window on any tab.
- Without Attune, `@attune` has OneForAll's dungeon keys and Onyxia's attunement ("my keys", "how do i get into onyxia"); quest chains add the dungeon quests' prerequisites it knows.

**Plain-word questions**
- Many more: "who gives <quest>", "where do i turn in <quest>", "quests near me", "turn ins near me", "what does hogger drop", "what does <vendor> sell", "how many linen do i have", "which alt has linen", "where to farm linen cloth", "what level is hogger", "duskwood level", "where is my hearth", "xp per hour", "bigger bags", "what are my bags worth", "flight paths i don't know", "quests for stormwind rep", "tailoring quests", "daily quests", "achievements almost done", "itemid linen cloth", "npcid hogger".
- Every list's own name opens it ("macros", "my friends", "calendar", "talents"), and "quests i haven't done" means the ones not done.
- A question's answer is its Alt+` line's search, so Advanced mode shows the same rows: "quests here" and Alt+` on it list the same quests. When several questions could take a line, the one that understands more of its words gets it.
- New in Advanced mode: `sort:list` (a list's own order), `sort:progress`, `sort:need`, `sort:grey`, `sort:cantake`, `prof:` (a recipe's own profession: Smelting's are Mining's), `is:foryou`, `is:cantake`, `is:itemstart`, `is:started`, `is:elite`, `is:rare`, `is:rareelite`, `is:boss`, `is:daily`, `is:repeatable`, `repreward:`, `skill:`; `since:` and `older:` take hours and weeks.
- A quest's tooltip says the profession skill or standing it needs (red when you lack it) and the reputation it gives.
- Inside a group you stepped into, the bar's Group and Sort work too; kinds and categories are in Title Case on English clients.

**Console**
- `grep -A`, `-B`, `-C` and `-H`, as GNU grep's; `sed s/^a/b/g`, awk's numbers, `grep 'lin(en|t)'`, globs with `_`, `\"` in double quotes, `ls -1` and a `>` before a later `|` all do what they do on Linux.

**Fixes and speed, from a full review**
- "tanks and healers" finds both; "what can i craft mining" includes Smelting; "bigger bags" counts bags you can craft; "druid travel spells" only those; the share badge's pop-out shows under `.zen`; a worn ring and the same ring in your bags are told apart.
- "vendor upgrades" no longer judges every vendor item on each keystroke, and "recipes i can learn" sorts once.
- `.report` and Terminal's traces never carry the names of people you whispered or invited; your auction bids are kept with the rest of your mail, and `.saved keep items` holds from login.
- Share asks again for a friend's bags when an update lost a piece, and one person's invites are said once a minute.
- Releases are on Wago too, so WoWUp and the Wago app can install and update Terminal.

## 1.0.0

Terminal 1.0, for WoW Forever's launch.

**Share by invite**
- `.share invite <name>` invites a friend, guild member or Battle.net friend who's online (Tab lists them); they type `.share accept`. Terminal makes the group a code nobody can guess and hands it over only after their yes, only to that character, within 10 minutes. The empty prompt suggests the yes, and the badge shows invites.
- `.share code` gives a group's code to someone out of reach of an invite; they type `.share join <code>` (typos are caught). `.share new <group>` makes a group, `.share rename <group> <name>` calls it something else: names are yours alone.
- **Typed passwords are gone:** anyone in your guild could guess one at home. Groups made with a password are forgotten at login, with a line saying how to make them again. Your friends need this version too: invite them again.
- No kick: a group has no owner. To leave someone out, start a new group with the friends you trust. `.share` and the badge show who's connected.

**In your language**
- Simple mode's questions in German, Spanish, French, Russian and Chinese: "Quests zum Abbrechen", "où est mon corps", "мои аукционы", "我的邮件" and 45 more. English works on every client as before.
- Stats, food, drink and weapon damage by your language's words ("Ausdauer Essen" finds stamina food); your language's little words are left out of a search ("Essen, das Ausdauer gibt"); shorthand finds places as your client names them ("brd": Schwarzfelstiefen); Chinese typed without spaces is read as the words it's made of.
- Trainers are found by their translated titles ("Bergbaulehrer"), Chinese searches find only names with the characters you typed, and every font choice shows Russian, Chinese and Korean letters.

**Also**
- After an update, one line in chat says how many new things there are; `.changelog` shows them.
- English searches answer as they did, as fast.

## 0.69.0

**!t: your guild asks Terminal**
- Someone in your guild or group types `!t nearest innkeeper` (or `!t where is hogger`, `!t what drops thunderfury`) and one Terminal in the guild answers in the same channel, from their side: nearest to where they stand, their class trainer, their level. World facts only, never your bags, mail, alts or position.
- Off until you switch it on: `.ask guild on`, `.ask group on`, `.ask whisper on` (whispers only from friends, guildies and your group). `.ask test <question>` shows what it would send. Your own `!t` is answered in your chat only.
- Several Terminals in a guild agree on one answer, and share the limits: 10 s per asker, once a minute per question, 6 a minute per channel. Never in a battleground's chat; a question in another language is left unanswered.
- Answers are headed as `>>>` heads a list in your own chat: "Nearby innkeeper (15): ...", "Vendor in Ratchet (12): ...".

**Spells by what they do**
- Your spellbook's and every class's spells (`@spell`) are found by their descriptions: "spells that stun", "druid spells that root", `@spell movement speed`.
- Four new filters, as the game gives them: `cast:instant`, `cast:<2`; `cost:0`, `cost:mana`, `cost:<100`; `range:melee`, `range:30`; `cd:0`, `cd:<10`. In Simple mode: "instant spells", "spells with no cooldown", "spells that cost no mana", "30 yard spells", "spells under 100 mana", read only in a line about spells or abilities.

**Cooking fires and moonwells**
- "nearest cooking fire" lists every fire you can cook at: campfires, bonfires, braziers, stoves, cauldrons, meat racks, about 2,000 places (the objects the server marks as a cooking fire, from Mangos Zero's object table; scenery fires stay out). Each row says what it is ("Campfire", "Cozy Fire").
- "nearest moonwell" lists QuestieDB's moonwells. Advanced: `@cookingfire`, `@moonwell` with `sort:distance`, `near:` and `in:`. Both need Questie or QuestieDB.
- The object lists (mailboxes, forges, anvils, cooking fires, moonwells) are made the first time you ask, not at login, and let go after 10 minutes unused.

**Simple mode understands more of how people ask**
- "nearest" after a request's opening words: "where is the nearest mailbox", "find the closest innkeeper", "show me the nearest anvil". "near me" anywhere: "repair near me", "innkeeper near me in stormwind".
- An object or a role said alone is the nearest of them: "mailbox", "anvil", "inn", "repair"; "mailboxes in westfall" those there.
- Roles in the plural ("nearest innkeepers", "banks", "flight masters"), "nearest auction house", "deadmines entrance", Stormwind by its name alone.
- A word naming the kind you want looks only there: "hogger quest", "quests in westfall", "npcs in westfall", "linen recipes".
- "where to learn tailoring", "who teaches mining", "where to learn warrior", "where can i learn riding": the nearest trainers.
- "who drops spiritshroud leggings", "vendors that sell woven vest", "which vendors sell ice threaded bullet": where to get it. An item only the other faction sells says who: "Sells it to the other faction only". A name beginning with "the" or "a" is found whole ("where to get the collector's ring").
- A place said with nothing there says so: "None of those in Moonglade that Questie knows of." A place on another continent lists what's there, with no distance.
- Names come first: "thrall" names Thrall, not his advisor; "dalaran mage" and "stockade guard" are those NPCs, not a mage in Dalaran; a quest named like a question ("What Is Going On?") is the quest.

**Typos as hands make them**
- A neighbouring key ("linrn"), a key pressed twice ("linnen"), a key missed ("lien", "hoger"), two keys swapped ("marhsal") or a neighbouring key pressed as well counts as one slip, on your client's keyboard (QWERTZ in German, AZERTY in French). A key far from its place counts for more.
- A word that is exactly a name is never a typo: "linken" is the NPC Linken, not your Linen Cloth. Simple mode corrects names only Questie knows: "marshal dughn" finds Marshal Dughan.

**Alt+`**
- Names the lists the rows shown come from when Advanced mode searches them only by name (`@questie hex weakness`), and writes a stat's or a slot's word as Simple mode reads it, in a name as well ("strength|stat:strength").

**Smaller and faster**
- The game loads only your language's translations (about 1.6 MB less read at every login), and the release's code comes without its comments, about a fifth smaller.
- `.saved keep talents small` keeps every class's talents without their descriptions, most of that part's size.

**Also**
- `.tour`'s Questie step shows a different "nearest" each time: a vendor, an innkeeper, an anvil, a cooking fire...
- `.console`: Ctrl+B then c no longer leaves the c in the new pane; lines and the prompt are cut to their pane; `rm` with an unknown option says so; big folders list faster.
- `.explain` no longer errors on a filter whose value is only bars.

## 0.68.0

**A console**
- `.console` (also `.tty`): a Linux-like console over everything Terminal knows. Every list is a folder and every row a file: `ls`, `cd`, `cat` shows a row's tooltip, `grep` searches stats and tooltips, with pipes, aliases, history and `z`.
- Up to four tiled panes, themes and prompts; the panes come back after a /reload. Lines wider than a pane slide sideways (Shift+wheel, or Left/Right with nothing typed). Passwords typed into it are masked.
- `.console` and `.atop` now live in Terminal Extras and load the first time you use them.

**Smaller saved data**
- Terminal.lua now keeps only your settings, tabs, picks and search history. What Terminal records and learns (logs, item and loot indexes, talents, mail, recipes, the console's history) moves to a new TerminalCache.lua, written about half the size and safe to delete. Your old file is moved over by itself.
- `.saved` shows how big each part is. `.saved keep <part> off|small|normal|large` (or `.saved keep all minimal|normal|everything`) sets how much is kept between sessions; `.saved clear <part>` forgets one. By default the loot log keeps 250 drops, the combat log 150 (deaths first) and item details 4000 items.

**Report a problem**
- `.report [what happened]` (also `.bug`) puts a report in a window to copy and paste as a comment on Terminal's CurseForge page (a GitHub issue works too): versions, the addons found, the searches that found nothing, errors and Terminal's last steps. Your characters', alts' and guild's names are left out.
- It's offered when a search finds nothing, on a result's right-click menu (**Report a problem with this result**) and after an error.

**Nearest forge and anvil**
- **nearest forge** and **nearest anvil** (also closest, farthest, **2 anvils**), for blacksmiths and engineers: the closest first, an arrow pointing the way, Enter shows it on the map. Needs Questie or QuestieDB. Advanced: `@forge`, `@anvil`, with `sort:distance`, `near:` and `in:`.

**Simple mode reads your line once**
- The search, the bar, Alt+` and `.explain` share one reading of the line. Alt+` keeps your capitals and writes **linen to csv** as `linen >>> csv`.
- **not in my bank** or **not on my alts** on its own lists your items that aren't there.
- Unticking a typed filter on the bar takes out exactly the words that said it, never another filter's or anything inside a "quoted phrase".

**World data from the game's own sources**
- Flight paths, dungeon and raid entrances, zone levels and fishing skills come from the game's own data and public sources, each cited in docs/DATA_SOURCES.md. Dungeon levels are the Group Finder's; with Questie or QuestieDB, entrances show at their doors.
- `@cvar` lists the console settings WoW Forever's own interface uses, each explained in the options panel's words, in your language.
- Your race's capital counts as a learned flight path from the start (a Windshaper's: Orgrimmar).

**Fixes**
- The combat log kept between sessions keeps deaths over crits, so **what killed me** still answers after a /reload.

New files: restart the game once after updating, not just /reload.

## 0.67.0

**Plain words for numbers, levels and dates**
- Numbers: **swords between level 20 and 30**, **quests under level 25**, **items worth more than 1g**, **bags with at least 10 slots**, **gear under 50% durability**.
- Levels from yours: **quests 3 levels above me**, **dungeons around my level**, **gear for next level**. They move with you as you level, in a saved search or alias too.
- Dates: **loot from yesterday**, **mail older than 20 days**, **auctions sold this week**, **what killed me today**, **in the last 3 days**.
- Advanced: **lvl:me+3**, **lvl:me-2..me+3**, **value:>1g**, **slots:>=10**, **since:yesterday**, **older:20d**.

**Top N**
- **the 3 nearest mailboxes**, **top 5 upgrades**, **my 10 most valuable items**, **the closest innkeeper**. Orders in words too: **cheapest**, **most valuable**, **highest level**. The footer says "3 of 41".
- Advanced: **| first 3**.

**Compare two searches**
- **cloth but not in my bank**, **linen plus my alts**. Advanced: `| except @bank`, `| also @stored`.

**Sort by more than one field**
- **sort:quality,-level** sorts by quality, then by level on a tie; **sort:level,distance** puts the nearest first among equals. In Simple mode, Shift on a Sort pick makes it the "then by".

**Undo in the prompt**
- **Ctrl+Z** undoes your last edit (a word, a Ctrl+W, a paste); **Ctrl+Y** or **Ctrl+Shift+Z** redoes it.

**Understand a search**
- Point at an Advanced line in the prompt to read it in plain words, or **.explain** it ("Vendors, that sell arrow, nearest first"). **.explain** alone explains the last line you ran.
- **Why is this here?** in a row's menu: the words it matched and where, the filters it passed, its sort value, and for an upgrade what it gains.

**Upgrades**
- With no tree picked, upgrades are judged for the talent tree holding most of your points, and follow a respec. **.weights all** goes back to that.
- Hit past your cap counts for nothing: 5% melee and 3% spells below 60; 9% and 16% at 60. **.weights** says where you stand.
- **upgrades i can buy** (**vendor upgrades**): the friendly vendors selling a clear upgrade for you, nearest first, with what it gains and any standing it needs. Advanced: `@npc sells:upgrade`. Needs Questie.
- **ah upgrades**: bind-on-equip upgrades at Auctionator's last-scanned price, the most gain per gold first. Needs Auctionator and AtlasLoot.

**Fixes**
- Upgrades are always judged against what you wear, including a worn piece whose stats the game didn't give (it counted as nothing) and random-suffix gear.
- Names with a date or level in them ("Tonight We Dine", "Last Day of Summer") are still found.

## 0.66.0

**Your own key, on any keyboard** (a player on CurseForge: "how can I keybind the terminal on a German layout?")
- Bind any key to Terminal (Key Bindings > AddOns > Terminal, or **.bind**) and in the open terminal it does what ` does: it closes it, **Alt+** it writes the search in Advanced mode, **Tab+** it is pure fuzzy finding. Keys like **^**, **²**, **Ctrl+Space**, **Shift+Space** or **Alt+Q** work; letters, digits and the characters a search needs still type.
- The hints, F1's keys and the windows' footers name your key. With ` bound, nothing changes.

**Quests that reward bags**
- **quests that reward bags** (**bag quests**, **quivers from quests**, **quests that reward ammo pouches**) lists the bags your race, class and faction can still get, the most slots first, each saying which bag and its slots; the footer says how many you've done already. Needs Questie.
- Advanced: `@questie reward:bag -is:done sort:slots` (**reward:quiver**, **reward:ammo_pouch**) lists the same in the same order, with the bag and slots in each row.

**Sort either way**
- Simple mode's Sort shows an arrow by the sort in use: down for the highest (or Z) first, up for the lowest (or A) first. Pick it again to turn it round. Numbers start with the highest, names with A.
- Advanced: a **-** turns a sort round (**sort:-level**, **sort:-name**, **sort:-quality**).

**Nearest or farthest**
- **sort:distance** lists the nearest first, **sort:-distance** the farthest (**sort:nearest** and **sort:farthest** still work). In plain words: **farthest innkeeper**, **farthest mailbox**. Sort's **Distance** starts with the nearest; pick it again for the farthest.
- A row whose distance isn't known (on another continent, in an instance) counts as infinitely far: last when nearest, first when farthest.

**Upgrades by talent tree**
- **.weights** picks a tree: **.weights arms**, **fury**, **prot**, **holy**, **resto**, **shadow**, **bear**... ("tank" and "healer" pick your class's). One at a time; none picked, your class's levelling tree.
- New weights made for WoW Forever, one scale per tree for levels 1-60: healing is its own stat, a school's spell damage counts for its tree, a ranged weapon's DPS is apart from a melee one's, block value apart from block chance, a feral's weapon DPS counts.
- Your own weights: **.weights set str=2 agi=1.5**, or paste a Pawn scale string (**.weights pawn** opens a window for it). **.weights custom** picks them again, **.weights clear** forgets them.
- An upgrade search's footer says **.weights** is how to judge them otherwise.

**Fewer commands**
- **.xp**, **.history**, **.durability**, **.mail**, **.combatlog** and **.lockouts** are gone: their lists are searched like anything else. **.forget <alt>** drops an alt's mail, experience and lockouts; **.forget history** and **.forget combatlog** clear those; **.set mailWarn off** stops the login warning about expiring mail.
- **.talentdebug** and **.profdebug** are **.debug talents** and **.debug professions**.

**Fixes**
- An answer sorted by distance is in that order; **sort:-distance** is faster.
- **reward:pouch** (satchel, sack) finds items with that name; **reward:bag** is every bag.
- Turning "nearest mailbox" round on Sort gives "farthest mailbox"; a typed nearest or farthest wins over the bar.
- Advanced bag searches ask the game for bags it hasn't loaded yet, and read their slots in other languages too.

## 0.65.0

**Your collections, in plain words**
- **mounts**, **my pets** (**companions**, **battle pets**), **toys** (**my toy box**) list yours by name, the footer saying how many; **how many mounts do i have** too. **favorite mounts** keeps the journal's favorites; other words name them (**raptor mounts**, **squirrel pets**: a pet's species counts). Enter summons a mount or pet and uses a toy, Shift+Enter shows it in the journal.
- A word alone ("mount", "pet") is still a search, as are lines like "pet trainer", "how do i mount" or "pet battle".
- Advanced: `@mount sort:name`, and the new **is:favorite** on mounts, pets and toys (Alt+` writes `@mount is:favorite sort:name`; "raptor mounts" stays as said, which Advanced answers the same).

**Buyback, anywhere**
- **buyback**, **what did i sell** (`@buyback`): what you've sold to vendors since you logged in, newest first, each with how many, when, and what it costs to buy back; searchable anywhere, without opening a vendor. At any vendor, Enter buys one back (not enough money: said). The game's buyback list holds the last 12, can only be read at a vendor, and is lost when you log out: so is this one (a /reload keeps it).

**Ammo and reagents, suggested when you're out**
- With a bow, crossbow or gun and no arrows or bullets in your bags (a hunter: under a quarter of what your quiver or ammo pouch holds, or under a stack without one), the empty prompt suggests **nearest vendor sells:arrow** or **sells:shot** (Advanced: `@npc is:vendor sells:arrow faction:friendly sort:nearest`).
- Out of a reagent your spells use, it suggests **nearest reagent vendor** (Advanced: `@npc reagent is:vendor faction:friendly sort:nearest`): a priest's candles for Prayer of Fortitude, Spirit or Shadow Protection (Sacred Candles once you have rank 2), a paladin's Symbols of Kings or Symbols of Divinity, a mage's teleport or portal runes or Arcane Powder, a druid's seeds for Rebirth's highest rank or Gift of the Wild's berries or thornroot, a shaman's ankhs. A rogue out of flash powder (which reagent vendors don't sell) is offered **nearest vendor sells:flash_powder**.
- Only once you know the spell, and only when your bags have none. Ammo and the everyday reagents come up more often than the other suggestions; Divine Intervention's symbols and portal runes, cast now and then, as often as any other. Each goes as soon as you've bought some, and the examples don't reshuffle on every bag change meanwhile.

**Enchanted gear**
- **is:enchanted** and **is:unenchanted**: gear with an enchant, or without one, in your bags and worn (`@item`, `@gear`), your bank (`@bank`) and your alts' (`@stored`), from each copy's link. **is:unenchanted** keeps to gear an enchant goes on (not shirts, tabards, necks, rings, trinkets, held off-hands, relics, thrown weapons or wands). `@stored` goes by the copies you don't carry, `@bank` by your bank's own.

**Tabs**
- Each tab over the prompt shows a small **x** while the pointer is on it; a click (left or right) closes that tab, so one opened by accident goes with a click. A right-click on the tab and **Ctrl+Shift+W** still close one too.

## 0.64.0

**Your history, as a shell has it**
- **Ctrl+R** searches what you ran from the prompt: type to find a line (fuzzy, every word), **Ctrl+R** again (or Down) for an older match, **Enter** puts it in the prompt and searches it, **Esc** goes back to what you'd typed. Nothing in it is syntax: ".ma" finds ".mail". (Ctrl+R was the game's frame rate while Terminal was open; it's Terminal's now. The frame rate still toggles with the terminal closed.)
- **history** (or **my history**, **recent searches**; Advanced `@history`) lists what you ran, newest first, each with when it ran; Enter searches one again, Shift+Left back.

**Tracking quests in bulk** (a player's idea on CurseForge)
- **untrack quests**, **track completed quests**, **untrack dungeon quests**, **track class quest**, **track rfc quests only** (those tracked, every other one untracked), **untrack red quests** (by the log's colour for your level), **track nearby quests** (under your zone in the log, or on your map). Quest names and places narrow it ("track raptor thieves quest", "untrack wailing caverns quests"). A place means the quests listed under it in your log, written as one word too ("track thunderbluff quests", "untrack mulgore and thunder bluff quests"); a quest that only mentions it isn't one.
- The answer lists the quests that change, each marked "to track" or "to untrack", with **Track 4 quests** (or Untrack, or both) on top: Enter does it, and chat says what changed. When the game's tracker is full, it says how many fit.
- Questie's tracker follows: a quest tracked only on Questie's tracker counts as tracked, and untracking takes it off there too.
- Alt+` writes each question so it changes the same quests: a place as its heading (**in:"Thunder Bluff"**; **in:** on your quest log is the heading it's listed under), a quest by its title in quotes.
- Advanced: any quest search, then **>>> track**, **>>> untrack** or **>>> track only** (**>> track**: the selected one). New filters for it: **is:tracked**, **is:untracked**, **is:here**, **is:red** (and is:orange, is:yellow, is:green on quests), **is:dungeon**, **is:raid**, **is:class** on your quest log.

**Your auctions**
- A sale is listed once in `@auction`: its mail read before the game knew the buyer's name no longer makes it a second sale. One listed twice is put right the next time you open your mailbox.
- Your auctions' prices read from the Auctions tab are each item's, as the game shows them (a player checked in game): an x16 stack at 19c says **19c each** and brings 3s 4c. It was taken for the whole stack, so a sale's gold came out too little and an undercut stack was never said to be. Auctions kept before put themselves right the next time you open the Auctions tab.

**Fixes from a review of the whole addon**
- A filter after a question narrows what Enter does too: **untrack quests is:red** untracks the red ones it lists (it untracked every tracked quest), **quests to drop is:grey** drops only those. Alt+` writes the filter before **>>>**, where it counts.
- **sort:name** (typed or the bar's Sort) sorts lists of any size; past 5000 matches it was skipped.
- **in:rfc**, **in:tb**, **in:sw** on your quest log mean Ragefire Chasm, Thunder Bluff and Stormwind (not the Swamp of Sorrows).
- **is:here**, **is:nearby**, **is:tracked**, **is:untracked** are worked out afresh as you type: walking to another zone, then typing on, no longer narrows the old zone's quests to nothing.
- **my mats**, **the mats**, **where to get it**, **how do i get there**, **how do i get into mc** (without Attune) are no longer read as chains of an item called "my", "it", "into mc".
- A chain's first part offers the same names whichever chain you typed before ("copper > mats" then "copper > uses" left Copper Ore out).
- **track quests to turn in** tracks your complete quests (it looked for a quest called "turn").
- Simple mode: **>> party**, **>> text** on a category row pick the category (they sent or copied the word "Items"); the key hints say where Enter sends the row, as Advanced's do. **>> track only** says how many others it untracks; **>>> track** with nothing in your log among the results says so, and **>>> track** alone says "Nothing searched to change".
- Ctrl+R: no bar and no chat lines in its row menu (its lines are what you typed); "3*4" finds the line, no sum on top. `@history tor` finds the lines with those letters (every line matched a word they all had).
- Alt+`: lines no Advanced search answers alike stay as you said them: "what should i auction on my alts / everywhere", "shaman spells at level 12", your own class's spells, "molten core attunement", "tailoring training". "quests here" adds sort:level; "linen not cloth" is **-cloth|type:cloth**.
- The loot log: two alike drops in one second are two rows; "what did zed get" knows a new looter when the log is full.
- Pointing at a window's text picks the exact one first ("Heal", not "Flash Heal").
- A first login in combat binds ` (and Alt+`) when the fight ends; it used up the first run with nothing bound.
- Questie, Attune and What's Training data in a shape Terminal doesn't read now says so once (.integrations) instead of giving empty lists; a What's Training source of an unexpected shape no longer breaks a tooltip.
- Terminal: Share: a friend's place names are shown without the game's text codes or control characters, at most 48 bytes, and only the share modes Terminal knows are read.

**Faster, lighter**
- A search no longer grows every compact row it matches (+350 bytes a row in Lua 5.1, on lists of tens of thousands).
- Simple mode's categories: a list's category is looked up once, not per match (a third of a 100,000-row overview).
- Questions read the line once per keystroke, not 29 times; an older Questie's database is found at once.
- "spellid ..." asks the game for each spell's rank only when its name matches (3,800 calls a keystroke before); talents by what they do keep each talent's words (about twice as fast); "... quest" for a reward narrows from the last keystroke's matches.
- The addon list is read again on an open a minute on, or when an addon loads, not on every open; an addon's options are read again only when that addon says they changed.
- A town with no centre isn't worked out again for every row; a corpse's spirit healers don't keep the freed NPC list in memory.

## 0.63.0

**What should I do?**
- Ask **what should i do** (or **what now**, **suggestions**, **im bored**) for what's worth doing now, the most pressing first: gear to repair when a piece is low, junk to sell (grey items, or bags nearly full), class spells or a weapon skill to train, a profession at its cap with its next rank to learn (or one to level, with its plan), your class quest once you're its level (Attune; Enter lists its steps, and Enter on a step opens Attune on it), quests ready to turn in, quests at your level where you are or a better zone to move on to (Questie), the dungeon that fits your level (its upgrades, with AtlasLoot), and items worth posting on the auction house (Auctionator). Each row says why; Enter searches for it ("nearest repair", "nearest vendor", "nearest class trainer", "quests to turn in"...), and its tooltip shows the same search in Advanced syntax.
- **try: what should i do** is one of Simple mode's empty prompt examples, coming up sooner when there's something worth doing (from what Terminal has already read: opening the terminal builds nothing, and the prompt stays empty).

**Plain questions, and their Advanced syntax**
- **quests to turn in** / **turn in quests** / **which quests are ready**: your quest log's quests ready to turn in (`@questlog is:complete`).
- **quests here** / **quests in this zone**: Questie's quests at your level in the zone you're in, not done yet (`@questie lvl:20-25 in:<zone>`).
- **what can i craft** / **what can i cook** / **craftable items**: your recipes you have every reagent for (`@recipe is:craftable`).
- **nearest class trainer** / **my trainer**: your class's trainers (**trainer:class**); **nearest weapon trainer** / **weapon master**: the weapon masters (**is:weaponmaster**). A weapon or profession named with them is theirs: **nearest fist weapons trainer** is **trainer:fist** (Sayoc in Orgrimmar), **my tailoring trainer** **trainer:tailoring**. In Advanced mode `@npc trainer:fists`, **trainer:staff**, **trainer:daggers** list the weapon masters What's Training or TrainerSpells says teach it.
- **quests per zone** / **my quests by zone** / **quests by level** (and **<list> per <field>**, filters after it too: **items by zone q:rare**): the list grouped by it (`@questie | group by zone`); the bar shows it as its Group.
- Enter on a group steps into it: the words you typed to find the group go ("`@questie` Death" grouped by zone, Enter on Deathknell: `@questie in:"Deathknell"`, every quest there), not left beside it. Words joined by "or" go together, and a word after "not", "no" or "without" stays.
- **low durability** is `@durability`; **dungeons at my level** and **best dungeon for upgrades** are the dungeon for your level, as "what dungeon should i do".

**Auction house prices, with Auctionator**
- With Auctionator installed, Terminal reads its auction house prices through its API for other addons (scan the auction house with Auctionator to have them).
- Items have an **AH value**: **sort:ahvalue** and **sort:ahprice** (the bar's Sort: AH value, AH price), **| sum ahvalue**, **| avg ahprice**, on your bags, your bank and alts, loot and the items recipes make. A search sorted by it, or with **is:auctionable**, shows it in each row's detail: "AH 3s 77c each · x185: 6g 97s · Bag 4".
- **what should i auction** (or **what can i sell on the ah**): your bag items worth more on the auction house than at a vendor, not bound, the most valuable first, each with what it would bring and what a vendor pays; the note says about what they come to (`@item is:auctionable sort:ahvalue`). Add where: **... in my bank**, **... on my alts**, **... everywhere**, each row saying where they are.
- **ah value of my mats** / **what are my mats worth** (`@mats | sum ahvalue`), and the same for your bags, bank, alts, consumables and gear.
- **what should i do** says **Post on the auction house** when your bags would bring a gold or more, and the empty prompt may say **try: what should i auction (about 30g)** or **try: ah value of my mats (about 12g)**.
- `@auction`: each auction up now says the auction house's price now, and **undercut** (orange) when it's below yours (not when the cheaper one is your own); **am i undercut** / `@auction is:undercut` lists those. Item filters work on your auctions too (`@auction q:rare`, **auctions by quality**).
- **.integrations** says whether Auctionator was found.

**Your bank**
- `@bank` is this character's own bank (what's in it, how many; the game's own word for the bank names it too, in every language); `@stored` (`@alts`, `@banks`) is still every character's. **what is in my bank** lists it. (Kept by Syndicator or BagBrother, as `@stored` is.)

**Wider details**
- A result's detail no longer stops at a third of the row: a long one takes the room its name doesn't need (a name keeps up to 40% when both are long), so wide windows show it whole.

**Terminal: Share**
- Terminal: Share shares only with characters on your own realm: a Battle.net friend playing on another realm (another ruleset, PvE beside PvP) isn't connected to, and their items aren't shown. A Battle.net friend on your realm still is, whatever their faction.

**Fixes from the release review**
- "items by zone" and other list names found in a fresh session; the empty prompt's example checks what's worth doing once a minute, not on every open; result details measured only when they change.
- Lines other questions answer stay theirs ("lockouts by raid", "my riding trainer", "craft bags", "dungeon upgrades for my level", "help me").
- `@bank` lets go of `@stored`'s memory with it, and is searched by its own place; bound items held in banks aren't counted as worth posting.

## 0.60.0

**Terminal: Share, a new addon that comes with Terminal**
- Friends who run it and type the same password see what's in each other's bags in their searches: "linen cloth" lists what you carry, what your alts hold, and what your friends have, with how many each has. It's `@shared` (also `@ssh`), in Simple mode's Bank & alts, and **linen cloth > alts** lists it with your alts.
- **.share password <password>** (8 characters or more, no spaces, with three of: capitals, small letters, numbers, symbols) connects you with your friend list, your guild and your Battle.net friends' characters who use the same one. The password shows as \*s while you type it and is never sent or saved; a key made from it is remembered, so you connect again by yourself when you log in. **.share off** forgets it.
- Don't want it? Turn Terminal: Share off in the AddOn list and none of it runs.

**Groups**
- **.share join <group> <password>** joins a group of its own, with its own password: a raid team, a crafting circle, your alts' friends. Five groups at most; **.share password** is the group "default".
- Each group shares what you choose: **.share raid all**, **.share default limited** (or **.share all raid**). A friend sees what you share in the groups you have in common, together: a raid friend everything, a friend only in default your mats and consumables.
- **.share leave <group>** leaves one (its password forgotten; friends you had only it with are said goodbye to). **.share** lists your groups and what each shares; the wifi sign's pop-out says each friend's groups.
- `@shared raid linen` finds your raid friends' linen; a friend's tooltip says which groups you share with them.

**What you share**
- **.share limited** (the default): this character's crafting mats and consumables, in its bags and its bank (as `@stored` has the bank: Syndicator or BagBrother).
- **.share all**: everything in your bags, on your other characters and in your banks, mail, void storage and warband bank (as `@stored` reads them), and your gold.
- **.share mats**, **.share consumables**: just those, bags and bank. **.share none**: see your friends' items, share nothing.

**Friends' items**
- A row for each friend, saying where they keep it, bags and bank apart ("Linen Cloth x20 · Cad Man · bags 12, bank 8"), grouped or sorted by **Owner** from the bar, **sort:owner** or **| group by owner**. Item filters work on them (`@shared q:rare`).
- The tooltip is the item's own, with that friend's characters below it as `@stored` shows yours. Enter whispers the friend; Shift+Enter and **>> party** work as with `@stored`.
- A friend sharing **all** has a gold row ("Bob's gold").

**The wifi sign**
- While you share, a small wifi sign sits at the end of the prompt: lit with a friend connected, its arcs moving while it connects, red with nobody connected. It fades after a few seconds and steps aside while you type.
- Point at it (or click it, to keep it up) for who's connected, how many items each shares and what, and who hasn't answered.

**Private and light**
- Only friends, guild members and Battle.net friends' characters are heard; anyone else is ignored. A Battle.net friend is named by their character, never their account name.
- A Battle.net friend's character is checked before it's taken for one: by its GUID against your friend list's and guild roster's characters, the name Battle.net gives it, and its realm. A friend with the same first name can't pass for another.
- What friends send is kept in memory only, until you log out.
- After the first sync only what changed is sent, usually one message; a small update never waits behind another friend's big one, and friends who missed your hello are said hello to again later.
- Passwords show as \*s while you type them however you write the command, in the prompt and in the tab strip, are never completed or kept in your history; Enter runs exactly what you typed.
- Group names are never sent: a group is known in messages only by a mark made from its password, another every session. A password needs 8 characters or more, no spaces, with three kinds of them (capitals, small letters, numbers, symbols): hard to guess. It's turned into a key a sliver of each frame, so play stays smooth (**.share** says how far), and logging in uses the remembered key.

**Fixes and speed-ups from a review**
- Logging in with saved passwords keeps sharing going all session (friends were dropped after half an hour).
- A friend who dropped you gets your items again when you reconnect; friends who already have yours keep hearing from you while a big first sync goes to others.
- With many friends online who don't run Terminal, the ones who do still connect at login.
- Selling a stack of greys or looting a run of mobs sends one update, not one per bag change, and your bank is read in its own time, never in the middle of combat or a bag change.
- A big guild's roster changes no longer cost a hitch when a friend's message comes in.

**Searching very large lists**
- Every frame of a search stays short however many rows there are: Simple mode's categories no longer sort every match in one frame, and a search's first results no longer stall picking the best of thousands (found by a new stress test: up to 200,000 rows over 24 lists).

## 0.58.0

**TrainerSpells**
- Terminal reads TrainerSpells when it's installed, at the moment you search (nothing of it is copied). Either What's Training or TrainerSpells is enough for training.
- Without What's Training, `@training` lists your class's spells, weapon skills and pet abilities still to learn: a hunter's from the pet trainers, a warlock's demons' grimoires from the Demon Trainers. "what can i train", "what do i learn next level" and "where to learn ..." work with it, and every class's spells come from it.
- Without Questie, its trainers and weapon masters are `@npc`: "nearest mage trainer", "polearm trainer".

**Profession training**
- The recipes a trainer teaches that you don't know are listed with your other recipes to learn, with the skill each needs and its cost, even before you've opened the profession's window: "what can i train in tailoring", "how much is tailoring training".
- `@profession` shows each profession's next rank, the skill it needs and its cost.

**Trainers**
- "polearm trainer" and the like list only the weapon masters who teach that weapon to your faction (What's Training's or TrainerSpells' list), not every weapon master.

**Other addons**
- When an addon's data isn't in the shape Terminal expects (a new version of it), chat says once what's unavailable, and **.integrations** lists it.
- **.integrations** has one Training line: What's Training or TrainerSpells, whichever is installed, with how many spells you have to learn.

**Fixes and speed-ups from a review**
- Down after closing brings back what you typed, not its Advanced syntax or a fuzzy find's letters.
- Filters whose answer changes by itself (is:ready, near:) stay right as you type.
- Sold auctions keep their posted price when the chat line comes before the notification; .mail forget also forgets that character's sales.
- A merchant who doesn't repair no longer shows the last repair vendor's total as your bill.
- Names starting with a quote or a number are found by their initials ("mp" finds "Mr. Pinchy").
- Questions about quest rewards no longer pause on every letter of a long word.

## 0.57.0

**Upgrades you can trust**
- **upgrades** weighs only what your class or role uses: gear whose stats are all ones you don't want (Intellect and Spell Power for a warrior) is never an upgrade, however high its item level, nor for an empty slot.
- Spells' hit and crit and feral attack power count only for those who use them.
- A plain weapon with nothing but damage is still judged by item level for a healer, but never over one with stats a healer wants.
- When an upgrade is judged by item level, its tooltip says so.

**NPCs, nearest first**
- Every list of NPCs is sorted nearest first unless you pick another sort: trainers, merchants, reagent vendors. An NPC named what you typed stays on top.
- An NPC's role said alone lists the nearest: **inn**, **bank**, **repair**, **weapon master**, **merchant**; **skinner**, **miner** or **herbalist** gives the nearest trainer of it.
- **nearest** mistyped (**nearset**, **neareset**) still means nearest.

**Finding things**
- Simple mode's categories come in a better order. NPCs whose title has your word (**reagent**: the reagent vendors) go near the top, a category with more matches above one with fewer, and the category you picked for those words before goes higher each time. **.forget** clears those picks.
- When plain words find nothing, Terminal offers what you may have meant: a spelling put right, a phrase it understands, or the category a word names. **.missed** lists the searches that found nothing, to try again.
- Every class's spells (**travel form**, **druid spells**, **upcoming spells**) and the weapon masters (**dagger trainer**) come straight from What's Training's catalog, as up to date as it is.

**Your auctions**
- `@auction` lists your sales of the last 30 days (**auctions sold**): the price, the buyer and what you got, from the auction house's news, the Auctions tab or the sale's mail.
- Auctions posted one after another each keep their own price, and one kept without a price takes the Auctions tab's.

**Attune's new look**
- Enter opens Attune on the right attunement (its Archived group too) and points at it in the list or the icon view, or at a step, scrolling the chart to it.
- Steps are lettered as its chart draws them, a split's branches each their own letter; side quests are named by its "Inside the dungeon" box.
- Its short names (**ubrs**, **dal key**) find attunements.

**Also**
- The bar's button says **Group**, and the F, S and G of Filter, Sort and Group are underlined: Alt+F, Alt+S and Alt+G open them.
- Grouped results say how many groups and results they hold: "14 groups · 34 results".
- In combat only **Ctrl+\`** opens Terminal: a \` hit by accident in a fight says so in chat instead of taking your next keys. Tab+\` and `/term` open it as before; / never opens it in combat.
- **Alt+\`** only switches what you typed between plain words and Advanced syntax; it no longer opens or closes Terminal.
- The **/** key can open Terminal on a slash command, the "/" already typed: turn it on with `.set slashKey on`, or in Options (out of combat; in combat / opens the chat box as before).
- A result's menu says **Whisper to target** with your target's full name, and the whisper reaches them.
- Battle.net friends show the name the Friends window shows.
- **.credits**: a thank-you to the people who kept Terminal going.
- Fixes from a review: the send button's menu with a player targeted, a sale told twice kept once, refused auction posts, a commodity's sale, and more.

## 0.56.0

**The bar**
- In plain words, a bar under the prompt narrows, sorts and groups what's found. **Filter** offers what fits the results shown: quality, usable, upgrades, bind on equip, known, ready, complete, not on your action bars, quests to drop, needs repair, unread mail, sold auctions, holidays and more; several add up. **Sort** goes nearest first, or by name, level, item level, quality, value or count. **Group** gives a row per zone, quality, type, slot, dungeon, raid, boss or level, with how many in each; Enter on one lists its rows, and Shift+Left brings the groups back.
- **Alt+F**, **Alt+S** and **Alt+G** open the menus from the keyboard: Up and Down move, Enter or Space picks, Left and Right go to the next menu, Esc closes.
- The **speaker button** on the right sends every result at once (All 8 to party, raid, guild, say…) or copies them all as text or CSV. One result is sent or copied from its right-click menu.
- What your words already ask shows on the bar: **rare sword** shows Filter: Rare, **nearest innkeeper** Sort: Nearest first. Untick it and the word leaves the line.

**Your words stay your words**
- Advanced syntax typed in plain words (`@npc`, `q:rare+`, `sort:name`, `>> party`, `| group by zone`) works right there: nothing is rewritten, so Shift+Left and the categories keep working. The `@` and `key:` pick lists and completion work there too.
- **Alt+\`** writes what you typed as Advanced syntax, finding exactly the same results. **Alt+\`** again, or **Shift+Left**, brings back your words, their category and the bar's picks.

**Questions take the bar too**
- **my auctions**, **my spells**, **what killed me**, **where should i level**…: the bar's Filter and Sort apply to their answers, and Advanced filters and sorts can follow them: `my auctions q:rare+ sort:value`.
- Alt+\` writes what a question asks so it finds the same: `@auction is:sold`, `@calendar is:guild`, `@drop is:mine`, `@drop looter:bob`, `@combatlog is:mine is:taken sort:damage`. A question no search can answer the same way (where to level, your corpse, quest upgrades, talents by what they do) is kept as you said it: questions work in Advanced syntax too.

**Attunement steps, outlined**
- **steps for blackfathom deeps** numbers each step as Attune lays it out: 1, then 2a, 2b, 2c side by side, then 3a, 3b, 3c. Each letter is one line of quests, done one after the other. Side quests say no quest leads up to them. Sort **Line by line** (`sort:line`) lists each line in turn instead.

**Also**
- Advanced mode sorts: `sort:name`, `sort:level`, `sort:ilvl`, `sort:quality`, `sort:value`, `sort:count`, `sort:damage`.
- Items (your bags) and Bank & alts are two categories again.
- The categories are now one search that narrows as you type, with the same scoring, close spellings and everyday words as any other: quicker on big lists, and the same results whichever way you ask.
- Many fixes from a review of the new search: the bar's picks never carry over to another search, quoted phrases and places of several words survive Alt+\`, unknown recipes are found in plain words, and more.

## 0.55.0

**One mode**
- Terminal starts in plain words, and Advanced syntax (`@npc`, `q:rare`, `>> party`) works as soon as you type it, for that line. Typed after plain words, it writes them in Advanced syntax too: **nearest innkeeper**, then ` >>`, becomes `@npc is:innkeeper faction:friendly sort:nearest >>`. `.simple` and `.advanced` are gone; `.help advanced` lists the syntax.
- Alt+\` writes what you typed as Advanced syntax; with Terminal closed it opens it as \` does. Up goes through every line you ran.

**Spells of every class**
- `@spell` lists your spellbook and every class's spells you don't know yet, with the level each rank is learned at: **travel form**, **healing wave**, **druid spells**, **shaman spells at level 20**, **upcoming spells**, **when do i learn travel form**. `class:druid` narrows to a class, `is:known` (or **my spells**) keeps to your spellbook. Enter opens a spell's Wowhead page.
- **spellid claw** lists every rank's spell ID, ready to copy; **spellid 1082** shows the spell. Spell, talent and training tooltips show the ID.
- Weapon masters by weapon (**dagger trainer**, **where do i learn daggers**) without What's Training too.

**Talents by what they do**
- **healing talents**, **shaman crit talents**, **druid regen talents**, **tank talents**: the talents whose name, tree or description says it ("crit" finds "critical", "healing" finds "healed"), any class's, yours first. **druid talents** lists a class's tree by tree.
- Druid talents are found from every class: they were never read before.

**Upgrades for your roles**
- `.weights` shows how upgrades are judged for your class and picks the roles to judge them for: `.weights feral healer` counts an upgrade for either, and the tooltip says which.

**Also**
- Tooltips say what Enter and Shift+Enter do on a line each, the same way everywhere, with the keys named Enter and Shift+Enter in every language.

## 0.54.0

**With What's Training**
- `@training`, or ask in plain words: **what can i train**, **what do i learn next level**, **spells at level 30**, **weapon skills to learn**, **how much is training**, **when do i learn polymorph**. Every spell, rank, weapon skill and pet ability your class has still to learn, with when you can learn it, what it costs and where it's taught.
- Enter opens What's Training's window on the spell and points at it. Shift+Enter lists who teaches it, the nearest first; Enter on one of them shows them on the map.
- **where to learn fireball**: your class trainers, nearest first (pet trainers for a pet ability), the weapon masters for a weapon skill, the quest for a quest's spell, or where to get the book.
- Advanced mode: `@training is:learnable`, `is:nextlevel`, `is:later`, `is:weapon`, `is:pet`, `lvl:30`, and `@training is:learnable | sum cost` for what it all costs.
- `.tour` has a step for it, and the footer says to install it (or update it) when you reach for it without.

**Weapon masters**
- **dagger trainer**, **where do i learn daggers**, **who trains staves**: the weapon masters who teach it, the nearest first and then those on the other continent, even for a weapon skill you already know. Advanced mode: `@npc trainer:daggers`. Without What's Training, every weapon master.

**Tabs**
- Ctrl+T opens a tab, Ctrl+1-4 or Ctrl+Tab switch between them, Ctrl+Shift+W closes one. Each keeps its own search and mode, the one shown keeps itself up to date, and a dot marks one whose lists changed.

**Summing up and filters**
- Summed searches group **by dungeon**, **by raid** or **by instance** as they say (no battlegrounds, professions or world bosses), and leave out what has none of it.
- Filters take quoted values: `q:"Rare"`, `in:"Elwynn Forest"`. Enter on a summed-up group writes the filter you'd type.

**Also**
- `@dungeon` and `@raid` list Blackrock Mountain's instances once, at the nearer door.
- `.zen`'s faded interface takes no clicks or hovers; a click on it closes the terminal.
- Faster: narrowing a search is up to twice as fast, and opening and closing the terminal costs less.
- Fixes from a review: tabs keep their own search through chat links and the tour; `stat:mp5` and `stat:healing` no longer match health regen, and ranged attack power is its own stat; characters who share a first name are told apart; chat lines read right in other languages; and many smaller fixes.

## 0.53.0

**Suggestions for where you are**
- The empty prompt's "try:" suggestions fit where you are: in a city, trainers, the mailbox, the auction house and your mail come first; out in the world, quests, dungeons and upgrades; in a dungeon, your group and its loot. The others still come up, later.
- Suggestions for an addon you don't have (Questie's NPCs, AtlasLoot's loot, Attune) aren't made, and there are more of them.

**Upgrades, compared as the game does**
- An upgrade's tooltip shows the game's own comparison with what you wear there ("+5 Strength", "-4 Agility"), right in Terminal's tooltip; for a quest, its reward. An item the game hasn't loaded yet is compared once it has.
- "upgrades" lists clear upgrades only: little given up for what's gained, and never a piece you already wear.
- F5's new results are offered only once they're sure, so F5 no longer comes and goes while item data comes in after a /reload.

**Copy results out**
- `>> text` and `>> csv` copy the selected result instead of sending it to chat; `>>> text` and `>>> csv` copy every result (CSV: name, detail, kind, id). A box opens with it; Ctrl+C copies it and the box closes.
- In Simple mode, say it in words: "linen to csv", "linen as text".

**Search in quotes**
- Words in quotes are found together, as they are: `"outlaw saber"` finds the Outlaw Saber, not every name with both words in it. Filters too: `in:"elwynn forest"`, `-"outlaw saber"`.

**Summing up (Advanced mode)**
- A `|` standing alone sums up what a search found, every match and not only the first 100: `in:bags | sum value` (what it all sells for at a vendor), `@quest | group by zone`, `@item | count by quality`, `in:bags | sum value by quality`, `| avg ilvl by slot`.
- Enter on a group lists its rows (`@quest | zone:"Elwynn Forest"`); Shift+Left goes back.

**Also**
- Closed with the toggle key or a click elsewhere and opened again within 5 seconds, the terminal has your text back, in the mode it was in. Esc closes it and clears the text.
- `.atop`: Left/Right switch the CPU % between each addon's share of all addons and its share of a frame.
- A smaller download: only what the game runs.
- Fixes: rings, trinkets and two weapons are judged against each piece you wear; a list that changes several times while you look at it keeps up; Enter on a summed-up total says it in chat; and smaller fixes from a review before release.

## 0.52.0

**Upgrades, the best first**
- "upgrades" (Advanced mode: `@loot is:upgrade sort:best`) lists gear you can actually get that beats what you wear: about your level, from dungeons you can enter, never raid, profession, PvP or event loot, nor what's bound to one of your alts.
- The biggest upgrades come first, and each one's tooltip says why: what it's weighed against, then a line per stat, gains in green and losses in red. Dual wielding, rings and trinkets: against each piece it beats, by name.
- The list is the same each time you ask, and what Terminal learns of items is kept between sessions, so after a /reload upgrades and item colours are right from the first search.

**Quest upgrades (with Questie)**
- "quest upgrades" (or "quests with upgrades") lists the quests near your level you can still take whose reward is an upgrade for you, the biggest first, with what each rewards and how far its giver is, the arrow pointing the way (Advanced mode: `@questie is:upgrade sort:best`).

**Lists that stay put**
- When a list changes while you look at it (your bags as you loot, the loot log, mail, item data coming in), it no longer shifts under the cursor: the new list waits for F5, and the footer says so.
- A row whose count changed (one more cloth in a stack) updates in place; a list that showed nothing takes the new rows at once.

**.tour**
- `.tour` shows Terminal in a few short steps: a card says what each step shows, the search is typed for you and the result it's about is highlighted. Enter goes on, Shift+Left goes back, Esc ends it.
- It finds something from your bags and one of the game's settings, says what to do with a kind of thing you have ("use stamina food", "equip shield"), and shows what Questie, AtlasLoot and Attune add, or what installing them would.
- On a fresh install, the empty prompt suggests it first.

**Also**
- An NPC inside a dungeon says which one on its row, and its distance, arrow and map pin point at the dungeon's entrance.
- `.zen`'s dimming is adjustable: Options > Zen dimming (or `.set zenDim 0.4`).
- `@xp` also lists the alts your bag addon knows of that Terminal hasn't seen yet, saying to log in on each once.
- Fixes: items in a list no longer show white until you scroll past them; a Simple mode category lists everything its row counted; a command's choices of more than one word are picked whole; the Options panel fits its frame; Terminal Extras has its own icon in the AddOn list; and many smaller fixes from a review before release.

## 0.51.0

**Your corpse and the nearest spirit healers**
- After a death, "where is my body" (or "my corpse", "corpse run", "where did i die"; Advanced mode: `@corpse`) shows where your body lies, how far and which way, with an arrow that turns with you, and the nearest spirit healers under it.
- Enter opens the map on it with a pin; Shift+Enter only sets the pin. Inside an instance the game doesn't say where your corpse is, and the row says so.
- With Questie, spirit healers are NPCs like innkeepers: "nearest spirit healer", "nearest graveyard" (Advanced mode: `@npc is:spirithealer`).

**Your gear's wear and the repair bill**
- "durability", "repair cost", "what needs repair" or "broken gear" (Advanced mode: `@durability`, `.durability`) lists every piece that wears down, lowest first, and the damaged ones in your bags, each with its durability and what repairing it costs, the whole bill on top.
- The cost is the game's own, less the reputation discount the last repair vendor gave you; at a vendor, its own total.
- Enter shows the piece on your character or in your bags; Shift+Enter finds the nearest repair vendor. Advanced mode: `is:damaged`, `is:broken`, `dura:<50`.

**Other addons' settings**
- Type what a setting is called ("questie map icons", "attune announce") to find it in any addon that uses Ace3's options (Advanced mode: `@addonoption`; Simple mode: under Settings).
- Enter opens that addon's options on it and points at it; Shift+Enter turns an on/off setting on or off. `.integrations` lists the addons found.

**With Attune**
- "my attunements", "raid attunements", "my keys", "class quests", "attunements to do" or "am i attuned to mc" (Advanced mode: `@attune`) lists your attunements, dungeon quest lines, keys and class quests, each with how far along you are, your next step and your alts' progress.
- "how do i get into molten core" or "steps for the deadmines" (Advanced mode: `<attunement> > steps`) lists the steps first to last; `<quest> > attunement` names the attunements a quest is part of.
- Enter opens Attune on it and points at it; Shift+Enter puts it in the chat box.

**Your own commands**
- `.alias rep durability` makes `.rep` run that search. An alias can be any search or question, a `/slash` command (pressed by the game) or another `.command`.
- Words typed after it are added at the end (`.rep legs`), or go where `$*` stands (`.alias wh /w $* hi`). `.alias` lists yours, `.unalias <name>` forgets one; they're kept for every character.

**Also**
- Reaching for Questie, AtlasLoot, Attune or your alts' bags without the addon for it adds a short line under the footer: "Install Attune for this." (Syndicator or BagBrother for your alts' bags).
- Alt+click a link in chat to look it up in Terminal; Ctrl+click is the game's dressing room alone again.
- `in:warband` is no longer offered: WoW Forever has no warband bank.
- A review of the whole addon:
  - "who needs blessing of kings" lists everyone missing Kings, not only those with no Blessing.
  - `in:bags` finds what's in your own bags; "summon voidwalker" finds the spell.
  - "old blanchy quest" and the like are searches again, not quests to drop.
  - "spells not on my bars" reads the macros on your bars right; `is:upgrade` no longer calls every one-hander an upgrade for a class that can't dual-wield.
  - `reward:` finds names with an apostrophe, and waits for its list after login.
  - A sum like `3*45g` shows just its answer.
  - The row menu's Send on a ">>> party" row sends, and your last search comes back with Down after a window closed Terminal.
  - A returned auction is matched to the one that ran out, and mount favourites update.
  - The map, the AddOn list and the options are never opened from Terminal's own code.
  - "nearest" searches, place names and your alts' items do less work while you type or play.

## 0.50.0

**The calendar**
- "holidays", "what's on this week", "today", "next darkmoon faire", "my invites" or "guild events" (Advanced mode: `@calendar`) lists what's on from today to the end of next month: holidays such as the Darkmoon Faire, your, your guild's and your communities' events with your answer, invitations you haven't answered yet, and raid resets.
- Each says when it starts and ends, to the minute, as the calendar's own tooltip does: the Stranglethorn Fishing Extravaganza's 2 to 4 PM, when the Darkmoon Faire closes.
- Enter opens the calendar on the event; Shift+Enter puts it in the chat box (your and your guild's events as the game's link).
- Advanced mode: `is:holiday`, `is:invite`, `is:today`, `when:week` (also today, tomorrow, weekend, nextweek, month, nextmonth).

**Quests by their reward, and the quests before one**
- "outlaw sabre quest", "quest for outlaw sabre" or "which quest rewards the outlaw sabre" lists the quest whose reward it is, the one your faction can take. A close spelling counts ("outlaw saber"). Advanced mode: `@questie reward:outlaw_sabre`.
- "quest chain for the missing diplomat" (Advanced mode: `<quest> > chain`) lists the quests that lead up to it, first to last, each with its step; where the chain branches, the one your race and class can take. "quest chain for outlaw sabre" is the chain of the quest rewarding it.

**Trainers by what they teach**
- "enchanting trainer", "blacksmithing trainer", "mage trainer" or "hunter pet trainer" lists the nearest ones, no "nearest" needed. They're found by what they teach, so the Journeyman Enchanter, the Herbalists and the Master Mages are in ("enchanting" used to find nothing while "enchant" did).
- "demon trainer" or "warlock pet trainer" finds the warlocks' Demon Trainers; "pet trainer" alone is your class's.
- A place said keeps to it ("mining trainer in org", "trainer in mage quarter"), and two professions at once list either's trainers.

**Recipes to learn**
- "recipes to learn" keeps to the ones your skill allows now (it listed hundreds beyond it), and the footer says how many more need more skill. "recipes in my skill range" does the same; "all recipes to learn" or "recipes i'm missing" lists every one.

**Also**
- Opening a profession window no longer says "Indexed Blacksmithing: 120 known recipes" in chat; it's still indexed, and debug mode (`.debug`) says it.
- Enter does what the footer says after a Shift+Enter or a click set it up.
- A window opened while lists are still loading closes Terminal and is pointed at.
- AltGr letters type (Polish, Czech and Hungarian keyboard layouts), and a key you bound to Terminal closes it too.
- F1, `.changelog` and `.atop` catch the mouse, and close when Terminal opens.
- Searches:
  - "not" and "-" work with any language's letters.
  - "cloak without stamina", "reset my keybinds", "where is the ah" and "how do i get to orgrimmar" are searches again, not other questions.
  - "what does my group need" asks the group, and "leveling plan" plans all your professions.
  - `sqrt(2)`, `max(3, 5)` and the like add up.
  - Items "of the Monkey" and "of the Bear" each keep their own stats.
- Worn bows, wands and relics, and keys on the keyring, are found.
- "what killed me" answers with this character's deaths only.
- A new sale's news stays until its own mail comes.
- `@mail`, `@drop` and `@combatlog` say why when they're empty.
- Camp objects and talents open right when their window is already up.
- Questie's NPCs open and get pinned at the spawn the row measures, and your waypoint stays where a place can't take one.
- Quick Keybind Mode starts from the Keybindings page's own button.
- Translations reach the release even before CurseForge's translators have done them (0.49.0 shipped some new texts in English only).

## 0.49.0

**Raid lockouts**
- "my lockouts", "raid lockouts" or "am i saved" (Advanced mode: `@lockout`) lists what each of your characters is saved to: raids, dungeons and world bosses, how many bosses are down and when each resets. Your alts show up once you've logged in on them with Terminal.
- Enter puts a lockout in your chat window, with its bosses; Shift+Enter puts your own in the chat box as the game's lockout link (an alt's in words).
- Advanced mode: `is:raid`, `is:dungeon`; `.lockouts forget <name>` drops an alt from the list.

**Your auctions**
- "my auctions" or "what am i selling" (Advanced mode: `@auction`) lists what each of your characters has on the auction house, as Terminal saw it posted or on your Auctions tab, with its price and time left.
- Then the auction house's news: sold, won, outbid and expired, each item with its own icon, quality and count. The news moved here from `@mail`; "incoming mail" still shows it.
- An auction that comes back to you by mail (it failed, expired or was cancelled) no longer counts in your stored items as still on the auction house.

**Profession levelling plans**
- "blacksmithing plan" or "level blacksmithing" (Advanced mode: `@recipe blacksmithing sort:plan`) lists your recipes that still give skill, by how many times your materials make each: your bags and bank, and your alts'. Materials a vendor sells don't count.
- The footer says about how many skill points your materials would give.
- Recipes the profession window shows grey are left out, even where AtlasLoot's levels say otherwise.

**Simple mode's categories, named for what you'd do**
- Items (your bags, bank and alts together), Windows, Settings (options, keybindings, console settings, addons and Terminal's own), Commands (slash commands and macros), Emotes, Dungeon loot and Recent (your drops and deaths). Mail is under Character.
- Each category says which lists it found something in, and a result named exactly what you typed comes first, ready to open.

**Also**
- Mail carrying an item is drawn in that item's colour, with its icon.
- The Legacy window: "Legacy Challenges" opens it on its Challenges page; "Legacy Rewards" (new) and "Legacy Tree" open it and point at their tab, also when it's already open on another page. The game gives addons no way to switch to those two tabs themselves.
- Up on an empty prompt brings back a line you ran; Down then goes into its results like any search, Up from the top result goes further back, and Shift+Left steps back toward the empty prompt.
- `.zen` hides the frame-rate counter too, and brings it back as Terminal closes.
- Terminal is listed on CurseForge for WoW Forever only (0.48.0 also showed up for retail).
- Quicker searches once you've picked things before; your alts' items are counted again in the background rather than as you type.
- `.debug reset` lets Terminal try again what the game once blocked.
- Fixes:
  - Currencies under a folded header are listed.
  - A profession window's search or filters no longer shrink the recipes Terminal keeps for it.
  - Load-on-demand addons say so in `@addon` instead of asking for a reload.
  - "nearest mailbox" works right after login.
  - Clicks and the right-click menu do what Enter does; `>> party` sends from the click, not on hover.
  - A fight that closes the keys window (F1) brings your search back afterwards.
  - F1's pure fuzzy finding tab says what right-click offers there: take the result to Simple or Advanced mode, or link it or send it to chat.
  - Row details and the games' and windows' key hints read the same way everywhere.

## 0.48.0

**Terminal speaks your language**
- Terminal follows your game's language: English, German, French, Spanish, Russian or Chinese (simplified). Every chat line, row, tooltip and window is translated.
- In those languages Simple mode also understands the game's own words: qualities, slots, weapon and armour kinds, group and NPC roles, standings, classes and professions ("selten", "Rücken", "Heiler", "Krieger"), and English words like "sword" or "back" now work in any language too.
- The main questions work in your words: "nearest ...", "mats for ...", "what uses ...", "where to get ...", "where to learn ...", "where is ..." ("nächster Gastwirt", "Mats für ..."). English always works.
- The translations are new and come from the community through CurseForge: open the Localization tab on Terminal's CurseForge page to correct or add one.

**Party quests**
- "party quests" (Advanced mode: `@group quests`) lists each quest in your log with who in your party is on it too: "Ann too", "the whole party", "share with Bob".
- Enter shares a quest with the party; "quests to share" lists the ones someone lacks; "quests in common" the ones you're on together.
- `>>> party` (or right-click and pick "All to party") says it in one line: "On the same quests: Wolves Across the Border (Ann), The Fargodeep Mine. I can share: Wolves Across the Border, Princess Must Die!"
- Where the game doesn't say who's on what, Terminal learns it from sharing ("is already on that quest", "has accepted your quest").

**Mail on its way**
- Mail you send to anyone, not just your alts, shows in `@mail` for the hour it takes to arrive ("sent mail"), even when the game takes a minute or two to send it.
- The auction house's news shows before you reach a mailbox ("incoming mail"): sold (with its price, and when the gold is due), won, outbid and expired.

**Also**
- Typing a filter offers only the values that make sense for the lists you named: `@questlog is:` offers complete, grey, leftbehind and drop, not online or equippable.
- Terminal's games and radio are an addon of their own, **Terminal Extras** (in its own folder, it comes with Terminal), loaded the first time you use one, so Terminal alone takes less memory. Keep it switched on in your AddOn list to play.

## 0.47.0

**Your group**
- `@group` (Simple mode: "who is dead", "who needs fortitude", "who is out of range", "group healers", "missing buffs") lists your party or raid: each member's role, whether they're dead, offline or out of range, and the group's buffs they're missing (only those someone in the group can cast).
- Enter targets a member; Shift+Enter casts your buff they lack on them.
- `@group >>> party` (or right-click a member and pick "All to party") says what's missing in one short line: "Missing buffs: Fortitude (Cid), Blessing (all but Ann)". "missing consumables" finds who has no food or flask/elixir.
- In boss fights, keystones and PvP matches the game hides range and buffs from addons; Terminal says so instead of guessing.

**Your mail**
- `@mail` (Simple mode: "my mail", "mail running out", "cod mail", "mail from bob") lists what's in every character's mailbox as Terminal last saw it: who sent it, its gold and COD, what's attached, and when it runs out (deleted, or sent back). Open a mailbox once on each character; no bag addon needed.
- Mail you send to one of your own characters is in its list at once.
- At login a chat line tells you when gold or items in your mail run out within 3 days (`.mail warn off` stops it).

**Enter goes all the way again, safely**
- A spell turns your spellbook to its tab and page; a quest opens its details in the quest log; a keybinding scrolls Options > Keybindings to its section and unfolds it. Then Terminal points at it.
- The game makes those clicks itself, in the same Enter press, so nothing Terminal opens is left tainted. Terminal checks afterwards; if a window ever comes out tainted anyway, it only opens and points there from then on. `.nav` shows which windows it turns, `.nav reset` tries again.
- The map, the options pages, the Legacy and Group Finder tabs and the collections journal are opened by the game's own calls and clicks too, never by Blizzard code run from Terminal, so they no longer fail later in a fight ("action blocked").
- Dropping one quest (Shift+Enter, or `>> drop`) asks in Terminal's own window, as dropping several does.

**Combat and .zen**
- Combat closes Terminal at once; when the fight is over it opens again where you left off: your search, the row you picked, the mode you were in. Press \` during the fight to have it back sooner.
- `.zen`: while Terminal is open the rest of the interface (the minimap too) fades away and the screen dims behind it; closing Terminal brings it all back smoothly, and combat brings it back at once. Terminal's tooltip, menus and windows stay visible in it, and dragging Terminal still shows its grid.

**For addon authors**
- Other addons can add their own lists to Terminal: rows found by fuzzy search, `@yourword`, Simple mode categories, tooltips, Enter and Shift+Enter actions the game presses safely, and commands. See [docs/PROVIDERS.md](docs/PROVIDERS.md) and the working example in [docs/example/TerminalNotes](docs/example/TerminalNotes).

**Also**
- Spell and talent tooltips (other classes' too) fill in their text as soon as the game has it, also right after a /reload; the rows on screen are loaded ahead.
- Collections: Shift+Enter opens the journal and points at the toy, pet or mount, or at its tab when another one shows.
- The key binding reads "Toggle Terminal".
- `.debug log` names the press of Terminal's behind a blocked action the game blames on a /run line.
- Fixes:
  - Searches like "food buff", "consumables", "mail boots from wailing caverns" or "new mail gloves" are no longer taken for group or mail questions.
  - Shift+Enter on a Questie quest you have opens its details in your log again.
  - The Spellbook row no longer clears the spellbook's search.
  - `@group` no longer fails in a boss fight, when the game hides members' roles and names.
  - Enter on one spell or quest and then another no longer points at the first one later, and a window you close stops being looked at.

## 0.46.0

**Every key in one place**
- Press **F1** in Terminal (or type `.keybinds`) for a small window listing every key, with a tab each for Simple mode, Advanced mode and fuzzy finding. Keys a mode does its own way are highlighted. Esc, F1 or Shift+Left take you back to your search exactly as you left it.
- The keys work alike in every mode:
  - Tab completes what's faint after the cursor (or picks the selected category) and otherwise goes to the next result; Shift+Tab goes to the previous one.
  - Ctrl+Home / Ctrl+End jump to the first / last result.
  - Ctrl+W and Ctrl+Delete delete a word; Ctrl+U deletes everything before the cursor.
  - Right-click in fuzzy finding offers what its Enter and Shift+Enter do.
- **Shift+Left goes back**: after Enter takes you from a list to a recipe's sources (or a chain's next step, a name you picked, Shift+Right's "write it"), Shift+Left returns to the list with your pick still selected, wherever the cursor is. In Simple mode it also takes you from a category back to all of them (Tab now goes down the list there, as everywhere).
- Drag Terminal and it snaps to a grid, with lines showing the screen's middles (the one it sits on lights up); hold Shift to place it freely.
- The game's own keys that don't get in the way still work while Terminal is open: Ctrl+R (frame rate), Ctrl+S (sound), Ctrl+M (music), volume, screenshots, Alt+Enter (windowed).

**Recipes you don't have yet, and where to learn them**
- "blacksmithing recipes i'm missing" lists every recipe of your professions you don't know, each with the skill it needs and how it's learned: a trainer and its cost, a vendor (and whether it's limited supply), a drop or a quest. "recipes i can learn now" keeps those your skill allows. Advanced mode: `@recipe is:unknown`, `@recipe is:learnable`.
- "where to learn thorium belt" (also "who teaches ...") shows the plans that teach it and who sells or drops them, nearest first and only those who'd sell to you, or, when no plans exist, the nearest trainers who can teach it. Advanced mode: `thorium belt > learn`.
- How far each seller, dropper or trainer is shows in a column of its own, with the direction arrow beside it.
- Open each profession's window once, and a trainer's or vendor's window, for Terminal to see what they say; with nothing to list, a line says which window to open.

**More plain-word questions**
- "nearest unlearned flight master" points you to the closest flight path you haven't learned yet; "unlearned flight paths" lists them all. Terminal learns which ones you know from the first flight master's map you open on each continent, per character (until then they say "not checked yet"). Advanced mode: `@flight is:unlearned sort:nearest`.
- "spells not on my bars" lists the spells you can cast that aren't on any action bar you can see or on a key (a macro casting one counts). Advanced mode: `@spell is:unplaced`.
- "quests to drop" lists the quests gone grey for your level and those in zones you've left behind. Shift+Enter drops one (the game asks first); "Drop all", or right-click, drops them together after showing you the list. Advanced mode: `@quest is:drop` (or `is:grey`, `is:leftbehind`), and `>>> drop` drops every quest listed.
- "guild blacksmith", "guild skinner", "guild herbalists": guild members by profession, offline ones too. Advanced mode: `@guild skinner`.

**Tooltips and chat**
- Quests in your log and Questie's show a tooltip with their level, zone, objectives and rewards: the experience at your level, the money and the items (Questie's experience figure, marked as such, where the game gives none).
- Drops sent to chat say who got them, from which boss, where and when: "[Rotmender's Garb] looted by Zd Zd in Razorfen Downs (26 min ago)"; all of them at once say what they share once: "Drops in Razorfen Downs (5): ...".
- Sending everything at once (`>>>` or right-click "All N to ...") needs a search first, so your recent picks never go out by themselves; to say and yell it's one line with them all counted, as the game won't let addons send more there.

**Also**
- Gear works the same wherever you find it: Shift+Enter on a piece of equipment found with `@item`, a plain search or Simple mode's Bags equips it, as `@gear` does; worn gear with a use of its own (a trinket) is used, other worn gear says it's already equipped.
- Fixes:
  - A `>` typed in Simple mode is no longer run as a chain; it says that's Advanced mode's.
  - A function key pressed before typing anything no longer switches Terminal to the plain text box.
  - `.mem` names every list the way you'd search for it (recipes to learn: `@recipe is:unknown`).

## 0.45.0

**Send every result at once**
- Right-click a result (or Shift+Right in Simple mode) and pick "All 8 to party" (guild, raid, say...): one header line, then the items packed into chat lines with their links, like "Mats for Thorium Belt (2): 12x [Thorium Bar], 2x [Heart of Fire]", or a whole dungeon's loot, "Weapons from Razorfen Kraul (12): ...", each item with its boss.
- Advanced mode: `mats for thorium belt >>> party`; the list becomes one row saying how many go where.

**Every class's talents**
- "ice barrier" finds the mage talent even on your warrior; your own class's come first. Enter shows it on Wowhead, Shift+Enter links it in chat.
- Advanced mode: `class:mage`.

**Alike things work alike**
- The footer and the right-click menu say what Enter and Shift+Enter really do on every row (equip, summon, run, track, set waypoint...), in Advanced mode too, and the menu lists each action once.
- Enter on a mailbox opens the map on it; Ctrl+Enter keeps Terminal open after using an item or toy; a quest in your log isn't listed twice; nearest lists keep each NPC's title; drops and AtlasLoot items show their quality's colour (Shift+Enter links an AtlasLoot item); a chain's "gathered from" vein shows on the map.
- Action words reach more: "equip <set>", "link <recipe, talent or item>", "where is <dungeon>". Alt+` keeps them (Advanced mode: `do:use`, `do:cast`...) and names only the lists your results come from ("use hearthstone" becomes `@item do:use hearthstone`).
- Simple mode's tips and messages no longer show `@` or `>>`, and both `.help` texts cover everything; levels, counts, slot names and times are written one way; kind colours and names are clearer.

**Also**
- The `.lootlog` command is gone: ask "what dropped" (Advanced mode: `@drop`) to see the loot log.
- Quicker typing: chains ("mats for ...") and Simple mode's categories answer faster key by key, and `type:`, `slot:` and `is:equippable` no longer wait on item data; other classes' talents take a third of the memory; tidier code throughout.
- Fixes:
  - Chains never guess: "mats for core leather belt" no longer gives another recipe's mats; with no such name it offers the closest, and when several names fit it asks which.
  - Chains count bars you just bought, take `@kinds` (`@recipe thorium belt > mats`) and names like "Pattern: Linen Belt".
  - "upgrades" no longer calls any +1 stat better than gear with no stats.
  - Sending every result names everything asked for ("Swords and axes"), reaches whispers to first and last names, and never sends twice.
  - A tooltip stuck on "Retrieving item information" fills in once the item arrives.
  - The loot log keeps two of the same drop apart.
  - The first Alt+` after a /reload opens in Advanced mode; `.zen` off leaves bars other addons hide alone.
  - A click on the second line of a long prompt puts the cursor there; Shift+Enter on an equipment set lists its items as links; the mount journal points at the mount in its list.

## 0.44.0

**Ask in plain words**
- "where should i level", "what dungeon should i do", "where should i fish" (also "fishing spots" and "zones for level 35"): the zones, dungeons or fishing spots for your level or skill.
- "what killed me", "what dropped", "what did i loot", "what did bob get".
- Alt+` shows any of them in Advanced form (`@map lvl:23`, `@map fish:mine`, `@drop you`...).

**Chains**
- "mats for thorium belt" lists its reagents with how many you have (bank and alts too); "where to get thorium bar" who sells it, drops it, where to gather it or how it's crafted; "what uses copper bar" what it goes into.
- Enter on a row goes one step further, Shift+Enter opens it, and the footer shows the path: "copper bar > used in > chain belt > mats".
- Sent to chat, a chain row says what it is: "Mats for Thorium Belt: 12x [Thorium Bar]".
- Advanced mode: `thorium belt > mats > alts`; `.chains` lists them.

**New lists**
- `@xp` (Simple mode: "xp"): your level, experience and rested experience, and your alts' as of when you last played them, their rested topped up for the time away.
- `@drop` (Simple mode: Loot log): what dropped (green and better) and who got it, with the boss and zone, kept across sessions.
- `@combatlog`: your deaths and what killed you, from the game's Death Recap.

**Searching and sending**
- Stored items sent to chat say who holds how many: "[Linen Cloth] x53: Alt 28 (bank), Bob 20 (bags 12, bank 8)".
- Zones show their level range; `lvl:` works on zones and dungeons, and `fish:` finds the zones your fishing skill is enough for.
- "upgrades" weighs the stats your class wants against what you wear, not just item level.
- PvP NPCs: "nearby battlemaster", "nearest pvp vendor" (Advanced mode: `is:battlemaster`, `is:pvpvendor`, `is:pvp`).
- Ctrl+click an item, spell or quest link in chat to look it up in Terminal.

**Also**
- `.zen` hides the menu and bag buttons, the XP bar and the quest tracker (your action bars and minimap stay), to play from Terminal.
- Fuzzy mode's glow: breathing, steady, bright, a thin line or off, in any colour (options panel).
- Simple mode keeps its footer once you start typing; `@loot` comes before `@drop` when picking a kind.
- Quicker searches and tidier code; the loot list no longer rebuilds while item names come in.
- Fixes:
  - `@loot` now has AtlasLoot's classic dungeons and WoW Forever's own, like the Ruins of Lordaeron (it had only Burning Crusade's).
  - Shift+Enter on an NPC only targets it (it also dropped a map pin).
  - A level said in a question is used, not yours.
  - A death could go unrecorded.
  - "boss loot" and "dungeon locations" are searches again.

## 0.43.0

**Your guild, friends and gold**
- `@guild` and `@friend` (Simple mode: Guild & friends): search members by class, rank, zone, notes or profession, like "`@guild` priest online" or "`@guild` in:undercity". Battle.net friends show the character they're playing. Enter whispers them; Shift+Enter invites them.
- `@who` (Simple mode: "who priest undercity"): Enter on the top row asks the server, and the answer comes into the list to search, whisper and invite.
- `@gold` (Simple mode: "gold"): your gold, and with Baganator or Bagnon every alt's, the guild banks and the warband bank, with the total on top.

**Pure fuzzy finding**
- Hold Tab and press **`** (or type `.fuzzy`): every list at once, matched by name only, like fzf. No `@`, no filters, no extras. Go through the results with Up/Down.
- Enter takes the result to Simple mode, Shift+Enter to Advanced mode, to open, use or send from there. A soft glow round the prompt says it's on; Tab+` again closes Terminal.

**Searching**
- "or" and "not": "sword or axe", "rare sword or epic axe", "rare ring not boe" (also "without" and "except").
  - In Advanced mode: `|` between values, filters or words (`q:rare|epic`, `sword|axe`), `&` for both inside one (`q:rare&type:sword|q:epic&type:axe`), and `-` or `!` for not (`-is:soulbound`, `!q:poor`).
- "skillup" lists recipes that still give skill (orange and yellow). Advanced mode: `is:skillup`, also with `@profession`; `is:orange`, `is:yellow`, `is:green`, `is:grey` too. Recipes show in their difficulty colour.
- The "try:" suggestions in the empty prompt are made for your character: your class trainer, your professions' skill-ups, a dungeon at your level, where you are, what's in your bags.

**Places and windows**
- Dungeon and raid entrances are WoW Forever's own, with level ranges: The Drowned City, the Hall of Thanes and the rest are there, and other expansions' are gone.
- "group browser" and "who listing" open the Dungeons window straight to that tab.

**Sending to chat**
- Simple mode: Shift+Right opens the selected result's menu (open, use, link or send to chat), to pick from with Up/Down and Enter.
- Loot sent to chat says where it drops: "[Thunderfury] dropped by Garr in Molten Core".

**Also**
- Fixes:
  - Typing Advanced syntax in Simple mode could raise an error during a long search.
  - "upgrades" inside an or-search kept using your gear and level from the first search.
  - An invisible click area could stay on screen after a window closed Terminal.
  - One failing reagent name could empty a profession's whole recipe list.
- Lighter and quicker: NPC role searches (vendor, repair, trainer), item type and stat filters do less work per row; tidier code throughout.

## 0.42.0

**Send anything to chat, in Simple mode too**
- Right-click any result to send it to chat: say, party or raid, guild, instance, a whisper to your target, or the chat box to send it yourself.
- NPCs, mailboxes and dungeon entrances go with a map pin and what you searched for: "Nearby innkeeper: …", "Nearby mailbox: [pin]".
- Advanced mode's `>>` says what you sent: `@npc reagent is:vendor sort:nearest >> guild` sends "Nearby reagent vendor: <name> [pin]".

**Finding gear**
- "helm upgrades" (or just "upgrades") lists only gear you can equip now: your level, your class, near your current item level or better. In Advanced mode it's `is:upgrade`.
- "helmet" on its own lists every helmet.
- Instance shorthand comes first: "rfk" lists Razorfen Kraul's loot, "rfk helm" its helmets, "sfk" Shadowfang Keep's. Items whose letters just happen to fit no longer show up.
- "weapon damage" finds sharpening stones and weightstones. In Advanced mode it's `stat:weapondamage`, with amounts: `stat:weapondamage>=5`.

**Places**
- Dungeon and raid entrances: `@dungeon` and `@raid`, or Places and "nearest dungeon" in Simple mode. Enter opens the map on the entrance and pins it.
- Mailboxes: "nearest mailbox", or "nearest mailbox in ratchet", and `@mailbox` in Advanced mode. It shows the closest ones, how far and where, with the direction arrow; Enter pins one.
- "nearby" works like "nearest", and either can come last: "innkeeper nearby".

**Advanced mode**
- Alt+` turns a Simple search into Advanced mode's command line for that one search: "nearest innkeeper" becomes `@npc is:innkeeper sort:nearest`. Pressed with Terminal closed, it opens in Advanced mode.
- Typing `@` lists every kind to pick from, and a filter like `stat:` or `q:` lists its values. Tab and Shift+Tab move through the list; Enter writes the pick.
- `in:goldshire` and `in:ratchet` know the towns.
- `trainer:` finds every trainer of a kind, whatever their title (Miner, Herbalist, riding instructors). `trainer:class` is your own class; `trainer:mine` is the mining trainers.

**Windows**
- `@panel` opens straight to a window's tab: Guild Roster, Guild Info, Character Stats, Equipment Manager and Titles.
- `@panel` also opens WoW Forever's Legacy window and its Challenges and Tree tabs, even with its button moved off the bar.

**Also**
- AtlasLoot Forever: WoW Forever's own items (Snake Eye Kaleidoscope…) show up under Loot once the server has named them.
- "stamina food" right after login finds your food straight away.
- `.atop`: Enter on an addon profiles it. You get its own CPU and memory graphs, how fast its memory grows, and the game's profiler numbers beside all addons'.
- Lighter and quicker:
  - Typing in Simple mode searches only what the previous letter found.
  - Questie's NPC list is freed after 10 unused minutes (about 5 MB).
  - Quest rows take less memory.
  - Results you've picked before no longer slow down broad searches.

## 0.41.0

- Simple mode is the default: type in plain words and pick where it was found (Bags, Quests, NPCs, Emotes…). Everything is searched, no `@` needed. `.advanced` switches to the full command line; `.simple` comes back.
- Plain words do the work: "stamina food", "attack power food", "rare sword", "use hearthstone", "nearest innkeeper", "vendor goldshire", "mining trainer in org".
- Terminal opens as just the prompt, with a suggestion to try; Shift+Right takes it. Down brings back your last search (Simple) or your recent picks (Advanced); Up brings back your last command.
- NPCs show their title (Mining Trainer, Banker) and, when selected, an arrow pointing the way to them.
- Advanced mode: `sort:nearest` puts NPCs closest first; `near:500` keeps those within 500 yards.
- Right-click any row for everything it can do.
- Search understands:
  - initials (scb, zg);
  - shorthand (brd, sw, org);
  - close spellings (hearhtstone);
  - emotes as slash commands (/dance).
- QuestieDB alone is enough for Questie's quests and NPCs.

## 0.39.5

- Fixes from a review pass:
  - A pasted style string changes only the look.
  - The copy bar never cuts off a style string's last line.
  - Reading the toy and pet journals never changes their filters.
- Lighter: earned achievements no longer re-read the whole list, and `sells:` looks its sellers up once per search.

## 0.39.4

- New kinds:
  - `@toy`: Enter uses it.
  - `@pet`: Enter summons it.
  - `@title`: Enter wears it.
- `@achievement` lists the achievements you haven't earned too, greyed, with their progress.
- New filters:
  - items: `is:quest`, `is:soulbound`, `is:boe`;
  - spells: `is:passive`, `is:ready`;
  - currencies: `is:capped`;
  - reputations: `standing:honored+`;
  - achievements: `is:done` / `is:todo`;
  - NPCs: `@npc sells:<item>`.
- `@addon`: Shift+Enter turns an addon on or off for this character. `@npc`: Shift+Enter targets the NPC.
