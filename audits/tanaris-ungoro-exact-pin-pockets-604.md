# Four exact native-pin pockets in Tanaris and Un'Goro

Forever 1.60.1.71139, world 1. Each route joins two independently anchored positions through a single dry floor. Reciprocal walk or slope links and at least 2.1 yards of shared clearance were required. No traversed column contains a model wall. Only collinear runs were compressed. The exact native pin is preserved.

| Area / component pair | Signed walk links / slope links | Maximum slope | Rendered route |
| --- | ---: | ---: | ---: |
| Tanaris 1446 / 1348–1031 | 29 / 14 | 43.906° | 90.113 yd |
| Tanaris 1446 / 1497–979 | 17 / 14 | 43.706° | 65.726 yd |
| Tanaris 1446 / 1700–979 | 24 / 3 | 44.659° | 56.945 yd |
| Un’Goro 1449 / 2891–2893 | 38 / 5 | 43.100° | 91.793 yd |

| World 1 tile | Nav SHA-256 | Walls SHA-256 |
| --- | --- | --- |
| 35_49 | cf33473aa785c9cc469ea491487fa21df68f7329cda81264f08fc3357abeb395 | d3fe9f30d9434ef54ea9a020ac41a9c70e04f8b2abcf86e4e8eb7bf8429c9b5f |
| 40_49 | 9ef824fe4fbace5e79c3b0eba4b597b1b454048dc0dedb3b1bec4bdad272b626 | 6ad7b450d14389caf6201b8d69c2e1fe3150df12da4f21bf947f96244c90e7a0 |
| 39_49 | c606f10e6f5f719f0208fca3f5605c67c4bae2f0b8338a9816e67dfd1ec17c39 | 28e328a99ffc74108db7c933fe88f8f100ef618f770bf8e671e16a53ab27aa70 |
| 35_48 | 21b34e4d8e60d1e1a74dc403a98b4eb5c8197816982f45d4340bf5d47252ce5f | 48b8ab250c0c2d65dae8f92a3aa39b493884b76195029abd5e31d136ef0d24c1 |
| 36_46 | e34b17fc86a918a7579bfca8075449cf22916ea66cc7982fcdd4b2edecda7b53 | 290c397d9e7a076090880633d87a77d28af92ef325d830bd745a65b857b62f40 |

The [exact pin fixture](../tests/test-ungoro-exact-pin-links.lua) exercises the production resolver and both renderers with recorded coordinates and simulated client responses. Sixteen cases (both factions and directions) drew no route before and a route on both maps after. Shifted targets, wrong height, old build, indoors, instances, and opposing faction hazards remain gated. The [far-south mainland gap](tanaris-south-267-audit-602.md) is separate and remains open. These are offline replays, not a live traversal or all-zone coverage claim.

