# Changelog

## 0.9.0 (2026-12-23)

Build: newest on main, https://github.com/usshadowop/sleeping-bag-share/archive/refs/heads/main.zip

- **Changed: buyers are invited as soon as they open a trade** (your call), not after paying, so they can walk
  over while they put the money in. Never a PvP flagged one, or one whose flag cannot be read. Someone who closes
  the trade without paying (or whose trade the addon cancels) is removed on the next tick. A pending invite takes a
  seat, so the addon never invites more than there are spots. Setting "Invite when the trade opens" (on); off
  goes back to inviting after payment.
- **Invites to you while sharing** are declined, and the sender is whispered "Please trade me and I'll invite you."
  on the next tick (setting "Reply to an invite").
- Whispers now queue, so two at once both go out, one per tick.
- Not tested in game: declining uses the game's `DeclineGroup`, and removing someone whose invite is still pending
  may not cancel the invite (they would then be removed once they join). Saved settings: two new.

## 0.8.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/85b3e50.zip

No money from, and no invite for, a PvP flagged player (your call), and the bag-ready alert whenever the addon is on.

- **Changed: the addon accepts a trade only after the buyer has clicked Trade.** Then the trade completes the
  moment you accept, and the PvP flag is read again right before, so nobody can flag between your accept and the
  money. A buyer who never clicks Trade is cancelled after 30 s. Setting "Accept only after the buyer clicks Trade"
  (on).
- **Changed: a buyer whose PvP flag cannot be read is cancelled**, never charged.
- **Before each invite** the addon looks for the buyer as your target, mouseover, focus or a nameplate; if they are
  flagged by then, no invite, a whisper, and an alert to refund them (they could only have flagged in the split
  second after the trade).
- **Bag ready alert, always:** whenever the bag's cooldown runs out while the addon is on (not paused), you get the
  popup and sound, whether you placed it with Share my bag or by hand, and after a /reload too.
- **Changed: placing the bag by hand no longer starts selling**; only Share my bag does. The bag timers still run.
- Not tested in game. Saved settings: one new.

## 0.7.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/e758128.zip

- **A PvP flagged buyer in the party** (invited, then found flagged, or flagged later) is whispered "Sorry for some
  reason being pvp flagged blocks sleeping bag shares with non pvp flagged players" on the next tick, and removed on
  the one after. They will usually have paid already: the log says who, for a refund if you want.
- **Changed: the PvP whisper text** is now your line, for trades too (a saved 0.6.0 text is replaced; one you
  edited yourself is kept).
- Not tested in game. An invite still on its way cannot be checked: the flag can be read only once they are in
  the party (or in the trade window).

## 0.6.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/ec80e10.zip

- **PvP flagged buyers are turned away before they pay.** While the trade is open the addon checks whether the
  buyer is PvP flagged (or free-for-all); if so, the next tick whispers them why and the one after cancels the trade,
  so nobody flagged is charged or invited. Settings under Selling: "Turn away PvP flagged buyers" (on) and the
  whisper's text. If the game hides the flag for some player, the addon cannot tell and says so in the log.
- **Changed: a yell now resets the say timer too** (your call): after a yell, the next say waits the full 60 s.
  Before, a say could follow a yell on the very next tick.
- Not tested in game. Saved settings: two new.

## 0.5.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/2108132.zip

- **Demon backrubs:** while you have a demon out, every say and yell advert ends with "Free backrubs with bag
  purchase from <your demon's name>!". With no demon out (or a pet that is not a demon) it is left off. Settings
  under Adverts: "Demon backrubs" (on) and "Demon line" ({demon} becomes the name).
- Not tested in game: the demon is found by your pet's creature type being Demon. Saved settings: two new.

## 0.4.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/f1f253f.zip

- **Spot counter:** "Spots: N" on the main window with - and + beside it. Each - takes one spot off what the addon
  counts and advertises (down to -4, never under 0 spots), + gives it back. Use it for a friend about to join, or to
  sell fewer seats. Also a setting, "Spot counter", under Selling. It is saved, so set it back to 0 when done.
- Not tested in game. Saved settings: one new setting.

## 0.3.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/c17373b.zip

- **Two comeback buttons** at the bottom of the main window. **Same as mage** says "How is this different than
  Mages charging for free ports and water?" and **Win win win** says the win win win line, both in /say, the moment
  you click (your click is what lets it speak). Names and lines are settings under "Comeback buttons"; hover a
  button to see its line. Every line goes in the log.
- Not tested in game. Saved settings: four new settings.

## 0.2.0 (2026-12-23)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/0eac453.zip

- **Stand up after placing the bag** (new option, on): the first scroll tick after the bag goes down makes you
  stand (the /stand emote), before any advert, so people at the fire can see you. The game does not let an addon
  stand you up without a tick or key press, so it waits for your first scroll.
- Not tested in game. If the game does not lay you down when the bag is placed, the stand does nothing harmful;
  untick the option to skip it. Saved settings: one new setting, nothing else changed.

## 0.1.0 (2026-12-18)

Build: https://github.com/usshadowop/sleeping-bag-share/archive/4d9fb14.zip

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
