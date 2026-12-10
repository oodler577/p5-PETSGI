# PETSGI

**PETSGI (PET Server Gateway Interface)** is a small, CGI-first Perl framework
for serving native applications to vintage Commodore computers.

The first supported paths are deliberately concrete:

| Computer | Device/transport | PETSGI binding | Target |
|---|---|---|---|
| Commodore PET 4032 | PETdisk MAX | `PETSGI::Binding::PETdiskMax` | `PETSGI::Target::PET40` |
| Commodore 64 | Meatloaf | `PETSGI::Binding::Meatloaf` | `PETSGI::Target::C64` |

These are **different devices with different wire behavior**. They share the
PETSGI application model; they do not share an implementation of their device
protocols.

## Why

The immediate goal is intentionally practical: replace the simple PHP endpoints
used by PETdisk MAX and Meatloaf with Perl CGI programs that can still list
directories and load ordinary programs.

Once that compatibility layer works, the same endpoint can expose virtual files
and dynamically generated executable PRGs. A server response can therefore be
not only data, but the next executable state of an application.

## Runtime shape

```text
Commodore disk/file operations
        |
PETdisk MAX or Meatloaf
        |
HTTP request
        |
CGI::Tiny
        |
device-specific PETSGI binding
        |
normalized PETSGI::Request
        |
Dispatch::Fu
        |
PETSGI application
        |
bytes / directory / stat / generated PRG
```

PETSGI is designed to run on ordinary cPanel-style shared hosting. The required
non-core dependencies are small, pure-Perl modules:

- `CGI::Tiny`
- `Dispatch::Fu`
- `Util::H2O::More`

No daemon, root access, application server, database server, Node.js runtime, or
container is required.

## PETdisk MAX PHP work-alike

Deploy `examples/petdisk-max.cgi`, point `PETSGI_ROOT` at a directory containing
`.PRG`, `.SEQ`, and `.D64` files, and configure PETdisk MAX with a URL such as:

```text
10,example.com/cgi-bin/petdisk-max.cgi
```

The binding implements the stock query-parameter protocol:

```text
GET ?d=1&p=N
GET ?file=NAME&l=1
GET ?file=NAME&s=START&e=END
PUT ?f=NAME&n=1&b64=1
PUT ?f=NAME&b64=1
PUT ?f=NAME&u=1&s=START&e=END&b64=1
```

This supports directory paging, ordinary PRG/SEQ loads and saves, D64 range
reads and updates, and the `TIME` pseudo-resource.

## Meatloaf PHP work-alike

Deploy `examples/meatloaf.cgi` with the rewrite example in
`examples/meatloaf.htaccess.example`.

Meatloaf's published PHP work-alike differs from PETdisk MAX: a URL path naming
a directory is routed to the script, which responds with a loadable Commodore
directory PRG. Real files may be served directly by Apache; virtual/dynamic paths
are handled by PETSGI.

PETSGI also accepts an explicit query API for applications:

```text
?op=directory&path=/games
?op=read&file=PCCDEMO.PRG
?op=stat&file=PCCDEMO.PRG
```

The query API is the preferred PETSGI application interface. Meatloaf path mode
is retained as the compatibility interface required by normal URL loads.

## Dynamic executable demo

The two PCC demo scripts mount the same `PETSGI::App::Demo` application with
different bindings and targets:

```text
examples/pcc-demo-pet.cgi
examples/pcc-demo-c64.cgi
```

`PCCDEMO.PRG` is generated at request time. The PET version is tokenized at
`$0401`; the C64 version is tokenized at `$0801`. The application logic is
shared, while the target and transport remain distinct.

The first renderer emits tokenized BASIC PRGs. A preassembled or live-assembler
6502 path can be added later without making an assembler a shared-hosting
runtime requirement.

## Application API

```perl
use PETSGI::Application;

my $app = PETSGI::Application->new(
    target       => $target,
    fallback     => $file_app,
    materializer => $materializer,
);

$app->view(
    name => 'MENU.PRG',
    render => sub {
        my ($context) = @_;
        my $program = $context->basic_program;
        $program->line(10, 'PRINT "HELLO FROM PETSGI"');
        return $program;
    },
);

$app->action(
    name => 'POST.SEQ',
    write => sub {
        my ($context, $bytes, $operation) = @_;
        # CREATE/APPEND/UPDATE are delivered according to the binding.
    },
);
```

`Dispatch::Fu` is used for protocol and application operation dispatch. PETSGI
does not require a REST-like path router because the underlying devices
primarily identify resources through filenames, query parameters, or device URL
paths.

## Tests

```sh
cpanm --installdeps .
prove -lr t
```

The test devices are intentionally narrow mocks. They model only the PETdisk MAX
and Meatloaf behavior PETSGI relies upon; they do not emulate an ESP32, IEEE-488,
IEC timing, Wi-Fi, or the complete device firmware.

## Scope

PETSGI is **PET-first, not PET-locked**. The PET 4032/PETdisk MAX combination is
the reference target. Meatloaf/C64 is a separate supported path proving that the
application core can be shared without weakening the PET implementation.

Commander X16 and other systems are possible future targets. They are not part
of the current compatibility promise.

## Status

This is an experimental pre-release redux of the original PETSGI 0.01 prototype.
The compatibility work-alikes and initial dynamic BASIC PRG path are implemented;
real-hardware testing remains essential before a stable release.
