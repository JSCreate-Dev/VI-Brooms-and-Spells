"""Runs VISE's stream_texture.py with the right order of 16-byte blocks in 64 KB tiles.
VISE 0.9.7 has one wrong row (fixed in VISE 1.0.0), which shuffles small squares of BC7 pictures. VISE's files are not changed.
  python -B replace_picture.py <VISE's scripts folder> <stream_texture.py's own arguments...>"""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(sys.argv[1]) / "stream-texture"))
import ttpf
ttpf.PATTERNS_64K[4] = [0, 0, 0, 0, 1, -1, 2, -2, -3, 3, -4, 4, -5, 5, -6, 6]
import stream_texture
sys.exit(stream_texture.main(sys.argv[2:]))
