"""Terminal's game data, made again from its sources: python tests/gen_data.py [flights|instances|fishing|cookingfires|music|cvars|legacy|biomes|locks|vendormats|consumables|writs|camps|uses|rotations|all] [--check]

Each table the addon carries about the world is written here from where it comes from (docs/DATA_SOURCES.md says which
and why), never typed in by hand:

  flights    Providers/Integrations/Flights.lua  FL.POINTS        Blizzard's TaxiNodes, UiMapAssignment, UiMap (DB2)
  instances  Providers/Integrations/Entrances.lua I.ACTIVITY_LEVELS, I.RUNBACK
                                                                   Blizzard's GroupFinderActivity, Map (DB2)
  fishing    Providers/Zones.lua                 Z.FISHING        Mangos Zero's skill_fishing_base_level, named through
                                                                   Blizzard's classic AreaTable (DB2)
  cookingfires Providers/Integrations/Objects.lua I.COOKING_FIRE_IDS
                                                                   Mangos Zero's gameobject_template: the objects you cook at
  music      Terminal_Extras/WowampStations.lua  the tracks       Blizzard's SoundKitEntry (DB2), the files' own lengths,
                                                                   their names from the wowdev community listfile
  cvars      Providers/CVarList.lua              ns.CVAR_LIST     Blizzard's interface code for the build (wow-ui-source,
                                                                   branch forever): the settings it names
  legacy     Providers/Legacy.lua                LG.CHALLENGES, LG.REWARDS and the Legacy / PvP rank ids
                                                                   Blizzard's TraitCurrencySource, Achievement, TraitTree,
                                                                   RenownRewards, CurrencyTypes (DB2) and its interface code
  biomes     Search/Questions/Biome.lua          BI.GROUPS, BI.PARENTS
                                                                   Blizzard's SpellCastingRequirements, Spell, SpellName,
                                                                   AreaGroupMember, AreaTable (DB2): the areas each area
                                                                   type's bonuses work in
  locks      Providers/Lockboxes.lua             LB.BOXES, LB.SKILL_LINE, LB.PICK_LOCK
                                                                   Blizzard's ItemSparse, Lock, LockType, SpellEffect,
                                                                   SkillLineAbility, SkillLine (DB2): the items Pick Lock
                                                                   opens and the Lockpicking each needs
  vendormats Search/Questions/AuctionValues.lua  AN.VENDOR         Mangos Zero (npc_vendor: what vendors sell endlessly) and
                                                                   Blizzard's ItemSparse, SpellReagents,
                                                                   SkillLineAbility (DB2): what a craft's mat costs there
  consumables Providers/Consumables.lua          CN.DATA          Blizzard's Item, ItemSparse, ItemEffect, SpellEffect,
                                                                   SpellItemEnchantment and others (DB2): what each
                                                                   potion, food, elixir... does, and what it needs
  writs      Providers/Writs.lua                WR.DATA          Blizzard's ItemSparse, SpellEffect, SkillLineAbility
                                                                   (DB2): each Craftsman's Writ, what it asks for
  rotations  Providers/Rotations.lua             RO.SPELLS        Blizzard's SpellName, Spell, SkillLineAbility,
                                                                   SpellCooldowns, TraitDefinition (DB2):
                                                                   the ids of the spells the rotations there name

Blizzard's tables come from wago.tools' DB2 exports of the client build below (WoW Forever: product "wowf"). What the
addon decides itself stays in the Lua files and is read from there: which instances WoW Forever has (I.INSTANCES), the
zones' level ranges (Z.LEVELS, cited in DATA_SOURCES.md), which tracks each .wowamp station plays.

Downloads are kept in a cache (TERMINAL_GAMEDATA, default ~/.cache/terminal-gamedata), so a second run is offline.
--check writes nothing: it says FAIL for a table that differs from what its sources make (and exits 1).
Needs: Python 3; for music, ffprobe on the PATH or `pip install mutagen`.
"""
import csv, io, json, os, re, subprocess, sys, textwrap, urllib.request

BUILD = "1.60.1.71619"     # WoW Forever, the client the addon is for
ERA_BUILD = "1.15.8.66129" # WoW Classic Era: the classic area ids Mangos Zero's table is keyed by
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.environ.get("TERMINAL_GAMEDATA") or os.path.join(os.path.expanduser("~"), ".cache", "terminal-gamedata")
UA = {"User-Agent": "TerminalAddonDataGen/1.0 (github.com/pjeli/Terminal)"}
FISHING_SQL = "https://raw.githubusercontent.com/mangosArchives/Mangos-Zero-database-old/develop/zp_world/skill_fishing_base_level.sql"
VENDOR_SQL = "https://raw.githubusercontent.com/mangosArchives/Mangos-Zero-database-old/develop/zp_world/npc_vendor.sql"
OBJECTS_SQL = "https://raw.githubusercontent.com/mangosArchives/Mangos-Zero-database-old/develop/zp_world/gameobject_template.sql"
LISTFILE = "https://github.com/wowdev/wow-listfile/releases/latest/download/verified-listfile-withcapitals.csv"

# ----------------------------------------------------------------------------------------------------------------------
# Fetching and the cache
# ----------------------------------------------------------------------------------------------------------------------

def cached(name, url):
    path = os.path.join(CACHE, name)
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        print("  fetching", url)
        with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=300) as r:
            data = r.read()
        with open(path + ".part", "wb") as f:
            f.write(data)
        os.replace(path + ".part", path)
    return path

def db2(table, build=BUILD):
    path = cached(os.path.join(build, table + ".csv"), f"https://wago.tools/db2/{table}/csv?build={build}")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    if text.startswith("{"):
        raise SystemExit(f"wago.tools has no {table} for build {build}: {text[:200]}")
    return list(csv.DictReader(io.StringIO(text)))

def read(rel):
    with open(os.path.join(REPO, rel), encoding="utf-8") as f:
        return f.read()

FAILS = []
def write(rel, old, new, check):
    if old == new:
        print(f"  {rel}: up to date")
    elif check:
        FAILS.append(rel)
        print(f"FAIL {rel}: differs from what its sources make (python tests/gen_data.py)")
    else:
        with open(os.path.join(REPO, rel), "w", encoding="utf-8", newline="\n") as f:
            f.write(new)
        print(f"  {rel}: written")

def block(text, name, body):
    """The text with the generated block `name` (between its two marker lines) replaced by body."""
    start = f"-- generated: tests/gen_data.py {name} (do not edit by hand)\n"
    end = f"-- end of generated: {name}\n"
    i, j = text.find(start), text.find(end)
    if i < 0 or j < i:
        raise SystemExit(f"no generated block '{name}' (its marker lines are missing)")
    return text[:i + len(start)] + body + text[j:]

def num(v):
    s = ("%.1f" % v)
    return s

# ----------------------------------------------------------------------------------------------------------------------
# Map positions: a world position -> the zone maps it is on, as map percentages
# ----------------------------------------------------------------------------------------------------------------------

class Maps:
    def __init__(self):
        self.ui = {r["ID"]: r for r in db2("UiMap")}
        self.assign = [a for a in db2("UiMapAssignment") if self.ui.get(a["UiMapID"], {}).get("Type") == "3"] # zones

    def on(self, continent, x, y):
        """[(area of the map's region, uiMap, x %, y %)] for every zone map the point is on, the smallest first."""
        out = []
        for a in self.assign:
            if a["MapID"] != str(continent):
                continue
            x0, y0, x1, y1 = (float(a[k]) for k in ("Region_0", "Region_1", "Region_3", "Region_4"))
            if x0 <= x <= x1 and y0 <= y <= y1:
                u0, v0, u1, v1 = (float(a[k]) for k in ("UiMin_0", "UiMin_1", "UiMax_0", "UiMax_1"))
                # (the world's x runs north and its y west: the map's x is across, from the west, its y down, from the north)
                px = (u0 + (u1 - u0) * (y1 - y) / (y1 - y0)) * 100
                py = (v0 + (v1 - v0) * (x1 - x) / (x1 - x0)) * 100
                out.append(((x1 - x0) * (y1 - y0), int(a["UiMapID"]), px, py))
        return sorted(out)

    def name(self, ui):
        return self.ui[str(ui)]["Name_lang"]

# ----------------------------------------------------------------------------------------------------------------------
# flights: FL.POINTS
# ----------------------------------------------------------------------------------------------------------------------

# Nodes the game data holds that aren't flight masters a character learns in WoW Forever's world: the Eastern
# Plaguelands towers' paths, and Nighthaven's flight master, who flies druids only.
NOT_FLIGHT_MASTERS = {62, 63, 84, 85, 86, 87}
CONTINENTS = {0: "Eastern Kingdoms", 1: "Kalimdor"}

def flights(check):
    maps = Maps()
    points = []
    for t in db2("TaxiNodes"):
        flags, name, tid = int(t["Flags"]), t["Name_lang"], int(t["ID"])
        # a flight master: the node is flown from by the Alliance (flag 1), the Horde (2) or both; not a transport's or
        # a quest's path, nor the data's left-overs ("zzOLD...", "Generic, World target")
        if not flags & 3 or tid in NOT_FLIGHT_MASTERS or re.match(r"(zzOLD|Quest Path|Transport|Generic)", name):
            continue
        on = maps.on(int(t["ContinentID"]), float(t["Pos_0"]), float(t["Pos_1"]))
        if not on:
            continue
        place, _, zone = name.partition(", ")
        # the map it's shown on: the place's own (a city's), else its zone's ("Refuge Pointe, Arathi"), else the smallest
        def named(word):
            w = word.lower()
            return next((m for m in on if w in maps.name(m[1]).lower() or maps.name(m[1]).lower() in w), None)
        _, ui, x, y = named(place) or (zone and named(zone)) or on[0]
        side = "N" if flags & 3 == 3 else ("A" if flags & 1 else "H")
        points.append((int(t["ContinentID"]), ui, place, zone or None, round(x, 1), round(y, 1), side, tid))
    points.sort(key=lambda p: (p[0], p[2], p[6]))
    lines, cont = [], None
    for c, ui, place, zone, x, y, side, tid in points:
        if c != cont:
            lines.append(f"\t-- {CONTINENTS.get(c, c)}\n")
            cont = c
        z = '"%s"' % zone if zone else "false"
        lines.append(f'\t{{ "{place}", {z}, {ui}, {num(x)}, {num(y)}, "{side}" }}, -- TaxiNodes {tid}\n')
    rel = "Providers/Integrations/Flights.lua"
    old = read(rel)
    write(rel, old, block(old, "flights", "FL.POINTS = {\n" + "".join(lines) + "}\n"), check)
    print(f"  {len(points)} flight points")

# ----------------------------------------------------------------------------------------------------------------------
# instances: I.ACTIVITY_LEVELS, I.RUNBACK (for the instances I.INSTANCES lists)
# ----------------------------------------------------------------------------------------------------------------------

def instances(check):
    rel = "Providers/Integrations/Entrances.lua"
    old = read(rel)
    listed = old.split("I.INSTANCES = {", 1)[1].split("\n}\n", 1)[0]
    rows = re.findall(r"\{ (\d+), \"[^\"]+\", (?:true|false), \{ ([\d, ]+) \}, \d+, \{ ([\d, ]+) \}", listed)
    if not rows:
        raise SystemExit("I.INSTANCES: no rows found")
    zones_of = {}
    for m, _, zs in rows:
        zones_of.setdefault(int(m), set()).update(int(z) for z in zs.split(","))
    want_acts = {int(a) for _, acts, _ in rows for a in acts.split(",")}
    acts = {int(a["ID"]): a for a in db2("GroupFinderActivity")}
    lines = ["I.ACTIVITY_LEVELS = {\n"]
    for aid in sorted(want_acts):
        a = acts.get(aid)
        if not a:
            raise SystemExit(f"GroupFinderActivity {aid} isn't in build {BUILD}")
        lines.append(f'\t[{aid}] = {{ {a["MinLevel"]}, {a["MaxLevelSuggestion"]} }}, -- {a["FullName_lang"]}\n')
    lines.append("}\n")
    maps = Maps()
    lines.append("I.RUNBACK = {\n")
    for m in db2("Map"):
        mid = int(m["ID"])
        if mid not in zones_of or int(m["CorpseMapID"]) < 0:
            continue
        # (only where the spot is on the map of the instance's own zone: zone maps overlap where they meet)
        at = [o for o in maps.on(int(m["CorpseMapID"]), float(m["Corpse_0"]), float(m["Corpse_1"])) if o[1] in zones_of[mid]]
        if at:
            _, ui, x, y = at[0]
            lines.append(f'\t[{mid}] = {{ {ui}, {num(x)}, {num(y)} }}, -- {m["MapName_lang"]}\n')
    lines.append("}\n")
    write(rel, old, block(old, "instances", "".join(lines)), check)

# ----------------------------------------------------------------------------------------------------------------------
# fishing: Z.FISHING (for the zones Z.LEVELS lists)
# ----------------------------------------------------------------------------------------------------------------------

def fishing(check):
    rel = "Providers/Zones.lua"
    old = read(rel)
    listed = old.split("Z.LEVELS = {", 1)[1].split("\n}\n", 1)[0]
    zones = re.findall(r"\{ (\d+), (?:nil|\d+), (?:nil|\d+), \"([^\"]+)\" \}", listed)
    with open(cached("mangos-zero/skill_fishing_base_level.sql", FISHING_SQL), encoding="utf-8") as f:
        base = {int(a): int(s) for a, s in re.findall(r"\((\d+),\s*(-?\d+)\)", f.read())}
    era = db2("AreaTable", ERA_BUILD)
    # each classic zone (a top-level area of the two continents) by its name, and its parts (towns, isles, lakes)
    top, parts = {}, {}
    for r in era:
        if r["ParentAreaID"] == "0" and r["ContinentID"] in ("0", "1"):
            top.setdefault(r["AreaName_lang"].lower(), int(r["ID"]))
    for r in era:
        parts.setdefault(int(r["ParentAreaID"]), []).append(int(r["ID"]))
    lines = ["Z.FISHING = {\n"]
    for ui, name in zones:
        aid = top.get(name.lower())
        if aid is None or aid not in base:
            continue
        need = max(1, base[aid]) # (the table's skill can be below 1: anyone fishes there)
        deeper = [base[p] for p in parts.get(aid, []) if p in base and base[p] > base[aid]]
        high = max(deeper) if deeper else None
        lines.append(f'\t[{ui}] = {{ {need}, {high if high else "nil"} }}, -- {name} (area {aid})\n')
    lines.append("}\n")
    write(rel, old, block(old, "fishing", "".join(lines)), check)

# ----------------------------------------------------------------------------------------------------------------------
# cookingfires: I.COOKING_FIRE_IDS
# ----------------------------------------------------------------------------------------------------------------------

# A spell-focus object (type 8) whose focus (data0) is 4, SpellFocusObject's "Cooking Fire": what the server lets you cook
# beside, whatever the object is called (campfires, braziers, stoves, meat racks; some campfires are only scenery)
SPELL_FOCUS, COOKING_FIRE = 8, 4

def cookingfires(check):
    rel = "Providers/Integrations/Objects.lua"
    old = read(rel)
    with open(cached("mangos-zero/gameobject_template.sql", OBJECTS_SQL), encoding="utf-8", errors="replace") as f:
        sql = f.read()
    # (entry, type, displayId, 'name', faction, flags, size, data0, ...)
    row = re.compile(r"\((\d+),(\d+),\d+,'(?:[^'\\]|\\.)*',\d+,\d+,[\d.eE+-]+,(\d+),")
    ids = sorted(int(e) for e, t, d0 in row.findall(sql) if int(t) == SPELL_FOCUS and int(d0) == COOKING_FIRE)
    if len(ids) < 100:
        raise SystemExit(f"only {len(ids)} cooking fires read: has the table's layout changed?")
    lines = [f"-- {len(ids)} objects, Mangos Zero's gameobject_template: type {SPELL_FOCUS} (spell focus), focus {COOKING_FIRE} (Cooking Fire)\n",
        "I.COOKING_FIRE_IDS = {\n"]
    for i in range(0, len(ids), 16):
        lines.append("\t" + ", ".join(str(n) for n in ids[i:i + 16]) + ",\n")
    lines.append("}\n")
    write(rel, old, block(old, "cookingfires", "".join(lines)), check)
    print(f"  {len(ids)} objects you can cook at")

# ----------------------------------------------------------------------------------------------------------------------
# music: the .wowamp stations' tracks
# ----------------------------------------------------------------------------------------------------------------------

# the files' run-together words, as the places and things are written ("AhnQiraj" -> "Ahn'Qiraj")
SPELLING = [("Ahn Qiraj", "Ahn'Qiraj"), ("Zul Gurub", "Zul'Gurub"), ("Kel Thuzad", "Kel'Thuzad"), ("Voo Doo", "Voodoo"),
    ("Barren Dry", "Barrens"), ("Gnomeragon", "Gnomeregan"), ("Thunderbluff", "Thunder Bluff"), ("Soggyplace", "Soggy Place"),
    ("Pvp", "PvP"), ("Wow", "WoW"), ("Wo W", "WoW")]

def title(path):
    """A track's title from its file's name: "stormwind01-moment.mp3" -> "Stormwind 01 (moment)",
    "NaxxramasKelThuzad1.mp3" -> "Naxxramas Kel'Thuzad 01"."""
    base = re.sub(r"\.(mp3|ogg)$", "", path.replace("\\", "/").split("/")[-1], flags=re.I)
    moment = re.search(r"-moment$", base, re.I)
    base = re.sub(r"-(moment|zone)(?=\d*$)", " ", base, flags=re.I) # ("-zone2": the second of its zone's)
    base = base.replace("_", " ").replace("-", " ")
    base = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", base) # CamelCase
    base = re.sub(r"(?<=[A-Za-z])(?=\d)", " ", base)
    words = [("%02d" % int(w)) if w.isdigit() else w[:1].upper() + w[1:] for w in base.split()]
    text = " ".join(words)
    for a, b in SPELLING:
        text = re.sub(r"\b%s\b" % a, b, text)
    return text + (" (moment)" if moment else "")

def length(path):
    try:
        out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", path],
            capture_output=True, text=True, timeout=60)
        if out.returncode == 0 and out.stdout.strip():
            return float(out.stdout.strip())
    except (OSError, subprocess.SubprocessError):
        pass
    from mutagen import File # (pip install mutagen)
    return File(path).info.length

def music(check):
    rel = "Terminal_Extras/WowampStations.lua"
    old = read(rel)
    track = re.compile(r'^(\t\t)\{ (\d+), (\d+), "((?:[^"\\]|\\.)*)" \},\n', re.M)
    ids = {int(m.group(2)) for m in track.finditer(old)}
    in_game = {int(r["FileDataID"]) for r in db2("SoundKitEntry")}
    paths = {}
    with open(cached("wowdev/verified-listfile-withcapitals.csv", LISTFILE), encoding="utf-8") as f:
        for line in f:
            i, _, p = line.rstrip("\n").partition(";")
            if i.isdigit() and int(i) in ids:
                paths[int(i)] = p
    def one(m):
        fid = int(m.group(2))
        if fid not in in_game or fid not in paths:
            print(f"  dropped file {fid}: not a sound of build {BUILD}" if fid not in in_game else f"  dropped file {fid}: no name in the listfile")
            return ""
        f = cached(f"files/{fid}.mp3", f"https://wago.tools/api/casc/{fid}?download")
        return f'{m.group(1)}{{ {fid}, {round(length(f))}, "{title(paths[fid])}" }},\n'
    write(rel, old, track.sub(one, old), check)
    print(f"  {len(ids)} tracks read")

# ----------------------------------------------------------------------------------------------------------------------
# cvars: the console settings' names (Providers/CVarList.lua), from Blizzard's own interface code for this build
# ----------------------------------------------------------------------------------------------------------------------

UI_SOURCE = "https://github.com/Gethe/wow-ui-source.git"

def ui_source():
    """Blizzard's interface code for this build (Gethe/wow-ui-source, branch forever: only its .lua files), checked out
    into the cache once a build; its commit must be this build's ("1.60.1 (71619)")."""
    path = os.path.join(CACHE, "wow-ui-source-forever-" + BUILD.rsplit(".", 1)[1])
    if not os.path.isdir(os.path.join(path, ".git")):
        print("  fetching", UI_SOURCE, "(forever, .lua files only)")
        subprocess.run(["git", "clone", "-q", "--depth", "1", "--filter=blob:none", "--sparse", "--branch", "forever",
            UI_SOURCE, path], check=True)
        subprocess.run(["git", "-C", path, "sparse-checkout", "set", "--no-cone", "/Interface/AddOns/**/*.lua"], check=True)
    version = subprocess.run(["git", "-C", path, "log", "-1", "--format=%s"], capture_output=True, text=True).stdout.strip()
    major, build = BUILD.rsplit(".", 1)
    if not version.startswith(f"{major} ({build})"):
        raise SystemExit(f"wow-ui-source's forever branch is {version!r}, not build {BUILD}: delete {path} to fetch it again")
    return path, version

NAME = r'"([A-Za-z][A-Za-z0-9_]*)"'
# a setting named in a call: the game's CVar calls, Blizzard's settings helpers and its CVar callback registry (a first
# argument before the name, Settings' category, is allowed)
CVAR_CALL = re.compile(r'(?:\b(?:GetCVar|GetCVarBool|SetCVar|GetCVarDefault|GetCVarNumberOrDefault|GetCVarBitfield|'
    r'SetCVarBitfield|RegisterCVar)|C_CVar\.\w+|Settings\.\w*CVar\w*|CVarCallbackRegistry:\w+)'
    r'\(\s*(?:[A-Za-z_][\w.]*\s*,\s*)?' + NAME)
# ... or in a table of settings ({ cvar = "name", ... })
CVAR_KEY = re.compile(r'\b(?:cvar|cVar|CVar|cvarName)\s*=\s*' + NAME)
# the options panel's own words for one: Settings.SetupCVarCheckbox(category, "name", LABEL, OPTION_TOOLTIP_...)
CVAR_SETUP = re.compile(r'Settings\.(?:SetupCVar\w+|RegisterCVarSetting)\(\s*\w+\s*,\s*' + NAME + r'\s*,([^\n]*)')
GLOBAL = re.compile(r'\b([A-Z][A-Z0-9_]{2,})\b')

def cvars(check):
    path, version = ui_source()
    names, words = set(), {}
    for root, _, files in os.walk(os.path.join(path, "Interface", "AddOns")):
        if "Blizzard_APIDocumentationGenerated" in root: # (the API's own documentation names tables, not settings)
            continue
        for fn in files:
            if not fn.endswith(".lua"):
                continue
            with open(os.path.join(root, fn), encoding="utf-8", errors="replace") as f:
                text = f.read()
            names.update(CVAR_CALL.findall(text))
            names.update(CVAR_KEY.findall(text))
            for name, rest in CVAR_SETUP.findall(text):
                # its label and its tooltip: the game's own strings by their global names (read in the game, in its
                # language), skipping the setting's kind ("Settings.VarType.Boolean") and constants
                said = [g for g in GLOBAL.findall(rest.split(")")[0]) if g not in ("SETTINGS",)]
                label = next((g for g in said if not g.startswith("OPTION_TOOLTIP_")), None)
                tip = next((g for g in said if g.startswith("OPTION_TOOLTIP_")), None)
                got = [g for g in (label, tip) if g]
                if got and len(got) > len(words.get(name, [])):
                    words[name] = got
    names = {n for n in names if not n.isupper()} # ("ENABLE_TEXT_TO_SPEECH": a constant's name, not a setting's)
    # one name a setting: Blizzard's code writes some two ways ("useUIScale", "useUiScale") and the game takes any case, so
    # both were rows of @cvar (1.14.1): the spelling with the panel's words, else the first
    one = {}
    for n in sorted(names, key=lambda n: (n.lower(), n not in words, n)):
        one.setdefault(n.lower(), n)
    lines = [f"{n}\t\t{' '.join(words.get(n, []))}\n" for _, n in sorted(one.items())]
    rel = "Providers/CVarList.lua"
    old = read(rel)
    body = f"-- {len(lines)} settings, from Blizzard's interface code {version}\nns.CVAR_LIST = [==[\n" + "".join(lines) + "]==]\n"
    write(rel, old, block(old, "cvars", body), check)
    print(f"  {len(lines)} settings, {len(words)} with the options panel's words")

# ----------------------------------------------------------------------------------------------------------------------

# ----------------------------------------------------------------------------------------------------------------------
# shorthand: each place's ids, so a client in another language knows it by its own name (Search/Shorthand.lua)
# ----------------------------------------------------------------------------------------------------------------------

def shorthand(check):
    """Each shorthand's English names -> the game's ids for them: an instance (Map, its InstanceType a dungeon, raid or
    battleground), a zone map (UiMap, Type 3), else an area (AreaTable). Exact names first (a leading "the" dropped),
    then a zone map or an instance whose name holds it ("stormwind": Stormwind City, not the Stockade); "lower"/"upper"
    dropped when nothing has the name (Lower Blackrock Spire: Blackrock Spire's). The game gives each id's name in the
    client's language at run time."""
    rel = "Search/Shorthand.lua"
    old = read(rel)
    listed = old.split("local S = {", 1)[1].split("\n}\n", 1)[0]
    rows = re.findall(r'^\t\[?"?([\w]+)"?\]? = \{ ([^}]*) \},', listed, re.M)
    if not rows:
        raise SystemExit("Shorthand: no rows found")
    maps = [m for m in db2("Map") if m["InstanceType"] in ("1", "2", "3")]
    zones = [u for u in db2("UiMap") if u["Type"] == "3"]
    areas = db2("AreaTable")
    def norm(s):
        return re.sub(r"^the ", "", s.lower())
    def find(n):
        for kind, table, col in (("map", maps, "MapName_lang"), ("ui", zones, "Name_lang"), ("area", areas, "AreaName_lang")):
            ids = sorted({int(r["ID"]) for r in table if norm(r[col]) == n})
            if ids:
                return kind, ids[:2], [r[col] for r in table if int(r["ID"]) == ids[0]][0]
        for kind, table, col in (("ui", zones, "Name_lang"), ("map", maps, "MapName_lang")):
            ids = sorted({int(r["ID"]) for r in table if n in r[col].lower()})
            if ids:
                return kind, ids[:2], [r[col] for r in table if int(r["ID"]) == ids[0]][0]
        return None
    lines = ["local PLACES = {\n"]
    for short, names in rows:
        got = []
        for n in re.findall(r'"([^"]+)"', names):
            f = find(n) or find(re.sub(r"^(lower|upper) ", "", n))
            if f:
                got.append(f)
        if not got:
            continue
        parts, said = {}, []
        for kind, ids, name in got:
            for i in ids:
                if i not in parts.setdefault(kind, []):
                    parts[kind].append(i)
            said.append(name)
        key = short if re.match(r"^[a-z_][a-z0-9_]*$", short) and short not in ("if",) else '["%s"]' % short
        body = ", ".join("%s = { %s }" % (k, ", ".join(str(i) for i in parts[k])) for k in ("map", "ui", "area") if k in parts)
        lines.append("\t%s = { %s }, -- %s\n" % (key, body, "; ".join(dict.fromkeys(said))))
    lines.append("}\n")
    write(rel, old, block(old, "shorthand", "".join(lines)), check)

# ----------------------------------------------------------------------------------------------------------------------
# legacy: WoW Forever's Legacy challenges and rewards, and the PvP ranks' rewards (Providers/Legacy.lua)
# ----------------------------------------------------------------------------------------------------------------------

# RenownRewards' CovenantID of each track: the Legacy rewards' rows say where to claim them ("Visit Innkeeper Wiley in
# Ratchet to claim your reward."), the PvP ranks' are named "Rank N Rewards" at Level N (both checked below)
LEGACY_TRACK, PVP_TRACK = 48, 46
# CurrencyTypes by name: the Legacy rank (points earned), the PvP rank and its Rank Points
CURRENCIES = (("legacyRank", "Renown - Legacy Rank"), ("pvpRank", "Renown - PvP Rank"), ("rankPoints", "Rank Points"))
# the Legacy Tree's perks that change what a craft brings (Search/Questions/CraftProfit.lua): key, name, what its spell's
# text must say (the same percentage at every rank, TraitDefinitionEffectPoints' curve: a rank's own)
PERKS = (("chef", "Master Chef", re.compile(r"^Your cooking recipes have a \$s1% chance to create an extra result\.$")),
    ("barter", "Bartering", re.compile(r"^Reduces the gold price of items from all vendors by \$s1%\.$")))
CLASS_CATEGORY = re.compile(r"LEGACY_DEFAULT_CATEGORY_([A-Z]+)")

def legacy(check):
    """The challenges: every achievement Legacy Points come from (TraitCurrencySource rows of the Legacy Points trait
    currency, Blizzard's LEGACY_POINTS_TRAIT_CURRENCY_ID), each checked against its Achievement row (its reward says
    "Earn N Legacy Point(s)." for the same N), with its category; the Legacy and PvP rank rewards (RenownRewards); the
    ids Blizzard's own Legacy and PvP rank windows use (wow-ui-source). Names and descriptions aren't kept: the game
    gives them in the client's language at run time."""
    path, version = ui_source()
    def ui(rel):
        with open(os.path.join(path, "Interface", "AddOns", *rel.split("/")), encoding="utf-8") as f:
            return f.read()
    consts = {k: int(v) for k, v in re.findall(r'\{ Name = "(\w+)", Type = "number", Value = (\d+) \}',
        ui("Blizzard_APIDocumentationGenerated/LegacyConstantsDocumentation.lua"))}
    need = ("LEGACY_REWARD_TRACK_FACTION_ID", "LEGACY_POINTS_TRAIT_CURRENCY_ID", "LEGACY_TREE_PROFESSIONS_ID",
        "LEGACY_TREE_ADVENTURE_ID", "LEGACY_TREE_PROGRESSION_ID")
    if any(k not in consts for k in need):
        raise SystemExit("LegacyConstantsDocumentation.lua: the Legacy constants aren't all there")
    m = re.search(r"local PVP_RANK_POINTS_FACTION_ID = (\d+);", ui("Blizzard_UIPanels_Game/Camelot/PVPRankFrame.lua"))
    if not m:
        raise SystemExit("PVPRankFrame.lua: no PVP_RANK_POINTS_FACTION_ID")
    pvp_faction = int(m.group(1))
    trees = [consts[k] for k in ("LEGACY_TREE_PROFESSIONS_ID", "LEGACY_TREE_ADVENTURE_ID", "LEGACY_TREE_PROGRESSION_ID")]
    systems = {t["TraitSystemID"] for t in db2("TraitTree") if int(t["ID"]) in trees}
    if len(systems) != 1:
        raise SystemExit(f"the Legacy trees' TraitSystemID: {systems}")
    tree_system = int(systems.pop())
    classes = sorted((v, CLASS_CATEGORY.match(k).group(1)) for k, v in consts.items() if CLASS_CATEGORY.match(k))
    currency = consts["LEGACY_POINTS_TRAIT_CURRENCY_ID"]
    ach = {int(a["ID"]): a for a in db2("Achievement")}
    cats = {int(c["ID"]): c for c in db2("Achievement_Category")}
    challenges = []
    for s in db2("TraitCurrencySource"):
        if int(s["TraitCurrencyID"]) != currency or int(s["AchievementID"]) == 0:
            continue
        if int(s["Amount"]) == 0: # (gives nothing any more: build 71619 took the beta's "Played in the WoW: Forever Beta" away)
            print(f"  left out: achievement {s['AchievementID']}, 0 Legacy Points")
            continue
        a = ach.get(int(s["AchievementID"]))
        said = a and re.match(r"Earn (\d+) Legacy Points?\.$", a["Reward_lang"])
        if not said or int(said.group(1)) != int(s["Amount"]):
            raise SystemExit(f"TraitCurrencySource {s['ID']}: achievement {s['AchievementID']} doesn't say it gives {s['Amount']} Legacy Points")
        if int(a["Category"]) not in cats:
            raise SystemExit(f"achievement {a['ID']}: no category {a['Category']}")
        challenges.append((int(a["ID"]), int(a["Category"]), int(s["Amount"]), a["Title_lang"], cats[int(a["Category"])]["Name_lang"]))
    if len(challenges) < 100:
        raise SystemExit(f"only {len(challenges)} Legacy challenges read: has a table's layout changed?")
    others = [a["ID"] for a in ach.values() if "Legacy Point" in a["Reward_lang"] and int(a["ID"]) not in {c[0] for c in challenges}]
    if others:
        raise SystemExit(f"achievements saying they give Legacy Points that no TraitCurrencySource row gives: {others}")
    challenges.sort(key=lambda c: (c[1], c[0]))
    rewards = []
    for r in db2("RenownRewards"):
        track = int(r["CovenantID"])
        if track not in (LEGACY_TRACK, PVP_TRACK):
            continue
        if track == LEGACY_TRACK and not re.search(r"Visit (.+?) in (.+?) to claim", r["Description_lang"]):
            raise SystemExit(f"RenownRewards {r['ID']}: not a Legacy reward (no 'Visit ... to claim')")
        if track == PVP_TRACK and r["Name_lang"] != f"Rank {r['Level']} Rewards":
            raise SystemExit(f"RenownRewards {r['ID']}: not a PvP rank's reward ({r['Name_lang']!r} at level {r['Level']})")
        rewards.append([int(r[k]) for k in ("ID", "CovenantID", "Level", "Icon", "ItemID", "SpellID", "MountID", "PlayerConditionID")]
            + [r["ToastDescription_lang"] or r["Name_lang"]])
    rewards.sort(key=lambda r: (r[1], r[2], r[0]))
    claims = {re.search(r"Visit (.+?) in (.+?) to claim", r["Description_lang"]).groups()
        for r in db2("RenownRewards") if int(r["CovenantID"]) == LEGACY_TRACK}
    if len(claims) != 1:
        raise SystemExit(f"the Legacy rewards are claimed from more than one NPC: {claims}")
    npc, town = claims.pop()
    names = {c[1]: c[0] for c in CURRENCIES}
    currencies = {names[t["Name_lang"]]: int(t["ID"]) for t in db2("CurrencyTypes") if t["Name_lang"] in names}
    if len(currencies) != len(CURRENCIES):
        raise SystemExit(f"CurrencyTypes: not all of {[c[1] for c in CURRENCIES]} found")
    names = {r["ID"]: r["Name_lang"] for r in db2("SpellName")}
    says = {r["ID"]: r["Description_lang"] for r in db2("Spell")}
    defs = {r["ID"]: r for r in db2("TraitDefinition")}
    entries = {r["ID"]: r for r in db2("TraitNodeEntry")}
    treeof = {r["ID"]: int(r["TraitTreeID"]) for r in db2("TraitNode")}
    curve = {}
    for r in db2("CurvePoint"):
        curve.setdefault(r["CurveID"], []).append((float(r["Pos_0"]), abs(int(float(r["Pos_1"])))))
    points = {r["TraitDefinitionID"]: r["CurveID"] for r in db2("TraitDefinitionEffectPoints") if r["EffectIndex"] == "0"}
    perks = []
    for key, name, text in PERKS:
        found = []
        for x in db2("TraitNodeXTraitNodeEntry"):
            e = entries.get(x["TraitNodeEntryID"])
            d = e and treeof.get(x["TraitNodeID"]) in trees and defs.get(e["TraitDefinitionID"])
            if d and names.get(d["SpellID"]) == name:
                found.append((int(x["TraitNodeID"]), int(d["SpellID"]), int(e["MaxRanks"]), [p for _, p in sorted(curve.get(points.get(d["ID"]), []))]))
        if len(found) != 1 or not text.match(says.get(str(found[0][1]), "")) or len(found[0][3]) != found[0][2]:
            raise SystemExit(f"the Legacy Tree's {name}: not found once, or not what it was: {found}")
        perks.append((key, name) + found[0])
    lines = [f"-- from Blizzard's interface code {version} (LegacyConstantsDocumentation.lua, PVPRankFrame.lua) and the\n",
        f"-- client's tables (wago.tools, build {BUILD}): TraitCurrencySource, Achievement, TraitTree, RenownRewards, CurrencyTypes,\n",
        "-- TraitNode, TraitNodeEntry, TraitDefinition, TraitDefinitionEffectPoints, CurvePoint\n",
        f"LG.LEGACY_FACTION = {consts['LEGACY_REWARD_TRACK_FACTION_ID']} -- the Legacy reward track (its renown level: the points earned)\n",
        f"LG.PVP_FACTION = {pvp_faction} -- the PvP rank (its renown level: your rank, its reputation: Rank Points)\n",
        f"LG.POINTS_CURRENCY = {currency} -- Legacy Points, the trait currency the Legacy Tree spends\n",
        f"LG.TREES = {{ {', '.join(str(t) for t in trees)} }} -- the Legacy Tree's three trees: professions, adventure, progression\n",
        f"LG.TREE_SYSTEM = {tree_system} -- their TraitSystemID\n",
        "LG.CURRENCY = { " + ", ".join(f"{k} = {currencies[k]}" for k, _ in CURRENCIES) + " }\n",
        "LG.CLASS_OF = { -- a class's challenges' category (Blizzard's LEGACY_DEFAULT_CATEGORY_<CLASS>)\n"]
    for cat, cls in classes:
        lines.append(f"\t[{cat}] = \"{cls}\",\n")
    lines.append("}\n")
    lines.append("LG.PERKS = { -- the professions tree's perks a craft's profit counts: their node, spell, and the percentage at each rank\n")
    for key, name, node, spell, _, pct in perks:
        lines.append(f"\t{key} = {{ node = {node}, spell = {spell}, pct = {{ {', '.join(str(p) for p in pct)} }} }}, -- {name}\n")
    lines.append("}\n")
    lines.append(f"LG.CLAIM = {{ npc = \"{npc}\", town = \"{town}\" }} -- who gives the Legacy rewards (the rewards' descriptions)\n")
    lines.append(f"-- {len(challenges)} challenges: {{ achievement, category, Legacy Points }} (some twice under two ids: the game reports one)\n")
    lines.append("LG.CHALLENGES = {\n")
    for c in challenges:
        lines.append(f"\t{{ {c[0]}, {c[1]}, {c[2]} }}, -- {c[3]} ({c[4]})\n")
    lines.append("}\n")
    lines.append(f"LG.LEGACY_TRACK, LG.PVP_TRACK = {LEGACY_TRACK}, {PVP_TRACK}\n")
    lines.append(f"-- {len(rewards)} rewards: {{ id, track, level (points or rank), icon, item, spell, mount, player condition }}\n")
    lines.append("LG.REWARDS = {\n")
    for r in rewards:
        lines.append("\t{ " + ", ".join(str(v) for v in r[:8]) + f" }}, -- {r[8]}\n")
    lines.append("}\n")
    rel = "Providers/Legacy.lua"
    old = read(rel)
    write(rel, old, block(old, "legacy", "".join(lines)), check)
    print(f"  {len(challenges)} challenges, {len(rewards)} rewards")

# ----------------------------------------------------------------------------------------------------------------------
# vendormats: AN.VENDOR, what a vendor asks for a craft's mat
# ----------------------------------------------------------------------------------------------------------------------

VENDORMAT_LINES = {"129", "164", "165", "171", "185", "197", "202", "333"} # (the professions that craft, First Aid)
VENDORMAT_MIN = 3 # (sold endlessly by this many vendors: one alone may be a quest hub's)
VENDORMAT_NOT = {17194, 17196, 17202} # (Holiday Spices, Holiday Spirits, Snowball: only while Winter Veil is on)

def vendormats(check):
    """Every mat of a craft that vendors sell in any number (Mangos Zero's npc_vendor, maxcount 0), with what they ask for
    one: the client's own price (ItemSparse's BuyPrice over its VendorStackCount), before any discount."""
    vendors = {}
    with open(cached("mangos-npc_vendor.sql", VENDOR_SQL), encoding="utf-8", errors="replace") as f:
        for npc, item, most in re.findall(r"\((\d+), ?(\d+), ?(\d+), ?\d+", f.read()):
            if most == "0":
                vendors.setdefault(int(item), set()).add(npc)
    if len(vendors) < 1000:
        raise SystemExit(f"npc_vendor: only {len(vendors)} items read")
    crafts = {r["Spell"] for r in db2("SkillLineAbility") if r["SkillLine"] in VENDORMAT_LINES}
    mats = {int(r[f"Reagent_{k}"]) for r in db2("SpellReagents") if r["SpellID"] in crafts for k in range(8)}
    items = {int(r["ID"]): r for r in db2("ItemSparse")}
    out = []
    for i in sorted(mats - VENDORMAT_NOT):
        r = items.get(i)
        price = r and int(r["BuyPrice"]) / max(1, int(r["VendorStackCount"]))
        if price and len(vendors.get(i, ())) >= VENDORMAT_MIN:
            out.append((i, price, r["Display_lang"], len(vendors[i])))
    if len(out) < 30:
        raise SystemExit(f"only {len(out)} vendors' mats: has a table's layout changed?")
    lines = [f"-- {len(out)} mats: {{ item = copper for one }}, from the client's ItemSparse (wago.tools, build {BUILD}) for what\n",
        f"-- {VENDORMAT_MIN} or more of Mangos Zero's vendors sell in any number (npc_vendor)\n", "AN.VENDOR = {\n"]
    for i, price, name, n in out:
        lines.append(f"\t[{i}] = {price:g}, -- {name} ({n})\n")
    lines.append("}\n")
    rel = "Search/Questions/AuctionValues.lua"
    old = read(rel)
    write(rel, old, block(old, "vendormats", "".join(lines)), check)
    print(f"  {len(out)} mats")

# ----------------------------------------------------------------------------------------------------------------------
# biomes: BI.GROUPS, BI.PARENTS (which areas count as which area type)
# ----------------------------------------------------------------------------------------------------------------------

# The area types as Terminal keys them (Search/Filters/Bonus.lua's BN.AREAS), each with the words the game's spell
# texts name it by ("This effect is doubled in Marsh and Swamp areas.", "In a Stronghold or City, ...")
AREA_WORDS = [("forest", r"forests?|grasslands?"), ("swamp", r"marsh(?:es)?|swamps?"), ("wasteland", r"wastelands?"),
    ("haunted", r"haunted"), ("mountainous", r"mountainous"), ("snowy", r"snowy"), ("desert", r"deserts?"),
    ("stronghold", r"strongholds?|cit(?:y|ies)"), ("cavern", r"cavern(?:ous|s)?|underground"), ("volcanic", r"volcanic")]
# "in <area words> areas", "in a Stronghold or City": only a list of area words after "in" (not "in Stormwind City")
AREA_CLAUSE = re.compile(r"\bin (?:an? |all )?((?:(?:%s)(?: (?:and|or) (?:an? )?)?)+)(?: areas?\b|[ ,.])"
    % "|".join(w for _, w in AREA_WORDS), re.I)

def area_types(text):
    out = set()
    for m in AREA_CLAUSE.finditer(text):
        for k, w in AREA_WORDS:
            if re.search(r"\b(?:%s)\b" % w, m.group(1), re.I):
                out.add(k)
    return out

def wrapped(nums, indent="\t\t", width=110):
    lines, line = [], indent
    for n in nums:
        s = f"{n}, "
        if len(line) + len(s) > width:
            lines.append(line.rstrip() + "\n")
            line = indent
        line += s
    if line.strip():
        lines.append(line.rstrip() + "\n")
    return "".join(lines)

def biomes(check):
    # A bonus "in Haunted areas" is a spell the game lets work only inside a list of areas: the spell's
    # SpellCastingRequirements.RequiredAreasID is an area group, AreaGroupMember its areas. Which area type a group is
    # comes from the text of the spells needing it (its description or its aura's); a group two types name is an error.
    spell = {r["ID"]: r for r in db2("Spell")}
    names = {r["ID"]: r["Name_lang"] for r in db2("SpellName")}
    members = {}
    for r in db2("AreaGroupMember"):
        members.setdefault(r["AreaGroupID"], set()).add(int(r["AreaID"]))
    by_type, type_of = {}, {}
    for r in db2("SpellCastingRequirements"):
        gid = r["RequiredAreasID"]
        if gid == "0" or gid not in members:
            continue
        s = spell.get(r["SpellID"], {})
        for k in area_types(s.get("Description_lang", "") + " " + s.get("AuraDescription_lang", "")):
            if type_of.setdefault(gid, k) != k:
                raise SystemExit(f"AreaGroup {gid} is named both {type_of[gid]} and {k} by its spells")
            by_type.setdefault(k, {}).setdefault(gid, []).append(int(r["SpellID"]))
    areas = {int(a["ID"]): a for a in db2("AreaTable") if a["AreaName_lang"]}
    lines = ["BI.GROUPS = {\n"]
    for k, _ in AREA_WORDS:
        if k not in by_type:
            lines.append(f"\t-- {k}: no spell of this area type needs a list of areas\n")
            continue
        ids = sorted(set().union(*(members[g] for g in by_type[k])))
        spells = sorted(s for g in by_type[k] for s in by_type[k][g])
        unnamed = sum(1 for i in ids if i not in areas)
        groups = ", ".join(sorted(by_type[k]))
        lines.append(f'\t-- AreaGroup {groups}: needed by {len(spells)} spell{"s" if len(spells) > 1 else ""} ({spells[0]} "{names.get(str(spells[0]), "?")}"); '
            f"{len(ids)} areas, {unnamed} without a name in AreaTable\n")
        lines.append(f"\t{k} = {{\n" + wrapped(ids) + "\t},\n")
    lines.append("}\n")
    lines.append("-- every named area (AreaTable) and the area it's in (0: none), in pairs\n")
    lines.append("BI.PARENTS = {\n" + wrapped([n for i in sorted(areas) for n in (i, int(areas[i]["ParentAreaID"]))], "\t") + "}\n")
    rel = "Search/Questions/Biome.lua"
    old = read(rel)
    write(rel, old, block(old, "biomes", "".join(lines)), check)
    print(f"  {len(by_type)} area types, {len(areas)} named areas")

# ----------------------------------------------------------------------------------------------------------------------
# Lockboxes: the items Pick Lock opens (1.10.1)
# ----------------------------------------------------------------------------------------------------------------------

# (names the client keeps for items that were never handed out: left out)
UNUSED_ITEM = re.compile(r"^(deprecated|test|\[|zzold|old )", re.I)

# Locked chests holding one quest's item and nothing else (QuestieDB's objectDrops): Benedict's Chest, Cozzle's Footlocker,
# Ambermill Strongbox, Venture Co. Strongbox, Lucius's Lockbox, Duskwood Chest, Gallywix's Lockbox. No place to level.
QUEST_CHESTS = {3239, 20691, 103815, 105176, 121264, 123214, 129127}

def locks(check):
    # LockType "PickLock" is the lock a rogue's Pick Lock opens; the spell is the one whose Open Lock effect (33) names
    # that lock type, and its skill line (SkillLineAbility) is Lockpicking. An item's lock (ItemSparse.LockID) needs a
    # skill of that type when one of the Lock's eight slots is type 2 (a lock type) with that index: its Skill.
    kinds = [r for r in db2("LockType") if r["CursorName"] == "PickLock"]
    if len(kinds) != 1:
        raise SystemExit(f"LockType: {len(kinds)} with CursorName PickLock, not one")
    kind = kinds[0]["ID"]
    spells = sorted({int(r["SpellID"]) for r in db2("SpellEffect") if r["Effect"] == "33" and r["EffectMiscValue_0"] == kind})
    taught = {}
    for r in db2("SkillLineAbility"):
        if int(r["Spell"]) in spells:
            taught.setdefault(int(r["Spell"]), set()).add(int(r["SkillLine"]))
    if len(taught) != 1 or len(next(iter(taught.values()))) != 1:
        raise SystemExit(f"Pick Lock: the spells opening lock type {kind} are taught by {taught}, not one skill line")
    pick, line = next(iter(taught.items()))
    line = next(iter(line))
    lines_by = {r["ID"]: r for r in db2("SkillLine")}
    pick_name = {r["ID"]: r["Name_lang"] for r in db2("SpellName")}.get(str(pick), "?")
    need = {}
    for r in db2("Lock"):
        for i in range(8):
            if r[f"Type_{i}"] == "2" and r[f"_Index_{i}"] == kind:
                need[r["ID"]] = int(r[f"Skill_{i}"])
    boxes, left = [], []
    for it in db2("ItemSparse"):
        lid = it.get("LockID")
        if lid in need:
            name = it["Display_lang"]
            # (a skill no character reaches, 300 being the most: a lock nobody picks)
            if UNUSED_ITEM.match(name) or "[DNT]" in name or need[lid] > 300:
                left.append(f"{it['ID']} {name} ({need[lid]})")
                continue
            boxes.append((need[lid], int(it["ID"])))
    boxes.sort()
    body = (f'-- {len(boxes)} items; LockType {kind} "{kinds[0]["Name_lang"]}", opened by spell {pick} "{pick_name}" of skill line '
        f'{line} "{lines_by[str(line)]["DisplayName_lang"]}"\n')
    body += f"LB.SKILL_LINE, LB.PICK_LOCK = {line}, {pick}\n"
    body += "-- { item, Lockpicking needed }, in pairs, by the skill needed\n"
    body += "LB.BOXES = {\n" + wrapped([n for b in boxes for n in (b[1], b[0])], "\t") + "}\n"
    # The locked chests that stand in the world (1.16.10): Mangos Zero's gameobject_template, type 3 (a chest), whose data0
    # is its lock and data8 the quest it's for (those are left out: opened once, for that quest)
    with open(cached("mangos-zero/gameobject_template.sql", OBJECTS_SQL), encoding="utf-8", errors="replace") as f:
        sql = f.read()
    row = re.compile(r"\((\d+),3,\d+,'((?:[^'\\]|\\.)*)',\d+,\d+,[\d.eE+-]+,((?:\d+,){9})")
    chests = []
    for e, name, data in row.findall(sql):
        d = data.split(",")
        if d[0] in need and need[d[0]] <= 300 and d[8] == "0" and int(e) not in QUEST_CHESTS:
            chests.append((need[d[0]], int(e), name.replace("\\'", "'")))
    chests.sort()
    if not any("Footlocker" in n for _, _, n in chests):
        raise SystemExit("no footlocker read: has the table's layout changed?")
    body += f"-- {len(chests)} chests of the world locked so: {{ object, Lockpicking needed }}, in pairs, by the skill needed\n"
    body += "LB.CHESTS = {\n" + wrapped([n for b in chests for n in (b[1], b[0])], "\t") + "}\n"
    rel = "Providers/Lockboxes.lua"
    old = read(rel)
    write(rel, old, block(old, "locks", body), check)
    print(f"  {len(boxes)} lockboxes; left out: {', '.join(left) or 'none'}")
    print(f"  {len(chests)} locked chests: {', '.join(sorted({n for _, _, n in chests}))}")

# ----------------------------------------------------------------------------------------------------------------------
# Consumables: what each does, from its own spell (1.15.13)
# ----------------------------------------------------------------------------------------------------------------------

CONS_STAT = {"0": "str", "1": "agi", "2": "sta", "3": "int", "4": "spi"}
CONS_SCHOOL = {2: "holy", 4: "fire", 8: "nature", 16: "frost", 32: "shadow", 64: "arcane"}
CONS_CREATE = {"24", "157"} # (Create Item)
CONS_THERE = {"54": "tohit", "290": "crit", "240": "expertise", "342": "haste"}
# The items this client has that nobody is given (1.15.14): sets of level 1 copies and endless elixirs with ids side by
# side, made for test characters. No vendor, quest or recipe has one; QuestieDB lists droppers for four of them, and
# each of those four's Wowhead page says "This item is not available to players" (read December 26, 2026).
CONS_KITS = [(287958, 287980), (288896, 288900), (289081, 289088)]
# What only a raid not open on WoW Forever gives (1.15.15; Onyxia's Lair is the one returning raid so far): what a recipe
# wanting the Zandalar Tribe's favor makes (Zul'Gurub's; the client says which: the Brilliant oils), and by hand Deadly
# Poison V, whose book drops in the Ruins of Ahn'Qiraj, and Dirge's Kickin' Chimaerok Chops, whose recipe ends a chain of
# the Brood of Nozdormu's (QuestieDB: quest 8586 after 8301). To be looked at again when one opens.
CONS_CLOSED, CONS_LATER = {"270"}, {"20844", "21023"}
# Had, though Questie knows no way: Rumsey Rum Black Label and Dark, and the mages' Scrolls of Cat Familiar and of Imbue
# Greater Frost, out of a Bundle of Scrolls (their Wowhead pages, read December 26, 2026)
CONS_KNOWN = {"21151", "21114", "277493", "277501"}
# (in the order a list says them: what a raid is prepared with, then what mends you, then what's asked for by name)
CONS_ORDER = ["flask", "weapon", "poison", "elixir", "fed", "boost", "buff", "scroll", "heal", "mana", "stone", "gem",
    "bandage", "food", "drink", "protect", "lure"]

def consumables(check):
    # An item's use is a spell (ItemXItemEffect, ItemEffect with TriggerType 0), and what the spell does its effects
    # (SpellEffect), those of the spells it triggers too. Nothing is read from a name or a text but the two spells' names
    # "Food" and "Drink" (what's eaten sitting down). Left out: what does nothing that can be measured, what only works in
    # some areas (SpellCastingRequirements: a battleground's rations) or in battlegrounds (SpellMisc's attribute), what
    # needs a PvP rank, resistances, and items named as unused or tests.
    from collections import defaultdict
    items = {r["ID"]: r for r in db2("Item")}
    # Season of Discovery's own (ids past 100000 the Classic Era client has too): this client still carries them, and WoW
    # Forever hands out only a few. Marked "z": Terminal lists one only when an addon knows where it's from, or you have it
    season = {r["ID"] for r in db2("ItemSparse", ERA_BUILD) if int(r["ID"]) > 100000}
    effects, uses = {r["ID"]: r for r in db2("ItemEffect")}, defaultdict(list)
    for r in db2("ItemXItemEffect"):
        if r["ItemEffectID"] in effects:
            uses[r["ItemID"]].append(effects[r["ItemEffectID"]])
    by_spell = defaultdict(list)
    for r in db2("SpellEffect"):
        by_spell[r["SpellID"]].append(r)
    names = {r["ID"]: r["Name_lang"] for r in db2("SpellName")}
    lengths = {r["ID"]: int(r["Duration"]) for r in db2("SpellDuration")}
    misc_of = {r["SpellID"]: r for r in db2("SpellMisc")}
    lasts = {s: lengths.get(r["DurationIndex"], 0) for s, r in misc_of.items()}
    # (Attributes_3 0x800: usable in battlegrounds only, the vendors' Draughts)
    areas_only = {s for s, r in misc_of.items() if int(r["Attributes_3"]) & 0x800}
    areas = areas_only | {r["SpellID"] for r in db2("SpellCastingRequirements") if r["RequiredAreasID"] != "0"}
    wields = {r["SpellID"]: r for r in db2("SpellEquippedItems")}
    enchants = {r["ID"]: r for r in db2("SpellItemEnchantment")}
    # what a class or a profession makes: the items its spells create (SkillLineAbility: a skill line teaches the spell)
    lines = {r["ID"]: r for r in db2("SkillLine")}
    # (1.15.14: not a recipe that takes an item the client has no more, or names as deprecated: Crystal Infused Bandage)
    sparse = {r["ID"]: r["Display_lang"] for r in db2("ItemSparse")}
    takes = {r["SpellID"]: [r[f"Reagent_{j}"] for j in range(8) if r[f"Reagent_{j}"] != "0"] for r in db2("SpellReagents")}
    made, unmade = defaultdict(set), set()
    for r in db2("SkillLineAbility"):
        for x in by_spell.get(r["Spell"], ()):
            if x["Effect"] in CONS_CREATE and x["EffectItemType"] != "0":
                if any(UNUSED_ITEM.match(sparse.get(m, "deprecated")) for m in takes.get(r["Spell"], ())):
                    unmade.add(x["EffectItemType"])
                else:
                    made[x["EffectItemType"]].add(lines.get(r["SkillLine"], {}).get("CategoryID", ""))

    # the recipes that teach what makes an item: { item: { recipe } } (1.15.15)
    recipe = {r["ID"]: r for r in db2("ItemSparse") if items.get(r["ID"], {}).get("ClassID") == "9"}
    taught = defaultdict(set)
    for r in recipe:
        for e in uses[r]:
            for s in [e["SpellID"]] + [x["EffectTriggerSpell"] for x in by_spell.get(e["SpellID"], ())]:
                for x in by_spell.get(s, ()):
                    if x["Effect"] in CONS_CREATE and x["EffectItemType"] != "0":
                        taught[x["EffectItemType"]].add(r)
    odds = {r["SpellID"]: r["ProcChance"] for r in db2("SpellAuraOptions")}

    def amount(x):
        return float(x["EffectBasePointsF"])

    def drunk(sid, depth=0):
        return any(x["Effect"] == "100" or (x["Effect"] == "64" and depth < 2 and drunk(x["EffectTriggerSpell"], depth + 1))
            for x in by_spell.get(sid, ()))

    def strikes(sid, pct):
        """What a hit sets off: { pct: the chance, hit<school>: its damage }."""
        for x in by_spell.get(sid, ()):
            if x["Effect"] == "2" and amount(x) > 0:
                school = CONS_SCHOOL.get(int(misc_of.get(sid, {}).get("SchoolMask", 0)))
                if school: return {"pct": float(pct), "hit" + school: amount(x)}
        return {}

    def stats_of(sid, given=None, depth=0, seated=False):
        """The stats a spell gives while it lasts: { key: amount } (less than 0: a brew that takes one). `given`: the
        amount its trigger hands it; `seated`: its regeneration is the eating and drinking itself (meal)."""
        out = defaultdict(float)
        for x in by_spell.get(sid, ()):
            aura, misc, n = x["EffectAura"], x["EffectMiscValue_0"], amount(x)
            if x["Effect"] == "64" and depth < 2: # (Trigger Spell)
                for k, v in stats_of(x["EffectTriggerSpell"], None, depth + 1, seated).items():
                    out[k] += v
                continue
            if x["Effect"] not in ("6", "27", "35", "65", "119", "128", "143"): # (an aura put on you, or your party)
                continue
            if aura in ("23", "227") and x["EffectTriggerSpell"] != "0" and depth < 2: # (after ten seconds: Well Fed)
                # (227 hands its own amount to the buff it triggers, whose own points are 1: SpellEffect of 1248391)
                for k, v in stats_of(x["EffectTriggerSpell"], n if aura == "227" else None, depth + 1).items():
                    out[k] += v
                continue
            if given is not None:
                n = given
            if n == 0 or (n < 0 and aura not in ("29", "34")):
                continue
            if aura == "29":
                for k in (CONS_STAT.values() if misc == "-1" else [CONS_STAT[misc]] if misc in CONS_STAT else []):
                    out[k] += n
            elif aura == "13":
                mask = int(misc)
                if mask & 126 == 126: out["sp"] += n
                elif mask == 1: out["hit"] += n # (physical damage: a hit's)
                elif mask in CONS_SCHOOL: out[CONS_SCHOOL[mask]] += n
            elif aura == "135": out["heal"] += n
            elif aura == "99": out["ap"] += n
            elif aura == "124": out["rap"] += n
            elif aura in ("290", "52"): out["crit"] += n
            elif aura == "57": out["spellcrit"] += n
            elif aura == "674": out["armor"] += n
            elif aura == "34": out["maxhp"] += n
            elif aura == "418": out["maxmana"] += n
            elif aura == "161": out["hp5"] += n
            elif aura == "85" and not seated and names.get(sid) != "Drink": out["mp5"] += n
            elif aura == "30" and misc == "356": out["fish"] += n
            elif aura == "69":
                mask = int(misc)
                if mask in CONS_SCHOOL: out["abs" + CONS_SCHOOL[mask]] += n
        for x in by_spell.get(sid, ()): # (set off by a hit: your own a burst, 1.15.15; an enemy's, what it then takes)
            if x["Effect"] == "6" and x["EffectAura"] == "42":
                out.update(strikes(x["EffectTriggerSpell"], odds.get(sid, 0)))
                for y in by_spell.get(x["EffectTriggerSpell"], ()):
                    if y["EffectAura"] == "14" and y["EffectMiscValue_0"] == "1": out["foe"] += amount(y)
        return out

    def meal(sid, seated, depth=0):
        """The health and the mana eating or drinking restores in all: a regeneration's points are per five seconds."""
        hp = mana = 0
        if seated or names.get(sid) in ("Food", "Drink", "Refreshment", "Brain Food"):
            for x in by_spell.get(sid, ()):
                if x["EffectAura"] in ("84", "85"):
                    n = amount(x) * lasts.get(sid, 0) / 5000
                    if x["EffectAura"] == "84": hp += n
                    else: mana += n
        if depth < 2:
            for x in by_spell.get(sid, ()):
                if x["Effect"] == "64":
                    a, b = meal(x["EffectTriggerSpell"], seated, depth + 1)
                    hp, mana = hp + a, mana + b
        return hp, mana

    rows = defaultdict(list)
    for it in db2("ItemSparse"):
        i, name = it["ID"], it["Display_lang"]
        kind = items.get(i)
        # (7, trade goods: an oil the client files there, 1.15.15: Lesser Wizard and Lesser Mana Oil)
        if not kind or kind["ClassID"] not in ("0", "7", "12") or UNUSED_ITEM.match(name) or re.search(r"\[(DNT|PH)\]|\bTEST\b|^UNUSED|^Runecarving Test", name):
            continue
        if it["RequiredPVPRank"] != "0":
            continue
        for e in uses[i]:
            sid = e["SpellID"]
            if e["TriggerType"] != "0" or sid in areas or not by_spell.get(sid):
                continue
            cls, sub, s, got, extra = kind["ClassID"], kind["SubclassID"], {}, [], []
            # (the potions' shared cooldown, or the game's own word for it: 1.15.14, the Frenzy, Spellblasting and Mender's
            # potions carry no cooldown category)
            potion = e["SpellCategoryID"] == "4" or (cls == "0" and sub == "1")
            heals = sum(amount(x) for x in by_spell[sid] if x["Effect"] == "10" and x["EffectMiscValue_0"] == "0")
            mana = sum(amount(x) for x in by_spell[sid] if x["Effect"] == "30" and x["EffectMiscValue_0"] == "0")
            ticks = sum(amount(x) * lasts.get(sid, 0) / (int(x["EffectAuraPeriod"]) or 1000) for x in by_spell[sid] if x["EffectAura"] == "8")
            seated = e["SpellCategoryID"] in ("11", "59") # (the food's and the drinks' shared cooldowns)
            eat, drink = meal(sid, seated)
            stats = stats_of(sid, seated=seated)
            coat = [x for x in by_spell[sid] if x["Effect"] in ("54", "360")]
            allow = int(it["AllowableClass"])
            if cls == "7" and not coat:
                continue
            if cls in ("0", "7") and coat:
                en = enchants.get(coat[0]["EffectMiscValue_0"], {})
                label = en.get("Name_lang", "")
                lure = re.match(r"Fishing Lure \+(\d+)$", label)
                if lure:
                    got.append(("lure", {"fish": float(lure.group(1))}))
                elif allow == 8:
                    # (a rogue's poison: its kind is its enchant's name without the rank, as the client names them)
                    base = re.sub(r"\s+[IVX]+$", "", label).lower()
                    if base:
                        got.append(("poison", {"rank": float(it["RequiredLevel"])}))
                        extra.append("p" + re.sub(r"[^a-z]", "", base))
                else:
                    s = defaultdict(float)
                    for j in range(3):
                        if en.get(f"Effect_{j}") == "1": # (a chance on hit: Frost and Shadow Oil, 1.15.15)
                            s.update(strikes(en[f"EffectArg_{j}"], en[f"EffectPointsMin_{j}"]))
                        elif en.get(f"Effect_{j}") == "2": # (damage a hit)
                            s["hit"] += float(en[f"EffectPointsMin_{j}"])
                        elif en.get(f"Effect_{j}") == "3": # (an equip spell: its stats)
                            for k, v in stats_of(en[f"EffectArg_{j}"]).items():
                                s[k] += v
                    if s:
                        got.append(("lure" if list(s) == ["fish"] else "weapon", s))
                        w = wields.get(sid)
                        if w and w["EquippedItemSubclass"] not in ("0", "-1"):
                            extra.append("w" + w["EquippedItemSubclass"])
                        if allow == 128: extra.append("gimbue") # (a mage's own, beside an oil)
            elif cls == "0" and (heals >= 50 or mana >= 50) and heals < 5000 and mana < 5000:
                both = {k: v for k, v in (("hp", heals), ("mana", mana)) if v}
                # (a "discolored" potion: a script, a second effect whose points are the per cent of it lost over time)
                back = [amount(x) for x in by_spell[sid] if x["Effect"] == "3" and x["EffectIndex"] == "1" and 0 < amount(x) < 100]
                if back: both["back"] = heals * back[0] / 100
                if heals: got.append(("heal" if potion else "stone", both))
                if mana: got.append(("mana" if potion else "gem", both))
            elif cls == "0" and sub == "7" and ticks:
                got.append(("bandage", {"hp": ticks}))
            elif cls == "0" and (eat or drink):
                both = {k: v for k, v in (("hp", eat), ("mana", drink)) if v}
                if stats:
                    got.append(("fed", dict(both, **stats)))
                else:
                    if eat: got.append(("food", both))
                    if drink: got.append(("drink", both))
            elif stats:
                absorbs = {k: v for k, v in stats.items() if k.startswith("abs")}
                if absorbs: got.append(("protect", absorbs))
                elif cls == "0" and sub == "3": got.append(("flask", stats))
                elif cls == "0" and sub == "2" and lasts.get(sid, 0) >= 300000: got.append(("elixir", stats))
                elif cls == "0" and sub == "4": got.append(("scroll", stats))
                elif potion or sub == "2": got.append(("boost", stats)) # (a few minutes at most)
                elif lasts.get(sid, 0) >= 300000: got.append(("buff", stats)) # (five minutes: not a moment's trick)
            if not got:
                continue
            # (what counts beside everything else, one at a time: the Blasted Lands' by their shared cooldown, a drink that
            # makes you drunk, what a hit sets off: 1.15.15)
            if got[0][0] == "buff":
                if e["SpellCategoryID"] == "103": extra.append("gblasted")
                elif drunk(sid): extra.append("gdrink")
                elif "pct" in stats: extra.append("gproc")
            # (Hyjal's flasks: aura 4's points are per cent, and the empty aura after it says of what)
            if got[0][0] == "flask" and any(x["EffectAura"] == "4" for x in by_spell[sid]):
                k = next((CONS_THERE[x["EffectAura"]] for x in by_spell[sid] if x["EffectAura"] in CONS_THERE), None)
                n = next(amount(x) for x in by_spell[sid] if x["EffectAura"] == "4")
                if k: extra.append(f"h{k}{n:g}")
            if i in CONS_KNOWN: extra.append("o")
            if made.get(i):
                # (7: a class's spells, conjured or a poison; else a profession's recipe)
                extra.append("c" if "7" in made[i] else "m")
            # (a warlock's, handed to whoever asks: made by a script no table says, 1.15.18)
            elif got[0][0] == "stone" and "Healthstone" in name: extra.append("c")
            if i in season: extra.append("z")
            if (i in unmade and not made.get(i)) or any(a <= int(i) <= b for a, b in CONS_KITS) or i in CONS_LATER or (
                    taught.get(i) and all(recipe[r]["MinFactionID"] in CONS_CLOSED for r in taught[i])): extra.append("x")
            if it["MinFactionID"] != "0": extra.append(f"r{it['MinFactionID']}.{it['MinReputation']}")
            if allow > 0 and allow & 0x5FF != 0x5FF: extra.append(f"k{allow}")
            if it["RequiredSkill"] != "0":
                # (the skill you see: the client keys First Aid's items by its classic child line)
                line = lines.get(it["RequiredSkill"], {}).get("ParentSkillLineID", "0")
                extra.append(f"s{line if line != '0' else it['RequiredSkill']}.{it['RequiredSkillRank']}")
            for purpose, st in got:
                said = ",".join(f"{k}={round(v, 1):g}" for k, v in sorted(st.items()))
                rows[purpose].append((int(it["RequiredLevel"]), int(i), said, " ".join(extra)))
            break
    body, total = "", 0
    for p in CONS_ORDER:
        total += len(rows[p])
    body += f"-- {total} uses of {len({r[1] for p in rows for r in rows[p]})} items: \"item:level:what it gives:who and what for\", a line a purpose, by the level needed\n"
    body += "CN.DATA = {\n"
    for p in CONS_ORDER:
        line, out = "", []
        for lvl, i, said, extra in sorted(rows[p]):
            bit = f"{i}:{lvl}:{said}:{extra.replace(' ', '/')}"
            if len(line) + len(bit) > 104:
                out.append(line.rstrip()); line = ""
            line += bit + " "
        out.append(line.rstrip())
        body += f"\t{{ \"{p}\", \"" + " \"\n\t\t.. \"".join(out) + "\" },\n"
    body += "}\n"
    rel = "Providers/Consumables.lua"
    old = read(rel)
    write(rel, old, block(old, "consumables", body), check)
    print("  " + ", ".join(f"{len(rows[p])} {p}" for p in CONS_ORDER))

# ----------------------------------------------------------------------------------------------------------------------
# Craftsman's Writs: the item each asks for, and the craft that makes it (1.16.8)
# ----------------------------------------------------------------------------------------------------------------------

WRIT = "Craftsman's Writ: " # (Forever's; the Argent Dawn's old ones are "Craftsman's Writ - ...")

def writs(check):
    # A Writ names what it asks for ("Craftsman's Writ: Catseye Draught") and starts its quest (ItemSparse.StartQuestID).
    # The item is the one of that name a profession's spell makes (SpellEffect's Create Item, SkillLineAbility); of two
    # named alike, the first one made. A few Writs spell it another way ("Elixir of Ogre's Strength"): the closest name.
    import difflib
    items = db2("ItemSparse")
    lines_by = {r["ID"]: r["DisplayName_lang"] for r in db2("SkillLine")}
    taught = {}
    for r in db2("SkillLineAbility"):
        taught.setdefault(r["Spell"], r["SkillLine"])
    makes = {}
    for r in db2("SpellEffect"):
        if r["Effect"] in CONS_CREATE and taught.get(r["SpellID"]) in VENDORMAT_LINES:
            makes.setdefault(int(r["EffectItemType"]), set()).add(int(r["SpellID"]))
    def plain(n):
        return re.sub(r"[^a-z0-9 ]", "", n.lower().replace("'s", ""))
    by = {}
    for it in items:
        if int(it["ID"]) in makes:
            by.setdefault(plain(it["Display_lang"]), []).append(int(it["ID"]))
    out, close = [], []
    for it in items:
        name = it["Display_lang"]
        if not name.startswith(WRIT) or it["StartQuestID"] == "0":
            continue
        want = plain(name[len(WRIT):])
        if want not in by:
            near = difflib.get_close_matches(want, by, 2, 0.88)
            if not near:
                raise SystemExit(f"{name}: no crafted item is named like that")
            close.append(f"{name[len(WRIT):]} = {near[0]}")
            want = near[0]
        item = min(by[want])
        spell = min(makes[item])
        out.append((int(it["RequiredLevel"]), int(taught[str(spell)]), int(it["ID"]), int(it["StartQuestID"]), item, spell))
    if len(out) < 100:
        raise SystemExit(f"only {len(out)} Writs read")
    out.sort()
    body = f"-- {len(out)} Writs; { '{' } Writ, its quest, the item it asks for, the spell making that, its skill line, level {'}'}, by level\n"
    body += "WR.DATA = {\n" + "".join(f"\t{{ {w}, {q}, {i}, {sp}, {line}, {lv} }},\n" for lv, line, w, q, i, sp in out) + "}\n"
    rel = "Providers/Writs.lua"
    old = read(rel)
    write(rel, old, block(old, "writs", body), check)
    print(f"  {len(out)} Writs; spelt another way: {', '.join(close) or 'none'}; {', '.join(sorted({lines_by[str(o[1])] for o in out}))}")

# ----------------------------------------------------------------------------------------------------------------------
# Camp features: each one's item, the spell placing it (its text says what it gives), its recipe and blueprint (1.16.11)
# ----------------------------------------------------------------------------------------------------------------------

def camps(check):
    # A camp feature is an item whose use is a spell sharing the camping cooldown ("All camping features share a cooldown"),
    # made by a profession's spell; a blueprint is the recipe item teaching that. The tier is the place spell's subtext, the
    # skill the blueprint's RequiredSkillRank (without one, a trainer's: 20). The campfires' kits need no fire: by name.
    sparse = {r["ID"]: r for r in db2("ItemSparse")}
    spell = {r["ID"]: r for r in db2("Spell")}
    effects = {r["ID"]: r for r in db2("ItemEffect")}
    lines = {r["ID"]: r for r in db2("SkillLine")}
    taught = {r["Spell"]: r["SkillLine"] for r in db2("SkillLineAbility")}
    by_spell = {}
    for r in db2("SpellEffect"):
        by_spell.setdefault(r["SpellID"], []).append(r)
    uses = {}
    for r in db2("ItemXItemEffect"):
        if r["ItemEffectID"] in effects:
            uses.setdefault(r["ItemID"], []).append(effects[r["ItemEffectID"]]["SpellID"])
    makes = {}
    for sid, rows in by_spell.items():
        for r in rows:
            if r["Effect"] in CONS_CREATE and sid in taught:
                makes.setdefault(r["EffectItemType"], []).append(sid)
    teaches = {}
    for i, sids in uses.items():
        for sid in sids:
            for t in [sid] + [r["EffectTriggerSpell"] for r in by_spell.get(sid, ())]:
                teaches.setdefault(t, i)
    out = []
    for i, sids in uses.items():
        name = sparse.get(i, {}).get("Display_lang", "")
        kit = re.match(r"(\w+ Campfire) Kit$", name)
        for sid in sids:
            text = spell.get(sid, {}).get("Description_lang", "")
            if i not in makes or not (kit or "camping features share a cooldown" in text):
                continue
            craft = makes[i][0]
            bp = teaches.get(craft)
            if bp and not sparse.get(bp, {}).get("Display_lang", "").startswith("Blueprint"):
                bp = None
            line = taught[craft]
            parent = lines[line].get("ParentSkillLineID", "0")
            tier = re.sub(r"\D", "", spell[sid].get("NameSubtext_lang", "")) or "0"
            rank = int(sparse[bp]["RequiredSkillRank"]) if bp else (1 if kit else 20)
            out.append((lines[line]["DisplayName_lang"], int(tier), rank, kit.group(1) if kit else name, int(i), int(sid), int(craft), int(bp or 0), int(parent if parent != "0" else line)))
            break
    out.sort()
    if len(out) != 39:
        raise SystemExit(f"{len(out)} camp features read, not the 39 known: a new one needs its words in Providers/Camping.lua")
    body = f"-- {len(out)} features: {{ name, item, the spell placing it, its recipe, its blueprint (0: a trainer's), skill line, skill, tier }}\n"
    body += "local FEATURES = {\n" + "".join(
        f'\t{{ "{n}", {i}, {sid}, {cr}, {bp}, {ln}, {rk}, {t} }}, -- {pn}\n' for pn, t, rk, n, i, sid, cr, bp, ln in out) + "}\n"
    rel = "Providers/Camping.lua"
    old = read(rel)
    write(rel, old, block(old, "camps", body), check)
    print(f"  {len(out)} camp features, {sum(1 for o in out if o[7])} with a blueprint")

# ----------------------------------------------------------------------------------------------------------------------
# Items by what using (or wearing) them does: walk on water, turn invisible, teleport, cure poison... (1.16.12)
# ----------------------------------------------------------------------------------------------------------------------

USE_AURA = {"104": "waterwalk", "82": "waterbreath", "58": "swim", "105": "slowfall", "31": "run", "18": "invisible", "16": "invisible",
    "17": "seestealth", "19": "seeinvisible", "44": "track", "45": "track", "56": "disguise", "36": "disguise", "74": "reflect", "39": "immune",
    "12": "stun", "26": "root", "7": "fear"}
USE_FREE = {"12": "freestun", "7": "freesnare", "11": "freesnare", "5": "freefear", "1": "freecharm", "17": "freepolymorph"} # (aura 77's mechanics)
USE_DISPEL = {"1": ["curemagic"], "2": ["curecurse"], "3": ["curedisease"], "4": ["curepoison"],
    "7": ["curemagic", "curecurse", "curedisease", "curepoison"]}
USE_ORDER = ["waterwalk", "waterbreath", "swim", "slowfall", "run", "teleport", "invisible", "seestealth", "seeinvisible", "track", "disguise",
    "revive", "unlock", "stun", "root", "fear", "freestun", "freesnare", "freefear", "freecharm", "freepolymorph", "immune", "reflect",
    "curepoison", "curedisease", "curecurse", "curemagic", "curebleed"]
USE_FOE, USE_SELF = ("stun", "root", "fear"), ("disguise", "invisible", "run", "swim", "immune")
# (a towelette wipes slime off; the Mirage Mirror hides you in deserts only; a cocoon holds you 8 seconds)
USE_NOT = ("5951", "277844", "276895")
# what a script does, no effect saying so: read off the item's own text (or, Noggenfogger's, the spells of its name)
USE_MORE = {"8529": ["disguise", "slowfall"], "18986": ["teleport"], "260819": ["teleport"], "260821": ["teleport"], "260823": ["teleport"],
    "17191": ["teleport"], "10720": ["root"], "18645": ["seestealth", "seeinvisible"], "16892": ["revive"], "16893": ["revive"], "16895": ["revive"],
    "16896": ["revive"], "5232": ["revive"]}
# quest items you keep and use wherever you are
USE_KEPT = ("18258", "5462", "17191")

def uses(check):
    # What an item's use (ItemEffect TriggerType 0) or wearing it (1) does: its spell's effects and auras, those it triggers
    # too. Left out: quest items (class 12), recipes and books that teach, what works in some areas only, mounts, and
    # items named as unused or tests.
    from collections import defaultdict
    items = {r["ID"]: r for r in db2("Item")}
    season = {r["ID"] for r in db2("ItemSparse", ERA_BUILD) if int(r["ID"]) > 100000}
    effects, has = {r["ID"]: r for r in db2("ItemEffect")}, defaultdict(list)
    for r in db2("ItemXItemEffect"):
        if r["ItemEffectID"] in effects:
            has[r["ItemID"]].append(effects[r["ItemEffectID"]])
    by_spell = defaultdict(list)
    for r in db2("SpellEffect"):
        by_spell[r["SpellID"]].append(r)
    lengths = {r["ID"]: int(r["Duration"]) for r in db2("SpellDuration")}
    misc_of = {r["SpellID"]: r for r in db2("SpellMisc")}
    areas = {s for s, r in misc_of.items() if int(r["Attributes_3"]) & 0x800} | {
        r["SpellID"] for r in db2("SpellCastingRequirements") if r["RequiredAreasID"] != "0"}
    made = {x["EffectItemType"] for r in db2("SkillLineAbility") for x in by_spell.get(r["Spell"], ()) if x["Effect"] in CONS_CREATE}
    rows, seen = defaultdict(list), set()
    for it in db2("ItemSparse"):
        i, name = it["ID"], it["Display_lang"]
        kind = items.get(i)
        if not kind or kind["ClassID"] == "9" or (kind["ClassID"] == "12" and i not in USE_KEPT) or UNUSED_ITEM.match(name) or i in USE_NOT or re.search(
                r"\[(DNT|PH)\]|\b[Tt]est\b|\bTEST\b|^UNUSED|^OLD|^Dep[tr]e[ck]ated|^Runecarving|^Grimoire|^Manual\b|\(Mount\)", name):
            continue
        got = {k: (0, 0, False) for k in USE_MORE.get(i, ())}
        for e in has[i]:
            if e["TriggerType"] not in ("0", "1") or e["SpellID"] in areas:
                continue
            todo, done = [(e["SpellID"], 0)], set()
            while todo:
                sid, depth = todo.pop()
                if sid in done: continue
                done.add(sid)
                lasts = max(0, lengths.get(misc_of.get(sid, {}).get("DurationIndex"), 0)) // 1000
                if any(x["EffectAura"] == "78" for x in by_spell[sid]): break # (a mount)
                for x in by_spell[sid]:
                    n, on, keys = float(x["EffectBasePointsF"]), x["ImplicitTarget_0"], []
                    if x["Effect"] in ("6", "27", "35", "65", "119", "128", "143"):
                        k = USE_AURA.get(x["EffectAura"])
                        if k in ("run", "swim") and n <= 0 or k == "immune" and int(x["EffectMiscValue_0"]) & 127 not in (1, 126, 127): k = None
                        if k in USE_FOE and on == "1" or k in USE_SELF and on not in ("1", "0", "57") and (k, on) != ("run", "22"): k = None # (57: a friend, Hallowed Wands; 22: those near you)
                        if k == "seeinvisible" and x["EffectMiscValue_0"] != "0": k = None # (another kind: a totem quest's spirits)
                        if k == "disguise" and any(y["EffectAura"] == "12" and y["ImplicitTarget_0"] == "1" for y in by_spell[sid]): k = None # (a cocoon)
                        if k: keys = [k]
                        if x["EffectAura"] == "77": keys = [USE_FREE[x["EffectMiscValue_0"]]] if x["EffectMiscValue_0"] in USE_FREE else []
                    elif x["Effect"] == "38": keys = USE_DISPEL.get(x["EffectMiscValue_0"], [])
                    elif x["Effect"] == "108": keys = {"15": ["curebleed"], "17": ["freepolymorph"]}.get(x["EffectMiscValue_0"], [])
                    elif x["Effect"] in ("5", "252"): keys = ["teleport"]
                    elif x["Effect"] in ("18", "113"): keys = ["revive"]
                    elif x["Effect"] == "33" and x["EffectMiscValue_0"] in ("1", "16"): keys = ["unlock"]
                    for k in keys:
                        got.setdefault(k, (lasts, n if k in ("run", "swim") else 0, e["TriggerType"] == "1"))
                    if x["EffectTriggerSpell"] != "0" and depth < 2:
                        todo.append((x["EffectTriggerSpell"], depth + 1))
        # (a hearthstone's spell breaks what holds you while it's cast: a way home, not out of a stun)
        if "teleport" in got: got = {k: v for k, v in got.items() if not k.startswith("free")}
        allow = int(it["AllowableClass"])
        for k, (lasts, n, worn) in got.items():
            if worn and k in USE_FOE: continue
            extra = []
            if worn: extra.append("w")
            elif lasts: extra.append(f"d{lasts}")
            if n: extra.append(f"n{n:g}")
            if "Soulstone" in name: extra.append("c") # (a warlock's)
            elif i in made: extra.append("m")
            if i in season: extra.append("z")
            if it["RequiredSkill"] != "0": extra.append(f"s{it['RequiredSkill']}.{it['RequiredSkillRank']}")
            if allow > 0 and allow & 0x5FF != 0x5FF: extra.append(f"k{allow}")
            # (the client marks no side on these: their names do)
            if re.search(r"Alliance|Stormpike|Highlander's|Marshal's|Knight-|Lieutenant Commander's", name): extra.append("a")
            elif re.search(r"Horde|Frostwolf|Defiler's|Blood Guard's|^General's|Champion's|Warlord's", name): extra.append("h")
            rows[k].append((int(i), int(it["RequiredLevel"]), "/".join(extra), name))
            seen.add(i)
    if set(rows) != set(USE_ORDER):
        raise SystemExit("item uses: " + str(set(rows) ^ set(USE_ORDER)))
    if "--names" in sys.argv:
        for k in USE_ORDER: print(k, "; ".join(f"{n}({i}:{x})" for i, _, x, n in sorted(rows[k])))
    body = "-- %d items: item:level:extra (w: while worn; d: lasts, s; n: per cent; m: crafted; c: conjured; z: another season's; s: skill.rank; k: classes; a, h: a side's)\n" % len(seen)
    body += "IU.DATA = {\n"
    for k in USE_ORDER:
        body += f'\t{{ "{k}", ' + '\n\t\t.. '.join(f'"{x} "' for x in textwrap.wrap(" ".join(f"{i}:{lv}:{x}" for i, lv, x, _ in sorted(rows[k])), 105)) + " },\n"
    body += "}\n"
    rel = "Providers/ItemUses.lua"
    old = read(rel)
    write(rel, old, block(old, "uses", body), check)
    print(f"  {len(seen)} items, {len(rows)} things they do")

# ----------------------------------------------------------------------------------------------------------------------
# Rotations: the ids of the spells the hand-written lists name (1.16.16)
# ----------------------------------------------------------------------------------------------------------------------

CLASS_MASK = dict(WARRIOR=1, PALADIN=2, HUNTER=4, ROGUE=8, PRIEST=16, SHAMAN=64, MAGE=128, WARLOCK=256, DRUID=1024)
ROT_NAMED = {"Shadow Trance": 17941, "Clearcasting": 16870} # (procs no line of the class's has: by their ids)

def rotations(check):
    # RO.LISTS is read from the Lua file: a step's spell, and the one a condition names ("at 3 Heating Up"). A spell's ids
    # are its class's (SkillLineAbility: its mask, or none in a line of the class's), and its talent's, by rank: the talent's first of a rank, then the
    # lowest; one without the cooldown others of its rank have is what they set off. A name the class doesn't have fails.
    rel = "Providers/Rotations.lua"
    old = read(rel)
    text = old[old.index("RO.LISTS = {"):old.index("-- generated: tests/gen_data.py rotations")]
    want, klass = {}, None
    for m in re.finditer(r'class = "(\w+)"|"([A-Z][^"]*)"', text):
        if m.group(1):
            klass = m.group(1)
            continue
        step, *conds = m.group(2).split("|")
        for n in [step] + [c.group(1) for c in (re.match(r"[a-z]+ (?:\d+ )?([A-Z].*)$", x) for x in conds) if c]:
            if want.setdefault(n, klass) != klass:
                raise SystemExit(f"{n}: two classes' lists name it")
    by, sub, lines, books, cd, talent = {}, {}, {}, {}, set(), set()
    for r in db2("SpellName"):
        if r["Name_lang"] in want:
            by.setdefault(r["Name_lang"], []).append(int(r["ID"]))
    named = {i for ids in by.values() for i in ids}
    for r in db2("Spell"):
        if int(r["ID"]) in named:
            sub[int(r["ID"])] = r["NameSubtext_lang"]
    for r in db2("SkillLineAbility"):
        lines.setdefault(int(r["Spell"]), []).append((r["SkillLine"], int(r["ClassMask"])))
        for k, m in CLASS_MASK.items():
            if int(r["ClassMask"]) & m:
                books.setdefault(k, set()).add(r["SkillLine"])
    for r in db2("SpellCooldowns"):
        if int(r["RecoveryTime"]) or int(r["CategoryRecoveryTime"]):
            cd.add(int(r["SpellID"]))
    for r in db2("TraitDefinition"):
        talent.update((int(r["SpellID"]), int(r["VisibleSpellID"])))
    out = []
    for n, klass in sorted(want.items()):
        if n in ROT_NAMED:
            out.append((n, [ROT_NAMED[n]], False))
            continue
        def its(i, mask=CLASS_MASK[klass], book=books[klass]):
            return i in talent or any(m & mask or (m == 0 and ln in book) for ln, m in lines.get(i, ()))
        own = [i for i in by.get(n, ()) if its(i)]
        single = [i for i in own if i in talent and not sub[i].startswith("Rank ")] # (a talent of one rank: that alone)
        own = single or [i for i in own if sub[i].startswith("Rank ")] or own
        if not own:
            raise SystemExit(f"{n}: no spell of the {klass.lower()}'s is named that in {BUILD}")
        rank = {i: int(re.sub(r"\D", "", sub[i]) or 0) for i in own}
        own = [i for i in own if i in talent or i in cd or not any(j in cd and rank[j] == rank[i] for j in own)]
        own.sort(key=lambda i: (rank[i], i not in talent, i))
        out.append((n, own, any(i in talent for i in own)))
    body = f"-- {len(out)} spells: each one's ids by rank, the likeliest of a rank first; t: a talent\n"
    body += "RO.SPELLS = {\n" + "".join(f'\t["{n}"] = "{" ".join(map(str, ids))}{" t" if t else ""}",\n' for n, ids, t in out) + "}\n"
    write(rel, old, block(old, "rotations", body), check)
    print(f"  {len(out)} spells the rotations name, {sum(1 for o in out if o[2])} talents")

STEPS = {"flights": flights, "instances": instances, "fishing": fishing, "cookingfires": cookingfires, "music": music, "cvars": cvars,
    "shorthand": shorthand, "legacy": legacy, "biomes": biomes,
    "locks": locks, "vendormats": vendormats, "consumables": consumables, "writs": writs, "camps": camps, "uses": uses,
    "rotations": rotations}

def main(args):
    check = "--check" in args
    names = [a for a in args if not a.startswith("--")] or ["all"]
    for n in (list(STEPS) if names == ["all"] else names):
        if n not in STEPS:
            raise SystemExit(__doc__)
        print(n)
        STEPS[n](check)
    if FAILS:
        sys.exit(1)

if __name__ == "__main__":
    main(sys.argv[1:])
