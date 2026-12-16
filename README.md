# PETSGI

PETSGI serves executable BASIC pages from an ordinary Perl CGI. The working demo
uses the Commander X16 emulator with an R49 ROM, the serial-network overlay, and
the x16net driver. Press Enter in the loader to open the demo. The server supplies
the menu, clock, and two short readings.

- [Quick start and project wiki](https://github.com/oodler577/p5-PETSGI/wiki)
- [X16 loader and build](client/x16/serialcard/README.md)
- [CGI and example pages](cgi-bin/x16/serialcard/hello-world.cgi)

In a Git checkout, install the prerequisites in `cpanfile` and run `make test`.
In an unpacked CPAN distribution, use `perl Makefile.PL` and `make test`.
The installed manuals are `PETSGI::Manual::Keywords`,
`PETSGI::Manual::Cookbook`, and `PETSGI::Manual::Deployment`.

Release maintainers can run `make prepare` after installing Dist::Zilla and
the author dependencies reported by `dzil authordeps --missing`. The target
tests, builds and stages the archive under `releases/`.

The X16 loader has its own Makefile. The Perl suite also exercises the inherited
PETdisk MAX and Meatloaf bindings with protocol fixtures.

Inline Perl and text files produce the same page description. The X16 renderer
owns the BASIC load address, text encoding, and navigation calls. The CGI adapter
uses CGI::Tiny and Dispatch::Fu to select a page and send the bytes.

The [original PETSGI prototype](https://github.com/retrodores/PETSGI) provided
the BASIC writer, PETdisk MAX protocol work, and semantic page design. The redux
snapshot supplied request and resource classes, CGI adapters, the Meatloaf
binding, and tests. The project wiki describes the supported profiles.
The X16 loader uses [x16net](https://github.com/retrodores/x16net).

### Conference presentation on the X16

The [text-only conference talk](docs/TALK.md) demonstrates a reusable
reader deck, with previous/next, highlighted contents and quit. Launch
[PETSGI-TALK.zip](http://89.40.31.51/downloads/PETSGI-TALK.zip) with the
R49 serialcard emulator overlay. The editable JSON contains all 29
slides, including code examples. See [AGENTS.md](AGENTS.md) and
PETSGI::Manual::AgenticDevelopment for the human-directed, agent-assisted
workflow, example selection, verification and shared-hosting deployment.


### Christmas guestbook

[PETSGI-GUESTBOOK.zip](http://89.40.31.51/downloads/PETSGI-GUESTBOOK.zip):
a native X16 greeting book with pagination, cursor highlighting and a
SQLite-backed POST form. See [deployment and limits](docs/GUESTBOOK.md).

### Licensing of CGI entry points

Every distributed .cgi script in cgi-bin/ and examples/ is separately
licensed under MIT (full notice in each file) for convenient application
reuse. The PETSGI Perl distribution retains its Perl_5 license; original
third-party programs, music, and assets retain their own licenses.
