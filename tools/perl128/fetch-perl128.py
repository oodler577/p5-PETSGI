#!/usr/bin/env python3
"""Stage official Perl128 v0.02 and flat IEC resources. Python 3 standard library."""
import argparse
import hashlib
import io
from pathlib import Path
import urllib.request
import zipfile

BASE = 'https://github.com/oodler577/perl128/releases/download/v0.02/'
# SHA-256 of the *external* upstream SHA256SUMS asset as published by GitHub.
MANIFEST = '5932b3866da3044ced91426a45db9064a2f958fc7012ca4d83080cd2ccfc9758'
ZIP = 'perl128-0.02.zip'
PROGRAMS = ('PERL128.PRG', 'PERLDOC.PRG', 'PROVE.PRG')
IMAGES = ('perl128.d71', 'perl128.d81')


def download(name, expected):
    with urllib.request.urlopen(BASE + name, timeout=60) as handle:
        content = handle.read(2 * 1024 * 1024)
    if hashlib.sha256(content).hexdigest() != expected:
        raise ValueError('Upstream digest mismatch for ' + name)
    return content


def fetch(out):
    checksums = download('SHA256SUMS', MANIFEST)
    hashes = {name: sha for sha, name in (line.split() for line in checksums.decode('ascii').splitlines())}
    data = {ZIP: download(ZIP, hashes[ZIP]), 'perl128-SHA256SUMS': checksums}
    with zipfile.ZipFile(io.BytesIO(data[ZIP])) as z:
        for name in PROGRAMS + IMAGES:
            data[name] = z.read(name)
            if hashlib.sha256(data[name]).hexdigest() != hashes[name]:
                raise ValueError('Bundled file differs from official asset: ' + name)
        data['perl128-LICENSE.md'] = z.read('LICENSE.md')
        for path in z.namelist():
            if (path in ('demo.pl', 'tests/long.pl', 'tests/bad.pl') or
                    path.startswith('pod/') and path.endswith('.pod') or
                    path.startswith('tests/tap/') and path.endswith('.t') or
                    path.startswith('LICENSES/') and path.endswith('.txt')):
                name = Path(path).name
                if name in data:
                    raise ValueError('Duplicate download name: ' + name)
                data[name] = z.read(path)
    data['PERLDOC128.PRG'] = data['PERLDOC.PRG']
    data['PROVE128.PRG'] = data['PROVE.PRG']
    out.mkdir(parents=True, exist_ok=True)
    for name, content in data.items():
        (out / name).write_bytes(content)
    print('Staged %d verified Perl128 files in %s' % (len(data), out))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='fresh staging directory')
    fetch(parser.parse_args().output)
