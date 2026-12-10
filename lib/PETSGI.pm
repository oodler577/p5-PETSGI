package PETSGI;

use strict;
use warnings;

our $VERSION = '0.02_001';

sub run {
    my ($class, %args) = @_;

    my $app = $args{app} or die "PETSGI->run requires app\n";
    my $binding = $args{binding} or die "PETSGI->run requires binding\n";

    if (!ref $binding) {
        my %class_for = (
            'petdisk-max' => 'PETSGI::Binding::PETdiskMax',
            'meatloaf'    => 'PETSGI::Binding::Meatloaf',
        );
        my $binding_class = $class_for{lc $binding}
            or die "unknown PETSGI binding: $binding\n";
        eval "require $binding_class; 1" or die $@;
        $binding = $binding_class->new;
    }

    require PETSGI::Adapter::CGITiny;
    return PETSGI::Adapter::CGITiny->run(
        %args,
        app     => $app,
        binding => $binding,
    );
}

sub run_x16_pages {
    my ($class, %pages) = @_;
    require PETSGI::Adapter::X16CGI;
    return PETSGI::Adapter::X16CGI::run(\%pages);
}

1;

__END__

=head1 NAME

PETSGI - CGI-first gateway framework for native Commodore applications

=head1 SYNOPSIS

  use PETSGI;
  use PETSGI::App::Files;
  use PETSGI::Binding::PETdiskMax;

  my $app = PETSGI::App::Files->new(
      root    => '/home/me/pet-files',
      profile => 'petdisk-max',
  );

  PETSGI->run(
      app     => $app,
      binding => PETSGI::Binding::PETdiskMax->new,
  );

=head1 DESCRIPTION

PETSGI separates a small application model from the wire behavior of network
storage devices. The first supported combinations are a 40-column Commodore PET
through PETdisk MAX and a Commodore 64 through Meatloaf.

The reference deployment is ordinary CGI through L<CGI::Tiny>. Routing and
operation dispatch use L<Dispatch::Fu>. Small data objects use
L<Util::H2O::More>.

=cut
