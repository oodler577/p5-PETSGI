#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../lib";
use Digest::SHA qw(sha256_hex);
use PETSGI;
use PETSGI::Page qw(page text menu go);
use PETSGI::Target::X16 ();

my $program_root = $ENV{PETSGI_CATALOG_ROOT} // "$FindBin::RealBin/../catalog-programs";
my $matrix_sha = '23c7ca0275c9eeb96958d3a2eb8e5bd78dcfad801fd17d4e102de573a98b02b5';

PETSGI->run_x16_pages(
    minimum_loader => 3,
    hello => sub { page { text 'PETSGI CATALOG NEEDS X16 LOADER 3'; } },
    menu => sub {
        page {
            text 'PETSGI PROGRAM CATALOG';
            menu(
                '1' => ['X16 FILES - SYSTEMS', go(page => 'systems')],
                '2' => ['SD CARD - EXAMPLE DIRECTORY', go(page => 'sd')],
                'Q' => ['QUIT'],
            );
        };
    },
    systems => sub {
        page {
            text 'X16 FILES / SYSTEMS';
            menu(
                '1' => ['MATRIX DIGITAL RAIN', go(page => 'matrix')],
                'B' => ['BACK', go(page => 'menu')],
            );
        };
    },
    matrix => sub {
        my $path = "$program_root/matrix.prg";
        my $bytes = -r $path ? PETSGI::Target::X16::prg_file($path) : undef;
        return {basic_stub => $bytes} if $bytes && sha256_hex($$bytes) eq $matrix_sha;
        return page {
            text 'MATRIX DIGITAL RAIN IS UNAVAILABLE';
            menu('B' => ['BACK', go(page => 'systems')]);
        };
    },
    sd => sub {
        page {
            text 'SD CARD / DEMOS';
            menu(
                '1' => ['HELLO PRG', go(page => 'sd-hello')],
                'B' => ['BACK', go(page => 'menu')],
            );
        };
    },
    'sd-hello' => sub {
        my $path = "$program_root/DEMOS/HELLO.PRG";
        return PETSGI::Target::X16::prg_file($path) if -r $path;
        return page {
            text 'HELLO PRG IS UNAVAILABLE';
            menu('B' => ['BACK', go(page => 'sd')]);
        };
    },
);
