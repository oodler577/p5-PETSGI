use strict;
use warnings;
use Test::More;
use PETSGI::Reader qw(reader section preformatted reader_screen);
use PETSGI::Target::X16;

my @routes;
my $route = sub { push @routes, { %{$_[0]} }; return 'route-' . @routes; };
my $doc = reader('Perl example', section('SYNOPSIS',
    preformatted("  my \$caseSensitive = \"Mixed\";\n" . ('x' x 45)),
    ('A paragraph for the reader.' x 4) x 7));
my $screen = reader_screen($doc, {}, $route, 'menu');
is $screen->{lines}[2], '  my $caseSensitive = "Mixed";', 'example keeps indentation and case';
is length($screen->{lines}[3]), 38, 'long code lines wrap';
is $screen->{lines}[4], 'xxxxxxx', 'continued code preserves the remainder';
ok grep($_->{p} && $_->{p} == 1, @routes), 'next requests the second screen';
ok grep(($_->{mode} // '') eq 'contents', @routes), 'contents is reachable';
is $screen->{cursor_menu}{items}[-1]{to}, 'menu', 'Back carries a caller-supplied destination';
my $prg = PETSGI::Target::X16::render($screen);
like $prg, qr/caseSensitive/, 'X16 PRG preserves the case of code';
ok length($prg) < 4096, 'reader page fits the current PRG budget';
done_testing;

