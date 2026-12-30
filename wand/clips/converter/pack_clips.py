"""work/pose.luau and pose_next.luau (from build_point.py) -> scripts/lib/wand_clips.luau and wand_clips_next.luau, the modules the wand script loads. python -B pack_clips.py"""
import pathlib
W=pathlib.Path(__file__).resolve().parents[1];O=W/'scripts/lib';O.mkdir(parents=True,exist_ok=True)
for pose,name,what in(('pose','wand_clips',"for the Elder Wand: every bone's turn per picture, packed"),('pose_next','wand_clips_next',"for the next spells: every bone's turn per picture, packed. Same format as lib/wand_clips.luau")):
    s=(W/f'work/{pose}.luau').read_text(encoding='utf-8');k='local CLIPS = {';i=s.index(k)+len(k);j=s.index('\n}\n',i)+3
    (O/f'{name}.luau').write_text(f"--!strict\n-- Hogwarts' wand arm clips {what}\nreturn {{"+s[i:j],encoding='utf-8',newline='\n')
