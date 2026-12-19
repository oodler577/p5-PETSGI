# X16 Meatloaf integration checkpoint

Development starts from PETSGI main c267592, the X16 serial-network
overlay 0.4.0, and launcher 1.0.14. Reference firmware is Meatloaf
1.4.985e6f45, build 20261219.00, commit
985e6f4545fc98289f36b081fef7cc0890d374c8.

Phase 1/2 is server-side protocol preparation. The shipped conference CGI
has already been inspected read-only over HTTP: directory 370 bytes, HELLO.PRG
70 bytes, PCCDEMO.PRG 1292 bytes, both PRGs at $0801 with valid BASIC links.
HEAD reports correct lengths; HTTP Range currently returns the full body.
There has been no actual firmware test.

Verification on Dec 19, 2026:
- Baseline: 1,210 tests across 30 files passed.
- Integration branch: 1,279 tests across 31 files passed.
- Private loopback-only Apache 2.4 CGI vhost: exact 21-byte form POST,
  binary four-byte POST and PUT, path/query/Content-Type/probe header,
  HEAD metadata, 405 and 413, directory listing and $0801 HELLO.PRG,
  refused writes to conference and denied mutation via GET. Test vhost
  and fixture files removed; production Apache and data untouched.
- POD syntax checked, dzil build included the new POD, diagnostic CGI,
  integration checkpoint and protocol test.

The bounded echo.cgi returns raw CGI request observations as JSON.
t/112-meatloaf-http.t exercises actual Perl CGI subprocesses, binary
POST/PUT, request metadata, bounded/truncated payloads, read-only conference
writes, operation/method conflicts and registered resource/action handling.
t/30-meatloaf-binding.t covers the earlier directory and file format.
Developer instructions are installed as PETSGI::Manual::Meatloaf.

## Resume with Extra High reasoning

1. Emulator: separate integration branch from oodler577/x16-emulator
   serial-network 0.4.0; forward-port serial-network-draft/iec-drive.
   Refactor shared IEC line arbitration and independent device state.
   Preserve -iec, -iec-writeback, -iec-trace, -serialcard optional base
   address/port B and -calypsocard. Block incompatible legacy -serial.
   Check 1541 write integrity after remount at 2 and 8 MHz.
2. Implement pinned native Meatloaf behavior (read/write, directory,
   local filesystem, HTTP/S, full HTTP commands, deferred request on read,
   status and body, PETSCII conversion and errors). Propose -meatloaf,
   -meatloaf-device, -meatloaf-root, -meatloaf-url, -meatloaf-readonly,
   and trace. Verify against echo CGI privately before release.
3. Device map: 8 SD/HostFS, 9 1541, 10 Meatloaf defaults; allow
   unique IDs 8–15 and respect autoload. Simultaneous 1541/Meatloaf
   must be tested; only 1541 requires drive ROM and D64. Additional
   firmware slots and network/printer/control devices later.
4. Verify native conference LOAD/listing and compare actual firmware;
   preserve C64 directory compatibility. Test HTTP length/range and
   errors; fix only demonstrated failures.
5. Reuse X16 Form::transfer and screen renderers, replacing the resident
   serialcard transfer for IEC. Implement bounded 254-byte POST and
   validated 4096-byte next-screen PRG with retry and nonce retention.
   No serialcard or SD device 8 dependency. Validate exact PETSCII
   conversion and binary byte delivery. Add separate Meatloaf guestbook
   and santa CGIs. They must use the same SQLite model and same file as
   existing serialcard CGIs (not duplicate, synchronize or initialize
   production data). Test both directions using one private database
   copy per app; verify lost-response retry, stale edits, two Santa
   checks and reset on edit. Verify serialcard/PET/web regressions.
6. Launcher: forward-port the 1.0.13 IEC tab onto current main, add
   TexElec base and second UART controls, independent Calypso selection,
   overlay capabilities, profiles and shared device conflict validation.
   Add Meatloaf configuration, conditional controls, command preview,
   and presets for Conference, Guestbook and Santa.
7. Investigate actual firmware option (-meatloaf-firmware) on a
   separate track: Espressif esp-emu GPIO/timing integration, validate
   official flash ZIP/board, flash/SD state isolation and network I/O.
   Treat it as experimental until tested, independent of native release.
8. Documentation and release: extend the POD and wiki with proven
   native syntax, app-specific examples, client packaging, results,
   limits and deployment. Stage CGI changes with backups and shared
   database-path verification. Run complete tests, distribution
   build/manifest/fresh-install checks, overlay and launcher CI/installer,
   then release/publish per user instructions. Maintainer handles CPAN.

Expected production DB paths on DC VM:
- /var/www/petsgi/santa/good-list.sqlite (PETSGI_SANTA_DB)
- /var/www/petsgi/guestbook/guestbook.sqlite (PETSGI_GUESTBOOK_DB)

Nothing in phase 1/2 requires changes to those files or public services.
