use strict;
use warnings;
use Test::More;
use PETSGI::Page qw(page text text_file);
use PETSGI::Target::X16 ();
use File::Spec;
use File::Temp qw(tempdir);
use Digest::SHA qw(sha256_hex);
use JSON::PP qw(encode_json);

my $root = tempdir(CLEANUP => 1);
open my $fh, '>:raw', File::Spec->catfile($root, 'HELLO.PRG') or die $!;
print {$fh} "\x01\x04HELLO";
close $fh;

sub run_cgi {
    my (%args) = @_;
    local %ENV = (
        PATH              => $ENV{PATH},
        HOME              => $ENV{HOME},
        PERL5LIB          => 'lib',
        PETSGI_ROOT       => $root,
        PETSGI_CACHE      => File::Spec->catdir($root, 'cache'),
        REQUEST_METHOD    => 'GET',
        QUERY_STRING      => '',
        GATEWAY_INTERFACE => 'CGI/1.1',
        SERVER_PROTOCOL   => 'HTTP/1.1',
        SERVER_NAME       => 'example.test',
        SERVER_PORT       => 80,
        HTTP_HOST         => 'example.test',
        REMOTE_ADDR       => '127.0.0.1',
        CONTENT_LENGTH    => 0,
        %{ $args{env} || {} },
    );

    open my $out, '-|', $^X, $args{script} or die "run $args{script}: $!";
    binmode $out;
    local $/;
    my $response = <$out>;
    close $out;
    return $response;
}

sub split_cgi {
    my ($response) = @_;
    my ($headers, $body) = split /\r\n\r\n/, $response, 2;
    return ($headers, defined $body ? $body : '');
}

my $pet_response = run_cgi(
    script => 'examples/petdisk-max.cgi',
    env => {
        QUERY_STRING => 'd=1&p=0',
        SCRIPT_NAME  => '/cgi-bin/petdisk-max.cgi',
        REQUEST_URI => '/cgi-bin/petdisk-max.cgi?d=1&p=0',
    },
);
my ($pet_headers, $pet_body) = split_cgi($pet_response);
like $pet_headers, qr/Status: 200 OK/, 'PETdisk CGI returns 200';
is $pet_body, "HELLO.PRG\n\n", 'PETdisk CGI returns native directory page';

my $meat_response = run_cgi(
    script => 'examples/meatloaf.cgi',
    env => {
        HTTP_USER_AGENT => 'MEATLOAF/TEST',
        SCRIPT_NAME     => '/cgi-bin/meatloaf.cgi',
        PATH_INFO       => '/',
        REQUEST_URI     => '/',
    },
);
my ($meat_headers, $meat_body) = split_cgi($meat_response);
like $meat_headers, qr/Content-Disposition: attachment; filename="index\.prg"/, 'Meatloaf CGI returns directory PRG';
is unpack('v', substr($meat_body, 0, 2)), 0x0401, 'Meatloaf CGI directory load address';
like $meat_body, qr/HELLO\.PRG/, 'Meatloaf CGI listing contains file';

my $demo_response = run_cgi(
    script => 'examples/pcc-demo-pet.cgi',
    env => {
        QUERY_STRING => 'file=PCCDEMO.PRG&l=1',
        SCRIPT_NAME  => '/cgi-bin/pcc-demo-pet.cgi',
        REQUEST_URI => '/cgi-bin/pcc-demo-pet.cgi?file=PCCDEMO.PRG&l=1',
    },
);
my (undef, $demo_body) = split_cgi($demo_response);
like $demo_body, qr/\A\d+\r\n\z/, 'dynamic PET CGI supports stat-before-read';


my %x16 = (script => 'cgi-bin/x16/serialcard/hello-world.cgi');
my ($hello_headers, $hello_body) = split_cgi(run_cgi(%x16));
like $hello_headers, qr/Content-Type: application\/octet-stream/i, 'X16 CGI returns a PRG';
like $hello_body, qr/UTC: \d{4}-\d\d-\d\d/, 'original loader still receives the greeting and time';

my ($menu_headers, $menu_body) = split_cgi(run_cgi(
    %x16, env => { HTTP_X_PETSGI_LOADER => 2 },
));
is unpack('v', substr($menu_body, 0, 2)), 0x0801, 'menu uses the X16 BASIC load address';
like $menu_body, qr/SHOW SERVER TIME/, 'menu loader receives the menu by default';
like $menu_body, qr/\x8b K\$\xb2"1" \xa7 \d+/, 'menu key comparison survives Perl and BASIC tokenization';

my (undef, $time_body) = split_cgi(run_cgi(
    %x16, env => { HTTP_X_PETSGI_LOADER => 2, QUERY_STRING => 'page=time' },
));
like $time_body, qr/UTC: \d{4}-\d\d-\d\d/, 'page query selects the server clock';
unlike $time_body, qr/SHOW SERVER TIME/, 'time page has its own program';


my $template = File::Spec->catfile($root, 'reading.txt');
open my $source, '>:raw', $template or die $!;
print {$source} "READING\n{{author}}\n\nOPEN A PAGE\n";
close $source or die $!;
my $inline = page { text 'READING'; text 'POPE LEO XIII'; text ''; text 'OPEN A PAGE'; };
my $from_file = page { text_file($template, author => 'POPE LEO XIII'); };
my $inline_prg = PETSGI::Target::X16::render($inline);
is PETSGI::Target::X16::render($from_file), $inline_prg, 'inline and template produce the same bytes';
my $prg = File::Spec->catfile($root, 'reading.prg');
open my $binary, '>:raw', $prg or die $!;
print {$binary} $inline_prg;
close $binary or die $!;
my $prebuilt = PETSGI::Target::X16::prg_file($prg);
is $$prebuilt, $inline_prg, 'prebuilt PRG source preserves bytes';

for my $reading (['rerum-novarum', 'POPE LEO XIII, SECTION 20'],
                 ['magnifica-humanitas', 'POPE LEO XIV, SECTION 105']) {
    my ($name, $credit) = @$reading;
    my ($headers, $body) = split_cgi(run_cgi(%x16, env => { QUERY_STRING => "page=$name" }));
    like $headers, qr/Status: 200 OK/, "$name returns a page";
    like $body, qr/\Q$credit\E/, "$name includes the source attribution";
}

my %catalog = (script => 'cgi-bin/x16/serialcard/catalog.cgi');
my (undef, $catalog_old) = split_cgi(run_cgi(
    %catalog, env => { HTTP_X_PETSGI_LOADER => 2 },
));
like $catalog_old, qr/NEEDS X16 LOADER 3/, 'original loader receives an upgrade message';

my (undef, $catalog_menu) = split_cgi(run_cgi(
    %catalog, env => { HTTP_X_PETSGI_LOADER => 3 },
));
like $catalog_menu, qr/PETSGI PROGRAM CATALOG/, 'loader 3 receives the catalog menu';

my (undef, $sd_menu) = split_cgi(run_cgi(
    %catalog, env => { HTTP_X_PETSGI_LOADER => 3, QUERY_STRING => 'page=sd' },
));
like $sd_menu, qr/2  COUNTDOWN PRG/, 'second program is read from the manifest';
like $sd_menu, qr/B\/LEFT  BACK/, 'Back advertises both key bindings';
like $sd_menu, qr/K\$\xb2"B" \xb0 K\$\xb2\xc7\(157\) \xa7/, 'both keys use the same BASIC branch';
unlike $catalog_menu, qr/\xc7\(157\)/, 'root menu has no Back key';

my $directory = File::Spec->catdir($root, 'DEMOS');
mkdir $directory or die $!;
open my $local_prg, '>:raw', File::Spec->catfile($directory, 'HELLO.PRG') or die $!;
print {$local_prg} $inline_prg;
close $local_prg or die $!;
my (undef, $sd_prg) = split_cgi(run_cgi(
    %catalog, env => { HTTP_X_PETSGI_LOADER => 3, QUERY_STRING => 'page=sd-hello',
                       PETSGI_CATALOG_ROOT => $root },
));
is $sd_prg, $inline_prg, 'catalog delivers the prebuilt directory PRG unchanged';
my $feed_index = File::Spec->catfile($root, 'index.json');
open my $feed, '>:raw', $feed_index or die $!;
print {$feed} encode_json([ map { +{
    appid => "entry-$_", name => "TITLE $_", category => 'Games', packages => [{sha256 => 'test', label => 'Fixture'}],
} } '01' .. '18' ]);
close $feed or die $!;
my $category_id = substr(sha256_hex('Games'), 0, 10);
my (undef, $second_page) = split_cgi(run_cgi(
    script => 'cgi-bin/x16/serialcard/x16files.cgi',
    env => { HTTP_X_PETSGI_LOADER => 3, PETSGI_X16FILES_ROOT => $root,
             QUERY_STRING => "page=run-$category_id-2" },
));
like $second_page, qr/TITLE 16.*TITLE 18/s, 'catalog serves the remaining titles on page two';
unlike $second_page, qr/TITLE 15/, 'pagination does not repeat titles';
like $second_page, qr/run-$category_id-1-15/, 'Up at the start restores the previous page last title';
done_testing;
