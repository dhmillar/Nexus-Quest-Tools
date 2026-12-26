-- Community-measured WoW Forever taxi times in seconds, before character speed perks.
-- Source: InFlight Defaults.lua at 7e04f0cda46cf069d47bd5bc80684db7126c2e34 (MIT).
-- Only the Forever player-flight export table was retained; no other edition defaults.
--[[
MIT License

Copyright (c) 2009-2024 TotalPackage, 2022 Deranjata, 2025-2026 LudiusMaximus

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]
local _, NQT = ...
local measured = {
  ["Horde"] = {
    [10] = {
      [13] = 74,
    },
    [11] = {
      [3203] = 583,
    },
    [13] = {
      [10] = 74,
    },
    [17] = {
      [10] = 190,
    },
    [18] = {
      [3203] = 436,
    },
    [20] = {
      [3203] = 375,
    },
    [21] = {
      [10] = 452,
      [3203] = 128,
    },
    [22] = {
      [48] = 419,
      [80] = 217,
    },
    [23] = {
      [3242] = 309,
    },
    [38] = {
      [25] = 344,
      [40] = 395,
      [80] = 395,
    },
    [48] = {
      [61] = 347,
    },
    [55] = {
      [30] = 309,
      [58] = 392,
    },
    [56] = {
      [17] = 498,
      [76] = 587,
      [3203] = 170,
    },
    [70] = {
      [3203] = 141,
    },
    [76] = {
      [3203] = 418,
    },
    [77] = {
      [53] = 376,
    },
    [559] = {
      [53] = 117,
      [3242] = 37,
    },
    [3203] = {
      [11] = 582,
      [13] = 444,
      [17] = 328,
      [18] = 414,
      [20] = 342,
      [21] = 120,
      [56] = 154,
    },
  },
  ["Alliance"] = {
    [2] = {
      [3276] = 245,
    },
    [4] = {
      [2] = 82,
    },
    [5] = {
      [19] = 228,
      [3276] = 132,
    },
    [6] = {
      [3276] = 282,
    },
    [7] = {
      [14] = 110,
    },
    [12] = {
      [3276] = 191,
    },
    [14] = {
      [3276] = 428,
    },
    [19] = {
      [8] = 534,
      [43] = 768,
      [3276] = 362,
    },
    [26] = {
      [31] = 627,
      [79] = 712,
    },
    [27] = {
      [31] = 780,
    },
    [31] = {
      [27] = 776,
    },
    [39] = {
      [27] = 772,
      [41] = 354,
    },
    [41] = {
      [28] = 499,
      [79] = 242,
      [3242] = 807,
    },
    [43] = {
      [3276] = 429,
    },
    [45] = {
      [3276] = 281,
    },
    [52] = {
      [27] = 376,
      [3242] = 81,
    },
    [71] = {
      [6] = 186,
    },
    [79] = {
      [41] = 258,
    },
    [559] = {
      [52] = 112,
      [3242] = 37,
    },
    [3242] = {
      [52] = 75,
    },
    [3276] = {
      [2] = 243,
      [4] = 264,
      [5] = 131,
      [6] = 282,
      [7] = 324,
      [8] = 173,
      [12] = 191,
      [14] = 421,
      [16] = 335,
      [19] = 358,
    },
  },
}

NQT.ForeverTaxiMeasured = measured


-- Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0
-- (https://creativecommons.org/licenses/by/4.0/). Condensed to unique, directed
-- native paths and same-build/faction/perk median and endpoint evidence.
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d74e924305bd6b602a99ee6973e0d3b0c6b6ea89/data/wowf/1.60.1.71346/flights.json
-- The route's newest observed stops and pooled times are separate in the source.
-- Do not admit routes with alternative native itineraries. These are estimates
-- from community rides, not this character's history or live server ETAs.
NQT.ForeverTaxiObserved = { ["71346"] = { Horde = {
        [53] = { [3242] = { [0] = { chain = "53>3242", seconds = 82, rides = 2, low = 82, high = 82 } } },
        [80] = { [25] = { [0] = { chain = "80>25", seconds = 69, rides = 2, low = 69, high = 69 } } },
        [3242] = { [53] = { [0] = { chain = "3242>53", seconds = 80, rides = 1, low = 80, high = 80 } } },
} } }

-- Current-build community samples (pooled rider speed/faction, not a live ETA).
-- Efficient Games, CC BY 4.0: https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/b0d2b4e293834cf6113b69d29aa71dfd959bb6da/data/wowf/1.60.1.71542/flights.json
-- Direction and published itinerary retained; raw durations condensed to median/count/range.
NQT.ForeverTaxiPooled = { ["71542"] = {
    [2] = {
        [45] = { chain = "2>45", seconds = 176, rides = 1, low = 176, high = 176, pooled = true },
        [67] = { chain = "2>6>67", seconds = 564, rides = 1, low = 564, high = 564, pooled = true },
    },
    [6] = {
        [7] = { chain = "6>7", seconds = 129, rides = 1, low = 129, high = 129, pooled = true },
        [19] = { chain = "6>2>19", seconds = 440, rides = 1, low = 440, high = 440, pooled = true },
        [66] = { chain = "6>66", seconds = 294, rides = 1, low = 294, high = 294, pooled = true },
        [67] = { chain = "6>67", seconds = 348, rides = 1, low = 348, high = 348, pooled = true },
        [71] = { chain = "6>74>71", seconds = 173, rides = 1, low = 173, high = 173, pooled = true },
        [74] = { chain = "6>74", seconds = 81, rides = 1, low = 81, high = 81, pooled = true },
    },
    [11] = {
        [13] = { chain = "11>13", seconds = 141, rides = 2, low = 141, high = 141, pooled = true },
        [18] = { chain = "11>21>20>18", seconds = 572, rides = 1, low = 572, high = 572, pooled = true },
        [21] = { chain = "11>21", seconds = 337, rides = 1, low = 337, high = 337, pooled = true },
        [68] = { chain = "11>68", seconds = 262, rides = 5, low = 262, high = 262, pooled = true },
    },
    [13] = {
        [11] = { chain = "13>11", seconds = 139, rides = 1, low = 139, high = 139, pooled = true },
    },
    [18] = {
        [20] = { chain = "18>20", seconds = 102, rides = 1, low = 102, high = 102, pooled = true },
    },
    [19] = {
        [66] = { chain = "19>2>6>66", seconds = 712, rides = 1, low = 712, high = 712, pooled = true },
    },
    [20] = {
        [18] = { chain = "20>18", seconds = 81, rides = 1, low = 81, high = 81, pooled = true },
    },
    [21] = {
        [13] = { chain = "21>17>13", seconds = 378, rides = 1, low = 378, high = 378, pooled = true },
        [18] = { chain = "21>18", seconds = 417, rides = 1, low = 417, high = 417, pooled = true },
    },
    [22] = {
        [77] = { chain = "22>77", seconds = 87, rides = 1, low = 87, high = 87, pooled = true },
    },
    [23] = {
        [22] = { chain = "23>22", seconds = 225, rides = 1, low = 225, high = 225, pooled = true },
        [42] = { chain = "23>25>42", seconds = 362, rides = 1, low = 362, high = 362, pooled = true },
        [44] = { chain = "23>44", seconds = 99, rides = 1, low = 99, high = 99, pooled = true },
        [53] = { chain = "23>53", seconds = 320, rides = 3, low = 319, high = 320, pooled = true },
        [55] = { chain = "23>55", seconds = 229, rides = 2, low = 229, high = 229, pooled = true },
        [72] = { chain = "23>25>42>72", seconds = 492, rides = 1, low = 492, high = 492, pooled = true },
        [79] = { chain = "23>25>30>40>79", seconds = 494, rides = 2, low = 494, high = 494, pooled = true },
        [80] = { chain = "23>25>80", seconds = 161, rides = 1, low = 161, high = 161, pooled = true },
    },
    [27] = {
        [64] = { chain = "27>26>64", seconds = 385, rides = 1, low = 385, high = 385, pooled = true },
    },
    [32] = {
        [39] = { chain = "32>39", seconds = 157, rides = 1, low = 157, high = 157, pooled = true },
    },
    [49] = {
        [39] = { chain = "49>52>64>80>32>39", seconds = 694, rides = 1, low = 694, high = 694, pooled = true },
        [52] = { chain = "49>52", seconds = 130, rides = 1, low = 130, high = 130, pooled = true },
        [64] = { chain = "49>52>64", seconds = 306, rides = 1, low = 306, high = 306, pooled = true },
        [79] = { chain = "49>52>64>80>32>39>79", seconds = 798, rides = 1, low = 798, high = 798, pooled = true },
    },
    [53] = {
        [42] = { chain = "53>44>25>42", seconds = 559, rides = 1, low = 559, high = 559, pooled = true },
    },
    [66] = {
        [67] = { chain = "66>67", seconds = 147, rides = 1, low = 147, high = 147, pooled = true },
    },
    [68] = {
        [11] = { chain = "68>11", seconds = 262, rides = 2, low = 262, high = 262, pooled = true },
    },
    [69] = {
        [22] = { chain = "69>53>44>22", seconds = 534, rides = 1, low = 534, high = 534, pooled = true },
        [23] = { chain = "69>53>44>23", seconds = 397, rides = 1, low = 397, high = 397, pooled = true },
        [44] = { chain = "69>53>44", seconds = 277, rides = 1, low = 277, high = 277, pooled = true },
        [53] = { chain = "69>53", seconds = 142, rides = 1, low = 142, high = 142, pooled = true },
    },
    [71] = {
        [3276] = { chain = "71>3276", seconds = 132, rides = 1, low = 132, high = 132, pooled = true },
    },
    [80] = {
        [23] = { chain = "80>25>23", seconds = 210, rides = 1, low = 210, high = 210, pooled = true },
    },
    [3276] = {
        [2] = { chain = "3276>5>2", seconds = 243, rides = 1, low = 243, high = 243, pooled = true },
    },
} }

-- Advisory normal-speed leg data, not live ETAs. Source: Flight Countdown 1.2.0
-- https://www.curseforge.com/wow/addons/flight-countdown/files/10320360
-- Source archive SHA256: 33caec4a763c26b77a18ab9849fc2ddcef9654411d223904a8c62891fa0f5f31
-- Table copied; only the exact, directed legs selected by the client may be summed.
--[=[
MIT License

Copyright (c) 2026 Logan

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

--------------------------------------------------------------------------------
Third-party data

The measured flight times in Data.lua and Legs.lua come from the InFlight
addon (https://github.com/LudiusMaximus/InFlight), used under its license:

MIT License

Copyright (c) 2009-2024 TotalPackage, 2022 Deranjata, 2025-2026 LudiusMaximus

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]=]
NQT.ForeverTaxiLegEstimates = { ["71542"] = {
  [2] = { [4]=78, [5]=113, [6]=259, [12]=116, [19]=245, [45]=176, [71]=157 }, -- Stormwind, Elwynn
  [4] = { [2]=82, [5]=130, [12]=97, [19]=185 }, -- Sentinel Hill, Westfall
  [5] = { [2]=113, [4]=133, [12]=60, [71]=61, [3276]=132 }, -- Lakeshire, Redridge
  [6] = { [2]=210, [7]=128, [8]=101, [14]=265, [16]=253, [43]=298, [66]=294, [67]=349, [74]=87 }, -- Ironforge, Dun Morogh
  [7] = { [6]=89, [8]=163, [14]=110, [16]=113 }, -- Menethil Harbor, Wetlands
  [8] = { [6]=109, [7]=153, [16]=164, [3276]=184 }, -- Thelsamar, Loch Modan
  [10] = { [11]=112, [13]=74 }, -- The Sepulcher, Silverpine Forest
  [11] = { [10]=106, [13]=141, [17]=301, [21]=488, [68]=261, [76]=284 }, -- Undercity, Tirisfal
  [12] = { [2]=88, [4]=93, [5]=60, [19]=171, [45]=97 }, -- Darkshire, Duskwood
  [13] = { [10]=74, [11]=139, [17]=118, [76]=195 }, -- Tarren Mill, Hillsbrad
  [14] = { [6]=206, [7]=110, [16]=74, [43]=71, [66]=81 }, -- Southshore, Hillsbrad
  [16] = { [6]=271, [7]=126, [8]=171, [14]=86, [43]=72 }, -- Refuge Pointe, Arathi
  [17] = { [11]=259, [13]=117, [21]=259, [76]=91, [3203]=325 }, -- Hammerfall, Arathi
  [18] = { [20]=102, [21]=406, [56]=267 }, -- Booty Bay, Stranglethorn
  [19] = { [2]=220, [4]=181, [12]=175 }, -- Booty Bay, Stranglethorn
  [20] = { [18]=81, [21]=327, [56]=205 }, -- Grom'gol, Stranglethorn
  [21] = { [11]=497, [17]=263, [18]=417, [20]=313, [56]=280, [70]=87, [75]=56, [3203]=128 }, -- Kargath, Badlands
  [22] = { [23]=207, [25]=159, [29]=182, [30]=204, [38]=159, [40]=290, [42]=252, [44]=269, [55]=239, [77]=87 }, -- Thunder Bluff, Mulgore
  [23] = { [22]=224, [25]=110, [40]=417, [44]=99, [48]=252, [53]=319, [55]=229, [61]=89 }, -- Orgrimmar, Durotar
  [25] = { [22]=182, [23]=142, [29]=150, [30]=184, [40]=303, [42]=252, [44]=168, [48]=253, [55]=162, [58]=231, [61]=162, [77]=90, [80]=52 }, -- Crossroads, The Barrens
  [26] = { [27]=84, [28]=176, [32]=675, [33]=181, [37]=291, [41]=473, [49]=151, [64]=301, [65]=190 }, -- Auberdine, Darkshore
  [27] = { [26]=86 }, -- Rut'theran Village, Teldrassil
  [28] = { [26]=148, [33]=153, [64]=150 }, -- Astranaar, Ashenvale
  [29] = { [22]=175, [25]=150, [38]=143 }, -- Sun Rock Retreat, Stonetalon Mountains
  [30] = { [22]=225, [25]=194, [40]=93, [42]=124, [77]=137 }, -- Freewind Post, Thousand Needles
  [31] = { [32]=159, [39]=171, [41]=179 }, -- Thalanaar, Feralas
  [32] = { [26]=620, [31]=162, [37]=334, [39]=157, [64]=235, [80]=115 }, -- Theramore, Dustwallow Marsh
  [33] = { [26]=177, [28]=154, [37]=126 }, -- Stonetalon Peak, Stonetalon Mountains
  [37] = { [26]=282, [32]=308, [33]=120, [41]=232 }, -- Nijel's Point, Desolace
  [38] = { [22]=178, [29]=199, [42]=196 }, -- Shadowprey Village, Desolace
  [39] = { [31]=177, [32]=154, [73]=197, [79]=104 }, -- Gadgetzan, Tanaris
  [40] = { [22]=304, [23]=350, [25]=301, [30]=87, [42]=200, [55]=222, [72]=233, [79]=108 }, -- Gadgetzan, Tanaris
  [41] = { [26]=468, [31]=155, [37]=227, [73]=159 }, -- Feathermoon, Feralas
  [42] = { [22]=259, [25]=263, [30]=107, [38]=201, [40]=201, [72]=132 }, -- Camp Mojache, Feralas
  [43] = { [6]=256, [14]=68, [16]=75, [66]=54, [67]=164 }, -- Aerie Peak, The Hinterlands
  [44] = { [22]=257, [23]=121, [25]=172, [48]=232, [53]=131, [61]=94 }, -- Valormok, Azshara
  [45] = { [2]=189, [12]=91, [71]=207 }, -- Nethergarde Keep, Blasted Lands
  [48] = { [23]=259, [25]=241, [44]=241, [53]=190, [69]=166 }, -- Bloodvenom Post, Felwood
  [49] = { [26]=142, [52]=131, [65]=61 }, -- Moonglade
  [52] = { [49]=122, [64]=176, [65]=122, [3242]=81 }, -- Everlook, Winterspring
  [53] = { [23]=304, [44]=135, [48]=195, [69]=134, [3242]=82 }, -- Everlook, Winterspring
  [55] = { [22]=224, [23]=217, [25]=162, [40]=222 }, -- Brackenwall Village, Dustwallow Marsh
  [56] = { [18]=260, [20]=189, [21]=285, [70]=197, [3203]=170 }, -- Stonard, Swamp of Sorrows
  [58] = { [25]=228, [61]=167 }, -- Zoram'gar Outpost, Ashenvale
  [61] = { [23]=96, [25]=160, [44]=96, [58]=166 }, -- Splintertree Post, Ashenvale
  [62] = { [27]=151 }, -- Nighthaven, Moonglade
  [63] = { [22]=545 }, -- Nighthaven, Moonglade
  [64] = { [26]=301, [28]=153, [32]=241, [52]=178, [65]=283, [80]=135 }, -- Talrendis Point, Azshara
  [65] = { [26]=188, [49]=67, [52]=121, [64]=282 }, -- Talonbranch Glade, Felwood
  [66] = { [6]=261, [14]=85, [43]=66, [67]=147 }, -- Chillwind Camp, Western Plaguelands
  [67] = { [6]=369, [43]=163, [66]=150 }, -- Light's Hope Chapel, Eastern Plaguelands
  [68] = { [11]=262, [76]=141 }, -- Light's Hope Chapel, Eastern Plaguelands
  [69] = { [48]=157, [53]=142 }, -- Moonglade
  [70] = { [21]=99, [56]=213, [75]=72, [3203]=141 }, -- Flame Crest, Burning Steppes
  [71] = { [2]=151, [5]=64, [45]=210, [74]=104, [3276]=130 }, -- Morgan's Vigil, Burning Steppes
  [72] = { [40]=241, [42]=129, [79]=97 }, -- Cenarion Hold, Silithus
  [73] = { [39]=189, [41]=175, [79]=92 }, -- Cenarion Hold, Silithus
  [74] = { [6]=94, [71]=96 }, -- Thorium Point, Searing Gorge
  [75] = { [21]=70, [70]=77 }, -- Thorium Point, Searing Gorge
  [76] = { [11]=284, [13]=159, [17]=93, [68]=139 }, -- Revantusk Village, The Hinterlands
  [77] = { [22]=114, [25]=79, [30]=125 }, -- Camp Taurajo, The Barrens
  [79] = { [39]=104, [40]=113, [72]=100, [73]=94 }, -- Marshal's Refuge, Un'Goro Crater
  [80] = { [25]=69, [32]=106, [64]=132 }, -- Ratchet, The Barrens
  [84] = { [85]=48, [86]=62, [87]=50 }, -- Plaguewood Tower, Eastern Plaguelands
  [559] = { [3242]=37 }, -- Summit of Eternity, Mount Hyjal
  [3203] = { [17]=328, [21]=120, [56]=154, [70]=137 }, -- Rog'mar, Riverglades
  [3242] = { [52]=75, [53]=79, [559]=37 }, -- Tainted Foothills, Mount Hyjal
  [3276] = { [5]=131, [8]=173, [71]=122 }, -- Farholde Keep, Riverglades
} }

-- Additional timer-only observations for Forever 1.60.1.71542.
-- Data from Efficient Games (https://efficient.games), CC BY 4.0
-- https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/36695d3301cdd49d4787ae2cca20547ae95e7a7e/data/wowf/1.60.1.71542/flights.json
-- Condensed to directed paths with corroborated arrivals and the pooled
-- median, count and range. No rider speed, faction or unlock is implied.
NQT.ForeverTaxiTimerSamples = { ["71542"] = {
    ["11>21>70"] = { seconds = 388, rides = 5, low = 388, high = 388, pooled = true },
    ["17>21>70"] = { seconds = 345, rides = 1, low = 345, high = 345, pooled = true },
    ["21>70"] = { seconds = 87, rides = 1, low = 87, high = 87, pooled = true },
    ["2>12"] = { seconds = 117, rides = 1, low = 117, high = 117, pooled = true },
    ["2>19"] = { seconds = 244, rides = 5, low = 244, high = 245, pooled = true },
    ["2>5"] = { seconds = 113, rides = 1, low = 113, high = 113, pooled = true },
    ["2>5>3276"] = { seconds = 245, rides = 1, low = 245, high = 245, pooled = true },
    ["2>6>7"] = { seconds = 343, rides = 1, low = 343, high = 343, pooled = true },
    ["2>6>7>16"] = { seconds = 450, rides = 1, low = 450, high = 450, pooled = true },
    ["40>72"] = { seconds = 233, rides = 1, low = 233, high = 233, pooled = true },
    ["56>18"] = { seconds = 260, rides = 1, low = 260, high = 260, pooled = true },
    ["5>12"] = { seconds = 61, rides = 1, low = 61, high = 61, pooled = true },
    ["5>2"] = { seconds = 113, rides = 1, low = 113, high = 113, pooled = true },
    ["67>66"] = { seconds = 150, rides = 1, low = 150, high = 150, pooled = true },
    ["70>21>17>76>68"] = { seconds = 589, rides = 1, low = 589, high = 589, pooled = true },
    ["71>5"] = { seconds = 63, rides = 1, low = 63, high = 63, pooled = true },
    ["74>71"] = { seconds = 96, rides = 1, low = 96, high = 96, pooled = true },
    ["75>21"] = { seconds = 70, rides = 1, low = 70, high = 70, pooled = true },
    ["7>16"] = { seconds = 113, rides = 1, low = 113, high = 113, pooled = true },
    ["7>6>2"] = { seconds = 260, rides = 1, low = 260, high = 260, pooled = true },
} }


-- 71619 current taxi topology: Wago TaxiNodes, TaxiPath, TaxiPathNode
-- exports byte-identical to 71542; SHA256 respectively
-- 4360793e0edfbb8de62d12d87a69260b6a1bc6314b1e506b141c33e8802d8249
-- 3e5c18b53621ca7cd2618447e12498874e6aba7aa7f1f6bfda9a7977979da179
-- b0c6a777dbd934bf299c41feda0ed0a3f4845bbf58b373115724e6c6abb585c8.
-- All 291 archived directed nominal leg estimates match unique current
-- TaxiPath edges and >=2 native path points. The duplicate 84>85 IDs
-- 494/10552 have byte-identical directed geometry, flags and cost. This is topology evidence,
-- not a measured 71619 ETA or proof of unchanged player speed.
-- Retain prior MIT Flight Countdown source attribution above; normal
-- speed estimates are still gated by the exact selected native itinerary.
NQT.ForeverTaxiLegEstimates["71619"] = NQT.ForeverTaxiLegEstimates["71542"]

-- Timer-only current completed arrivals; no pooled travel-route admission.
-- Efficient Games (https://efficient.games), CC BY 4.0,
-- https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ae4f66e7c4d73f371a40a4108e64f7e21739cb1/data/wowf/1.60.1.71619/flights.json
-- Git blob 4d005bd6cc2bcdfe6e10aed9f093229846a57b3a,
-- SHA256 02d7369b10e52ecddd13ca1c80e2abe207dc50e4856d247fe0e18dab5291c285, Dec26 2026.
-- Adapted: verified ordered directed native hops and completed arrival
-- within .1 yard at the exact destination; sample count, range and median.
-- Rider faction/speed not known; do not apply a speed multiplier to samples.
NQT.ForeverTaxiTimerSamples["71619"] = {
    ["11>13"] = { chain = "11>13", seconds = 141, rides = 1, low = 141, high = 141, pooled = true },
    ["11>21"] = { chain = "11>21", seconds = 336, rides = 1, low = 336, high = 336, pooled = true },
    ["11>21>70"] = { chain = "11>21>70", seconds = 388, rides = 2, low = 388, high = 388, pooled = true },
    ["11>68"] = { chain = "11>68", seconds = 262, rides = 2, low = 262, high = 262, pooled = true },
    ["14>6"] = { chain = "14>6", seconds = 206, rides = 1, low = 206, high = 206, pooled = true },
    ["16>8"] = { chain = "16>8", seconds = 171, rides = 2, low = 171, high = 171, pooled = true },
    ["19>2>6>7>14"] = { chain = "19>2>6>7>14", seconds = 650, rides = 1, low = 650, high = 650, pooled = true },
    ["21>56"] = { chain = "21>56", seconds = 281, rides = 1, low = 281, high = 281, pooled = true },
    ["23>40"] = { chain = "23>40", seconds = 417, rides = 1, low = 417, high = 417, pooled = true },
    ["23>53"] = { chain = "23>53", seconds = 320, rides = 3, low = 320, high = 320, pooled = true },
    ["23>55"] = { chain = "23>55", seconds = 229, rides = 1, low = 229, high = 229, pooled = true },
    ["23>61"] = { chain = "23>61", seconds = 89, rides = 1, low = 89, high = 89, pooled = true },
    ["2>12"] = { chain = "2>12", seconds = 117, rides = 1, low = 117, high = 117, pooled = true },
    ["2>19"] = { chain = "2>19", seconds = 244, rides = 3, low = 244, high = 245, pooled = true },
    ["2>5>3276"] = { chain = "2>5>3276", seconds = 245, rides = 2, low = 245, high = 245, pooled = true },
    ["2>6"] = { chain = "2>6", seconds = 259, rides = 2, low = 259, high = 259, pooled = true },
    ["2>6>7>14"] = { chain = "2>6>7>14", seconds = 444, rides = 1, low = 444, high = 444, pooled = true },
    ["2>6>7>16"] = { chain = "2>6>7>16", seconds = 450, rides = 1, low = 450, high = 450, pooled = true },
    ["2>6>8"] = { chain = "2>6>8", seconds = 317, rides = 2, low = 317, high = 317, pooled = true },
    ["3242>52>49>26"] = { chain = "3242>52>49>26", seconds = 233, rides = 1, low = 233, high = 233, pooled = true },
    ["39>32"] = { chain = "39>32", seconds = 154, rides = 1, low = 154, high = 154, pooled = true },
    ["42>72>79"] = { chain = "42>72>79", seconds = 222, rides = 1, low = 222, high = 222, pooled = true },
    ["49>52>3242"] = { chain = "49>52>3242", seconds = 212, rides = 1, low = 212, high = 212, pooled = true },
    ["53>23"] = { chain = "53>23", seconds = 304, rides = 1, low = 304, high = 304, pooled = true },
    ["61>25>42"] = { chain = "61>25>42", seconds = 412, rides = 1, low = 412, high = 412, pooled = true },
    ["69>53"] = { chain = "69>53", seconds = 142, rides = 2, low = 142, high = 142, pooled = true },
    ["69>53>44>23"] = { chain = "69>53>44>23", seconds = 397, rides = 1, low = 397, high = 397, pooled = true },
    ["69>53>44>25>29"] = { chain = "69>53>44>25>29", seconds = 599, rides = 1, low = 599, high = 599, pooled = true },
    ["6>16"] = { chain = "6>16", seconds = 253, rides = 1, low = 253, high = 253, pooled = true },
    ["6>67"] = { chain = "6>67", seconds = 348, rides = 1, low = 348, high = 348, pooled = true },
    ["6>8"] = { chain = "6>8", seconds = 101, rides = 2, low = 101, high = 101, pooled = true },
    ["7>6>74"] = { chain = "7>6>74", seconds = 136, rides = 2, low = 136, high = 136, pooled = true },
    ["80>32"] = { chain = "80>32", seconds = 105, rides = 2, low = 105, high = 105, pooled = true },
    ["8>3276>5>12"] = { chain = "8>3276>5>12", seconds = 375, rides = 1, low = 375, high = 375, pooled = true },
    ["8>6"] = { chain = "8>6", seconds = 109, rides = 1, low = 109, high = 109, pooled = true },
}

-- Compatible prior-build completed rides, timer-only (NOT current samples).
-- Efficient Games (https://efficient.games), CC BY 4.0.
-- https://creativecommons.org/licenses/by/4.0/
-- https://github.com/JIVESCORP/eg-link-output-wowf/blob/7ae4f66e7c4d73f371a40a4108e64f7e21739cb1/data/wowf/1.60.1.71542/flights.json
-- Blob 83e678e1af0ca6e7d09fcc3b7a7ba490c6ac3396, SHA256 bf30a3dcedef9967a29163162677a2d32b1f9f6465c062388c812967140fa58d.
-- Adapted to unique directed ordered native itinerary, faction-compatible
-- nodes, exact final arrivals within .1 yard, and consistent durations.
-- Taxi topology exports for 71542 and 71619 are byte-identical; 11
-- completed shared chains reproduce current medians within one second.
-- Retain repeated consistent prior durations, or a single completed
-- duration corroborated within one second of the nominal exact-path time.
-- Rider speed/faction unreported; side below is native itinerary eligibility,
-- NOT the sample rider. No factor scaling, current/own evidence takes priority.
NQT.ForeverTaxiCompatibleTimerSamples = { ["71619"] = {
    ["13>11"] = { chain = "13>11", side = "Horde", seconds = 139, rides = 2, low = 139, high = 139, pooled = true, sourceBuild = "71542" },
    ["17>21>70"] = { chain = "17>21>70", side = "Horde", seconds = 345, rides = 1, low = 345, high = 345, pooled = true, sourceBuild = "71542" },
    ["18>20"] = { chain = "18>20", side = "Horde", seconds = 102, rides = 1, low = 102, high = 102, pooled = true, sourceBuild = "71542" },
    ["19>2>6>66"] = { chain = "19>2>6>66", side = "Alliance", seconds = 712, rides = 2, low = 712, high = 712, pooled = true, sourceBuild = "71542" },
    ["20>18"] = { chain = "20>18", side = "Horde", seconds = 81, rides = 1, low = 81, high = 81, pooled = true, sourceBuild = "71542" },
    ["20>56"] = { chain = "20>56", side = "Horde", seconds = 205, rides = 1, low = 205, high = 205, pooled = true, sourceBuild = "71542" },
    ["21>18"] = { chain = "21>18", side = "Horde", seconds = 417, rides = 1, low = 417, high = 417, pooled = true, sourceBuild = "71542" },
    ["21>70"] = { chain = "21>70", side = "Horde", seconds = 87, rides = 1, low = 87, high = 87, pooled = true, sourceBuild = "71542" },
    ["22>77"] = { chain = "22>77", side = "Horde", seconds = 87, rides = 1, low = 87, high = 87, pooled = true, sourceBuild = "71542" },
    ["23>25>30>40>79"] = { chain = "23>25>30>40>79", side = "Horde", seconds = 494, rides = 2, low = 494, high = 494, pooled = true, sourceBuild = "71542" },
    ["23>25>42"] = { chain = "23>25>42", side = "Horde", seconds = 362, rides = 2, low = 362, high = 362, pooled = true, sourceBuild = "71542" },
    ["23>25>80"] = { chain = "23>25>80", side = "Horde", seconds = 161, rides = 1, low = 161, high = 161, pooled = true, sourceBuild = "71542" },
    ["26>37"] = { chain = "26>37", side = "Alliance", seconds = 291, rides = 2, low = 291, high = 291, pooled = true, sourceBuild = "71542" },
    ["2>4"] = { chain = "2>4", side = "Alliance", seconds = 78, rides = 1, low = 78, high = 78, pooled = true, sourceBuild = "71542" },
    ["2>45"] = { chain = "2>45", side = "Alliance", seconds = 176, rides = 1, low = 176, high = 176, pooled = true, sourceBuild = "71542" },
    ["2>5"] = { chain = "2>5", side = "Alliance", seconds = 113, rides = 1, low = 113, high = 113, pooled = true, sourceBuild = "71542" },
    ["2>6>67"] = { chain = "2>6>67", side = "Alliance", seconds = 564, rides = 2, low = 564, high = 564, pooled = true, sourceBuild = "71542" },
    ["3276>5>2"] = { chain = "3276>5>2", side = "Alliance", seconds = 243, rides = 1, low = 243, high = 243, pooled = true, sourceBuild = "71542" },
    ["32>39"] = { chain = "32>39", side = "Alliance", seconds = 157, rides = 1, low = 157, high = 157, pooled = true, sourceBuild = "71542" },
    ["37>32"] = { chain = "37>32", side = "Alliance", seconds = 307, rides = 1, low = 307, high = 307, pooled = true, sourceBuild = "71542" },
    ["40>72"] = { chain = "40>72", side = "Horde", seconds = 233, rides = 1, low = 233, high = 233, pooled = true, sourceBuild = "71542" },
    ["49>52"] = { chain = "49>52", side = "Alliance", seconds = 130.5, rides = 2, low = 130, high = 131, pooled = true, sourceBuild = "71542" },
    ["49>52>64"] = { chain = "49>52>64", side = "Alliance", seconds = 306, rides = 1, low = 306, high = 306, pooled = true, sourceBuild = "71542" },
    ["53>44>25>42"] = { chain = "53>44>25>42", side = "Horde", seconds = 559, rides = 1, low = 559, high = 559, pooled = true, sourceBuild = "71542" },
    ["56>18"] = { chain = "56>18", side = "Horde", seconds = 260, rides = 1, low = 260, high = 260, pooled = true, sourceBuild = "71542" },
    ["5>12"] = { chain = "5>12", side = "Alliance", seconds = 61, rides = 1, low = 61, high = 61, pooled = true, sourceBuild = "71542" },
    ["5>2"] = { chain = "5>2", side = "Alliance", seconds = 113, rides = 1, low = 113, high = 113, pooled = true, sourceBuild = "71542" },
    ["66>67"] = { chain = "66>67", side = "Alliance", seconds = 147, rides = 3, low = 147, high = 147, pooled = true, sourceBuild = "71542" },
    ["67>66"] = { chain = "67>66", side = "Alliance", seconds = 150, rides = 2, low = 150, high = 150, pooled = true, sourceBuild = "71542" },
    ["68>11"] = { chain = "68>11", side = "Horde", seconds = 262, rides = 2, low = 262, high = 262, pooled = true, sourceBuild = "71542" },
    ["69>53>44"] = { chain = "69>53>44", side = "Horde", seconds = 277, rides = 2, low = 277, high = 277, pooled = true, sourceBuild = "71542" },
    ["69>53>44>22"] = { chain = "69>53>44>22", side = "Horde", seconds = 534, rides = 1, low = 534, high = 534, pooled = true, sourceBuild = "71542" },
    ["6>2"] = { chain = "6>2", side = "Alliance", seconds = 210, rides = 1, low = 210, high = 210, pooled = true, sourceBuild = "71542" },
    ["6>2>19"] = { chain = "6>2>19", side = "Alliance", seconds = 440, rides = 3, low = 440, high = 441, pooled = true, sourceBuild = "71542" },
    ["6>66"] = { chain = "6>66", side = "Alliance", seconds = 294, rides = 3, low = 294, high = 294, pooled = true, sourceBuild = "71542" },
    ["6>7"] = { chain = "6>7", side = "Alliance", seconds = 129, rides = 1, low = 129, high = 129, pooled = true, sourceBuild = "71542" },
    ["6>74>71"] = { chain = "6>74>71", side = "Alliance", seconds = 173, rides = 2, low = 173, high = 173, pooled = true, sourceBuild = "71542" },
    ["71>5"] = { chain = "71>5", side = "Alliance", seconds = 63, rides = 1, low = 63, high = 63, pooled = true, sourceBuild = "71542" },
    ["74>71"] = { chain = "74>71", side = "Alliance", seconds = 96, rides = 1, low = 96, high = 96, pooled = true, sourceBuild = "71542" },
    ["75>21"] = { chain = "75>21", side = "Horde", seconds = 70, rides = 1, low = 70, high = 70, pooled = true, sourceBuild = "71542" },
    ["75>70"] = { chain = "75>70", side = "Horde", seconds = 77, rides = 2, low = 77, high = 77, pooled = true, sourceBuild = "71542" },
    ["76>17"] = { chain = "76>17", side = "Horde", seconds = 93, rides = 1, low = 93, high = 93, pooled = true, sourceBuild = "71542" },
    ["7>16"] = { chain = "7>16", side = "Alliance", seconds = 113, rides = 1, low = 113, high = 113, pooled = true, sourceBuild = "71542" },
    ["80>25>23"] = { chain = "80>25>23", side = "Horde", seconds = 210, rides = 1, low = 210, high = 210, pooled = true, sourceBuild = "71542" },
    ["80>32>31"] = { chain = "80>32>31", side = "Alliance", seconds = 268, rides = 1, low = 268, high = 268, pooled = true, sourceBuild = "71542" },
} }
