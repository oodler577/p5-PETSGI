# PETSGI 0.002 post-conference handoff

The release stabilizes the demonstrated X16 serialcard and PET 4032 PETdisk MAX profiles, including the PET writable Santa proof of concept. Do not promise support for untested IEC configurations. X16 Meatloaf now supports native R49 emulator conference browsing, Santa and Guestbook over HTTP/IEC; physical firmware and hardware are not yet verified.

## Source and release checklist

- Read AGENTS.md, ARCHITECTURE.md, BINDINGS.md and the deployment manual before editing framework code.
- Run `prove -lr t` with optional SQLite modules installed; also test without SQLite to keep the base installation usable.
- `perl tools/build-web.pl` regenerates the reference portal; edit the catalog/template, not just the generated pages.
- `dzil test` and `dzil build` build the CPAN candidate. Inspect MANIFEST and the archive before any PAUSE upload. Test from a fresh extraction with `perl Makefile.PL && make test`.
- Include all shipped CGI entry points, their MIT notices, source assets, the complete curated docs, dist.ini, cpanfile, MANIFEST.SKIP, client sources, portal HTML/template/assets and relevant tests.
- Do not ship live SQLite data, secrets, caches, virtual SD cards, proprietary third-party binaries or user-specific Wi-Fi settings.

## Reference hosting

`/var/www/petsgi/html` is the public document root and `/var/www/petsgi/cgi-bin` is the CGI directory. Its sibling `lib` and `server` contain code and app assets. `santa/good-list.sqlite`, `guestbook/guestbook.sqlite`, and `petdisk-files` remain private. Never initialize or reseed the live data to test a release. Set optional DB/root environment variables for copies. Preserve the existing download files and legacy flat CGI endpoints; the shipped native hierarchical CGIs are the maintained entry points. The wiki and the site application catalog should reflect the same supported profiles.

## Next release

After the upload-only starter walkthrough, evaluate a generalized shared-hosting deployment tool, with a dry-run plan, configurable home/document/CGI roots, Perl interpreter detection, dependency checks, safe non-overwrite defaults for data, generated per-host guides, and smoke checks. Add future machine/interface catalog entries only after repeatable native tests. Keep physical PETdisk MAX writes marked unverified. The CPAN maintainer chooses when to upload this release.

The additional PET Guestbook uses the shared X16 model, a native input editor,
sequential firmware PUT and a receipt PRG. Include its client sources,
CFG, launcher, live navigation and optional emulator proof. Its complete Windows runtime ZIP is deployed separately from the CPAN archive. Use tools/make-pet-guestbook-zip.py with the pinned upstream release archive. The 0.002 candidate remains
unpublished pending the maintainer's CPAN upload.

## X16 Meatloaf integration

The native Meatloaf device in the R49 serial-network overlay 0.5.0
supports the tested HTTP/IEC subset of the pinned firmware. It is not an
ESP32 firmware runtime. Both new form CGIs use the existing Santa and
Guestbook SQLite paths and model classes. Unit 10 at 8 MHz and unit 8 at
2 MHz were tested with private database copies; never use production data
for mutation or retry tests. The portable client stages a bounded, validated
next-screen PRG in RAM bank 1 without requiring the serialcard or SD.
See PETSGI::Manual::Meatloaf and docs/MEATLOAF-INTEGRATION.md.

Both the source suite and fresh extracted distribution passed 1,358 tests
across 32 files. The reference server serves the new CGIs, portal and BASIC
bootstraps. Actual firmware runtime, physical-hardware tests, and reliable
ROM-backed 1541 writeback above 2 MHz remain future work. CPAN publication is
still the maintainer's decision.


## Shared-hosting first run (phases 1–3)

- Reference domain: http://petsgi.org/; IP access preserved. HTTP only.
- Upload-only guide: http://petsgi.org/shared-hosting/. Standalone CGI:
  http://petsgi.org/cgi-bin/starter/hello.cgi?setup=1. ZIP:
  http://petsgi.org/downloads/PETSGI-HELLO-CGI.zip.
- Build from examples/hello.cgi with tools/pack-hello.pl --output /path/hello.cgi
  using the reviewed versions in docs/SHARED-HOSTING.md; do not bundle all
  installed modules or XS indiscriminately. Preserve STARTER-LICENSES.md.
- Test the packed output with PETSGI_TEST_PACKED=/absolute/path/hello.cgi
  prove -l t/115-standalone-hello.t and tools/check-hosting.pl against the
  deployed HTTP URL. The browser checker was also exercised using its actual
  JavaScript and live GET/HEAD requests; R49 native Meatloaf device 10 ran the
  live CGI and displayed the expected greeting.
- The Apache site explicitly sets PETSGI_DEMO_SHORTCODES=1 and each native
  Meatloaf form endpoint's canonical URL and existing private database path.
  Do not use these demo values on another host. The source tree and CPAN
  distribution provide the builder and editable example; the generated ZIP
  is a separate reference download.
- Pause for the account owner's shared-hosting walkthrough. Do not configure
  HTTPS, force redirects, advance the HTML subset, or publish to CPAN yet.


## 0.003 numbered BASIC source

Use BASIC::Program->lines with a single-quoted heredoc (available in
0.003). It accepts LF/CRLF and validates records atomically; ordinary line
insertion and dialect limitations remain unchanged. Dynamic templates use
sprintf and trusted arguments. Converted the consecutive call sites and
captured pre-refactor golden SHA-256 fingerprints across PET, IEC, X16
serial/Meatloaf and the countdown generator. See t/116 and t/117.
The release version is prepared but CPAN upload remains the maintainer's
decision.

## 0.003 curated standalone examples

The source kit includes web/standalone-examples.json, tools/pack-examples.pl,
all driver and embedded text sources, licensing notices and t/118. Build
on a standard Perl with reviewed versions listed in STANDALONE-EXAMPLES.md.
Publish only unconfigured build outputs as static attachment downloads;
do not expose the installed CGI source. Reference runtime copies live under
/cgi-bin/standalone; only the two file services need a dedicated approved
file root. The generic packager remains planned, not released. Author
independently verified HTTPS X16 LOAD/RUN at x16files.com/cgi-bin/hello.cgi.
