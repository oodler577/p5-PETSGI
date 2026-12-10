package PETSGI::Adapter::X16CGI;

use strict;
use warnings;
use CGI::Tiny;
use Dispatch::Fu;
use PETSGI::Target::X16 ();

sub run {
    my ($pages) = @_;
    cgi {
        my $cgi = $_;
        my $method = $cgi->method;
        my @page = @{$cgi->query_param_array('page')};
        my $default = exists $pages->{menu} && ($cgi->header('X-PETSGI-Loader') // '') eq '2'
            ? 'menu' : 'hello';
        my $name = @page ? $page[0] : $default;
        my $response = dispatch {
            return 'method' unless $method eq 'GET' || $method eq 'HEAD';
            return 'missing' if @page > 1 || !exists $pages->{$name};
            return 'page';
        } $cgi,
            on method => sub { return [405, "METHOD NOT ALLOWED\n"] },
            on missing => sub { return [404, "PAGE NOT FOUND\n"] },
            on page => sub {
                my $page = $pages->{$name}->();
                my $bytes = ref $page eq 'SCALAR' ? $$page : PETSGI::Target::X16::render($page);
                return [200, $bytes];
            };
        # Dispatch::Fu returns the selected handler's value.
        my ($status, $body) = @$response;
        $cgi->set_response_status($status);
        $cgi->add_response_header('Cache-Control' => 'no-store');
        $cgi->add_response_header(Allow => 'GET, HEAD') if $status == 405;
        $cgi->set_response_type($status == 200 ? 'application/octet-stream' : 'text/plain');
        $cgi->add_response_header("Content-Length" => length($body)) if $method eq "HEAD";
        $cgi->render(data => $body);
    };
}
1;
