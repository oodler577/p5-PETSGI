use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir tempfile);
use IPC::Open3;
use Symbol qw(gensym);
BEGIN { eval { require DBI; require DBD::SQLite; 1 } or plan skip_all=>'SQLite optional' }
use PETSGI::App::Santa;
use PETSGI::App::Guestbook;
my $tmp=tempdir(CLEANUP=>1);
my $s=PETSGI::App::Santa->new(db=>"$tmp/s.sqlite");$s->initialize;$s->seed;
my $g=PETSGI::App::Guestbook->new(db=>"$tmp/g.sqlite");$g->initialize;
sub call_cgi {
    my ($target,$kind,$method,$path,$raw,%other)=@_;
    $raw//='';
    my ($fh,$file)=tempfile(DIR=>$tmp);
    binmode $fh;print {$fh} $raw;seek $fh,0,0;
    my $script="cgi-bin/$target/meatloaf/$kind.cgi";
    local %ENV=(%ENV,REQUEST_METHOD=>$method,QUERY_STRING=>'',PATH_INFO=>$path,
        REQUEST_URI=>"/$script$path",SCRIPT_NAME=>"/$script",REMOTE_ADDR=>'127.0.0.1',
        HTTP_ACCEPT=>'*/*',HTTP_RANGE=>'',HTTP_IF_RANGE=>'',CONTENT_LENGTH=>length($raw),
        CONTENT_TYPE=>'application/octet-stream',PETSGI_IEC_CACHE=>$tmp,
        PETSGI_SANTA_DB=>"$tmp/s.sqlite",PETSGI_GUESTBOOK_DB=>"$tmp/g.sqlite",
        PETSGI_MEATLOAF_URL=>"http://example.test/$script",%other);
    my $out=gensym;
    my $pid=open3('<&'.fileno($fh),$out,'>&STDERR',$^X,$script);
    binmode $out;my $result=do {local $/;<$out>};close $out;waitpid($pid,0);
    die "CGI failed: $?" if $?;
    my ($header,$body)=split /\r\n\r\n/,$result,2;
    my ($status)=$header=~/^Status: (\d+)/m;
    $status //= 200 if $header =~ /^Content-Type:/mi;
    return ($status,$header,$body//'');
}
for my $target (qw(c64 c128)) {
    my ($status,$h,$body)=call_cgi($target,'guestbook','GET','','');
    is $status,200,'root retrieval';
    my ($head,$hh,$empty)=call_cgi($target,'guestbook','HEAD','','');
    is $head,200,'HEAD';is $empty,'','no HEAD body';
    like $hh,qr/Content-Length: @{[length($body)]}\b/,'HEAD exact full size';
    my $combined='';
    for (my $i=0;$i<length($body);$i+=256) {
        my ($p,$ph,$piece)=call_cgi($target,'guestbook','GET','','',HTTP_RANGE=>"bytes=$i-".($i+255));
        is $p,206,'partial response';$combined.=$piece;
    }
    is $combined,$body,'same snapshot across split GETs';
    my ($html,undef,$markup)=call_cgi($target,'guestbook','GET','','',HTTP_ACCEPT=>'text/html');
    is $html,200,'browser';like $markup,qr/Powered by Perl PETSGI/,'browser view';
    my ($form,undef,$prg)=call_cgi($target,'guestbook','GET','/P_SIGN_1_ABCDEF123456.PRG','');
    is $form,200,'native sign page';
    my ($nonce)=$prg=~/SIGN,1,([A-F0-9]{24})/;
    ok $nonce,'generated nonce';
    my $payload="SIGN,1,$nonce,TEST,HELLO,WORLD\r";
    my $before=$g->listing(1)->{total};
    my ($forbidden)=call_cgi($target,'guestbook','GET','/WRITE.SEQ',$payload);
    is $forbidden,405,'GET cannot write';
    my ($written)=call_cgi($target,'guestbook',$target eq 'c64'?'POST':'PUT','/WRITE.SEQ',$payload);
    is $written,200,'sequential write accepted';
    my ($again)=call_cgi($target,'guestbook','POST','/WRITE.SEQ',$payload);
    is $again,200,'retry accepted';is $g->listing(1)->{total},$before+1,'only one record';
    my ($saved)=call_cgi($target,'guestbook','GET','/R_'.substr($nonce,0,12).'.PRG','');
    is $saved,200,'receipt PRG';
    my $record=$g->listing(1)->{records}[0];
    is $record->{platform},$target,'server stamps profile';
    is $record->{interface},'meatloaf','server stamps access method';
}
for my $kind (qw(santa guestbook)) {
    my ($status,$h,$body)=call_cgi('c128',$kind,'GET','/CACHE.PRG','');
    is $status,200,"$kind optional native cache";
    is unpack('v',$body),0x1c01,'native address';
    like $body,qr/OPTIONAL 1764 CACHE/,'consent before cache';
    my ($head,$hh,$none)=call_cgi('c128',$kind,'HEAD','/CACHE.PRG','');
    is $head,200,'cache HEAD';is $none,'','empty HEAD';
    my $combined='';
    for (my $i=0;$i<length($body);$i+=1024) {
        my ($part,undef,$piece)=call_cgi('c128',$kind,'GET','/CACHE.PRG','',HTTP_RANGE=>"bytes=$i-".($i+1023));
        is $part,206,'range';$combined.=$piece;
    }
    is $combined,$body,'cache range reassembly exact';
    my ($next,undef,$screen)=call_cgi('c128',$kind,'GET','/C_LIST_1_abcdef123456.PRG','');
    is $next,200,'cache handoff route';
    like $screen,qr/ABCDEF123456/,'incoming tag present';
    my ($normal,undef,$old)=call_cgi('c128',$kind,'GET','','');
    is $normal,200,'ordinary root';unlike $old,qr/OPTIONAL 1764 CACHE/,'normal flow is unchanged';
    my ($bad)=call_cgi('c64',$kind,'GET','/CACHE.PRG','');
    is $bad,404,'not supported in C64/GO64';
    ($bad)=call_cgi('c64',$kind,'GET','/C_LIST_1_abcdef123456.PRG','');
    is $bad,404,'no C64 handoff';
    ($bad)=call_cgi('c128',$kind,'POST','/CACHE.PRG','foo');
    is $bad,405,'cache cannot mutate server';
}
done_testing;
