# Code overview

Files in `.toc` order:

| File | What it does |
|---|---|
| `Core.lua` | Namespace `SleepingBagShare`, defaults, the event bus `SBS.On` (skipped while paused), timers `SBS.Every`, `Print` (quiet while asleep), `Send` (chat out, only inside a tick), `/sbs`. |
| `Log.lua` | `SBS.Log(kind, text)` into `SleepingBagShareLog`; kinds in `SBS.LOG_KINDS`; blocked-action events. |
| `Pause.lua` | Pause (S13) and awake/asleep (S20): awake while the main or log window is shown. |
| `UI.lua` | `UI.NewWindow` (drag, fold, Minimize all, raise, solid fill, Escape with a stand-in for the secure main window), `UI.Scroll`, layouts. |
| `Queue.lua` | The scroll wheel override binding and `SleepingBagShare_Tick()`: one action from `Sell.NextAction()` per tick. |
| `Sell.lua` | The bag (placed from the cast, last call, gone, cooldown), party and spots, the trade check, invites, buyers' stacks and removal reasons, adverts, `NextAction()` in priority order: whisper, trade, removal, last call, yell, say. |
| `Alerts.lua` | Whispers and alert words in say/yell: the popup and the PvP ready sound. |
| `Options.lua` | `Settings.LIST`: one list builds the gear's settings window and the Options > AddOns canvas page. |
| `Main.lua` | The main window: the secure Share my bag button, status lines, buyers, Log button, Minimize all. |
| `LogWindow.lua` | The log window. |
| `Minimap.lua` | The minimap button, red X while paused. |

Saved: `SleepingBagShareDB` (settings, `bag` = { placedAt, ... } in epoch seconds, `buyers` by name, window
places, layouts, `totalEarned`), `SleepingBagShareLog` (log lines).

Tests: `python3 tests/run.py` (`tests/wow_stub.lua` is a small fake client written for this addon; Item Sniper's is
not reachable from this project).
