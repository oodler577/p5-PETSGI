package PETSGI::Page;

use strict;
use warnings;
use Exporter 'import';

our @EXPORT_OK = qw(page text menu go back text_file);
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

sub back {
    return { back => go(@_) };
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
        my $is_back = ref $destination eq 'HASH' && exists $destination->{back};
        die "back requires the B menu key\n" if $is_back && $key ne 'B';
        $destination = $destination->{back} if $is_back;
        text(($is_back ? 'B/LEFT' : $key) . "  $label");
        push @choices, [$key, defined $destination ? go(page => $destination) : undef, $is_back];
    }
    $current_page->{menu} = \@choices;
}

# A text file emits into the same page as inline text(). Paths and values
# come from application code. Values are interpolated once, without eval.
sub text_file {
    my ($path, %values) = @_;
    open my $file, '<:raw', $path or die "open $path: $!\n";
    while (my $line = <$file>) {
        $line =~ s/\r?\n\z//;
        $line =~ s/\{\{([a-zA-Z_][a-zA-Z_0-9]*)\}\}/
            defined $values{$1} ? $values{$1} : die "missing template value: $1\n"
        /gex;
        text($line);
    }
    close $file or die "close $path: $!\n";
}

1;
