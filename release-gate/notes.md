### Enemy Threat % follow-up
- Rebuilt the nameplate label's anchor and display frame; the label refreshes when combat starts or ends. A readable non-tanking state no longer needs the restricted visibility API to draw an available real threat percentage.
- Enable **Nameplates → Enemy Threat %**. In combat the value appears only when WoW provides it and you don't hold aggro.
- To check the display, target a hostile NPC with a visible nameplate and type **/nqt threatcheck preview**. It briefly prints a clearly labeled test marker and a local status line, without showing any hidden game values.
