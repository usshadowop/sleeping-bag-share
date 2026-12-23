# Sleeping Bag Share: design

An addon for World of Warcraft: Forever that sells rests on your Cozy Sleeping Bag at a fire: it advertises, takes
payment by trade, invites the buyer to your party so they can use the bag, removes them once they have the buff, and
alerts you when someone talks to you.

Tags as in `usshadowop/wow_addon_notes` (README, "Confidence tags"): **[doc]** Blizzard's API documentation on the
`forever` branch of `Gethe/wow-ui-source`, **[unverified]** believed but not checked in game.

## How the sleeping bag works (what the design rests on)

All of this comes from Forever player guides, not the game, so it is **[unverified]** until seen in game:

- **Party members can rest on your bag** and get the same buff. Guides say nothing about raids or strangers, so the
  addon sells a party spot. A party is 5, so **4 buyers at a time**.
- **Placing it** ("Unroll Bag") is a 15 second cast that damage interrupts. Not usable in cities or inns, nor while
  mounted. Nothing says a campfire is required; a fire is just the usual place.
- **It stays on the ground about 20 minutes, and the item has a 1 hour cooldown.** So one bag sells for about
  20 minutes in each hour, not non-stop.
- **The buff (Well-Rested)** gains one stack per minute of rest, up to 3 stacks (+3% experience from kills and
  quests), lasting about 2 hours and kept through death. **A buyer is maxed after about 3 minutes.**

Sources: [raiddex camping guide](https://raiddex.com/en/wow-forever/guides/camping-guide),
[endgametools](https://endgametools.com/en/wow-forever/news/wow-forever-professions-camping),
[epiccarry](https://epiccarry.com/blogs/rested-xp-wow-forever-guide/),
[gamerguru](https://gamerguru.net/pc-games/wow-forever-sleeping-bag-not-working).

## What the API lets an addon do on its own

| Step | Call | Automatic? |
|---|---|---|
| Say / yell the advert | `C_ChatInfo.SendChatMessage` | **No.** `HasRestrictions` [doc]: needs a key press, click or wheel tick. From a timer it does nothing. |
| Invite the buyer | `C_PartyInfo.InviteUnit` | **Yes**, no restriction [doc]. Not yet seen working in game. |
| Remove the buyer | `C_PartyInfo.UninviteUnit` | **No.** `HasRestrictions` [doc]. |
| Accept the trade | `AcceptTrade` | **Assume no.** The game's Trade button calls it [source]; it is not in the generated docs, and on the modern client it needs a click [unverified for Forever]. |
| Read the trade | `GetTargetTradeMoney`, `GetTradeTargetItemInfo`, `TRADE_SHOW`, `TRADE_ACCEPT_UPDATE`, `TRADE_CLOSED` | Yes (events and reads). |
| Watch chat | `CHAT_MSG_SAY`, `CHAT_MSG_YELL`, `CHAT_MSG_WHISPER` | Yes. |
| Alert sound | `PlaySound(SOUNDKIT.PVP_THROUGH_QUEUE)` (8459, the battleground "ready" sound) [source] | Yes. |
| Count the party | `GetNumGroupMembers`, `GROUP_ROSTER_UPDATE`, `UnitIsGroupLeader` | Yes. |
| Place the bag | using the item | **No.** Item use is protected; you click it. |

## Can it all run from scrolling? Mostly, yes

The addon decides everything itself and keeps a **queue of the next action that needs a hardware event** (advert,
accept trade, remove a buyer). While selling, the mouse wheel is bound (override binding, as in the quick start's
section 4) to a hidden button; **each wheel tick does the one action at the front of the queue**, or nothing if
nothing is due. So you sit at the fire scrolling now and then, and every say, yell, accept and kick happens on a
tick. Invites go out with no tick at all.

- One action per tick, so a burst of ticks never sends several adverts at once.
- The wheel binding is only on while selling (and never in combat); camera zoom comes back when you stop. A
  keybind does the same thing for those who prefer a key.
- A status line shows what the next tick will do ("Next: yell advert", "Next: accept trade from Bob (30s)",
  "Next: remove Bob (maxed)"), so a tick is never a surprise.
- **No auto-clickers or hardware repeaters to drive the wheel.** That is botting under the Terms of Service.

## The flow, with the suggested changes

1. **Start: one click on "Share my bag"** (owner's call, 2026-12-18). Minimap button, then the main window, then
   **Share my bag**. That one click:
   - **places the bag.** The button is a secure item button (`SecureActionButtonTemplate`, `type = "item"`, the
     Cozy Sleeping Bag), so your click is what uses the item; an addon cannot use an item any other way. Out of
     combat only (a secure button cannot be set up in combat), dismounted, not in a city or inn. If the bag is on
     cooldown the button is greyed out and shows the time left.
   - **turns on the mouse wheel** (the tick queue above) and the whole pipeline: adverts, trades, invites, kicks.
   - **You stay standing** (owner's call, 2026-12-23): so people at the fire can see you, the first scroll tick after
     the bag lands stands you up (`C_ChatInfo.PerformEmote("STAND")`, which needs a hardware event [doc]), before any
     advert. An option, on by default.
   - The timers start when the 15 s Unroll Bag cast lands (step 7). If the cast is interrupted, nothing starts
     and the button is ready again.
   - It checks that you lead the group or are alone. The same button reads **Stop sharing** while selling: it frees
     the wheel and stops adverts and trades (buyers in the party keep their timers).
2. **Advertise** while there is a free spot (party under 5) and the bag is still down:
   - Say **every 60 s** and yell **every 5 min** by default, so you don't get reported for spam (owner's call,
     2026-12-18). Both are settings; the addon will not go below 30 s for say or 2 min for yell.
   - Text (setting): `Cozy Sleeping Bag by the fire: +3% XP for 2 hours. 30s. Trade me 30s for an invite. 3 spots left.`
     Saying the price, the buff and the spots left saves whispers.
   - **Demon backrubs** (owner's call, 2026-12-23): while a demon is out (pet's creature type Demon), each advert ends
     with "Free backrubs with bag purchase from <demon name>!".
   - **A yell resets the say timer** (owner's call, 2026-12-23): after a yell, the next say waits its full gap.
   - The advert becomes "due" on its timer and goes out on the next tick.
3. **4 buyers at a time** (owner's call, 2026-12-18): you take one of the 5 party spots, so the addon sells at most
   4 seats, and "spots left" in the advert is 5 minus the party size. Party full: stop advertising and cancel new
   trades. When someone leaves or is removed, the advert is due again at once.
   **Spot counter** (owner's call, 2026-12-23): - and + by "Spots" on the main window take 0 to 4 spots off what is
   counted and advertised (e.g. -1 for a friend about to join).
4. **Trade.** On `TRADE_SHOW` the addon reads what the buyer put in:
   - If the party is full or the bag is in its last call (under 5 min left, step 7), the next tick cancels instead, with a
     chat note to you.
   - **No PvP flagged buyers** (owner's call, 2026-12-23: flagged players cannot share the bag): `UnitIsPVP("NPC")`
     (and free-for-all) is read while the trade is open, so a flagged buyer is whispered why and cancelled before
     paying. `UnitIsPVP` can be secret for some units [doc]; then the addon cannot tell, and logs it.
     A buyer found flagged once in the party is whispered "Sorry for some reason being pvp flagged blocks sleeping
     bag shares with non pvp flagged players" and removed (two ticks). An invite on its way cannot be checked.
     Never money from, or an invite for, a flagged player (owner, 2026-12-23): accept only after the buyer has clicked
     Trade (so the trade completes on our accept), the flag read again right before; an unreadable flag cancels; a
     last look by name (target, mouseover, focus, nameplates) before the invite.
   - **Every trade is checked before it is accepted** (owner's call, 2026-12-18). Accept only when all hold:
     the buyer's money (`GetTargetTradeMoney`) is **30 silver or more** (the price is a setting), **none of your
     items or gold** are in your side of the window (`GetTradePlayerItemInfo` empty for every slot,
     `GetPlayerTradeMoney` 0), and the buyer has accepted or the check has passed on the latest `TRADE_UPDATE`.
     Items the buyer adds are ignored (a tip), but never count toward the price.
   - **Any amount of 30 silver or more is accepted**; more is a tip and is kept.
   - **Too little:** if the buyer's money sits **under 30 silver for more than 2 s** (unchanged for 2 s, so it does
     not fire while they are still typing the amount), the addon whispers them once per trade:
     `30s to cozy up please, I'm not some cheap wh***` (text is a setting). A whisper is chat, so it goes out on
     the next tick like every other message (section above); it is first in the queue.
   - It waits **up to 30 s** for that. Then the next tick accepts. If anything changes after that, the game resets
     both accepts, and the addon checks again before accepting.
   - After 30 s with too little money, or if any of your items are in the window, the next tick cancels, with a
     chat note saying why.
5. **Invite as soon as the trade opens** (owner's call, 2026-12-23, replaces inviting after payment by default):
   never a flagged or unreadable buyer; a pending invite takes a seat; a trade closed without payment means the
   buyer is removed on the next tick. While sharing, an invite to you is declined and the sender whispered "Please
   trade me and I'll invite you." Without the trade-open invite (a setting), the old rule: **Invite** when the trade completes (`TRADE_CLOSED` after both accepted and your gold went up by the price):
   automatic, no tick. If the invite fails (already in a group), print it so you can whisper or refund.
6. **Remove, with a buffer for slow buyers.** The kick clock follows the buff, not the invite, so someone who
   takes a while to walk over and lie down is never kicked for it:
   - **Done:** once they have **3 stacks of Well-Rested** (read from their buffs while in range), they get a
     **1 minute grace** (setting), then the next tick removes them.
   - **Resting but slow:** the clock starts at their **first stack**. 5 minutes after it (setting) they are removed
     even without 3 stacks (they got up, or the buff is not read).
   - **Never lay down:** no stack at all **10 minutes after the invite** (setting). At 7 minutes the addon alerts
     you (popup and sound) so you can whisper them first; at 10 the next tick removes them.
   - If the bag is about to run out, nobody is kicked early; the timers above still apply.
   - Nothing is removed without a tick, so you always see "Next: remove Bob" on the status line before it happens.
7. **Working around the bag's timer.** The bag stays down about 20 minutes and has a 1 hour cooldown, so the
   addon sells only while a buyer can still get the full buff:
   - **Knowing when it went down:** the addon sees you cast Unroll Bag (`UNIT_SPELLCAST_SUCCEEDED` for the player)
     and starts the 20 minute bag timer and the 1 hour cooldown from that moment. It also reads the item's
     cooldown (`C_Container.GetItemCooldown`), so the cooldown is right after a /reload. The bag's length is a
     setting until it is measured in game.
   - **Last call:** with **5 minutes left** (setting: 3 minutes to max the buff plus the grace above), it stops
     advertising and the next trade is cancelled with a note to you. Optionally one last advert: "Last call, bag
     closes in 5 min".
   - **Bag gone:** at 20 minutes, selling stops. Buyers still in the party keep the timers in step 6, so nobody is
     kicked early.
   - **Ready again** (whenever the addon is on, however the bag was placed, after a /reload too): when the cooldown ends, a popup and the alert sound say "Sleeping bag ready: place it again".
     Placing it is your click (item use is protected); the addon picks up selling by itself once the cast lands.
   - The status line always shows the bag: "Bag down, 14:32 left", "Last call, 4:10 left", "Cooldown, ready in 38:05".

## Comeback buttons

Two buttons at the bottom of the main window (owner's call, 2026-12-23), each saying its line in /say on a click:
**Same as mage** ("How is this different than Mages charging for free ports and water?") and **Win win win**
("Worst case scenario someone gets mad and starts offering a bag for free so its a win win win, more bags, I get
paid sometimes, and someone gets to feel good about undercutting me."). Names and lines are settings.

## Log window

A pop-up log of **everything going into or out of the addon** (owner's call, 2026-12-18), opened from a button on
the main window and `/sbs log`. One line per thing, newest at the bottom, each with the time and a kind:

- **Money:** every trade (buyer, amount offered, accepted or cancelled and why), gold received, a running total
  for the session and for all time.
- **Chat out:** every say, yell and whisper the addon sent, with its text.
- **Chat in:** every whisper to you, and every say or yell that set off an alert.
- **Party:** invites sent and their result, joins, leaves, removals and why (maxed, timer, never rested).
- **Buff:** each buyer's Well-Rested stacks as they change.
- **Bag:** placed, last call, gone, cooldown ready.
- **Wheel ticks:** what each tick did (or "nothing due").
- **Problems:** a blocked action (`ADDON_ACTION_BLOCKED` / `FORBIDDEN` with the function's name), a failed
  invite, a trade that changed after the check.

Filters by kind at the top, a Clear button, and a Copy button (the lines in an edit box to select and copy).
Kept between sessions in its own saved table (`SleepingBagShareLog`), so it can be deleted on its own, capped at
the newest 5,000 lines (setting). The log keeps recording while the addon is asleep (S20) for the things that
still happen then (whispers, alerts).

## Alerts

- On a whisper, or a say or yell that contains "bot" (whole word, any case; keyword list is a setting), the addon
  shows the message in a popup (sender, channel, text) and plays the PvP "ready" sound. Never the whisper sound
  (owner rule for every addon).
- Suggested additions: alert when a trade is accepted and the buyer is invited, when the bag is about to expire,
  and when a buyer has been in the party 4 minutes without the buff (they may not be on the bag).

## Owner standards this addon follows (wow_addon_notes `STANDARDS.md`, read up to S24)

Built in from the start, as every addon of the owner's has them:

- **Minimap button** (S9) with a "Show minimap button" option, on by default. Left click opens or collapses the
  main window, right click opens the settings. While paused it shows a red X over its icon (S23). Icon: a bedroll
  or campfire from `Interface\Icons\`.
- **Windows:** the main window (status line: bag timer, seats, the next tick's action, the buyers with their
  stacks and kick timers), the settings window, the log window and the alert popup. Every window can be dragged and minimized to
  its title bar, both saved (S11); the last one clicked is in front and opaque (S12); the main window has
  Minimize all (S16); nothing runs off the screen, the settings scroll (S17); Escape closes them all (S21).
- **Options in two places** (S5): the yellow gear by the X opens the settings window, and the same options, in
  the same order with a "?" by each, are under Options > AddOns. The version shows at the top of the settings
  window only (S7).
- **Pause** (S13): first in the settings and `/sbs pause`: everything stops (no adverts, no trade handling, no
  wheel binding).
- **Asleep with no window open** (S20): with the main window and the log window closed (collapsed still counts as
  open) the addon says nothing in chat and frees the mouse wheel. So **selling runs only while one of them is open**, and Escape
  (S21) stops selling at once. Alerts for whispers and "bot" still show while asleep.
- **Layouts** (S14, S18): Save / Load layout by name for the four windows.
- **Never the whisper sound** (S2); alerts use the PvP "ready" sound.
- Way of working: version bump and changelog with every change (S3), headless tests against the fake client (S4),
  GitHub is the source and the addon is copied to `G:\My Drive\Wow Add Ons\SleepingBagShare` after each commit
  (S8, S24), pushed at the end of a session or when the owner says "push" (S24), and a change that alters an
  existing feature is shown to the owner first (S22).

## Points for the owner to check in game

1. Does a party member really get Well-Rested from your bag, and does a raid member? (If raids work, 39 seats.)
2. Is the buff's name "Well-Rested", and do its 3 stacks show on a party member's buffs?
3. How long does the bag really stay down, and is there a range?
4. Does `AcceptTrade` from the wheel tick work? Does `InviteUnit` from an event work with no click?
