#!/usr/bin/env python3
"""Build the immutable Perl128 software distribution from pinned upstream releases."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile
from html import escape
from urllib.parse import quote

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
PERL_FILES = ('PERL128.PRG', 'PERLDOC.PRG', 'PROVE.PRG', 'PERLDOC128.PRG', 'PROVE128.PRG')
EDITOR_FILES = ('p8vi-c128.prg', 'p8vi-c128x.prg', 'oscii.fnt')
BASE = '/perl128.cgi'
def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def prepare(out, p8vi_archive):
    out.mkdir(parents=True, exist_ok=False)
    subprocess.run([sys.executable, str(HERE/'fetch-perl128.py'), str(out)], check=True)
    with tempfile.TemporaryDirectory() as d:
        e = Path(d)
        cmd = [sys.executable, str(HERE/'fetch-p8vi.py'), str(e)]
        if p8vi_archive: cmd += ['--archive', str(p8vi_archive)]
        subprocess.run(cmd, check=True)
        for name in EDITOR_FILES:
            shutil.copyfile(e/name, out/name)
        shutil.copyfile(e/'LICENSE', out/'p8vi-LICENSE.txt')
        shutil.copyfile(e/'QUICKSTART.md', out/'p8vi-QUICKSTART.md')
    with (out/'MENU.PRG').open('wb') as f:
        subprocess.run(['perl', str(REPO/'server/c128/perl128/menu.pl')], stdout=f, check=True)
    for ext in ('d71', 'd81'):
        image = out/f'kit.{ext}'
        shutil.copyfile(out/f'perl128.{ext}', image)
        cmd = ['c1541', str(image)]
        for name in EDITOR_FILES:
            cmd += ['-write', str(out/name), name+',p']
        subprocess.run(cmd+['-list'], check=True)
        with tempfile.TemporaryDirectory() as d:
            # c1541 -extract converts PETSCII names to host names. Verify
            # by name and bytes, including all original files and editor assets.
            subprocess.run(['c1541', str(image), '-extract'], cwd=d, check=True, stdout=subprocess.DEVNULL)
            entries = {p.name.lower(): p for p in Path(d).iterdir()}
            expected = (*PERL_FILES[:3], *EDITOR_FILES, 'demo.pl', 'perl128.pod', 'perlfunc.pod', *sorted(p.name for p in out.glob('*.t')))
            for name in expected:
                p = entries.get(name.lower())
                if not p or digest(p) != digest(out/name):
                    raise ValueError(f'{image}: missing or changed {name}')
    # Original ZIP already includes complete source and upstream notices.
    # Add a convenience bundle with the two enhanced images and all flat files.
    with zipfile.ZipFile(out/'perl128-kit.zip', 'w', zipfile.ZIP_DEFLATED) as z:
        for p in sorted(out.iterdir()):
            if p.name != 'perl128-kit.zip':
                info = zipfile.ZipInfo(p.name, date_time=(2026,12,22,0,0,0))
                info.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(info, p.read_bytes())
    files = sorted(p for p in out.iterdir() if p.is_file())
    (out/'SHA256SUMS').write_text(''.join(f'{digest(p)}  {p.name}\n' for p in files), encoding='ascii')
    manifest = {p.name.upper(): {'name':p.name,'size':p.stat().st_size,'sha256':digest(p)} for p in [*files,out/'SHA256SUMS']}
    (out/'manifest.json').write_text(json.dumps(manifest, indent=2, sort_keys=True)+'\n')
    (out/'index.html').write_text(render(manifest), encoding='utf-8')
    print(f'Prepared {len(manifest)} verified downloads at {out}')

def link(name, label=None):
    return '<a href="'+BASE+'/'+quote(name)+'">'+escape(label or name)+'</a>'

def render(manifest):
    groups = [
        ('Native programs', ['MENU.PRG', *PERL_FILES, *EDITOR_FILES]),
        ('Disk images and complete bundles', ['kit.d71','kit.d81','perl128.d71','perl128.d81','perl128-kit.zip','perl128-0.02.zip']),
        ('POD, examples and TAP tests', ['perl128.pod','perlfunc.pod','demo.pl','long.pl','bad.pl', *sorted(v['name'] for v in manifest.values() if v['name'].endswith('.t'))]),
        ('Checksums, licenses and editor documentation', ['SHA256SUMS','perl128-SHA256SUMS','perl128-LICENSE.md','Artistic-1.0-Perl.txt','GPL-1.0-or-later.txt','cc65.txt','p8vi-LICENSE.txt','p8vi-QUICKSTART.md']),
    ]
    desc={'PERLDOC128.PRG':'Alias of PERLDOC.PRG', 'PROVE128.PRG':'Alias of PROVE.PRG', 'kit.d71':'Complete editable kit for 1571', 'kit.d81':'Complete editable kit for 1581', 'perl128-kit.zip':'Both kit disks, original release ZIP, all files and notices', 'perl128-0.02.zip':'Unmodified official release archive', 'oscii.fnt':'Optional OSCII font for C128x. Keep this name.', 'p8vi-c128.prg':'Native editor, about 11 KB text capacity', 'p8vi-c128x.prg':'Native editor, about 60 KB bank-1 text capacity'}
    rows=[]
    for title,names in groups:
        rows.append('<h2>'+escape(title)+'</h2><div class="table-wrap"><table><thead><tr><th>Download</th><th>Bytes</th><th>SHA-256</th></tr></thead><tbody>')
        for name in names:
            v=manifest[name.upper()]
            rows.append('<tr><td>'+link(name)+('<br><small>'+escape(desc[name])+'</small>' if name in desc else '')+'</td><td>'+str(v['size'])+'</td><td><code>'+v['sha256']+'</code></td></tr>')
        rows.append('</tbody></table></div>')
    body = '''<p class="kicker">Commodore 128 · Native software distribution</p>
<h1>Perl128 0.02</h1>
<p class="lede">A native, bounded Perl 5 subset interpreter with offline POD and TAP tools. This distribution also includes p8vi 0.7.0 for writing Perl on the C128. PETSGI serves the software; Perl128 runs locally and needs no PETSGI runtime.</p>
<div class="actions"><a class="button" href="/perl128.cgi/kit.d81">Complete 1581 kit (D81)</a><a class="button secondary" href="/perl128.cgi/kit.d71">Complete 1571 kit (D71)</a><a href="/perl128.cgi/perl128-kit.zip">Complete ZIP</a></div>
<p><a href="https://github.com/oodler577/perl128/releases/tag/v0.02">Official Perl128 0.02 release</a> · <a href="https://github.com/oodler577/perl128/wiki">Perl128 wiki</a> · <a href="https://github.com/p8ug/p8vi/releases/tag/v0.7.0">Official p8vi 0.7.0 release</a> · <a href="https://github.com/p8ug/p8vi">p8vi source</a></p>
<h2>Load directly using Meatloaf</h2><p>Start in native C128 mode (40 or 80 columns). Use the configured Meatloaf unit in place of 8.</p>
<pre>LOAD"HTTP://PETSGI.ORG/PERL128.CGI",8
RUN</pre><p>The menu offers the interpreter, both utilities, both editors, installation and editing instructions. A direct load of one PRG does not install the other files.</p>
<pre>LOAD"HTTP://PETSGI.ORG/PERL128.CGI/PERL128.PRG",8,1
RUN</pre><p>At the Perl128 prompt, for a standalone quick test enter <code>perl -e 'print 42;'</code>. Direct tool loads use the individual URLs below and the same <code>,8,1</code> and <code>RUN</code>.</p>
<!-- VERIFIED_SHORTCODES -->
<h2>Install a complete working environment</h2><p>Download a kit image above and copy it to a writable local disk, or mount a writable copy on Meatloaf's local storage or in stock VICE x128. Choose D71 for 1571 or D81 for 1581. Keep the entire disk mounted. With the fresh disk on unit 8, enter:</p>
<pre>LOAD"*",8,1
RUN</pre><p>At the <code>perl128&gt;</code> prompt:</p>
<pre>perl demo.pl Brett
perldoc -f print
prove -v basic.t
screen 80
screen 40</pre><p>Use <code>device 9</code> to select another source drive, or an explicit filename like <code>9:demo.pl</code>. The original boot drive must continue to provide canonical PERL128.PRG, PERLDOC.PRG and PROVE.PRG. The aliases are identical download bytes. Do not rename the files on the working disk. For VICE use native x128 and choose drive type 1571 or 1581, attach the corresponding image, then use the same BASIC commands. Only basic.t, args.t and version.t are positive TAP examples; other fixtures exercise failures.</p>
<p>Meatloaf's upstream firmware supports nested remote image paths. For read-only experiments, try <code>LOAD"HTTP://PETSGI.ORG/PERL128.CGI/KIT.D81/*",8,1</code>. To keep tool chaining reliable, mount the entire image using Meatloaf's image selector and boot with <code>LOAD"*",8,1</code>. The remote repository is read-only and physical Meatloaf behavior is still subject to testing.</p>
<h2>Write ASCII Perl source with p8vi</h2><p>Use a writable kit disk. Exit Perl128 with <code>quit</code> before loading the editor. In the default BASIC character set, type:</p>
<pre>LOAD"P8VI-C128X.PRG",8,1
RUN</pre><p>Use P8VI-C128.PRG for the smaller editor. The 40/80 DISPLAY key selects the output. Keep oscii.fnt on the disk for C128x. Press ESC, then type each colon command in lowercase and press RETURN:</p>
<pre>:e hello.pl
:set ascii
:set lf</pre><p>Press <kbd>i</kbd>, type <code>print 42;</code> and a newline, then press ESC. Save and quit:</p>
<pre>:w
:q</pre><p>Both editors save ASCII SEQ files with the above settings. New files otherwise default to PETSCII/CR. Perl128 accepts ASCII source up to 8,191 bytes, no PRG header or BOM. Keep room for p8vi.tmp. Save before loading Perl128 because both can use bank 1. Boot the kit again with LOAD"*",8,1 and RUN, then type <code>perl hello.pl</code> at the prompt.</p>
<h2>Licenses and versions</h2><p>Perl128 0.02 is licensed under Artistic-1.0-Perl OR GPL-1.0-or-later; linked cc65 components retain their notices. p8vi 0.7.0 is 0BSD, copyright Andrew Gillham, 2026. The kit images add unmodified p8vi PRGs and font to copies of the official images. No ROMs are included. Full notices and checksums are below. The upstream source and documentation are linked above.</p>''' + ''.join(rows)
    return '<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Perl128 0.02 | PETSGI</title><link rel="stylesheet" href="/assets/petsgi.css"></head><body><header class="site"><a class="wordmark" href="/">PETSGI</a><nav><a href="/#applications">Applications</a><a href="/c128/meatloaf/">C128</a><a href="/devices/meatloaf/">Meatloaf</a><a href="https://github.com/oodler577/perl128/wiki">Perl128 wiki</a></nav></header><main>'+body+'</main><footer>Powered by Perl PETSGI · Independent native Perl128 distribution</footer></body></html>\n'

if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('output', type=Path)
    p.add_argument('--p8vi-archive', type=Path)
    a = p.parse_args()
    prepare(a.output.resolve(), a.p8vi_archive)
