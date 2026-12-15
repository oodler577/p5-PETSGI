#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../../../lib";
use PETSGI;
use PETSGI::App::Conference;
use PETSGI::Target::X16;
use PETSGI::Binding::Meatloaf;

my $base = "$FindBin::RealBin/../../..";
PETSGI->run(
    binding => PETSGI::Binding::Meatloaf->new(
        target => 'x16', base_path => $ENV{SCRIPT_NAME} || '',
    ),
    app => PETSGI::App::Conference->new(
        target => PETSGI::Target::X16->new,
        root => $ENV{PETSGI_ROOT} || "$base/conference/x16",
        template => "$base/server/conference/about.txt",
    ),
);
