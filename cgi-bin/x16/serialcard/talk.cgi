#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../../../lib";
use JSON::PP qw(decode_json);
use PETSGI;
use PETSGI::Page qw(page text);
use PETSGI::Reader qw(reader section preformatted deck_screen);

# Trusted, editable presentation source. No CGI parameters select a path.
my $path = "$FindBin::RealBin/../../../server/x16/apps/talk/slides.json";
open my $in, '<:raw', $path or die "open $path: $!";
my $source = decode_json(do { local $/; <$in> });
close $in;
my $doc = reader($source->{title},
    map { section($_->{title}, map {ref $_ eq 'HASH' ? preformatted($_->{code}, language => $_->{language}) : $_} @{$_->{blocks}}) }
    @{$source->{slides}});
my $route = sub {
    my ($v) = @_;
    return (($v->{mode} // '') eq 'contents' ? 'toc-' : 'slide-') . ($v->{s} // 0);
};
my $start = sub { deck_screen($doc, {s => 0}, $route) };
PETSGI->run_x16_pages(
    minimum_loader => 4,
    hello => sub { $PETSGI::Reader::full_screen ? $start->() : page { text 'Use PETSGI-TALK.PRG (loader 4).'; } },
    menu => $start,
    resolve => sub {
        my ($name) = @_;
        my ($kind, $n) = $name =~ /\A(slide|toc)-(0|[1-9][0-9]?)\z/;
        return unless defined $n;
        return deck_screen($doc, {s => $n, mode => $kind eq 'toc' ? 'contents' : 'read'}, $route);
    },
);
