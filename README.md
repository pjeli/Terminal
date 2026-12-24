# Terminal

**One search box for the whole game.** An addon for World of Warcraft: Forever.

Press `` ` ``, type what you want in plain words, press Enter. Terminal finds it, opens the right window and points at it.

> nearest innkeeper · mats for thorium belt · who drops linen cloth · upgrades · quests near me · where is my body ·
> will my quests level me · free keys · what should i do

It works on its own, and answers more with the addons you already have: Questie or QuestieDB, AtlasLoot, OneForAll,
Attune, TradeSkillMaster, Auctionator, Pawn, Syndicator, TomTom and others. It reads them while the game runs and copies
none of their data. English, German, French, Spanish, Russian and Chinese (simplified).

## Install

- [CurseForge](https://www.curseforge.com/projects/1723255), [Wago](https://addons.wago.io/addons/qGZAZQKd), or the ZIP of
  the [latest release](https://github.com/pjeli/Terminal/releases/latest).
- By hand: unzip into `Interface\AddOns`. There are three folders, and all of them belong there: `Terminal`,
  `Terminal_Extras` and `Terminal_Share` (turn the last two off in the AddOn list if you don't want them).
- After an update, restart the game: a `/reload` doesn't load new files.

## First steps

| | |
|---|---|
| `` ` `` or `/term` | Open and close it (`.bind` sets another key) |
| **Enter**, **Shift+Enter** | The two things a result does, said in the footer |
| **Right-click** | Everything a result can do, and why it's there |
| **F1**, `.tour`, `.help` | Every key, a one-minute tour, what you can type |
| `.integrations` | Which of your addons Terminal found, and what each adds |

Plain words are enough. There is also a syntax for those who want one (`@npc is:vendor in:barrens sort:distance`,
`thorium belt > mats > alts`, `@item | sum value by quality`): `.filters`, `.chains`, and **Alt+`** on any plain line
shows it written that way.

## Something wrong?

`.report what happened` puts a report in a window to copy, without your characters' names. `.selftest` checks that the
game gives Terminal what it needs, and `.report` adds what failed. Paste it as a
[GitHub issue](https://github.com/pjeli/Terminal/issues) or a comment on CurseForge.

## For addon authors

Your addon can add its own list to Terminal in a few lines: [docs/PROVIDERS.md](docs/PROVIDERS.md), with an example in
[docs/example](docs/example).

## Working on it

Clone it as `Interface\AddOns\Terminal`; copy `Terminal_Extras` and `Terminal_Share` beside it to load those too. The tests
run Terminal outside the game, in Lua 5.1 with a stand-in for the game's functions:

```
pip install lupa==2.8 luaparser==4.2.0
python tests/run_smoke.py            # everything, about ten seconds
python tests/run_smoke.py pawn mail  # only those files of tests/smoke/
python tests/check.py                # syntax, globals, translations, the package
python tests/perf.py                 # what a fixed set of searches costs
python tests/real_addons.py          # against the addons installed beside it (local only)
```

| | |
|---|---|
| `Core/`, `Search/`, `UI/` | The frame and registries, the search and its questions, the window |
| `Providers/` | One file per kind of thing searched; `Integrations/` for other addons |
| [docs/QUESTIONS.md](docs/QUESTIONS.md) | How plain-word questions are answered |
| [docs/DATA_SOURCES.md](docs/DATA_SOURCES.md) | Where Terminal's own world data comes from |
| [docs/SHARE.md](docs/SHARE.md), [docs/ASK.md](docs/ASK.md), [docs/CONSOLE.md](docs/CONSOLE.md) | Terminal: Share, `!t`, the console |

What changed: [CHANGELOG.md](CHANGELOG.md). Translations are taken on CurseForge's Localization tab.

[MIT](LICENSE)
