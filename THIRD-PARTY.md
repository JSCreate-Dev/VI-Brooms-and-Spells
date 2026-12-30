# Other people's work in this mod

## Code in this repository

| Part | From | Licence |
|---|---|---|
| `exporter`, and `psa.py`, `retarget.py`, `hl_bones.py`, `glb.py`, `view.py` in the converter folders | [GTA-6-Webshooters](https://github.com/dreddsy/GTA-6-Webshooters) by dreddsy, changed in December 2026 | GPL-3.0 |
| `zcd.py` | a Python port of a part of [SixNG](https://github.com/holdmysocks/SixNG) | GPL-3.0 |
| `vise-tools`, and `zcd_write.py` in `wand/clips/converter` (changed) | [VISE](https://github.com/letilav0/VISE) 0.9.7 | MIT, see `vise-tools/LICENSE` |

Some small numbers in the scripts were measured in the two games. They are listed under "Measured values" in [BUILD.md](BUILD.md).

## Fonts

The lettering in our pictures of the spell wheel and the combo pages is **IM Fell** by Igino Marini, under the [SIL Open Font License](https://openfontlicense.org). Only the finished pictures are in this repository and the download, not the font files.

## Programs in the download

They are not in the source code. Their licence texts are in the download, in `licenses` and next to the programs. Libraries built into them are covered by `licenses/NOTICES.txt`.

| Program | Licence | Source code |
|---|---|---|
| Hogwarts Legacy reader | GPL-3.0 | `exporter` in this repository, with [CUE4Parse](https://github.com/FabianFG/CUE4Parse) (Apache-2.0) at the version named in `setup.ps1`. One CUE4Parse file under Ms-PL (`CRC32.cs`) is left out and replaced by our own. Its .NET packages are listed in `exporter/PACKAGES.txt` |
| SixNG 0.53.0, unchanged | GPL-3.0 | https://github.com/holdmysocks/SixNG/tree/v0.53.0 |
| vgmstream r2168, unchanged | ISC, with FFmpeg and mpg123 under LGPL-2.1 or later, and libvorbis, Speex and CELT under BSD licences | https://github.com/vgmstream/vgmstream/tree/r2168. Its build guides link the FFmpeg and mpg123 sources; those libraries are separate DLLs that can be replaced |
| Python 3.12 | PSF | https://www.python.org |
| numpy, Pillow | BSD-3-Clause, MIT-CMU | https://numpy.org, https://python-pillow.org |
| .NET 10 runtime | MIT | https://github.com/dotnet/runtime |

## Downloaded on your PC during the install

- **VISE 1.2.2** (MIT, with parts of s21carloader and vicerpf-core, also MIT; their licence texts are installed with it), from its [official release page](https://github.com/letilav0/VISE/releases/tag/v1.2.2), checked against the published hash.
- **OpenRage 0.2.0** (MIT, with parts under other terms listed in its own notices), from its [official release page](https://github.com/ragetools/openrage/releases/tag/v0.2.0), checked against the published hash. It reads four files out of your GTA VI.
- **Oodle and zlib-ng**, which the Hogwarts Legacy reader fetches the first time it runs. Oodle belongs to Epic Games and is not in this download.
