# Terminal: the questions layer (design, built in 1.0.76 onward)

- **Status:** built, 1.0.76-1.0.80 (November 3, 2026; section 8 says what each phase did). Written against `main` at
  1.0.75 (1996c8c). The player asked for the rewrite ("fix up /
  re-write the questions layer ... make sure this is tested against and committed to design"). It is built on `main`, one
  versioned commit per phase (CLAUDE.md's rules: TOCs bumped, a test per fix, `.changelog` kept), and each phase records
  what it actually did in section 8.
- **Scope:** Simple mode's plain-word questions (`Scan.ANSWERS`, Search/Questions/Questions.lua): how a line is
  recognized as one of them, which one gets it when several could, and how its answer is made. The chains (`>`, Chains.lua)
  stay as they are: they are already one pipeline for the answer and for Alt+`. The search engine changes only where
  section 5 says so.

## 1. Why

The 1.0.75 survey and a read of every question (three inventories, November 3, 2026) found three problems in the
structure, not in single questions:

1. **The list's order decides.** `Scan.ANSWERS` held 58 recognizers, and the first that took a line answered it. About
   20 entries had comments saying "before X, because ..." (1.0.65 moved `HaveQ` after Mail because "do i have mail" was
   read as an item count). Adding a question meant reading the whole list, and a new one could take lines from an old
   one silently.
2. **An answer was a second copy of the search.** Most questions had their own `Answer` (walk a list, filter, sort, cut:
   54 `ScoreInOrder` calls in 31 files) and also a `ToAdvanced` writing "the same thing" as an Advanced line for Alt+`.
   The two were written by hand and differed. Found: RepQuests, QuestNeeds and QuestsHere listed quests your race or
   class can't take (or ones done) in Advanced only; TurnIn, Spells, QuestDrop, MissingRecipes, ClassSpells, Library
   Books, Armory and the reward-item quests came in another order; Group's "tanks and healers" was written `is:tank
   is:healer` (both at once: nobody); Durability's `is:damaged` dropped the "Repair all" row; CanCraft's Mining missed the
   Smelting recipes; HaveQ listed an item twice (@item and @stored); collections, the bank and vendor upgrades were cut at
   100 rows in Advanced only; `reward:bag` never said it was loading, so an early search stayed empty.
3. **Each recognizer reads the line its own way.** 57 `ns.QuestionText` calls with their own trimming and patterns.

## 2. The model

A question is an entry in one registry (`ns.Questions`, `Scan.ANSWERS` is its list):

```lua
Q.Add({
	id = "QuestNeeds",                -- unique; tests, the golden file and `over` name it
	ask = function(text) ... end,     -- the recognizer: what the line asks (and a second value), or nil
	-- one of:
	line = function(q, extra) ... end,    -- a SEARCH question: the Advanced line that answers it (section 4)
	answer = function(q, extra) ... end,  -- an OWN answer: rows, note, isTrail (section 4.2)
	toAdvanced = function(q, extra) ... end, -- with answer: Alt+`'s line (nil: the words as typed)
	note = function(q, rows) ... end,     -- a SEARCH question's footer (its title), optional
	empty = function(q) ... end,          -- a SEARCH question's row when nothing is found, optional
	over = { "HaveQ" },                   -- the entries it beats when both understand the line equally (section 3)
	examples = { "tailoring quests", "daily quests" }, -- lines it must answer (section 6)
	custom = "why no search gives these rows", -- an OWN answer says why it is one
	ownDates = true, perField = true,    -- as before
})
```

`Asks("Name")` stays the shorthand for a module: its `Question`; `Line` (nil for a question it answers itself),
`Footer`, `None`, `Lead` (rows on top, "Drop all N") and `Mark` (which row is the answer) for a search question; `Answer` and `ToAdvanced` for an own
answer, or where `Line` gives none ("my mail"). (Not `Note`/`Empty`: Plan.lua's `PL.Note` and CombatLog.lua's `CB.Line`
were taken; CombatLog passes its `QuestionLine` explicitly.) Tests ask a question as the search does with
`ns.Questions.Answer(text)` -> rows, note.

## 3. Which question gets a line

Every entry is asked. When one takes the line, it gets it. When several do, the one that **understands more of the
line's words** gets it:

- A word is *understood* by an entry when the entry no longer takes the line with that word replaced by a word nothing
  knows (`Q.PROBE`, "zzqx"). A cue word ("quests", "mounts", "who"), a word naming a thing the entry looks up (a
  profession, a quest, an NPC, an instance) or a filler word the entry accepts only among its own are all understood. A
  free slot ("how many ___ do i have", "quests for ___") is not: anything fits there.
- An entry whose `over` names the other wins outright: a decision made on purpose, by a review or the player, written
  where it is made and tested, instead of a place in the list (1.0.76 turned each "before X, because ..." note into one).
- An entry marked `last` (PerField: any "<list> by <field>" line; HowTo: Terminal's own help) loses to every other that
  takes the line, but those its `over` names.
- Else more understood words wins; else the earlier entry in the list (as before). The probe runs only when two or
  more entries take the line, and the ranking of a line is kept while one search runs (`Q.Ranked`, `Q.Begin`/`Q.Finish`
  in UI:Search; outside a search it is asked again, what it reads may have changed).
- The answer asks the entries in that ranking and the first whose answer gives rows answers (an own answer may still say
  nil and pass the line on, as before).

So "how many mounts do i have" is the collections' (it understands "mounts"; the item count only has a slot there), and
"do i have mail" the mail's, without either knowing of the other. A tie that list order would settle silently is a test
failure for a line in `examples` (section 6): ties between examples must be declared with `over`.

## 4. How a question is answered

### 4.1 A search question (`line`)

Its answer **is** the search of its Advanced line: the registry writes the line (with the filters and sorts typed after
the question, `Scan.WithTail`, as now) and the search runs it, in either mode. Alt+` writes the same line. The answer
and Alt+` can't differ, because there is one of them.

- A line with steps (`| group by zone`, `| sum value`) is read at the steps stage, as "quests per zone" was: the `per`
  recognizer (now in Questions.lua, `Q.StepLine`) claims the line and TakeAggregate searches its query with its steps.
  A line without steps is searched straight from `Scan.Answer` (`Scan.SearchLine`: `UI:SearchText(line)`).
- `note(q, rows)` (a module's `Footer`) puts the question's title in the footer; `empty(q)` (`None`) gives the row shown
  when nothing is found (why there is none); `lead(q, rows)` (`Lead`) a row on top doing it to them all ("Drop all N");
  `mark(q, rows)` (`Mark`) draws the row that is the answer as such ("Best: ..." in gold, still that row).
  These are the only things a question adds to the search's rows, and only when asked as a question.
- A field the answer showed in the detail is the search's: a sort's or a word's `ns.FIELD_DETAIL` (sort:slots,
  sort:ahvalue, sort:cantake, is:itemstart), so Advanced mode shows it too.
- What the search reads (Why is this here?, the bar's picks, the parse golden's fields) is the line's reading.

### 4.2 An own answer (`answer`)

Kept only where no search can list the same rows, each with its reason in `custom` (as built, 1.0.80; the test
"[questions: own answers say why]" fails for an entry with no reason whose example isn't answered by its line):

| Question | Why it is its own |
|---|---|
| Suggest | rows made from the game's state (durability, training, turn-ins...), no list holds them |
| SpellIds, ObjectIds | rows made on the spot from four sources; no list of ids |
| Talents | descriptions read with families of like words, yours first |
| Zones | ranked by fit, quest counts and distance, from Z.LIST |
| LevelOf | one row from three kinds: the level is the answer |
| HearthBind, XpRate | a game value, session state |
| Biome | a place's area types: the game's lists of areas (Search/Questions/Biome.lua, generated by `tests/gen_data.py biomes`), no list of rows holds them (1.9.3; a dungeon and the building outside it named alike stay apart, 1.9.4) |
| Corpse | your corpse, then the three nearest spirit healers |
| QuestPeople, NearQuests | a quest's giver / turn-in NPC: no relation in the search for it |
| QuestAccess | reasons, not rows a list holds: what stops you taking one quest |
| QuestChains | your log's quests, each with its place in its chain: no list holds that (1.11.2; Enter walks to its whole chain) |
| QuestTrack | its rows are the plan (to track / to untrack), with the "Track N" row that does it |
| HowTo | Terminal's own help: explanations, no list holds them (1.7.7; it takes a line only when every word fits a topic. `last` since the 1.14.0 survey: "how do i share a quest", "how do i see my mail" are the game's questions; `over` Chains, whose free slot takes anything: "how do i make my own command" isn't a craft) |
| InstanceBosses | boss rows whose Enter walks to the drops chain |
| AhUpgradesQ, QuestUpgrades, VendorUpgrades | what is an upgrade by how much; a giver's distance or dungeon |
| RepQuests | ranked by the reputation the faction asked for gives (its Alt+` lists the same quests: is:foryou) |
| RewardQuests | the quests in the order of the items they reward, with the item's chain |
| BiggerBags, HaveQ | one row per item from several lists (bags, bank, alts; loot, recipes) |
| Chains, AttuneHow | a chain already: the same pipeline either way |
| Armory, OneForAllWorld, HunterPets | OneForAll's own rows and orders (a faction's rewards by standing, a boat by where it goes, beasts that aren't @npc rows); the item sets also AtlasLoot's (1.4.9); a bonus said with a faction's rewards ("argent dawn rewards against trolls") is its `bonus:` filter (1.8.2) |
| ProfTraining | can-learn first, then the skill needed, with the next rank's text |
| OneForAllBosses | OneForAll's bosses aren't a list: one row per boss, its level and type |
| Partly: Crates (the cheapest by gold a Favor, OneForAll's plan for an amount; the list and "crates i can fill" are search questions), Mail ("my mail", gold, auction mail), WhatsTraining (what it costs), ClassSpells (upcoming, a level, a name), Attunements and CollectionsQ (with words), QuestNeeds (a standing needed), QuestsHere (level or zone unknown), AuctionatorQ (bags and bank together, alts, everywhere), LibraryBooks (rewards, nearest) | their other forms are search questions |

An own answer is still filtered and sorted by what's typed after it and by the bar (`Scan.AnswerView`).

## 5. What the search gains

Each a filter, sort or field anyone can type in Advanced mode, added where a question needed it:

- **`sort:list`**: the rows in their lists' own order (their `_rank`, else the order the list gives them), never your
  picks first. (Spells and the quest log needed no `_rank`: Keyed's tie is the row's place, the list's order.)
- **No 100-row cut for a sorted list with no words**: `@bank sort:name` lists the whole bank (up to `Score.LIST_MAX`).
- **Quest filters**: `is:foryou` (your race, class and side may take it: `QR.ForYou`), `is:cantake` (you can take it now,
  one rule for every place that asks, `QR.CanTakeAll`: your side by its givers, its required level, its needs
  (`QR.MeetsRequires`), and nothing in QuestieDB's quest fields or OneForAll's prerequisites stops you: `QR.CanTakeNow`,
  QuestAccess.lua), `is:itemstart` (an item starts it), `is:started` (some progress made).
- **Recipe filter**: `prof:` (the recipe's profession, `profName`: Smelting is Mining's).
- **Sorts**: `sort:need` (the skill a recipe needs), `sort:grey` (grey quests first, then level), `sort:cantake` (quests
  you can take first, saying what each needs).
- **Fields shown**: a sort's or word's field in the detail where the answer showed it (`FIELD_DETAIL`, `SHOW_FIELD_FOR`).
- Planned and not built, the questions needing them staying own answers: `needrep:` (QuestNeeds' standing), `source:`
  on recipes to learn, `sort:rep` (RepQuests: a sort can't know which faction was asked), `| unique` (HaveQ,
  BiggerBags: one row per item).
- Fixes: `reward:bag` says it is loading (`F.loading`) while the reward index builds; `is:damaged` keeps the
  "Repair all" row; Group writes several roles as one `is:a|b`.

## 6. Invariants and their tests

1. **One line per search question.** For every `line` entry's examples, the rows of the question typed in Simple mode
   equal the rows of its Alt+` line typed in Advanced mode, in order (`tests/smoke/question_registry.lua`, "[questions: answer
   = Alt+`]").
2. **Every example goes to its owner.** Each entry's `examples` are answered by that entry and no other; a line two
   entries understand equally must be settled by `over` (the test names both). "[questions: examples]".
3. **No line changes owner by accident.** The parse golden records the question's id (not its index) for each corpus line;
   a phase that moves a line to another question shows it in `git diff tests/parse_golden.txt`.
4. **Every entry has an id, and an own answer says why** (`custom`), checked over the registry.
5. **Not slower.** `python tests/easybench.py 3` before and after each phase (FRONT_END.md §7): a keystroke on a question
   line may ask every entry (a plain search already did), and the probe runs only on conflicts.

## 7. Phases (each one commit, one version)

1. **1.0.76 — the registry and the ranking.** Ids for every entry, `Q.Ranked` (understood words, `over`, then order),
   examples for every entry, the tests of 6.2 and 6.4, the golden file by id. No answer changes; any line whose owner the
   ranking changes is checked against the old order and either kept (with `over`) or noted as a fix.
2. **1.0.77 — search questions.** `line`, `note`, `empty`; the `question` recognizer for lines with steps (PerField,
   BagWorth and AhValueQ move onto it; `PF.Line`'s special cases and `ns.PerFieldTaken` go); `sort:list`; no cut for
   a sorted list with no words; the test of 6.1.
3. **1.0.78 — the lists in their own order.** History, TurnIn, Buyback, LootLog, MyBank, Lockouts, Auctions, Calendar,
   GroupQuests, CombatLog, Attunements (the list), Durability, Group, Mail (filtered), What's Training, Collections,
   Spells (not on bars), QuestDrop, ClassSpells (known, a class), CanCraft, Plan.
4. **1.0.79 — quests and recipes.** QuestsHere, QuestNeeds, RepQuests, ItemQuests, AlmostDone, the reward questions
   (bags, an item, upgrades, vendor upgrades), MissingRecipes, with the filters and sorts of section 5.
5. **1.0.80 — counts and the rest.** HaveQ, BiggerBags (`| unique`), OneForAll's world and armory, Library Books (the
   lists), AuctionatorQ (bags, bank).

What can't be moved without losing something the player sees stays an own answer (4.2) and is listed there.

## 8. As built

### 1.0.76 (phase 1)

- `ns.Questions` (Questions.lua): `Q.Asks(name, more)`, `Q.Ranked(text)`, `Q.Understood(a, text)`, `Q.ById(id)`,
  `Q.Begin/Finish/Forget`. Every entry of `Scan.ANSWERS` has an id and, where the harness can read them, examples (83).
  `Scan.Ask` and `ns.QuestionToAdvancedOf` read `Q.Ranked`; `ns.PerFieldTaken` is "the best entry isn't PerField".
- The old order checked against the ranking over 1,163 lines (every quoted line of the smoke tests, the parse corpus,
  the examples): 288 taken by a question, 7 by several, 1 whose owner the counts alone would change ("lockouts by raid",
  PerField 3 words to Lockouts' 1; the 0.63.0 review kept it Lockouts', so PerField is `last`). The six others were
  settled by the list's order: each is now an `over` (QuestTrack over GroupQuests, BuybackQ over Auctions, GroupQuests
  over Group, MissingRecipes over Group, QuestsHere over Zones; LootLog over Chains also wins by the count). The
  "before X" notes of entries the harness can't read (OneForAll, Auctionator, Attune, What's Training) became `over`
  as written: Armory and AuctionatorQ over Auctions, AhValueQ, AttuneHow, SpellIds, Talents over Chains, HunterPets over
  CollectionsQ and Chains, ProfTraining over WhatsTraining, WhatsTraining over ClassSpells, MissingRecipes over both,
  GroupQuests and QuestDrop over Attunements, BagQuests over RewardQuests, CollectionsQ and Mail over HaveQ.
- The parse golden names the question by id: its diff was the 47 index-to-id swaps only.
- easybench (3 runs each, same session): Simple total 7327.5 -> 7390.5 ms (+0.9%), worst key 19.7 -> 19.0 ms;
  Advanced 4919.3 -> 4921.3 ms.
- Tests: tests/smoke/question_registry.lua ([questions: ids], [questions: ranking] over stand-ins, [questions: examples],
  [questions: words understood], [questions: one search]).

### 1.0.77 (phase 2)

- An entry with `line(q, extra)` is a search question: `Scan.Ask` gives `{ searchLine }`, `Scan.Answer` adds the tail
  (`Scan.WithTail`: before the first `|` step or `>>` send) and `Scan.SearchLine` searches it (`UI:SearchText`, never in
  a pcall: it may yield; `Q.lineDepth` guards a line that is a question again), then `empty(q)` when nothing is real and
  `note(q, rows)` as `UI.answerNote`. SearchText keeps the line's reading as `whyQ` (Why is this here?).
- Step lines: `Q.StepLine(text)` (was `PF.Line`) reads the best entry's line, its Advanced tail before the "|", and splits
  it as A.Split does (by hand: A.Split reads the line, and this runs inside its reading). The "per" recognizer moved to
  Questions.lua and calls it. Entries with steps say `steps = true` (PerField, BagWorth, AhValueQ): only when one of them
  takes a line is it ranked, because every line read goes through the recognizer and the full ranking there ran
  phrase.lua and printers.lua out of their budget. `PF.Line`, `PF.Answer`, `PF.ToAdvanced`, `BW.Answer`/`ToAdvanced`, the
  AH value's `Answer`/`ToAdvanced` and `ns.PerFieldTaken` are gone.
- `sort:list` (also sort:order, sort:listed): Bar.lua's `KeyOf` gives `-_rank`, every row the same without one (Keyed's
  tie is the row's place: the list's order); not on the bar's Sort (no Aggregate field). APPLIES.sort.list names the
  lists with an order of their own. `.filters` has its line; `.explain` says "in their list's order".
- `Scan.Finalize`: a sorted search with no words keeps up to `Score.LIST_MAX` (1000) rows, not 100.
- Alt+` with the bar's picks writes them before a step line's "|" (Printers.lua, through `Scan.WithTail`).
- easybench, the two trees one after the other on the six slowest lines: 1381.0 / 1354.1 ms against 1362.3 / 1333.2 ms
  (Simple), worst key 21.3 / 20.9 against 20.8 / 19.8 ms. (Run side by side they had looked 4 ms apart: two runs at once
  share the processor.)
- Tests: [questions: answer = Alt+`] (a stand-in line question over 150 rows: Simple equals Advanced row for row, all
  150 in the list's order, its tail, note and empty row), [questions: sort:list], [questions: step lines].

### 1.0.78 (phase 3)

- Search questions now: History, TurnIn, BuybackQ, LootLog, MyBankQ, Lockouts, Auctions, Calendar, GroupQuests,
  CombatLog, Durability, Group, CanCraft, Plan, QuestDrop, UnplacedSpells; and in part (the rest their own answer):
  Attunements (no words; words name attunements, else their steps), Mail (filtered; "my mail", gold, auction mail mix
  in the news), WhatsTraining (not "how much": a list with its total), CollectionsQ (no words; words name rows by
  their starts), ClassSpells ("my spells", another class's).
- `Scan.WithTail` puts the words in Alt+`'s order (filters, then the sort; a sort typed takes the line's place), so Alt+`
  of Alt+` is the same line (printers.lua's idempotence over the corpus found "@drop sort:list since:today").
- `Scan.SearchLine`: the inner search's typed picks are dropped (the bar's typed filters are the prompt's; taking one
  off would cut the prompt where the line had it); a `Footer` that says nil leaves the search's own (sort:plan's);
  `Lead` rows go on top.
- New in the search: `prof:` (KEYS.prof / profession: a recipe's own profName, Smelting's recipes are Mining's, `_` for a
  space), `sort:grey` (Aggregate's `grey` field: grey first, the tie by level, then name; on the bar's Sort for quests).
- Fixes found by making the answer the search: Group's roles are one `is:tank|healer` (was both at once: nobody), and
  "and"/"or" are the group question's own words (was a name looked for: "tanks and healers" never answered);
  `is:damaged` keeps the "Repair all" row while anything is to repair (and `n` read with `select`: `D and D.Total()`
  keeps one value); `is:unbuffed` and `missing:food`/`missing:consumables` leave out the dead and the offline, as the
  question did; CanCraft and Plan name the profession with prof: ("mining" missed the Smelting recipes); ClassSpells'
  other class is `sort:level,name` (was by name in Advanced); Spells and QuestDrop keep their list's order.
- Tests: [questions: every search question] (36 examples: the question in Simple mode and its Alt+` in Advanced list the
  same rows), [questions: sort:grey, prof:]; group.lua (tanks and healers, missing:food); durability.lua (is:damaged's
  row); about 40 Alt+` expectations now end in the line's sort; tests that called an answer directly ask
  `ns.Questions.Answer(text)`.
- easybench (one after the other): Simple 7285.6 -> 7329.0 ms (+0.6%), worst key 22.4 -> 18.8 ms; Advanced 4857.9 ->
  4988.2 ms (+2.7%).

### 1.0.79 (phase 4)

- Search questions now: QuestsHere (`@questie lvl:a-b in:<zone> is:todo is:cantake sort:level,name`: its Alt+` had
  listed done quests and other races'), QuestNeeds for a profession, dailies and repeatables (`is:foryou`,
  `sort:cantake`, which says in the detail what each needs; the standing needed stays its own: no filter says it),
  ItemQuests (`@questie is:itemstart sort:list`, the detail naming the item), AlmostDone (`is:started` with `is:todo` /
  `-is:complete`, `sort:progress,name`: its Alt+` had stayed as typed), BagQuests (its reward: filter already kept to
  you; the footer counts the done ones again), MissingRecipes (`prof:`, `sort:need`; MR.Answer is now only what its
  footer and empty row read).
- Own answers, with their reasons (`custom`): RepQuests (ranked by the reputation the faction asked for gives; its Alt+`
  gained `is:foryou`), RewardQuests (in the order of the items rewarded, with the chain), QuestUpgrades and
  VendorUpgrades (what is an upgrade by how much, the giver's distance or dungeon).
- New in the search: `is:foryou`, `is:cantake`, `is:itemstart` (Rewards.lua), `is:started` (Others.lua), `sort:cantake`
  (Rewards.lua's field, the tie by level), `sort:need` (Aggregate's `need`, the tie by `prof`, a new text field that also
  groups: "| group by prof"). A sort or a word whose field has a detail of its own is said in the detail: Query.lua's
  showField reads `ns.FIELD_DETAIL[sort]` and `ns.SHOW_FIELD_FOR[word]` (was three sorts by name).
- Fix: `reward:bag` (quiver, ammo pouch) says it is loading while Questie's rewards are read (`QR.Building()`), so the
  search is made again: an early Advanced search stayed empty.
- Lines that name the quest log write `@questlog` (Alt+` of `@quest` prints `@questlog`: one line either way).
- Tests: [questions: quest filters] (is:foryou, is:cantake, sort:cantake, is:started, reward:bag's loading);
  [questions: every search question] now 45 examples; questbags.lua and questiedb.lua read the detail as shown and ask
  the registry.
- easybench: Simple 7278.7 -> 7195.5 ms, Advanced 4902.2 -> 4884.7 ms (the same).

### 1.0.80 (phase 5)

- Search questions now: LibraryBooks' lists (`@book [is:todo|is:done] sort:list`; the reward tiers and the nearest stay
  its own), AuctionatorQ for your bags or your bank alone (`@item|@bank is:auctionable sort:ahvalue`; `AN.DetailFor`, the
  ahvalue field's detail, also says the vendor's price and how old the AH price is, as the question did).
- Every other entry says why its answer is its own (`custom`), checked by [questions: own answers say why].
- Fix: `QR.SlotsOfRow` reads a recipe's (or one to learn's) bag through `Filters.ItemOf` (recipe rows have `makesItem`,
  not `itemID`): "bigger bags" and `slots:` left every craftable bag out ([questions: bags you can make]).
- easybench: Simple 7323.2 -> 7305.4 ms, Advanced 4868.4 -> 4899.3 ms (the same). Over the whole rewrite, against
  1.0.75: Simple 7327.5 -> 7305.4 ms, Advanced 4919.3 -> 4899.3 ms.
- In all: 58 entries; 23 are search questions, 9 more in part (each says why the rest is its own), 26 keep their own
  answer for a stated reason; 45 examples are checked row for row against their Alt+` line.

### Quest access (after 1.3.1)

- `Search/Questions/QuestAccess.lua` (`ns.QuestAccess`, after Suggest.lua in the TOC): can you take a quest, by
  QuestieDB's quest fields (questMeta.lua), read through LibQuestieDB's public `Quest.Get` (`QD.DB`), as Questie reads
  them: `preQuestSingle` any one done; `preQuestGroup` (only without a preQuestSingle) every one done (a positive id: or
  one of its own `exclusiveTo` done; a negative id: that quest done); `exclusiveTo` none done or in your log;
  `requiredMaxLevel`; `nextQuestInChain` not done or in your log; `parentQuest` in your log; `breadcrumbForQuestId` not
  done or in your log; `breadcrumbs` none in your log; `requiredSpell` known (negative: not known); `requiredMaxRep` your
  points under it (not known: not held against it). Done and in your log are the game's (IsQuestFlaggedCompleted,
  GetLogIndexForQuestID). A quest's fields are read once (`QA.Fields`, false for most quests: `QA.CanTake` says yes
  before anything else then); the game is asked once per quest per pass where a memo is kept (`Z.QuestFitter`'s). In
  a !t question (ns.Asker) the suggestions check only the asker's level cap, and "can i take X" isn't answered (your
  quests aren't theirs: 1.3.13).
- Used by `Z.QuestFitter` (where to quest, the zones' quest counts, quests near me), `is:cantake` and `sort:cantake`
  (quests here; the detail adds the first reason), quest upgrades.
- QuestAccess (own answer): "why can't i take <quest>", "can i take <quest>", "why isn't <quest> offered", "why is
  <quest> not available", "why don't i see <quest>". One row per reason ("Needs <quest> first" (one of several:
  "Needs A / B first"; a breadcrumb of it in your log too), "You took <quest>: it's one or the other" (done or in your
  log), "You took <quest>, which comes after it", "Only up to level 30", "A breadcrumb to <quest>, which you've taken",
  "Only while <quest> is in your log", "Needs <spell> learned", "Only under Friendly with <faction>"), each the quest it
  names (Enter, Shift+Enter and the tooltip are that quest's); also Done, In log, race/class/side, "Requires level N",
  skill/standing (QR.RequiresSaid); none: "Nothing stops you: you can take it". The footer is the quest's name. A
  name's quests: yours (QP.Which), the first not done. (Few new texts on purpose: the translations' 95% gate.)
- Forward chains: the `unlocks` relation (aliases unlock, next, after, followups, leadsto): `<quest> > unlocks` = its
  `nextQuestInChain`, `childQuests`, the quest it is a breadcrumb to, then the quests whose prerequisites name it (a
  reverse index made once per quest list: id -> ids), yours when some are; each says how ("next in its chain" for the
  first three, "needs it" for the rest) and done / in log. Words
  (Chains.lua's phrases, the Chains entry): "what does <quest> unlock", "what does <quest> lead to", "what comes after
  <quest>", "next quest after <quest>" (these two were the chain before it), "what quests come after", "quests after",
  "what follows". Tests: tests/smoke/questaccess.lua.
- The whole chain (1.11.2, the player's ask after the QuestChain addon: "a list of the quest chain from any step"): the
  `chain` relation (aliases questchain, questline) is `QA.ChainRows`: the quests before it (`QR.Chain`: every one of a
  group, of "any one" the one you can take, and beside it the other of a "one or the other" choice that leads on too),
  it, then every quest after it (`QA.Unlocks` followed on, yours only, at most `QR.MAX_CHAIN` steps in all and
  `QA.CHAIN_AFTER_DEPTH` deep), ordered by how many steps after it each is, then its level. Each step: "step N of M"
  ("the quest itself" on the one asked; "one or the other with X" where taking one shuts another step), its row's own
  detail (level, zone, done / in log), and "can take now" (`QR.CanTakeAll`) or the first reason it waits for
  (`QA.WhyNot`, "why can't i take"'s own list). The first step's `breadcrumbs` come first as "optional lead-in" rows,
  not counted, until that step is done or in your log. A last row (not pressable): "N of M done", "N in your log",
  "more after these" when cut; its detail what's next ("Chain done") and the best upgrade still ahead (`F.GearFit` /
  `F.GainOf` on the steps not done, as "quest upgrades" judges). Words: "quest chain for X", "X quest chain",
  "questline for X", "where does X lead". The quests before one alone are the `leadup` relation (aliases prereqs,
  prereq, prequests, before; "quests before X", "what leads to X", "prereqs for X"), what `chain` was until 1.11.2.
- QuestChains (own answer, `ns.QuestChains` in QuestAccess.lua): "my quest chains", "quest chains in my log": each
  quest in your log that's a step of a chain, "step N of M", how many are done, what it ends with; the nearest to
  finishing first; Enter walks to its whole chain (P.Phrase: "quest chain for X", or "X > chain"). Tests:
  tests/smoke/questchain.lua.

### Legacy and PvP ranks (after 1.3.2)

- Four search questions, `Providers/Legacy.lua` (WoW Forever's Legacy: challenges, points, rewards, the tree; the PvP
  ranks), each its list's line with `sort:list`:
  - LegacyPoints: "legacy points", "my legacy points" (`@legacy sort:list`: the points row on top, then every
    challenge); "which legacy points am i missing", "legacy challenges i havent done" (`is:todo`); "legacy challenges
    done" (`is:done`); a group word narrows it, "what gives legacy points for mage", "blacksmithing legacy points",
    "legacy points for my class" (`cat:<word>`, and what gives them for a group is the todo ones). A group word is a
    class (English, the client's names) or a start of a challenge category's name (or its parent's, or their initials:
    pvp); any other word and it isn't this question. Needs "legacy" and points/challenges.
  - LegacyRewards: "legacy rewards", "what can i claim with legacy points" (`@legacyreward`).
  - LegacyPerks: "legacy perks", "my perks", "legacy talents" (`@legacyperk`). Not "legacy tree" alone: that's the
    window's own row (Panels.lua).
  - PvpRank: "my pvp rank", "rank points", "pvp rank rewards", "what does pvp rank 11 unlock" (`@pvprank rank:11`: a
    rank isn't a level, so not `lvl:`, which Simple lines like "from level 10 to 20" read).
- Asked as a question, the Legacy window's row for that page (Panels.lua's Legacy Challenges / Rewards / Tree) is the
  lead row, and with nothing found it stays above the line saying why (the question takes lines that searched the
  panel rows before). Footers: the points earned and challenges done, the points to spend, your rank.
- Tests: tests/smoke/legacy.lua "[legacy: questions]" (owners, Alt+` lines, rows).

### OneForAll's enchants

- One search question, Enchants (`Providers/Integrations/OneForAll/Enchants.lua`, @enchant from AtlasLoot's Enchanting
  spells that make no item, kept with its loot index (1.3.10), then OneForAll's ENCHANT_OPTIONS/ENCHANTS read at run time
  that AtlasLoot doesn't list; a spell in both takes OneForAll's slot masks and stats, 1.3.11), its line `@enchant ... sort:list`: "enchants for bracers" (`slot:bracers`:
  any slot word, Filters/Items.lua's SLOT_ALIAS), "enchants for my weapon" (your main hand's slot: `slot:2h` for a
  two-hander, else `slot:1h`; nothing worn: `slot:weapon`), "agility enchants" (`stat:agility`: Upgrades.lua's
  F.STAT_WORDS), "enchants i can make" (`is:known`: the recipe in your index or IsPlayerSpell). Needs an enchant word and
  one of those (or a word some enchant has): "enchants" alone is the list's own name.
- Tests: tests/smoke/oneforall_enchants.lua.

### More item sources, and what tokens give (after 1.3.4)

- The sources chain ("where to get / find / farm <item>", `<item> > sources`) has three more sources, each a row whose
  Enter walks on where there's a step:
  - Containers: QuestieDB's item field `itemDrops` (the items it comes out of: clams, lockboxes, bags), in Chains.lua's
    `AddQuestie` (`P.ITEM_WORDS.contains`/`foundIn`): the container's row, "Contains it" (chat: "found in"), Enter: the
    container's own sources. Not for recipe items (the learn chain's words have none).
  - OneForAll's `REAGENT_SOURCES` (Providers/Integrations/OneForAll/Reagents.lua, a "sources" definition registered at
    its setup): `sk` the NPCs to skin (Questie's NPC rows through `P.AddNpcs`, nearest first, "Skinning"; one Questie
    doesn't know: OneForAll's `REAGENT_MOBS` name, a plain row), `f` the zones to fish (the zone's @map row through
    `Zones.Row`, "Fishing 130"; a zone Terminal's list doesn't name: a plain row), `de` "Disenchanting items of item
    level a-b", `ci` the item it's found in (by name through Questie's names: its row; else plain), `c` what makes it
    (only when neither your recipes nor AtlasLoot's crafts say). Its `v`/`d` are Questie's already. Missing table: quiet
    (optional part); one in another shape: said once.
  - Tokens: AtlasLoot's `Data.Token` (Search/Questions/Tokens.lua, a "sources" definition): the tokens of the loot list
    giving it (a reverse index made once per loot list), "Gives it" / "Contains it" (a sack: types 2 and 11), the class
    when the token is per class.
- What a token gives: a second `rewards` definition (Tokens.lua, after Rewards.lua in the TOC so the quest's stays the
  first): `<token> > rewards` / `> gives`, and the phrases "what does <token> give", "what do i get for <token>", "what
  does <token> turn into / contain", "what's in <token>", only when the words name a token of the loot list exactly
  (`P.TokenNamed`, the phrase's "token" check). `TK.Gives`: the first group (before a 0) without the token itself;
  class groups ("CLASS_PRIEST") each their class's, yours first (`GetClassItemsForToken`), each row saying the class;
  types 2/3/9/11 (possible items, quest rewards, loot, contents) every group; 5/7/10 (a reagent for crafts, bought
  with, achievements) nothing. Rows "From <token>".
- Tests: tests/smoke/pipes_sources.lua.

### A hunter's pet food; OneForAll's bosses

- PetFood, a search question (Search/Questions/PetFood.lua): "what can my pet eat", "pet food", "feed my pet" are
  `@item is:petfood` (the game's `C_PetInfo.CanPetEatItem`, else QuestieDB's item `foodType` against
  `C_PetInfo.GetPetFoodTypes()`' diet); "who sells pet food", "nearest pet food vendor", "where to buy pet food" are
  `@npc sells:petfood faction:friendly sort:distance` (Questie's vendors of food of that diet). Both GetPetFoodTypes and
  CanPetEatItem are in Forever's own UI code (PetHappiness.lua, ItemUtil.lua). Its footer is the diet as the game's pet
  tooltip says it (PET_DIET_TEMPLATE); not a hunter, or no pet out: a note says it's for a hunter with a pet out.
- OneForAllBosses, its own answer (Providers/Integrations/OneForAll/Bosses.lua): "summoned bosses in blackrock spire",
  "which bosses are summoned": OneForAll's DUNGEONS' bosses whose BOSS_SUMMONED is set, each with its instance, level
  (BOSS_LEVELS or its GetBossLevel) and type (BOSS_TYPES). LevelOf ("what level is vancleef") asks OneForAll's bosses by
  part of a name when nothing else has the name, and says a Questie NPC's type and "Summoned" when OneForAll knows it.
- Tests: tests/smoke/petfood.lua, tests/smoke/oneforall_bosses.lua.

### DungeonJournal's favorites

- DungeonJournalFavourites, a search question (Providers/Integrations/DungeonJournal.lua, 1.5.3): "my favorites",
  "dungeon journal favorites", "favorite items" (the UK spellings too) are `@favorite` (also `@favourite`: US spelling
  first since 1.6.0; the items starred in DungeonJournal, this character's, from its saved favorites), only while it's
  installed: "favorite mounts" stays the collections' question. Its footer names the journal; none starred: a note
  says how to star one. `is:favorite` finds them in @loot, @item and @gear too (Providers/Collections.lua's
  is:favorite).
- Tests: tests/smoke/dungeonjournal.lua.

### The same question, said another way (after 1.14.0)

- A survey asked each question about 330 ways; tests/smoke/questions_wordings.lua holds the wordings that worked beside
  those that didn't, each with the question that must get it. A new wording goes there. What must stay a name's: every
  quest, NPC, item and object name of QuestieDB asked as a line (73 were some question's before it, 70 after).
- Cue words, not whole sentences: XpRate, HearthBind, LevelOf, QuestPeople, QuestsHere and RepQuests read the words that
  make the question and a short list of little words around them; any other word leaves the line to the others.
- HaveQ answers only for what is an item: something you carry (`Forms`: the plural and the singular, "runes of
  teleportation" too), else a name QuestieDB has (`F.QuestieItemNamed`: "You don't carry X"), else nil. A word is matched
  at the start of a name's word, a singular made of a plural as a whole word ("ore" isn't Core of Earth).
- New search questions: VendorSells ("vendor sells refreshing": `@npc sells:refreshing faction:friendly sort:distance`)
  and WayTo ("how to get into hyjal": `@map @flight @dungeon @raid hyjal`, only when the words name a zone, a dungeon, a
  raid or a place Terminal knows; AttuneHow is `over` it).
- "raid quests" are quests for raids, as "dungeon quests"; "my raid's quests", "raid quests to share" are GroupQuests'.
- "Did you mean" (DidYouMean.lua): the examples here are its phrases too (not of an entry with `namesExamples`). Whether
  the question takes one now is asked only when it's about to be offered (`DYM.Taken`, 1.14.10), and a line it put right
  is offered only when it leads to an answer (`DYM.Leads`: a question, or a search that finds something; it pauses as the
  search it runs in does). Also under a search that stopped at "none near you", and under "where is".
- QuestUpgrades spreads over frames as the vendor upgrades do, and its judging is kept `QR.UPGRADE_KEEP` seconds.

### Crafts, alts and consumables (after 1.15.0)

- CraftProfit ("what can i craft for profit", "cheapest boots enchant", "cheapest way to level first aid"):
  `@recipe profit:>0 sort:profit`, `craftcost:>0 sort:craftcost`, `@enchant` for an enchant, `@altrecipe` for your alts or
  one of them by name. A profession of two words is one (`first_aid`) before the words are read. Its None says first that
  no recipes are known, then that nothing gives a price, then that nothing passed.
  Cooking has its own order and advice ("what should i cook for profit", "chef profit", "most profitable food", 1.16.1):
  `@recipe prof:cooking profit:>0 sort:daily`, by what 20 of them bring in a day, or as many as sell in one (TSM's
  region average; Auctionator says none: twenty of each). Its footer says the Legacy Tree's Master Chef is counted;
  the best dish's tooltip what your ranks add, what the rest would bring, the points you have left. Your alts' dishes are
  counted without it: each character spends the account's points itself.
  The most profitable row is the answer, "Best: ..." (its Mark, 1.16.2). A row says only its profit and what twenty bring;
  the sum behind it (price, cut, mats, how many sell) is in its tooltip (a sort's `tip`, Bar.lua): rows saying it all were
  cut off.
- What a craft brings (`CP.Figures`): the AH price now, or TSM's market value when that's less (`AN.SellPrice`), less the
  cut; a vendor's price when it's more. A vendor's mat costs what the client says (`AN.VENDOR`, less Bartering), or what a
  vendor's window asked you for it, before TSM's word.
- AltRecipes ("which alt can make thorium belt", "what recipes do my alts know"): `@altrecipe` and the words of what's made.
  Each word for making is taken out, not only the first; "enchant" stays once another was said. "for my alt" is the other
  way round, and "who can make a group" names nothing a recipe makes: neither is this question.
- TrainersOf (WhereToLearn.lua): "who teaches fishing" and "where can i learn riding" write the same trainer search in both
  modes (`E.TrainerProfs`: `trainer:fishing`, `trainer:riding`); a recipe's or an enchant's name stays the chains'.
- BestConsumables ("best consumables", "best healing potion", "cheap agility elixir"): `@supply` with `is:best`, or
  `purpose:` and `is:usable`; cheap is `is:cheap`, or `strong:` and `buycost:>0`, the cheapest first. "health" is more
  health, "healing" healing power, except with what heals anyway (a potion, a bandage, a healthstone).
- The chains' "what quest needs wool cloth", "what quests does marshal dughan give", "what is in big-mouth clam" are phrases
  (Chains.lua, QuestItems.lua), taken only when the words name such an item, NPC or container whole.
- Tests: craftprofit, chefprofit, altrecipes, questsof, rawmats and the consumables files in tests/smoke.

### Rotations, Writs, item uses, looks and camps (after 1.16.0)

- Rotations ("my rotation", "mage aoe", "how to play fury warrior"): `@rotation class: spec: build: part: sort:list`. Unsaid, the
  spec is `.weights`' tree, else your talents', else the class's usual one. A tank or a healer is said to have none. The
  headings over the parts are the list's own (`arrange`, run by `Scan.Finish` in both modes), only in the list's order.
- Writs ("craftsman's writs", "cheapest writs"): `@writ` with `is:todo`, `is:craftable`, `prof:`, `sort:buycost`.
- ItemUses ("what cures poison", "items that teleport"): `@itemuse does:`. A slot or a stat word beside it is the bonus
  search's; "what spell cures poison" is about spells. A line is held against the phrases only when a word begins one.
- Looks ("missing transmog", "looks im missing from deadmines"): `is:newlook` on `@loot` or your own lists; "look at" and "look
  up" aren't it.
- CampFeatures ("which camp feature gives crit"): `@camp`; Footlockers ("nearest footlocker", "where can i level lockpicking"):
  `@footlocker`; AltsXp ("my alts", "which alt has the most rested xp"): `@experience`.
- BuyWith ("what can i buy with undermine reals"): `@loot buywith: sort:buywith`. BossAbilities ("onyxia abilities"):
  `@bossability boss:`. Zones also takes "fishing skill for feralas"; TrainersOf the weapon masters ("where to learn swords").
- Tests: rotations, writs, itemuses, looks, camp, buywith, oneforall_bossabilities, chefprofit in tests/smoke.
