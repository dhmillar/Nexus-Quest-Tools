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
