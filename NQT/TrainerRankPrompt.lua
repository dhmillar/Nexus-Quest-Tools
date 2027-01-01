-- Native Forever action-bar spell rank upgrades, explicit user-click writes only.
-- Independently generated 71619 rank families. The installed Wowdee 2.1.50
-- was reviewed for API behavior: a direct spell ID, known-rank lookup,
-- before/after trainer comparison and C_Spell.PickupSpell. No donor code.
local _,AT=...
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return false end
    local ok,a,b,c,d,e=pcall(fn,...)
    if not ok or not (ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) and ordinary(e)) then return false end
    return true,a,b,c,d,e
end
local function value(fn,...)
    local ok,a=call(fn,...);if ok then return a end
end
local function accepted(fn,...)
    local ok,a=call(fn,...);return ok and a~=false
end
local function field(t,k)
    if ordinary(t) and type(t)=="table" and ordinary(t[k]) then return t[k] end
end
local function integer(n,lo,hi)
    return type(n)=="number" and n>=lo and n<=hi and n==math.floor(n)
end
local function id(n) return integer(n,1,2147483647) end
local function enabled() return AT.db and AT.db.enabled==true end
local function say(message)
    local chat=DEFAULT_CHAT_FRAME
    if chat and type(chat.AddMessage)=="function" then chat:AddMessage("|cffdfbf67NQT:|r "..message) end
end
local ok,version,build,_,interface=call(GetBuildInfo)
local supported={[71346]=true,[71427]=true,[71542]=true,[71619]=true}
if not ok or version~="1.60.1" or interface~=16001 or not supported[tonumber(build)] then return end
local book,spell,bar=C_SpellBook,C_Spell,C_ActionBar
local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
local spellItem=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
if not (book and spell and bar and bank~=nil and spellItem~=nil and C_Timer and StaticPopupDialogs) then return end

-- Exact ranked class-spell IDs independently joined from SpellName, Spell,
-- SpellMisc, SkillLineAbility, SkillLine and SkillRaceClassInfo for 71619.
-- A reviewed older donor family can disambiguate equal-rank duplicates
-- only where every ID has current exact rank and class-line membership.
-- Frost Blast without that membership is not inferred.
local function catalog(classID)
    local classBit=2^(classID-1)
    local out={}
    for _,ranks in ipairs({
    { 1, 100, 6178, 11578 }, -- Charge
    { 1, 12695, 12696 }, -- Charge Rage Bonus Effect
    { 1, 1715, 7372, 7373 }, -- Hamstring
    { 1, 78, 284, 285, 1608, 11564, 11565, 11566, 11567, 25286 }, -- Heroic Strike
    { 1, 12290, 12963 }, -- Improved Overpower
    { 1, 12288, 12707, 12708 }, -- Improved Pummel
    { 1, 694, 7400, 7402, 20559, 20560 }, -- Mocking Blow
    { 1, 12294, 21551, 21552, 21553 }, -- Mortal Strike
    { 1, 7384, 7887, 11584, 11585 }, -- Overpower
    { 1, 772, 6546, 6547, 6548, 11572, 11573, 11574 }, -- Rend
    { 1, 6343, 8198, 8204, 8205, 11580, 11581 }, -- Thunder Clap
    { 1, 6673, 5242, 6192, 11549, 11550, 11551, 25289 }, -- Battle Shout
    { 1, 23881, 23892, 23893, 23894 }, -- Bloodthirst
    { 1, 845, 7369, 11608, 11609, 20569 }, -- Cleave
    { 1, 1160, 6190, 11554, 11555, 11556 }, -- Demoralizing Shout
    { 1, 5308, 20658, 20660, 20661, 20662 }, -- Execute
    { 1, 12318, 12857, 12858, 12860, 12861 }, -- Improved Battle Shout
    { 1, 12327, 12886 }, -- Improved Challenging Shout
    { 1, 12324, 12876, 12877, 12878, 12879 }, -- Improved Demoralizing Shout
    { 1, 19870, 19871 }, -- Improved Intimidating Shout
    { 1, 20252, 20616, 20617 }, -- Intercept
    { 1, 6552, 6554 }, -- Pummel
    { 1, 1240193, 1464, 8820, 11604, 11605 }, -- Slam
    { 1, 12945, 12307, 12944 }, -- Improved Shield Block
    { 1, 12302, 12765 }, -- Improved Taunt
    { 1, 6572, 6574, 7379, 11600, 11601, 25288 }, -- Revenge
    { 1, 72, 1671, 1672 }, -- Shield Bash
    { 1, 23922, 23923, 23924, 23925 }, -- Shield Slam
    { 1, 7386, 7405, 8380, 11596, 11597 }, -- Sunder Armor
    { 2, 19740, 19834, 19835, 19836, 19837, 19838, 25291 }, -- Blessing of Might
    { 2, 415068, 415069, 415070, 415071, 415072, 415073 }, -- Exorcism
    { 2, 25782, 25916 }, -- Greater Blessing of Might
    { 2, 679, 678, 1866, 680, 2495, 5569, 10332, 10333 }, -- Holy Strike
    { 2, 20042, 20045, 20046, 20047, 20048 }, -- Improved Blessing of Might
    { 2, 20091, 20092 }, -- Improved Retribution Aura
    { 2, 20335, 20336, 20337 }, -- Improved Seal of the Crusader
    { 2, 7294, 10298, 10299, 10300, 10301 }, -- Retribution Aura
    { 2, 20375, 20915, 20918, 20919, 20920 }, -- Seal of Command
    { 2, 21082, 20162, 20305, 20306, 20307, 20308 }, -- Seal of the Crusader
    { 2, 1022, 5599, 10278 }, -- Blessing of Protection
    { 2, 6940, 20729 }, -- Blessing of Sacrifice
    { 2, 465, 10290, 643, 10291, 1032, 10292, 10293 }, -- Devotion Aura
    { 2, 498, 5573 }, -- Divine Protection
    { 2, 642, 1020 }, -- Divine Shield
    { 2, 19891, 19899, 19900 }, -- Fire Resistance Aura
    { 2, 19888, 19897, 19898 }, -- Frost Resistance Aura
    { 2, 853, 5588, 5589, 10308 }, -- Hammer of Justice
    { 2, 20925, 20927, 20928, 1239570 }, -- Holy Shield
    { 2, 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 }, -- Seal of Fury
    { 2, 19876, 19895, 19896 }, -- Shadow Resistance Aura
    { 2, 20148, 20149 }, -- Shield Specialization
    { 2, 19742, 19850, 19852, 19853, 19854, 25290 }, -- Blessing of Wisdom
    { 2, 26573, 20116, 20922, 20923, 20924 }, -- Consecration
    { 2, 879, 5614, 5615, 10312, 10313, 10314 }, -- Exorcism
    { 2, 19750, 19939, 19940, 19941, 19942, 19943 }, -- Flash of Light
    { 2, 25894, 25918 }, -- Greater Blessing of Wisdom
    { 2, 24275, 24274, 24239 }, -- Hammer of Wrath
    { 2, 635, 639, 647, 1026, 1042, 3472, 10328, 10329, 25292 }, -- Holy Light
    { 2, 1311606, 20473, 20929, 20930 }, -- Holy Shock
    { 2, 2812, 10318 }, -- Holy Wrath
    { 2, 20244, 20245 }, -- Improved Blessing of Wisdom
    { 2, 20249, 20250, 20251 }, -- Improved Flash of Light
    { 2, 20185, 20344, 20345, 20346 }, -- Judgement of Light
    { 2, 20187, 20280, 20281, 20282, 20283, 20284, 20285, 20286 }, -- Judgement of Righteousness
    { 2, 20186, 20354, 20355 }, -- Judgement of Wisdom
    { 2, 20359, 20360, 20361 }, -- Lasting Judgement
    { 2, 633, 2800, 10310 }, -- Lay on Hands
    { 2, 1310911, 1311590, 1311595 }, -- Light's Vigil
    { 2, 7328, 10322, 10324, 20772, 20773 }, -- Redemption
    { 2, 20165, 20347, 20348, 20349 }, -- Seal of Light
    { 2, 20154, 20287, 20288, 20289, 20290, 20291, 20292, 20293 }, -- Seal of Righteousness
    { 2, 20166, 20356, 20357 }, -- Seal of Wisdom
    { 2, 2878, 5627, 10326 }, -- Turn Undead
    { 4, 13161, 1299445, 1299446, 1299447 }, -- Aspect of the Beast
    { 4, 13165, 14318, 14319, 14320, 14321, 14322, 25296 }, -- Aspect of the Hawk
    { 4, 20043, 20190 }, -- Aspect of the Wild
    { 4, 19557, 19558 }, -- Improved Eyes of the Beast
    { 4, 136, 3111, 3661, 3662, 13542, 13543, 13544 }, -- Mend Pet
    { 4, 1513, 14326, 14327 }, -- Scare Beast
    { 4, 1293241, 1293525, 1293526, 1293527 }, -- Summon Hawk
    { 4, 19306, 1242634, 20909, 20910 }, -- Counterattack
    { 4, 781, 14272, 14273 }, -- Disengage
    { 4, 13813, 14316, 14317 }, -- Explosive Trap
    { 4, 1499, 14310, 14311 }, -- Freezing Trap
    { 4, 19151, 19152, 19153 }, -- Humanoid Slaying
    { 4, 13795, 14302, 14303, 14304, 14305 }, -- Immolation Trap
    { 4, 19286, 19287 }, -- Improved Feign Death
    { 4, 24118, 24119, 24120, 1299332 }, -- Lacerate
    { 4, 19381, 19382, 19383, 19384, 19385 }, -- Melee Specialization
    { 4, 1495, 14269, 14270, 14271 }, -- Mongoose Bite
    { 4, 2973, 14260, 14261, 14262, 14263, 14264, 14265, 14266 }, -- Raptor Strike
    { 4, 2974, 14267, 14268 }, -- Wing Clip
    { 4, 19434, 20900, 20901, 20902, 20903, 20904 }, -- Aimed Shot
    { 4, 3044, 14281, 14282, 14283, 14284, 14285, 14286, 14287 }, -- Arcane Shot
    { 4, 3674, 14296 }, -- Black Arrow
    { 4, 20736, 14274, 15629, 15630, 15631, 15632 }, -- Distracting Shot
    { 4, 1130, 14323, 14324, 14325 }, -- Hunter's Mark
    { 4, 1978, 13549, 13550, 13551, 13552, 13553, 13554, 13555, 25295 }, -- Serpent Sting
    { 4, 1310687, 1310785, 1310786 }, -- Sniper Shot
    { 4, 1299346, 1299348, 19506, 20905, 20906 }, -- Trueshot Aura
    { 4, 3034, 14279, 14280 }, -- Viper Sting
    { 4, 1510, 14294, 14295 }, -- Volley
    { 4, 24495, 24508, 24509, 24510 }, -- Arcane Resistance
    { 4, 17254, 17262, 17263, 17264, 17265, 17266, 17267, 17268 }, -- Bite
    { 4, 7370, 26184, 26185, 26186, 26202, 28343 }, -- Charge
    { 4, 2980, 2981, 2982, 3667, 2975, 2976, 2977, 3666 }, -- Claw
    { 4, 1747, 1748, 1749, 1750, 1751, 16698 }, -- Cower
    { 4, 23100, 23111, 23112 }, -- Dash
    { 4, 24424, 24580, 24581, 24582 }, -- Demoralizing Screech
    { 4, 1264937, 1264939, 1264970, 1264971, 1264972 }, -- Dismember
    { 4, 23146, 23149, 23150 }, -- Dive
    { 4, 1265907, 1265908, 1265909, 1265913, 1265911 }, -- Dust Cloud
    { 4, 24440, 24441, 24463, 24464 }, -- Fire Resistance
    { 4, 24475, 24476, 24477, 24478 }, -- Frost Resistance
    { 4, 24609, 24608, 24607, 24599 }, -- Furious Howl
    { 4, 4195, 4196, 4197, 4198, 4199, 4200, 4201, 4202, 5048, 5049 }, -- Great Stamina
    { 4, 1853, 14922, 14923, 14924, 14925, 14926, 14927 }, -- Growl
    { 4, 23163, 23166, 23167 }, -- Harass
    { 4, 444680, 444682 }, -- Lava Breath
    { 4, 24845, 25013, 25014, 25015, 25016, 25017 }, -- Lightning Breath
    { 4, 1265059, 1265060, 1265061, 1265062, 1265064 }, -- Mine!
    { 4, 24547, 24556, 24557, 24558, 24559, 24560, 24561, 24562, 24631, 24632 }, -- Natural Armor
    { 4, 24494, 24511, 24512, 24513 }, -- Nature Resistance
    { 4, 1264745, 1264749, 1264750, 1264751, 1264752 }, -- Pinch
    { 4, 24451, 24454, 24455 }, -- Prowl
    { 4, 1265831, 1265833, 1265834, 1265835, 1265836 }, -- Savage Rend
    { 4, 24641, 24584, 24588, 24589 }, -- Scorpid Poison
    { 4, 24490, 24514, 24515, 24516 }, -- Shadow Resistance
    { 4, 1264727, 1264729, 1264730, 1264731, 1264732 }, -- Swipe
    { 4, 1265043, 1265045, 1265046, 1265047, 1265048 }, -- Tendon Rip
    { 4, 26094, 26189, 26190, 1264456 }, -- Thunderstomp
    { 4, 1265887, 1265888, 1265890, 1265891, 1265892 }, -- Web
    { 8, 53, 2589, 2590, 2591, 8721, 11279, 11280, 11281, 25300 }, -- Backstab
    { 8, 1966, 6768, 8637, 11303, 25302 }, -- Feint
    { 8, 13707, 13966, 13967, 13968, 13969 }, -- Fist Weapon Specialization
    { 8, 1776, 1777, 8629, 11285, 11286 }, -- Gouge
    { 8, 1766, 1767, 1768, 1769 }, -- Kick
    { 8, 1329283, 1329549 }, -- Shank
    { 8, 1752, 1757, 1758, 1759, 1760, 8621, 11293, 11294 }, -- Sinister Strike
    { 8, 2983, 8696, 11305 }, -- Sprint
    { 8, 1316709, 1325756, 1325757, 1325758 }, -- Death Mark
    { 8, 14076, 14094, 14095 }, -- Improved Sap
    { 8, 6770, 2070, 11297 }, -- Sap
    { 8, 1784, 1785, 1786, 1787 }, -- Stealth
    { 8, 1856, 1857 }, -- Vanish
    { 8, 8676, 8724, 8725, 11267, 11268, 11269 }, -- Ambush
    { 8, 2098, 6760, 6761, 6762, 8623, 8624, 11299, 11300, 31016 }, -- Eviscerate
    { 8, 8647, 8649, 8650, 11197, 11198 }, -- Expose Armor
    { 8, 703, 8631, 8632, 8633, 11289, 11290 }, -- Garrote
    { 8, 408, 8643 }, -- Kidney Shot
    { 8, 399956, 1241582, 1241584 }, -- Mutilate
    { 8, 1943, 8639, 8640, 11273, 11274, 11275 }, -- Rupture
    { 8, 5171, 6774 }, -- Slice and Dice
    { 16, 1277331, 1277332, 1277333, 1277334, 1277335 }, -- Chastise
    { 16, 13908, 19236, 19238, 19240, 19241, 19242, 19243 }, -- Desperate Prayer
    { 16, 1277370, 1277371, 1277372, 1277374, 1277376, 1277377, 1277378 }, -- Divine Grace
    { 16, 2061, 9472, 9473, 9474, 10915, 10916, 10917 }, -- Flash Heal
    { 16, 2060, 10963, 10964, 10965, 25314 }, -- Greater Heal
    { 16, 2054, 2055, 6063, 6064 }, -- Heal
    { 16, 14914, 15262, 15263, 15264, 15265, 15266, 15267, 15261 }, -- Holy Fire
    { 16, 15237, 15430, 15431, 27799, 27800, 27801 }, -- Holy Nova
    { 16, 2050, 2052, 2053 }, -- Lesser Heal
    { 16, 724, 27870, 27871 }, -- Lightwell
    { 16, 7001, 27873, 27874 }, -- Lightwell Renew
    { 16, 596, 996, 10960, 10961, 25316 }, -- Prayer of Healing
    { 16, 401859, 1240826, 1240827 }, -- Prayer of Mending
    { 16, 139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315 }, -- Renew
    { 16, 2006, 2010, 10880, 10881, 20770 }, -- Resurrection
    { 16, 585, 591, 598, 984, 1004, 6060, 10933, 10934 }, -- Smite
    { 16, 15268, 15323, 15324, 15325, 15326 }, -- Blackout
    { 16, 1277324, 1277325, 1277326, 1277327, 1277328 }, -- Dark Sacrifice
    { 16, 2944, 19276, 19277, 19278, 19279, 19280 }, -- Devouring Plague
    { 16, 586, 9578, 9579, 9592, 10941, 10942 }, -- Fade
    { 16, 9035, 19281, 19282, 19283, 19284, 19285 }, -- Hex of Weakness
    { 16, 8092, 8102, 8103, 8104, 8105, 8106, 10945, 10946, 10947 }, -- Mind Blast
    { 16, 605, 10911, 10912 }, -- Mind Control
    { 16, 15407, 17311, 17312, 17313, 17314, 18807 }, -- Mind Flay
    { 16, 453, 8192, 10953 }, -- Mind Soothe
    { 16, 2096, 10909 }, -- Mind Vision
    { 16, 8122, 8124, 10888, 10890 }, -- Psychic Scream
    { 16, 976, 10957, 10958 }, -- Shadow Protection
    { 16, 1309595, 1309633, 1309635, 1309636 }, -- Shadow Word: Death
    { 16, 589, 594, 970, 992, 2767, 10892, 10893, 10894 }, -- Shadow Word: Pain
    { 16, 18137, 19308, 19309, 19310, 19311, 19312 }, -- Shadowguard
    { 16, 2652, 19261, 19262, 19264, 19265, 19266 }, -- Touch of Weakness
    { 16, 1277462, 1277634, 1277638, 1277639, 1277640 }, -- Contingency Plan
    { 16, 527, 988 }, -- Dispel Magic
    { 16, 14752, 14818, 14819, 27841 }, -- Divine Spirit
    { 16, 13896, 19271, 19273, 19274, 19275 }, -- Feedback
    { 16, 18544, 18547, 18548, 18549, 18550 }, -- Force of Will
    { 16, 14749, 14767 }, -- Improved Power Word: Fortitude
    { 16, 588, 7128, 602, 1006, 10951, 10952 }, -- Inner Fire
    { 16, 8129, 8131, 10874, 10875, 10876 }, -- Mana Burn
    { 16, 402174, 1240720, 1240721, 1316995 }, -- Penance
    { 16, 1243, 1244, 1245, 2791, 10937, 10938 }, -- Power Word: Fortitude
    { 16, 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901 }, -- Power Word: Shield
    { 16, 21562, 21564 }, -- Prayer of Fortitude
    { 16, 9484, 9485, 10955 }, -- Shackle Undead
    { 16, 10797, 19296, 19299, 19302, 19303, 19304, 19305 }, -- Starshards
    { 64, 16259, 16295 }, -- Enhancing Totems
    { 64, 8184, 10537, 10538 }, -- Fire Resistance Totem
    { 64, 8227, 8249, 10526, 16387 }, -- Flametongue Totem
    { 64, 8024, 8027, 8030, 16339, 16341, 16342 }, -- Flametongue Weapon
    { 64, 8181, 10478, 10479 }, -- Frost Resistance Totem
    { 64, 8033, 8038, 10456, 16355, 16356 }, -- Frostbrand Weapon
    { 64, 8835, 10627, 25359 }, -- Grace of Air Totem
    { 64, 29192, 29193 }, -- Improved Weapon Totems
    { 64, 324, 325, 905, 945, 8134, 10431, 10432 }, -- Lightning Shield
    { 64, 10595, 10600, 10601 }, -- Nature Resistance Totem
    { 64, 8017, 8018, 8019, 10399, 16314, 16315, 16316 }, -- Rockbiter Weapon
    { 64, 16253, 16298, 16299, 16300, 16301 }, -- Shield Specialization
    { 64, 8071, 8154, 8155, 10406, 10407, 10408 }, -- Stoneskin Totem
    { 64, 8075, 8160, 8161, 10442, 25361 }, -- Strength of Earth Totem
    { 64, 29082, 29084, 29086, 29087, 29088 }, -- Weapon Mastery
    { 64, 8512, 10613, 10614 }, -- Windfury Totem
    { 64, 8232, 8235, 10486, 16362 }, -- Windfury Weapon
    { 64, 15107, 15111, 15112 }, -- Windwall Totem
    { 64, 2008, 20609, 20610, 20776, 20777 }, -- Ancestral Spirit
    { 64, 1064, 10622, 10623 }, -- Chain Heal
    { 64, 5394, 6375, 6377, 10462, 10463 }, -- Healing Stream Totem
    { 64, 331, 332, 547, 913, 939, 959, 8005, 10395, 10396, 25357 }, -- Healing Wave
    { 64, 8004, 8008, 8010, 10466, 10467, 10468 }, -- Lesser Healing Wave
    { 64, 5675, 10495, 10496, 10497 }, -- Mana Spring Totem
    { 64, 16190, 17354, 17359, 1325256 }, -- Mana Tide Totem
    { 64, 16180, 16196, 16198 }, -- Nature's Guidance
    { 64, 408521, 1239242, 1239243 }, -- Riptide
    { 64, 421, 930, 2860, 10605 }, -- Chain Lightning
    { 64, 8042, 8044, 8045, 8046, 10412, 10413, 10414 }, -- Earth Shock
    { 64, 408341, 408342, 408343, 408344, 408345 }, -- Fire Nova
    { 64, 8050, 8052, 8053, 10447, 10448, 29228 }, -- Flame Shock
    { 64, 8056, 8058, 10472, 10473 }, -- Frost Shock
    { 64, 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 }, -- Lightning Bolt
    { 64, 8190, 10585, 10586, 10587 }, -- Magma Totem
    { 64, 370, 8012 }, -- Purge
    { 64, 3599, 6363, 6364, 6365, 10437, 10438 }, -- Searing Totem
    { 64, 5730, 6390, 6391, 6392, 10427, 10428 }, -- Stoneclaw Totem
    { 128, 10, 6141, 8427, 10185, 10186, 10187 }, -- Blizzard
    { 128, 120, 8492, 10159, 10160, 10161 }, -- Cone of Cold
    { 128, 168, 7300, 7301 }, -- Frost Armor
    { 128, 122, 865, 6131, 10230 }, -- Frost Nova
    { 128, 6143, 8461, 8462, 10177, 28609 }, -- Frost Ward
    { 128, 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 }, -- Frostbolt
    { 128, 7302, 7320, 10219, 10220 }, -- Ice Armor
    { 128, 11426, 13031, 13032, 13033 }, -- Ice Barrier
    { 128, 1312002, 400640, 1240044, 1240045, 1240046, 1240047 }, -- Ice Lance
    { 128, 11113, 13018, 13019, 13020, 13021 }, -- Blast Wave
    { 128, 2136, 2137, 2138, 8412, 8413, 10197, 10199 }, -- Fire Blast
    { 128, 543, 8457, 8458, 10223, 10225 }, -- Fire Ward
    { 128, 133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306 }, -- Fireball
    { 128, 2120, 2121, 8422, 8423, 10215, 10216 }, -- Flamestrike
    { 128, 401502, 1237312, 1237313 }, -- Frostfire Bolt
    { 128, 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 }, -- Pyroblast
    { 128, 2948, 8444, 8445, 8446, 10205, 10206, 10207 }, -- Scorch
    { 128, 1008, 8455, 10169, 10170 }, -- Amplify Magic
    { 128, 400574, 1239696, 1239697, 1239699, 1239700 }, -- Arcane Blast
    { 128, 1449, 8437, 8438, 8439, 10201, 10202 }, -- Arcane Explosion
    { 128, 1459, 1460, 1461, 10156, 10157 }, -- Arcane Intellect
    { 128, 5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345 }, -- Arcane Missiles
    { 128, 1326079, 1326080, 1326081, 1326082 }, -- Arcane Wrath
    { 128, 587, 597, 990, 6129, 10144, 10145, 28612 }, -- Conjure Food
    { 128, 5504, 5505, 5506, 6127, 10138, 10139, 10140, 468766 }, -- Conjure Water
    { 128, 604, 8450, 8451, 10173, 10174 }, -- Dampen Magic
    { 128, 6117, 22782, 22783 }, -- Mage Armor
    { 128, 1463, 8494, 8495, 10191, 10192, 10193 }, -- Mana Shield
    { 128, 118, 12824, 12825, 12826 }, -- Polymorph
    { 256, 710, 18647 }, -- Banish
    { 256, 6366, 17951, 17952, 17953 }, -- Create Firestone
    { 256, 6201, 6202, 5699, 11729, 11730 }, -- Create Healthstone
    { 256, 693, 20752, 20755, 20756, 20757 }, -- Create Soulstone
    { 256, 2362, 17727, 17728 }, -- Create Spellstone
    { 256, 706, 1086, 11733, 11734, 11735 }, -- Demon Armor
    { 256, 687, 696 }, -- Demon Skin
    { 256, 132, 2970, 11743 }, -- Detect Invisibility
    { 256, 403677, 403685, 403686, 403687, 403688, 403689 }, -- Drain Life
    { 256, 755, 3698, 3699, 3700, 11693, 11694, 11695 }, -- Health Funnel
    { 256, 18767, 18768 }, -- Improved Firestone
    { 256, 18692, 18693 }, -- Improved Healthstone
    { 256, 18774, 18775 }, -- Improved Spellstone
    { 256, 18821, 18822, 18823, 18824, 18825 }, -- Improved Subjugate Demon
    { 256, 403835, 403839, 403840, 403841, 403842, 403843, 403844, 403848, 403851, 403852 }, -- Shadow Cleave
    { 256, 6229, 11739, 11740, 28610 }, -- Shadow Ward
    { 256, 1098, 11725, 11726 }, -- Subjugate Demon
    { 256, 980, 1014, 6217, 11711, 11712, 11713 }, -- Bane of Agony
    { 256, 172, 6222, 6223, 7648, 11671, 11672, 25311 }, -- Corruption
    { 256, 704, 7658, 7659, 11717 }, -- Curse of Recklessness
    { 256, 1714, 11719 }, -- Curse of Tongues
    { 256, 702, 1108, 6205, 7646, 11707, 11708 }, -- Curse of Weakness
    { 256, 440892, 1311676, 1311677, 1311680 }, -- Curse of the Elements
    { 256, 6789, 17925, 17926 }, -- Death Coil
    { 256, 689, 699, 709, 7651, 11699, 11700 }, -- Drain Life
    { 256, 5138, 6226, 11703, 11704 }, -- Drain Mana
    { 256, 1120, 8288, 8289, 11675 }, -- Drain Soul
    { 256, 5782, 6213, 6215 }, -- Fear
    { 256, 5484, 17928 }, -- Howl of Terror
    { 256, 18310, 18311, 18312, 18313 }, -- Improved Curse of Exhaustion
    { 256, 18179, 18180, 18181 }, -- Improved Curse of Weakness
    { 256, 1454, 1455, 1456, 11687, 11688, 11689 }, -- Life Tap
    { 256, 18265, 18879, 18880, 18881 }, -- Siphon Life
    { 256, 1293817, 1293818, 17962, 18930, 18931, 18932 }, -- Conflagrate
    { 256, 1949, 11683, 11684 }, -- Hellfire
    { 256, 5857, 11681, 11682 }, -- Hellfire Effect
    { 256, 348, 707, 1094, 2941, 11665, 11667, 11668, 25309 }, -- Immolate
    { 256, 18126, 18127 }, -- Improved Firebolt
    { 256, 17815, 17833, 17834, 17835, 17836 }, -- Improved Immolate
    { 256, 18128, 18129 }, -- Improved Lash of Pain
    { 256, 412758, 1293812, 1293813 }, -- Incinerate
    { 256, 5740, 6219, 11677, 11678 }, -- Rain of Fire
    { 256, 5676, 17919, 17920, 17921, 17922, 17923 }, -- Searing Pain
    { 256, 686, 695, 705, 1088, 1106, 7641, 11659, 11660, 11661, 25307 }, -- Shadow Bolt
    { 256, 17877, 18867, 18868, 18869, 18870, 18871 }, -- Shadowburn
    { 256, 6353, 17924 }, -- Soul Fire
    { 1024, 5211, 6798, 8983 }, -- Bash
    { 1024, 1082, 3029, 5201, 9849, 9850 }, -- Claw
    { 1024, 8998, 9000, 9892 }, -- Cower
    { 1024, 1850, 9821 }, -- Dash
    { 1024, 99, 1735, 9490, 9747, 9898 }, -- Demoralizing Roar
    { 1024, 16858, 16859, 16860, 16861, 16862 }, -- Feral Aggression
    { 1024, 1328618, 22568, 22827, 22828, 22829, 31018 }, -- Ferocious Bite
    { 1024, 1328617, 1328616, 414644, 1235826, 1235827 }, -- Lacerate
    { 1024, 6807, 6808, 6809, 8972, 9745, 9880, 9881 }, -- Maul
    { 1024, 9005, 9823, 9827 }, -- Pounce
    { 1024, 9007, 9824, 9826 }, -- Pounce Bleed
    { 1024, 407995, 1238069, 1238070 }, -- Primal Bite
    { 1024, 5215, 6783, 9913 }, -- Prowl
    { 1024, 1822, 1823, 1824, 9904 }, -- Rake
    { 1024, 6785, 6787, 9866, 9867 }, -- Ravage
    { 1024, 1079, 9492, 9493, 9752, 9894, 9896 }, -- Rip
    { 1024, 5221, 6800, 8992, 9829, 9830 }, -- Shred
    { 1024, 779, 780, 769, 9754, 9908 }, -- Swipe
    { 1024, 21849, 21850 }, -- Gift of the Wild
    { 1024, 5185, 5186, 5187, 5188, 5189, 6778, 8903, 9758, 9888, 9889, 25297 }, -- Healing Touch
    { 1024, 17079, 17082 }, -- Improved Enrage
    { 1024, 17050, 17051, 17053, 17054, 17055 }, -- Improved Mark of the Wild
    { 1024, 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, -- Mark of the Wild
    { 1024, 20484, 20739, 20742, 20747, 20748 }, -- Rebirth
    { 1024, 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }, -- Regrowth
    { 1024, 774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299 }, -- Rejuvenation
    { 1024, 437138, 1237948, 1237949, 1237950, 1237951 }, -- Revive
    { 1024, 740, 8918, 9862, 9863 }, -- Tranquility
    { 1024, 408120, 1238214, 1238215 }, -- Wild Growth
    { 1024, 339, 1062, 5195, 5196, 9852, 9853 }, -- Entangling Roots
    { 1024, 770, 778, 9749, 9907 }, -- Faerie Fire
    { 1024, 2637, 18657, 18658 }, -- Hibernate
    { 1024, 16914, 17401, 17402 }, -- Hurricane
    { 1024, 16836, 16839, 16840 }, -- Improved Thorns
    { 1024, 5570, 24974, 24975, 24976, 24977 }, -- Insect Swarm
    { 1024, 8921, 8924, 8925, 8926, 8927, 8928, 8929, 9833, 9834, 9835 }, -- Moonfire
    { 1024, 16902, 16903, 16904, 16905, 16906 }, -- Natural Weapons
    { 1024, 16689, 16810, 16811, 16812, 16813, 17329 }, -- Nature's Grasp
    { 1024, 2908, 8955, 9901 }, -- Soothe Animal
    { 1024, 2912, 8949, 8950, 8951, 9875, 9876, 25298 }, -- Starfire
    { 1024, 467, 782, 1075, 8914, 9756, 9910 }, -- Thorns
    { 1024, 5176, 5177, 5178, 5179, 5180, 6780, 8905, 9912 }, -- Wrath
    }) do
        if math.floor(ranks[1]/classBit)%2==1 then
            for i=2,#ranks do out[ranks[i]]={rank=i-1,family=ranks} end
        end
    end
    return out
end

local function identity()
    local ok,_,_,classID=call(UnitClass,"player")
    local owner=value(UnitGUID,"player")
    if ok and integer(classID,1,32) and type(owner)=="string" and owner~="" then return owner,classID end
end
local function off(fn,...)
    local ok,v=call(fn,...);return ok and (v==false or v==nil)
end
local function unavailable()
    if not enabled() then return "Enable NQT first." end
    if value(InCombatLockdown)~=false then return "Leave combat before updating your action bars." end
    if not off(UnitInVehicle,"player") or not off(UnitOnTaxi,"player")
        or not off(UnitIsDeadOrGhost,"player")
        or value(bar.HasVehicleActionBar)~=false or value(bar.HasOverrideActionBar)~=false
        or value(bar.HasTempShapeshiftActionBar)~=false or value(bar.IsPossessBarVisible)~=false then
        return "Normal player action bars are not currently available."
    end
    if C_PetBattles and value(C_PetBattles.IsInBattle)~=false then return "Leave the pet battle first." end
end
local function slotAllowed(n)
    -- Native Forever keyboard/mouse pages 1–10 and fixed bars 13–15.
    -- 121–144 are special bars, never edited by this operation.
    return integer(n,1,120) or integer(n,145,180)
end
local function actionID(slot)
    if not slotAllowed(slot) then return end
    local ok,kind,number,sub=call(GetActionInfo,slot)
    if ok and kind=="spell" and sub~="pet" and id(number) then return number end
end
local function knows(number)
    local native=value(book.IsSpellKnown,number,bank)
    local player=value(IsPlayerSpell,number)
    if native==true or player==true then return true end
    -- A readable exact active player entry can corroborate a lower rank
    -- not marked as known by the direct spell query. Never use an override,
    -- future, off-spec, name-only or pet identity.
    local k,slot,source=call(book.FindSpellBookSlotForSpell,number,true,false,false,false)
    if k and source==bank and integer(slot,1,4096) then
        local row=value(book.GetSpellBookItemInfo,slot,bank)
        if field(row,"itemType")==spellItem and field(row,"actionID")==number
            and field(row,"spellID")==number and field(row,"isPassive")==false and field(row,"isOffSpec")==false
            and value(book.IsSpellKnownOrInSpellBook,number,bank,false)==true then return true end
    end
    if native==false or player==false then return false end
end
local function topFor(family,cache)
    local cached=cache[family]
    if cached~=nil then return cached~=false and cached or nil end
    -- Descend by actual rank, never by numeric spell ID or rank captions.
    for i=#family,2,-1 do
        local known=knows(family[i])
        if known==true then cache[family]=family[i];return family[i] end
        if known==nil then cache[family]=false;return end
    end
    cache[family]=false
end
local function inventory()
    if unavailable() then return end
    local owner,classID=identity()
    if not owner then return end
    local families=catalog(classID)
    local cache,rows={},{}
    local direct,matched=0,0
    for slot=1,180 do
        if slotAllowed(slot) then
            local old=actionID(slot)
            if old then
                direct=direct+1
                local r=families[old]
                if r then
                    matched=matched+1
                    local top=topFor(r.family,cache)
                    if top then rows[slot]={slot=slot,from=old,to=top,rank=r.rank,targetRank=families[top].rank} end
                end
            end
        end
    end
    return {owner=owner,classID=classID,rows=rows,direct=direct,matched=matched,profile=AT.db,character=AT.char}
end
local function sameOwner(state)
    local owner,classID=identity()
    return not unavailable() and owner==state.owner and classID==state.classID and state.profile==AT.db and state.character==AT.char
end
local function cursor()
    local ok,kind,index,source,spellID,base=call(GetCursorInfo)
    if not ok then return end
    local known,has=call(CursorHasSpell)
    if kind==nil and index==nil and source==nil and spellID==nil and base==nil and known and (has==false or has==nil) then return "empty" end
    if kind=="spell" and has==true and id(spellID)
        and (source==nil or source==bank or source=="spell") then
        return "spell",spellID
    end
end
local function held(number)
    local kind,current=cursor()
    return kind=="spell" and current==number
end
local function dropOwned(number)
    return held(number) and accepted(ClearCursor) and cursor()=="empty"
end
local function transfer(state,row,from,to)
    -- This function is reachable only from a user click, never a timer.
    if not sameOwner(state) or cursor()~="empty" or actionID(row.slot)~=from or knows(to)~=true then return false,false end
    if type(spell.PickupSpell)~="function" or not accepted(spell.PickupSpell,to) or not held(to)
        or not sameOwner(state) or actionID(row.slot)~=from then
        if held(to) and sameOwner(state) then dropOwned(to) end
        return false,cursor()~="empty"
    end
    local placed=accepted(PlaceAction,row.slot)
    local actual=actionID(row.slot)
    if placed and actual==to then
        if held(from) and sameOwner(state) then dropOwned(from) end
        return true,cursor()~="empty"
    end
    -- Proven no-op refusal: only clear the spell picked up by this click.
    if actual==from and held(to) and sameOwner(state) then dropOwned(to) end
    return false,cursor()~="empty",actual~=from
end
local applying,trainerBefore,pending,prompt,trainerOpen
local noticeScope,noticeRows=nil,{}
local generation=0
local POPUP="NQT_CONFIRM_TRAINED_SPELL_RANK"
local function cancel()
    generation=generation+1
    trainerBefore,pending,prompt,trainerOpen=nil,nil,nil,nil
    if type(StaticPopup_Hide)=="function" then call(StaticPopup_Hide,POPUP) end
end
local function apply(state,approved)
    if applying then return end
    local why=unavailable()
    if why then say(why);return end
    if cursor()~="empty" then say("Clear your cursor first. No spells were replaced.");return end
    if not sameOwner(state) then say("Your action-bar state changed. No spells were replaced.");return end
    local actual=inventory()
    if not actual or not sameOwner(state) then say("Player spell state unavailable.");return end
    local intended={}
    for slot,row in pairs(approved) do
        local fresh=actual.rows[slot]
        if fresh and fresh.from==row.from and fresh.to==row.to and fresh.targetRank>fresh.rank then intended[#intended+1]=fresh end
    end
    table.sort(intended,function(a,b)return a.slot<b.slot end)
    if #intended==0 then say("No approved lower-rank action-bar spells remain.");return end
    applying=true
    local committed,done={},0
    local heldCursor,uncertain,refused
    for _,row in ipairs(intended) do
        if not sameOwner(state) or cursor()~="empty" or actionID(row.slot)~=row.from then break end
        local ok,left,doubt=transfer(state,row,row.from,row.to)
        heldCursor=left
        if ok then
            done=done+1
            if not left then committed[#committed+1]=row end
        elseif doubt then uncertain=row.slot
        else refused=not left end
        if not ok or left then break end
    end
    local restored=0
    if refused and not uncertain and not heldCursor then
        for i=#committed,1,-1 do
            local row=committed[i]
            if not sameOwner(state) or cursor()~="empty" or actionID(row.slot)~=row.to or knows(row.from)~=true then break end
            local ok,left,doubt=transfer(state,row,row.to,row.from)
            heldCursor=left
            if doubt then uncertain=row.slot end
            if ok then restored=restored+1 end
            if not ok or left then break end
        end
    end
    applying=nil
    local message=("Updated %d of %d verified lower-rank action-bar slots."):format(done-restored,#intended)
    if restored>0 then message=message..(" Restored %d after another slot refused the change."):format(restored) end
    if uncertain then message=message..(" Check slot %d; its readback changed unexpectedly."):format(uncertain) end
    if heldCursor then message=message.." Check your cursor before continuing." end
    say(message)
end

function AT.UpdateHighestRankSpells()
    if applying then return end
    local why=unavailable()
    if why then say(why);return end
    if cursor()~="empty" then say("Clear your cursor first. No spells were replaced.");return end
    if trainerOpen then say("Close the trainer before updating your action bars.");return end
    cancel()
    local state=inventory()
    if not state then say("The game could not read your player action bars.");return end
    local upgrades={}
    for slot,row in pairs(state.rows) do
        if row.targetRank>row.rank then upgrades[slot]=row end
    end
    if not next(upgrades) then
        say(("Checked %d spell slots (%d verified ranked spells). No lower ranks found."):format(state.direct,state.matched));return
    end
    apply(state,upgrades)
end
function AT.CancelTrainerRankPrompt() cancel() end

-- Observe native learned-spell events and the trainer visit without replacing bars on a timer.
local function now()
 local t=value(GetTime);if type(t)=="number" and t>=0 and t<math.huge then return t end
end
local function scope()
 local owner,classID=identity();if owner then return {owner=owner,classID=classID,profile=AT.db,character=AT.char} end
end
local function sameScope(s)
 local owner,classID=identity();return enabled() and s and owner==s.owner and classID==s.classID and s.profile==AT.db and s.character==AT.char
end
local function active(r)
 local t=now();return r and pending==r and r.token==generation and t and t>=r.at and t-r.at<=120 and sameScope(r.scope)
end
local function receipt(before)
 local s,t=scope(),now();if not s or not t then return end
 if not active(pending) then pending={before=before,scope=s,at=t,token=generation,learned={},carried={},serial=0}
 end
 return pending
end
local function carryPrompt()
 local p=prompt;if not p then return end
 local t=now()
 if t and p.at and t>=p.at and t-p.at<=30 and p.token==generation and sameScope(p.state) then
  local r=receipt(nil)
  if r then
   for slot,row in pairs(p.rows) do
    local expires=row.noticeExpiry or p.at+30
    if t<=expires then r.carried[slot]={from=row.from,to=row.to,expires=expires} end
   end
  end
 end
 prompt=nil;if type(StaticPopup_Hide)=="function" then call(StaticPopup_Hide,POPUP) end
end
local function offer(r)
 if not active(r) or trainerOpen or prompt then return end
 if value(InCombatLockdown)==true then r.combat=true;return end
 if not sameOwner(r.scope) then return end
 local after=inventory();if not after then return end
 local t=now();if not t then return end
 local proposed,count={},0
 for slot,new in pairs(after.rows) do
  local old=r.before and r.before.rows[slot];local learned=r.learned[slot]
  local baseline=old and old.from==new.from and new.targetRank>old.targetRank
  local witnessed=learned and learned.from==new.from and learned.to==new.to and (not old or old.from~=new.from or new.targetRank>old.targetRank)
  local carry=r.carried[slot]
  local prior=carry and t<=carry.expires and carry.from==new.from and carry.to==new.to
  if new.targetRank>new.rank and (baseline or witnessed or prior) then
   new.noticeExpiry=(baseline or witnessed) and t+30 or carry.expires
   proposed[slot]=new;count=count+1
  end
 end
 if count==0 then return end
 local p={state=after,rows=proposed,token=generation,at=t};prompt=p
 local dialog=value(StaticPopup_Show,POPUP,nil,nil,p)
 if dialog and prompt==p then
 local t=now()
 if t then
  if not sameScope(noticeScope) then noticeScope,noticeRows=scope(),{} end
  for slot,row in pairs(proposed) do noticeRows[slot]={from=row.from,to=row.to,at=t} end
 end
 pending=nil
elseif prompt==p then prompt=nil end
end
local function arm(r)
 if not active(r) then return end
 r.serial=r.serial+1;local serial=r.serial
 for _,delay in ipairs({.15,1,2,4,7}) do call(C_Timer.After,delay,function() if active(r) and r.serial==serial then offer(r) end end) end
 call(C_Timer.After,8,function() if pending==r and r.serial==serial and not r.combat and not trainerOpen then pending=nil end end)
 call(C_Timer.After,120,function() if pending==r and r.serial==serial then pending=nil end end)
end
local function learnedSpell(number,skill,guild)
 if not ordinary(number) or not id(number) or not ordinary(skill) or not integer(skill,1,4096) or not ordinary(guild) or guild~=false or not enabled() then return end
 local s=scope();if not s then return end
 local families=catalog(s.classID);local rank=families[number];if not rank or rank.rank<=1 then return end
 local t=now();local previous=sameScope(noticeScope) and noticeRows or {}
 local hits={}
 for slot=1,180 do if slotAllowed(slot) then local from=actionID(slot);local old=from and families[from];local shown=previous[slot]
if old and old.family==rank.family and old.rank<rank.rank and not (shown and t and t>=shown.at and t-shown.at<=30 and shown.from==from and shown.to==number) then hits[slot]=from end end end
 if not next(hits) or not sameScope(s) then return end
 if prompt then
  local changed=false;for slot,from in pairs(hits) do local old=prompt.rows[slot];if not old or old.from~=from or old.targetRank<rank.rank then changed=true;break end end
  if not changed then return end
  carryPrompt()
 end
 local r=receipt(trainerBefore);if not r then return end
 for slot,from in pairs(hits) do local old=r.learned[slot];if not old or old.from~=from or rank.rank>old.rank then r.learned[slot]={from=from,to=number,rank=rank.rank} end end
 if not trainerOpen then arm(r) end
end
StaticPopupDialogs[POPUP]={
 text="You learned higher spell ranks. Update your action bars?",button1=YES or "Yes",button2=NO or "No",timeout=30,hideOnEscape=true,whileDead=false,
 OnAccept=function(_,a)
  if not a or prompt~=a or a.token~=generation then return end
  local t=now();local approved={}
  if t and ordinary(a.at) and type(a.at)=="number" and t>=a.at then
   for slot,row in pairs(a.rows) do
    local expiry=row.noticeExpiry
    if ordinary(expiry) and type(expiry)=="number" and expiry<math.huge and t<=expiry then approved[slot]=row end
   end
  end
  prompt=nil;apply(a.state,approved)
 end,
 OnCancel=function(_,a)if prompt==a then prompt=nil end end,
 OnHide=function(_,a)if prompt==a then prompt=nil end end,
}
local frame=CreateFrame("Frame")
for _,event in ipairs({"TRAINER_SHOW","TRAINER_CLOSED","LEARNED_SPELL_IN_SKILL_LINE","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","ACTIVE_PLAYER_SPECIALIZATION_CHANGED"}) do call(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,unit,skill,guild)
 if not enabled() then cancel();return end
 if event=="TRAINER_SHOW" then
  if trainerOpen then return end;if prompt then carryPrompt() end;if not active(pending) then cancel() end;trainerOpen=true;trainerBefore=inventory()
 elseif event=="TRAINER_CLOSED" then
  if not trainerOpen then return end;local before=trainerBefore;trainerBefore,trainerOpen=nil,nil
  if not before and not active(pending) then return end;local r=receipt(before);if r then arm(r) end
 elseif event=="LEARNED_SPELL_IN_SKILL_LINE" then learnedSpell(unit,skill,guild)
 elseif event=="PLAYER_REGEN_ENABLED" then local r=pending;if active(r) and r.combat then r.combat=nil;arm(r) end
 elseif event~="PLAYER_SPECIALIZATION_CHANGED" or unit==nil or unit=="player" then cancel() end
end)
