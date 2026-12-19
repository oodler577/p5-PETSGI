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
my @pages=('index.html',map {"$_->{id}/index.html"} @{$catalog->{platforms}});
for my $page (@pages) {
    is slurp("$out/$page"),slurp("web/public/$page"),"$page reproducible";
}
for my $app (@{$catalog->{apps}}) {
    ok -f "cgi-bin/$app->{cgi}", "$app->{cgi} packaged";
    like slurp("$out/index.html"),qr{\Q$app->{cgi}\E},"$app->{id} on home page";
}
for my $file (qw(dist.ini cpanfile MANIFEST.SKIP AGENTS.md docs/ARCHITECTURE.md docs/BINDINGS.md docs/SHARED-HOSTING.md docs/RELEASE-HANDOFF.md docs/PETDISK-FILE-SERVICE.md docs/WEB-PORTAL.md web/templates/page.html web/public/assets/petsgi.css web/public/assets/x16-santa.png web/public/pet40/petdisk-max/PETDISK.CFG.example web/public/pet40/petdisk-max/PETDISK-WRITE.CFG.example tools/make-petdisk-demo.pl)) {
    ok -f $file,"$file included";
}
like slurp("$out/index.html"),qr{cgi-bin/web/santa\.cgi},"Santa live view";
like slurp("$out/index.html"),qr{cgi-bin/x16/serialcard/guestbook\.cgi[^>]*>Sign Guest Book},"sign links to native instructions";
done_testing;
