# PETSGI 0.007 single-file CGI downloads

These are the **generated, self-contained Perl CGI examples** from the 0.007
source tree, published here for convenient community sharing. They contain the
reviewed pure-Perl dependency closure and application assets. A normal Perl
5.16+ CGI host is sufficient; no PETSGI or extra CPAN installation is needed
on the hosting account. The reference tests use Perl 5.38.2.

## Start with a file service

- [Meatloaf file service (GitHub)](meatloaf-files.cgi) — [download source bytes](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/meatloaf-files.cgi) · [Device guide](http://petsgi.org/devices/meatloaf/) · [Technical wiki](https://github.com/oodler577/p5-PETSGI/wiki/Meatloaf)
- [PETdisk MAX file service (GitHub)](petdisk-files.cgi) — [download source bytes](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/petdisk-files.cgi) · [Device guide](http://petsgi.org/devices/petdisk-max/) · [Technical wiki](https://github.com/oodler577/p5-PETSGI/wiki/PETdisk-MAX)

Use the **Raw** button on the individual GitHub file page or the raw links below;
save the file with its .cgi extension. Upload to a Perl CGI-enabled directory,
set permission 755, and open the uploaded URL in a browser for setup and native
LOAD instructions. Keep Unix LF line endings. The two file services require
an approved dedicated directory outside your public document root; edit the
placeholder root near the end of the CGI. Writes are disabled by default.

[Complete deployment instructions](http://petsgi.org/shared-hosting/#examples) ·
[Wiki](https://github.com/oodler577/p5-PETSGI/wiki/Single-File-Examples) ·
[Live examples](http://petsgi.org/)

## All 28 examples

| Platform | Application | GitHub file | Raw CGI |
| --- | --- | --- | --- |
| x16/meatloaf | First X16 CGI | [hello.cgi](hello.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/hello.cgi) |
| x16/meatloaf | Hello World | [x16-hello.cgi](x16-hello.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-hello.cgi) |
| x16/meatloaf | Conference introduction | [x16-conference.cgi](x16-conference.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-conference.cgi) |
| x16/meatloaf | Server status | [x16-status.cgi](x16-status.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-status.cgi) |
| x16/meatloaf | IEC read/write probe | [x16-diagnostics.cgi](x16-diagnostics.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-diagnostics.cgi) |
| vic20/meatloaf | Hello World | [vic20-hello.cgi](vic20-hello.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/vic20-hello.cgi) |
| vic20/meatloaf | Conference introduction | [vic20-conference.cgi](vic20-conference.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/vic20-conference.cgi) |
| vic20/meatloaf | Server status | [vic20-status.cgi](vic20-status.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/vic20-status.cgi) |
| vic20/meatloaf | IEC read/write probe | [vic20-diagnostics.cgi](vic20-diagnostics.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/vic20-diagnostics.cgi) |
| c64/meatloaf | Hello World | [c64-hello.cgi](c64-hello.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64-hello.cgi) |
| c64/meatloaf | Conference introduction | [c64-conference.cgi](c64-conference.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64-conference.cgi) |
| c64/meatloaf | Server status | [c64-status.cgi](c64-status.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64-status.cgi) |
| c64/meatloaf | IEC read/write probe | [c64-diagnostics.cgi](c64-diagnostics.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64-diagnostics.cgi) |
| c64u/meatloaf | Hello World | [c64u-hello.cgi](c64u-hello.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64u-hello.cgi) |
| c64u/meatloaf | Conference introduction | [c64u-conference.cgi](c64u-conference.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64u-conference.cgi) |
| c64u/meatloaf | Server status | [c64u-status.cgi](c64u-status.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64u-status.cgi) |
| c64u/meatloaf | IEC read/write probe | [c64u-diagnostics.cgi](c64u-diagnostics.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c64u-diagnostics.cgi) |
| c128/meatloaf | Hello World | [c128-hello.cgi](c128-hello.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c128-hello.cgi) |
| c128/meatloaf | Conference introduction | [c128-conference.cgi](c128-conference.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c128-conference.cgi) |
| c128/meatloaf | Server status | [c128-status.cgi](c128-status.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c128-status.cgi) |
| c128/meatloaf | IEC read/write probe | [c128-diagnostics.cgi](c128-diagnostics.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/c128-diagnostics.cgi) |
| pet40/petdisk-max | Christmas Pilot and Jingle Bells | [pet-pilot.cgi](pet-pilot.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/pet-pilot.cgi) |
| x16/serialcard | Serialcard Hello World and readings | [x16-serial-hello-world.cgi](x16-serial-hello-world.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-serial-hello-world.cgi) |
| x16/serialcard | Readings | [x16-serial-readings.cgi](x16-serial-readings.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-serial-readings.cgi) |
| x16/serialcard | Conference Talk | [x16-serial-talk.cgi](x16-serial-talk.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-serial-talk.cgi) |
| pet40/petdisk-max | PETdisk MAX PHP-protocol file service | [petdisk-files.cgi](petdisk-files.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/petdisk-files.cgi) |
| meatloaf | Meatloaf PHP-protocol file service | [meatloaf-files.cgi](meatloaf-files.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/meatloaf-files.cgi) |
| x16/serialcard | Christmas music (Jingle Bells and Carol of the Bells) | [x16-serial-music.cgi](x16-serial-music.cgi) | [Raw](https://raw.githubusercontent.com/oodler577/p5-PETSGI/main/standalone/x16-serial-music.cgi) |

## Reproducibility

Generated from the committed [PETSGI-0.003.tar.gz](../releases/PETSGI-0.003.tar.gz)
using the dependency versions and command described in
[STANDALONE-EXAMPLES.md](../docs/STANDALONE-EXAMPLES.md).

```sh
perl tools/pack-examples.pl --output ./standalone
```

Run that command from an extracted source distribution with the build-only
prerequisites installed, not from this repository's generated directory.
The list of exact file checksums is [SHA256SUMS](SHA256SUMS).

These are reproducible release outputs, not the editable application source.
Only the curated examples are supported by the current generator. A general-purpose
single-file application generator is planned but not yet released. The checked-in
downloads are intentionally excluded from the CPAN source kit; the builder and
editable sources remain in that distribution.

The source release archive SHA-256 is `bf615ad82e454c0cc193379dc59c0d6eeb7c9e419dec5b1a5d28140a1d0bf09a`.

Do not use configured production copies as public source downloads, and
never publish your private paths, credentials or live data.
