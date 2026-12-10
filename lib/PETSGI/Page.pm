package PETSGI::Page;

use strict;
use warnings;
use Exporter 'import';
use PETSGI::BASIC::Program;

our @EXPORT_OK = qw(page text menu go);
our $current_page;

sub page (&) {
    my ($build) = @_;
    my $description = { lines => [] };
    local $current_page = $description;
    $build->();
    return $description;
}

sub text {
    my ($value) = @_;
    die "text must be called inside page\n" unless $current_page;
    die "expected printable ASCII text\n"
        unless defined $value && $value =~ /\A[\x20-\x7e]{0,70}\z/;
    push @{$current_page->{lines}}, $value;
}

sub go {
    my (%destination) = @_;
    my $name = $destination{page};
    die "invalid destination page\n"
        unless defined $name && $name =~ /\A[a-z0-9_-]{1,31}\z/;
    return $name;
}

sub menu {
    my (@items) = @_;
    die "menu must be called once inside page\n"
        unless $current_page && !$current_page->{menu};
    die "menu requires key and item pairs\n" if !@items || @items % 2;
    my @choices;
    my %used;
    while (@items) {
        my ($key, $item) = splice @items, 0, 2;
        die "invalid or repeated menu key\n"
            unless $key =~ /\A[A-Z0-9]\z/ && !$used{$key}++;
        die "invalid menu item\n" unless ref $item eq 'ARRAY' && @$item >= 1 && @$item <= 2;
        my ($label, $destination) = @$item;
        text("$key  $label");
        push @choices, [$key, defined $destination ? go(page => $destination) : undef];
    }
    $current_page->{menu} = \@choices;
}

sub x16_prg {
    my ($description) = @_;
    my $program = PETSGI::BASIC::Program->new(start => 0x0801);
    my $number = 10;
    my $emit = sub {
        $program->line($number, $_[0]);
        $number += 10;
    };
    for my $line (@{$description->{lines}}) {
        # R49 starts in uppercase/graphics mode. Emit quotes as CHR$(34).
        my @parts = split /(")/, uc($line), -1;
        my $expression = join ';', map { $_ eq '"' ? 'CHR$(34)' : qq{"$_"} } @parts;
        $emit->('PRINT ' . ($expression || '""'));
    }
    if (my $choices = $description->{menu}) {
        my $wait = $number;
        # Loader ABI: page name mailbox $1e00, result $1dff, entry $2000.
        my $action_line = $wait + 10 * (2 + @$choices);
        my @actions;
        $emit->('GET K$');
        for my $choice (@$choices) {
            my ($key, $destination) = @$choice;
            unless (defined $destination) {
                $emit->(qq{IF K\$="$key" THEN END});
                next;
            }
            $emit->(qq{IF K\$="$key" THEN $action_line});
            my @bytes = unpack 'C*', "$destination\0";
            for my $offset (0 .. $#bytes) {
                push @actions, 'POKE ' . (0x1e00 + $offset) . ',' . $bytes[$offset];
            }
            push @actions, 'SYS 8192', 'IF PEEK(7679)=1 THEN LOAD "PETSGI-TMP.PRG",8', "GOTO $wait";
            $action_line = $wait + 10 * (2 + @$choices + @actions);
        }
        $emit->("GOTO $wait");
        $emit->($_) for @actions;
    }
    $emit->('END');
    return $program->prg;
}

1;
