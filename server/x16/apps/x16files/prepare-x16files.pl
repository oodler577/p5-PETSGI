#!/usr/bin/perl
use strict;
use warnings;
use Digest::SHA qw(sha256_hex);
use File::Temp qw(tempfile);
use JSON::PP;

my ($feed_path, $approval_path, $output) = @ARGV;
die "usage: $0 FEED.json REVIEWED.json OUTPUT_DIRECTORY\n"
    unless @ARGV == 3 && -d $output;

sub read_bytes {
    my ($path, $limit) = @_;
    open my $file, '<:raw', $path or die "open $path: $!\n";
    die "file exceeds size limit: $path\n" if -s $file > $limit;
    my $bytes = do { local $/; <$file> } // '';
    close $file or die "close $path: $!\n";
    return $bytes;
}

sub publish {
    my ($path, $bytes) = @_;
    my ($file, $temp) = tempfile(DIR => $output, UNLINK => 1);
    binmode $file, ':raw' or die "binmode: $!\n";
    print {$file} $bytes or die "write $temp: $!\n";
    close $file or die "close $temp: $!\n";
    chmod 0644, $temp or die "chmod $temp: $!\n";
    rename $temp, "$output/$path" or die "publish $path: $!\n";
}

sub extract_prg {
    my ($package, $review) = @_;
    my $bytes = read_bytes($review->{file}, 32 * 1024 * 1024);
    return $bytes if $package->{format} eq 'prg';
    die "unsupported format\n" unless $package->{format} eq 'zip';
    require Archive::Zip;
    my $archive = Archive::Zip->new;
    # Archive::Zip requires a seekable file handle with an OS file descriptor.
    my ($temp, $path) = tempfile(UNLINK => 1);
    binmode $temp, ':raw' or die "binmode: $!\n";
    print {$temp} $bytes or die "write archive: $!\n";
    close $temp or die "close archive: $!\n";
    die "invalid ZIP\n" unless $archive->read($path) == Archive::Zip::AZ_OK();
    my @members = grep { !$_->isDirectory && $_->fileName =~ /\.prg\z/i } $archive->members;
    my $member_name = $package->{prg} // $review->{member};
    @members = grep { $_->fileName eq $member_name } @members if defined $member_name;
    die "expected one matching PRG in ZIP\n" unless @members == 1;
    die "ZIP member exceeds 4 KiB\n" if $members[0]->uncompressedSize > 4096;
    return scalar $members[0]->contents;
}

my $json = JSON::PP->new->utf8->canonical->pretty;
my $feed = $json->decode(read_bytes($feed_path, 4 * 1024 * 1024));
my $reviews = $json->decode(read_bytes($approval_path, 1024 * 1024));
die "unsupported feed schema\n"
    unless $feed->{schema_version} == 1 && ref $feed->{programs} eq 'ARRAY';
my %seen;
my @index;
for my $entry (@{$feed->{programs}}) {
    my $id = $entry->{appid};
    die "invalid or duplicate appid\n" unless defined $id && length($id) && !$seen{$id}++;
    my @packages = defined $entry->{packages} ? @{$entry->{packages}} :
        ($entry->{package} ? $entry->{package} : ());
    die "too many package options for $id\n" if @packages > 12;
    my @items;
    for my $package (@packages) {
        my $number = 1 + @items;
        my $review = $reviews->{$id}{$number} // {};
        my $record = {
            label => $review->{label} // uc($package->{format}) . " $number",
            status => $review->{status} // 'Download listed',
        };
        if (defined $review->{sha256}) {
            die "review applies to another URL: $id/$number\n"
                unless ($review->{url} // '') eq $package->{url};
            my $bytes = extract_prg($package, $review);
            my $digest = sha256_hex($bytes);
            die "invalid PRG or digest mismatch: $id/$number\n"
                unless length($bytes) >= 8 && length($bytes) <= 4096
                    && substr($bytes, 0, 2) eq "\x01\x08" && $digest eq $review->{sha256};
            my $launch = $review->{launch} // 'basic';
            die "invalid launch type: $launch\n" unless $launch eq 'basic' || $launch eq 'basic-stub';
            publish("$digest.prg", $bytes);
            @$record{qw(sha256 launch status)} = ($digest, $launch, 'Runnable');
        }
        push @items, $record;
    }
    my %title = map { $_ => $entry->{$_} } qw(appid name category version description);
    $title{category} ||= 'Other';
    $title{name} ||= $id;
    $title{author} = $entry->{author}{name} // 'Unknown';
    $title{packages} = \@items;
    push @index, \%title;
}
publish('index.json', $json->encode(\@index));
