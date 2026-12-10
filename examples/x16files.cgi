#!/usr/bin/perl
use strict;
use warnings;
use FindBin ();
use lib "$FindBin::RealBin/../lib";
use Digest::SHA qw(sha256_hex);
use Encode qw(encode_utf8);
use JSON::PP qw(decode_json);
use PETSGI;
use PETSGI::Page qw(page text go back item cursor_menu text_template);
use PETSGI::Target::X16 ();

my $root = $ENV{PETSGI_X16FILES_ROOT} // "$FindBin::RealBin/../x16files";
open my $file, '<:raw', "$root/index.json" or die "open catalog index: $!\n";
my $titles = decode_json(do { local $/; <$file> });
close $file or die "close catalog index: $!\n";

sub display {
    my ($value, $limit) = @_;
    $value //= '';
    $value =~ s/\s+/ /g;
    $value =~ s/[^\x20-\x7e]/?/g;
    return length($value) > $limit ? substr($value, 0, $limit - 3) . '...' : $value;
}

sub title_details {
    my ($title) = @_;
    my %lines = (
        name => display($title->{name}, 39),
        author => display($title->{author}, 33),
        version => display($title->{version}, 30),
    );
    my $description = $title->{description} // '';
    while ($description =~ /(\S+)/g) {
        my $word = display($1, 39);
        my $rows = $lines{description} //= [''];
        if (length($rows->[-1]) + length($word) + 1 > 39 && length($rows->[-1])) {
            last if @$rows == 4;
            push @$rows, '';
        }
        $rows->[-1] .= ' ' if length($rows->[-1]);
        $rows->[-1] .= $word;
    }
    $lines{description} //= [];
    if ($ENV{PETSGI_X16FILES_TT}) {
        text_template("$FindBin::RealBin/x16files-details.tt", %lines);
    } else {
        text $lines{name};
        text "BY $lines{author}";
        text "VERSION $lines{version}";
        text $_ for @{$lines{description}};
    }
}

my %categories;
push @{$categories{$_->{category}}}, $_ for @$titles;
my @categories = sort keys %categories;
my %pages = ( minimum_loader => 3,
    hello => sub { page { text 'X16 FILES NEEDS X16 LOADER 3'; } },
);
for my $runnable_only (0, 1) {
    my $mode = $runnable_only ? 'run' : 'all';
    my @category_rows;
    for my $category (@categories) {
        my @entries = sort { lc($a->{name}) cmp lc($b->{name}) || $a->{appid} cmp $b->{appid} }
            grep { !$runnable_only || grep { $_->{sha256} } @{$_->{packages}} }
            @{$categories{$category}};
        next if $runnable_only && !@entries;
        my $category_id = substr(sha256_hex(encode_utf8($category)), 0, 10);
        my $prefix = "$mode-$category_id";
        my $category_row = 1 + @category_rows;
        push @category_rows, item(label => display("$category (" . scalar(@entries) . ')', 37),
                                  to => go(page => "$prefix-1"));
        my $page_number = 0;
        do {
            ++$page_number;
            my $list_id = "$prefix-$page_number";
            my @list = splice @entries, 0, 8;
            my @navigation;
            push @navigation, item(label => 'Previous page', to => go(page => "$prefix-" . ($page_number - 1)))
                if $page_number > 1;
            push @navigation, item(label => 'Next page', to => go(page => "$prefix-" . ($page_number + 1)))
                if @entries;
            push @navigation, item(label => 'Categories', to => back(page => "$mode-$category_row"));
            my @rows;
            for my $title (@list) {
                my $short_id = substr(sha256_hex(encode_utf8($title->{appid})), 0, 14);
                my $detail = "$mode-t-$short_id";
                my $row = 1 + @rows;
                my $return = "$list_id-$row";
                my @packages;
                my @status;
                for my $package (@{$title->{packages}}) {
                    if ($package->{sha256}) {
                        my $launch = "$mode-p-$short_id-" . (1 + @packages);
                        push @packages, item(label => display('Run ' . $package->{label}, 37),
                                             to => go(page => $launch));
                        $pages{$launch} = sub {
                            my $bytes = eval { PETSGI::Target::X16::prg_file("$root/$package->{sha256}.prg") };
                            if ($bytes && sha256_hex($$bytes) eq $package->{sha256}) {
                                return $package->{launch} eq 'basic-stub' ? { basic_stub => $bytes } : $bytes;
                            }
                            return page {
                                text 'VERIFIED PRG IS UNAVAILABLE';
                                cursor_menu({}, item(label => 'Back to title', to => back(page => $detail)));
                            };
                        };
                    } else {
                        push @status, display("$package->{label}: $package->{status}", 39);
                    }
                }
                push @rows, item(label => display($title->{name}, 37), to => go(page => $detail));
                $pages{$detail} = sub {
                    page {
                        title_details($title);
                        text 'NO DOWNLOAD LISTED' unless @packages || @status;
                        text $_ for @status[0 .. ($#status < 5 ? $#status : 5)];
                        cursor_menu({}, @packages, item(label => 'Back to titles', to => back(page => $return)));
                    };
                };

            }
            my $number = $page_number;
            $pages{$list_id} = sub {
                page { text display($category, 39); text "PAGE $number";
                       text 'NO TITLES IN THIS VIEW' unless @list;
                       cursor_menu({}, @rows, @navigation); };
            };
            # Each return page displays the same list and uses the row in its page name.
            for my $row (1 .. @list) {
                $pages{"$list_id-$row"} = sub {
                    page { text display($category, 39); text "PAGE $number";
                           cursor_menu({selected => $row}, @rows, @navigation); };
                };
            }
        } while (@entries);
    }
    push @category_rows, item(label => $runnable_only ? 'All titles' : 'Runnable only',
                              to => go(page => $runnable_only ? 'all-1' : 'run-1')),
                        item(label => 'Quit', key => 'Q');
    for my $row (1 .. @category_rows) {
        $pages{"$mode-$row"} = sub {
            page { text 'X16 FILES'; text $runnable_only ? 'RUNNABLE ONLY' : 'ALL TITLES';
                   cursor_menu({selected => $row}, @category_rows); };
        };
    }
}
$pages{menu} = $pages{'all-1'};
PETSGI->run_x16_pages(%pages);
