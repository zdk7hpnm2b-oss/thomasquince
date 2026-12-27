# Sort tous les scripts d un fichier Roblox (.rbxlx) dans des fichiers .luau
import sys,os,re
import xml.etree.ElementTree as ET
src,out=sys.argv[1:3]
ext={'Script':'.server.luau','LocalScript':'.client.luau','ModuleScript':'.luau'}
rows=[]
def nm(i):
    for p in i.iterfind('Properties/string'):
        if p.get('name')=='Name': return p.text or ''
    return i.get('class')
def walk(i,path):
    n=re.sub(r'[^\w\-. ]','_',nm(i)); c=i.get('class')
    if c in ext:
        s=''
        for p in i.iterfind('Properties/*'):
            if p.get('name')=='Source': s=p.text or ''
        d=os.path.join(out,*path); os.makedirs(d,exist_ok=True)
        f=os.path.join(d,n+ext[c]); k=2
        while os.path.exists(f): f=os.path.join(d,f'{n}_{k}{ext[c]}'); k+=1
        open(f,'w').write(s); rows.append((s.count('\n')+1,os.path.relpath(f,out)))
    for ch in i.iterfind('Item'): walk(ch,path+[n])
for i in ET.parse(src).getroot().iterfind('Item'): walk(i,[])
for r in rows: print(*r)
