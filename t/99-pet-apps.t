use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use PETSGI::App::PETPilot;
use PETSGI::Target::PET40;
use PETSGI::Binding::PETdiskMax;
my $binding=PETSGI::Binding::PETdiskMax->new;
sub load_prg {
    my ($app,$file)=@_;
    my $r=$app->call($binding->normalize(query=>{file=>"$file.PRG",l=>1}));
    is $r->status,200,"$file stat";
    my $b=$app->call($binding->normalize(query=>{file=>"$file.PRG"}));
    is $b->status,200,"$file read";
    is length($b->body),$r->size,"$file length";
    is unpack('v',$b->body),0x0401,"$file PET BASIC load address";
    return $b->body;
}
my $pilot=PETSGI::App::PETPilot->new(target=>PETSGI::Target::PET40->new(default_device=>11));
like load_prg($pilot,'START'),qr/\xc7\(18\)/,'reverse video';
like load_prg($pilot,'HELLO'),qr/NEW TOKENIZED BASIC/,'separate program';
like load_prg($pilot,'INPUT'),qr/"E_"/,'input mapped to filename';
like load_prg($pilot,'E_BRETT'),qr/MERRY CHRISTMAS, BRETT/,'echo';
is $pilot->call($binding->normalize(query=>{file=>'E_BAD.NAME.PRG'}))->status,404,'invalid selector';
SKIP: {
    skip 'SQLite unavailable', 1 unless eval { require PETSGI::App::PETSanta; 1 };
    my $db=tempdir(CLEANUP=>1).'/santa.sqlite';
    my $seed=PETSGI::App::Santa->new(db=>$db); $seed->initialize; $seed->seed;
    my $app=PETSGI::App::PETSanta->new(db=>$db,target=>PETSGI::Target::PET40->new(default_device=>9));
    like load_prg($app,'SANTA'),qr/SANTA.S GOOD LIST/,'ledger';
    like load_prg($app,'LIST_2'),qr/PAGE 2\/3/,'pagination';
    like load_prg($app,'CHILD_21_3'),qr/COMMANDER X16/,'Will record';
    like load_prg($app,'LIST_FOCUS_21'),qr/WILL/,'focused page';
    like load_prg($app,'WORKSHOP'),qr/SLEIGH READINESS/,'workshop';
    is $app->call($binding->normalize(query=>{file=>'ADD_1.PRG'}))->status,404,'no mutation view';
    is $app->call($binding->normalize(method=>'PUT',query=>{f=>'SANTA.PRG',n=>1},body=>'change'))->status,405,'write denied';
    is $seed->totals->{total},30,'seed unchanged';
}
done_testing;
