"""LOCAL ONLY, never in CI: Terminal's integrations against the addons really installed on this computer.

  python tests/real_addons.py                 the AddOns folder this checkout stands in (its parent folder)
  python tests/real_addons.py <AddOns folder>
  ... --verbose                               each file that didn't load here, and why

The smoke tests check each integration against a small copy of its addon's shape written by hand; they can't tell that a
new version of the addon has another one. This loads the installed addons themselves (QuestieDB, OneForAll, AtlasLoot with
its loot modules, Attune, What's Training), runs Terminal's own set-up on them as at login (Providers/Integrations/), and
prints what each part got: its rows, and every "not as expected". Exit code 1 when a part of an installed addon is broken.

It only reads the AddOns folder: nothing is written there, and nothing of another addon's is copied into the repository or
kept. An addon that isn't installed is said and left out; so is a file of an addon that only this harness can't run (it
draws a window, say): "didn't load here" lines, which don't count as broken by themselves.

The Lua half is tests/real_addons.lua; the game's API is tests/smoke.lua's stand-in, as for the smoke tests."""
import base64
import os
import re
import sys
import time
import zlib

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _env  # noqa: E402

# the addons, in the order the game would load them; the ones loaded only when asked for are found by their TOC
ADDONS = ["QuestieDB", "OneForAll", "AtlasLootClassic", "Attune", "WhatsTraining"]


def read(path):
    with open(path, encoding="utf-8-sig", errors="replace") as f:
        return f.read()


def toc_path(folder, addon):
    for name in (addon + "_Forever.toc", addon + "_Camelot.toc", addon + ".toc"):
        p = os.path.join(folder, addon, name)
        if os.path.exists(p):
            return p
    return None


def toc(folder, addon):
    """An addon's metadata and its Lua files in order (its .xml files' too), as WoW Forever's client loads them."""
    meta, files = {}, []
    here = os.path.join(folder, addon)

    def add(path):
        if path.lower().endswith(".lua"):
            files.append(path)
        elif path.lower().endswith(".xml") and os.path.exists(path):
            text = re.sub(r"<!--.*?-->", "", read(path), flags=re.S)
            for m in re.finditer(r'<(?:Script|Include)\s+file\s*=\s*"([^"]+)"', text):
                add(os.path.normpath(os.path.join(os.path.dirname(path), m[1].replace("\\", "/"))))

    for line in read(toc_path(folder, addon)).splitlines():
        line = line.strip()
        # (what's only for another game or another language isn't loaded)
        game = re.search(r"\[AllowLoadGameType ([^\]]+)\]", line)
        lang = re.search(r"\[AllowLoadTextLocale ([^\]]+)\]", line)
        if (game and "camelot" not in game[1]) or (lang and "enUS" not in lang[1]):
            continue
        line = re.sub(r"\s*\[(?:Allow|Exclude)Load[^\]]*\]", "", line)
        m = re.match(r"##\s*([^:]+?)\s*:\s*(.*)$", line)
        if m:
            meta[m[1]] = m[2]
        elif line and not line.startswith("#"):
            line = line.replace("[Game]", "Camelot").replace("[Family]", "Classic").replace("[TextLocale]", "enUS")
            add(os.path.normpath(os.path.join(here, line.replace("\\", "/"))))
    return meta, files


def inflate(text):
    """C_EncodingUtil.DecompressString, on base64 text in and out (the Lua half's DecodeBase64 leaves it as it is)."""
    data = base64.b64decode(text)
    for bits in (15, -15, 31):
        try:
            return base64.b64encode(zlib.decompress(data, bits)).decode()
        except zlib.error:
            pass
    raise ValueError("not deflated data")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    folder = os.path.abspath(args[0]) if args else os.path.dirname(_env.REPO)
    here = [a for a in ADDONS if toc_path(folder, a)] if os.path.isdir(folder) else []
    print("AddOns folder: " + folder)
    for a in ADDONS:
        if a not in here:
            print("  %s isn't installed there: its integration isn't checked" % a)
    if not here:
        print("Nothing to check. (This test is for a computer with the addons installed: "
              "python tests/real_addons.py <AddOns folder>)")
        return 0
    repo = _env.enter()
    from lupa import lua51

    # (the addons' texts pass through byte for byte)
    rt = lua51.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    G = rt.globals()
    G.SMOKE_EXTRAS_ONLY = True
    G.SMOKE_LEAKS_OK = True
    G.SMOKE_FIRST = rt.table_from([])
    G.SMOKE_EXTRA = rt.table_from([os.path.join(repo, "tests", "real_addons.lua").replace("\\", "/")])
    # every folder with a TOC the game would list (AtlasLoot's modules are looked for among them)
    names = sorted(n for n in os.listdir(folder) if n != "Terminal" and toc_path(folder, n))
    listed = {}

    def meta(addon, key):
        if addon not in names:
            return None
        if addon not in listed:
            listed[addon] = toc(folder, addon)
        return listed[addon][0].get(key)

    def files(addon):
        meta(addon, "Version")
        return rt.table_from([f.replace("\\", "/") for f in listed[addon][1]])

    G.REAL = rt.table_from({
        "folder": folder.replace("\\", "/"), "addons": rt.table_from(here), "names": rt.table_from(names),
        "meta": meta, "files": files, "inflate": inflate, "clock": lambda: time.perf_counter() * 1000,
        "read": lambda p: read(p) if os.path.exists(p) else None, "say": lambda s: print(s, flush=True), "verbose": "--verbose" in sys.argv,
    })
    # (the smoke tests' own lines aren't shown, unless the check stops)
    said = []
    G.io.write = lambda *a: said.append("".join(str(x) for x in a))
    rt.execute(read(os.path.join(repo, "tests", "smoke.lua")))
    broken = G.REAL.broken
    if broken is None:
        print("\n".join("  " + s for s in "".join(said).splitlines() if "FAIL" in s))
        print("BROKEN: the check itself stopped before its end (above)")
        return 1
    print("BROKEN: %d part(s), above" % broken if broken else "EVERY PART OF WHAT'S INSTALLED IS AS EXPECTED")
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main())
