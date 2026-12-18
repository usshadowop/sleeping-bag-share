# Changelog

## 0.1.0 (2026-12-18)

Build: newest on main, https://github.com/usshadowop/sleeping-bag-share/archive/refs/heads/main.zip

The first build, from `DESIGN.md`.

- **Share my bag:** minimap button, then the main window, then Share my bag. Your click places the Cozy Sleeping
  Bag and turns on the scroll wheel. Each wheel tick does the one next action: a whisper, accepting or cancelling a
  trade, removing a buyer, or an advert. Invites go out by themselves. The button reads Stop sharing while selling,
  Resume sharing if the bag is down, and "Bag ready in mm:ss" on cooldown. A key can be bound to the same action
  (Options > Keybindings > AddOns).
- **Adverts:** yell every 5 min and say every 60 s while there is a free spot (never faster than 30 s / 2 min).
- **Trades:** 30 silver or more is accepted (more is a tip); never with any of your items or gold in the window.
  Under 30 silver for 2 s gets one whisper with your text. Cancelled after 30 s, when the party is full, or in the
  last call. Then the buyer is invited; 4 buyers at a time.
- **Removing buyers:** 1 min after 3 stacks of Well-Rested, 5 min after the first stack, or 10 min if they never
  lie down (alert at 7). Only on a scroll tick.
- **Bag timer:** last call 5 min before the bag goes (one "last call" say), selling stops when it is gone, and an
  alert when the cooldown is over.
- **Alerts:** whispers and "bot" in say or yell pop up with the PvP ready sound.
- **Log window** (Log button, `/sbs log`): money, chat out and in, party, buffs, bag, ticks, state, problems; tick
  boxes per kind, Clear, Copy; the newest 5,000 lines kept.
- The owner's standards: minimap button with a red X while paused, settings in the gear window and under
  Options > AddOns (same list, "?" on each), Pause, draggable and foldable windows, Minimize all, Escape closes,
  layouts (`/sbs layout save|load <name>`), asleep with no window open.

Not tested in game yet. Watch for: whether the bag's cast is really called "Unroll Bag" and the buff "Well-Rested"
(both settings), whether AcceptTrade and the removal work from a scroll tick, whether the invite goes out with no
click, and whether a raid member could use the bag.
