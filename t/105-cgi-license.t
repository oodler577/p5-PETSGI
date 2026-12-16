use strict;
use warnings;
use File::Find;
use Test::More;
my @cgi;
find(sub {push @cgi,$File::Find::name if /\.cgi\z/ && -f $_},qw(cgi-bin examples));
ok @cgi,'CGI source files found';
for my $f (sort @cgi) {
    open my $in,'<',$f or die "$f: $!";
    local $/;my $s=<$in>;
    like $s,qr/^#!.*\n# SPDX-License-Identifier: MIT\n#m?/,"$f MIT header after shebang";
    like $s,qr/Permission is hereby granted, free of charge/,"$f complete permission notice";
    like $s,qr/THE SOFTWARE IS PROVIDED "AS IS"/,"$f warranty notice";
}
done_testing;
