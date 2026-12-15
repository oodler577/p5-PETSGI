#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../../../lib";
use PETSGI::App::Conference;
use PETSGI::Adapter::X16Files;
use PETSGI::Target::X16;

my $base = "$FindBin::RealBin/../../..";
PETSGI::Adapter::X16Files->run(PETSGI::App::Conference->new(
    target => PETSGI::Target::X16->new,
    root => $ENV{PETSGI_ROOT} || "$base/conference/x16",
    template => "$base/server/conference/about.txt",
));
