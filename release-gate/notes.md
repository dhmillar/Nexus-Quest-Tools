## Less work for unchanged displays

- The group item-level window skips repainting unchanged names, class colors, and levels. Inspection, recycled rows, and layout changes still update normally.
- The flight timer avoids reformatting an unchanged second and rewriting an unchanged progress indicator. Arrival, countdown estimates, and other timer compatibility are unchanged.
- Bag and merchant gear labels skip repeat text, color, and visibility writes. Changes to an item, palette, or slot still display.

Cloud Lua regression tests passed. No live frame-rate or memory claims; walking route coverage is unchanged.
