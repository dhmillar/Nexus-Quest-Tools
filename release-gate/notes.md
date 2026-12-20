## Quest Search and XP bar performance

- Quest Search avoids scanning the same name twice for a one-word query.
- Broad searches hold fewer off-page results while retaining complete totals, progress and XP summaries.
- The XP bar reuses its lookup helpers, with no change to how it displays or restores the XP percentage.

Cloud regression coverage included 1,255 paired Quest Search results and 101 XP percentage states, plus frame replacement and fallback checks. No live performance numbers are claimed. Walking route data is unchanged.
