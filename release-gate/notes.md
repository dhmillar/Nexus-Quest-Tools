# 1.5.2617 — Smart Innervate ownership diagnostics and setup
- Verifies occupied names and reads macro text only for the reserved character macro; ignores irrelevant icon metadata and unrelated macro bodies. Accepts CRLF and a single final newline for exact template matching.
- Adds specific safe refusal messages for counts, occupied rows, restricted data, collisions, modified text, full character slots, and pickup. No unrelated macro is edited or deleted.
- Preserves explicit player placement and casting, native secure restrictions, targeting menu, Guide and routing. Offline tests reproduce multiple plausible failures; the specific live cause remains unconfirmed.
