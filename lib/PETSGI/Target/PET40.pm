package PETSGI::Target::PET40;

use strict;
use warnings;

use Util::H2O::More qw(baptise);

sub new {
    my ($class, %args) = @_;
    my %self = (
        id             => 'pet40',
        name           => 'Commodore PET 40-column',
        columns        => 40,
        rows           => 25,
        basic_start    => 0x0401,
        basic_version  => 4,
        cpu            => '6502',
        default_device => defined $args{default_device} ? $args{default_device} : 10,
    );
    return baptise \%self, $class,
        qw(id name columns rows basic_start basic_version cpu default_device);
}

1;
