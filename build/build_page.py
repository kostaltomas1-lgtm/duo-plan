# Vlozi data do sablony stranky: build_page.py sablona S.json CMP.json items.json vystup.html
import json,sys
tpl,S,C,IT,out=sys.argv[1:6]
s=open(tpl).read()
dump=lambda p: json.dumps(json.load(open(p)),ensure_ascii=False).replace('</','<\\/')
for k,p in (('__S__',S),('__CMP__',C),('__IT__',IT)):
    assert s.count(k)==1,k
    s=s.replace(k,dump(p),1)
open(out,'w').write(s); print('ok',len(s))
