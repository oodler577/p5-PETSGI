#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../lib";
use POSIX qw(strftime);
use PETSGI;
use PETSGI::Page qw(page text menu go);

sub timestamp {
    return 'UTC: ' . strftime('%Y-%m-%d %H:%M:%S', gmtime);
}

PETSGI->run_x16_pages(
    hello => sub {
        return page {
            text 'HELLO FROM PETSGI!';
            text timestamp();
        };
    },
    menu => sub {
        return page {
            text 'HELLO FROM PETSGI!';
            menu(
                '1' => ['SHOW SERVER TIME', go(page => 'time')],
                'Q' => ['QUIT'],
            );
        };
    },
    time => sub {
        return page {
            text timestamp();
        };
    },
);
