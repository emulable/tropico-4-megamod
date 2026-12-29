# Fonts that come with the mod

All of them are free, and the files are unchanged except for UI Hei. Each has its licence beside it (`<name>.LICENSE.txt`), and that file must go wherever the font goes.
The files here all go into the package, the Arabic and Chinese fonts among them. Beside the game's own font, each language gets one plain, businesslike font and one for people who don't see or read well. Which language is offered which: `OFFERED` in `mod/t4fonts.lua`; which one stands in for the game's own in a language it has no letters for, and at what size: `G.stand_in` and `G.fitted` there. Arabic: Noto Sans SemiCondensed by default at 80%, Noto Naskh at 84%, both with a tighter line (`repair`). Chinese: UI Hei by default at 84%, Zhuque Fangsong at 88%.

Sharing: every licence here allows passing the fonts on, also inside something sold, as long as the licence file goes with them and no font is sold by itself. PT Sans and Andika keep their names to unchanged files: publish a changed version only under another name.

| Font | From | Licence |
|---|---|---|
| PT Sans Narrow, Arimo, Atkinson Hyperlegible, Andika | github.com/google/fonts, folder `ofl` | SIL Open Font License 1.1 |
| Noto Naskh Arabic, Noto Sans Arabic SemiCondensed (the "full" editions, which have digits) | github.com/notofonts/notofonts.github.io | SIL Open Font License 1.1 |
| Zhuque Fangsong 0.212 | github.com/TrionesType/zhuque | SIL Open Font License 1.1 |
| UI Hei | made by `chinese/makefont.py` from Droid Sans Fallback (github.com/aosp-mirror/platform_frameworks_base, Apache License 2.0) and Arimo | SIL Open Font License 1.1; the Droid part stays under Apache 2.0, both texts are in `UIHei.LICENSE.txt` |
