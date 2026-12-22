# Biter Yeet

A Factorio 2.1 mod. Every biter nest grows three launchers pointing in random directions and flings each biter it spawns out of one of them. Requires [Renai Transportation](https://mods.factorio.com/mod/RenaiTransportation), whose ejector hatch sprite and throw sound it reuses.

## Behaviour

- A nest gets its launchers the first time it spawns a biter. The directions are random per nest and stay fixed.
- Each spawned biter flies 15–60 tiles at a random speed of 0.3–0.8 tiles per tick. In the air it is drawn as a sprite that spins at a random rate in a random direction, with a mimimimi sound that lasts as long as the flight, to a tenth of a second: full clips of seven mi, then a shorter cut of the same take for the rest. The biter itself leaves the world for the flight and a fresh one of the same kind lands, so it cannot be shot down mid-air.
- A biter that lands on water, lava or any other tile it cannot stand on is lost with a splash.
- On landing it deals impact damage (its max health times its speed) to everything with health within 2.5 tiles, and takes half of that itself.

All of these numbers are constants at the top of `control.lua`.

Why a sprite: a real unit cannot be spun by script. The game keeps turning it back, and its sprite freezes while it is disabled. `data-final-fixes.lua` builds one still sprite per unit from its run animation; units without a usable one fly as their icon.

Known gaps: the spawned biter is destroyed inside the spawn event, which a careless other mod listening to the same event could trip over; it applies to every nest with no setting to turn it off, the launchers are drawings and cannot be destroyed, and biters fly over walls.

## Developing

- `tests/run.sh` runs the cases in `tests/BiterYeetTests/cases.lua`, each in its own headless Factorio (2.1.25+), and exits non-zero on failure.
- `SPACE_AGE=1 tests/run.sh` runs them with Space Age enabled, including the `space_age_` cases that are skipped otherwise.
- `tests/run.sh demo` opens Factorio on a showcase map: five fast-spawning nests ringed by a dense factory (south half), forest (north-west quarter), water and lava (an eighth each; lava needs `SPACE_AGE=1`). A button builds it and spawns the nests.
- Both expect a Renai Transportation checkout next to this repo; set `RENAI` to another checkout or to a release zip. Set `FACTORIO` if the binary is not in `/Applications`. Space Age runs need an install that includes it, such as the Steam one.

The tests load `tests/BiterYeetTests` as an instrument-mode mod, which puts the cases into this mod's own Lua state so they can read `storage`. `flight_plan` is a unit test of the pure path maths in `flight.lua`; the other cases are integration tests against real nests. A case is a list of step functions `(player, context)`; a step may return a number of ticks to wait, or `"retry"` to run again next tick.

Leave `tests/` and `.git` out of the release zip, which must contain a single folder named `BiterYeet_<version>`.
