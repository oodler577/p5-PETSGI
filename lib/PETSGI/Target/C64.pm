package PETSGI::Target::C64;

use strict;
use warnings;

use Util::H2O::More qw(baptise);

sub new {
    my ($class, %args) = @_;
    my %self = (
        id             => 'c64',
        name           => 'Commodore 64',
        columns        => 40,
        rows           => 25,
        basic_start    => 0x0801,
        basic_version  => 2,
        cpu            => '6510',
        default_device => defined $args{default_device} ? $args{default_device} : 8,
    );
    return baptise \%self, $class,
        qw(id name columns rows basic_start basic_version cpu default_device);
}

1;
