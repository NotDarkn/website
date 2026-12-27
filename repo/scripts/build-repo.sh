#!/usr/bin/env bash
set -euo pipefail
set -- packages/*.deb
test "$#" = 1
test "$(dpkg-deb -f "$1" Package)" = com.darkn.promotionlock120
test "$(dpkg-deb -f "$1" Architecture)" = iphoneos-arm64
mkdir _site
cp depiction.json _site/
mkdir _site/debs
cp "$1" _site/debs/
cp -r assets _site/
convert_cmd=convert
if command -v magick >/dev/null; then convert_cmd=magick; fi
if command -v "$convert_cmd" >/dev/null; then
  for i in 1 2 3; do suffix="@${i}x"; if [ "$i" = 1 ]; then suffix=""; fi
    "$convert_cmd" assets/repo-icon.png -strip -resize "$((32*i))x$((32*i))" "_site/CydiaIcon$suffix.png"
  done
else
  cp assets/repo-icon.png _site/CydiaIcon.png
fi
cd _site
dpkg-scanpackages debs /dev/null > Packages
sed -i -E '/^(SileoDepiction|Icon):/Id' Packages
sed -i '/^Package: /a SileoDepiction: https://darkn.pages.dev/repo/depiction.json\nIcon: https://darkn.pages.dev/repo/assets/icon.png' Packages
gzip -9nc Packages > Packages.gz
bzip2 -9c Packages > Packages.bz2
xz -9c Packages > Packages.xz
python3 - <<'PY'
from pathlib import Path
import hashlib,json,email.utils
p=Path('Packages').read_text()
for key in ['Filename','SHA256']:
    assert p.count('\n'+key+': ')==1
field=lambda k:p.split('\n'+k+': ')[1].splitlines()[0]
assert hashlib.sha256(Path(field('Filename')).read_bytes()).hexdigest()==field('SHA256')
for view in json.loads(Path('depiction.json').read_text())['tabs'][0]['views']:
    for shot in view.get('screenshots',[]):
        assert Path(shot['url'].split('/repo/')[1]).is_file()
lines=['Origin: Darkn','Label: Darkn','Suite: stable','Codename: stable','Architectures: iphoneos-arm64','Components: main','Description: ProMotionLock120 by Darkn','Date: '+email.utils.formatdate(usegmt=True)]
for algo in ('MD5Sum','SHA256','SHA512'):
    lines.append(algo+':')
    for f in sorted(Path('.').glob('Packages*')):
        data=f.read_bytes()
        h=hashlib.new('md5' if algo=='MD5Sum' else algo.lower(),data)
        lines.append(f' {h.hexdigest()} {len(data)} {f.name}')
Path('Release').write_text('\n'.join(lines)+'\n')
PY

# Store generated files in their source directories after hashing the flat index.
mkdir packages
mv Packages* packages/
mv CydiaIcon*.png assets/
