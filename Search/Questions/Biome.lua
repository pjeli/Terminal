local ns = select(2, ...)
local L = ns.L

-- What area type ("biome") a place is (1.9.3, the player: "What biome am I in?", then "I should also be able to ask
-- 'what biome is X' and get results, where X is a zone / sub-zone name"). WoW Forever's items with a bonus "in Haunted
-- areas" are spells the game lets work only inside a list of areas: those lists, from the client's own tables
-- (tests/gen_data.py biomes; docs/DATA_SOURCES.md). A place counts when it or an area it's in is on a list (Goldshire
-- is in Elwynn Forest). Only ids are carried: every name is the game's, in the client's language (C_Map.GetAreaInfo).
-- Areas the client has no name for can't be told by name. The game has no list of Volcanic areas.
--   "what biome am i in", "my biome", "biome here"        where you stand (the subzone, else the zone)
--   "what biome is duskwood", "goldshire biome"            a zone or subzone by name (part of a name: each place)
--   bonus:here                                             gear with a bonus where you stand (Search/Filters/Bonus.lua)

local Safe, Str, Norm = ns.Safe, ns.Str, ns.Norm

local BI = {}
ns.Biome = BI

-- generated: tests/gen_data.py biomes (do not edit by hand)
BI.GROUPS = {
	-- AreaGroup 9161: needed by 21 spells (1287704 "Authority"); 56 areas, 0 without a name in AreaTable
	forest = {
		1, 8, 10, 11, 12, 15, 16, 28, 33, 35, 38, 40, 44, 45, 47, 85, 130, 139, 141, 148, 209, 215, 267, 331, 357,
		361, 406, 489, 490, 493, 616, 618, 1519, 1657, 1977, 2557, 2597, 3277, 3358, 16554, 16591, 16593, 16597,
		16603, 16606, 16638, 16651, 16667, 16732, 16756, 16842, 16870, 17065, 17183, 17185, 17188,
	},
	-- AreaGroup 9162: needed by 2 spells (1306672 "Sporebloom"); 18 areas, 0 without a name in AreaTable
	swamp = {
		8, 11, 15, 148, 357, 490, 718, 1477, 2100, 16550, 16591, 16667, 16732, 16805, 17183, 17185, 17187, 17188,
	},
	-- AreaGroup 9163: needed by 1 spell (1306632 "Fallen Grove Walker"); 26 areas, 0 without a name in AreaTable
	wasteland = {
		3, 4, 14, 17, 28, 40, 41, 46, 51, 85, 130, 139, 361, 405, 440, 491, 722, 1176, 1377, 1497, 1637, 2017,
		16611, 16651, 17181, 17182,
	},
	-- AreaGroup 9202: needed by 3 spells (1307199 "Loop of Lingering Echoes"); 31 areas, 0 without a name in AreaTable
	haunted = {
		8, 10, 28, 41, 85, 130, 139, 209, 361, 722, 796, 1176, 1477, 1497, 1977, 2017, 2057, 2100, 2557, 3456,
		16394, 16550, 16590, 16611, 16651, 16756, 16805, 16919, 17065, 17180, 17191,
	},
	-- AreaGroup 9165: needed by 3 spells (1306699 "Living Granite"); 28 areas, 0 without a name in AreaTable
	mountainous = {
		1, 3, 16, 17, 25, 33, 36, 38, 41, 44, 45, 46, 47, 51, 215, 267, 400, 406, 616, 618, 1638, 2597, 3358,
		16554, 16593, 16597, 16842, 16870,
	},
	-- AreaGroup 9164: needed by 4 spells (1306905 "Fang of the Forlorn"); 8 areas, 0 without a name in AreaTable
	snowy = {
		1, 36, 618, 2597, 16587, 17179, 17184, 17186,
	},
	-- AreaGroup 9097: needed by 2 spells (1294646 "The Desert Rose"); 17 areas, 0 without a name in AreaTable
	desert = {
		3, 4, 14, 17, 400, 405, 440, 1176, 1337, 1377, 1637, 3428, 3429, 3478, 16017, 16076, 16115,
	},
	-- AreaGroup 9326: needed by 1 spell (1320332 "Black Horn Necklace"); 52 areas, 0 without a name in AreaTable
	stronghold = {
		25, 35, 209, 491, 717, 719, 721, 722, 796, 976, 1176, 1337, 1477, 1497, 1519, 1537, 1581, 1583, 1584, 1637,
		1638, 1657, 1977, 2017, 2057, 2255, 2557, 2677, 3277, 3428, 3429, 3456, 3478, 16076, 16394, 16544, 16550,
		16554, 16558, 16560, 16603, 16611, 16620, 16638, 16756, 16842, 16919, 17065, 17181, 17182, 17184, 17191,
	},
	-- AreaGroup 9324: needed by 1 spell (1318480 "Royal Seal of Eldre'Thalas"); 25 areas, 0 without a name in AreaTable
	cavern = {
		717, 718, 721, 1337, 1497, 1537, 1581, 1583, 1584, 2100, 2159, 2437, 2677, 2717, 16554, 16620, 16805,
		16871, 16919, 17179, 17180, 17181, 17182, 17184, 17186,
	},
	-- volcanic: no spell of this area type needs a list of areas
}
-- every named area (AreaTable) and the area it's in (0: none), in pairs
BI.PARENTS = {
	1, 0, 2, 40, 3, 0, 4, 0, 7, 33, 8, 0, 9, 12, 10, 0, 11, 0, 12, 0, 13, 10, 14, 0, 15, 0, 16, 0, 17, 0, 18,
	12, 19, 33, 20, 40, 21, 0, 22, 0, 23, 12, 24, 12, 25, 0, 26, 40, 28, 0, 30, 0, 32, 10, 33, 0, 34, 12, 35,
	33, 36, 0, 37, 33, 38, 0, 40, 0, 41, 0, 42, 10, 43, 33, 44, 0, 45, 0, 46, 0, 47, 0, 49, 22, 51, 0, 53, 12,
	54, 12, 55, 12, 56, 12, 57, 12, 59, 12, 60, 12, 61, 12, 62, 12, 63, 12, 64, 12, 65, 0, 66, 0, 67, 0, 68, 44,
	69, 44, 70, 44, 71, 44, 72, 4, 73, 4, 74, 8, 75, 8, 76, 8, 77, 1, 80, 12, 81, 22, 82, 22, 83, 22, 84, 22,
	85, 0, 86, 12, 87, 12, 88, 12, 89, 12, 91, 12, 92, 12, 93, 10, 94, 10, 95, 44, 96, 44, 97, 44, 98, 44, 99,
	33, 100, 33, 101, 33, 102, 33, 103, 33, 104, 33, 105, 33, 106, 33, 107, 40, 108, 40, 109, 40, 111, 40, 113,
	40, 115, 40, 116, 8, 117, 33, 118, 11, 120, 12, 121, 10, 122, 33, 123, 33, 125, 33, 126, 33, 127, 33, 128,
	33, 129, 33, 130, 0, 131, 1, 132, 1, 133, 1, 134, 1, 135, 1, 136, 1, 137, 1, 138, 1, 139, 0, 141, 0, 142,
	38, 143, 38, 144, 38, 145, 38, 146, 38, 147, 38, 148, 0, 149, 38, 150, 11, 151, 0, 152, 85, 153, 85, 154,
	85, 155, 85, 156, 85, 157, 85, 158, 85, 159, 85, 160, 85, 161, 85, 162, 85, 163, 85, 164, 85, 165, 85, 166,
	85, 167, 85, 168, 85, 169, 85, 170, 0, 172, 130, 173, 85, 186, 141, 187, 141, 188, 141, 189, 1, 190, 28,
	192, 28, 193, 28, 195, 28, 196, 28, 197, 28, 198, 28, 199, 28, 200, 28, 201, 28, 202, 28, 203, 28, 204, 130,
	205, 11, 206, 0, 207, 0, 208, 0, 209, 0, 210, 0, 211, 1, 212, 1, 213, 130, 214, 0, 215, 0, 219, 40, 220,
	215, 221, 215, 222, 215, 223, 215, 224, 215, 225, 215, 226, 130, 227, 130, 228, 130, 229, 130, 230, 130,
	231, 130, 232, 130, 233, 130, 235, 130, 236, 130, 237, 130, 238, 130, 239, 130, 240, 130, 241, 10, 242, 10,
	243, 10, 244, 10, 245, 10, 246, 51, 247, 51, 249, 46, 250, 46, 251, 46, 252, 46, 253, 46, 254, 46, 255, 46,
	256, 141, 257, 141, 258, 141, 259, 141, 260, 141, 261, 141, 262, 141, 263, 141, 264, 141, 265, 141, 266,
	141, 267, 0, 268, 0, 269, 0, 271, 267, 272, 267, 275, 267, 276, 0, 277, 36, 278, 36, 279, 36, 280, 36, 281,
	36, 282, 36, 283, 36, 284, 36, 285, 267, 286, 267, 287, 267, 288, 267, 289, 267, 290, 267, 293, 0, 294, 267,
	295, 267, 296, 0, 297, 33, 298, 11, 299, 11, 300, 8, 301, 33, 302, 33, 303, 33, 305, 130, 306, 130, 307, 47,
	308, 0, 309, 11, 310, 33, 311, 33, 312, 33, 313, 45, 314, 45, 315, 45, 316, 45, 317, 45, 318, 45, 320, 45,
	321, 45, 322, 45, 323, 45, 324, 45, 325, 45, 326, 45, 327, 45, 328, 45, 330, 0, 331, 0, 332, 0, 333, 45,
	334, 45, 335, 45, 336, 45, 337, 3, 338, 3, 339, 3, 340, 3, 341, 3, 342, 3, 343, 3, 344, 3, 345, 3, 346, 3,
	347, 3, 348, 47, 349, 47, 350, 47, 351, 47, 352, 47, 353, 47, 354, 47, 355, 47, 356, 47, 357, 0, 358, 215,
	359, 17, 360, 215, 361, 0, 362, 14, 363, 14, 364, 14, 365, 14, 366, 14, 367, 14, 368, 14, 369, 14, 370, 14,
	371, 14, 372, 14, 373, 14, 374, 14, 375, 14, 377, 0, 378, 17, 379, 17, 380, 17, 381, 17, 382, 17, 383, 17,
	384, 17, 385, 17, 386, 17, 387, 17, 388, 17, 390, 17, 391, 17, 392, 17, 393, 14, 394, 0, 395, 394, 396, 215,
	397, 215, 398, 215, 399, 215, 400, 0, 401, 17, 403, 15, 404, 215, 405, 0, 406, 0, 407, 14, 408, 0, 409, 0,
	410, 14, 411, 331, 412, 331, 413, 331, 414, 331, 415, 331, 416, 331, 417, 331, 418, 331, 419, 331, 420, 331,
	421, 331, 422, 331, 424, 331, 425, 331, 426, 331, 427, 331, 428, 331, 429, 331, 430, 331, 431, 331, 432,
	331, 433, 331, 434, 331, 435, 331, 436, 331, 437, 331, 438, 331, 439, 400, 440, 0, 441, 331, 442, 148, 443,
	148, 444, 148, 445, 148, 446, 148, 447, 148, 448, 148, 449, 148, 450, 148, 452, 148, 453, 148, 454, 148,
	455, 148, 456, 148, 457, 0, 458, 17, 459, 85, 460, 406, 461, 406, 463, 406, 464, 406, 465, 406, 466, 406,
	467, 406, 468, 406, 469, 406, 470, 215, 471, 215, 472, 215, 473, 215, 474, 215, 475, 215, 476, 215, 477, 33,
	478, 141, 479, 400, 480, 400, 481, 400, 482, 400, 483, 400, 484, 400, 485, 400, 486, 400, 487, 400, 488,
	400, 489, 357, 490, 0, 491, 0, 492, 10, 493, 0, 495, 0, 496, 15, 497, 15, 498, 15, 499, 15, 500, 15, 501,
	15, 502, 15, 503, 15, 504, 15, 505, 15, 506, 15, 507, 15, 508, 15, 509, 15, 510, 15, 511, 15, 512, 15, 513,
	15, 514, 15, 515, 15, 516, 15, 517, 15, 518, 15, 536, 10, 537, 490, 538, 490, 539, 490, 540, 490, 541, 490,
	542, 490, 543, 490, 556, 38, 576, 10, 596, 405, 597, 405, 598, 405, 599, 405, 600, 405, 602, 405, 603, 405,
	604, 405, 606, 405, 607, 405, 608, 405, 609, 405, 616, 0, 618, 0, 636, 406, 637, 215, 638, 14, 639, 14, 640,
	14, 656, 493, 657, 8, 676, 0, 696, 141, 697, 141, 698, 141, 699, 141, 700, 141, 701, 141, 702, 141, 716, 1,
	717, 0, 718, 0, 719, 0, 720, 17, 721, 0, 722, 0, 736, 141, 796, 0, 797, 12, 798, 12, 799, 10, 800, 1, 801,
	1, 802, 1, 803, 1, 804, 1, 805, 1, 806, 1, 807, 1, 808, 1, 809, 1, 810, 85, 811, 85, 812, 85, 813, 28, 814,
	14, 815, 17, 816, 14, 817, 14, 818, 215, 819, 215, 820, 215, 821, 215, 836, 11, 837, 38, 838, 38, 839, 38,
	856, 10, 876, 0, 877, 17, 878, 16, 879, 331, 880, 45, 881, 11, 896, 267, 916, 40, 917, 40, 918, 40, 919, 40,
	920, 40, 921, 40, 922, 40, 923, 38, 924, 38, 925, 38, 926, 130, 927, 130, 928, 130, 936, 38, 956, 0, 976,
	440, 977, 440, 978, 440, 979, 440, 980, 440, 981, 440, 982, 440, 983, 440, 984, 440, 985, 440, 986, 440,
	987, 440, 988, 440, 989, 440, 990, 440, 991, 440, 992, 440, 996, 44, 997, 44, 998, 44, 999, 44, 1000, 44,
	1001, 44, 1002, 44, 1016, 11, 1017, 11, 1018, 11, 1019, 139, 1020, 11, 1021, 11, 1022, 11, 1023, 11, 1024,
	11, 1025, 11, 1036, 11, 1037, 11, 1038, 11, 1039, 11, 1056, 267, 1057, 267, 1076, 406, 1097, 10, 1098, 10,
	1099, 357, 1100, 357, 1101, 357, 1102, 357, 1103, 357, 1104, 357, 1105, 357, 1106, 357, 1107, 357, 1108,
	357, 1109, 357, 1110, 357, 1111, 357, 1112, 357, 1113, 357, 1114, 357, 1115, 357, 1116, 357, 1117, 357,
	1118, 357, 1119, 357, 1120, 357, 1121, 357, 1136, 357, 1137, 357, 1156, 17, 1157, 17, 1176, 0, 1196, 0,
	1216, 16, 1217, 16, 1218, 16, 1219, 16, 1220, 16, 1221, 16, 1222, 16, 1223, 16, 1224, 16, 1225, 16, 1226,
	16, 1227, 16, 1228, 16, 1229, 16, 1230, 16, 1231, 16, 1232, 16, 1233, 16, 1234, 16, 1235, 16, 1236, 16,
	1237, 16, 1256, 16, 1276, 331, 1277, 406, 1296, 14, 1297, 14, 1316, 17, 1336, 440, 1337, 0, 1338, 130, 1339,
	36, 1357, 36, 1377, 0, 1397, 0, 1417, 0, 1437, 4, 1438, 4, 1439, 4, 1440, 4, 1441, 4, 1442, 51, 1443, 51,
	1444, 51, 1445, 51, 1446, 51, 1457, 4, 1477, 0, 1497, 0, 1517, 3, 1518, 40, 1519, 0, 1537, 0, 1557, 400,
	1577, 33, 1578, 33, 1579, 0, 1580, 1579, 1581, 0, 1582, 1581, 1583, 0, 1584, 0, 1597, 17, 1598, 17, 1599,
	17, 1600, 17, 1601, 17, 1602, 17, 1603, 17, 1617, 1519, 1637, 0, 1638, 0, 1639, 1638, 1640, 1638, 1641,
	1638, 1657, 0, 1658, 1657, 1659, 1657, 1660, 1657, 1661, 1657, 1662, 1657, 1677, 36, 1678, 36, 1679, 36,
	1680, 36, 1681, 36, 1682, 36, 1683, 36, 1684, 36, 1697, 17, 1698, 17, 1699, 17, 1700, 17, 1701, 17, 1702,
	17, 1703, 17, 1704, 17, 1717, 17, 1718, 17, 1737, 33, 1738, 33, 1739, 33, 1740, 33, 1741, 33, 1742, 33,
	1757, 33, 1758, 33, 1759, 33, 1760, 33, 1761, 361, 1762, 361, 1763, 361, 1764, 361, 1765, 361, 1766, 361,
	1767, 361, 1768, 361, 1769, 361, 1770, 361, 1771, 361, 1777, 8, 1778, 8, 1779, 8, 1780, 8, 1797, 8, 1798, 8,
	1817, 8, 1837, 45, 1857, 45, 1858, 45, 1877, 3, 1878, 3, 1879, 3, 1880, 47, 1881, 47, 1882, 47, 1883, 47,
	1884, 47, 1885, 47, 1886, 47, 1887, 47, 1897, 3, 1898, 3, 1917, 47, 1937, 440, 1938, 440, 1939, 440, 1940,
	440, 1941, 0, 1942, 490, 1943, 490, 1957, 51, 1958, 51, 1959, 51, 1977, 0, 1978, 8, 1997, 361, 1998, 361,
	2017, 0, 2037, 0, 2057, 0, 2077, 148, 2078, 148, 2079, 15, 2097, 400, 2098, 10, 2099, 44, 2100, 0, 2101, 38,
	2102, 1, 2103, 11, 2104, 11, 2117, 85, 2118, 85, 2119, 85, 2137, 215, 2138, 17, 2157, 17, 2158, 15, 2159, 0,
	2160, 406, 2161, 10, 2177, 33, 2197, 1638, 2198, 405, 2217, 405, 2237, 400, 2238, 400, 2239, 400, 2240, 400,
	2241, 618, 2242, 618, 2243, 618, 2244, 618, 2245, 618, 2246, 618, 2247, 618, 2248, 618, 2249, 618, 2250,
	618, 2251, 618, 2252, 618, 2253, 618, 2254, 618, 2255, 618, 2256, 618, 2257, 0, 2258, 139, 2259, 139, 2260,
	139, 2261, 139, 2262, 139, 2263, 139, 2264, 139, 2265, 139, 2266, 139, 2267, 139, 2268, 139, 2269, 139,
	2270, 139, 2271, 139, 2272, 139, 2273, 139, 2274, 139, 2275, 139, 2276, 139, 2277, 139, 2278, 139, 2279,
	139, 2280, 0, 2297, 28, 2298, 28, 2299, 139, 2300, 440, 2301, 331, 2302, 15, 2303, 400, 2317, 440, 2318, 15,
	2319, 17, 2320, 14, 2321, 16, 2322, 141, 2323, 357, 2324, 405, 2325, 331, 2326, 148, 2337, 14, 2338, 33,
	2339, 33, 2357, 331, 2358, 331, 2359, 331, 2360, 331, 2361, 493, 2362, 493, 2363, 493, 2364, 40, 2365, 11,
	2366, 0, 2367, 0, 2368, 2367, 2369, 2367, 2370, 2367, 2371, 2367, 2372, 2367, 2373, 2367, 2374, 2367, 2375,
	2367, 2376, 2367, 2377, 2367, 2378, 2367, 2379, 2367, 2397, 267, 2398, 130, 2399, 85, 2400, 47, 2401, 45,
	2402, 11, 2403, 8, 2404, 405, 2405, 405, 2406, 405, 2407, 405, 2408, 405, 2417, 46, 2418, 46, 2419, 46,
	2420, 46, 2421, 46, 2437, 0, 2457, 331, 2477, 1377, 2478, 361, 2479, 361, 2480, 361, 2481, 361, 2497, 16,
	2517, 4, 2518, 357, 2519, 357, 2520, 357, 2521, 357, 2522, 357, 2537, 406, 2538, 406, 2539, 406, 2540, 406,
	2541, 406, 2557, 0, 2558, 41, 2559, 41, 2560, 41, 2561, 41, 2562, 41, 2563, 41, 2577, 357, 2597, 0, 2617,
	405, 2618, 361, 2619, 139, 2620, 28, 2621, 139, 2622, 139, 2623, 139, 2624, 139, 2625, 139, 2626, 139, 2627,
	139, 2637, 331, 2657, 16651, 2677, 0, 2697, 41, 2717, 0, 2737, 1377, 2738, 1377, 2739, 1377, 2740, 1377,
	2741, 1377, 2742, 1377, 2743, 1377, 2744, 1377, 2757, 17, 2777, 267, 2797, 331, 2817, 0, 2837, 41, 2838, 51,
	2839, 36, 2857, 440, 2877, 22, 2897, 331, 2917, 0, 2918, 0, 2937, 41, 2938, 41, 2957, 2597, 2958, 2597,
	2959, 2597, 2960, 2597, 2961, 2597, 2962, 2597, 2963, 2597, 2964, 2597, 2977, 2597, 2978, 2597, 2979, 14,
	3017, 2597, 3037, 400, 3038, 400, 3039, 400, 3057, 2597, 3058, 2597, 3077, 1377, 3097, 1377, 3098, 1377,
	3099, 1377, 3100, 1377, 3117, 357, 3137, 16, 3138, 16, 3139, 618, 3140, 16, 3157, 406, 3177, 331, 3197, 28,
	3217, 357, 3237, 2557, 3257, 1377, 3277, 0, 3297, 2597, 3298, 2597, 3299, 2597, 3300, 2597, 3301, 2597,
	3302, 2597, 3303, 2597, 3304, 2597, 3305, 2597, 3306, 2597, 3317, 47, 3318, 2597, 3319, 331, 3320, 3277,
	3321, 3277, 3337, 2597, 3338, 2597, 3357, 33, 3358, 0, 3377, 1977, 3378, 1977, 3379, 1977, 3380, 1977, 3381,
	1977, 3382, 1977, 3383, 1977, 3384, 1977, 3397, 1977, 3398, 1977, 3417, 3358, 3418, 3358, 3419, 1977, 3420,
	3358, 3421, 3358, 3422, 3358, 3423, 3358, 3424, 3358, 3425, 1377, 3426, 1377, 3427, 1377, 3428, 0, 3429, 0,
	3446, 1377, 3447, 1377, 3448, 3429, 3449, 3429, 3450, 3429, 3451, 3429, 3452, 3429, 3453, 3429, 3454, 1377,
	3456, 0, 3459, 0, 3478, 0, 3486, 36, 13649, 0, 15159, 51, 15475, 0, 15531, 0, 15532, 0, 15540, 15475, 15793,
	0, 15809, 0, 15810, 15809, 15811, 15809, 15812, 15809, 15813, 15809, 15814, 15809, 15815, 15809, 15816,
	16362, 15817, 16362, 15818, 16362, 15819, 16362, 15820, 16362, 15821, 16362, 15822, 16362, 15825, 0, 15828,
	0, 15938, 0, 16003, 0, 16004, 0, 16005, 618, 16006, 16169, 16007, 16169, 16008, 16169, 16009, 16169, 16010,
	16169, 16011, 16169, 16012, 16169, 16013, 16169, 16014, 16003, 16015, 16169, 16016, 16169, 16017, 0, 16018,
	0, 16019, 16018, 16020, 16018, 16021, 16018, 16022, 16018, 16023, 16018, 16024, 16018, 16025, 16018, 16026,
	16018, 16027, 16018, 16028, 0, 16029, 0, 16030, 16029, 16031, 16029, 16032, 16029, 16033, 16029, 16034,
	16029, 16035, 16029, 16036, 16029, 16037, 16029, 16038, 16029, 16039, 16029, 16040, 16029, 16041, 16029,
	16074, 0, 16076, 0, 16113, 0, 16114, 0, 16115, 0, 16116, 0, 16117, 0, 16118, 0, 16119, 0, 16120, 16113,
	16121, 16113, 16122, 16114, 16123, 16114, 16124, 16114, 16125, 16114, 16126, 16114, 16127, 16114, 16128,
	16114, 16129, 16117, 16130, 16118, 16131, 16118, 16132, 16119, 16133, 16119, 16134, 16119, 16135, 16119,
	16136, 16119, 16137, 16119, 16138, 16116, 16139, 16116, 16140, 16116, 16141, 16115, 16142, 16115, 16143,
	16115, 16144, 0, 16147, 0, 16148, 0, 16149, 0, 16150, 16148, 16151, 16148, 16152, 16148, 16153, 16148,
	16154, 16148, 16155, 16148, 16156, 16148, 16157, 16148, 16158, 16148, 16159, 16148, 16160, 16148, 16161,
	16148, 16162, 16148, 16163, 16148, 16164, 16148, 16165, 16148, 16166, 16148, 16167, 16148, 16168, 16148,
	16169, 0, 16234, 16, 16236, 0, 16295, 0, 16335, 139, 16361, 139, 16362, 0, 16369, 16236, 16370, 16236,
	16371, 16236, 16372, 16236, 16373, 16236, 16374, 16236, 16394, 0, 16508, 0, 16509, 0, 16510, 0, 16511,
	16509, 16512, 16508, 16513, 16508, 16514, 16510, 16515, 16510, 16516, 16510, 16517, 16510, 16518, 16510,
	16519, 16510, 16520, 16510, 16521, 16510, 16522, 16510, 16523, 16510, 16524, 16510, 16532, 0, 16537, 16510,
	16544, 0, 16550, 0, 16554, 0, 16558, 16544, 16559, 16544, 16560, 0, 16562, 0, 16577, 16, 16587, 16597,
	16590, 16597, 16591, 0, 16593, 0, 16597, 0, 16602, 85, 16603, 0, 16604, 16603, 16605, 16603, 16606, 0,
	16607, 16606, 16608, 16606, 16609, 16606, 16610, 16606, 16611, 0, 16612, 16611, 16614, 16611, 16615, 16611,
	16616, 85, 16617, 16611, 16619, 0, 16620, 0, 16622, 16593, 16623, 16593, 16624, 16593, 16625, 16593, 16626,
	16593, 16628, 16593, 16629, 16593, 16630, 16593, 16631, 16593, 16632, 0, 16635, 16593, 16636, 16593, 16637,
	490, 16638, 16593, 16650, 16532, 16651, 0, 16653, 0, 16654, 16653, 16655, 16653, 16656, 16653, 16657, 16653,
	16658, 16653, 16659, 16653, 16660, 16653, 16661, 16653, 16662, 0, 16663, 16593, 16667, 0, 16672, 16593,
	16673, 16593, 16674, 16593, 16675, 16651, 16676, 16651, 16677, 16651, 16678, 16651, 16679, 16593, 16685,
	16591, 16720, 16593, 16723, 16591, 16724, 16591, 16725, 16591, 16726, 16591, 16727, 16591, 16728, 16591,
	16729, 16591, 16731, 16591, 16732, 0, 16734, 16591, 16735, 16591, 16736, 16591, 16737, 16591, 16739, 46,
	16740, 47, 16741, 1, 16742, 16651, 16743, 16591, 16744, 16591, 16756, 0, 16757, 16756, 16758, 16756, 16759,
	16756, 16760, 16756, 16761, 16756, 16762, 16756, 16763, 16756, 16764, 16756, 16765, 16756, 16772, 0, 16805,
	16597, 16820, 16591, 16833, 16593, 16842, 0, 16848, 616, 16849, 616, 16853, 616, 16866, 616, 16867, 616,
	16868, 616, 16870, 0, 16871, 0, 16876, 0, 16877, 16732, 16878, 16732, 16879, 16732, 16880, 16732, 16881, 85,
	16916, 493, 16919, 0, 16928, 16667, 16929, 16667, 16930, 16667, 16931, 16667, 16932, 16667, 16933, 16667,
	16934, 16667, 16935, 16667, 16937, 16667, 16941, 0, 16985, 490, 16986, 490, 16988, 16593, 17036, 16667,
	17037, 16550, 17038, 16550, 17039, 16550, 17040, 16550, 17041, 16550, 17042, 16550, 17043, 16550, 17044,
	215, 17045, 215, 17046, 16550, 17050, 616, 17052, 400, 17065, 0, 17066, 0, 17144, 616, 17145, 616, 17179,
	16871, 17180, 16871, 17181, 16871, 17182, 16871, 17183, 16871, 17184, 16871, 17185, 16871, 17186, 16871,
	17187, 16871, 17188, 16871, 17189, 16871, 17191, 0, 17203, 1519, 17221, 16593, 17223, 215, 17309, 16554,
	17310, 16554, 17311, 16554, 17312, 16554, 17313, 16554, 17674, 16593, 17675, 16593, 17676, 16593, 17677,
	16593, 17678, 16593, 17684, 16593, 17707, 36, 17716, 11, 17732, 11, 17738, 11, 17780, 16591, 17803, 0,
	17804, 0, 17808, 16591, 17809, 16591, 17824, 279, 17845, 16597, 17847, 16591, 17852, 0, 17853, 33,
}
-- end of generated: biomes

-- id -> the area it's in; id -> { area type = true }; Norm(name) -> place; places; id -> the game's name for it
local parent, typesOf, byName, names, nameOf
local function Build()
	if byName then return end
	parent, typesOf, byName, names, nameOf = {}, {}, {}, {}, {}
	local P = BI.PARENTS or {}
	for i = 1, #P - 1, 2 do parent[P[i]] = P[i + 1] end
	for key, ids in pairs(BI.GROUPS or {}) do
		for _, id in ipairs(ids) do
			local t = typesOf[id] or {}
			t[key] = true
			typesOf[id] = t
		end
	end
	local info = C_Map and C_Map.GetAreaInfo
	if type(info) ~= "function" then return end
	local function Name(id)
		local name = Str(Safe(info, id))
		if not name or name == "" then return end
		nameOf[id] = name
		local k = Norm(name)
		if k == "" then return end
		local place = byName[k]
		if not place then
			place = { name = name, key = k, ids = {} }
			byName[k] = place
			names[#names + 1] = place
			local bare = k:match("^the(.+)$") -- ("barrens": The Barrens)
			if bare and not byName[bare] then byName[bare] = place end
		end
		place.ids[#place.ids + 1] = id
	end
	for id in pairs(parent) do Name(id) end
	for id in pairs(typesOf) do if parent[id] == nil then Name(id) end end -- (the live client may name one the data didn't)
	table.sort(names, function(a, b) return a.name < b.name end)
end
function BI.Reset() parent, typesOf, byName, names, nameOf = nil, nil, nil, nil, nil end -- (tests)

--- Is `id` the area `top` or inside it?
local function Inside(id, top)
	for _ = 1, 12 do
		if not id or id == 0 then return false end
		if id == top then return true end
		id = parent[id]
	end
	return false
end

--- The area types of some areas (each, or an area it's in, on a list), in the order BN.AREAS has them.
function BI.TypesOf(ids)
	Build()
	local got = {}
	for _, id in ipairs(ids or {}) do
		for _ = 1, 12 do
			if not id or id == 0 then break end
			for k in pairs(typesOf[id] or {}) do got[k] = true end
			id = parent[id]
		end
	end
	local out = {}
	for _, a in ipairs(ns.Bonus and ns.Bonus.AREAS or {}) do
		if got[a.key] then out[#out + 1] = a.key end
	end
	return out
end

--- Areas of a name that are on top, in no other area (a zone, a dungeon, a city); all of them when none is.
local function Tops(ids)
	local out = {}
	for _, id in ipairs(ids or {}) do
		if not parent[id] or parent[id] == 0 then out[#out + 1] = id end
	end
	return #out > 0 and out or ids
end

--- A name's places apart, when they differ (1.9.4): the game names a dungeon and the building outside it alike, and
--- the dungeon isn't a Wasteland as Silverpine Forest is (Shadowfang Keep; Stratholme, Dire Maul, Alterac Valley).
--- Each: { where = the name of the area it's in (nil: on top), keys = its area types }. Areas in the same place are
--- one (the client has two Forest Song in Ashenvale); a place on no list is left out when another one is on one.
function BI.Spots(place)
	Build()
	local by, spots = {}, {}
	for _, id in ipairs(place and place.ids or {}) do
		local up = parent[id]
		local where = up and up ~= 0 and nameOf[up] or nil
		local s = by[where or ""]
		if not s then
			s = { where = where, ids = {} }
			by[where or ""] = s
			spots[#spots + 1] = s
		end
		s.ids[#s.ids + 1] = id
	end
	local typed, kept, same = false, {}, true
	for _, s in ipairs(spots) do
		s.keys = BI.TypesOf(s.ids)
		if #s.keys > 0 then typed = true end
	end
	for _, s in ipairs(spots) do
		if #s.keys > 0 or not typed then
			if kept[1] and table.concat(kept[1].keys, ",") ~= table.concat(s.keys, ",") then same = false end
			kept[#kept + 1] = s
		end
	end
	if same then return { { keys = BI.TypesOf(place and place.ids) } } end
	table.sort(kept, function(a, b) return (a.where or "") < (b.where or "") end) -- (the one on top first)
	return kept
end

--- The places a name says: the one named so (or its shorthand: "sfk"); else each whose name has it; nil: none.
function BI.Find(text)
	Build()
	local k = Norm(text or "")
	if k == "" then return nil end
	local place = byName[k] or (k:sub(-1) == "s" and byName[k:sub(1, -2)]) -- ("duskwoods biome": the ' was dropped)
	if place then return { place } end
	local short = ns.Shorthand and ns.Shorthand[ns.Lower(text)]
	if type(short) == "table" then
		for _, n in ipairs(short) do
			local p = byName[Norm(n)]
			if p then return { p } end
		end
	end
	if #k < 3 then return nil end
	local out = {}
	for _, p in ipairs(names) do
		if p.key:find(k, 1, true) then out[#out + 1] = p end
	end
	return #out > 0 and out or nil
end

--- Where you stand: the area types there and the place said ("Goldshire, Elwynn Forest"); nil when the game doesn't
--- say where you are.
function BI.Here()
	Build()
	local zone = Str(Safe(_G.GetRealZoneText)) or Str(Safe(_G.GetZoneText))
	if not zone or zone == "" then return nil end
	local sub = Str(Safe(_G.GetSubZoneText))
	local z = byName[Norm(zone)]
	-- (the zone's own areas: a dungeon is named as the building outside it, which is in another zone: Shadowfang Keep)
	local zids = z and Tops(z.ids)
	local s = sub and sub ~= "" and sub ~= zone and byName[Norm(sub)] or nil
	local ids
	if s then
		-- (a subzone's name can be another area's too: the one inside your zone)
		ids = {}
		for _, id in ipairs(s.ids) do
			for _, top in ipairs(zids or {}) do
				if Inside(id, top) then ids[#ids + 1] = id break end
			end
		end
		if #ids == 0 then ids = not z and s.ids or nil end
	end
	if ids then return BI.TypesOf(ids), sub .. ", " .. zone end
	return BI.TypesOf(zids), zone
end

--- The area types where you stand, as a set (bonus:here).
function BI.HereSet()
	local set = {}
	for _, k in ipairs((BI.Here()) or {}) do set[k] = true end
	return set
end

local AREA = {}
local function Area(key)
	if not next(AREA) then
		for _, a in ipairs(ns.Bonus and ns.Bonus.AREAS or {}) do AREA[a.key] = a end
	end
	return AREA[key]
end
local WORD = {}
--- The area type a word of one names ("swamps": swamp), nil: none.
local function AreaWord(w)
	if not next(WORD) then
		for _, a in ipairs(ns.Bonus and ns.Bonus.AREAS or {}) do
			for _, x in ipairs(a.words) do WORD[x] = a.key end
		end
	end
	return WORD[w]
end
--- Area types' names, said in a line ("Forest and Grassland, Haunted").
function BI.Labels(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = Area(k) and Area(k).label or k end
	return table.concat(out, ", ")
end
local Labels = BI.Labels

----------------------------------------------------------------------
-- The question: "what biome am i in", "what biome is duskwood", "goldshire biome", "area type of the barrens"
----------------------------------------------------------------------

local ASK = { what = true, which = true, whats = true }
local FILLER = {}
for w in ([[is are am i im in of the for this here my current zone area place it its does do count counts as we at now
	right a an there that type types]]):gmatch("%S+") do FILLER[w] = true end
local HERE = { my = true, here = true, this = true, current = true }
-- (words of a search, not of a place: "biome gear", "what biome loot is there")
local NOT_PLACE = {}
for w in ([[gear items item loot rewards reward bonus bonuses weapons weapon armor armour trinket trinkets equipment
	stuff quests quest mobs npcs recipes]]):gmatch("%S+") do NOT_PLACE[w] = true end

--- Where the cue is: "biome", "biomes", "terrain", "area type(s)"; its first and last word.
local function Cue(words)
	local at
	for i, w in ipairs(words) do
		local len = (w == "biome" or w == "biomes" or w == "terrain") and 1
			or (w == "area" and (words[i + 1] == "type" or words[i + 1] == "types") and 2) or nil
		if len then
			if at then return nil end -- (two: not this question)
			at = { i, i + len - 1 }
			if len == 1 and (words[i + 1] == "type" or words[i + 1] == "types") then at[2] = i + 1 end
		end
	end
	return at and at[1], at and at[2]
end

local function Trim(list)
	local a, b = 1, #list
	while a <= b and (FILLER[list[a]] or ASK[list[a]]) do a = a + 1 end
	while b >= a and FILLER[list[b]] do b = b - 1 end
	local out = {}
	for i = a, b do out[#out + 1] = list[i] end
	return out
end

function BI.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local words = {}
	for w in t:gmatch("%S+") do words[#words + 1] = w end
	local first, last = Cue(words)
	if not first then return nil end
	local asked = ASK[words[1]] or false
	local before, after = {}, {}
	for i = 1, first - 1 do before[#before + 1] = words[i] end
	for i = last + 1, #words do after[#after + 1] = words[i] end
	before, after = Trim(before), Trim(after)
	if #before > 0 and #after > 0 then return nil end
	local rest = #before > 0 and before or after
	for _, w in ipairs(rest) do if NOT_PLACE[w] then return nil end end
	-- ("forest biome", "haunted biomes": an area type, gear with its bonus; asked, "what biome is forest": places)
	if #rest == 1 and not asked and AreaWord(rest[1]) then return nil end
	if #rest == 0 then
		local here = asked
		for _, w in ipairs(words) do if HERE[w] then here = true end end
		return here and { here = true } or nil -- ("biome" alone stays a search: gear with an area bonus)
	end
	local name = table.concat(rest, " ")
	local found = BI.Find(name)
	if not found and not asked then return nil end
	return { place = name, found = found }
end

--- One row an area type: its name, and how to find gear with a bonus there.
local function TypeRow(key)
	local a = Area(key)
	local word = a and a.words[1] or key
	return ns.NoteRow(a and a.label or key, ns.Said(L["gear for it: \"%s bonus\""]:format(word), L["gear for it: bonus:%s"]:format(key)))
end
local function TypeRows(keys, place)
	if #keys == 0 then return { ns.NoteRow(L["None of the game's area lists has %s"]:format(place)) } end
	local rows = {}
	for _, k in ipairs(keys) do rows[#rows + 1] = TypeRow(k) end
	return rows
end

function BI.Answer(q)
	if q.here then
		local keys, place = BI.Here()
		if not keys then return { ns.NoteRow(L["The game doesn't say where you are"]) } end
		local rows = TypeRows(keys, place)
		if #keys > 0 then
			rows[#rows + 1] = ns.NoteRow(ns.Said(L["Your gear with a bonus here: \"gear with a bonus here\""], L["Your gear with a bonus here: bonus:here"]))
		end
		return rows, L["Area types here (%s)"]:format(place)
	end
	local found = q.found
	if not found then return { ns.NoteRow(L["Terminal knows no place named %s"]:format(q.place)) } end
	local function Spot(p, s) -- (one row a place: "Shadowfang Keep, Silverpine Forest" and its types)
		return ns.NoteRow(s.where and (p.name .. ", " .. s.where) or p.name, #s.keys > 0 and Labels(s.keys) or L["no area type"])
	end
	if #found == 1 then
		local p = found[1]
		local spots = BI.Spots(p)
		if #spots == 1 then return TypeRows(spots[1].keys, p.name), L["Area types of %s"]:format(p.name) end
		local rows = {}
		for _, s in ipairs(spots) do rows[#rows + 1] = Spot(p, s) end
		return rows, L["Area types of %s"]:format(p.name)
	end
	local rows = {}
	for i, p in ipairs(found) do
		if #rows >= 20 then rows[#rows + 1] = ns.NoteRow(L["and %d more"]:format(#found - i + 1)) break end
		for _, s in ipairs(BI.Spots(p)) do rows[#rows + 1] = Spot(p, s) end
	end
	return rows, L["Area types of the places named like %s"]:format(q.place)
end
