# Quirks

What the July 2022 original does that may look odd, and is kept on purpose in the port. The rules are a port of the VB.NET original (`src/`, removed from the tree on December 17, 2026; read it from history at commit `e7c0009` when in doubt). Then the things the port changed.

## Kept

- **Training Bollywood can lower the skill.** In the original, the Bollywood skill's maximum is the Bollywood *maximum uses* (a copy-paste slip in `BollywoodSkillDescriptor`). Training raises the die by 1 and then clamps it to that maximum (and never below a d4), so with few Bollywood uses a d12 can train down to a d4. Every other style caps at its own skill maximum. Not fixed: the author's call.
- **Equipping into an occupied slot destroys the piece that was on.** The original's store replaces the slot's row, so the old outfit (or bling, or footwear...) is gone, not returned to the inventory. Unequip first to keep it. Not fixed: the author's call.
- **A rival out of moves gives up**, leaves, and Gwendolyn gets no sparkle, bux or trophy for it.
- **Give Up plays no sound.**
- **The enthusiasm trainer's offer** says "An additional point of confidence" (the original's wording; it trains enthusiasm).
- **"Visit TapDancing Trainer"** has no space, and the ice cream flavour is spelled "Pistacchio", as in the original.
- **Gwendolyn's six dice** (d4, d6, d8, d10, d12, d20) are dealt to the six styles at random each game, with 24 divided by the die size as the uses.
- **Losing** costs a sixth to a third of Gwendolyn's bux; rivals who lose drop their dice-rolled bux, and champs their trophy.

## Changed

- No Quit on the main menu (a web page cannot quit).
- Saves are named slots in the browser's storage (the original wrote files next to the program). The filename prompt lists the saves there are, and saving says where it saved.
- The tunes the original played with `Console.Beep` play as a soft square wave in the browser, and the footer has a sound on/off switch. The title tune waits for the first key or tap (browsers allow no sound before one).
- Escape picks "Never Mind" or "No" where that is the first choice; the menus also take number and letter keys, the arrow keys and taps.
- The title is drawn in block letters in the game's font instead of the original's FIGlet banner, and on a narrow phone screen it falls back to one line.
