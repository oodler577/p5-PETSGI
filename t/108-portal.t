use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use JSON::PP qw(decode_json);
sub slurp {
    open my $f,'<:raw',$_[0] or die "$_[0]: $!";
    local $/; return <$f>;
}
my $catalog=decode_json(slurp('web/applications.json'));
my $out=tempdir(CLEANUP=>1);
is system($^X,'tools/build-web.pl','--output',$out),0,'generate site from catalog';
my @pages=('index.html','shared-hosting/index.html',map {"$_->{id}/index.html"} @{$catalog->{platforms}});
for my $page (@pages) {
    is slurp("$out/$page"),slurp("web/public/$page"),"$page reproducible";
}
for my $app (@{$catalog->{apps}}) {
    ok -f "cgi-bin/$app->{cgi}", "$app->{cgi} packaged";
    like slurp("$out/index.html"),qr{\Q$app->{cgi}\E},"$app->{id} on home page";
    if ($app->{bootstrap}) {
        my $file="x16/meatloaf/$app->{bootstrap}";
        is slurp("$out/$file"),slurp("web/public/$file"),"$file reproducible";
        like slurp("$out/$file"),qr/\ALO[A]D"HTTP:\/\/[^"\n]+",10\nRUN\n\z/,"$file actual BASIC input lines";
    }
}
for my $file (qw(dist.ini cpanfile MANIFEST.SKIP AGENTS.md docs/ARCHITECTURE.md docs/BINDINGS.md docs/SHARED-HOSTING.md docs/RELEASE-HANDOFF.md docs/PETDISK-FILE-SERVICE.md docs/WEB-PORTAL.md web/templates/page.html web/public/assets/petsgi.css web/public/assets/x16-santa.png web/public/pet40/petdisk-max/PETDISK.CFG.example web/public/pet40/petdisk-max/PETDISK-WRITE.CFG.example tools/make-petdisk-demo.pl tools/test-pet-guestbook-rom.py tools/make-pet-guestbook-zip.py client/pet40/petdisk-max/README.md client/pet40/petdisk-max/guestbook-bootstrap.pl docs/PET-GUESTBOOK.md web/public/pet40/petdisk-max/PETDISK-GUESTBOOK.CFG web/public/pet40/petdisk-max/PETSGI-GUESTBOOK.bat web/public/assets/pet-guestbook.png)) {
    ok -f $file,"$file included";
}
like slurp("$out/index.html"),qr{cgi-bin/web/santa\.cgi},"Santa live view";
like slurp("$out/index.html"),qr{<a href="cgi-bin/x16/serialcard/guestbook\.cgi">Sign on X16</a>},"sign links to native instructions";
like slurp("$out/index.html"),qr{<a href="cgi-bin/pet40/petdisk-max/guestbook\.cgi">Sign on PET</a>},'PET sign links to instructions';
my $cfg=slurp("$out/pet40/petdisk-max/PETDISK-GUESTBOOK.CFG");
like $cfg,qr{^8,[^\n]+/guestbook\.cgi$}m,'Guestbook substitutes unit 8';
like $cfg,qr{^9,[^\n]+/santa-write\.cgi$}m,'Guestbook preserves writable Santa';
is scalar(grep {/^\d+,/} split /\n/,$cfg),4,'only four VICE network units';
unlike $cfg,qr{/petdisk\.cgi},'file service not double mapped';
like slurp("$out/pet40/petdisk-max/PETSGI-GUESTBOOK.bat"),qr{-petdiskmaxwrite8 -petdiskmaxwrite9},'enabled writes on both application disks';
for my $shortcode (qw(X16HELLO X16PETSGI X16SANTA X16GUESTBOOK)) {
    like slurp("$out/index.html"),qr/ML:$shortcode/,"$shortcode on portal";
    like slurp("$out/x16/meatloaf/index.html"),qr/LOAD&quot;ML:$shortcode&quot;,10/,"$shortcode native commands";
}
for my $id (qw(vic20 c64 c64u c128)) {
    my $html=slurp("$out/$id/meatloaf/index.html");
    like $html,qr/Experimental/,"$id experimental label";
    like $html,qr/Powered by Perl PETSGI/,"$id attribution";
    like $html,qr{/PROBE[.]SEQ},"$id probe instructions";
}
my $standalone=decode_json(slurp('web/standalone-examples.json'));
for my $e (@$standalone) {
    like slurp("$out/shared-hosting/index.html"),qr{downloads/standalone/\Q$e->{id}\E\.cgi}, "$e->{id} downloadable";
    if ($e->{app}) {
        like slurp("$out/index.html"),qr{downloads/standalone/\Q$e->{id}\E\.cgi}, "$e->{id} homepage link";
        like slurp("$out/$e->{platform}/index.html"),qr{downloads/standalone/\Q$e->{id}\E\.cgi}, "$e->{id} platform link";
    }
}
like slurp("$out/shared-hosting/index.html"),qr{general-purpose.*planned but has not yet been released},'advanced packager status';
my $custom=tempdir(CLEANUP=>1);
is system($^X,'tools/build-web.pl','--origin','http://example.test','--output',$custom),0,'custom-host guide generated';
unlike slurp("$custom/index.html"),qr/ML:X16(?:HELLO|SANTA|GUESTBOOK|PETSGI)/,'custom portal omits demo shortcodes';
unlike slurp("$custom/x16/meatloaf/index.html"),qr/ML:X16(?:HELLO|SANTA|GUESTBOOK|PETSGI)/,'custom guide omits demo shortcodes';
like slurp("$custom/x16/meatloaf/PETSGI-MEATLOAF-HELLO.bas"),qr/HTTP:\/\/EXAMPLE[.]TEST/,'custom host in bootstrap';
done_testing;
