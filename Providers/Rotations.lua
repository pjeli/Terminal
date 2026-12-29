-- Damage rotations (1.16.16, the player's ask: "a DPS rotation search for each of the specs ... curate the list from online
-- sources, preferably WoWHead"): what each damage spec casts first, on one target and on several, and when its cooldowns go.
--   what     curated by hand from Wowhead's WoW Forever guides, one a spec, read one at a time on December 29, 2026 and
--            checked against Method's (docs/DATA_SOURCES.md, "Damage rotations"): the order and the condition only, in
--            Terminal's own words. Enter gives the guide's address: the why is its author's
--   spells   their ids from the client's own data (tests/gen_data.py rotations: a spell this client doesn't have fails it);
--            names, icons and texts are the game's
-- Rows: @rotation, one a step, in order: before the pull, the opener, on one target, cooldowns, on several targets; each
-- part under a heading of its own while they're listed in that order (RO.Arrange, 1.16.23, the player's ask).
--   "my rotation", "fury warrior rotation", "frost mage aoe rotation", "combat rogue opener"   (RO.Question)

local ns = select(2, ...)
local L = ns.L
local F = ns.Filters
local Safe, Str, Lower = ns.Safe, ns.Str, ns.Lower
local SEP = ns.DETAIL_SEP

local RO = {}
ns.Rotations = RO

RO.GUIDE = "https://www.wowhead.com/forever/guide/classes/%s/rotation-cooldowns-pve-dps"

-- a step: the spell, then when (RO.WHEN's keys, what they take after them). `build`: another way to play the spec, asked
-- for by its words ("frostfire mage rotation"); without one, the spec's usual way
RO.LISTS = {
	{ class = "WARRIOR", spec = "arms", page = "warrior/arms", date = "2026-12-21",
		single = { "Battle Shout|up", "Sunder Armor|up|stacks 5", "Slam|ready", "Mortal Strike|ready", "Rend|up", "Overpower|ready|ending",
			"Execute|health 20", "Spearing Strike|ragebelow 85", "Reckless Swings|ready", "Hamstring|rage 45", "Heroic Strike|rage 70",
			"Thunder Clap|up|alone", "Demoralizing Shout|up|alone" },
		cooldown = { "Recklessness|health 20|extras" },
		aoe = { "Battle Shout|up", "Reckless Swings|incoming", "Sunder Armor|main|stacks 5", "Sweeping Strikes|ready", "Whirlwind|ready", "Slam|ready",
			"Mortal Strike|ready", "Rend|main", "Overpower|ready|ending", "Cleave|rage 60", "Spearing Strike|ragebelow 85", "Execute|health 20",
			"Reckless Swings|ready", "Hamstring|rage 55", "Thunder Clap|up", "Demoralizing Shout|up" } },
	{ class = "WARRIOR", spec = "fury", page = "warrior/fury", date = "2026-12-25",
		single = { "Battle Shout|up", "Sunder Armor|up|party", "Whirlwind|ready", "Execute|health 20", "Bloodthirst|ready", "Overpower|ragebelow 40",
			"Reckless Swings|ready", "Rend|up", "Spearing Strike|stance Battle Stance", "Heroic Strike|rage 65", "Hamstring|rage 85" },
		cooldown = { "Death Wish|health 20|extras", "Recklessness|with Death Wish" },
		aoe = { "Battle Shout|up", "Sunder Armor|main|party", "Whirlwind|ready", "Execute|main|health 20", "Bloodthirst|ready", "Reckless Swings|ready",
			"Overpower|ragebelow 30", "Cleave|rage 60" } },
	{ class = "PALADIN", spec = "retribution", page = "paladin/retribution", date = "2026-12-13",
		before = { "Seal of the Crusader|judge Seal of Command" },
		single = { "Seal of Command|up", "Judgement|ready", "Hammer of Wrath|health 20", "Holy Strike|ready",
			"Seal of Righteousness|at 3 Unsealed Wrath|swing Seal of Command", "Exorcism|undead", "Consecration|mana" },
		aoe = { "Seal of Command|up", "Judgement|ready", "Consecration|mana", "Hammer of Wrath|health 20", "Holy Strike|ready",
			"Seal of Righteousness|at 3 Unsealed Wrath|swing Seal of Command", "Exorcism|undead" } },
	{ class = "PALADIN", spec = "retribution", build = "holyshock", page = "paladin/retribution", date = "2026-12-13",
		before = { "Seal of the Crusader|judge Seal of Righteousness" },
		single = { "Seal of Righteousness|up", "Judgement|ready", "Consecration|mana", "Holy Strike|ready", "Holy Shock|ready",
			"Hammer of Wrath|health 20", "Exorcism|undead" },
		cooldown = { "Divine Favor|with Holy Shock" } },
	{ class = "HUNTER", spec = "beastmastery", page = "hunter/beast-mastery", date = "2026-12-17",
		before = { "Trueshot Aura|up" },
		single = { "Hunter's Mark|up", "Serpent Sting|up", "Summon Hawk|ready", "Arcane Shot|third Summon Hawk", "Aimed Shot|ready" },
		cooldown = { "Bestial Wrath|ready|extras", "Rapid Fire|ready|extras" },
		aoe = { "Hunter's Mark|main", "Multi-Shot|few 4", "Explosive Trap|mana", "Volley|channel", "Serpent Sting|usual" } },
	{ class = "HUNTER", spec = "marksmanship", page = "hunter/marksmanship", date = "2026-12-17",
		before = { "Trueshot Aura|up" },
		single = { "Hunter's Mark|up", "Serpent Sting|up", "Arcane Shot|ready", "Aimed Shot|ready", "Sniper Shot|ready" },
		cooldown = { "Rapid Fire|ready|extras" },
		aoe = { "Hunter's Mark|main", "Multi-Shot|ready", "Explosive Trap|mana", "Volley|channel", "Serpent Sting|usual" } },
	{ class = "HUNTER", spec = "survival", page = "hunter/survival", date = "2026-12-17",
		before = { "Trueshot Aura|up" },
		single = { "Hunter's Mark|up", "Raptor Strike|queue", "Serpent Sting|out Strider Kick", "Mongoose Bite|ready", "Immolation Trap|ready",
			"Strider Kick|ready", "Summon Hawk|ready" },
		cooldown = { "Rapid Fire|ready|extras" },
		aoe = { "Hunter's Mark|main", "Multi-Shot|ready", "Explosive Trap|mana", "Volley|channel", "Raptor Strike|usual" } },
	{ class = "HUNTER", spec = "survival", build = "weaving", page = "hunter/survival", date = "2026-12-17",
		before = { "Trueshot Aura|up" },
		single = { "Hunter's Mark|up", "Raptor Strike|queue", "Mongoose Bite|melee", "Immolation Trap|melee", "Wing Clip|melee",
			"Serpent Sting|range|gone", "Arcane Shot|range", "Multi-Shot|range" },
		cooldown = { "Rapid Fire|ready|extras" } },
	{ class = "ROGUE", spec = "assassination", page = "rogue/assassination", date = "2026-12-27",
		before = { "Instant Poison|mainhand", "Deadly Poison|offhand" },
		opener = { "Mutilate", "Garrote|with Vanish", "Shank", "Slice and Dice", "Mutilate|upto 4", "Eviscerate|with Cold Blood" },
		single = { "Slice and Dice|up|cheap", "Shank|ready", "Eviscerate|points 3|proc Slice and Dice", "Mutilate|builds" },
		cooldown = { "Cold Blood|with Eviscerate|full" } },
	{ class = "ROGUE", spec = "combat", page = "rogue/combat", date = "2026-12-27",
		before = { "Instant Poison|mainhand", "Deadly Poison|offhand" },
		opener = { "Blade Flurry", "Sinister Strike|daggers Backstab", "Garrote|with Vanish", "Shank", "Slice and Dice", "Adrenaline Rush",
			"Eviscerate|with Cold Blood|full" },
		single = { "Slice and Dice|up|cheap", "Shank|ready", "Eviscerate|full|proc Slice and Dice", "Sinister Strike|builds|daggers Backstab" },
		cooldown = { "Blade Flurry|with Adrenaline Rush", "Adrenaline Rush|with Blade Flurry", "Cold Blood|with Eviscerate|full" },
		aoe = { "Blade Flurry|targets 2|usual" } },
	{ class = "ROGUE", spec = "subtlety", page = "rogue/subtlety", date = "2026-12-27",
		before = { "Instant Poison|mainhand", "Deadly Poison|offhand", "Premeditation" },
		opener = { "Garrote|with Ghostly Strike", "Death Mark", "Shank", "Hemorrhage", "Rupture" },
		single = { "Garrote|up|with Ghostly Strike", "Death Mark|ready|points 4", "Rupture|up|points 4", "Shank|ready", "Hemorrhage|builds" },
		cooldown = { "Premeditation|ready", "Vanish|renew Garrote", "Preparation|used Vanish" } },
	{ class = "ROGUE", spec = "subtlety", build = "hemo", page = "rogue/subtlety", date = "2026-12-27",
		before = { "Instant Poison|mainhand", "Deadly Poison|offhand", "Premeditation" },
		single = { "Garrote|up|with Ghostly Strike", "Slice and Dice|up|cheap", "Rupture|up", "Shank|ready", "Eviscerate|proc Slice and Dice", "Hemorrhage|builds" },
		cooldown = { "Cold Blood|with Eviscerate|full", "Vanish|renew Garrote" } },
	{ class = "PRIEST", spec = "shadow", page = "priest/shadow", date = "2026-12-07",
		before = { "Shadowform|up", "Mind Blast" },
		single = { "Shadow Word: Pain|up", "Devouring Plague|up", "Mind Blast|ready", "Shadow Word: Death|ready|hurts", "Vampiric Embrace|up",
			"Mind Flay|fill|channel" },
		aoe = { "Shadow Word: Pain|every", "Devouring Plague|main", "Mind Blast|ready", "Shadow Word: Death|ready|hurts", "Vampiric Embrace|up",
			"Mind Flay|fill|channel" } },
	{ class = "SHAMAN", spec = "elemental", page = "shaman/elemental", date = "2026-12-08",
		before = { "Strength of Earth Totem|group", "Windfury Totem|group" },
		single = { "Searing Totem|up", "Flame Shock|up", "Chain Lightning|mana|outside Lightning Mastery", "Lightning Bolt|fill" },
		cooldown = { "Lightning Mastery|ready|extras" },
		aoe = { "Magma Totem|up", "Fire Nova|targets 5", "Chain Lightning|ready", "Fire Nova|ready", "Flame Shock|count 3|mana", "Lightning Bolt|fill|mana" } },
	{ class = "SHAMAN", spec = "enhancement", page = "shaman/enhancement", date = "2026-12-06",
		before = { "Windfury Weapon", "Strength of Earth Totem|group", "Windfury Totem|group" },
		single = { "Magma Totem|up", "Flame Shock|up", "Stormstrike|ready", "Lightning Bolt|at 5 Maelstrom Weapon", "Earth Shock|ready", "Fire Nova|fill|mana" },
		cooldown = { "Rage of the Farseer|ready|extras" },
		aoe = { "Magma Totem|up", "Fire Nova|ready", "Flame Shock|every", "Stormstrike|ready", "Lightning Bolt|at 5 Maelstrom Weapon", "Earth Shock|ready" } },
	{ class = "MAGE", spec = "arcane", page = "mage/arcane", date = "2026-12-13",
		single = { "Pyroblast|at 3 Heating Up", "Fire Blast|ready", "Arcane Missiles|proc Missile Barrage", "Arcane Blast|stacks 4", "Arcane Wrath|ready",
			"Fireball|fill|rank 1" },
		cooldown = { "Arcane Power|after Arcane Blast|extras", "Presence of Mind|with Pyroblast", "Evocation|dry" },
		aoe = { "Flamestrike|incoming", "Arcane Explosion|again" } },
	{ class = "MAGE", spec = "fire", page = "mage/fire", date = "2026-12-13",
		before = { "Pyroblast" },
		single = { "Scorch|up|stacks 5", "Pyroblast|at 3 Heating Up", "Fire Blast|ready", "Arcane Missiles|proc Missile Barrage", "Fireball|fill" },
		cooldown = { "Combustion|at 5 Scorch|extras", "Evocation|dry" },
		aoe = { "Flamestrike|incoming", "Blast Wave|ready", "Arcane Explosion|again" } },
	{ class = "MAGE", spec = "fire", build = "frostfire", page = "mage/fire", date = "2026-12-13",
		before = { "Pyroblast" },
		single = { "Scorch|up|stacks 5", "Pyroblast|at 3 Heating Up", "Frostfire Bolt|proc Fingers of Frost", "Fire Blast|ready", "Frostfire Bolt|fill" },
		cooldown = { "Combustion|at 5 Scorch|extras", "Evocation|dry" } },
	{ class = "MAGE", spec = "frost", page = "mage/frost", date = "2026-11-02",
		before = { "Ice Barrier", "Frostbolt" },
		single = { "Cone of Cold|at 5 Winter's Chill", "Ice Lance|proc Fingers of Frost|behind Frostbolt", "Ice Barrier|up", "Frostbolt|fill" },
		cooldown = { "Cold Snap|reset Cone of Cold", "Evocation|dry" },
		aoe = { "Cone of Cold|proc Fingers of Frost", "Ice Lance|proc Fingers of Frost", "Ice Barrier|up", "Blizzard|fill|channel" } },
	{ class = "WARLOCK", spec = "affliction", page = "warlock/affliction", date = "2026-12-22",
		before = { "Demonic Sacrifice|imp", "Shadow Bolt" },
		single = { "Bane of Agony|up|with Amplify Curse", "Curse of the Elements|up|given", "Corruption|up", "Siphon Life|up",
			"Shadow Bolt|proc Shadow Trance", "Life Tap|manabelow 40", "Wrack|fill|stop" },
		cooldown = { "Amplify Curse|with Bane of Agony" },
		aoe = { "Corruption|second", "Bane of Agony|second", "Siphon Life|second", "Hellfire|targets 3|melee", "Rain of Fire|targets 3|afar" } },
	{ class = "WARLOCK", spec = "affliction", build = "ruin", page = "warlock/affliction", date = "2026-12-22",
		before = { "Shadow Bolt" },
		single = { "Bane of Doom|lasts 60", "Bane of Agony|ends 60|with Amplify Curse", "Curse of the Elements|up|given", "Corruption|up", "Siphon Life|up",
			"Immolate|up", "Life Tap|gap", "Shadow Bolt|fill" },
		cooldown = { "Amplify Curse|with Bane of Agony" } },
	{ class = "WARLOCK", spec = "demonology", page = "warlock/demonology", date = "2026-12-24",
		before = { "Demonic Sacrifice|succubus", "Soul Link|other", "Soul Fire" },
		single = { "Searing Pain|missing Demonic Brand", "Bane of Doom|lasts 60", "Bane of Agony|ends 60", "Curse of the Elements|up|given", "Immolate|up",
			"Soul Fire|proc Decimation", "Corruption|up", "Life Tap|gap", "Searing Pain|fill" },
		aoe = { "Corruption|second", "Immolate|second", "Bane of Agony|second", "Hellfire|targets 3|melee", "Rain of Fire|targets 3|afar" } },
	{ class = "WARLOCK", spec = "demonology", build = "shadowbolt", page = "warlock/demonology", date = "2026-12-24",
		before = { "Demonic Sacrifice|imp", "Soul Link|other", "Shadow Bolt" },
		single = { "Bane of Doom|lasts 60", "Bane of Agony|ends 60", "Curse of the Elements|up|given", "Searing Pain|missing Demonic Brand", "Corruption|up",
			"Life Tap|gap", "Shadow Bolt|fill" } },
	{ class = "WARLOCK", spec = "destruction", page = "warlock/destruction", date = "2026-12-23",
		before = { "Soul Fire" },
		single = { "Bane of Doom|lasts 60", "Bane of Agony|ends 60|with Amplify Curse", "Curse of the Elements|up|given", "Immolate|up", "Corruption|up",
			"Conflagrate|ready", "Shadowburn|ready", "Life Tap|gap", "Incinerate|fill" },
		cooldown = { "Amplify Curse|with Bane of Agony" },
		aoe = { "Bane of Havoc|second", "Corruption|second", "Immolate|second", "Hellfire|targets 3|melee", "Rain of Fire|targets 3|afar" } },
	{ class = "DRUID", spec = "balance", page = "druid/balance", date = "2026-11-28",
		before = { "Wrath" },
		single = { "Faerie Fire|up|alone", "Insect Swarm|up", "Moonfire|up", "Starfire|proc Eclipse", "Wrath|fill" },
		cooldown = { "Innervate|manabelow 10" },
		aoe = { "Hurricane|targets 5|channel", "Insect Swarm|every", "Moonfire|every", "Starfire|main|proc Eclipse", "Wrath|main|fill" } },
	{ class = "DRUID", spec = "feral", page = "druid/feral", date = "2026-12-02",
		single = { "Faerie Fire|up|alone", "Rake|up", "Rip|up|full", "Shred|proc Clearcasting|front Claw", "Ferocious Bite|dying|points 4",
			"Shifting Power|ready|nowaste", "Shred|fill|front Claw" },
		aoe = { "Shifting Power|energybelow 50", "Rip|main|full", "Rake|every", "Shred|fill|front Claw" } },
}

-- generated: tests/gen_data.py rotations (do not edit by hand)
-- 151 spells: each one's ids by rank, the likeliest of a rank first; t: a talent
RO.SPELLS = {
	["Adrenaline Rush"] = "13750 t",
	["Aimed Shot"] = "19434 20900 20901 20902 20903 20904",
	["Amplify Curse"] = "18288 t",
	["Arcane Blast"] = "400574 1239696 1239697 1239699 1239700 t",
	["Arcane Explosion"] = "1449 8437 8438 8439 10201 10202",
	["Arcane Missiles"] = "5143 5144 5145 8416 8417 10211 10212 25345",
	["Arcane Power"] = "12042 t",
	["Arcane Shot"] = "3044 14281 14282 14283 14284 14285 14286 14287",
	["Arcane Wrath"] = "1326079 1326080 1326081 1326082 t",
	["Backstab"] = "53 2589 2590 2591 8721 11279 11280 11281 25300",
	["Bane of Agony"] = "980 1014 6217 11711 11712 11713",
	["Bane of Doom"] = "603",
	["Bane of Havoc"] = "1225228 t",
	["Battle Shout"] = "6673 5242 6192 11549 11550 11551 25289",
	["Battle Stance"] = "2457",
	["Bestial Wrath"] = "19574 t",
	["Blade Flurry"] = "13877 t",
	["Blast Wave"] = "11113 13018 13019 13020 13021 t",
	["Blizzard"] = "10 6141 8427 10185 10186 10187",
	["Bloodthirst"] = "23881 23892 23893 23894 t",
	["Chain Lightning"] = "421 930 2860 10605",
	["Claw"] = "1082 3029 5201 9849 9850",
	["Clearcasting"] = "16870",
	["Cleave"] = "845 7369 11608 11609 20569",
	["Cold Blood"] = "14177 t",
	["Cold Snap"] = "12472 t",
	["Combustion"] = "11129 t",
	["Cone of Cold"] = "120 8492 10159 10160 10161",
	["Conflagrate"] = "1293817 1293818 17962 18930 18931 18932 t",
	["Consecration"] = "26573 20116 20922 20923 20924",
	["Corruption"] = "172 6222 6223 7648 11671 11672 25311",
	["Curse of the Elements"] = "440892 1311676 1311677 1311680",
	["Deadly Poison"] = "2835",
	["Death Mark"] = "1316709 1325756 1325757 1325758 t",
	["Death Wish"] = "12328 t",
	["Decimation"] = "440870 t",
	["Demonic Brand"] = "1293695 t",
	["Demonic Sacrifice"] = "18788 t",
	["Demoralizing Shout"] = "1160 6190 11554 11555 11556",
	["Devouring Plague"] = "2944 19276 19277 19278 19279 19280",
	["Divine Favor"] = "20216 t",
	["Earth Shock"] = "8042 8044 8045 8046 10412 10413 10414",
	["Eclipse"] = "408248 t",
	["Eviscerate"] = "2098 6760 6761 6762 8623 8624 11299 11300 31016",
	["Evocation"] = "12051",
	["Execute"] = "5308 20658 20660 20661 20662",
	["Exorcism"] = "879 415068 5614 415069 5615 415070 10312 415071 10313 415072 10314 415073",
	["Explosive Trap"] = "13813 14316 14317",
	["Faerie Fire"] = "770 778 9749 9907",
	["Ferocious Bite"] = "1328618 22568 22827 22828 22829 31018",
	["Fingers of Frost"] = "400647 t",
	["Fire Blast"] = "2136 400618 2137 400619 2138 400616 8412 400620 8413 400621 10197 400622 10199 400623",
	["Fire Nova"] = "408341 408342 408343 408344 408345",
	["Fireball"] = "133 143 145 3140 8400 8401 8402 10148 10149 10150 10151 25306",
	["Flame Shock"] = "8050 8052 8053 10447 10448 29228",
	["Flamestrike"] = "2120 2121 8422 8423 10215 10216",
	["Frostbolt"] = "116 205 837 7322 8406 8407 8408 10179 10180 10181 25304",
	["Frostfire Bolt"] = "401502 1237312 1237313",
	["Garrote"] = "703 8631 8632 8633 11289 11290",
	["Ghostly Strike"] = "14278 t",
	["Hammer of Wrath"] = "24275 24274 24239",
	["Hamstring"] = "1715 7372 7373",
	["Heating Up"] = "400624 t",
	["Hellfire"] = "1949 11683 11684",
	["Hemorrhage"] = "16511 t",
	["Heroic Strike"] = "78 284 285 1608 11564 11565 11566 11567 25286",
	["Holy Shock"] = "1311606 20473 20929 20930 t",
	["Holy Strike"] = "679 678 1866 680 2495 5569 10332 10333",
	["Hunter's Mark"] = "1130 14323 14324 14325",
	["Hurricane"] = "16914 17401 17402",
	["Ice Barrier"] = "11426 13031 13032 13033 t",
	["Ice Lance"] = "1312002 400640 1240044 1240045 1240046 1240047 t",
	["Immolate"] = "348 707 1094 2941 11665 11667 11668 25309",
	["Immolation Trap"] = "13795 14302 14303 14304 14305",
	["Incinerate"] = "412758 1293812 1293813 t",
	["Innervate"] = "29166",
	["Insect Swarm"] = "5570 24974 24975 24976 24977 t",
	["Instant Poison"] = "8681",
	["Judgement"] = "20271",
	["Life Tap"] = "1454 1455 1456 11687 11688 11689",
	["Lightning Bolt"] = "403 408439 529 408440 548 408441 915 408442 943 408443 6041 408472 10391 408473 10392 408474 15207 408475 15208 408477",
	["Lightning Mastery"] = "16166 t",
	["Maelstrom Weapon"] = "408498 t",
	["Magma Totem"] = "8190 10585 10586 10587",
	["Mind Blast"] = "8092 8102 8103 8104 8105 8106 10945 10946 10947",
	["Mind Flay"] = "15407 17311 17312 17313 17314 18807 t",
	["Missile Barrage"] = "400588 t",
	["Mongoose Bite"] = "1495 14269 14270 14271",
	["Moonfire"] = "8921 8924 8925 8926 8927 8928 8929 9833 9834 9835",
	["Mortal Strike"] = "12294 21551 21552 21553 t",
	["Multi-Shot"] = "2643",
	["Mutilate"] = "399956 399960 399961 1241582 1241585 1241588 1241584 1241586 1241590 t",
	["Overpower"] = "7384 7887 11584 11585",
	["Premeditation"] = "14183 t",
	["Preparation"] = "14185 t",
	["Presence of Mind"] = "12043 t",
	["Pyroblast"] = "11366 12505 12522 12523 12524 12525 12526 18809 t",
	["Rage of the Farseer"] = "425336 t",
	["Rain of Fire"] = "5740 6219 11677 11678",
	["Rake"] = "1822 1823 1824 9904",
	["Rapid Fire"] = "3045",
	["Raptor Strike"] = "2973 415335 14260 415336 14261 415337 14262 415338 14263 415340 14264 415341 14265 415342 14266 415343",
	["Reckless Swings"] = "1329555 t",
	["Recklessness"] = "1719",
	["Rend"] = "772 6546 6547 6548 11572 11573 11574",
	["Rip"] = "1079 9492 9493 9752 9894 9896",
	["Rupture"] = "1943 8639 8640 11273 11274 11275",
	["Scorch"] = "2948 8444 8445 8446 10205 10206 10207",
	["Seal of Command"] = "20375 20915 20918 20919 20920 t",
	["Seal of Righteousness"] = "20154 21084 20287 20288 20289 20290 20291 20292 20293",
	["Seal of the Crusader"] = "21082 20162 20305 20306 20307 20308",
	["Searing Pain"] = "5676 17919 17920 17921 17922 17923",
	["Searing Totem"] = "3599 6363 6364 6365 10437 10438",
	["Serpent Sting"] = "1978 425728 13549 425729 13550 425730 13551 425732 13552 425733 13553 425734 13554 425735 13555 425736 25295 425737",
	["Shadow Bolt"] = "686 695 705 1088 1106 7641 11659 11660 11661 25307",
	["Shadow Trance"] = "17941",
	["Shadow Word: Death"] = "1309595 1309633 1309635 1309636",
	["Shadow Word: Pain"] = "589 594 970 992 2767 10892 10893 10894",
	["Shadowburn"] = "17877 18867 18868 18869 18870 18871 t",
	["Shadowform"] = "15473 t",
	["Shank"] = "1329283 1329549",
	["Shifting Power"] = "1322605 t",
	["Shred"] = "5221 6800 8992 9829 9830",
	["Sinister Strike"] = "1752 1757 1758 1759 1760 8621 11293 11294",
	["Siphon Life"] = "18265 18879 18880 18881 t",
	["Slam"] = "1240193 1464 8820 11604 11605",
	["Slice and Dice"] = "5171 6774",
	["Sniper Shot"] = "1310687 1310785 1310786 t",
	["Soul Fire"] = "6353 17924",
	["Soul Link"] = "19028 t",
	["Spearing Strike"] = "1310222 t",
	["Starfire"] = "2912 8949 8950 8951 9875 9876 25298",
	["Stormstrike"] = "17364 t",
	["Strength of Earth Totem"] = "8075 8160 8161 10442 25361",
	["Strider Kick"] = "1317257 t",
	["Summon Hawk"] = "1293241 1293525 1293526 1293527 t",
	["Sunder Armor"] = "7386 7405 8380 11596 11597",
	["Sweeping Strikes"] = "12292 t",
	["Thunder Clap"] = "6343 8198 8204 8205 11580 11581",
	["Trueshot Aura"] = "1299346 1299348 19506 20905 20906 t",
	["Unsealed Wrath"] = "1310735 t",
	["Vampiric Embrace"] = "15286 t",
	["Vanish"] = "1856 1857",
	["Volley"] = "1510 14294 14295",
	["Whirlwind"] = "1680",
	["Windfury Totem"] = "8512 10613 10614",
	["Windfury Weapon"] = "8232 8235 10486 16362",
	["Wing Clip"] = "2974 14267 14268",
	["Winter's Chill"] = "11180 t",
	["Wrack"] = "1316697 t",
	["Wrath"] = "5176 5177 5178 5179 5180 6780 8905 9912",
}
-- end of generated: rotations

-- when a step is cast. Each takes what's after its key: a number, a spell's name, or both
RO.WHEN = {
	up = L["keep it up"], ready = L["every time it's ready"], fill = L["when nothing above is ready"], health = L["target under %d%% health"],
	rage = L["above %d rage"], ragebelow = L["below %d rage"], energybelow = L["below %d energy"], manabelow = L["below %d%% mana"],
	stacks = L["%d stacks"], at = L["at %d stacks of %s"], proc = L["when %s is up"], missing = L["when %s is missing"], gone = L["when it's missing"],
	with = L["together with %s"], after = L["after a few casts of %s"], behind = L["right after %s"], outside = L["not during %s"],
	points = L["%d+ combo points"], full = L["at 5 combo points"], upto = L["up to %d combo points"], cheap = L["with few combo points"],
	builds = L["for combo points"], daggers = L["%s with daggers"], front = L["%s from the front"],
	party = L["if your group uses it"], group = L["for your group"], alone = L["if nobody else does"], given = L["or the curse you were given"],
	undead = L["undead and demons only"], mana = L["if you have the mana"], dry = L["when almost out of mana"], nowaste = L["when no energy is lost"],
	main = L["on the main target"], every = L["on every target"], second = L["on a second target"], count = L["on up to %d targets"],
	targets = L["%d+ targets"], few = L["up to %d targets"], lasts = L["%d+ seconds of the fight left"], ends = L["under %d seconds left"],
	stance = L["only when in %s already"], ending = L["first when about to run out"], extras = L["with trinkets, potions and racials"],
	judge = L["judge it, then %s"], swing = L["one swing, then %s"], third = L["every third time instead of %s"], queue = L["always queued"],
	out = L["step out for it after %s"], melee = L["in melee"], range = L["at range"], afar = L["if you can't stand among them"],
	mainhand = L["on your main hand"], offhand = L["on your off hand"], renew = L["to renew %s"], used = L["once %s is used"],
	reset = L["to cast %s again"], usual = L["then as on one target"], channel = L["the whole channel"], stop = L["stop when something above is due"],
	again = L["again and again"], incoming = L["as they come in"], hurts = L["it hurts you if the target lives"], rank = L["Rank %d"], gap = L["in a gap or on the move"],
	other = L["with your other demon out"], imp = L["your Imp"], succubus = L["your Succubus or Incubus"], dying = L["when the target is about to die"],
}
RO.PARTS = { "before", "opener", "single", "cooldown", "aoe" }
RO.PART_SAY = { before = L["before the pull"], opener = L["opener"], single = L["one target"], cooldown = L["cooldown"], aoe = L["several targets"] }
-- (a part's heading, and how its rows are read)
RO.PART_HEAD = { before = L["Before the pull"], opener = L["Opener"], single = L["One target"], cooldown = L["Cooldowns"], aoe = L["Several targets"] }
local IN_TURN = L["cast the first one that's due, from the top"]
RO.PART_HOW = { before = L["once, before you start"], opener = L["in this order"], single = IN_TURN, cooldown = L["along with the rest"], aoe = IN_TURN }
-- (a spec's other way to play: by the spell that makes it one, in the game's words)
RO.BUILDS = { holyshock = "Holy Shock", weaving = "Arcane Shot", hemo = "Slice and Dice", frostfire = "Frostfire Bolt", ruin = "Shadow Bolt", shadowbolt = "Shadow Bolt" }
-- (what to type for a spec's other way; its usual one: "fire mage rotation")
RO.BUILD_ASK = { holyshock = "holy shock paladin rotation", weaving = "weaving hunter rotation", hemo = "hemo rogue rotation",
	frostfire = "frostfire mage rotation", ruin = "ruin warlock rotation", shadowbolt = "shadow demonology rotation" }

----------------------------------------------------------------------
-- The spells
----------------------------------------------------------------------

local spells -- name -> { ids (by level), talent }
--- A spell of the lists by its English name: { ids = { its ranks, by level }, talent = is it a talent }, or nil.
function RO.Spell(name)
	if not spells then
		spells = {}
		for n, s in pairs(RO.SPELLS) do
			local ids = {}
			for id in s:gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
			spells[n] = { ids = ids, talent = s:find("t", 1, true) ~= nil }
		end
	end
	return spells[name]
end
--- Its name in the client's language, else in English.
local function Say(name)
	local s = RO.Spell(name)
	return s and ns.SpellName(s.ids[1]) or name
end

--- "at 3 Heating Up" -> "at 3 stacks of Heating Up"; nil for a key that isn't one of RO.WHEN's.
function RO.When(cond)
	local key, rest = cond:match("^(%a+)%s*(.*)$")
	local text = key and RO.WHEN[key]
	if not text then return nil end
	local n, name = rest:match("^(%d*)%s*(.*)$")
	if n ~= "" and name ~= "" then return text:format(tonumber(n), Say(name)) end
	if n ~= "" then return text:format(tonumber(n)) end
	return name ~= "" and text:format(Say(name)) or text
end

----------------------------------------------------------------------
-- The rows
----------------------------------------------------------------------

local function SpecSay(l) return F.ROLE_SAY[l.spec] .. (l.build and " (" .. Say(RO.BUILDS[l.build]) .. ")" or "") end
local function Link(e) return Safe(C_Spell and C_Spell.GetSpellLink, e.spellID) or e.name end
local CHATBOX, LinkIt = ns.ChatBoxPair(Link)
local function Title(l) return SpecSay(l) .. " " .. ns.ClassSpells.ClassName(l.class) end
local function ShowGuide(e)
	local l = rawget(e, "_list")
	ns:ShowText(L["Wowhead: %s"]:format(Title(l)), RO.GUIDE:format(l.page), { compact = true })
end
local function Tooltip(e, t)
	if not pcall(t.SetHyperlink, t, "spell:" .. e.spellID) then t:SetText(e.name, 1, 0.82, 0) end
	local l = rawget(e, "_list")
	t:AddLine(" ")
	t:AddLine(Title(l) .. SEP .. RO.PART_SAY[e.part], 1, 0.82, 0)
	if e.when ~= "" then t:AddLine(e.when, 1, 1, 1, true) end
	if e.lacks then t:AddLine(e.lacks, 1, 0.3, 0.3) end
	t:AddLine(L["after Wowhead's guide of %s"]:format(l.date), 0.5, 0.5, 0.5, true)
	ns.KeyHints(t, L["Enter: the guide's Wowhead link    Shift+Enter: link the spell in chat"], 0.6, 0.6, 0.6, true)
end

local GREY = "|cff909090"
-- (numbered where the order counts)
local NUMBERED = { opener = true, single = true, aoe = true }
-- (under its part's heading a row needn't say the part or the spec again)
local function Short(e)
	local top = ns.UI and ns.UI.results and ns.UI.results[1]
	return top and top.kind == "rotation" and top.heading and rawget(e, "short") or nil
end

function RO.Rows()
	local CS = ns.ClassSpells
	local mine = ns.ClassToken()
	local out, known = {}, {} -- (known: spell -> the highest rank of it you have, false: none; asked once a build)
	local function Mine(name, s)
		if known[name] == nil then
			known[name] = false
			for i = #s.ids, 1, -1 do
				if CS.Known(s.ids[i]) then known[name] = s.ids[i] break end
			end
		end
		return known[name]
	end
	for pass = 1, 2 do -- (your class's first)
		for _, l in ipairs(RO.LISTS) do
			if (l.class == mine) == (pass == 1) then
				local className = CS.ClassName(l.class)
				local spec, who = SpecSay(l), Lower(l.class .. " " .. className .. " " .. l.spec .. " " .. F.ROLE_SAY[l.spec])
				for _, part in ipairs(RO.PARTS) do
					for i, step in ipairs(l[part] or {}) do
						local name, conds = step:match("^([^|]+)|?(.*)$")
						local s = RO.Spell(name)
						local whens = {}
						for c in conds:gmatch("[^|]+") do whens[#whens + 1] = RO.When(c) end
						local when = table.concat(whens, ", ")
						local have = l.class == mine and s and Mine(name, s)
						local lacks = l.class == mine and not have and (s and s.talent and L["needs a talent"] or L["not learned"]) or nil
						local said = Say(name)
						local rank = tonumber(conds:match("rank (%d+)")) -- (Fireball Rank 1: that rank's, not your highest)
						local id = s and (rank and s.ids[rank] or have or s.ids[1])
						if id then
							out[#out + 1] = {
								_at = #out + 1, key = l.class .. ":" .. l.spec .. ":" .. (l.build or "main") .. ":" .. part .. ":" .. i, kind = "rotation",
								name = said, _lname = Lower(said), shownName = NUMBERED[part] and ("%d. %s"):format(i, said) or nil,
								color = lacks and GREY or nil, spellID = id, icon = Safe(C_Spell and C_Spell.GetSpellTexture, id),
								classFile = l.class, className = className, specName = l.spec, build = l.build or "main", part = part, step = i,
								when = when, lacks = lacks, known = have and true or nil, _list = l,
								detail = ns.Join(SEP, RO.PART_SAY[part], when ~= "" and when or nil, lacks, spec),
								short = ns.Join(SEP, when ~= "" and when or nil, lacks) or "", shownDetail = Short,
								text = who .. " " .. Lower(name .. " " .. RO.PART_SAY[part]),
								activate = ShowGuide, tooltip = Tooltip, getLink = Link,
								secondary = LinkIt, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
							}
						end
					end
				end
			end
		end
	end
	return ns.RankInOrder(out)
end

local function HeadTooltip(e, t)
	local l = rawget(e, "_list")
	t:SetText(Title(l), 1, 0.82, 0)
	t:AddLine(RO.PART_HEAD[e.part] .. SEP .. RO.PART_HOW[e.part], 1, 1, 1, true)
	t:AddLine(L["after Wowhead's guide of %s"]:format(l.date), 0.5, 0.5, 0.5, true)
	ns.KeyHints(t, L["Enter: the guide's Wowhead link"], 0.6, 0.6, 0.6, true)
end

--- The rows a search ends with: a heading over each part ("One target", with whose it is when several specs are listed),
--- while they're in the lists' own order; sorted otherwise, or among other lists' rows, as they are.
function RO.Arrange(rows)
	local last, first, many = 0, nil, false
	for _, e in ipairs(rows) do
		local at = e.kind == "rotation" and rawget(e, "_at")
		if not at or at <= last then return rows end
		last, first = at, first or rawget(e, "_list")
		if rawget(e, "_list") ~= first then many = true end
	end
	local out, list, part = {}, nil, nil
	for _, e in ipairs(rows) do
		if rawget(e, "_list") ~= list or e.part ~= part then
			list, part = rawget(e, "_list"), e.part
			local head = RO.PART_HEAD[part]
			out[#out + 1] = {
				key = "head:" .. list.class .. ":" .. list.spec .. ":" .. (list.build or "main") .. ":" .. part, kind = "rotation", kindLabel = "",
				name = many and Title(list) .. SEP .. head or head, detail = RO.PART_HOW[part], color = "|cffffd200", icon = false,
				_pos = ns.UI and ns.UI.NO_POS or nil, lead = true, heading = true, part = part, _list = list,
				activate = ShowGuide, tooltip = HeadTooltip,
			}
		end
		out[#out + 1] = e
	end
	return out
end

ns:RegisterProvider("rotation", {
	label = L["Rotation"], color = "fff0a050",
	aliases = { "rotation", "rotations" },
	explicit = true, lazy = true, idleDrop = 600,
	events = { "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_TALENT_UPDATE", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" }, guard = 2,
	collect = RO.Rows, arrange = RO.Arrange,
})

-- part:aoe, build:frostfire (spec: and class: are the other lists' too: Others.lua)
F._.KEYS.part = function(v)
	if not RO.PART_SAY[v] then return nil end
	return function(e) return e.kind == "rotation" and rawget(e, "part") == v end
end
F._.KEYS.build = function(v)
	if v ~= "main" and not RO.BUILDS[v] then return nil end
	return function(e) return e.kind == "rotation" and rawget(e, "build") == v end
end
--- spec:fury, spec:bm, spec:beast_mastery on these rows, its start will do (Others.lua's spec:, as @bis's).
function RO.SpecFilter(v)
	local want = Lower(v or ""):gsub("[%s_]", "")
	if want == "" then return nil end
	local id = F.ROLE_WORDS[want]
	return function(e)
		local s = rawget(e, "specName")
		return s ~= nil and (s == id or s:sub(1, #want) == want or Lower(F.ROLE_SAY[s]):gsub("%s", ""):sub(1, #want) == want)
	end
end
F.VALUES.spec = {}
for id in pairs(F.ROLE_SAY) do if id ~= "custom" and id ~= "bear" then F.VALUES.spec[#F.VALUES.spec + 1] = id end end
table.sort(F.VALUES.spec)
F.VALUES.part, F.APPLIES.part = RO.PARTS, { ["*"] = { "rotation" } }
F.VALUES.build, F.APPLIES.build = { "main", "holyshock", "weaving", "hemo", "frostfire", "ruin", "shadowbolt" }, { ["*"] = { "rotation" } }
F.HELP[#F.HELP + 1] = { "part:aoe", L["@rotation: before, opener, single (one target), cooldown or aoe; with class:, spec: and build: (main, frostfire, weaving...)"] }

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

local function Words(s) local t = {} for w in s:gmatch("%S+") do t[w] = true end return t end
local CUE = Words("rotation rotations rota")
local PART = { aoe = "aoe", cleave = "aoe", multitarget = "aoe", multidot = "aoe", trash = "aoe", opener = "opener", openers = "opener", opening = "opener",
	cooldown = "cooldown", cooldowns = "cooldown", cds = "cooldown", burst = "cooldown", single = "single", st = "single", boss = "single", prepull = "before" }
-- (parts that ask it with a class or spec, no "rotation" said: "mage aoe", "fury cooldowns"; "boss" and "trash" don't)
local ASKS = Words("aoe cleave opener openers cooldowns cds burst singletarget")
-- (a build by its words: said with the spec or its class; "frostfire" is only a mage's)
local BUILD = { frostfire = { "frostfire", "MAGE", "fire" }, ffb = { "frostfire", "MAGE", "fire" }, shockadin = { "holyshock", "PALADIN", "retribution" },
	weaving = { "weaving", "HUNTER", "survival" }, weave = { "weaving", "HUNTER", "survival" }, hemo = { "hemo", "ROGUE", "subtlety" },
	ruin = { "ruin", "WARLOCK", "affliction" }, shadowbolt = { "ruin", "WARLOCK", "affliction" } }
local PAIRS = { -- (two words read as one)
	["beast mastery"] = "beastmastery", ["holy shock"] = "shockadin", ["multi target"] = "aoe", ["multiple targets"] = "aoe", ["several targets"] = "aoe",
	["single target"] = "singletarget", ["one target"] = "singletarget", ["1 target"] = "singletarget", ["before pull"] = "prepull", ["pre pull"] = "prepull",
	["sm ruin"] = "ruin", ["seal fate"] = "hemo", ["frostfire bolt"] = "frostfire", ["shadow bolt"] = "shadowbolt", ["melee weaving"] = "weaving",
	["melee hunter"] = "survival hunter" }
PART.singletarget = "single"
local FILL = Words([[what whats which is are the a an my me i do does did for of in on as at with to how should use show list best good damage pve raid raids raiding dungeon dungeons
	spec specs class classes spell spells ability abilities order priority prio and you your optimal proper correct basic when current level leveling levelling target targets
	shot shots forever wow work]])
local HOW = Words("dps guide play press") -- (these too with a class: "how do i dps as a rogue", "affliction warlock dps", "how to play fury")
local CAST = Words("cast casting") -- ("what should i cast as a frost mage")
local EVERY = Words("all every each everyone everything")
local SHORT = { lock = "WARLOCK", locks = "WARLOCK", pally = "PALADIN", pala = "PALADIN", sham = "SHAMAN", shammy = "SHAMAN", warr = "WARRIOR", hunt = "HUNTER" }
local ROLE = { tank = "protection", tanking = "protection", healer = "holy", healing = "holy", heal = "holy" }
-- (trees that are words of their own: alone they don't ask it, "fire aoe")
local PLAIN = Words("fire frost shadow holy arcane balance combat beast survival cat bear sub mark marks")
-- (a tree the class doesn't have, said of it all the same)
local SCHOOL = { WARLOCK = { fire = "destruction", shadow = "affliction" } }

local function ListOf(class, spec, build)
	for _, l in ipairs(RO.LISTS) do if l.class == class and l.spec == spec and l.build == build then return l end end
end
local function HasTree(class, id)
	for _, r in ipairs(F.ROLES[class] or {}) do if r[1] == id then return true end end
	return false
end

--- The question: { class, spec, build, part, every, none }, or nil. The class and spec unsaid: yours.
function RO.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	t = " " .. ns.Squeeze(t) .. " "
	for from, to in pairs(PAIRS) do t = t:gsub(" " .. from .. " ", " " .. to .. " ") end
	t = t:gsub(" (%d+) targets ", " aoe ")
	local ClassOf = ns.ClassSpells.Q.ClassOf
	local q, cue, prio, casts, how, asks, plain, roles, build, role = {}, false, false, false, 0, false, false, {}, nil, nil
	for w in t:gmatch("%S+") do
		if w == "priority" or w == "prio" or w == "order" then prio = true end
		if w == "spell" or w == "spells" then plain = true end
		if ASKS[w] then asks = true end
		if CUE[w] then cue = true
		elseif PART[w] then
			if q.part and q.part ~= PART[w] then return nil end
			q.part = PART[w]
		elseif BUILD[w] then build = BUILD[w]
		elseif EVERY[w] then q.every = true
		elseif HOW[w] then how = how + 1
		elseif CAST[w] then casts = true
		elseif ROLE[w] then role = ROLE[w]
		elseif SHORT[w] or ClassOf(w) then
			if q.class then return nil end
			q.class = SHORT[w] or ClassOf(w)
		elseif F.ROLE_WORDS[w] and F.ROLE_WORDS[w] ~= "custom" then roles[#roles + 1] = w
		elseif not (FILL[w] or w:find("^%d+$")) then return nil end
	end
	if #roles > 2 then return nil end
	local tree = roles[1]
	local lead = t:find("^ how ") or t:find("^ what ")
	-- ("shadow priest priority", "spell priority", "mage aoe", "fury cooldowns", "how do i dps as a rogue", "warrior dps guide")
	if not (cue or (prio and (q.class or tree or build or plain or casts)) or (asks and (q.class or build or (tree and not PLAIN[tree])))
		or (how > 0 and (q.class or (tree and not PLAIN[tree] and lead)) and (tree or lead or how > 1)) or (casts and lead and q.class and t:find(" as "))) then return nil end
	local me = ns.ClassToken()
	-- ("shadow demonology": the demonology list that casts Shadow Bolt; "fire demonology" its usual one)
	if tree and (roles[2] or build and build[1] == "ruin") then
		local other = F.ROLE_WORDS[tree] == "demonology" and (roles[2] or "") or F.ROLE_WORDS[roles[2] or ""] == "demonology" and tree
		if other then
			local id = F.ROLE_WORDS[other]
			if roles[2] and id ~= "shadow" and id ~= "fire" then return nil end
			q.build = (id == "shadow" or t:find(" shadowbolt ")) and "shadowbolt" or nil
			tree, roles, build = "demonology", { "demonology" }, nil
		end
	end
	if roles[2] then return nil end
	if build and (q.class and q.class ~= build[2] or tree and F.ROLE_WORDS[tree] ~= build[3]) then
		-- (a build of another spec than the one said: "destro ruin warlock" is Destruction; of another class: not a question)
		if q.class and q.class ~= build[2] or not HasTree(build[2], F.ROLE_WORDS[tree]) then return nil end
		q.class, build = build[2], nil
	end
	if build then
		q.build, q.class, q.spec = build[1], build[2], build[3]
	elseif tree then
		-- (yours before another class's: "holy", "frost"; else the class that has a list for it)
		local id = F.ROLE_WORDS[tree]
		local class = q.class
		if not class then
			for _, l in ipairs(RO.LISTS) do if l.spec == id and (not class or l.class == me) then class = l.class end end
			for c, list in pairs(class and {} or F.ROLES) do
				for _, r in ipairs(list) do if r[1] == id and (not class or c == me) then class = c end end
			end
		end
		local spec = F.TreeOf(tree, class)
		if not HasTree(class, spec) then spec = SCHOOL[class] and SCHOOL[class][id] end
		if not spec then return nil end
		q.class, q.spec = class, spec
	end
	if role and not q.spec then q.spec = role end -- ("tank rotation": none here, said)
	if q.every then return q end
	if not q.class then
		if not me then return nil end
		q.class = me
	end
	if not q.spec then
		-- (yours: the tree .weights says, else your talents', when it deals damage; else the class's usual one)
		local picked = q.class == me and F.MyRoles()
		local talents = q.class == me and F.TalentTree(me)
		q.spec = picked and ListOf(me, picked[1]) and picked[1] or talents and ListOf(me, talents) and talents or F.DEFAULT_TREE[q.class]
	end
	-- (another build's list has no part for several targets: the spec's own holds)
	local l = ListOf(q.class, q.spec, q.build)
	if q.build and q.part and l and not l[q.part] then q.build, l = nil, ListOf(q.class, q.spec) end
	-- (no opener of its own: what is cast before the pull)
	if q.part == "opener" and l and not l.opener and l.before then q.part = "before" end
	q.none = not l and "spec" or q.part and not l[q.part] and "part" or nil
	return q
end

function RO.Line(q)
	local parts = { "@rotation" }
	if q.class then parts[#parts + 1] = "class:" .. Lower(q.class) end
	if q.spec then parts[#parts + 1] = "spec:" .. q.spec end
	if q.spec or q.every then parts[#parts + 1] = "build:" .. (q.build or "main") end
	if q.part then parts[#parts + 1] = "part:" .. q.part end
	parts[#parts + 1] = "sort:list"
	return table.concat(parts, " ") .. " "
end

--- The footer: whose rotation, how old the guide is, and what to type for the spec's other ways to play.
function RO.Footer(q)
	if q.every or q.none then return nil end
	local l = ListOf(q.class, q.spec, q.build)
	local others = {}
	for _, o in ipairs(RO.LISTS) do
		if o.class == q.class and o.spec == q.spec and o.build ~= q.build then others[#others + 1] = '"' .. (o.build and RO.BUILD_ASK[o.build] or (o.spec .. " " .. Lower(o.class) .. " rotation")) .. '"' end
	end
	local level = ns.Num(Safe(rawget(_G, "UnitLevel"), "player"))
	return ns.Join(SEP, Title(l), level and level > 0 and level < 60 and L["for level 60"] or nil, L["after Wowhead's guide of %s"]:format(l.date),
		#others > 0 and not q.part and L["another way: %s"]:format(table.concat(others, ", ")) or nil)
end
function RO.None(q)
	if q and q.none == "part" then
		return { ns.NoteRow(q.part == "aoe" and L["Nothing of its own for several targets: as on one target"] or L["The guide has nothing on that for this spec"]) }
	end
	return q and q.none == "spec" and { ns.NoteRow(L["Only the damage specs have a rotation here"]) } or nil -- (a filter left nothing: said as any search's)
end
