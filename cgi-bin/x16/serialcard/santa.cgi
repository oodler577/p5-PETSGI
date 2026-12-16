#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../../../lib";
use PETSGI::App::Santa;
use PETSGI::Adapter::X16FormCGI;
use PETSGI::Target::X16::Santa;
my $db=$ENV{PETSGI_SANTA_DB}//"$FindBin::RealBin/../../../santa/good-list.sqlite";
my $app=PETSGI::App::Santa->new(db=>$db);
PETSGI::Adapter::X16FormCGI->run(
    get=>sub {$app->get(@_)},
    post=>sub {$app->mutate(@_)},
    render=>\&PETSGI::Target::X16::Santa::render,
);
