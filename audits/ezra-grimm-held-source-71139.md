# The Great Ezra Grimm, WoW Forever 1.60.1.71139

Rank Quest reused a legitimate same-ID Classic item-to-creature mapping but paired it with outdated Classic name Fras Siabi. Native quest 5214 objective 382378 is specifically item 13172 (Grimm's Premium Tobacco) and the text identifies Ezra Grimm's Stratholme smoke shop. The native creature cache names template 11058 Ezra Grimm, lists 13172 in its quest-item field, and identifies display 10475 (also the existing same-ID display). The shipped Forever dungeon catalog already uses Ezra Grimm.

Imported one native creature row, which takes precedence over the Classic fallback without changing the established source mapping or Classic reference file. Level unknown; no added rates, coordinates, spawn claim, or route. The focused held-quest UI regression reproduces the obsolete name on exact 1.5.827 and passes with the current actor, portrait and item association. An unrelated quest does not gain the source.

Efficient Games (https://efficient.games/), CC BY 4.0. Native creature details SHA-256 b6e0a933596f5a5d851338540ab8924d2b0d825f166fa604eb2e0ab00ea49829.
Native enUS quest cache SHA-256 a32f4cd30311c9e32223a84228c87fcb017042e251abea866dd7bc524c00ae47.
