# LowTide · Sound

Music, ambience and effects, and how to change them. The rules for when a sound may play are in [LT-022](LT-022.md).

## Where things are

| What | Where |
|---|---|
| Sound files (OGG) | `assets/audio/music`, `assets/audio/ambience`, `assets/audio/sfx` |
| The program that builds every effect | `tools/mix_sfx.py`, with its list of sources in `tools/sfx_sources.json` |
| The program that builds the rooms' ambience and cuts the music into loops | `tools/mix_audio.py`, with `tools/audio_sources.json` |
| The program that synthesises the title's music and ambience | `tools/make_audio.py` |
| Credits and licences | [CREDITS.md](CREDITS.md) |
| What plays them, and how loud | `scripts/audio/sound.gd`, autoload `Sound` |
| Mixer | `default_bus_layout.tres` |
| Test | `scenes/tests/sound_test.tscn` |

The title music is team-original. The music of the rooms and the fight is by Scott Buckley (CC BY 4.0), cut to loop and with its quietest stretches raised. The effects are modern CC0 recordings, one to three to a sound, with a soft synthesised low note or bell under some. The ambiences mix clean CC0 water, drips and creaks with older CC0 film recordings.

The programs need Python with `numpy`, `scipy` and `soundfile`. Run `python tools/mix_sfx.py` for every effect or `python tools/mix_sfx.py tide boss_` for the names that start so, then reimport. `mix_audio.py` works the same way. The first run downloads the recordings to `.ohmygame/local/sources`.

## Changing a sound

- **Use another recording:** save it as OGG over the old file, with the same name. Music and ambience loop from end to start, so they must join.
- **Louder or quieter:** change its number of decibels in `CUES`, `MUSIC_DB` or `AMBIENCE_DB` in `sound.gd`.
- **Another track for a room:** change its line in `SCENES`.
- **A new effect:** add the file and a line in `CUES`, then call `Sound.play(&"name", global_position)`. Without a position it is heard from everywhere.

Only files that are team-original, CC0 or CC-BY may be added. Credit CC-BY files in [CREDITS.md](CREDITS.md) and on the Sound page (`CREDIT` in `scripts/ui/game_menu.gd`).

## What plays where

| Place | Music | Ambience |
|---|---|---|
| Title | `title` | `harbour` |
| R1 | `cellar` ("Hiraeth") | `cellar_air` |
| R2 | `dock` ("Ephemera") | `dock_air` |
| R3 | `street` ("Undertow") | `street_air` |
| R4 | `market` ("I Walk With Ghosts") | `bazaar_air` |
| R5 | `archive` ("Decoherence") | `deep`, with a whale |
| Tollkeeper | `boss` (the slow half of "Juggernaut"), then `boss_rage` (its climax) in the second phase | `bazaar_air` |

Every room has its own piece. It carries on from where it stopped when the player returns.

- **Between rooms:** the old music sinks for 3.5 s. The new one waits 1.6 s and then rises over 5 s, so two tunes never play against each other (`MUSIC_OUT`, `MUSIC_WAIT`, `MUSIC_IN`).
- **The fight:** the market's music dies as the gate drops, and the boss's begins on its roar. After its fall nothing plays until ELITE FELLED has been read.
- **Death:** music and ambience fall silent with the player and return at the lamp.
- **Under water:** once the head is under, music and world are muffled and `submerged` comes in.
- **Heavy blows:** the music gives way a little, on a slope (`PUNCH`).
- **Last flame:** a heartbeat.
- **Pause:** the music drops back.

## Rules the code keeps

- Building, restoring or resetting a room plays nothing. Sounds belong to the player's action, not to the state it changes: the tide is heard in `request_toggle()`, not on `tide_changed`.
- One event has one sound. The same cue again within 0.045 s is dropped.
- The volumes on the menus' Sound page are kept in `user://sound.cfg`. Effects covers ambience too.

- Soot mites are only heard from close by (`HEARD_FROM`).

## The Tollkeeper

Waking, footsteps, breath, a roar, a swing, a slam, shockwaves, the anchor's throw and landing, the whirl, the coals, the bells, the leap, the haul, opening its lantern, staggering and falling each have a sound. A blow on armour is `clank`; on the open lantern it is `boss_hit`, with a cry at most every 1.1 s.

## Loudness and quality

- Music is rendered at about -22 dB RMS. The loudest blows are mixed about 4 dB quieter than in the first version, and a fight should peak below -5 dB.
- Keep effects to a few layers: one recording that says what it is, perhaps one for weight. Five or six turn to mud. Nothing in `mix_sfx.py` is distorted or has hiss removed; it starts from clean recordings.
- `balance()` keeps the notes below 150 Hz to 40% of an effect, because small speakers cannot play them.
- The tide has a shape: High Tide swells for 1.3 s, breaks and settles; Low Tide pours away, darkens and ends in drips.
- Start from the best copy of a piece, 320 kbps or better. Only low-quality copies of "Ephemera" and "Undertow" were found, so their damaged top end is filtered off.
- Keep room music near 150 s. A browser unpacks the whole piece when the room opens, and a long one freezes the game.

## In a browser

Godot's web build without threads plays sounds as samples, **without any bus effect**, and sets volumes in steps that click. The script in `html/head_include` of the Web preset (`export_presets.cfg`) adds a limiter and smooths the steps. Being under water does not muffle sound there.

## Known

- Godot prints "resources still in use at exit" when the game closes while music is playing. It is harmless.
- The ending has no sound yet, because R7 is not built (LT-087).
