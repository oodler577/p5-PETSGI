#!/usr/bin/perl
use strict;
use warnings;
use Digest::SHA;
use JSON::PP;

my $checkout = shift or die "usage: $0 STARTER_KIT_CHECKOUT REVISION\n";
my $revision = shift // '';
die "expected a full Git commit ID\n" unless $revision =~ /\A[0-9a-f]{40}\z/ && !@ARGV;
my $directory = 'sdcard_root/BASIC-DEMOS';
open my $tree, '-|', 'git', '-C', $checkout, 'ls-tree', '-z', $revision, "$directory/"
    or die "start git ls-tree: $!\n";
my @entries;
{
    local $/ = "\0";
    while (my $line = <$tree>) {
        chomp $line;
        my ($object, $path) = $line =~ /\A100(?:644|755) blob ([0-9a-f]{40})\t(.+\.prg)\z/i;
        next unless defined $path;
        open my $blob, '-|', 'git', '-C', $checkout, 'cat-file', 'blob', $object
            or die "start git cat-file: $!\n";
        binmode $blob, ':raw' or die "binmode: $!\n";
        my $bytes = do { local $/; <$blob> } // '';
        close $blob or die "read blob $object\n";
        my ($name) = $path =~ m{([^/]+)\z};
        push @entries, {
            directory => 'BASIC-DEMOS', file => $name, bytes => length($bytes),
            sha256 => Digest::SHA::sha256_hex($bytes),
            fits_loader => length($bytes) <= 4096 ? JSON::PP::true : JSON::PP::false,
            source => "https://github.com/cx16forum/sdcard/blob/$revision/$path",
        };
    }
}
close $tree or die "read tree at $revision\n";
die "no PRG entries found at $revision\n" unless @entries;
print JSON::PP->new->canonical->pretty->encode(\@entries);
