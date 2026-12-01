# Recover cold localized dungeon progress without rebuilding Journey manually

The documented live GetQuestObjectives rows do not require item IDs. In the existing exact #1740 split, the guide used only the instant item cache/local English labels and stored a stale phase. The exact guide requests only known phase item IDs once, uses the documented data-received event to re-read held objective evidence, and preserves the selected quest, saved Journey, and native pin. Unknown, failed and unrelated item completions cannot cause a request loop or a census for the wrong item.
