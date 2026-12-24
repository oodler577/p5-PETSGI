# PETSGI 0.006 — optional 1764 list-page cache

[Live C128 guide](https://petsgi.org/c128/meatloaf/) ·
[BASIC 7 guide](C128-BASIC7.md) ·
[Wiki](https://github.com/oodler577/p5-PETSGI/wiki/C128-REU-Cache)

The normal C128 applications retain their two-page BASIC-variable snapshots.
The optional cache is experimental: it can reuse read-only list pages after a
new BASIC LOAD, without a resident machine-language loader, firmware update
or new IEC protocol. It is not a disk, shared cache, runtime, offline database,
or write-back cache. GO64, C64, PET, X16 and other clients are unchanged.

## Explicit opt-in

At native C128 BASIC, use GRAPHIC 0 for 40-column text or GRAPHIC 5 for
80-column VDC. Use the actual Meatloaf unit (8 below; replace with 10 if needed).
Connect or disconnect expansion hardware only with the power off.

    LOAD"HTTP://PETSGI.ORG/CGI-BIN/C128/MEATLOAF/SANTA.CGI/CACHE.PRG",8
    RUN

    LOAD"HTTP://PETSGI.ORG/CGI-BIN/C128/MEATLOAF/GUESTBOOK.CGI/CACHE.PRG",8
    RUN

**Press Y only if REU bank zero $C000–$FFFF (16 KiB) is disposable.**
Existing bytes in this lease are overwritten; no attempt is made to preserve
or restore data in the leased region. The rest of the REU must remain intact.
Any other key proceeds normally, without writing expansion memory. Do not
share that region with another program; do not assume the REU is empty.
Without a repeatable write/readback of the lease header the cache stays off.
If a DMA error is trapped, restart from the ordinary CGI URL without
/CACHE.PRG. Do not attach hardware while powered on.

* UP/DOWN and F (local substring find) work in the current BASIC snapshot.
* N then N crosses the initial two-page snapshot boundary if a third page
  exists. P then P can now use the REU; H increases on actual REU hits,
  not on movement within BASIC RAM. M counts REU misses; E counts
  replacement of a valid header in the same session and generation.
* Return retrieves the authoritative record from the server. B/Return
  from a cache-enabled detail can return to the list from the REU,
  retaining the selected ID when it is present. Detail itself is not cached.
* V on the list shows counters, last measured TI ticks for page store or
  retrieval, valid slot headers (not complete-page validation), and
  both BASIC memory pools. TI is a jiffy count, not wall-clock network
  latency. A hit avoids HTTP but BASIC serialization and validation cost
  time; no general speed-up is claimed.
* R always refreshes the selected page from the server and starts a new
  cache generation/session. A, E, C, W and sign leave the cache session
  and use ordinary authoritative form routes. After a receipt, explicitly
  reopen CACHE.PRG if desired. Q ends the session.
* The first list holds two pages, but a cached-hit view holds one page.
  F does not search the whole REU or the server. Empty or short public
  lists may not have a third page; use the private test fixture for that case.
* A different server/database generation is noticed on a subsequent
  server LOAD. Local hits may be stale meanwhile; R is the freshness
  control. No mutation is ever served by the expansion cache.

## Layout and invariants

The fixed lease is REU bank 0 only: header at $C000 (192 bytes), six
direct-mapped 2,560-byte page slots at $C400, through the end of $FFFF
(the last slot ends at $FFFF). One slot holds a 192-byte header and
up to twelve 192-byte rows, with reserved padding. One slot per page
number modulo six; colliding pages replace the previous slot. Six slots,
not the entire 256 KiB, are intentional so that other expansion users
are not displaced. Use a disposable region, not any claimed allocator.

An origin/application fingerprint, session identifier, data-generation
digest and incoming destination/tag bind a handoff. The receiving program
checks the handoff, overwrites it with an inactive marker, checks readback,
and only then enables caching. Every independent root requires explicit
consent. A handoff is not authentication or encryption. The server
computes the generation within the same SQLite read snapshot as the
rendered pages; normal nonce/receipt/revision rules are untouched.
Each row and header has an eight-digit weighted byte sum; the header
also binds the page's sum of row checksums. Invalid header or row content
is not displayed as a cache hit; fresh server data is requested instead.
The checksum is intended to catch accidental corruption, not adversarial
tampering. No executable code is restored from external memory.

Each transfer is restricted to an owned 192-byte quoted DATA payload in
BASIC program RAM (below $4000, avoiding the BASIC ROM overlay).
Generated rows are precomputed on the server; STASH copies them directly.
A 121-byte 8502 helper in a separate owned REM payload validates ASCII
(no embedded quotes or control bytes), computes the weighted sum, and
restores the DATA scratch before BASIC resumes. BASIC READ sees only
validated non-executable text. The helper is regenerated from reviewed
source in tools/c128-cache-check.asm (no assembler needed at runtime).
SLOW and an expected MMU DMA bank are required. The routine uses STASH
and FETCH only, bank 0 expansion addresses within the lease. No arbitrary
host RAM location, SWAP, expansion probing by writes outside the lease,
or global driver. The normal CGI route never touches expansion memory.

## Read-only inspection

    LOAD"HTTP://PETSGI.ORG/CGI-BIN/C128/MEATLOAF/DIAGNOSTICS.CGI/REUCACHE.PRG",8
    RUN

Confirm Y. It reads the handoff header and six page headers twice into
owned scratch buffers; shows repeatability, header checksum/magic and
inspection ticks. It does not reveal cached data or session identifiers
and does not write the expansion. A valid header is not proof of complete
page integrity, current generation, or physical capacity. REU.PRG is
the earlier four-bank read-only probe; BENCH.PRG measures BASIC memory
and search. See the BASIC 7 guide for exact-size loads.

## Reproduce and report

    prove -lr t
    VICE_ROM_PATH=/path/to/roms python3 tools/test-c128-cache-vice.py /tmp/cache-fixture

Use a fresh directory and synthetic REU image. Stock VICE uses a local
D71 with deliberately *no* page 1/2 reload resource. It proves that N/N
crosses LOAD and P/P returns from expansion; Return/B tests a second LOAD.
The harness also asserts that all bytes outside the lease remain
identical after VICE exits, and that declining consent preserves the
whole image. There is no Meatloaf firmware change or public database write.
HTTP range reassembly is validated separately; only physical hardware
can establish the real S3/1764 result.

In both native 40 and 80 columns: try the ordinary and optional roots,
decline first; test without REU; power off and attach a known disposable
1764 region; enable and test N N P P, Return/B, V, R, F, and a fictional
write if desired. Try REU.PRG and REUCACHE.PRG. Report each screen and
ticks, and compare the time to ordinary LOADs. Use C64 CGI paths in GO64
and verify the public guestbook records the profile C64 / Meatloaf
rather than native C128. Include exact LOAD command, IEC unit, firmware
version, display and any error line. If a disk drive is attached it must
have a distinct unit number.


## Stock VICE 3.7.1 evidence (2026-12-24)

All four enabled cases used the same private 30-record Santa / 20-entry
Guestbook fixture and crossed two real BASIC LOADs. A third-page load
followed by P/P and detail Back returned the expected data, with 3 hits,
1 miss, 0 replacements and 3 valid slot headers. No page 1/2 files existed.
Every byte outside the lease was unchanged after exit. Declining with
an attached synthetic 1764 preserved the entire image; both apps and
displays also reached page 3 without REU.

| Application | 40 col hit TI ticks | 80 col hit TI ticks |
| --- | ---: | ---: |
| Santa (12 rows) | 1,677 | 1,677 |
| Guestbook (8 rows) | 1,161 | 1,160 |

The initial all-BASIC Santa hit took 13,430 ticks. The final implementation
precomputes immutable row DATA and uses the 8502 helper; this substantially
reduces local overhead but may still be slower than a physical network
LOAD. A direct DMA attempt above $4000 exposed the C128 BASIC ROM overlay
in VICE; all transfer buffers are now asserted below that boundary.
This was fixed in PETSGI, not firmware. The read-only inspector then
reopened each saved image in a separate VICE instance, reported three
valid headers and left the complete 256 KiB byte-for-byte identical.
The fixture runner has a dedicated uppercase inspector disk entry
to avoid VICE autostart case mismatch.

Perl release tests: 43 files, 3,431 assertions with optional SQLite
installed; Dist::Zilla with all 28 packed CGI examples: 43 files,
3,458 assertions. Build PETSGI-0.006.tar.gz. No CPAN upload performed.
Evidence on DC VM: /root/petsgi-checkpoints/c128-006-release-*,
c128-006-fast-* and /tmp/petsgi-006/. Physical tests remain pending.

### Regression and deployment

The integrated fixture (GUEST-40-reu) passed cache and inspector in
one run. The standalone inspector also passed both applications in both
displays with entire image equality after inspection. The earlier 0.005
stock VICE form/benchmark harness passed all ten native cases: Santa,
Guestbook, BENCH, EDIT and CHECK in each display. The IEC harness passed
all nine C64/native C128 form and S257/S16384 transfer-probe cases.
All database and REU writes in these fixtures were isolated locally.

The public reference deployment at petsgi.org was backed up and
Apache configtest passed. Existing Meatloaf host HTTP-read replay
reassembled 12 PRGs byte-for-byte, including both CACHE.PRG roots
(Santa 12,187 bytes, Guestbook 8,111), both C_LIST handoff routes,
two normal C128 roots, BENCH, REU, REUCACHE, two ordinary C64 roots
and X16 Hello. PETdisk MAX's separate PCCDEMO length/range request
returned 1,327 bytes and the first 512-byte chunk at $0401.
Browser pages worked over HTTP and HTTPS; the standalone C128
diagnostics download matched the generated copy byte-for-byte.
This verifies HTTP and stock VICE separately, not operation of a
physical S3. No Meatloaf firmware or protocol modification was made.
