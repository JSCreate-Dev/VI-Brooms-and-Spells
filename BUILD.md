# Building by hand

Everything the installer builds comes from your own Hogwarts Legacy and GTA VI 1.0.2.1. Both folders are only read. **Never commit what comes out**; `.gitignore` covers it.

You need Windows, Python 3.12 with numpy and Pillow, and a tools folder that holds:

| In the tools folder | From |
|---|---|
| `exporter/` | run `exporter/setup.ps1` (needs git and the .NET 10 SDK), then copy `exporter/bin/Release/net10.0` |
| `openrage-cli.exe` | [OpenRage 0.2.0](https://github.com/ragetools/openrage/releases/tag/v0.2.0) |
| `sixng.exe` | SixNG 0.53.0 |
| `vgmstream/` | vgmstream r2168 |

Then run:

```
python -B installer/build_all.py <Hogwarts Legacy folder> <GTA VI folder> <tools folder> <work folder>
```

It takes about 6 minutes on a fast PC. The finished files are in `<work folder>/out`, laid out like the folder to install into. Every step keeps a log in `<work folder>/logs`. If it stops, run it again: finished steps are skipped. To redo one step, delete its file in `<work folder>/done`.

| Step | Script | Makes |
|---|---|---|
| exports | `hogwarts/get_exports.py` | the files listed in `hogwarts/assets.txt` |
| donors | `gta/get_donors.py` | a few GTA VI props and the player skeleton |
| shapes | `brooms/build_brooms.py`, `build_house.py`, `build_list.py` | 7 brooms, 7 chips, 15 ribbon pieces and the prop list `am_electronics.ztyp` |
| pictures | `brooms/build_pictures.py` | 7 broom pictures |
| riding | `brooms/build_clips.py` | 58 riding moves |
| smoke | `brooms/build_smoke_clips.py` | 4 smoke flight moves |
| sounds | `brooms/build_sounds.py`, `wand/sounds/make_spell_sounds.py`, `make_next_sounds.py` | 20 broom and 114 spell sounds, plus 2 thuds of our own (`wand/sounds/make_thuds.py`) |
| spells, casting, wand, scripts | see [wand/BUILD-ORDER.md](wand/BUILD-ORDER.md) | spell pictures and symbols, casting moves and what the spells do to people, the Elder Wand, the scripts with our own pictures of the book, the wheel and the ice |

**What the chips are:** each broom borrows a picture place that the game only keeps loaded while a prop using it is near. A chip is a speck too small to see that uses the same place, so the broom's picture stays sharp while you ride.

`installer/make_release.py` puts the download together. Its help text lists the folders it wants.

## Measured values

The scripts hold some small numbers that were measured in, or read off, the two games. They are not copied files, and the mod can't work without them:

- **Riding:** where the hands sit in each riding pose, each broom's grip and brush point, the six joints of each House Broom ribbon, and a few speed limits
- **Wand:** where the wand sits in the hand, when each cast lets go of its spell, and the resting place of the right arm's bones on GTA VI's characters
- **Spells:** colours and speeds, and the 48 steps of the jagged Avada Kedavra line
- **Builders:** the names and hashes of the files to read, and which picture places in GTA VI are borrowed
