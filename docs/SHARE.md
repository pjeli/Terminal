# Terminal: Share — the share shell (`.share`; `.ssh` is its alias)

Terminal: Share is an addon of its own (folder `Terminal_Share`, packaged beside Terminal like Terminal Extras).
Leave it off in the AddOn list and none of this runs: no addon-message prefix is registered and no message is
read. On, friends who run it and are in a group together see each other's bags in their searches: "linen cloth"
lists what you carry, what your alts hold, and what your friends carry ("Linen Cloth x35: Bob 20, Ann 15").

Nothing a friend sends is ever saved: it lives in memory for the session and is gone on logout or /reload.

Friends share in groups (0.59.0): each group has a code of its own, the name you call it, and what you share in it
(five at most). Groups have codes only (0.69.5, the player: "Codes Only for the WoW Forever release"):
Terminal makes a group's code and hands it to a friend by invite once they say yes. Friends in a group with the same
code see each other, and each sees from you what you share in the groups you have in common, together (`.share raid all` and `.share default limited`: a raid friend sees everything, a friend
in both too, a friend only in default your mats and consumables). Who can talk to you is the same whatever the groups.

## Who can talk to you

A message is read only when its sender is one of:

- a character on your friend list,
- a member of your guild,
- the character a Battle.net friend is playing (World of Warcraft, this game's version) on your own realm, either
  faction (0.60.1: a realm is a ruleset on Forever, PvE beside PvP, and sharing never crosses one). The realm is
  the realm name Battle.net gives (canonical, as yours) while the game names yours, else the server in its GUID
  ("Player-4619-...") against yours (since WoW Forever's November 20, 2026 hotfix the game names no realm of yours:
  the GUID's server decides, 1.8.4); a character with neither is not heard. Battle.net's realm id isn't used: 0.60.1 tried it first and a friend
  on the same realm stopped connecting (not GetRealmID()'s numbering). `.share debug` lists the Battle.net characters
  on your realm and those left out for another. One already connected from another realm is dropped at the next check (within a minute).

Anything from anyone else is ignored without a reply. The sender is the server's word, never the message's:
a whisper's sender, the guild channel (only members are on it), a Battle.net message's game account. Party,
raid, instance and channel messages are never read. Your own guild message, heard back, is ignored.

## Codes

(The command was `.ssh` until 0.58.14: a nod to secure shell, but `.share` says what it does to a WoW player; `.ssh`
still works.)

Until 0.69 each side typed the same password (`.share password <words>`, `.share join <group> <words>`), made into a
key with 1,000 rounds of SHA-256. Every hello carries marks made from the key, so anyone in your guild could take one
home and guess passwords against it, a few million guesses a second on a graphics card. Typed passwords are gone: a
group's secret is a code Terminal makes, 120 random bits, which nobody can guess, offline or online.

| | |
|---|---|
| `.share invite <name> [group]` | invite a friend, guild member or Battle.net friend who's online (Tab lists them). In no group yet, it makes `default` with a code; a group named that you don't have, it makes. Several groups and none named: it asks which |
| `.share accept [name]` / `.share decline [name]` | answer an invite (the only one waiting needs no name). The empty prompt suggests `.share accept <name>` while one waits; the badge shows it |
| `.share join [group] <code>` | a code a friend gave you, typed or pasted: small letters, spaces, O for 0 and I or L for 1 all read, and a typo (one character wrong, two swapped) is said. No group named: `default` (`default-2` when you have another default). Words that aren't a code: refused, said how to get one |
| `.share code [group]` | the group's code in the copy box (Ctrl+C), for a friend out of reach of an invite |
| `.share kick`, `.share newcode` | none (said how to start over instead): a group has no owner, so anyone in it could use one on anyone. To leave someone out, start over with the friends you trust: `.share new <group>`, invite each of them, and everyone `.share leave`s the old group (the player: "consider this a rare case and probably better to just force users to start over with a trust set") |
| `.share new <group>` | a group with a code, to invite friends to |
| `.share rename <group> <new name>` | what you call a group: yours alone (friends in it keep their own name for it), its code, what it shares and who's in it kept (`E:Rename`) |
| `.share password ...` | refused, saying how to share now (the line is still never kept: it may hold an old password) |

- A code is "TS1-" and 25 characters of Crockford's base 32, the last a check (`SSH.CodeFromBytes`, `SSH.ReadCode`). A
  group's key is HMAC("Terminal.ssh.code.1", code) (`SSH.KeyOfCode`), whatever each friend calls the group: names are
  your own (an invite to "default" when you have one with others comes in as "default-2"; `.share rename`).
- Codes come from a pool of randomness, not from `math.random` alone (`SSH.MakeCode`): SHA-256 over the time each frame
  starts, to a fraction of a microsecond, for the first 600 frames after login and 120 after each code, with the cursor,
  the clocks, memory in use and `math.random` each time it's mixed, and the moment the code is asked for.
- Each group's code and key are remembered in Terminal: Share's own saved variables (`TerminalShareDB.groups[name] =
  { key = hex, mode, kdf = "code1", code }`). At login they're used again by themselves a few seconds in (friends and
  guild read first: `SSH.LOGIN_WAIT`) and everyone is said hello to, once for all of them. A group remembered without a
  code (a typed password's, 0.69 and before, or older still) is forgotten at login, said once with how to make it again
  (`.share invite <name> [group]`). Anyone with your WTF folder could connect as you with them, the same as having the
  codes.
- A line starting `.share join`, `.share pass` or `.share pw` is never written to the history, a tab, `.missed` or
  anywhere else saved (`ns.SecretLine`, in Terminal itself so it holds whether Share is loaded or not). Any `.` line
  whose second word is `password`, `pass` or `pw` counts: the command search finds `.share` by a shortened or misspelt
  name too (`.shar pw ...`). The code is shown as `*`s while it's typed, the group's name shown (`.share join <code>`,
  no group: all of it as `*`s; `ns.MaskSecret`: the prompt draws it so; in the game's typing mode the box is the game's
  password box). The debug traces write it as `*`s, a click among the `*`s never lands inside a letter. Nothing is
  offered to complete its words (Enter runs what's typed).
- `.share leave <group>` forgets one group (and says goodbye to those you had only it with; the others are told, `5L`,
  and sent what you share with them now); `.share off` forgets every group, says goodbye to every friend and drops
  what they sent.

What you share is saved per group (and `.share <mode>` for all of them and groups joined later:
`TerminalShareDB.mode`; Terminal's `db.sshShare` until 0.58.16), so a /reload never shares more than you chose.

## Invites

- Messages (whispers or Battle.net game data; the guild channel still carries hellos only):

```
A -> B   5N id,group        an invite (nothing secret: the group's name as A calls it)
B -> A   5J id              yes                          B -> A   5X id   no thanks
A -> B   5G id,c:<code>     the code (only a code: a key sent bare, "k:<hex>", as an earlier build did, isn't taken)
```

- The code goes only to the character the invite went to (the server's word for who said yes), only after their yes,
  within 10 minutes (`INVITE_KEEP`). A code is taken only from who you said yes to, for that invite; no code
  pushed to a group is taken (there's no such message: an earlier build's "W" is ignored). The same person's invite again within a minute isn't said again, nor within ten of your no thanks
  (`INVITE_NO_GAP`; it still waits for a yes). `.share settings invites off`: none are taken, and the sender isn't told.
  Making, joining or inviting to a group says what you share there, by the name it has here, and how to change it
  (`SSH.SharedLine`). One unanswered is
  said when it runs out ("they may need a newer Terminal": 0.69 speaks protocol 4 and ignores them). A group with no
  code (the tests' keys) isn't invited to.
- A goodbye heard during a handshake leaves the handshake going (it was for the connection before it).
- What's left: whoever has a code can pass it on or invite anyone (a group has no owner), so leaving someone out is
  starting over with a new group; the code sits in your WTF folder as the key does; a code pasted into a public channel
  is anyone's there.

## Connecting (mutual challenge-response)

Messages use the addon prefix `TermSSH`; each starts with the protocol version and a letter. The version is `5`
(codes only and invites; `4`, 0.59.0: groups, their marks made from their keys; `2`, 0.58.16: delta updates, 150-piece
snapshots, sessions); a hello in another version gets a line in chat, once ("<name> runs another version of Terminal:
Share"), and no answer: a friend still on 0.69 is told to update rather than left at "no answer".

```
A -> B   5H nA,idA,sA,marks          hello (sA: A's session, 4 hex characters made at login; marks: A's groups)
B -> A   5C nA,nB,idB,sB,common      challenge: B's nonce, the marks of the groups they have in common
A -> B   5A nA,nB,mark:macI.mark:...  A proves it holds each group's key: macI = HMAC(Kg, "I|nA|nB|idA|idB")
B -> A   5K nA,nB,mark:macR....       B checks each, then proves those that passed: macR = HMAC(Kg, "R|nA|nB|idA|idB")
```

- A group's mark (0.59.0, the player: "hide the group name") is 8 hex characters of HMAC(Kg, "M|session|claim"): made
  from the group's key, so only who has the key can make it or tell which group it is; another every session, so a
  guildmate can't tell your groups apart or follow one from one login to the next. A group's name is never sent. B
  finds its groups in A's hello by making its own marks for A's session and name (`E:MarksOf`, kept per session).
  Five groups' proofs fit one message (246 characters with long names).
- Another code for a group makes another mark: the group isn't in common, so the hello gets no answer ("no
  answer"; the other side lists "<name> wants to connect: no group in common"). No proof is ever sent to someone without
  the key. A proof that fails all the same is said ("<name>'s code for raid doesn't match yours"). No group proven
  on the way you send to a friend by: they're dropped.

- Nonces are 16 hex characters (SHA-256 of the time, a counter, `math.random`). Proofs are 32 hex characters
  (128 bits of the HMAC).
- `idA`/`idB` ("claims") are the characters as `name@realm`, lowercase, the name's words joined by `-`
  ("Plamen Warr" -> `plamen-warr@classicbetapvp`). A claim is accepted only when it names the character the
  server says sent it (`SSH.ClaimIs`: the sender is `name-realm`, or `name` and the realm is yours, spaces and `-`
  alike). Because
  both proofs name both characters, a third character can't pass one friend's proof on to another (a relay:
  Ann's proof to Mal names Ann and Mal; Bob wants one naming Mal and Bob).
- On Forever, Battle.net gives the character's full name with its surname ("Girl Bird", realm "ClassicBetaPvP") and
  its GUID (`playerGuid`, "Player-4619-..."), as does the guild roster (seen in game, 0.59.3): a claim over Battle.net is
  then that name exactly ("girl-bird@classicbetapvp"), nothing added. In case Battle.net gives a first name only
  ("Bob"), a claim over it may add the surname ("bob-warr@realm"), and that surname is checked (0.59.1): when your friend list or guild roster knows a character of that name and Battle.net
  gives the friend's character's GUID, the two GUIDs must be the same; a name they know without a GUID to compare
  isn't taken over Battle.net (that friend connects the way they're known by); a surname no one else is known by is
  kept, this session, by the Battle.net account first proven with it (`SSH.bnOwner`, set by the env's `proven`).
- `I` and `R` make the two proofs different: one can't be sent back as the other.
- A connection is made only when the proof checks. A wrong code gets no answer (its marks aren't the
  group's): `.share` says "no answer" after 30 s, and the other side lists you as wanting to connect.
- The code is never sent but by an invite after a yes (above). Someone who sees a proof, or a mark, could guess against it offline, which is why codes are 120 random bits:
  there's nothing to guess. Since marks are made from keys, only someone who already has a group's key gets a proof for it from you: a guildmate without it
  gets no answer at all.
- Both saying hello at once (the guild channel at login): the smaller claim's hello goes on and the other
  side answers it. The smaller side says its hello again, with the same nonce, to a friend whose hello it
  hears while waiting: that friend may have heard the first one before it was in the group.
- The same hello again while you challenge it (it left a busy queue late): your challenge again, the same nonce, so
  their proof of the first still fits.
- Limits: a friend can start a handshake at most every 5 s; at most 20 handshakes others started are under way at
  once (your own hellos aren't counted). A handshake's 30 s start when its message leaves the queue, not when it's
  queued.
- A friend connected already hears your guild channel hello to others and lets it be when it's the same session of
  yours and the same groups in common; a new session (you /reloaded), or a group joined, is a new handshake. While a
  way is proven again, what comes on it still lands, and when it's the same way and session nothing is sent whole
  again unless what you share with them changed.
- Hello again: a friend (or the guild channel) who didn't answer is said hello to again 10 minutes on, then 20, 40, 80
  (a hello lost while chat was locked, a friend list read late at login); a friend not tried yet, within a minute.

## Ways and friends

A friend can reach you several ways at once: the guild channel and whispers (one way: the server may write the
name "Bob" or "Bob-Realm", your own realm is dropped), and Battle.net game data ("b:<game account>"). Each way
has its own handshake (`peers`); a friend (`friends`, by claim) is connected once any way is proven, data from any
proven way lands on them, and what you share goes the newest proven way, by the groups proven on that way (not every
way's together: a way proven in one group gets that group's share only). `.share debug` lists both, with what was
sent (the game's answers) and heard.

## Sharing

Once connected, each side sends what it shares, and sends it again when it changes (at most every 15 s to a
friend, or every 2 s per message for a big snapshot; what didn't change isn't sent again):

```
5D ver,i,n,payload       a snapshot in n pieces of at most 200 bytes (at most 150), each ending on a whole character
                         (0.60.0), put back together as they were. The snapshot: places!items!gold!mode (never a "|", chat's escape character: it doesn't
                         survive Battle.net game data)
                           places  "Bob/b,Bobalt/k,/w"   who and where: b bags, k bank, m mail, v void storage,
                                                         w warband bank
                           items   "id:place.count,place.count;id:..."  (base 36; place counted from 0)
                           gold    copper in base 36, or empty
                           mode    what they share (limited, all, ...)
5U ver,base,i,n,payload  what changed since snapshot `base`: "id:entry;id:x;...!gold" (x: gone). Sent when the
                         friend has `base` whole, the places and mode are the same, and it's under half the size.
                         What's gone comes first (a friend holding 3000 items has room for the new ones then)
5R                       I don't have your `base`: the next goes whole
5R n                     (0.60.0) I've just connected to you as a new friend: whole, unless you already sent it whole
                         since this way came up (you may still have had me, the same session, and sent only changes:
                         I'd dropped you after 30 minutes' silence, say). Heard during the handshake: whole when it's done
5L mark                  I left that group (my mark for it): what you share with me is what's left in common
5P                       still here (every 10 minutes; queued ahead of friends' items, 0.60.0)
5B                       goodbye: drop what I sent
5W map,x,y,CLASS         (1.2.2) where I am: a zone's uiMapID, x and y on it in ten-thousandths, my class's file
                         name (1.2.3, the dot's colour; may be empty); "5W" alone: I stopped
                         (Where friends are, below). An older Terminal: Share lets it be
```

`ver` is the session's mark and a count (`a3f01`, `a3f02`...): a /reload's numbers are never taken for the last
session's. Pieces are put together by their kind, number, base and count all at once.

What you share, per group (`.share <group> <mode>` or `.share <mode> <group>`; `.share <mode>` in every group and those
joined later; `.share share <mode>` too). A friend gets the modes of the groups you have in common together
(`SSH.Union`: mats and consumables are limited; anything and all is all):

| Mode | |
|---|---|
| `limited` (the default) | this character's crafting mats and consumables, in its bags and its bank (as @stored has the bank: Syndicator or BagBrother; sent again when @stored's records change) |
| `all` | everything in this character's bags, everything on your other characters and in your banks, mail, void storage and warband bank as @stored reads them (Syndicator or BagBrother; worn gear, auctions and guild banks aren't shared), and your gold (all characters', as @gold totals it) |
| `mats` | this character's crafting mats (trade goods, reagents, crafting reagents: as @mats), bags and bank |
| `consumables` | this character's consumables (the game's Consumable class: as @consumable), bags and bank |
| `none` | connect and see, share nothing |

- The bank is a place of its own in a snapshot (`k`), the bags another (`b`): a friend's row says them apart.
- A place keeps its number for the session, whatever order @stored gives them in, one with nothing left in it too, and a
  new one comes last (`SSH.Snapshot`): another order was another snapshot, sent whole for one item moved.
- More than goes in a snapshot (3000 items, 150 messages, 64 places): what's in this character's bags first, then the
  lowest item numbers (`SSH.Fit`), said once a session ("sharing 2954 of your 3501 items"). What was sent is what the next
  change is worked out from, so a change is still a message or two.
- One snapshot is made per mode in use among your groups (at most four), once a bag change, for every friend it goes
  to; the delta from the last one is worked out once for every friend who had it (`E:DeltaOf`).
- A friend's items are dropped after 30 minutes without a word, on goodbye, within a minute of their no
  longer being a friend or guild member, and within two of their going offline with no goodbye (a crash, or a logout: the
  game takes ten messages at once, so with more friends some goodbyes never go). `env.online` says it, from the friend
  list, the guild roster and Battle.net: online on any is online, and one never seen online here isn't believed offline.
  A roster the game says changed is asked for again (every 30 s at most) while someone's connected. What was still queued for them goes with them.
- Data or a ping from a friend you aren't connected to (you /reloaded) makes
  you say hello to them again (at most every 30 s).
- Sends go through a queue: six at once, then one a second (the game allows ten, then one a second); a
  handshake goes before items still waiting, and an answer (C, A, K) before hellos still waiting (0.60.0: a login's
  hellos to every friend, most not running Terminal, held an answer past the other side's timeout); a ping goes before
  items too; the game's "throttled" answer keeps a message in the queue; of
  friends' items, the friend with the fewest pieces left goes first (a one-message update never waits behind another
  friend's hundred pieces). A snapshot still going out isn't replaced: the next change waits for its last piece, then
  goes as what changed since. Nothing is sent while the game locks chat messaging
  (`C_ChatInfo.InChatMessagingLockdown`), and a message whose fields are secret values is ignored.
- `.share off`'s goodbyes go through the queue too: one the game says wait to goes a second later.
- The guild channel carries hellos only (0.60.0): anything else heard there is let be.
- A burst of bag events (selling greys) is sent once, the rest a second later (0.60.0, `E:Changed`); a friend
  connecting gets the snapshot made since the last change, not one made again. The bank is read as @stored last read
  it, never inside a bag event or Syndicator's callback; once @stored reads itself again (its own warm-up, out of combat)
  what you share is made again (`SSH.StoredMoved`, from the ticker). Who's a friend or guild member is read again at
  most every 2 s after their events.
- A wrong code's way is forgotten after a while (`NOANSWER_KEEP`), so it's said hello to again: they may have
  joined since.

## Where friends are (1.2.2, `.share settings location`)

Off by default. On (`.share settings location on`, or Enter on the **Share your location** row: `.share settings` opens
the settings as rows), friends you're connected to are sent where you are: the zone's uiMapID and x, y on its map, as
`C_Map.GetPlayerMapPosition` gives them, and your class (`SSH.WhereNow`).

Per group (1.2.3, the player: "per-group having priority"): `.share <group> location on|off|global` (also `.share
settings location <group> ...`, and a row each, **Share your location in <group>**: Enter on or off, Shift+Enter back to
the global setting) sets a group's own, kept in `TerminalShareDB.groups[name].location` (`SSH.Remember` keeps it for the same group, by its key: another
group by that name, joined with another code, follows the global setting).
A group's own wins; a group without one follows the global setting (`E:GroupWhere`). A friend is sent it when any
group you have in common shares it (`E:WhereFor`); a friend it no longer goes to (a group turned off) is sent `5W`
alone once. Never from a dungeon, raid or battleground
(`IsInInstance`), nor when the game doesn't say (a secret value, 0, 0). As OpenMap's friends' dots do:

- looked at every `WHERE_LOOK` (2) s by the ticker; sent when you've moved, at most every `WHERE_EVERY` (15) s, or every
  `WHERE_PER_FRIEND` (3) s a friend with many (ten friends: every 30 s, the queue's one a second kept for bags), never
  less often than `WHERE_MOST` (90) s; standing still, every `WHERE_STILL` (60) s (or as moving, when that's longer), so
  a friend's row stays;
- a friend connecting (or by a new way) is sent it at once; each is a queued message tagged `where:<claim>`, a newer
  one taking a waiting one's place, put ahead of friends' bag pieces as a ping is (1.2.5: behind a big snapshot it
  never went). It isn't a ping: an older Terminal: Share ignores `W`, so pings go on as ever;
- a setting changed (the global one, a group's own) sends only to the friends whose share changed: your place to those
  it now goes to, `5W` to those it no longer does (1.2.5: it was a send to every friend, each Enter on the row);
- a place heard makes the `@shared` rows again only when what a row shows changes (the zone, x and y to the whole
  number, the class); the map's dots follow every move (`placesGen`);
- turned off, or in an instance: `5W` alone once, to each friend it was sent to; their row goes;
- a friend's place heard of no more for `WHERE_GONE` (150) s is dropped. Like everything else they send, it's only
  in memory.

Their places are `@shared` rows (`E:Places`, `SSH.PlaceRow`): the friend's name, the zone and x, y; spot rows, so Enter
opens the map on it with the pin (or TomTom's arrow, as `.set waypoints` says) and Shift+Enter only pins it. A plain
search for their name or zone finds it. The question (`ns.SharePlaces`, Questions.lua's `SharePlaces`): "where are my
friends", "friends location" (`@shared where`), and "where is bob" only when Bob shares his (else it's a search).

`.share settings` (`SSH.SETTINGS`, in `TerminalShareDB.settings`): alone, the settings as rows (`@shared setting`);
`.share settings list` in chat; `.share settings <name> on|off|toggle`. They are `location`, `invites` (hearing invites:
on unless turned off) and `openmap`. `.share` says which groups share your location.
The words these take (on, off, toggle, global...) can't be a group's name.

**On the world map** (1.2.3, `Terminal_Share/Dots.lua`, the player: "a regular class-colored dot"): each friend's place
is a dot in their class's colour (white without one), the same size on screen at any zoom; pointed at, who, where and
how long ago; clicked, a waypoint on them (`ns.Maps.Place`). The dots are Share's own frames on `WorldMapFrame`'s canvas
(`ScrollContainer.Child`), looked at every 0.2 s by a frame that is the map's child, so nothing runs while the map is
closed and no script of the map's is hooked; placed again only when a place, the map shown, its size or zoom changed
(with OpenMap's stitched view, which moves under the same map, each time). A friend's zone is put on the map shown through `C_Map.GetWorldPosFromMapPos`
and `GetMapPosFromWorldPos`; with OpenMap's stitched map showing (asked first: its canvas isn't the zone's), through
its public `OpenMapAPI.CanvasFromWorldPos`
(above `ArtTopLevel`), which its docs give for an addon that puts frames on the canvas.

**OpenMap players** (1.2.7, `Terminal_Share/OpenMap.lua`, `.share settings openmap`, off by default; the player: "Guild
and friends"): OpenMap (MIT, github.com/openmap-world/openmap) shares a player's place with their guild and their friends
who use it, as addon messages under the prefix `OpenMapLoc`: `L1 map x y class level` (tab-separated; a uiMapID, x and
y 0..1 on it, the class's file name, the level), `L0` (stopped), `H1` (hello), `H2` (its answer). `OpenMapAPI` has no
call for these, so they're read as they arrive; none of OpenMap's code is used.

- Guild: OpenMap sends each place to GUILD, so it's only heard. Friends: OpenMap whispers (or sends over Battle.net)
  only to friends it has heard from, so Terminal says `H1` to each friend online (`C_FriendList`; Battle.net friends'
  characters as Share reads them, `SSH.BattleNetPlaying`: every game account, your realm only), again after they've
  been offline, and answers a friend's `H1` with `H2`, one message each `OM.GAP` (0.5 s), held while chat is locked
  down and sent the way the friend is reached then (gone offline: not sent); throttled, tried again. Your own place is
  never sent this way. The game's events are listened to only while the setting is on.
- Read: a whisper only from a friend online, a guild message only on GUILD; never your own (your whole name; on the
  guild's channel your first name too). `L1` must name a map `C_Map.GetMapInfo` has, x and y within 0..1 (not 0,0,
  not nan); a class that isn't capital letters is left out; the level is ignored. Kept in memory (the guild's places
  `OM.MAX` 200 at most, a friend's always), gone after `OM.GONE` (150 s) without word (looked at every 15 s, every 2 s on the open map;
  never while the rows are made) or on `L0`; off forgets them all.
- Shown: `SSH.AllPlaces(ep, dots)` = Share friends' places, then OpenMap's whose name isn't one of them ("Plamen"
  and "Plamen Warr" are one; two surnames aren't). Rows (`key` `omap:<the name, canonical>`, "openmap" and "guild" in their
  text) and dots alike; OpenMap's among themselves too (a Battle.net first name and a guild whole name: the latest).
  The rows are made again, at most every `OM.CHANGED_WAIT` (3 s), only when what one shows changes; the dots follow
  `OM.gen`, raised only when a place moved by `OM.DOT_MOVE` (0.001) or more (not while OpenMap is loaded); `OM.Places()` is made again per `OM.gen`.
- With OpenMap loaded (`OpenMapAPI`): its own hellos and dots; Terminal says nothing and draws no dot for them.
- Its setting's name is one few words match by scattered letters: "See OpenMap players' locations" matched "npc" and
  "omen", which changed the parse golden's categories.

## In searches

`@shared` (also `@ssh`; its rows labelled Shared): one row per item per friend ("Linen Cloth x20 · Cad Man · bags 12,
bank 8", "x15 · Cherry Tusks · bags 15": where they keep it, bags and bank apart), each with its owner: the bar's Group and Sort offer Owner, as do `sort:owner` and `| group by owner`. The
tooltip is the game's item tooltip, then that friend's characters as @stored shows yours ("Plamen Pally  53  bags 18,
bank 35"), and who else has it; Shift+Enter and the chat line (`>> party`) are @stored's too. A friend sharing `all`
has a gold row ("Bob's gold"; "gold" finds it). A plain search lists them too. It's in Simple mode's Bank & alts
category, and `linen cloth > alts` lists it with your alts. Item filters work on it (`@shared q:rare`, `@shared
on:bob`). A group's name finds its friends' items (`@shared raid linen`), and the tooltip says the groups ("Shared in:
raid, default") when there's more than the default one. Enter whispers that friend. A Battle.net friend is named by their character, never their account name.

## The badge

While the share shell is on (in a group, or an invite waiting), a wifi sign (a dot and three arcs) sits at the end of the prompt, in
the spinner's spot (left of it while it spins): the theme's accent with a friend connected, its arcs lit in turn
while connecting, red with nobody connected and nothing under way. It's at full strength as the terminal opens and
when a friend connects or goes, and fades to a faint mark after 6 s; pointed at, it's back. It's not there while
anything is typed in the prompt (badges never are). Pointing at it (or clicking it, which keeps it up) pops out
Terminal's own tooltip in the row tooltip's place beside the terminal (the row's put away meanwhile), a line each:
"Sharing" and you (how many items), your groups by name and what you share in each ("Group  default: limited"; "Groups
raid: all · default: limited"), each friend (their groups too when you're in several)
("Cad Mán  39 items · all · raid · Battle.net", how long
since they were heard once it's a minute or more), who's still connecting (a "no answer" for 30 s, then not said),
and, after a gap, ".share off to disconnect". It's Terminal's `UI.AddBadge` (Prompt.lua: draw, shown, refresh,
tooltip, fade), which any addon can use for its own.

## Commands

| Command | |
|---|---|
| `.share` | who you're connected to, who's waiting, what you share |
| `.share invite`, `accept`, `decline`, `join`, `code`, `new`, `rename` | groups and their codes (Codes, above; five groups at most) |
| `.share leave <group>` | leave a group, its code forgotten (also one remembered, not joined yet) |
| `.share <group> <mode>`, `.share <mode> <group>` | what you share in one group (`.share <group>` alone: what it shares) |
| `.share connect [name]` | say hello again: to one friend, or to everyone |
| `.share limited \| all \| mats \| consumables \| none` | what you share in every group (`.share share <mode>` too) |
| `.share off` | leave every group, say goodbye, drop everything |
| `.share settings` | Share's settings as rows (`list`: in chat); `.share settings location on` shares where you are, `.share settings invites off` ignores invites |

## Code

- `Terminal_Share/Crypto.lua`: SHA-256, HMAC-SHA256 (the game's `bit` library, or plain arithmetic).
- `Terminal_Share/Protocol.lua`: `SSH.Endpoint(env)` is the protocol, reaching the game only through `env`: names,
  snapshots and deltas, marks, codes, the handshake, invites, the send queue.
- `Terminal_Share/Share.lua`: `SSH.game`, this client's. The rows (`@shared`), what you share, the groups remembered,
  `.share`, the badge, the game's calls and events (`SSH.OnEvent`), the randomness codes are made from (0.69.8: split
  from one file, as it was).
- Terminal itself: `ns.SecretLine` (Core/Util.lua), the `shared` kind in Simple mode's Bank & alts, the item
  filters and the `alts` relation.
- Invites and codes: `tests/smoke/share_invite.lua` (codes, typos, the invite flow and its checks, no code pushed,
  starting over without someone, a bare key refused).
- Tests: `tests/smoke/crypto.lua` (standard vectors, both bit paths), `tests/smoke/share.lua` (endpoints
  talking: connect, wrong key, strangers, a relay, both at once, the queue, dropping, deltas, retries),
  `tests/smoke/share_groups.lua` (groups: what each sees, a code not matching, joining and leaving, five at once,
  the review's cases), `tests/smoke/share_game.lua` (the game's events and calls, the prompt, searches, nothing saved),
  `tests/smoke/share_perf.lua` (bursts of events, the queue's order, roster events), `tests/smoke/share_review.lua`
  (0.60.0 review: the ticker after a login, reconnecting after a drop, the guild channel, pings, pieces),
  `tests/smoke/share_steady.lua` (places' numbers, more items than fit, friends gone offline, invites said and turned off,
  1.14.0's messages read) and
  `tests/smoke/share_mask.lua` (a code or password typed: the tab strip and completions).
  The pretend network they share is `tests/share_net.lua`.
- `@shared` rows are compact (Terminal's lazy rows: an item's quality, icon, link and tooltip lines made when shown),
  made per friend and kept until that friend's items change: one friend's update makes only theirs again.

## How far it goes (`python3 tests/stress.py [friends,...] [items,...] [--groups 1,3,5] [--search 20000,...]`)

The stress test loads Terminal and Terminal: Share in the smoke harness and measures three things. Its times are this
harness's (Lua 5.1 through lupa: they compare with `tests/bench.py`'s, not the game's exactly); 0.59.0, part 2's
last table 0.60.0.

**1. Sharing with friends** (`.share all`, every item in one or two places): one snapshot, a full round to every friend
at the game's pace, a 5-item change, reading the snapshots, making the `@shared` rows (and their memory), one friend's
update, a plain and an `@shared` search.

| friends × items | snapshot | first sync | an update | rows made / one friend's | memory | search (total) |
|---|---|---|---|---|---|---|
| 10 × 100 | 7 msgs | 1 min | 1 msg | 4 / 1.5 ms | 0.9 MB | 2 ms |
| 10 × 500 | 30 msgs | 5 min | 1 msg | 12 / 4 ms | 4 MB | 5 ms |
| 25 × 500 | 30 msgs | 12 min | 1 msg | 32 / 8 ms | 10 MB | 13 ms |
| 10 × 2000 | 119 msgs | 20 min | 1 msg | 59 / 15 ms | 17 MB | 20 ms |
| 25 × 2000 | 119 msgs | 50 min | 1 msg | 174 / 40–140 ms | 41 MB | 90 ms |
| 50 × 2000 | 119 msgs | 99 min | 1 msg | 300 / 63 ms | 83 MB | 105–111 ms |

**2. One group against several** (the side that shares; each group sharing another mode, friends spread over them,
every third in two). What a friend receives is one snapshot whatever the groups, so their side is part 1's.

| groups | friends × items | handshake proofs (A message) | a bag change: snapshots, CPU, messages |
|---|---|---|---|
| 1 | 50 × 500 | 1 (78 chars) | 1, 8 ms, 50 |
| 3 | 50 × 500 | up to 3 (162 chars) | 2, 8 ms, 50 |
| 5 | 50 × 500 | up to 5 (246 chars) | 4, 8 ms, 43 |
| 1 | 50 × 2000 | 1 | 1, 27 ms, 50 |
| 5 | 50 × 2000 | up to 5 | 4, 31 ms, 43 |

Groups cost the side that shares one snapshot per mode in use (four at most) a bag change, and a proof per group in
a handshake; messages stay one per friend an update (fewer: a friend in a group sharing none gets nothing).

The 0.60.0 review, the same runs before and after: the first sync's CPU on the side that shares (each friend
connecting used to make the snapshot again, and queue its pieces walking the whole queue):

| groups | friends × items | first sync CPU, before → after |
|---|---|---|
| 1 | 50 × 500 | 200 → 10 ms |
| 3 | 50 × 500 | 154 → 10 ms |
| 1 | 50 × 2000 | 695 → 98 ms |
| 3 | 50 × 2000 | 946 → 96 ms |

A burst of bag events (selling 30 greys, 10 friends) made the snapshot 91 times and read @stored 31 times (up to
450 ms each with 20 characters); now 4 snapshots and no read of @stored inside the events. A message after a roster
event in a 1,000-member guild: 21 ms → 0.04 ms.

**3. Searching many entries** (made-up rows over 24 lists in three Simple-mode categories, every list in a plain
search; each search as the terminal runs it, a slice a frame):

| rows | wide search ("k"): first frame / longest / total | nothing found | one list (@kind) | Simple mode's categories: longest / total |
|---|---|---|---|---|
| 20,000 | 8 / 8 / 41 ms | 41 ms | 11 ms | 8 / 41 ms |
| 100,000 | 13 / 13 / 197 ms | 237 ms | 51 ms | 9 / 202 ms |
| 200,000 | 11–31 / 15–31 / 351 ms | 488 ms | 100 ms | 8 / 406 ms |

- A search's frames stay at ~8 ms (16 with the harness's garbage collection now and then) however many rows: what grows
  is how many frames the results take to settle, ~0.4 s at 200,000 rows.
- The stress test found two frames that grew with the rows, fixed in 0.59.0: Simple mode sorted every match into its
  category in one frame (half a second at 200,000 rows; now a slice a frame, and a row's category from a map made
  once), and a search's first frame picked the best of every match so far to show (20 ms more at 200,000; now 3 ms at
  most, the rest a few frames on).
- Sharing: the limit that shows first is the game's send rate (one message a second): the first full sync to everyone
  grows with friends × items; after it, a bag change is one message per friend. Making the `@shared` rows is one
  frame: past ~25 friends × 500 items (12,500 rows) a friend's update is a hitch of 10 ms or more; ~0.8 KB a row.
