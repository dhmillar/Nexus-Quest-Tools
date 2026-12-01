# Level Guide ready-hand-in paging

The saved plan may have fewer rows than the verified hand-ins currently rendered. Clamping the selected page against the saved plan first reset the offset before the chooser was displayed. Clamp once against the displayed rows. A one-row panel mock based on Elwynn #106 and #91772 reproduced the problem; Next and Previous now work without plan or waypoint writes. Mock-only reproduction; availability of a one-row viewport in the live UI is unverified.
