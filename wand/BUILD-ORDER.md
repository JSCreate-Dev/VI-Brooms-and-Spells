# Wand: build order

This folder holds only our own code. The pictures, sounds, animations and models come from each player's own Hogwarts Legacy and GTA VI, so the files the steps read and write must never be committed (`.gitignore` covers them).

Run on 26 and 27 December 2026 from a copy of this folder with the inputs below.

## You need

- Python 3.12 with numpy and Pillow (tested: numpy 2.5.2, Pillow 12.3.0)
- vgmstream-cli (tested: r2168) in `tools/vgmstream-r2168/`
- VISE 0.9.7's source, for its texture and prop tools
- openrage-cli and SixNG, to read files out of your own GTA VI 1.0.2.1
- The Hogwarts Legacy reader in `../exporter`
- Three settings, needed only for the model (step 5):
  - `GTA6_DIR`: your GTA VI folder. It is only read.
  - `VISE_SCRIPTS`: the `scripts` folder in VISE's source
  - `WAND_DONOR`: a folder with `Prop_Am_Camera_Action_01a.#dr` and `am_electronics.#typ` from your own GTA VI. VISE's `docs/custom-props.md` shows how to extract them.

## Inputs, before step 1

`../hogwarts/get_exports.py` and `../gta/get_donors.py` put them all in place, and `../installer/build_all.py` runs everything on this page for you.

| Put here | What |
|---|---|
| `incendio-trial/textures/` | `VFX_T_FireballB_01_D`, `VFX_T_Fireball_Stream_D`, `VFX_T_Fireball_Dir_01_D`, `VFX_T_Fire_Torch_Med_Lick01_D`, `VFX_T_Fire_Torch_FlipbookA_E`, `VFX_T_Flames_8x4_03_D`, `VFX_T_SmokeThin_8x8_D`, `VFX_T_Smoke_8x8_D`, `VFX_T_Smoke_8x8_01_N` (all .png) |
| `avada-trial/textures/` | `VFX_T_Flare01_D`, `VFX_T_FlareWisp_D`, `VFX_T_Smoke_8x8_D`, `VFX_T_LightningTrailSingle_E` |
| `accio-trial/textures/` | `VFX_T_Wisp_01_D` |
| any of the `avada`, `levioso` or `accio` `-trial/textures/` folders | `VFX_T_Whisp_One_512_8x8_D`, `VFX_T_Wisps_D`, `VFX_T_Ink_Wisp_01_D`, `VFX_T_Inky_Smoke_D`, `VFX_T_SoftWisp_03_D` |
| `levioso-trial/animations/victim-lift/` | `DW_Rct_Levitated_Start_anm.psa` |
| `levioso-trial/animations/victim-float/` | `DW_Rct_Levitated_Loop_01_anm.psa` |
| `levioso-trial/animations/victim-drop/` | `DW_Rct_Levitated_End_anm.psa`, `DW_Rct_Levitated_Land_anm.psa` |
| `levioso-trial/animations/cast-unconfirmed/` | `Hu_Cmbt_Atk_Cast_Fwd_Hvy_03_anm.psa` |
| `clips/source/` | victims: `DW_Rct_Accio_01_anm`, `DW_Rct_Accio_02_anm`, `DW_Rct_Stumble_Bwd_Fire_anm`, `DW_Cmbt_Rct_Mandrake_Start_02_anm`, `DW_Cmbt_Rct_Mandrake_Loop_02_anm`; wand arm: `Hu_BM_Wand_Equip_anm`, `Hu_BM_Wand_Ready_RArmReplace_anm`, `Hu_BM_Wand_Unequip_anm`, `Hu_Cmbt_Atk_Cast_Fwd_Hvy_08_anm`, `Hu_BM_RF_Cast_Casual_Fwd_04_anm`, `Hu_Cmbt_Atk_Cast_Fwd_Lht_03_anm`, `Hu_BM_RF_Cast_Casual_Fwd_03_anm`, `Hu_Cmbt_Atk_Cast_Fwd_Hvy_04_anm`, `Hu_BM_RF_Cast_Casual_Fwd_Accio_anm`; and the moves of the twelve newer spells, listed in `../hogwarts/assets.txt` (all .psa) |
| `pictures/icons/` | `UI_T_levioso`, `UI_T_accio`, `UI_T_incendio`, `UI_T_avadakedavra`, `UI_T_depulso`, `UI_T_stupefy`, `UI_T_confringo`, `UI_T_Expelliarmus`, `UI_T_glacius`, `UI_T_expulso`, `UI_T_Descendo`, `UI_T_flipendo`, `UI_T_Petrificus`, `UI_T_arrestomomentum`, `UI_T_spell_Crucio`, `UI_T_imperius` (all .png) |
| `next-four/textures/` | the pictures of the four newer spells, listed under `wand/next-four/textures` in `../hogwarts/assets.txt` |
| `clips/work/skeleton.glb` | GTA's own player skeleton: `sixng outfit player_story000_00 -o skeleton.glb` with `--game` and `--work` |
| `sounds-raw/` | the `.wem` files listed under `wand/sounds-raw` in `../hogwarts/assets.txt` |
| `model/wand-models/all/SK_ElderWand/` | the exported `SK_ElderWand` .psk |
| `model/wand-models/textures/` | `T_ElderWand_D.png`, `T_ElderWand_N.png`, `T_ElderWand_SRO.png` |
| `model/wand-models/slots/dr/` | the GTA props `prop_am_sewing_01a` and `prop_am_dictationmachine_01a`, extracted from your own game as `hash_<key>` |

Also make these empty folders first: `clips/mods/stream/addon`, `clips/work`, `pictures/work`.

## Steps

Run each command in the folder named. Steps 1, 3, 4, 5 and 6 don't depend on each other. Step 2 needs step 1 and the wand icon from step 5.

### 1. Spell pictures, in `pictures/converter`

| Command | Output in `pictures/scripts/wand_fx` |
|---|---|
| `python -B build_fx.py` | `flare`, `glow`, `wisp`, `smoke`, `fire_1` to `fire_4` |
| `python -B books10.py` | `ball`, `jet`, `dir`, `lick`, `burn`, `wild`, `haze` |
| `python -B wisps10.py` | `whisp`, `arc`, `ink`, `curl`, `soft` |

Together 344 pictures.

### 2. Picture sheets, in `pictures/converter`

| Command | Output |
|---|---|
| `python -B sheets12.py` | `pictures/work/sheets/*.npz` |
| `python -B icons20.py ../icons ../work/sheets ../../icon/made/wand_icon.png` | adds the four spell icons and the wand's own picture to the sheet `one1`. Make `wand_icon.png` first, see step 5 |
| `python -B sheets_next.py ../../next-four/textures ../../avada-trial/textures ../../next-four/pictures` | eleven pictures of the four newer spells |
| `python -B sheet22.py ../../next-four/pictures ../icons ../work/sheets/one1.npz ../work/sheets/one1.npz` | adds them and their icons to the sheet `one1` |
| `python -B sheet28.py ../icons ../work/sheets/one1.npz ../work/sheets/one1.npz` | adds the symbols of the eight newest spells |
| `python -B packsheets.py` | `pictures/scripts/lib/wand_sheet_*.luau` (13) |

### 3. Animations, in `clips/converter`

| Command | Output |
|---|---|
| `python -B build_levioso.py` | `clips/mods/stream/addon/hlspell@levioso.zcd` |
| `python -B build_victims.py` | `clips/mods/stream/addon/hlspell@victims.zcd` |
| `python -B build_next.py` (after `build_victims.py`) | `clips/mods/stream/addon/`: `hlspell@depulso`, `@stupefy`, `@confringo`, `@expelliarmus`, `@glacius`, `@descendo`, `@popup`, `@petrificus`, `@crucio` and `@imperio.zcd` |
| `python -B build_struck.py` | `clips/mods/stream/addon/hlspell@struck.zcd` |
| `python -B build_point.py` | `clips/work/pose.luau`, `pose_next.luau` |
| `python -B pack_clips.py` | `clips/scripts/lib/wand_clips.luau`, `wand_clips_next.luau` |

### 4. Sounds, in this folder

`python -B sounds/make_spell_sounds.py sounds-raw <vgmstream-cli.exe> <out folder>` makes all 22 spell sounds, and the two impact thuds with `make_thuds.py`, which uses nothing from any game. `python -B sounds/make_next_sounds.py sounds-raw <vgmstream-cli.exe> <out folder>` makes the 92 sounds of the twelve newer spells.

### 5. Wand model, in `model/wand-models`

Run in this order. To start over, delete `built` first.

| Command | What it does |
|---|---|
| `python -B build_model.py elder` | model, type file and first pictures in `built/hl_wand_elder` |
| `python -B safe_build.py` | sets the picture density to the value that works in the game |
| `python -B build_v4.py` | final files in `built/hl_wand_elder/v4-1024/mods`: `.zdr`, `.ztyp` and three `.dgtex` |

The icon for the weapon display, in this folder: `python -B icon/build_icon.py <SK_ElderWand.psk> <T_ElderWand_D.png> <stream_texture.py> <GTA VI folder> icon/made`. It writes `wand_icon.png`, which step 2 uses, and `hl_wand_icon.dgtex` and `hl_wand_hand.dgtex`, which go to `mods/textures`. Without it GTA's flashlight icon stays.

### 6. Script, in `runtime`

Edit `source/wand_flashlight.commented.luau`, then run `python -B converter/pack.py`. It writes `scripts/wand_flashlight.luau` without the comments, because VISE takes at most 262,144 bytes.

Written by hand in `scripts/lib`: `wand_menu.luau` (menu, keys, on-screen text), `hogwarts_ui.luau` (shared with the brooms; keep both copies the same), `wand_sheets.luau`, `wand_panic.luau`, `wand_fire.luau`, `wand_water.luau` (the wake behind a low broom), `wand_four.luau` (the four newer spells), `wand_solid.luau` (what a spell hits on its way), `wand_ride.luau` (casting from the broom), `wand_harm.luau` (what a spell does to somebody's health, and the log lines about the police), `wand_more.luau` (Glacius, Bombarda, Descendo, Flipendo), `wand_curse.luau` (Petrificus Totalus, Arresto Momentum, Crucio, Imperio), `wand_cars.luau` (spells on vehicles), `wand_combo.luau`, `wand_quick.luau` (quick casts), `wand_lock.luau` (lock-on), `wand_slow.luau` (slow motion in the wheel), `spell_catalog.luau` (the list of spells and what is on the wheel). `scripts/spell_book.luau` is the book and the wheel.

The pictures in `scripts/spell_book` and `scripts/wand_fx/ice_*.png` are our own drawings, made with numpy and Pillow and without any game file. They are the only pictures in this repository.

## Changes from the original scripts

- `sheets12.py`: reads its neighbours in this folder instead of the old version folders.
- `build_model.py`, `build_v4.py`, `zdrmesh.py`: folders come from the three settings.
- `safe_build.py`: no longer reads the installed Dark Wizard broom. It only used it as a check, and that broom has changed since.
- `pack_clips.py` is new. It does what one line in an old version step did.

## Licences

- `zcd_write.py` is a changed copy of the one in VISE (MIT).
- `retarget.py` and `psa.py` come from the GPL-3 converter that the brooms also use. Keep its licence and credit with them.
