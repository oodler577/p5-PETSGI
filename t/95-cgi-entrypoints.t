use strict;
use warnings;
use Test::More;
use File::Spec;
use File::Temp qw(tempdir);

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


my %x16 = (script => 'examples/hello-world.cgi');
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

done_testing;
