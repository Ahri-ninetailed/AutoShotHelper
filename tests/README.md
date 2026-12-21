# Tests

The tests run Auto Shot Helper outside the game: `mock.lua` stands in for the
WoW API (frames, the swing bar, settings, sounds, time) and `libmock.lua` for
LibStub, LibDataBroker and LibDBIcon. `run.py` loads the addon files in `.toc`
order into a fresh "game" for each scenario and checks what the addon does.
They run in Lua 5.1, the same Lua version as WoW, through the `lupa` package.

```
pip install -r tests/requirements.txt
python tests/run.py
```

The last line is `OK, checks: <number>`; a failed check stops the run and
prints `FAIL`. If the local recorder addon AutoShotProbe is installed in the
game's AddOns folder, a few extra checks run with it.

These tests cannot prove what the real game does; they check the addon's own
logic against the behaviour measured in game.
