# Dance Princess Gwendolyn

A game about solving disputes with dance instead of violence. Made by TheGrumpyGameDev for The Pacifist Jam (Honest Jam IV), July 2022. You are Dance Princess Gwendolyn: dance off against rivals of six styles, beat the six champions, accessorize, pack Snax, and challenge the Dance Queen for her Diamond Tiara.

**Play it in the browser:** https://playdeezgames.github.io/dance-princess-gwendolyn/ · itch.io: https://thegrumpygamedev.itch.io/dance-princess-gwendolyn

## Controls

Pick a menu choice with its number or letter, or move with the arrow keys and press Enter (or Space). Escape picks "Never Mind" or "No". On a phone, tap a choice.

## This port

The 2022 original was VB.NET with Spectre.Console, a console program for Windows and Linux. In December 2026 it was ported to Odin and WebAssembly by Claude, an AI agent (Claude Code), at the author's direction; the rules, words and tunes are the original's. The original source and builds were removed from the tree on December 17, 2026 and are in git history at commit `e7c0009`. `QUIRKS.md` lists what the original does that may look odd, and what the port changed.

- `odin/`: the rules (`world.odin`, `data.odin`), the screens (`screens.odin`), saves (`save.odin`), the browser layer (`web.odin`, `web/index.html`), with native tests.
- `tools/test.sh`, `tools/build.sh`, `tools/serve.sh`, `tools/pages.sh` (GitHub Pages from `docs/`), `tools/make_shots.sh`, `tools/make_cover.py`, `tools/ship.sh` (itch.io; pushes only with `--push`).

## Font

DINOBYTE by mby, CC BY 4.0, unmodified (`assets/dinobyte/dbyte-LICENSE.txt`).

## Development log (2022)

* 01 - 20220723
* 02 - 20220724
* 03 - 20220725
* 04 - 20220726
* 05 - 20220727
* 06 - 20220728
* 07 - 20220729
* 08 - 20220730
* 09 - 20220731
