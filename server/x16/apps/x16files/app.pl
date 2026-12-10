use strict;
use warnings;
use Digest::SHA qw(sha256_hex);
use Encode qw(encode_utf8);
use JSON::PP qw(decode_json);
use PETSGI;
use PETSGI::Page qw(page text go back item cursor_menu text_template);
use PETSGI::Target::X16 ();

my $root = $ENV{PETSGI_X16FILES_ROOT};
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
        text_template("$ENV{PETSGI_X16FILES_APP}/x16files-details.tt", %lines);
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
{
    my $mode = 'run';
    my $page_size = 15;
    my @category_rows;
    for my $category (@categories) {
        my @entries = sort { lc($a->{name}) cmp lc($b->{name}) || $a->{appid} cmp $b->{appid} }
            grep { grep { $_->{sha256} } @{$_->{packages}} }
            @{$categories{$category}};
        next unless @entries;
        my $category_id = substr(sha256_hex(encode_utf8($category)), 0, 10);
        my $prefix = "$mode-$category_id";
        my $category_row = 1 + @category_rows;
        push @category_rows, item(label => display("$category (" . scalar(@entries) . ')', 37),
                                  to => go(page => "$prefix-1"));
        my $page_number = 0;
        do {
            ++$page_number;
            my $list_id = "$prefix-$page_number";
            my @list = splice @entries, 0, $page_size;
            my %scroll;
            $scroll{previous} = "$prefix-" . ($page_number - 1) . "-$page_size" if $page_number > 1;
            $scroll{next} = "$prefix-" . ($page_number + 1) if @entries;
            my $back = item(label => 'B/LEFT  Categories', to => back(page => "$mode-$category_row"));
            my @rows;
            for my $title (@list) {
                my $short_id = substr(sha256_hex(encode_utf8($title->{appid})), 0, 14);
                my $detail = "$mode-t-$short_id";
                my $row = 1 + @rows;
                my $return = "$list_id-$row";
                my @packages;
                for my $package (@{$title->{packages}}) {
                    next unless $package->{sha256};
                    {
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
                    }
                }
                push @rows, item(label => display($title->{name}, 37), to => go(page => $detail));
                $pages{$detail} = sub {
                    page {
                        title_details($title);
                        cursor_menu({}, @packages, item(label => 'Back to titles', to => back(page => $return)));
                    };
                };

            }
            my $number = $page_number;
            $pages{$list_id} = sub {
                page { text display($category, 39); text "PAGE $number";
                       text 'NO TITLES IN THIS VIEW' unless @list;
                       cursor_menu(\%scroll, @rows, $back); };
            };
            # Each return page displays the same list and uses the row in its page name.
            for my $row (1 .. @list) {
                $pages{"$list_id-$row"} = sub {
                    page { text display($category, 39); text "PAGE $number";
                           cursor_menu({%scroll, selected => $row}, @rows, $back); };
                };
            }
        } while (@entries);
    }
    my $has_titles = @category_rows;
    push @category_rows, item(label => 'Quit', key => 'Q');
    for my $row (1 .. @category_rows) {
        $pages{"$mode-$row"} = sub {
            page { text 'X16 FILES'; text $has_titles ? 'VERIFIED PROGRAMS' : 'NO VERIFIED PROGRAMS';
                   cursor_menu({selected => $row}, @category_rows); };
        };
    }
}
$pages{menu} = $pages{'run-1'};
PETSGI->run_x16_pages(%pages);

1;
