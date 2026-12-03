import json,sys
tpl,S,C,out=sys.argv[1:5]
s=open(tpl).read()
dump=lambda p: json.dumps(json.load(open(p)),ensure_ascii=False).replace('</','<\\/')
s=s.replace('__S__',dump(S),1).replace('__CMP__',dump(C),1)
assert '__S__' not in s and '__CMP__' not in s
open(out,'w').write(s); print('ok',len(s))
