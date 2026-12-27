"""work/pose.luau (from build_point.py) -> scripts/lib/wand_clips.luau, the module the wand script loads. python -B pack_clips.py"""
import pathlib
W=pathlib.Path(__file__).resolve().parents[1];s=(W/'work/pose.luau').read_text(encoding='utf-8');k='local CLIPS = {';i=s.index(k)+len(k);j=s.index('\n}\n',i)+3
O=W/'scripts/lib';O.mkdir(parents=True,exist_ok=True)
(O/'wand_clips.luau').write_text("--!strict\n-- Hogwarts' wand arm clips for the Elder Wand: every bone's turn per picture, packed\nreturn {"+s[i:j],encoding='utf-8',newline='\n')
