#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../../../lib";
my $root="$FindBin::RealBin/../../..";
local $ENV{PETSGI_CHRISTMAS_ROOT}=$ENV{PETSGI_CHRISTMAS_ROOT}//"$root/christmas";
local $ENV{PETSGI_X16FILES_ROOT}=$ENV{PETSGI_X16FILES_ROOT}//"$root/x16files";
my $result=do "$root/server/x16/apps/christmas/app.pl";
die $@ if $@;
die "load Christmas application: $!\n" unless defined $result;
