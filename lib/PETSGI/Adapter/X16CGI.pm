package PETSGI::Adapter::X16CGI;

use strict;
use warnings;
use CGI::Tiny;
use Dispatch::Fu;
use PETSGI::Target::X16 ();

sub run {
    my ($pages, $minimum) = @_;
    cgi {
        my $cgi = $_;
        my $method = $cgi->method;
        my @page = @{$cgi->query_param_array('page')};
        my $loader = $cgi->header('X-PETSGI-Loader') // '';
        my $default = exists $pages->{menu} && $loader =~ /\A[23]\z/ && $loader >= $minimum
            ? 'menu' : 'hello';
        my $name = @page ? $page[0] : $default;
        my $response = dispatch {
            return 'method' unless $method eq 'GET' || $method eq 'HEAD';
            return 'upgrade' if $name ne 'hello' && $minimum == 3 && $loader ne '3';
            return 'missing' if @page > 1 || !exists $pages->{$name};
            return 'page';
        } $cgi,
            on method => sub { return [405, "METHOD NOT ALLOWED\n"] },
            on upgrade => sub { return [400, "CATALOG NEEDS LOADER 3\n"] },
            on missing => sub { return [404, "PAGE NOT FOUND\n"] },
            on page => sub {
                my $page = $pages->{$name}->();
                if (ref $page eq 'HASH' && exists $page->{basic_stub}) {
                    return [400, "CATALOG LAUNCH NEEDS LOADER 3\n"] unless $loader eq '3';
                    return [200, ${$page->{basic_stub}}, 'basic-stub'];
                }
                my $bytes = ref $page eq 'SCALAR' ? $$page : PETSGI::Target::X16::render($page);
                return [200, $bytes];
            };
        # Dispatch::Fu returns the selected handler's value.
        my ($status, $body, $launch) = @$response;
        $cgi->set_response_status($status);
        $cgi->add_response_header('X-PETSGI-Launch' => $launch) if defined $launch;
        $cgi->add_response_header('Cache-Control' => 'no-store');
        $cgi->add_response_header(Allow => 'GET, HEAD') if $status == 405;
        $cgi->set_response_type($status == 200 ? 'application/octet-stream' : 'text/plain');
        $cgi->add_response_header("Content-Length" => length($body)) if $method eq "HEAD";
        $cgi->render(data => $body);
    };
}
1;
