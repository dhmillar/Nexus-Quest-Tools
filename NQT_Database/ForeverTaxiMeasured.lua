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

-- User-supplied base flight times: wow_forever_flight_paths.xlsx, All Routes worksheet.
-- SHA256 f06784f652b84ec1737100b1434f6762151305130fd3fd991987e6f71ddf154f.
-- 263 original directed rows (251 durations; 12 TBD). Other sheets duplicate these rows.
-- Native IDs and directed-edge identity: exact 71619 TaxiNodes/TaxiPath CSVs above.
-- Faction-specific rows supersede neutral rows. TBD aliases never receive a guessed time.
-- Spreadsheet names Nordrassil/Riverglades marked unknown; use actual native station IDs.
-- Nighthaven and ordinary Moonglade stations remain distinct. No reverse values inferred.
local suppliedTaxiRows = {
    {2,"Alliance","Rut'theran Village","Auberdine",53},
    {3,"Alliance","Auberdine","Rut'theran Village",53},
    {4,"Alliance","Auberdine","Astranaar",165},
    {5,"Alliance","Astranaar","Auberdine",165},
    {6,"Alliance","Auberdine","Lake Elune'ara",151},
    {7,"Alliance","Lake Elune'ara","Auberdine",151},
    {8,"Alliance","Auberdine","Talonbranch Glade",190},
    {9,"Alliance","Talonbranch Glade","Auberdine",190},
    {10,"Alliance","Auberdine","Stonetalon Peak",181},
    {11,"Alliance","Stonetalon Peak","Auberdine",181},
    {12,"Alliance","Auberdine","Nijel's Point",292},
    {13,"Alliance","Nijel's Point","Auberdine",292},
    {14,"Alliance","Auberdine","Theramore Isle",615},
    {15,"Alliance","Theramore Isle","Auberdine",615},
    {16,"Alliance","Astranaar","Stonetalon Peak",153},
    {17,"Alliance","Stonetalon Peak","Astranaar",153},
    {18,"Alliance","Astranaar","Talrendis Point",150},
    {19,"Alliance","Talrendis Point","Astranaar",150},
    {20,"Alliance","Astranaar","Theramore Isle",381},
    {21,"Alliance","Theramore Isle","Astranaar",381},
    {22,"Alliance","Astranaar","Nordrassil",false},
    {23,"Alliance","Nordrassil","Astranaar",false},
    {24,"Alliance","Talonbranch Glade","Lake Elune'ara",77},
    {25,"Alliance","Lake Elune'ara","Talonbranch Glade",77},
    {26,"Alliance","Talonbranch Glade","Everlook",121},
    {27,"Alliance","Everlook","Talonbranch Glade",121},
    {28,"Alliance","Lake Elune'ara","Everlook",142},
    {29,"Alliance","Everlook","Lake Elune'ara",142},
    {30,"Neutral","Lake Elune'ara","Nordrassil",false},
    {31,"Neutral","Nordrassil","Lake Elune'ara",false},
    {32,"Neutral","Everlook","Nordrassil",false},
    {33,"Neutral","Nordrassil","Everlook",false},
    {34,"Alliance","Everlook","Talrendis Point",191},
    {35,"Alliance","Talrendis Point","Everlook",191},
    {36,"Alliance","Nijel's Point","Stonetalon Peak",120},
    {37,"Alliance","Stonetalon Peak","Nijel's Point",120},
    {38,"Alliance","Nijel's Point","Feathermoon Stronghold",232},
    {39,"Alliance","Feathermoon Stronghold","Nijel's Point",232},
    {40,"Alliance","Nijel's Point","Theramore Isle",308},
    {41,"Alliance","Theramore Isle","Nijel's Point",308},
    {42,"Alliance","Feathermoon Stronghold","Thalanaar",179},
    {43,"Alliance","Thalanaar","Feathermoon Stronghold",179},
    {44,"Alliance","Feathermoon Stronghold","Cenarion Hold",329},
    {45,"Alliance","Cenarion Hold","Feathermoon Stronghold",329},
    {46,"Alliance","Thalanaar","Theramore Isle",160},
    {47,"Alliance","Theramore Isle","Thalanaar",160},
    {48,"Alliance","Thalanaar","Gadgetzan",177},
    {49,"Alliance","Gadgetzan","Thalanaar",177},
    {50,"Alliance","Theramore Isle","Ratchet",115},
    {51,"Alliance","Ratchet","Theramore Isle",115},
    {52,"Alliance","Theramore Isle","Gadgetzan",228},
    {53,"Alliance","Gadgetzan","Theramore Isle",228},
    {54,"Neutral","Gadgetzan","Marshal's Refuge",106},
    {55,"Neutral","Marshal's Refuge","Gadgetzan",106},
    {56,"Neutral","Gadgetzan","Cenarion Hold",192},
    {57,"Neutral","Cenarion Hold","Gadgetzan",192},
    {58,"Neutral","Marshal's Refuge","Cenarion Hold",92},
    {59,"Neutral","Cenarion Hold","Marshal's Refuge",92},
    {60,"Alliance","Ratchet","Talrendis Point",135},
    {61,"Alliance","Talrendis Point","Ratchet",135},
    {62,"Horde","Orgrimmar","The Crossroads",110},
    {63,"Horde","The Crossroads","Orgrimmar",110},
    {64,"Horde","Orgrimmar","Thunder Bluff",224},
    {65,"Horde","Thunder Bluff","Orgrimmar",224},
    {66,"Horde","Orgrimmar","Splintertree Post",96},
    {67,"Horde","Splintertree Post","Orgrimmar",96},
    {68,"Horde","Orgrimmar","Valormok",99},
    {69,"Horde","Valormok","Orgrimmar",99},
    {70,"Horde","Orgrimmar","Bloodvenom Post",255},
    {71,"Horde","Bloodvenom Post","Orgrimmar",255},
    {72,"Horde","Orgrimmar","Everlook",314},
    {73,"Horde","Everlook","Orgrimmar",314},
    {74,"Horde","Orgrimmar","Gadgetzan",417},
    {75,"Horde","Gadgetzan","Orgrimmar",417},
    {76,"Horde","The Crossroads","Ratchet",52},
    {77,"Horde","Ratchet","The Crossroads",52},
    {78,"Horde","The Crossroads","Camp Taurajo",90},
    {79,"Horde","Camp Taurajo","The Crossroads",90},
    {80,"Horde","The Crossroads","Thunder Bluff",159},
    {81,"Horde","Thunder Bluff","The Crossroads",159},
    {82,"Horde","The Crossroads","Sun Rock Retreat",149},
    {83,"Horde","Sun Rock Retreat","The Crossroads",149},
    {84,"Horde","The Crossroads","Splintertree Post",162},
    {85,"Horde","Splintertree Post","The Crossroads",162},
    {86,"Horde","The Crossroads","Zoram'gar Outpost",230},
    {87,"Horde","Zoram'gar Outpost","The Crossroads",230},
    {88,"Horde","The Crossroads","Valormok",172},
    {89,"Horde","Valormok","The Crossroads",172},
    {90,"Horde","The Crossroads","Brackenwall Village",162},
    {91,"Horde","Brackenwall Village","The Crossroads",162},
    {92,"Horde","The Crossroads","Freewind Post",184},
    {93,"Horde","Freewind Post","The Crossroads",184},
    {94,"Horde","The Crossroads","Gadgetzan",303},
    {95,"Horde","Gadgetzan","The Crossroads",303},
    {96,"Horde","Camp Taurajo","Thunder Bluff",114},
    {97,"Horde","Thunder Bluff","Camp Taurajo",114},
    {98,"Horde","Camp Taurajo","Brackenwall Village",97},
    {99,"Horde","Brackenwall Village","Camp Taurajo",97},
    {100,"Horde","Camp Taurajo","Freewind Post",125},
    {101,"Horde","Freewind Post","Camp Taurajo",125},
    {102,"Horde","Thunder Bluff","Sun Rock Retreat",182},
    {103,"Horde","Sun Rock Retreat","Thunder Bluff",182},
    {104,"Horde","Thunder Bluff","Shadowprey Village",159},
    {105,"Horde","Shadowprey Village","Thunder Bluff",159},
    {106,"Horde","Thunder Bluff","Camp Mojache",252},
    {107,"Horde","Camp Mojache","Thunder Bluff",252},
    {108,"Horde","Thunder Bluff","Brackenwall Village",238},
    {109,"Horde","Brackenwall Village","Thunder Bluff",238},
    {110,"Horde","Thunder Bluff","Freewind Post",204},
    {111,"Horde","Freewind Post","Thunder Bluff",204},
    {112,"Horde","Thunder Bluff","Gadgetzan",304},
    {113,"Horde","Gadgetzan","Thunder Bluff",304},
    {114,"Horde","Sun Rock Retreat","Zoram'gar Outpost",135},
    {115,"Horde","Zoram'gar Outpost","Sun Rock Retreat",135},
    {116,"Horde","Sun Rock Retreat","Shadowprey Village",199},
    {117,"Horde","Shadowprey Village","Sun Rock Retreat",199},
    {118,"Horde","Splintertree Post","Zoram'gar Outpost",166},
    {119,"Horde","Zoram'gar Outpost","Splintertree Post",166},
    {120,"Horde","Splintertree Post","Valormok",96},
    {121,"Horde","Valormok","Splintertree Post",96},
    {122,"Horde","Splintertree Post","Nordrassil",false},
    {123,"Horde","Nordrassil","Splintertree Post",false},
    {124,"Horde","Valormok","Bloodvenom Post",233},
    {125,"Horde","Bloodvenom Post","Valormok",233},
    {126,"Horde","Valormok","Everlook",131},
    {127,"Horde","Everlook","Valormok",131},
    {128,"Horde","Bloodvenom Post","Nighthaven",100},
    {129,"Horde","Nighthaven","Bloodvenom Post",100},
    {130,"Horde","Bloodvenom Post","Everlook",133},
    {131,"Horde","Everlook","Bloodvenom Post",133},
    {132,"Horde","Nighthaven","Everlook",142},
    {133,"Horde","Everlook","Nighthaven",142},
    {134,"Horde","Shadowprey Village","Camp Mojache",175},
    {135,"Horde","Camp Mojache","Shadowprey Village",175},
    {136,"Horde","Camp Mojache","Freewind Post",107},
    {137,"Horde","Freewind Post","Camp Mojache",107},
    {138,"Horde","Camp Mojache","Cenarion Hold",239},
    {139,"Horde","Cenarion Hold","Camp Mojache",239},
    {140,"Horde","Brackenwall Village","Gadgetzan",211},
    {141,"Horde","Gadgetzan","Brackenwall Village",211},
    {142,"Horde","Freewind Post","Gadgetzan",90},
    {143,"Horde","Gadgetzan","Freewind Post",90},
    {144,"Alliance","Stormwind","Sentinel Hill",78},
    {145,"Alliance","Sentinel Hill","Stormwind",78},
    {146,"Alliance","Stormwind","Lakeshire",113},
    {147,"Alliance","Lakeshire","Stormwind",113},
    {148,"Alliance","Stormwind","Darkshire",116},
    {149,"Alliance","Darkshire","Stormwind",116},
    {150,"Alliance","Stormwind","Booty Bay",245},
    {151,"Alliance","Booty Bay","Stormwind",245},
    {152,"Alliance","Stormwind","Nethergarde Keep",176},
    {153,"Alliance","Nethergarde Keep","Stormwind",176},
    {154,"Alliance","Stormwind","Morgan's Vigil",156},
    {155,"Alliance","Morgan's Vigil","Stormwind",156},
    {156,"Alliance","Stormwind","Thorium Point",255},
    {157,"Alliance","Thorium Point","Stormwind",255},
    {158,"Alliance","Stormwind","Ironforge",259},
    {159,"Alliance","Ironforge","Stormwind",259},
    {160,"Alliance","Sentinel Hill","Lakeshire",130},
    {161,"Alliance","Lakeshire","Sentinel Hill",130},
    {162,"Alliance","Sentinel Hill","Darkshire",97},
    {163,"Alliance","Darkshire","Sentinel Hill",97},
    {164,"Alliance","Sentinel Hill","Booty Bay",185},
    {165,"Alliance","Booty Bay","Sentinel Hill",185},
    {166,"Alliance","Lakeshire","Darkshire",60},
    {167,"Alliance","Darkshire","Lakeshire",60},
    {168,"Alliance","Lakeshire","Morgan's Vigil",62},
    {169,"Alliance","Morgan's Vigil","Lakeshire",62},
    {170,"Alliance","Darkshire","Booty Bay",171},
    {171,"Alliance","Booty Bay","Darkshire",171},
    {172,"Alliance","Darkshire","Nethergarde Keep",91},
    {173,"Alliance","Nethergarde Keep","Darkshire",91},
    {174,"Alliance","Morgan's Vigil","Thorium Point",106},
    {175,"Alliance","Thorium Point","Morgan's Vigil",106},
    {176,"Alliance","Thorium Point","Ironforge",95},
    {177,"Alliance","Ironforge","Thorium Point",95},
    {178,"Alliance","Ironforge","Thelsamar",109},
    {179,"Alliance","Thelsamar","Ironforge",109},
    {180,"Alliance","Ironforge","Menethil Harbor",128},
    {181,"Alliance","Menethil Harbor","Ironforge",128},
    {182,"Alliance","Ironforge","Refuge Pointe",259},
    {183,"Alliance","Refuge Pointe","Ironforge",259},
    {184,"Alliance","Ironforge","Southshore",256},
    {185,"Alliance","Southshore","Ironforge",256},
    {186,"Alliance","Ironforge","Aerie Peak",298},
    {187,"Alliance","Aerie Peak","Ironforge",298},
    {188,"Alliance","Ironforge","Chillwind Camp",299},
    {189,"Alliance","Chillwind Camp","Ironforge",299},
    {190,"Alliance","Ironforge","Light's Hope Chapel",384},
    {191,"Alliance","Light's Hope Chapel","Ironforge",384},
    {192,"Alliance","Thelsamar","Menethil Harbor",152},
    {193,"Alliance","Menethil Harbor","Thelsamar",152},
    {194,"Alliance","Thelsamar","Refuge Pointe",165},
    {195,"Alliance","Refuge Pointe","Thelsamar",165},
    {196,"Alliance","Menethil Harbor","Refuge Pointe",113},
    {197,"Alliance","Refuge Pointe","Menethil Harbor",113},
    {198,"Alliance","Menethil Harbor","Southshore",107},
    {199,"Alliance","Southshore","Menethil Harbor",107},
    {200,"Alliance","Refuge Pointe","Southshore",86},
    {201,"Alliance","Southshore","Refuge Pointe",86},
    {202,"Alliance","Refuge Pointe","Aerie Peak",72},
    {203,"Alliance","Aerie Peak","Refuge Pointe",72},
    {204,"Alliance","Southshore","Aerie Peak",71},
    {205,"Alliance","Aerie Peak","Southshore",71},
    {206,"Alliance","Southshore","Chillwind Camp",81},
    {207,"Alliance","Chillwind Camp","Southshore",81},
    {208,"Alliance","Southshore","Riverglades",false},
    {209,"Alliance","Riverglades","Southshore",false},
    {210,"Alliance","Aerie Peak","Chillwind Camp",84},
    {211,"Alliance","Chillwind Camp","Aerie Peak",84},
    {212,"Alliance","Aerie Peak","Light's Hope Chapel",163},
    {213,"Alliance","Light's Hope Chapel","Aerie Peak",163},
    {214,"Alliance","Chillwind Camp","Light's Hope Chapel",147},
    {215,"Alliance","Light's Hope Chapel","Chillwind Camp",147},
    {216,"Neutral","Thorium Point","Kargath",60},
    {217,"Horde","Undercity","The Sepulcher",106},
    {218,"Horde","The Sepulcher","Undercity",106},
    {219,"Horde","Undercity","Tarren Mill",141},
    {220,"Horde","Tarren Mill","Undercity",141},
    {221,"Horde","Undercity","Hammerfall",301},
    {222,"Horde","Hammerfall","Undercity",301},
    {223,"Horde","Undercity","Revantusk Village",284},
    {224,"Horde","Revantusk Village","Undercity",284},
    {225,"Horde","Undercity","Light's Hope Chapel",261},
    {226,"Horde","Light's Hope Chapel","Undercity",261},
    {227,"Horde","Undercity","Kargath",488},
    {228,"Horde","Kargath","Undercity",488},
    {229,"Horde","The Sepulcher","Tarren Mill",95},
    {230,"Horde","Tarren Mill","The Sepulcher",95},
    {231,"Horde","Tarren Mill","Hammerfall",117},
    {232,"Horde","Hammerfall","Tarren Mill",117},
    {233,"Horde","Tarren Mill","Revantusk Village",159},
    {234,"Horde","Revantusk Village","Tarren Mill",159},
    {235,"Horde","Tarren Mill","Light's Hope Chapel",329},
    {236,"Horde","Light's Hope Chapel","Tarren Mill",329},
    {237,"Horde","Tarren Mill","Riverglades",false},
    {238,"Horde","Riverglades","Tarren Mill",false},
    {239,"Horde","Hammerfall","Revantusk Village",91},
    {240,"Horde","Revantusk Village","Hammerfall",91},
    {241,"Horde","Hammerfall","Kargath",259},
    {242,"Horde","Kargath","Hammerfall",259},
    {243,"Horde","Revantusk Village","Light's Hope Chapel",140},
    {244,"Horde","Light's Hope Chapel","Revantusk Village",140},
    {245,"Horde","Kargath","Thorium Point",56},
    {246,"Horde","Thorium Point","Kargath",56},
    {247,"Horde","Kargath","Flame Crest",68},
    {248,"Horde","Flame Crest","Kargath",68},
    {249,"Horde","Kargath","Stonard",282},
    {250,"Horde","Stonard","Kargath",282},
    {251,"Horde","Kargath","Booty Bay",406},
    {252,"Horde","Booty Bay","Kargath",406},
    {253,"Horde","Kargath","Grom'gol Base Camp",312},
    {254,"Horde","Grom'gol Base Camp","Kargath",312},
    {255,"Horde","Thorium Point","Flame Crest",60},
    {256,"Horde","Flame Crest","Thorium Point",60},
    {257,"Horde","Flame Crest","Stonard",213},
    {258,"Horde","Stonard","Flame Crest",213},
    {259,"Horde","Stonard","Booty Bay",230},
    {260,"Horde","Booty Bay","Stonard",230},
    {261,"Horde","Stonard","Grom'gol Base Camp",179},
    {262,"Horde","Grom'gol Base Camp","Stonard",179},
    {263,"Horde","Grom'gol Base Camp","Booty Bay",81},
    {264,"Horde","Booty Bay","Grom'gol Base Camp",81},
}
NQT.ForeverSuppliedTaxiRows=suppliedTaxiRows
local suppliedTaxiBySide={
    Alliance={
        ["2>4"]={78,true,144},
        ["2>5"]={113,true,146},
        ["2>6"]={259,true,158},
        ["2>12"]={116,true,148},
        ["2>19"]={245,true,150},
        ["2>45"]={176,true,152},
        ["2>71"]={156,true,154},
        ["2>74"]={255,false,156},
        ["4>2"]={78,true,145},
        ["4>5"]={130,true,160},
        ["4>12"]={97,true,162},
        ["4>19"]={185,true,164},
        ["5>2"]={113,true,147},
        ["5>4"]={130,true,161},
        ["5>12"]={60,true,166},
        ["5>71"]={62,true,168},
        ["6>2"]={259,true,159},
        ["6>7"]={128,true,180},
        ["6>8"]={109,true,178},
        ["6>14"]={256,true,184},
        ["6>16"]={259,true,182},
        ["6>43"]={298,true,186},
        ["6>66"]={299,true,188},
        ["6>67"]={384,true,190},
        ["6>74"]={95,true,177},
        ["7>6"]={128,true,181},
        ["7>8"]={152,true,193},
        ["7>14"]={107,true,198},
        ["7>16"]={113,true,196},
        ["8>6"]={109,true,179},
        ["8>7"]={152,true,192},
        ["8>16"]={165,true,194},
        ["12>2"]={116,true,149},
        ["12>4"]={97,true,163},
        ["12>5"]={60,true,167},
        ["12>19"]={171,true,170},
        ["12>45"]={91,true,172},
        ["14>6"]={256,true,185},
        ["14>7"]={107,true,199},
        ["14>16"]={86,true,201},
        ["14>43"]={71,true,204},
        ["14>66"]={81,true,206},
        ["14>3276"]={false,false,208},
        ["16>6"]={259,true,183},
        ["16>7"]={113,true,197},
        ["16>8"]={165,true,195},
        ["16>14"]={86,true,200},
        ["16>43"]={72,true,202},
        ["19>2"]={245,true,151},
        ["19>4"]={185,true,165},
        ["19>12"]={171,true,171},
        ["26>27"]={53,true,3},
        ["26>28"]={165,true,4},
        ["26>32"]={615,true,14},
        ["26>33"]={181,true,10},
        ["26>37"]={292,true,12},
        ["26>49"]={151,true,6},
        ["26>65"]={190,true,8},
        ["27>26"]={53,true,2},
        ["28>26"]={165,true,5},
        ["28>32"]={381,false,20},
        ["28>33"]={153,true,16},
        ["28>64"]={150,true,18},
        ["28>559"]={false,false,22},
        ["28>3242"]={false,false,22},
        ["31>32"]={160,true,46},
        ["31>39"]={177,true,48},
        ["31>41"]={179,true,43},
        ["32>26"]={615,true,15},
        ["32>28"]={381,false,21},
        ["32>31"]={160,true,47},
        ["32>37"]={308,true,41},
        ["32>39"]={228,true,52},
        ["32>80"]={115,true,50},
        ["33>26"]={181,true,11},
        ["33>28"]={153,true,17},
        ["33>37"]={120,true,37},
        ["37>26"]={292,true,13},
        ["37>32"]={308,true,40},
        ["37>33"]={120,true,36},
        ["37>41"]={232,true,38},
        ["39>31"]={177,true,49},
        ["39>32"]={228,true,53},
        ["39>73"]={192,true,56},
        ["39>79"]={106,true,54},
        ["41>31"]={179,true,42},
        ["41>37"]={232,true,39},
        ["41>73"]={329,true,44},
        ["43>6"]={298,true,187},
        ["43>14"]={71,true,205},
        ["43>16"]={72,true,203},
        ["43>66"]={84,true,210},
        ["43>67"]={163,true,212},
        ["45>2"]={176,true,153},
        ["45>12"]={91,true,173},
        ["49>26"]={151,true,7},
        ["49>52"]={142,true,28},
        ["49>65"]={77,true,25},
        ["49>559"]={false,false,30},
        ["49>3242"]={false,false,30},
        ["52>49"]={142,true,29},
        ["52>64"]={191,true,34},
        ["52>65"]={121,true,27},
        ["52>559"]={false,false,32},
        ["52>3242"]={false,true,32},
        ["64>28"]={150,true,19},
        ["64>52"]={191,true,35},
        ["64>80"]={135,true,61},
        ["65>26"]={190,true,9},
        ["65>49"]={77,true,24},
        ["65>52"]={121,true,26},
        ["66>6"]={299,true,189},
        ["66>14"]={81,true,207},
        ["66>43"]={84,true,211},
        ["66>67"]={147,true,214},
        ["67>6"]={384,true,191},
        ["67>43"]={163,true,213},
        ["67>66"]={147,true,215},
        ["71>2"]={156,true,155},
        ["71>5"]={62,true,169},
        ["71>74"]={106,true,174},
        ["73>39"]={192,true,57},
        ["73>41"]={329,true,45},
        ["73>79"]={92,true,59},
        ["74>2"]={255,false,157},
        ["74>6"]={95,true,176},
        ["74>71"]={106,true,175},
        ["79>39"]={106,true,55},
        ["79>73"]={92,true,58},
        ["80>32"]={115,true,51},
        ["80>64"]={135,true,60},
        ["559>28"]={false,false,23},
        ["559>49"]={false,false,31},
        ["559>52"]={false,false,33},
        ["3242>28"]={false,false,23},
        ["3242>49"]={false,false,31},
        ["3242>52"]={false,true,33},
        ["3276>14"]={false,false,209},
    },
    Horde={
        ["10>11"]={106,true,218},
        ["10>13"]={95,true,229},
        ["11>10"]={106,true,217},
        ["11>13"]={141,true,219},
        ["11>17"]={301,true,221},
        ["11>21"]={488,true,227},
        ["11>68"]={261,true,225},
        ["11>76"]={284,true,223},
        ["13>10"]={95,true,230},
        ["13>11"]={141,true,220},
        ["13>17"]={117,true,231},
        ["13>68"]={329,false,235},
        ["13>76"]={159,true,233},
        ["13>3203"]={false,false,237},
        ["17>11"]={301,true,222},
        ["17>13"]={117,true,232},
        ["17>21"]={259,true,241},
        ["17>76"]={91,true,239},
        ["18>20"]={81,true,264},
        ["18>21"]={406,true,252},
        ["18>56"]={230,true,260},
        ["20>18"]={81,true,263},
        ["20>21"]={312,true,254},
        ["20>56"]={179,true,262},
        ["21>11"]={488,true,228},
        ["21>17"]={259,true,242},
        ["21>18"]={406,true,251},
        ["21>20"]={312,true,253},
        ["21>56"]={282,true,249},
        ["21>70"]={68,true,247},
        ["21>75"]={56,true,245},
        ["22>23"]={224,true,65},
        ["22>25"]={159,true,81},
        ["22>29"]={182,true,102},
        ["22>30"]={204,true,110},
        ["22>38"]={159,true,104},
        ["22>40"]={304,true,112},
        ["22>42"]={252,true,106},
        ["22>55"]={238,true,108},
        ["22>77"]={114,true,97},
        ["23>22"]={224,true,64},
        ["23>25"]={110,true,62},
        ["23>40"]={417,true,74},
        ["23>44"]={99,true,68},
        ["23>48"]={255,true,70},
        ["23>53"]={314,true,72},
        ["23>61"]={96,true,66},
        ["25>22"]={159,true,80},
        ["25>23"]={110,true,63},
        ["25>29"]={149,true,82},
        ["25>30"]={184,true,92},
        ["25>40"]={303,true,94},
        ["25>44"]={172,true,88},
        ["25>55"]={162,true,90},
        ["25>58"]={230,true,86},
        ["25>61"]={162,true,84},
        ["25>77"]={90,true,78},
        ["25>80"]={52,true,76},
        ["29>22"]={182,true,103},
        ["29>25"]={149,true,83},
        ["29>38"]={199,true,116},
        ["29>58"]={135,false,114},
        ["30>22"]={204,true,111},
        ["30>25"]={184,true,93},
        ["30>40"]={90,true,142},
        ["30>42"]={107,true,137},
        ["30>77"]={125,true,101},
        ["38>22"]={159,true,105},
        ["38>29"]={199,true,117},
        ["38>42"]={175,true,134},
        ["40>22"]={304,true,113},
        ["40>23"]={417,true,75},
        ["40>25"]={303,true,95},
        ["40>30"]={90,true,143},
        ["40>55"]={211,true,141},
        ["40>72"]={192,true,56},
        ["40>79"]={106,true,54},
        ["42>22"]={252,true,107},
        ["42>30"]={107,true,136},
        ["42>38"]={175,true,135},
        ["42>72"]={239,true,138},
        ["44>23"]={99,true,69},
        ["44>25"]={172,true,89},
        ["44>48"]={233,true,124},
        ["44>53"]={131,true,126},
        ["44>61"]={96,true,121},
        ["48>23"]={255,true,71},
        ["48>44"]={233,true,125},
        ["48>53"]={133,true,130},
        ["48>63"]={100,false,128},
        ["53>23"]={314,true,73},
        ["53>44"]={131,true,127},
        ["53>48"]={133,true,131},
        ["53>63"]={142,false,133},
        ["53>559"]={false,false,32},
        ["53>3242"]={false,true,32},
        ["55>22"]={238,true,109},
        ["55>25"]={162,true,91},
        ["55>40"]={211,true,140},
        ["55>77"]={97,false,99},
        ["56>18"]={230,true,259},
        ["56>20"]={179,true,261},
        ["56>21"]={282,true,250},
        ["56>70"]={213,true,258},
        ["58>25"]={230,true,87},
        ["58>29"]={135,false,115},
        ["58>61"]={166,true,119},
        ["61>23"]={96,true,67},
        ["61>25"]={162,true,85},
        ["61>44"]={96,true,120},
        ["61>58"]={166,true,118},
        ["61>559"]={false,false,122},
        ["61>3242"]={false,false,122},
        ["63>48"]={100,false,129},
        ["63>53"]={142,false,132},
        ["68>11"]={261,true,226},
        ["68>13"]={329,false,236},
        ["68>76"]={140,true,244},
        ["69>559"]={false,false,30},
        ["69>3242"]={false,false,30},
        ["70>21"]={68,true,248},
        ["70>56"]={213,true,257},
        ["70>75"]={60,true,256},
        ["72>40"]={192,true,57},
        ["72>42"]={239,true,139},
        ["72>79"]={92,true,59},
        ["75>21"]={56,true,246},
        ["75>70"]={60,true,255},
        ["76>11"]={284,true,224},
        ["76>13"]={159,true,234},
        ["76>17"]={91,true,240},
        ["76>68"]={140,true,243},
        ["77>22"]={114,true,96},
        ["77>25"]={90,true,79},
        ["77>30"]={125,true,100},
        ["77>55"]={97,false,98},
        ["79>40"]={106,true,55},
        ["79>72"]={92,true,58},
        ["80>25"]={52,true,77},
        ["559>53"]={false,false,33},
        ["559>61"]={false,false,123},
        ["559>69"]={false,false,31},
        ["3203>13"]={false,false,238},
        ["3242>53"]={false,true,33},
        ["3242>61"]={false,false,123},
        ["3242>69"]={false,false,31},
    },
}

-- Name identity is useful for a display-only ETA when the native board
-- exposes its exact ordered station labels but not numeric IDs. Never use
-- this derived lookup as the authority of a saved flight or a click.
local suppliedNameNodes={}
local suppliedLabels={}
for _,r in ipairs(suppliedTaxiRows) do suppliedLabels[r[1]]=r end
for side,bank in pairs(suppliedTaxiBySide) do
    local names={};suppliedNameNodes[side]=names
    local function bind(label,node)
        if names[label]==nil then names[label]=node
        elseif names[label]~=node then names[label]=false end
    end
    for key,value in pairs(bank) do
        local a,b=key:match("^(%d+)>(%d+)$")
        local row=suppliedLabels[value[3]]
        if a and b and row then bind(row[3],tonumber(a));bind(row[4],tonumber(b)) end
    end
end
function NQT.GetSuppliedTaxiNameNode(side,label)
    local bank=suppliedNameNodes[side]
    if not bank then return end
    local node=bank[label]
    if type(node)=="number" then return node end
    -- Positively identified native names of the new TBD stations are
    -- distinct even where the supplied region label is ambiguous. This
    -- lookup is only consumed by display-only native-label estimates.
    if label=="Summit of Eternity" then return 559 end
    if label=="Tainted Foothills" then return 3242 end
    if side=="Alliance" and label=="Farholde Keep" then return 3276 end
    if side=="Horde" and label=="Rog'mar" then return 3203 end
end

-- Name-based nominal receipts may add only verified direct spreadsheet
-- legs. Multi-hop endpoint rows must never count as individual legs.
function NQT.IsSuppliedTaxiDirectRow(side,rowID)
    local bank=suppliedTaxiBySide[side]
    if not bank then return false end
    for _,row in pairs(bank) do if row[3]==rowID and row[2]==true then return true end end
    return false
end

-- The spreadsheet records endpoint travel times, not intermediate waypoints.
-- A direct edge time is never used for a different multi-leg route.
-- A non-direct workbook endpoint time is a labelled fallback only; it
-- cannot override the durations of a positively witnessed full itinerary.
-- Positive native booking endpoints may support a labelled estimate while
-- interior slots settle. Any TBD endpoint or leg blocks that fallback
-- until an actual, complete ride has been measured.
function NQT.GetSuppliedTaxiEstimate(side, from, to, chain, confirmedEndpoints)
    local bank=suppliedTaxiBySide[side]
    if not bank or type(from)~="number" or type(to)~="number" or from==to then return end
    local row=bank[from..">"..to]
    local function newStation(n) return n==559 or n==3242 or n==3203 or n==3276 end
    if chain==nil and confirmedEndpoints then
        if row then return row[1],row[1]==false and "tbd" or "endpoint",row[3] end
        if newStation(from) or newStation(to) then return false,"tbd" end
        return
    end
    if type(chain)~="string" then return end
    local ids,seen={},{}
    for token in chain:gmatch("[^>]+") do
        local n=tonumber(token)
        if not n or n<=0 or n%1~=0 or token~=tostring(n) or seen[n] or #ids>=33 then return end
        ids[#ids+1],seen[n]=n,true
    end
    if #ids<2 or ids[1]~=from or ids[#ids]~=to or table.concat(ids,">")~=chain then return end
    if row and row[1]==false then return false,"tbd",row[3] end
    if newStation(from) or newStation(to) then return false,"tbd" end
    if row and #ids==2 then return row[1],"endpoint",row[3] end
    local total,mixed=0,false
    for i=2,#ids do
        local fromID,toID=ids[i-1],ids[i]
        local leg=bank[fromID..">"..toID]
        if leg and leg[1]==false then return false,"tbd",leg[3] end
        if newStation(fromID) or newStation(toID) then return false,"tbd" end
        if leg and leg[2]==true then
            if total then total=total+leg[1] end
        else
            -- Existing 71542 nominal leg times were already verified on
            -- exact 71619 directed TaxiPath edges. Fill only missing
            -- individual legs; never replace a supplied time or a TBD.
            local rows=NQT.ForeverTaxiLegEstimates and NQT.ForeverTaxiLegEstimates["71619"]
            local seconds=rows and rows[fromID] and rows[fromID][toID]
            if type(seconds)=="number" and seconds>=5 and seconds<=5400 and total then
                mixed=true;total=total+seconds
            else total=nil end
        end
    end
    if total and total>=5 and total<=5400 then return total,mixed and "mixed" or "legs" end
    -- Every actual leg was checked for explicit TBD first. A known
    -- endpoint estimate may still be useful when a nominal leg is absent,
    -- but never treat it as a measured or exact itinerary duration.
    if row and row[2]==false and type(row[1])=="number" then return row[1],"endpoint-fallback",row[3] end
end
