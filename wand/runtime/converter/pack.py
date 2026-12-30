"""source/wand_flashlight.commented.luau (edit this one) -> scripts/wand_flashlight.luau without comments (VISE takes at most 262,144 bytes)"""
import pathlib,re
W=pathlib.Path(__file__).resolve().parents[1];P=W/'scripts/wand_flashlight.luau';s=(W/'source/wand_flashlight.commented.luau').read_text(encoding='utf-8')
head='-- Elder Wand v0.31.1. The version with comments: source/wand_flashlight.commented.luau\n'
o=[];i=0;q=None
while i<len(s):
    c=s[i]
    if q:
        o.append(c)
        if c=='\\': o.append(s[i+1]);i+=1
        elif c==q: q=None
    elif c in '"\'`': q=c;o.append(c)
    elif s.startswith('--[[',i): i=s.index(']]',i)+2;continue
    elif s.startswith('--',i):
        j=s.find('\n',i);i=len(s) if j<0 else j;continue
    else: o.append(c)
    i+=1
t=head+re.sub(r'\n\s*\n+','\n',re.sub(r'[ \t]+\n','\n',''.join(o)));P.write_text(t,encoding='utf-8',newline='\n');print('packed',len(s.encode()),'->',len(t.encode()),'bytes')
