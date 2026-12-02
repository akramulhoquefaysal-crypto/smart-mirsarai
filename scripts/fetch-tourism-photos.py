import io
import json
import re
import urllib.request
from pathlib import Path
from PIL import Image, ImageOps

root=Path(__file__).resolve().parent.parent
out=root/'assets'/'tourism'
out.mkdir(parents=True,exist_ok=True)
rows=json.loads((root/'data'/'mirsarai-seed.json').read_text())
ok=0
for r in rows:
    if r.get('category')!='Tourism' or not r.get('imageUrl'):
        continue
    url=r['imageUrl']
    match=re.fullmatch(r'https://upload\.wikimedia\.org/wikipedia/commons/thumb/([a-f0-9])/([a-f0-9]{2})/([^/]+)/[^/]+',url)
    if not match or not re.fullmatch(r'[a-z0-9-]+',r['id']):
        continue
    original='https://upload.wikimedia.org/wikipedia/commons/'+'/'.join(match.groups())
    for candidate in (url,original):
        try:
            request=urllib.request.Request(candidate,headers={'User-Agent':'SmartMirsarai/1.3.2 (public community directory; https://github.com/akramulhoquefaysal-crypto/smart-mirsarai)'})
            with urllib.request.urlopen(request,timeout=20) as response:
                data=response.read(25*1024*1024+1)
            if len(data)>25*1024*1024: raise ValueError('Image too large')
            with Image.open(io.BytesIO(data)) as src:
                im=ImageOps.exif_transpose(src).convert('RGB')
                im.thumbnail((1200,1200))
                im.save(out/(r['id']+'.jpg'),quality=86,optimize=True)
            print('Bundled attributed photo: '+r['id'])
            ok+=1
            break
        except Exception as exc:
            print('Photo download failed for '+r['id']+': '+type(exc).__name__)
    else:
        print('Photo unavailable; app will try its online source.')
print('Tourism photos bundled: '+str(ok))
