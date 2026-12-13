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
