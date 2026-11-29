from pathlib import Path
import zipfile,json,hashlib,plistlib,struct
root=Path(__file__).resolve().parents[1];app=root/'native-input/MizzeFFVN.app';out=root/'build';out.mkdir(exist_ok=True)
manifest=json.loads((root/'INPUT-SHA256.json').read_text())
for name,expected in manifest.items():
 p=root/name;assert p.is_file() and hashlib.sha256(p.read_bytes()).hexdigest()==expected,name
info=plistlib.loads((app/'Info.plist').read_bytes());assert info['CFBundleVersion']=='20261129.214'
binary=(app/'MizzeFFVN').read_bytes();cursor=32;sigoff=None
for _ in range(struct.unpack_from('<I',binary,16)[0]):
 cmd,size=struct.unpack_from('<II',binary,cursor)
 if cmd==0x1d:sigoff,sigsize=struct.unpack_from('<II',binary,cursor+8)
 cursor+=size
assert sigoff and sigoff+sigsize<=len(binary)
magic,total,count=struct.unpack_from('>III',binary,sigoff);assert magic==0xfade0cc0
directories=0
for i in range(count):
 kind,offset=struct.unpack_from('>II',binary,sigoff+12+i*8);at=sigoff+offset
 if struct.unpack_from('>I',binary,at)[0]!=0xfade0c02:continue
 _,size,version,flags,ho,ident,special,pages,limit=struct.unpack_from('>9I',binary,at)
 hs,ht,platform,shift=struct.unpack_from('4B',binary,at+36);assert ht in (1,2) and limit==sigoff and shift==12
 fn=hashlib.sha256 if ht==2 else hashlib.sha1;cd=binary[at:at+size]
 for j in range(pages):assert cd[ho+j*hs:ho+(j+1)*hs]==fn(binary[j*4096:min((j+1)*4096,limit)]).digest()
 assert cd[ho-hs:ho]==fn((app/'Info.plist').read_bytes()).digest();directories+=1
assert directories>=2
package=out/'Mizze-Kernel-MK214-Capture-Guard-FirstUse.tipa'
with zipfile.ZipFile(package,'w',zipfile.ZIP_DEFLATED)as z:
 for p in sorted(app.iterdir()):
  assert p.is_file();z.write(p,'Payload/MizzeFFVN.app/'+p.name)
with zipfile.ZipFile(package)as z:
 assert z.testzip() is None
 for p in app.iterdir():assert z.read('Payload/MizzeFFVN.app/'+p.name)==p.read_bytes()
(out/'SHA256.txt').write_text(hashlib.sha256(package.read_bytes()).hexdigest()+'  '+package.name+'\n')
print('Packaged exact signed native input; all code pages and Info slots verified. Offline signing key stays on owner machine.')
