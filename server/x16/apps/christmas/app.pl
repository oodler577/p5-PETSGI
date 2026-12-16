use strict;
use warnings;
use PETSGI;
use PETSGI::Page qw(page theme heading rule text status item cursor_menu go back);
use PETSGI::App::X16Catalog ();
use PETSGI::App::X16Package ();
use PETSGI::Target::X16::Music ();

my $root=$ENV{PETSGI_CHRISTMAS_ROOT};
my %catalog=eval { PETSGI::App::X16Catalog::pages(
    root=>$ENV{PETSGI_X16FILES_ROOT},home=>'menu',featured=>{railgunner=>'rail'}) };
if ($@) { warn "Christmas catalog unavailable: $@"; }
my $unavailable=sub {page {
    text 'CATALOG NOT AVAILABLE';
    cursor_menu({},item(label=>'B/LEFT  Christmas home',to=>back(page=>'menu')));
}};
$catalog{menu} //= $unavailable;
$catalog{rail} //= $unavailable;
my $catalog_menu=delete $catalog{menu};
delete @catalog{qw(minimum_loader hello)};
my %pages=(%catalog,catalog=>$catalog_menu);
# Apply the theme only within this application. Normal catalog clients are
# unchanged; returned binary PRGs never acquire presentation metadata.
for my $name (keys %pages) {
    my $handler=$pages{$name};
    $pages{$name}=sub {
        my $p=$handler->(@_);
        $p->{theme}='christmas' if ref $p eq 'HASH' && $p->{cursor_menu};
        return $p;
    };
}

my $back_home = sub { item(label=>'B/LEFT  Christmas home',to=>back(page=>'menu')) };
my $home = sub {
    page {
        theme 'christmas';
        heading 'WELCOME TO THE CHRISTMAS NETWORK!';
        text 'NATIVE APPLICATIONS FROM A PERL CGI SERVER';
        rule;
        status 'CHOOSE A PROGRAM';
        cursor_menu({},
            item(label=>'Space CmdrX16 Christmas Pinball',to=>go(page=>'pinball')),
            item(label=>'Jingle Bells - BASIC music',to=>go(page=>'jingle')),
            item(label=>'Carol of the Bells - rock audition',to=>go(page=>'carol')),
            item(label=>'Rail Gunner',to=>go(page=>'rail')),
            item(label=>'Browse X16 Files',to=>go(page=>'catalog')),
            item(label=>'Christmas readings',to=>go(page=>'readings')),
            item(label=>'About PETSGI',to=>go(page=>'about')),
            item(label=>'Quit to BASIC',key=>'Q'));
    };
};
$pages{minimum_loader}=4;
$pages{hello}=sub {page {text 'PETSGI CHRISTMAS NEEDS X16 LOADER 4';}};
$pages{menu}=$home;
for my $spec ([pinball=>'pb'],[carol=>'cb']) {
    my ($id,$prefix)=@$spec;
    my $manifest=eval { PETSGI::App::X16Package::manifest("$root/$id") };
    if ($manifest) {
        my %pkg=PETSGI::App::X16Package::pages("$root/$id",$prefix,'menu');
        @pages{keys %pkg}=values %pkg;
    }
    $pages{$id}=sub {
        page {
            theme 'christmas';
            heading $id eq 'pinball' ? 'SPACE CMDRX16 CHRISTMAS PINBALL' : 'CAROL OF THE BELLS';
            if ($id eq 'pinball') {
                text 'CHRISTMAS EDITION 1.0 - 65C02 / 8 MHZ / 2 MB RAM';
                text 'SPACE LAUNCHES. Z AND / FLIP. F2 STARTS A NEW GAME.';
                text 'M TOGGLES MUSIC. Q OR ESC RETURNS TO BASIC.';
            } else {
                text 'SHCHEDRYK - MYKOLA LEONTOVYCH';
                text 'NATIVE YM2151 / VERA PSG / PCM ARRANGEMENT';
                text 'Q OR ESC RETURNS TO BASIC.';
            }
            text 'FILES ARE INSTALLED IN A NEW DEVICE 8 DIRECTORY.';
            text 'ALLOW A FEW MINUTES. THE SCREEN MAY BLANK DURING TRANSFER.';
            status $manifest ? scalar(@{$manifest->{files}}).' FILES READY TO DOWNLOAD' : 'PACKAGE NOT AVAILABLE';
            cursor_menu({},
                ($manifest ? item(label=>'Download and run',to=>go(page=>"install-$prefix")) : ()),
                $back_home->());
        };
    };
}
$pages{jingle}=sub {
    my $bytes=PETSGI::Target::X16::Music::render(
        title=>'JINGLE BELLS - JAMES LORD PIERPONT',back=>'menu',
        phrases=>[
          'T144 O4 L8 V52 E E E4 E E E4',
          'E G C D E2',
          'F F F F F E E E E D D E D4 G4',
          'E E E4 E E E4 E G C D E2',
          'F F F F F E E E E G G F D C2',
        ]);
    return \$bytes;
};
$pages{readings}=sub {page {
    theme 'christmas'; heading 'CHRISTMAS READINGS'; text 'THE BIRTH OF OUR LORD JESUS CHRIST';
    cursor_menu({},item(label=>'The Nativity - Luke 2',to=>go(page=>'nativity')),
        item(label=>'Rerum Novarum - Leo XIII',to=>go(page=>'rn')),
        item(label=>'Magnifica Humanitas - Leo XIV',to=>go(page=>'mh')),$back_home->());
}};
my %readings = (
    nativity=>['THE NATIVITY OF OUR LORD','LUKE 2:1-20',
        'MARY LAID HER SON IN A MANGER IN BETHLEHEM.',
        'AN ANGEL ANNOUNCED THE BIRTH OF THE SAVIOR TO SHEPHERDS.',
        'THEY WENT TO SEE THE CHILD AND GLORIFIED GOD.',
        'MERRY CHRISTMAS!'],
    rn=>['RERUM NOVARUM','POPE LEO XIII - SECTION 20','SOURCE: VATICAN.VA',
        'WE AIM TO MAKE TECHNOLOGY SERVE WORKERS AND HUMAN DIGNITY.',
        'SEE PETSGI READINGS FOR THE LONGER EXCERPT.'],
    mh=>['MAGNIFICA HUMANITAS','POPE LEO XIV - SECTION 105','SOURCE: VATICAN.VA',
        'WE AIM TO KEEP HUMAN JUDGMENT AND CREATIVITY CENTRAL.',
        'SEE PETSGI READINGS FOR THE LONGER EXCERPT.'],
);
for my $name (keys %readings) {
    my $lines=$readings{$name};
    $pages{$name}=sub {page {
        theme 'christmas'; heading $lines->[0]; text $_ for @$lines[1..$#$lines];
        cursor_menu({},item(label=>'B/LEFT  Readings',to=>back(page=>'readings')));
    }};
}
$pages{about}=sub {page {
    theme 'christmas'; heading 'PETSGI - PERL MEETS PETSCII';
    text 'A CGI-FIRST PERL APPLICATION FRAMEWORK.';
    text 'EACH PAGE IS A NATIVE PROGRAM GENERATED ON THE SERVER.';
    text 'CATHOLIC SOCIAL TEACHING: RERUM NOVARUM AND MAGNIFICA HUMANITAS.';
    text 'BRETT ESTRADE / OODLER';
    status 'BETA SOFTWARE - MERRY CHRISTMAS!';
    cursor_menu({},$back_home->());
}};
PETSGI->run_x16_pages(%pages);
1;
