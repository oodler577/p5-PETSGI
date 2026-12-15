#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../../../lib";
use PETSGI;
use PETSGI::App::Conference;
use PETSGI::Target::PET40;

my $base = "$FindBin::RealBin/../../..";
PETSGI->run(
    binding => 'petdisk-max',
    app => PETSGI::App::Conference->new(
        target => PETSGI::Target::PET40->new,
        root => $ENV{PETSGI_ROOT} || "$base/conference/pet40",
        cache => $ENV{PETSGI_CACHE} || "$base/conference/cache-pet",
        template => "$base/server/conference/about.txt",
    ),
);
