# 개미 길잡이 — art direction (before implementation)

A miniature nocturnal soil atlas, not a default Godot panel. Ink-black aubergine #151c26 surrounds parchment-earth #273341; warm apricot #f6c77e marks food, jade #86d7b2 marks pheromone, cream #f9ead2 carries Korean text. Seven-by-seven engraved stone tiles, irregular stippled grains and thin contour rings add depth without obscuring the route. Nest: layered circular burrow and radiating arcs. Food: clustered amber seed silhouettes and stock counters. Ants: three distinct outlined bodies with antennae; carrying ants gain golden seeds. Trails: mint stepping-stone dots and numeric strengths; selected cells get bright concentric rings. Palette is redundant with glyphs/numbers for accessibility.

Typography: bundled Gowun Dodum (SIL OFL 1.1); a calm Korean field-journal title, large HUD numerals, short action labels. UI uses rounded dark cards, clear amber primary action, 44px+ major mobile touch targets and a compact mobile composition. SFX: no borrowed audio; generate short pitched tones in code on valid paint/delivery, subject to browser audio activation. Motion: ants interpolate one tile after a turn; selected cells use concentric rings. Skip ant interpolation through the motion toggle. Rules commit immediately. Background is authored procedural drawing, no external raster assets.

Game-feel rationale: an immediate ring on painting gives response to a scarce action; brief ant glide reveals autonomous intent; delivery text and a chime make progress legible. No screen shake or particles that hide a 7×7 board. Tutorial and result use the same visual grammar.

## Provenance

All silhouettes, shapes, textures, layout and audio samples are original procedural Godot drawing/code in `main.gd`. The only third-party asset is `assets/GowunDodum-Regular.ttf`, from the Google Fonts `ofl/gowundodum` directory (`https://github.com/google/fonts/tree/main/ofl/gowundodum`), under the bundled `assets/OFL.txt` SIL Open Font License 1.1. `fc-query` confirmed the embedded font family and Hangul syllables U+AC00–U+D7A3; browser screenshots confirm Korean rendering in the Web build.
