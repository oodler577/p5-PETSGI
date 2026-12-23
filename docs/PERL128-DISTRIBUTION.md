# Perl128 software distribution

Public endpoint: http://petsgi.org/perl128.cgi. Native C128 BASIC loads a
menu (40 and 80 columns); a browser receives an HTML download catalog.
The endpoint is read-only and static within a deployment. Perl128 is an
independent native interpreter and needs no PETSGI runtime. No general
PETSGI binding or Meatloaf firmware behavior is changed.

## Upstream provenance

* Perl128 [v0.02](https://github.com/oodler577/perl128/releases/tag/v0.02),
  [wiki](https://github.com/oodler577/perl128/wiki), Artistic-1.0-Perl OR
  GPL-1.0-or-later; cc65 notices retained.
* p8vi [v0.7.0](https://github.com/p8ug/p8vi/releases/tag/v0.7.0),
  [source](https://github.com/p8ug/p8vi), 0BSD. The two C128 PRGs, optional
  OSCII font and documentation come directly from its published ZIP.
* Original images and archive are byte-exact. Kit images add the two
  editors and font using c1541, retaining the canonical chainloader
  names PERL128.PRG, PERLDOC.PRG and PROVE.PRG. The aliases returned by
  the CGI are identical bytes. No ROMs are distributed.

## Reproduce on the DC VM

From the PETSGI source checkout, with existing PETSGI dependencies,
Python 3, c1541 and network access to GitHub:

```sh
python3 tools/perl128/prepare.py /tmp/perl128-assets
perl tools/build-web.pl
prove -lr t
sudo tools/perl128/deploy.sh /tmp/perl128-assets
python3 tools/perl128/verify.py /tmp/perl128-assets
```

Choose a fresh output directory. Both release archives are verified
against pinned upstream digests before extraction. The build verifies
the original PRG and images against upstream SHA256SUMS, checks every
file extracted from each enhanced disk, and emits a download manifest.
The deployment creates a new root-owned release directory outside
the document root, atomically changes the current symlink, installs the
CGI and regenerates the existing site pages. The reference Apache
vhost adds a scoped case-insensitive ScriptAliasMatch so uppercase
Commodore BASIC paths work. It does not alter the other CGI routes.
The release's SHA256SUMS is also available through the CGI. Verify all
GETs, HEADs and byte ranges against the immutable build.

## C128 use

```basic
LOAD"HTTP://PETSGI.ORG/PERL128.CGI",8
RUN
```

Use device 8 or the actual Meatloaf unit. Individual machine-code PRGs
are loaded with the absolute address flag, for example:

```basic
LOAD"HTTP://PETSGI.ORG/PERL128.CGI/PERL128.PRG",8,1
RUN
```

Use a writable local copy of kit.d71 (1571) or kit.d81 (1581) for the
complete environment. Mount it on drive 8, LOAD"*",8,1 then RUN at
BASIC. Leave the image mounted for perldoc/prove chainloading.
Load the editor from a writable copy, create a file with
:e hello.pl, :set ascii, :set lf, i, type code, ESC, :w and :q.
At the Perl128 prompt type perl hello.pl. The source is ASCII SEQ,
with no load address or BOM, at most 8191 bytes. Save and quit p8vi
before running Perl128. The HTML catalog provides all exact filenames.

## Meatloaf shortcodes

Proposed mappings are managed by the upstream shortcode service. Use
`python3 tools/perl128/check-shortcodes.py` after registering them.
Append `--publish` to update the live CGI HTML catalog with the verified
shortcodes.
Publish only aliases that resolve to the correct URL and exact bytes;
do not claim physical board compatibility from HTTP tests.

## Verification on the DC VM (2026-12-23)

* Official Perl128 asset and p8vi ZIP hashes verified; original images
  extracted and compared byte-for-byte. Enhanced images extracted and
  compared including the two editor builds and OSCII font.
* Public HTTP verifier checked 44 downloads, full body hashes, HEAD,
  range boundaries, browser/native negotiation, and rejected writes.
* Host-side replay of Meatloaf's HTTP client read routine (firmware
  source 16aad445) reconstructed all menu/interpreter/tool/editor PRGs
  byte-for-byte over the live CGI and verified disk-image sector probes.
  This does not simulate an entire ESP32 board or physical IEC bus.
* Stock VICE x128 3.7.1 tested the downloaded menu in native VIC and
  VDC modes: navigation, help, editor instructions, device selection,
  and return to BASIC. A temporary disk-only version of the menu also
  verified BASIC LOAD transferring to the native interpreter. The
  upstream Perl128 tool suite ran using the
  two publicly downloaded kit images and verified native chainloading,
  POD/TAP, source drive selection, standalone tools, and both displays.
* In stock VICE p8vi's upstream C128 and C128x binaries saved ASCII
  SEQ with LF in 40 and 80 columns. Perl128 ran the saved program.
* Public shortcodes were still unregistered when checked; publish
  only those that pass the checker. Physical Meatloaf tests remain
  outstanding.
