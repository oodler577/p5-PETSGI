use strict;
use warnings;
use ExtUtils::MakeMaker;

WriteMakefile(
    NAME             => 'PETSGI',
    VERSION_FROM     => 'lib/PETSGI.pm',
    ABSTRACT         => 'CGI-first framework for native Commodore network applications',
    AUTHOR           => 'Brett Estrade <oodler@cpan.org>',
    LICENSE          => 'perl_5',
    MIN_PERL_VERSION => '5.016',
    PREREQ_PM        => {
        'CGI::Tiny'       => '1.003',
        'Dispatch::Fu'    => '1.07',
        'Util::H2O::More' => '0.4.6',
        'Digest::SHA'     => 0,
        'JSON::PP'        => 0,
        'URI'             => 0,
        'MIME::Base64'    => 0,
    },
    TEST_REQUIRES => {
        'File::Temp' => 0,
        'Test::More' => 0,
    },
    META_MERGE => {
        'meta-spec' => { version => 2 },
        resources => {
            homepage   => 'https://github.com/oodler577/p5-PETSGI',
            repository => {
                type => 'git',
                url  => 'https://github.com/oodler577/p5-PETSGI.git',
                web  => 'https://github.com/oodler577/p5-PETSGI',
            },
            bugtracker => {
                web => 'https://github.com/oodler577/p5-PETSGI/issues',
            },
        },
    },
    EXE_FILES => [
        'examples/petdisk-max.cgi',
        'examples/meatloaf.cgi',
        'examples/pcc-demo-pet.cgi',
        'examples/pcc-demo-c64.cgi',
    ],
);
