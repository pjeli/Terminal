local ns = select(2, ...)
local L = ns.L

-- The best consumables (@supply, 1.15.13): what each potion, food, flask, elixir, scroll, bandage, oil, stone, poison and
-- lure does, from the client's own tables (tests/gen_data.py consumables, docs/DATA_SOURCES.md), and which of them is the
-- strongest you can use now. Nobody's hand-made ranking:
--   what counts  a healing potion by its healing, a drink by its mana; what gives stats by your own weights (.weights,
--                Pawn or your talents: Upgrades.lua), so a warrior's best elixir isn't a mage's
--   usable       your level, class, profession rank, standing, and the weapon in your hands (a stone for blades only)
--   obtainable   Questie knows where it's from, a profession makes it, you're the class that does, or you have it: the
--                client still carries hundreds nobody can get, and sets made for test characters (1.15.14). Without
--                Questie: everything but those and another season's
--                (a "discolored" potion counts for what it leaves you: it takes three quarters back over time)
--   a tie        conjured first, then one you carry, the smaller stack first (what Buffet and its like do), then the one
--                easier to get
--   together     elixirs, Juju and scrolls all count beside each other, the highest of a stat once: each is worth what it
--                adds to the others (1.15.15); a flask, a food, a drink, a Blasted Lands' one and a weapon's beside them
-- is:best is that whole set, all of it at once, of what gives you stats: the answer to "best consumables"; what only
-- mends you is asked for by name. sort:strongest a purpose at a time. The filters and the questions:
-- Search/Questions/BestConsumables.lua. Only asked for (explicit): your bags' consumables are @consumable.

local CN = {}
ns.Consumables = CN
local Safe, Num, Lower, Str = ns.Safe, ns.Num, ns.Lower, ns.Str
local SEP = ns.DETAIL_SEP

-- generated: tests/gen_data.py consumables (do not edit by hand)
-- 601 uses of 588 items: "item:level:what it gives:who and what for", a line a purpose, by the level needed
CN.DATA = {
	{ "flask", "13510:50:maxhp=1200:m 13511:50:maxmana=2000:m 13512:50:sp=150:m 274273:55:sta=30:htohit2/m "
		.. "274274:55:sta=30:hcrit2/m 274275:55:sta=30:hexpertise2/m 274276:55:sta=30:hhaste2/m" },
	{ "weapon", "2862:1:hit=2:w33219/m 3239:1:hit=2:w9264/m 287978:1:hit=2:w33219/x 287979:1:heal=16,sp=16:x "
		.. "287980:1:crit=2:w42483/x 2863:5:hit=3:w33219/m 3240:5:hit=3:w9264/m 20744:5:heal=8,sp=8:m "
		.. "2871:15:hit=4:w33219/m 3241:15:hit=4:w9264/m 277485:16:frost=8:w1024/gimbue/k128 "
		.. "277486:16:hitarcane=24,pct=20:w1024/gimbue/k128 20745:20:heal=10,mp5=5:m "
		.. "3824:24:hitshadow=52,pct=15:w173555/m 7964:25:hit=6:w33219/m 7965:25:hit=6:w9264/m "
		.. "277497:25:fire=12:w1024/gimbue/k128 3829:30:hitfrost=33,pct=10:w173555/m 20746:30:heal=16,sp=16:m "
		.. "12404:35:hit=8:w33219/m 12643:35:hit=8:w9264/m 20747:40:heal=20,mp5=10:m 20750:40:heal=24,sp=24:m "
		.. "228980:40:heal=24,sp=24:m/z 20748:45:heal=30,mp5=15:m/x 20749:45:heal=36,sp=36,spellcrit=1:m/x "
		.. "232611:45:heal=36,sp=36,spellcrit=1:m/z/x 277500:46:fire=20:w1024/gimbue/k128 "
		.. "277501:46:frost=20:w1024/gimbue/o/k128 18262:50:crit=2:w42483/m" },
	{ "poison", "3775:20:rank=20:pcripplingpoison/m/k8 6947:20:rank=20:pinstantpoison/m/k8 "
		.. "5237:24:rank=24:pmindnumbingpoison/m/k8 6949:28:rank=28:pinstantpoison/m/k8 "
		.. "2892:30:rank=30:pdeadlypoison/m/k8 10918:32:rank=32:pwoundpoison/m/k8 "
		.. "6950:36:rank=36:pinstantpoison/m/k8 2893:38:rank=38:pdeadlypoison/m/k8 "
		.. "6951:38:rank=38:pmindnumbingpoison/m/k8 10920:40:rank=40:pwoundpoison/m/k8 "
		.. "8926:44:rank=44:pinstantpoison/m/k8 8984:46:rank=46:pdeadlypoison/m/k8 "
		.. "10921:48:rank=48:pwoundpoison/m/k8 3776:50:rank=50:pcripplingpoison/m/k8 "
		.. "8927:52:rank=52:pinstantpoison/m/k8 9186:52:rank=52:pmindnumbingpoison/m/k8 "
		.. "8985:54:rank=54:pdeadlypoison/m/k8 226374:54:rank=54:poccultpoison/m/z/k8 "
		.. "10922:56:rank=56:pwoundpoison/m/k8 8928:60:rank=60:pinstantpoison/m/k8 "
		.. "20844:60:rank=60:pdeadlypoison/m/x/k8 217345:60:rank=60:psebaciouspoison/m/z/k8 "
		.. "217346:60:rank=60:pnumbingpoison/m/z/k8 217347:60:rank=60:patrophicpoison/m/z/k8 "
		.. "234444:60:rank=60:poccultpoison/m/z/k8" },
	{ "elixir", "2454:1:str=4:m 3382:1:hp5=2:m 5997:1:armor=50:m 247754:1:sp=5:m 247755:1:hit=1:m 289082:1:int=2:x "
		.. "289087:1:crit=4:x 2457:2:agi=4:m 2458:2:maxhp=27:m 250330:5:heal=10:m 250339:5:mp5=3:m 250344:5:spi=3:m "
		.. "3383:10:int=3:m 3388:15:hp5=6:m 3389:16:armor=150:m 3390:18:agi=8:m 6373:18:fire=10:m 3391:20:str=8:m "
		.. "3825:25:maxhp=120:m 250331:25:heal=20:m 250340:25:mp5=6:m 250342:25:sp=15:m 250345:25:spi=6:m "
		.. "250353:25:int=6:m 3826:26:hp5=12:m 8949:27:agi=15:m 17708:28:frost=15:m 217398:28:sp=14:m/z "
		.. "8951:29:armor=250:m 9155:37:sp=20:m 9179:37:int=25:m 9088:38:foe=8:m 9187:38:agi=25:m "
		.. "13447:38:int=18,spi=18:m 9264:40:shadow=40:m 20007:40:mp5=12:m/x 21546:40:holy=40:m 13445:43:armor=450:m "
		.. "12820:45:ap=35: 13453:45:sta=18,str=18:m 246948:45:ap=35:m 250332:45:heal=30:m 250334:45:maxhp=200:m "
		.. "250346:45:spi=10:m 250349:45:str=10:m 250354:45:int=10:m 13452:46:agi=25,crit=2:m 13454:47:sp=35:m "
		.. "9206:48:str=25:m 20004:53:hp5=20:m/x 250328:55:agi=25,int=25:m 250329:55:armor=500,maxhp=400:m "
		.. "250333:55:heal=40:m 250335:55:maxhp=400:m 250336:55:hp5=9,mp5=10:m 250337:55:crit=2,int=25:m "
		.. "250338:55:crit=2,spi=25:m 250341:55:mp5=20:m 250343:55:nature=40:m 250347:55:spi=18:m "
		.. "250348:55:crit=2,spi=25:m 250350:55:agi=18,str=18:m 250351:55:crit=2,str=25:m" },
	{ "fed", "11584:0:hp=75.6,spi=2,sta=2: 787:1:ap=6,hp=306.6,rap=6:m 2680:1:agi=1,hp=75.6:m 2681:1:hp=75.6,str=1:m "
		.. "2682:1:hp=75.6,int=1:m 2888:1:hp=75.6,str=1:m 3663:1:hp=306.6,sta=3:m 5472:1:hp=75.6,sta=1:m "
		.. "5474:1:hp=75.6,sta=1:m 5477:1:hp=75.6,int=1:m 5525:1:hp=75.6,sta=1:m 6290:1:ap=2,hp=75.6,rap=2:m "
		.. "6888:1:hp=75.6,sta=1:m 6890:1:hp=75.6,str=1:m 7806:1:hp=75.6,spi=2,sta=2: 7807:1:hp=75.6,spi=2,sta=2: "
		.. "7808:1:hp=75.6,spi=2,sta=2: 12224:1:hp=75.6,int=1:m 17197:1:hp=75.6,spi=2,sta=2:m "
		.. "17198:1:hp=75.6,spi=2,sta=2:m 206177:1:hp=75.6,spi=2,sta=2:z 249865:1:heal=2,mana=190.8:m "
		.. "249871:1:mana=190.8,spi=1:m 250079:1:hp=75.6,int=1:m 287973:1:agi=15,hp=1740:x 287974:1:crit=1,hp=2688:x "
		.. "724:5:hp=306.6,str=3:m 1082:5:hp=306.6,int=3:m 2683:5:hp=306.6,int=3:m 2684:5:agi=3,hp=306.6:m "
		.. "2687:5:hp=306.6,str=3:m 3220:5:hp=306.6,str=3:m 3662:5:agi=3,hp=306.6:m 3726:5:hp=306.6,str=3:m "
		.. "4592:5:ap=10,hp=691.2,rap=10:m 5095:5:hp=75.6,sp=1:m 5476:5:fish=5,hp=306.6:m 5479:5:hp=306.6,sta=3:m "
		.. "5526:5:hp=306.6,sta=3:m 6316:5:fish=3,hp=75.6:m 12213:5:hp=306.6,sta=3:m 249866:5:heal=7,mana=546:m "
		.. "249872:5:mana=546,spi=3:m 250077:5:hp=306.6,int=3:m 250080:5:hp=306.6,sta=3:m 263509:5:hp=75.6,sta=1:m "
		.. "263512:5:hp=75.6,int=1:m 268912:5:hp=306.6,sta=3: 268913:5:hp=306.6,sta=3: 21072:10:hp=306.6,sp=4:m "
		.. "1017:15:agi=5,hp=691.2:m 2685:15:hp=691.2,str=5:m 3664:15:agi=5,hp=691.2:m 3665:15:hp=691.2,sta=5:m "
		.. "3666:15:hp=691.2,sta=5:m 3727:15:agi=5,hp=691.2:m 3729:15:hp=691.2,sta=5:m 4593:15:fish=8,hp=691.2:m "
		.. "5480:15:hp=691.2,str=5:m 5527:15:hp=691.2,sta=5:m 12209:15:agi=5,hp=691.2:m 12210:15:hp=691.2,int=5:m "
		.. "12214:15:hp=691.2,sta=5:m 249867:15:heal=11,mana=1046.4:m 249873:15:mana=1046.4,spi=5:m "
		.. "3728:25:agi=10,hp=1096.2:m 4457:25:hp=1096.2,int=10:m 4594:25:fish=12,hp=1096.2:m "
		.. "6038:25:hp=1096.2,sta=10:m 8364:25:ap=20,hp=1096.2,rap=20:m 12215:25:hp=1096.2,sta=10:m "
		.. "12216:25:hp=1096.2,int=10:m 13851:25:agi=10,hp=1096.2:m 20074:25:agi=10,hp=1096.2:m "
		.. "249868:25:heal=22,mana=1679.4:m 249874:25:mana=1679.4,spi=10:m 250073:25:hp=1096.2,int=10:m "
		.. "250074:25:hp=1096.2,str=10:m 250078:25:hp=1096.2,sta=10:m 274971:25:hp=1096.2,sp=14:m "
		.. "274976:25:hp=1096.2,str=10:m 21217:30:hp=691.2,sp=7:m 6887:35:hp=1740,sp=22:m 12212:35:agi=15,hp=1740:m "
		.. "12218:35:hp=1740,sta=15:m 13927:35:ap=30,hp=1740,rap=30:m 13928:35:crit=1,hp=2688:m "
		.. "13929:35:crit=1,hp=2688:m 13930:35:fish=18,hp=1740:m 13931:35:hp=1740,sp=22:m "
		.. "13932:35:ap=40,hp=2688,rap=40:m 16766:35:hp=1740,sta=15:m 17222:35:hp=1740,sta=15:m "
		.. "18045:35:agi=15,hp=1740:m 18254:35:hp=1740,int=15:m 232438:35:heal=22,hp=1392:m/z "
		.. "249869:35:heal=33,mana=2490:m 249875:35:mana=2490,spi=15:m 250065:35:hp=1740,str=15:m "
		.. "250076:35:hp=1740,int=15:m 286152:35:armor=150,hp=1740:m 16971:40:hp=1740,spi=12,sta=12: "
		.. "8957:45:fish=18,hp=1740:m 11950:45:hp=2419.2,sta=10: 13810:45:hp=2419.2,str=10:r529.6 "
		.. "13813:45:mana=4410,spi=10:r529.6 13933:45:hp=2688,sp=28:m 13934:45:ap=40,hp=2688,rap=40:m "
		.. "13935:45:hp=2688,sp=28:m 20452:45:hp=2688,str=20:m 21023:45:hp=3186,sta=25:m/x "
		.. "232436:45:hp=2148,sp=12:z/x 249870:45:heal=44,mana=3666:m 249876:45:mana=3666,spi=20:m "
		.. "250066:45:hp=2688,int=20:m 250067:45:hp=2688,int=20:m 250068:45:hp=2688,sta=20:m "
		.. "250069:45:agi=20,hp=2688:m 250070:45:hp=2688,str=20:m 250071:45:hp=2688,str=20:m "
		.. "250072:45:agi=20,hp=2688:m 250075:45:hp=2688,int=20:m 250081:45:hp=2688,sta=20:m "
		.. "19318:55:mana=4410,spi=10: 238637:55:hp=2550,sta=10,str=25:m/z 238638:55:agi=25,hp=2550,sta=10:m/z "
		.. "238639:55:heal=55,hp=2550,sp=25,sta=10:m/z" },
	{ "boost", "1401:4:mp5=30: 250932:5:sp=7:m 250938:5:ap=12,rap=12:m 250944:5:heal=13:m 6662:8:str=8:m 1450:15:str=14: "
		.. "250933:15:sp=11:m 250939:15:ap=18,rap=18:m 250945:15:heal=20:m 250934:25:sp=16:m "
		.. "250940:25:ap=28,rap=28:m 250946:25:heal=31:m 4623:33:armor=1000:m 250935:35:sp=23:m "
		.. "250941:35:ap=40,rap=40:m 250947:35:heal=44:m 250936:45:sp=33:m 250942:45:ap=56,rap=56:m "
		.. "250948:45:heal=62:m 13442:46:str=60:m/k1025 13455:46:armor=2000:m 250937:55:sp=47:m "
		.. "250943:55:ap=80,rap=80:m 250949:55:heal=88:m" },
	{ "buff", "1177:0:armor=50: 1262:0:sta=3: 4546:0:agi=12: 4952:0:int=-5,str=4: 4953:0:maxhp=30,spi=-4: 5206:0:hit=1: "
		.. "5342:0:int=4,sta=-5: 8410:0:str=25:gblasted 8411:0:sta=25:gblasted 8412:0:agi=25:gblasted "
		.. "8423:0:int=25:gblasted 8424:0:spi=25:gblasted 11563:0:spi=30: 11564:0:armor=200: 12451:0:str=30: "
		.. "12458:0:int=30: 12460:0:ap=40,rap=40: 17048:0:sta=10:gdrink 18269:0:sta=10:gdrink "
		.. "18284:0:int=-5,spi=25:gdrink 20709:0:sta=5:gdrink 21114:0:sta=10:gdrink/o 21151:0:sta=15:gdrink/o "
		.. "22238:0:sp=23: 22239:0:heal=44: 23164:0:sta=20: 227286:0:spi=10,sta=15:gdrink/z 270298:0:ap=30,rap=30: "
		.. "5265:1:spi=1,sta=-1: 23194:1:sta=1: 23195:1:sta=2: 23196:1:sta=3: 23211:1:heal=44: 23326:1:sp=23: "
		.. "287972:1:sta=10:gdrink/x 210708:20:agi=1,int=1,spi=1,sta=1,str=1:m/z 211953:20:mp5=8:z/k128 "
		.. "211957:20:spellcrit=1:z/k128 12217:25:hitfire=65,pct=5:gproc/m "
		.. "217308:40:ap=20,heal=20,rap=20,sp=20:m/z/s333.225 20079:55:spi=50,sta=50: 23795:55:spi=50,sta=50: "
		.. "228978:60:ap=30,heal=30,rap=30,sp=30:m/z/s333.290" },
	{ "scroll", "1181:1:spi=3: 3013:1:armor=60: 955:5:int=4: 1180:5:sta=4: 275069:5:int=2:k128 954:10:str=5: "
		.. "3012:10:agi=5: 1478:15:armor=120: 1712:15:spi=7: 277483:16:int=6:k128 1711:20:sta=8: 2290:20:int=8: "
		.. "1477:25:agi=9: 2289:25:str=9: 277493:25:int=12:o/k128 4421:30:armor=180: 4424:30:spi=11: 4419:35:int=12: "
		.. "4422:35:sta=12: 4425:40:agi=13: 4426:40:str=13: 10305:45:armor=240: 10306:45:spi=15: 10307:50:sta=16: "
		.. "10308:50:int=16: 10309:55:agi=17: 10310:55:str=17:" },
	{ "heal", "14894:0:hp=1000,mana=1200: 118:1:hp=100:m 268881:1:hp=100: 287966:1:hp=100:x 287967:1:hp=200:x "
		.. "287977:1:hp=650:x 288896:1:hp=1000:x 858:3:hp=200:m 247239:3:back=300,hp=400:m 268882:3:hp=200: "
		.. "2456:5:hp=150,mana=120:m 4596:5:back=150,hp=200:m 929:12:hp=400:m 247240:12:back=600,hp=800:m "
		.. "268883:12:hp=400: 1710:21:hp=650:m 247241:21:back=975,hp=1300:m 3928:35:hp=1000:m "
		.. "9144:35:hp=938,mana=938:m 18839:35:hp=1000: 247242:35:back=1500,hp=2000:m 274935:35:hp=1000,mana=800: "
		.. "13446:45:hp=1750:m 23579:45:hp=1750: 18253:50:hp=2000,mana=1600:m 241650:60:back=2625,hp=3500:m/z" },
	{ "mana", "1072:0:mana=320: 3087:0:mana=160: 14894:0:hp=1000,mana=1200: 287968:1:mana=160:x 287969:1:mana=320:x "
		.. "288897:1:mana=1200:x 2455:5:mana=160:m 2456:5:hp=150,mana=120:m 3385:14:mana=320:m 3827:22:mana=520:m "
		.. "6149:31:mana=800:m 9144:35:hp=938,mana=938:m 274935:35:hp=1000,mana=800: 13443:41:mana=1200:m "
		.. "18841:41:mana=1200: 13444:49:mana=1800:m 23578:49:mana=1800: 18253:50:hp=2000,mana=1600:m" },
	{ "stone", "216619:0:hp=500,mana=900:z 5512:1:hp=150:c 19004:1:hp=138:c 19005:1:hp=150:c 5205:5:hp=94: "
		.. "5511:12:hp=375:c 19006:12:hp=344:c 19007:12:hp=375:c 5509:24:hp=750:c 19008:24:hp=688:c "
		.. "19009:24:hp=750:c 5510:36:hp=1200:c 19010:36:hp=1100:c 19011:36:hp=1200:c 11951:45:hp=1000: "
		.. "11952:45:hp=531,mana=425: 9421:48:hp=1800:c 19012:48:hp=1650:c 19013:48:hp=1800:c "
		.. "15723:50:hp=1750,mana=1400:" },
	{ "gem", "216619:0:hp=500,mana=900:z 5513:38:mana=600:c 11952:45:hp=531,mana=425: 8007:48:mana=850:c "
		.. "15723:50:hp=1750,mana=1400: 8008:58:mana=1100:c" },
	{ "bandage", "1251:0:hp=84:m/s129.1 2581:0:hp=144:m/s129.20 3530:0:hp=203:m/s129.50 3531:0:hp=378:m/s129.75 "
		.. "6450:0:hp=504:m/s129.100 6451:0:hp=800:m/s129.125 8544:0:hp=1000:m/s129.150 8545:0:hp=1384:m/s129.175 "
		.. "14529:0:hp=1704:m/s129.200 14530:0:hp=2504:m/s129.225 23684:0:hp=3130:x/s129.225" },
	{ "food", "961:0:hp=75.6: 1119:0:hp=691.2: 1326:0:hp=306.6: 3448:0:hp=294,mana=294: 6807:0:hp=1096.2: "
		.. "23175:0:hp=2208: 262433:0:hp=5514,mana=5514: 117:1:hp=75.6: 2070:1:hp=75.6: 2679:1:hp=75.6:m "
		.. "4536:1:hp=75.6: 4540:1:hp=75.6: 4604:1:hp=75.6: 4656:1:hp=75.6: 5057:1:hp=75.6: 5349:1:hp=75.6:c "
		.. "5473:1:hp=294:m 6299:1:hp=39: 7097:1:hp=75.6: 11109:1:hp=39: 16166:1:hp=75.6: 17344:1:hp=75.6: "
		.. "19223:1:hp=75.6: 240945:1:hp=75.6:z 251917:1:hp=75.6: 252022:1:hp=75.6: 252023:1:hp=75.6: "
		.. "252028:1:hp=75.6: 267474:1:hp=75.6: 278119:1:hp=75.6: 278265:1:hp=39: 278569:1:hp=75.6: "
		.. "287963:1:hp=2688:x 414:5:hp=306.6: 733:5:hp=306.6:m 1113:5:hp=306.6:c 2287:5:hp=306.6: 4537:5:hp=306.6: "
		.. "4541:5:hp=306.6: 4605:5:hp=306.6: 5066:5:hp=306.6: 6458:5:hp=75.6: 12238:5:hp=306.6: 16167:5:hp=306.6: "
		.. "17119:5:hp=306.6: 17406:5:hp=306.6: 18633:5:hp=306.6: 19304:5:hp=306.6: 252026:5:hp=306.6: "
		.. "252029:5:hp=306.6: 252030:5:hp=306.6: 252032:5:hp=306.6: 278117:5:hp=306.6: 422:15:hp=691.2: "
		.. "1114:15:hp=691.2:c 3770:15:hp=691.2: 4538:15:hp=691.2: 4542:15:hp=691.2: 4606:15:hp=691.2: "
		.. "5478:15:hp=691.2:m 5845:15:hp=691.2: 7228:15:hp=691.2: 16170:15:hp=691.2: 19305:15:hp=691.2: "
		.. "248613:15:hp=691.2: 278121:15:hp=691.2: 1487:25:hp=1096.2:c 1707:25:hp=1096.2: 3771:25:hp=1096.2: "
		.. "4539:25:hp=1096.2: 4544:25:hp=1096.2: 4607:25:hp=1096.2: 8543:25:hp=1096.2: 13546:25:hp=1740: "
		.. "16169:25:hp=1096.2: 17407:25:hp=1096.2: 18632:25:hp=1096.2: 19224:25:hp=1096.2: 260623:25:hp=1096.2: "
		.. "278118:25:hp=1096.2: 278120:25:hp=1096.2: 3927:35:hp=1740: 4599:35:hp=1740: 4601:35:hp=1740: "
		.. "4602:35:hp=1740: 4608:35:hp=1740: 8075:35:hp=1740:c 9681:35:hp=1740: 13755:35:hp=1096.2: "
		.. "16168:35:hp=1740: 17408:35:hp=1740: 18635:35:hp=1740: 19306:35:hp=1740: 21030:35:hp=1740: "
		.. "21552:35:hp=1740: 260624:35:hp=1740: 260625:35:hp=1740: 8076:45:hp=2688:c 8932:45:hp=2688: "
		.. "8948:45:hp=2688: 8950:45:hp=2688: 8952:45:hp=2688: 8953:45:hp=2688: 11415:45:hp=2688: 11444:45:hp=2688: "
		.. "12763:45:hp=2688: 13724:45:hp=2688,mana=4410:r529.4 13893:45:hp=1740: 16171:45:hp=2688: "
		.. "18255:45:hp=1740: 19225:45:hp=2688: 21031:45:hp=2688: 21033:45:hp=2688: 22324:45:hp=2688: "
		.. "23160:45:hp=2688: 249796:45:hp=1740: 260627:45:hp=2688: 260628:45:hp=2688: 278122:45:hp=2688: "
		.. "19301:51:hp=5514,mana=4410: 20031:55:hp=3186,mana=4410: 22895:55:hp=3978:c 267341:55:hp=2688:m" },
	{ "drink", "3448:0:hp=294,mana=294: 262433:0:hp=5514,mana=5514: 159:1:mana=190.8: 5350:1:mana=190.8:c "
		.. "252031:1:mana=190.8: 287964:1:mana=2934:x 1179:5:mana=546: 2288:5:mana=546:c 17404:5:mana=546: "
		.. "252027:5:mana=546: 1205:15:mana=1046.4: 2136:15:mana=1046.4:c 9451:15:mana=1046.4: 19299:15:mana=1046.4: "
		.. "1708:25:mana=1679.4: 3772:25:mana=1679.4:c 4791:25:mana=1679.4: 10841:25:mana=1679.4:m "
		.. "1645:35:mana=2490: 8077:35:mana=2490:c 19300:35:mana=2490: 8078:45:mana=3666:c 8766:45:mana=3666: "
		.. "13724:45:hp=2688,mana=4410:r529.4 23161:45:mana=3666: 19301:51:hp=5514,mana=4410: 8079:55:mana=5250:c "
		.. "18300:55:mana=5250: 20031:55:hp=3186,mana=4410: 231778:55:mana=6378:c/z" },
	{ "protect", "6051:10:absholy=400:m 4376:15:absfire=500:m 6048:17:absshadow=900:m 4386:21:absfrost=600:m "
		.. "6049:23:absfire=1300:m 6050:28:absfrost=1800:m 6052:28:absnature=1800:m 13456:48:absfrost=2600:m "
		.. "13457:48:absfire=2600:m 13458:48:absnature=2600:m 13459:48:absshadow=2600:m 13460:48:absholy=2600:m "
		.. "13461:48:absarcane=2600:m" },
	{ "lure", "6529:0:fish=25: 6530:0:fish=50:s356.50 6532:0:fish=75:s356.100 6533:0:fish=100:m/s356.100 "
		.. "6811:0:fish=50:s356.50 7307:0:fish=75:s356.100 268880:0:fish=25: 291005:0:fish=60:w1048576/s356.50" },
}
-- end of generated: consumables

----------------------------------------------------------------------
-- The data, read once
----------------------------------------------------------------------

local function SubClass(n, fallback) -- (the game's own word: Potion, Elixir, Flask...)
	local get = (C_Item and C_Item.GetItemSubClassInfo) or _G.GetItemSubClassInfo
	return Str(Safe(get, 0, n)) or fallback
end
-- what each is for, in the order a list says them
CN.LABEL = {
	heal = L["Healing potion"], mana = L["Mana potion"], stone = L["Healthstone"], gem = L["Mana gem"],
	bandage = SubClass(7, "Bandage"), food = L["Food"], drink = L["Drink"], fed = L["Buff food"], flask = SubClass(3, "Flask"),
	elixir = SubClass(2, "Elixir"), scroll = SubClass(4, "Scroll"), boost = L["Stat potion"], buff = L["Other buff"],
	weapon = L["Weapon buff"], poison = L["Poison"], protect = L["Protection potion"], lure = L["Fishing lure"],
}

local items -- { { id, purpose, level, gives = { [stat] = amount }, conjured, crafted, season, never, class, skill, rank, faction, standing, wield, family } }
function CN.Items()
	if items then return items end
	items = {}
	for at, block in ipairs(CN.DATA) do
		for id, level, gives, extra in block[2]:gmatch("(%d+):(%d+):([^: ]*):(%S*)") do
			local it = { id = tonumber(id), purpose = block[1], at = at, level = tonumber(level), gives = {} }
			for k, v in gives:gmatch("(%w+)=(-?[%d.]+)") do it.gives[k] = tonumber(v) end
			for f in extra:gmatch("[^/]+") do
				local c, rest = f:sub(1, 1), f:sub(2)
				if c == "c" then it.conjured = true
				elseif c == "m" then it.crafted = true
				elseif c == "z" then it.season = true
				elseif c == "x" then it.never = true
				elseif c == "o" then it.known = true
				elseif c == "g" then it.group = rest
				elseif c == "h" then local k, n = rest:match("^(%a+)([%d.]+)$"); it.there = { k, tonumber(n) }
				elseif c == "p" then it.family = rest
				elseif c == "k" then it.class = tonumber(rest)
				elseif c == "w" then it.wield = tonumber(rest)
				elseif c == "s" then it.skill, it.rank = tonumber(rest:match("^%d+")), tonumber(rest:match("%d+$"))
				elseif c == "r" then it.faction, it.standing = tonumber(rest:match("^%d+")), tonumber(rest:match("%d+$")) end
			end
			items[#items + 1] = it
		end
	end
	return items
end

----------------------------------------------------------------------
-- Where it's from
----------------------------------------------------------------------

local questLevel, questie = {}, nil -- (each item's first quest's level; Questie once its items answered: they stay)
local from = {} -- item -> "vendor" | "crafted" | "quest" | "drops" | false (nobody can get it)
local WATER = 159 -- (Refreshing Spring Water: every innkeeper's. No vendor for it, and Questie's items aren't in yet)
local function Questie()
	if questie then return questie end
	local I = ns.Integrations
	questie = I and I.ItemField and type(I.ItemField(WATER, "vendors")) == "table" and I or nil
	return questie
end
-- the client's own quest headings (DB2 QuestSort): Seasonal, Darkmoon Faire, Lunar Festival, Midsummer
local HOLIDAY = { [-22] = true, [-364] = true, [-366] = true, [-369] = true }
--- Are all these quests a holiday's?
local function OnlyHoliday(quests)
	local db = ns.QuestieData.DB()
	if type(quests) ~= "table" or not next(quests) or not (db and db.QueryQuestSingle) then return false end
	for _, q in pairs(quests) do
		if not HOLIDAY[Num(Safe(db.QueryQuestSingle, q, "zoneOrSort")) or 0] then return false end
	end
	return true
end
--- Does it come only out of what a holiday's quests give (a Box of Chocolates)?
local function InHolidayBox(I, id)
	local boxes = I.ItemField(id, "itemDrops")
	if type(boxes) ~= "table" or not next(boxes) then return false end
	for _, box in pairs(boxes) do if not OnlyHoliday(I.ItemField(box, "questRewards")) then return false end end
	return true
end
-- factions only a raid not open on WoW Forever gives standing with: the Zandalar Tribe (Zul'Gurub), the Brood of
-- Nozdormu (Ahn'Qiraj); tests/gen_data.py's CONS_CLOSED is the recipes'
local CLOSED = { [270] = true, [910] = true }
--- Do all these quests want such a standing (Spirit of Zanza, Dirge's Kickin' Chimaerok Chops: 1.15.15)?
local function AllClosed(quests)
	local db = ns.QuestieData.DB()
	if type(quests) ~= "table" or not next(quests) or not (db and db.QueryQuestSingle) then return false end
	for _, q in pairs(quests) do
		local rep = Safe(db.QueryQuestSingle, q, "requiredMinRep")
		if not (type(rep) == "table" and CLOSED[Num(rep[1]) or 0]) then return false end
	end
	return true
end
--- The level the first of the quests giving an item takes (the Blasted Lands' R.O.I.D.S. name none themselves).
local function QuestLevel(id)
	if questLevel[id] then return questLevel[id] end
	local I, db = Questie(), ns.QuestieData.DB()
	local quests, least = I and I.ItemField(id, "questRewards"), nil
	if type(quests) ~= "table" or not (db and db.QueryQuestSingle) then return 0 end
	for _, q in pairs(quests) do
		local n = Num(Safe(db.QueryQuestSingle, q, "requiredLevel")) or 0
		if not least or n < least then least = n end
	end
	questLevel[id] = least or 0
	return questLevel[id]
end
--- Where an item is from: "conjured", "vendor", "crafted", "quest", "holiday" (its quests'), "drops"; nil when nothing says (no Questie); false
--- when Questie is there and knows no way to get it.
function CN.From(it)
	if it.never then return false end -- (a test character's: Questie lists droppers for some, 1.15.14)
	if it.conjured and not it.season then return "conjured" end
	local I = Questie()
	if not I then return it.crafted and not it.season and "crafted" or nil end
	local got = from[it.id]
	if got == nil then
		local function Any(field)
			local t = I.ItemField(it.id, field)
			return type(t) == "table" and next(t) ~= nil and not (field == "questRewards" and AllClosed(t))
		end
		got = Any("vendors") and "vendor" or it.crafted and not it.season and "crafted" or Any("questRewards") and (OnlyHoliday(I.ItemField(it.id, "questRewards")) and "holiday" or "quest")
			or (Any("npcDrops") or Any("objectDrops")) and "drops" or InHolidayBox(I, it.id) and "holiday" or (Any("itemDrops") or it.known) and "drops" or false
		from[it.id] = got
	end
	return got
end
CN.FROM = { vendor = L["vendor"], crafted = L["crafted"], quest = L["quest"], drops = L["drops"], conjured = L["conjured"], holiday = L["Holiday"] }

--- Does Questie say where each is from now?
function CN.Sure() return Questie() ~= nil end

--- The read-ahead: where each is from, a few a frame, once Questie's items are in.
function CN.Warm()
	local I = Questie()
	if not (I and I.RunSliced) then return end
	local list = CN.Items()
	I.RunSliced("supply: where consumables are from", #list, function(i) CN.From(list[i]) end, function() ns:Changed("supply") end)
end
ns:AfterWarm("questie", CN.Warm)
function CN.Forget() items, from, questLevel, questie = nil, {}, {}, nil; wipe(CN.names.asked) end -- (tests)

----------------------------------------------------------------------
-- What you can use now, and what it's worth to you
----------------------------------------------------------------------

local function Bit(mask, n) return math.floor(mask / 2 ^ n) % 2 == 1 end

local NO_WEAPON = { [14] = true, [20] = true } -- (a tool, a fishing pole: nothing you'd sharpen)
--- You, as a consumable asks about you: { level, class, classID, mana, skills = { [line] = rank }, weapons = { subclass } }.
function CN.Me()
	local me = { skills = {}, weapons = {} }
	me.level = Num(Safe(_G.UnitLevel, "player")) or 0
	me.class = ns.ClassToken()
	me.classID = Num((select(3, Safe(_G.UnitClass, "player"))))
	me.mana = me.class ~= "WARRIOR" and me.class ~= "ROGUE"
	local P = ns.Professions
	for _, p in ipairs(P and P.PlayerProfessions and P.PlayerProfessions() or {}) do
		if p.skillLine then me.skills[p.skillLine] = p.rank end
	end
	local instant = C_Item and C_Item.GetItemInfoInstant
	for _, slot in ipairs({ 16, 17 }) do
		local id = Num(Safe(_G.GetInventoryItemID, "player", slot))
		if id and instant then
			local _, _, _, _, _, class, sub = Safe(instant, id)
			if Num(class) == 2 and Num(sub) and not NO_WEAPON[sub] then me.weapons[#me.weapons + 1] = sub end
		end
	end
	return me
end

local function Standing(faction)
	local C = _G.C_Reputation
	local d = C and C.GetFactionDataByID and Safe(C.GetFactionDataByID, faction)
	return type(d) == "table" and Num(d.reaction) or nil, type(d) == "table" and Str(d.name) or nil
end

--- Can you use it now? And, when you can't, what it needs, as a row says it ("needs First Aid 225"; a level is on the row).
function CN.Usable(it, me)
	if it.class and not (me.classID and Bit(it.class, me.classID - 1)) then return false end
	if it.level > me.level then return false end
	if it.skill and (me.skills[it.skill] or 0) < it.rank then
		local T = _G.C_TradeSkillUI
		local name = Str(Safe(T and T.GetTradeSkillDisplayName, it.skill))
		return false, name and L["needs %s"]:format(name .. " " .. it.rank) or nil
	end
	if it.faction then
		-- (the client counts Hated as 0, the game's answer as 1)
		local now, name = Standing(it.faction)
		if (now or 0) < it.standing + 1 then return false, name and L["needs %s"]:format(name) or nil end
	end
	if it.wield and me.weapons[1] then -- (nothing in hand: any stone, 1.15.14; a list without one looked like none exist)
		for _, sub in ipairs(me.weapons) do if Bit(it.wield, sub) then return true end end
		return false
	end
	return true
end

-- the client's amounts Terminal's weights (Upgrades.lua) have no word for, as ones they have: 10 health a Stamina, 15
-- mana an Intellect; a hit's damage as damage a second, at a weapon's middling 2.6 seconds
local AS = { maxhp = { "sta", 1 / 10 }, maxmana = { "int", 1 / 15 }, hit = { "dps", 1 / 2.6 }, hp5 = { "sta", 1 / 10 }, foe = { "sta", 1 } }
-- (a chance on hit, 1.15.15: its damage by how often it comes)
local STRIKE = { hitfire = "fire", hitfrost = "frost", hitshadow = "shadow", hitnature = "nature", hitarcane = "arcane", hitholy = "holy" }
for k in pairs(STRIKE) do AS[k] = AS.hit end
-- what's worth in a flask's health to one who isn't a tank: he's there to do something else with it
CN.FLASK_HEALTH = 0.6
local SUM = { heal = "hp", stone = "hp", bandage = "hp", food = "hp", mana = "mana", gem = "mana", drink = "mana", poison = "rank", lure = "fish" }

-- Terminal's own weights are one set for every level; a 1% of crit is 1% of all you hit for, so it grows as you do. They
-- fit about level 25; at 60 a crit is worth some 30 attack power (1.15.14: a level 60 fighter was given a stone of +8
-- damage over one of +2% crit). Weights you set, or Pawn's, are for the level they were made for: as they are.
CN.CRIT_AT = 25
function CN.Weights(level)
	local F = ns.Filters
	local w = F.MyWeights() or {}
	for _, list in pairs(F.ROLES) do
		for _, r in ipairs(list) do
			if r[2] == w then
				local out = {}
				for k, v in pairs(w) do out[k] = (k == "crit" or k == "spellcrit") and v * level / CN.CRIT_AT or v end
				return out
			end
		end
	end
	return w
end

--- What it's worth to you, and the stat most of that is; `w`: your weights; `had`: what others you take already give, by
--- stat (the highest of a stat counts, not both).
function CN.Score(it, w, had)
	local key = SUM[it.purpose]
	-- (a discolored potion's healing, less what it takes back)
	if key then return (it.gives[key] or 0) - (key == "hp" and it.gives.back or 0), key end
	if it.purpose == "protect" then
		local n, of = 0, nil
		for k, v in pairs(it.gives) do if v > n then n, of = v, k end end
		return n, of
	end
	local sum, most, of = 0, 0, nil
	-- (attack power for bow and blade both is one amount: a hunter's weights count each, 1.15.14)
	local ap, rap = it.gives.ap, it.gives.rap
	local both = ap and rap and ((w.rap or 0) * rap > (w.ap or 0) * ap and "ap" or "rap")
	-- (a stone's crit is the melee weapon's: nothing to one who shoots or casts)
	local shoots = it.purpose == "weapon" and ((w.rdps or 0) > (w.dps or 0) or (w.ap or 0) + (w.str or 0) + (w.agi or 0) == 0)
	local moment = it.purpose == "boost" -- (what comes back every five seconds is nothing in a potion's half minute)
	for k, v in pairs(it.gives) do
		local as = AS[k]
		if STRIKE[k] then v = v * (it.gives.pct or 0) / 100 end
		if k == "maxhp" and it.purpose == "flask" and (w.sta or 0) < 1 then v = v * CN.FLASK_HEALTH end
		if had and had[k] then v = math.max(0, v - had[k]) end
		if (k == "crit" and shoots) or k == both or (moment and (k == "mp5" or k == "hp5")) then v = 0 end
		local worth = as and (w[as[1]] or 0) * as[2] * v or (w[k] or 0) * v
		sum = sum + worth
		if worth > most then most, of = worth, k end
	end
	return sum, of
end

--- What Hyjal's flasks add there (1.15.15), beside a point of crit: avoiding a dodge or a parry first for a tank and a
--- rogue, crit for the rest, then hit (your gear has some), then haste. Nothing but a blow is dodged.
function CN.There(it, w, me)
	if not it.there then return nil end
	local k, crit = it.there[1], math.max(w.crit or 0, w.spellcrit or 0)
	local blows = (w.dps or 0) > 1 and (w.dps or 0) >= (w.rdps or 0)
	local share = k == "crit" and 1 or k == "tohit" and 0.8 or k == "haste" and 0.6
		or blows and ((me.class == "ROGUE" or (w.sta or 0) >= 1) and 1.1 or 0.9) or 0
	return it.there[2] * crit * share
end

----------------------------------------------------------------------
-- What it does, in words
----------------------------------------------------------------------

local G = ns.GameText
local function Stat(global, fallback) return G(global, fallback) end
local SCHOOL = { fire = Stat("STRING_SCHOOL_FIRE", "Fire"), frost = Stat("STRING_SCHOOL_FROST", "Frost"), nature = Stat("STRING_SCHOOL_NATURE", "Nature"),
	shadow = Stat("STRING_SCHOOL_SHADOW", "Shadow"), holy = Stat("STRING_SCHOOL_HOLY", "Holy"), arcane = Stat("STRING_SCHOOL_ARCANE", "Arcane") }
-- { stat, its name, "%" }, in the order said
local SAY = {
	{ "str", Stat("ITEM_MOD_STRENGTH_SHORT", "Strength") }, { "agi", Stat("ITEM_MOD_AGILITY_SHORT", "Agility") },
	{ "sta", Stat("ITEM_MOD_STAMINA_SHORT", "Stamina") }, { "int", Stat("ITEM_MOD_INTELLECT_SHORT", "Intellect") },
	{ "spi", Stat("ITEM_MOD_SPIRIT_SHORT", "Spirit") }, { "ap", Stat("ITEM_MOD_ATTACK_POWER_SHORT", "Attack Power") },
	{ "sp", Stat("ITEM_MOD_SPELL_POWER_SHORT", "Spell Power") }, { "heal", Stat("ITEM_MOD_SPELL_HEALING_DONE_SHORT", "Bonus Healing") },
	{ "crit", Stat("STAT_CRITICAL_STRIKE", "Critical Strike"), "%" }, { "spellcrit", L["Spell crit"], "%" },
	{ "hit", Stat("DAMAGE", "Damage") }, { "armor", Stat("ARMOR", "Armor") }, { "maxhp", Stat("HEALTH", "Health") }, { "maxmana", Stat("MANA", "Mana") },
	{ "mp5", Stat("ITEM_MOD_MANA_REGENERATION_SHORT", "Mana Regeneration") }, { "hp5", Stat("ITEM_MOD_HEALTH_REGENERATION_SHORT", "Health Regeneration") },
	{ "fish", Stat("PROFESSIONS_FISHING", "Fishing") },
}
for _, s in ipairs({ "fire", "frost", "nature", "shadow", "holy", "arcane" }) do SAY[#SAY + 1] = { s, L["%s damage"]:format(SCHOOL[s]) } end
local THERE = { crit = Stat("STAT_CRITICAL_STRIKE", "Critical Strike"), tohit = Stat("ITEM_MOD_HIT_RATING_SHORT", "Hit"),
	expertise = Stat("ITEM_MOD_EXPERTISE_RATING_SHORT", "Expertise"), haste = Stat("STAT_HASTE", "Haste") }
local HYJAL = 616 -- (the area's id: the game's own name for it)

--- "1,750 Health", "+25 Agility, +2% Critical Strike", "absorbs 2,600 Fire", "5%: 65 Fire Damage" (a chance on hit), "Mount Hyjal:
--- +2% Critical Strike".
function CN.Says(it)
	local g, out = it.gives, {}
	if g.hp then out[1] = ns.Thousands(g.hp + 0.5) .. " " .. Stat("HEALTH", "Health") end
	if g.mana then out[#out + 1] = ns.Thousands(g.mana + 0.5) .. " " .. Stat("MANA", "Mana") end
	if g.back then out[#out + 1] = L["then takes back %s"]:format(ns.Thousands(g.back + 0.5)) end
	for _, s in ipairs(SAY) do
		local n = g[s[1]]
		if n then out[#out + 1] = (n < 0 and "-" or "+") .. ns.Thousands(math.abs(n)) .. (s[3] or "") .. " " .. s[2] end
	end
	if g.rap and not g.ap then out[#out + 1] = "+" .. g.rap .. " " .. Stat("ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "Ranged Attack Power") end
	for s, name in pairs(SCHOOL) do if g["abs" .. s] then out[#out + 1] = L["absorbs %s"]:format(ns.Thousands(g["abs" .. s]) .. " " .. name) end end
	for k, s in pairs(STRIKE) do
		if g[k] then out[#out + 1] = (g.pct or 0) .. "%: " .. g[k] .. " " .. SCHOOL[s] .. " " .. Stat("DAMAGE", "Damage") end
	end
	if g.foe then out[#out + 1] = L["who hits you takes %d more damage a hit"]:format(g.foe) end
	if it.there then
		local place = Str(Safe(_G.C_Map and _G.C_Map.GetAreaInfo, HYJAL)) or "Mount Hyjal"
		out[#out + 1] = place .. ": +" .. it.there[2] .. "% " .. THERE[it.there[1]]
	end
	return table.concat(out, ", ")
end

----------------------------------------------------------------------
-- The rows
----------------------------------------------------------------------

local nameWait = ns.NameWait("supply")
CN.names = nameWait
-- (is:best is what gives you stats, 1.15.15, the player: no plain food, no bandages; MarkBest looks at those purposes only)
-- beside each pick, what does the same for you: up to MANY_INSTEAD, giving at least NEAR of what it gives (1.15.16)
CN.NEAR, CN.MANY_INSTEAD = 0.25, 2
CN.WORTH = 0.02 -- (one more buff is worth naming from a fiftieth of what the best one gives)
-- Elixirs, Juju and scrolls all count together, one for each thing they give, the highest of it (Wowhead's guides:
-- "Limit: 1 per buff type"; only flasks say in the game that you can have one). Beside them, one of each `group`.
local POOL = { elixir = true, buff = true, scroll = true }
-- What a class's own buff gives doesn't add to it (Fortitude, Arcane Intellect, Divine Spirit): no elixir for that alone
local CLASS_BUFF = { sta = math.huge, int = math.huge, spi = math.huge }
local STRIKING = { instantpoison = true, deadlypoison = true } -- (the poisons for damage; the others are for a purpose)
local EASE = { conjured = 1, vendor = 2, crafted = 3, quest = 4, drops = 5, holiday = 6 }
-- (what a blessing or a talent multiplies: before as much attack or spell power)
local ATTRIBUTE = { str = 1, agi = 1, sta = 1, int = 1, spi = 1 }
local function Link(e) return ns.ItemLink and ns.ItemLink(e.itemID) or e.link end
local function LinkInChat(e) ns.LinkInChat(Link(e)) end
local CHATBOX
local function Tooltip(e, t)
	local have = ns.Lockboxes.HaveLine(e.itemID)
	if have then t:AddLine(have, 0.8, 0.8, 0.8) end
	if e.needs then t:AddLine(e.needs, 1, 0.3, 0.3) end
	local AN = ns.Auctionator
	for _, o in ipairs(e.instead or {}) do
		local cost = AN and AN.On() and AN.CostOf(o.itemID)
		t:AddLine(L["or %s"]:format(o.name) .. ": " .. ns.Join(SEP, CN.Says(o.it), cost and ns.Money(cost) or nil), 0.8, 0.8, 0.8, true)
	end
end

--- What you're judged as: a tank (Stamina weighs as much as any attribute), a healer.
local function Tank(w) return (w.sta or 0) > 0 and w.sta >= math.max(w.str or 0, w.agi or 0, w.int or 0) end
local function Healer(w) return (w.heal or 0) > (w.sp or 0) end

local Stronger
--- Marks is:best among all the rows (`by`: { purpose: its rows, the strongest first }); `w`: your weights. Returns the jobs:
--- { pick, worth, second (Hyjal's flask, beside the other), options = { { e, n = its worth in the pick's place } } the best first }.
local function MarkBest(by, me, w)
	local function Can(e) return e.usableNow and e.score > 0 and (e.gotBy ~= "holiday" or e.have > 0) end -- (the holiday may be months away)
	-- what's left out of the count: what only keeps you alive is a tank's to look for, health everyone's but a healer's
	local had, jobs, taken = {}, {}, {}
	-- (`worth`: what one is worth in the pick's place; the options are looked for once every pick is made)
	local function Job(pick, rows, worth, second)
		if pick and not taken[pick] then taken[pick] = true; jobs[#jobs + 1] = { pick = pick, rows = rows, Worth = worth, second = second } end
	end
	if not Tank(w) then
		had.sta, had.armor, had.hp5, had.foe = math.huge, math.huge, math.huge, math.huge
		if Healer(w) then had.maxhp = math.huge end
	end
	if (w.spi or 0) < 0.25 then had.spi = math.huge end -- (a fighter's Spirit: no brew for it)
	local function First(purpose, worth, group)
		local pick, most = nil, 0
		for _, e in ipairs(by[purpose] or {}) do
			local n = Can(e) and e.group == (group or false) and worth(e) or 0
			if n > most then pick, most = e, n end
		end
		if pick then
			pick.best = true
			Job(pick, by[purpose], function(e) return e.group == (group or false) and worth(e) or 0 end)
		end
		return pick, most
	end
	local function Own(e) return e.score end
	local function Adds(e) return CN.Score(e, w, had) end

	-- a flask; and, when it's another, the one for Hyjal's raids
	local flask, most = First("flask", Own)
	for _, e in ipairs(by.flask or {}) do
		local n = Can(e) and e.there and e.score + e.there or 0
		if n > most then flask, most = e, n end
	end
	if flask then flask.best = true; Job(flask, by.flask, Own, true) end

	-- the strongest for each weapon in hand: a sword's stone isn't a mace's
	if me.weapons[1] then
		for _, sub in ipairs(me.weapons) do First("weapon", function(e) return (not e.wield or Bit(e.wield, sub)) and e.score or 0 end) end
	else First("weapon", Own) end
	local seen = {}
	for _, e in ipairs(by.poison or {}) do
		if STRIKING[e.family] and Can(e) and not seen[e.family] then
			seen[e.family], e.best = true, true
			Job(e, by.poison, function(o) return o.family == e.family and o.score or 0 end)
		end
	end
	for _, purpose in ipairs({ "fed", "boost" }) do if not First(purpose, Adds) then First(purpose, Own) end end

	-- the buffs that count together: each next one by what it adds to those before it
	local pool, first = {}, 0
	for _, purpose in ipairs({ "elixir", "buff", "scroll" }) do
		for _, e in ipairs(by[purpose] or {}) do if Can(e) and not e.group then pool[#pool + 1] = e end end
	end
	-- (what those of `set` but `skip` give, on top of `had`; `own`: a class's own buffs count as there)
	local function Beside(set, skip, own)
		local h = {}
		for k, v in pairs(had) do h[k] = v end
		for _, e in ipairs(set) do
			if e ~= skip then for k, v in pairs(e.gives) do h[k] = math.max(h[k] or 0, v) end end
		end
		if own then for k, v in pairs(CLASS_BUFF) do h[k] = v end end
		return h
	end
	-- (without the ones the others make needless: the Grizzly's Strength under Juju Power's, its crit the Mongoose's)
	local function Needed(set)
		local out = {}
		for i, e in ipairs(set) do out[i] = e end
		while true do
			local at, least = nil, math.huge
			for j, e in ipairs(out) do
				if e.score < least and CN.Score(e, w, Beside(out, e, true)) <= first * CN.WORTH then at, least = j, e.score end
			end
			if not at then return out end
			table.remove(out, at)
		end
	end
	local function Worth(set) -- (all of them together, a stat once)
		local all = { purpose = "elixir", gives = {} }
		for _, e in ipairs(set) do for k, v in pairs(e.gives) do all.gives[k] = math.max(all.gives[k] or 0, v) end end
		return CN.Score(all, w, Beside({}, nil, true))
	end
	local set = {}
	while true do
		local h, brings = Beside(set), Beside(set, nil, true)
		local pick, best = nil, 0
		for _, e in ipairs(pool) do
			local n = CN.Score(e, w, brings) > first * CN.WORTH and CN.Score(e, w, h) or 0
			if n > best then pick, best = e, n end
		end
		if not pick then break end
		if first == 0 then first = best end
		set[#set + 1] = pick
	end
	-- (without the needless ones; or one that does the work of two: the Mongoose for the Grizzly's crit and Cunning's Agility)
	for _, e in ipairs(pool) do
		local with = { e }
		for _, o in ipairs(set) do if o ~= e then with[#with + 1] = o end end
		with = Needed(with)
		if #with < #set and Worth(with) >= Worth(set) * (1 - CN.WORTH) then set = with end
	end
	for _, e in ipairs(set) do
		e.best = true
		local beside = Beside(set, e, true)
		Job(e, pool, function(o) return CN.Score(o, w, beside) end)
	end
	-- (a mage's own on the weapon beside the oil, when it does something for a spell)
	First("weapon", function(e) return e.score > first * CN.WORTH and e.score or 0 end, "imbue")
	local brew = { spi = had.spi } -- (a fighter's Spirit is nothing here either: 1.15.16)
	for _, group in ipairs({ "blasted", "drink", "proc" }) do
		First("buff", function(e) local n = CN.Score(e, w, brew) return n > first * CN.WORTH and n or 0 end, group)
	end

	-- (made for others: the Whale's Spirit beside its crit, to a warrior; true, but not what anyone would drink for it.
	-- A hunter's Mongoose isn't the Owl's Intellect either, though both do something)
	local function Kinds(g) return (g.str or 0) > 0 or (g.agi or 0) > 0, (g.int or 0) > 0 or (g.spi or 0) > 0 end
	local function Foreign(e, pick)
		local body, mind = Kinds(pick.gives)
		local isBody, isMind = Kinds(e.gives)
		if (body and not mind and isMind and not isBody) or (mind and not body and isBody and not isMind) then return true end
		for k in pairs(ATTRIBUTE) do
			if k ~= "sta" and (e.gives[k] or 0) > 0 and not pick.gives[k] and (w[k] or 0) < 0.25 then return true end
		end
		return false
	end
	for _, job in ipairs(jobs) do
		local options, rows, Worth = {}, job.rows, job.Worth
		job.worth, job.options, job.rows, job.Worth = Worth(job.pick), options, nil, nil
		for _, e in ipairs(rows) do
			-- (its whole score first: beside the others it's never worth more)
			local least = job.worth * CN.NEAR
			local n = not e.best and e.score >= least and Can(e) and not Foreign(e, job.pick) and Worth(e) or 0
			if n > 0 and n >= least then options[#options + 1] = { e = e, n = n } end
		end
		table.sort(options, function(a, b) if a.n ~= b.n then return a.n > b.n end return Stronger(a.e, b.e) end)
	end
	jobs.by = by
	return jobs
end

function Stronger(a, b)
	if a.usableNow ~= b.usableNow then return a.usableNow end
	if a.score ~= b.score then return a.score > b.score end
	local x, y = ATTRIBUTE[a.mainStat] or 0, ATTRIBUTE[b.mainStat] or 0
	if x ~= y then return x > y end
	if a.conjured ~= b.conjured then return a.conjured end
	if a.carried ~= b.carried then return a.carried end
	if a.have ~= b.have then return a.have < b.have end
	if a.ease ~= b.ease then return a.ease < b.ease end
	if a.level ~= b.level then return a.level > b.level end
	return a.itemID < b.itemID
end

--- A row's detail; a pick's (`instead`: "or Elixir of Giants, Scroll of Strength IV") says those in its level's place.
local function Detail(e, instead)
	return ns.Join(SEP, CN.LABEL[e.purpose], CN.Says(e.it), instead, e.needs, not instead and e.level > 1 and L["Lv %d"]:format(e.level) or nil,
		e.have > 0 and "x" .. e.have .. (e.carried and "" or SEP .. L["bank"]) or nil, e.gotBy and CN.FROM[e.gotBy] or nil)
end

--- @supply's rows: one an item and purpose, by purpose, the strongest you can use first.
function CN.Rows()
	CHATBOX = CHATBOX or ns.ChatBoxSpec(Link)
	local me, F, LB = CN.Me(), ns.Filters, ns.Lockboxes
	local w = CN.Weights(me.level)
	local I = ns.Integrations
	local getIcon = C_Item and C_Item.GetItemIconByID
	local out, list, by = {}, {}, {}
	local function Close()
		if #list == 0 then return end
		table.sort(list, Stronger)
		by[list[1].purpose] = list
		for _, e in ipairs(list) do e.strongest = #out + 1; out[#out + 1] = e end
		list = {}
	end
	local last
	for _, it in ipairs(CN.Items()) do
		if it.purpose ~= last then Close(); last = it.purpose end
		local bags, bank = LB.Counts(it.id)
		local source = CN.From(it)
		-- (what a mage makes is a mage's to have, a rogue's poisons a rogue's; the rest anyone's)
		local got = source or (source == nil and not it.season)
		if source == "conjured" then got = me.class == (it.purpose == "stone" and "WARLOCK" or "MAGE") end
		-- (a name the game hasn't loaded is Questie's meanwhile: 1.15.14, an item without one was left out, unsaid)
		local name = (got or bags + bank > 0) and (nameWait.Name(it.id) or I and I.ItemField and Str(I.ItemField(it.id, "name")))
		if name then
			local now, needs = CN.Usable(it, me)
			-- (what only a quest gives, and you have none: from the level the quest takes, 1.15.14)
			local level = it.level
			if source == "quest" and bags + bank == 0 then level = math.max(level, QuestLevel(it.id)) end
			if level > me.level then now = false end
			local score, main = CN.Score(it, w)
			local label = CN.LABEL[it.purpose]
			local row = {
				key = it.id .. ":" .. it.purpose, kind = "supply", name = name, _lname = Lower(name), itemID = it.id, link = "item:" .. it.id,
				icon = getIcon and Safe(getIcon, it.id) or nil, level = level,
				purpose = it.purpose, onWeapon = it.purpose == "weapon" and ((it.gives.hit or it.wield and it.gives.crit and not it.group) and "sharpen" or "oil") or false, gives = it.gives, family = it.family,
				group = it.group or false, there = CN.There(it, w, me),
				wield = it.wield, gotBy = source, ease = EASE[source] or 9, mainStat = main, score = score,
				usableNow = now, needs = needs, conjured = it.conjured == true, carried = bags > 0, have = bags + bank, best = false,
				it = it, text = Lower(label), tipMore = Tooltip,
				secondary = LinkInChat, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
			}
			row.detail = Detail(row)
			if bags > 0 then row = ns.Bags.Pressed(row, LB.Show) else row.activate, row.staysOpen = LB.Show, true end
			list[#list + 1] = row
		end
	end
	Close()
	CN.jobs = MarkBest(by, me, w)
	for _, job in ipairs(CN.jobs) do
		local e, names = job.pick, {}
		for i = 1, math.min(CN.MANY_INSTEAD, #job.options) do
			e.instead = e.instead or {}
			e.instead[i], names[i] = job.options[i].e, job.options[i].e.name
		end
		if names[1] then e.detail = Detail(e, L["or %s"]:format(table.concat(names, ", "))) end
	end
	return out
end

----------------------------------------------------------------------
-- Cheap and good (1.15.16): is:cheap, what each job of the best set costs least for what it gives
----------------------------------------------------------------------

CN.GOOD = 0.5 -- (at least half as strong as the strongest)
CN.FEW = 3 -- (this many are never thinned out for their price)

--- The cheap set: { by = { row's key: { e, cost, pick } }, total, dear = { those that cost more than all the rest
--- together }, unpriced = { picks with no price }, vendor = { those a vendor sells, for how much isn't known } }; nil without TradeSkillMaster or Auctionator. For each pick the one of
--- it and its options that gives most for its price; one with no price only when you have it, or a vendor sells it.
--- One still dearer than all the rest together gives way to a weaker one (CN.NEAR), or is left out.
local cheap, cheapFor, cheapStamp, cheapUntil
function CN.Cheap()
	local AN, F, jobs = ns.Auctionator, ns.Filters, CN.jobs
	if not (jobs and AN and AN.On()) then return nil end
	if cheap and cheapFor == jobs and cheapStamp == AN.Stamp() then
		if not cheapUntil then return cheap end
		-- (worked out before every item was in: the same for this search's other rows, not for the next)
		if (GetTime() or 0) < cheapUntil then F.loading = true return cheap end
	end
	local was = F.loading
	F.loading = nil
	local out, list, taken = { by = {}, total = 0, dear = {}, unpriced = {}, vendor = {} }, {}, {}
	-- what gives most for its price of a job's, at least `share` of the pick's worth (`under`: costing less)
	local function Value(job, share, under)
		local found, most, free = nil, 0, nil
		local function Look(e, n)
			if taken[e] or n < job.worth * share then return end
			local cost = AN.CostOf(e.itemID)
			if cost then
				if n / math.max(cost, 1) > most and cost < (under or math.huge) then found, most = { e = e, cost = cost, job = job, pick = job.pick }, n / math.max(cost, 1) end
			elseif not free and (e.have > 0 or e.conjured or e.gotBy == "vendor") then free = { e = e, job = job, pick = job.pick } end
		end
		Look(job.pick, job.worth)
		for _, o in ipairs(job.options) do Look(o.e, o.n) end
		return found or free
	end
	for _, job in ipairs(jobs) do
		if not job.second then
			local found = Value(job, CN.GOOD)
			if found then
				taken[found.e], list[#list + 1], out.total = true, found, out.total + (found.cost or 0)
			else out.unpriced[#out.unpriced + 1] = job.pick end
		end
	end
	-- (a flask at a hundred gold isn't cheap, though nothing else does its job; the Mongoose at eight gives way to a
	-- weaker one, when there is one)
	local function Dearer(a, b) if (a.cost or 0) ~= (b.cost or 0) then return (a.cost or 0) > (b.cost or 0) end return a.e.itemID < b.e.itemID end
	table.sort(list, Dearer)
	-- (counted with a price: what a vendor sells for nobody knows how much made everything priced look dear, 1.15.17)
	local priced = 0
	for _, x in ipairs(list) do if x.cost then priced = priced + 1 end end
	while priced > CN.FEW and (list[1].cost or 0) > out.total - (list[1].cost or 0) do
		local x = table.remove(list, 1)
		out.total = out.total - x.cost
		local less = not x.first and Value(x.job, CN.NEAR, x.cost)
		if less then
			less.first, taken[less.e] = x, true
			list[#list + 1], out.total = less, out.total + (less.cost or 0)
			table.sort(list, Dearer)
		else out.dear[#out.dear + 1] = x.first or x end
		if not (less and less.cost) then priced = priced - 1 end
	end
	-- (one that only gives what others of the set now give as much of: the Strength scroll under the Grizzly)
	local function Covered(x)
		if x.e.group or not POOL[x.e.purpose] then return false end
		for k, v in pairs(x.e.gives) do
			local best = 0
			for _, o in ipairs(list) do
				if o ~= x and not o.e.group and POOL[o.e.purpose] then best = math.max(best, o.e.gives[k] or 0) end
			end
			if v > best then return false end
		end
		return true
	end
	for i = #list, 1, -1 do
		if Covered(list[i]) then out.total = out.total - (list[i].cost or 0); table.remove(list, i) end
	end
	for _, x in ipairs(list) do
		out.by[x.e.key] = x
		if not x.cost and x.e.have == 0 and not x.e.conjured then out.vendor[#out.vendor + 1] = x.e end
	end
	-- (an item the game hasn't sent yet: worked out again once it has)
	cheap, cheapFor, cheapStamp, cheapUntil = out, jobs, AN.Stamp(), F.loading and (GetTime() or 0) + 0.1 or nil
	F.loading = F.loading or was
	return out
end

--- At least half as strong as the strongest of its purpose you can use: for you, or (`stat`) by what it gives of one.
function CN.Strong(e, stat)
	local jobs = CN.jobs
	if not (jobs and e.usableNow) then return false end
	local function Of(x) return stat and (x.gives[stat] or x.gives["abs" .. stat] or x.gives["hit" .. stat] or stat == "ap" and x.gives.rap or 0) or x.score end
	jobs.tops = jobs.tops or {}
	local at = e.purpose .. (stat or "")
	if not jobs.tops[at] then
		local top = 0
		for _, x in ipairs(jobs.by[e.purpose] or {}) do if x.usableNow then top = math.max(top, Of(x)) end end
		jobs.tops[at] = top
	end
	return Of(e) > 0 and Of(e) >= jobs.tops[at] * CN.GOOD
end

ns:RegisterProvider("supply", {
	label = L["Supply"], color = "ffd8c45a",
	aliases = { "supply", "supplies" },
	explicit = true, lazy = true, idleDrop = 600,
	events = { "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED", "PLAYER_EQUIPMENT_CHANGED",
		"PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "CHARACTER_POINTS_CHANGED", "UPDATE_FACTION" }, guard = 1,
	-- (without Questie's names, an item the game hasn't loaded has none yet)
	busy = function() return nameWait.count > 0 and not Questie() and L["Loading item names..."] or nil end,
	onDrop = function() CN.jobs, cheap, cheapFor = nil, nil, nil end,
	collect = CN.Rows,
})
