from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import hashlib
import json
import plistlib
import struct

root = Path(__file__).resolve().parent
applications = list((root / '.theos/_').rglob('FFVN-MON.app'))
applications = [app for app in applications if (app / 'FFVN-MON').is_file()]
if not applications:
    raise SystemExit('Built application FFVN-MON.app not found')
app = max(applications, key=lambda item: (item / 'FFVN-MON').stat().st_mtime_ns)
binary = (app / 'FFVN-MON').read_bytes()
assert struct.unpack_from('<II', binary) == (0xfeedfacf, 0x100000c)
info = plistlib.loads((app / 'Info.plist').read_bytes())
assert info['CFBundleExecutable'] == 'FFVN-MON'
for symbol in (b'jbdInitPPLRW', b'proc_find', b'proc_task', b'kread_ptr', b'kread64', b'vreadbuf'):
    assert symbol in binary, symbol
output = root / 'packages'
output.mkdir(exist_ok=True)
package = output / 'Lemonade-FFVN-1.135.1-NoKey.tipa'
if package.exists():
    package.unlink()
with ZipFile(package, 'x', ZIP_DEFLATED) as archive:
    for path in sorted(app.rglob('*')):
        if path.is_file():
            archive.write(path, 'Payload/FFVN-MON.app/' + path.relative_to(app).as_posix())
with ZipFile(package) as archive:
    assert archive.testzip() is None
    assert archive.read('Payload/FFVN-MON.app/FFVN-MON') == binary
report = dict(sha256=hashlib.sha256(package.read_bytes()).hexdigest(),
              size=len(package.read_bytes()),
              binarySize=len(binary),
              backend='libjailbreak proc_find/proc_task/vreadbuf',
              game='Free Fire VN 1.135.1 build 2019121493',
              unityUuid='0f7b5739-9aa6-3200-a43a-28e92b19b104',
              deviceVerified=False)
(output / 'verification.json').write_text(json.dumps(report, indent=2))
print(json.dumps(report, indent=2))
