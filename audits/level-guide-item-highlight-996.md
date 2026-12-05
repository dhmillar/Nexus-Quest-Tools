# Level Guide item-start highlight retirement

Reproduced on the prior build by highlighting the recorded Sharptalon's Claw pickup area and entering the quest into the native quest log without a QUEST_ACCEPTED event. The stale highlight kept the confirmed Fledgling Rescue action in the "other" state. A bare log update and unrelated eligibility event must not clear it. The exact native log or session disable now retires only the previously selected local item highlight for the same character. Simulated native API and UI tests only; no live quest, native pin or tracking calls.
