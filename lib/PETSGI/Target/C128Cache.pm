package PETSGI::Target::C128Cache;
use strict;
use warnings;
use Digest::SHA qw(sha256_hex);
use PETSGI::Target::C128Forms;
use PETSGI::BASIC::Program;

# Only explicitly requested native cache clients contain these routines.
# 16 KiB lease: 192-byte handoff at $C000, six 2560-byte direct-mapped
# page slots from $C400. Every block transfer stays in REU bank zero.
sub render {
    my ($class,$d,%o)=@_;
    my $s=$o{app} eq 'santa';
    my $list=$d->{kind} eq 'ledger' || $d->{kind} eq 'list';
    my $detail=$d->{kind} eq 'letter' || $d->{kind} eq 'detail';
    die 'unsupported cache view' unless $list || $detail;
    my $title=$s?"SANTA'S GOOD LIST":"CHRISTMAS GUESTBOOK";
    my $p=PETSGI::Target::C128Forms->render_list($list?$d:{
        kind=>$s?'ledger':'list',title=>$title,page=>1,pages=>1,records=>[]
    },%o,program=>1);
    my $set=sub {
        my ($n,$v)=@_;
        my ($l)=grep {$_->[0]==$n} @{$p->lines};
        $l ? ($l->[1]=$v) : $p->line($n,$v);
    };
    $set->(7,'DIM NM$(25),D1$(25),D2$(25),D3$(25),D4$(25),ID$(25),CF$(12),CR$(12),RA(25),RV(25)');
    $set->(8,'IF CT=0 THEN 10');
    $set->(9,'RESTORE 2000:FOR J=1 TO CT:READ RA(J),CH$:RV(J)=VAL(LEFT$(CH$,8)):CD$=MID$(CH$,9):GOSUB 6400:NM$(J)=CF$(1):D1$(J)=CF$(2):D2$(J)=CF$(3):D3$(J)=CF$(4):D4$(J)=CF$(5):ID$(J)=CF$(6):NEXT');
    # Each immutable generated list row is already in the wire cache format,
    # in a quoted DATA item. Store directly from this owned program RAM.
    my @row;
    for my $l (@{$p->lines}) {
        next unless $l->[0]>=2000 && $l->[0]<2100;
        my @v=$l->[1]=~/"([^"]*)"/g;
        die 'bad row DATA' unless @v==6;
        my $payload=join('|',@v).'|';
        die 'oversized cache row' if length($payload)>184;
        $payload.= ' ' x (184-length($payload));
        my $i=0;my $sum=0;$sum+=(++$i)*$_ for unpack('C*',$payload);
        my $packed=sprintf('%08d',$sum).$payload;
        $l->[1]='DATA 00000,"'.$packed.'"';
        push @row,[$l,$packed];
    }
    $set->(10,'GOSUB 6000:GOSUB 6600:GOTO 100');
    $set->(104,'PRINT "PAGE";CP;"/";PG;" CACHE";FP;"-";LP;');
    $set->(105,'PRINT:PRINT "UP/DOWN  RETURN OPEN  F FIND"');
    $set->(152,'IF CE=1 THEN PRINT "REU H";HH;" M";HM;" E";HE;" V STATS";:ELSE PRINT "REU OFF";');
    $set->(153,'GETKEY K$');
    $set->(154,'IF K$="Q" THEN WINDOW 0,0,W-1,24:SCNCLR:END');
    $set->(155,'IF K$="R" THEN CL$=TG$:D$="LIST_"+MID$(STR$(CP),2):GOTO 900');
    $set->(170,'IF K$="V" THEN 380');
    $set->(171,'GOTO 153');
    $set->(320,'GOSUB 6800:IF CV=1 THEN 100');
    $set->(321,'D$="LIST_"+MID$(STR$(NP),2):GOTO 900');
    $set->(380,'WINDOW 0,0,W-1,24:SCNCLR:PRINT "REU CACHE STATISTICS"');
    $p->lines(<<'BASIC');
381 PRINT "LEASE: 16 KIB / 6 PAGE SLOTS"
382 PRINT "ENABLED";CE;" HITS";HH;" MISSES";HM
383 PRINT "REPLACEMENTS";HE;" LAST TICKS";HT
384 PRINT "HITS AVOID A NETWORK LOAD"
385 PRINT "PROGRAM FREE";FRE(0)
386 PRINT "VARIABLE FREE";FRE(1)
387 IF CE=1 THEN GOSUB 6900:PRINT "VALID SLOT HEADERS";OC;"OF 6"
388 PRINT "ANY KEY":GETKEY K$:GOTO 100
BASIC
    # Preserve ordinary application selectors for mutation forms. Leaving
    # for any unsupported view relinquishes this session before LOAD.
    $set->(900,'IF CE=0 THEN 905');
    $set->(901,'IF LEFT$(D$,5)="LIST_" OR LEFT$(D$,6)="CHILD_" OR LEFT$(D$,6)="ENTRY_" THEN GOSUB 6500:IF CV=1 THEN D$="C_"+D$+"_"+TG$:GOTO 910');
    $set->(905,'D$="P_"+D$+"_"+TG$');
    # Use a fresh session on R. The handoff is one-use, consumed at entry.
    my $origin=substr(sha256_hex($o{url}."\0".$o{app}),0,16);
    my $gen=$o{generation};
    die 'bad generation' unless $gen =~ /\A[a-f0-9]{16}\z/;
    my $tag=$o{incoming}//'';
    my $selector=$o{selector}//'';
    die 'bad handoff' unless $tag =~ /\A(?:[a-f0-9]{12})?\z/ && $selector =~ /\A[a-z0-9_]{0,31}\z/;
    $set->(6000,'CA=00000:MA=00000:MB=00000:CO$="'.uc($origin).'":CG$="'.uc($gen).'"');
    $set->(6001,'CI$="'.uc($tag).'":CN$="'.uc($selector).'"');
    $p->lines(<<'BASIC');
6002 CE=0:SLOW:BANK 15:IF (PEEK(54534) AND 192)<>0 THEN RETURN
6003 BANK 0:IF PEEK(CA-1)<>34 OR PEEK(MA-1)<>143 THEN BANK 15:RETURN
6004 FOR CJ=0 TO 191:IF PEEK(CA+CJ)<>65 THEN BANK 15:RETURN
6005 NEXT:BANK 15:CB=49152:RESTORE 9950:FOR CI=0 TO 120:READ CX:BANK 0:POKE MA+CI,CX:BANK 15:NEXT
6006 IF CI$<>"" THEN 6050
6007 WINDOW 0,0,W-1,24:SCNCLR
6008 PRINT "OPTIONAL 1764 CACHE"
6009 PRINT "BANK 0: $C000-$FFFF (16 KIB)"
6010 PRINT "EXISTING DATA THERE IS OVERWRITTEN."
6011 PRINT "USE ONLY A DISPOSABLE REU REGION."
6012 PRINT "Y ENABLE, ANY OTHER KEY CONTINUES"
6013 GETKEY K$:IF K$<>"Y" THEN RETURN
6014 CL$=TG$:CD$="X|"+CO$+"|"+CL$+"|"
6015 EX$=CD$:GOSUB 6200:GOSUB 6300
6016 IF CV=1 AND LEFT$(CD$,LEN(EX$))=EX$ THEN CE=1
6017 RETURN
6050 GOSUB 6300:IF CV=0 THEN RETURN
6051 GOSUB 6400
6052 IF CF$(1)<>"H" OR CF$(2)<>CO$ OR CF$(5)<>CI$ OR CF$(6)<>CN$ THEN RETURN
6053 CL$=CF$(3):IF LEN(CL$)<>12 THEN RETURN
6054 BP=VAL(CF$(7)):BI$=CF$(8):HH=VAL(CF$(9)):HM=VAL(CF$(10)):HE=VAL(CF$(11))
6055 IF CF$(4)<>CG$ THEN CL$=TG$
6056 CD$="X|"+CO$+"|"+CL$+"|":EX$=CD$:GOSUB 6200:GOSUB 6300
6057 IF CV=1 AND LEFT$(CD$,LEN(EX$))=EX$ THEN CE=1
6058 RETURN
6200 CV=0:LN=LEN(CD$):IF LN>184 THEN RETURN
6201 CS=16*(184*185-LN*(LN+1))
6202 FOR CI=1 TO LN:CS=CS+CI*ASC(MID$(CD$,CI,1)):NEXT
6203 CH$=RIGHT$("00000000"+MID$(STR$(CS),2),8)+CD$
6204 BANK 0:SYS MA+105:FOR CI=1 TO LEN(CH$):POKE CA+CI-1,ASC(MID$(CH$,CI,1)):NEXT
6205 BANK 15:STASH 192,CA,CB,0
6206 BANK 0:SYS MA+99:BANK 15:CV=1:RETURN
6300 CV=0:BANK 15:FETCH 192,CA,CB,0
6301 BANK 0:SYS MA:CY=PEEK(MB):CS=PEEK(MB+1)+256*PEEK(MB+2)+65536*PEEK(MB+3):BANK 15
6302 IF CY=0 THEN 6306
6303 RESTORE 1800:READ CH$
6304 IF VAL(LEFT$(CH$,8))<>CS THEN 6306
6305 CD$=MID$(CH$,9):CV=1
6306 CH$="":BANK 0:SYS MA+99:BANK 15:RETURN
6400 FOR CK=1 TO 12:CF$(CK)="":NEXT:CK=1:CX=1
6401 CY=INSTR(CD$,"|",CX):IF CY=0 OR CK>12 THEN RETURN
6402 CF$(CK)=MID$(CD$,CX,CY-CX):CX=CY+1:CK=CK+1:GOTO 6401
6500 CB=49152
6501 CD$="H|"+CO$+"|"+CL$+"|"+CG$+"|"+TG$+"|"+D$+"|"+MID$(STR$(CP),2)+"|"+SI$+"|"
6502 CD$=CD$+MID$(STR$(HH),2)+"|"+MID$(STR$(HM),2)+"|"+MID$(STR$(HE),2)+"|"
6503 EX$=CD$:GOSUB 6200:GOSUB 6300
6504 IF CV=1 AND LEFT$(CD$,LEN(EX$))=EX$ THEN RETURN
6505 CV=0:CE=0:RETURN
6600 IF CE=0 OR CT=0 THEN RETURN
6601 TT=TI:FOR CJ=FP TO LP
6602 CSLOT=CJ-1-6*INT((CJ-1)/6):BS=50176+2560*CSLOT:CB=BS:GOSUB 6300
6603 CN=CT-(CJ-FP)*PP:IF CN>PP THEN CN=PP
6604 IF CV=0 THEN 6608
6605 GOSUB 6400
6606 IF CF$(1)="S" AND CF$(2)=CL$ AND CF$(3)=CG$ AND VAL(CF$(4))=CJ AND VAL(CF$(5))=CN AND VAL(CF$(7))>0 THEN 6620
6607 IF CF$(1)="S" AND CF$(2)=CL$ AND CF$(3)=CG$ THEN HE=HE+1
6608 CD$="X|":CB=BS:GOSUB 6200:ZA=0
6609 FOR CR=1 TO CN
6610 J=(CJ-FP)*PP+CR
6611 BANK 15:CB=BS+192*CR:STASH 192,RA(J),CB,0
6614 ZA=ZA+RV(J):NEXT
6615 CB=BS:CD$="S|"+CL$+"|"+CG$+"|"+MID$(STR$(CJ),2)+"|"+MID$(STR$(CN),2)+"|"+MID$(STR$(PG),2)+"|"+MID$(STR$(ZA),2)+"|"
6616 GOSUB 6200
6620 NEXT:HT=TI-TT:IF HT<0 THEN HT=HT+5184000
6621 RETURN
6800 CV=0:IF CE=0 THEN RETURN
6801 TT=TI:HM=HM+1:CSLOT=NP-1-6*INT((NP-1)/6):BS=50176+2560*CSLOT
6802 CB=BS:GOSUB 6300:IF CV=0 THEN RETURN
6803 GOSUB 6400:CV=0
6804 IF CF$(1)<>"S" OR CF$(2)<>CL$ OR CF$(3)<>CG$ OR VAL(CF$(4))<>NP THEN RETURN
6805 CN=VAL(CF$(5)):GP=VAL(CF$(6)):IF CN<1 OR CN>PP OR CN<>INT(CN) OR GP<NP OR GP>999 THEN RETURN
6806 ZC=VAL(CF$(7)):ZA=0:FOR CR=1 TO CN:CB=BS+192*CR:GOSUB 6300:IF CV=0 THEN 6890
6807 ZA=ZA+CS:CR$(CR)=CD$:GOSUB 6400:IF LEN(CF$(1))>38 OR LEN(CF$(2))>38 OR LEN(CF$(3))>38 OR LEN(CF$(4))>38 OR LEN(CF$(5))>38 THEN 6890
6808 IF LEN(CF$(6))<1 OR LEN(CF$(6))>9 OR VAL(CF$(6))<1 THEN 6890
6809 FOR CK=1 TO LEN(CF$(6)):CX=ASC(MID$(CF$(6),CK,1)):IF CX<48 OR CX>57 THEN 6890
6810 NEXT:NEXT:IF ZA<>ZC THEN 6890
6811 FP=NP:LP=NP:CT=CN:PG=GP:M=1
6812 FOR CR=1 TO CN:CD$=CR$(CR):GOSUB 6400
6813 NM$(CR)=CF$(1):D1$(CR)=CF$(2):D2$(CR)=CF$(3):D3$(CR)=CF$(4):D4$(CR)=CF$(5):ID$(CR)=CF$(6)
6814 IF ID$(CR)=BI$ THEN M=CR
6815 NEXT:BI$="":HH=HH+1:HM=HM-1:CV=1:HT=TI-TT:IF HT<0 THEN HT=HT+5184000
6816 RETURN
6890 CB=BS:CD$="X|":GOSUB 6200:CV=0:RETURN
6900 OC=0:FOR SL=0 TO 5:CB=50176+2560*SL:GOSUB 6300
6901 IF CV=1 THEN GOSUB 6400:IF CF$(1)="S" AND CF$(2)=CL$ AND CF$(3)=CG$ THEN OC=OC+1
6902 NEXT:RETURN
BASIC
    # C128 BASIC variables have two significant characters. CSLOT would
    # alias CS (checksum); use SL. Split long literal padding into a
    # generated string expression which is within the BASIC line limit.
    for my $l (@{$p->lines}) {$l->[1]=~s/\bCSLOT\b/SL/g}
    # Fill pad only after accepting the known scratch location.
    # Cache handoff remembers selected record ID only for a read-only
    # detail transition. Explicit noncache mutation routes get no handoff.
    $set->(6500,'CB=49152:SI$="":IF CT>0 THEN SI$=ID$(M)');
    if ($detail) {
        $set->(10,'GOSUB 6000:GOTO 1100');
        my $n=1100;
        my $clean=sub {my $x=uc($_[0]//'');$x=~s/[^A-Z0-9 .,!?'*+():\/=\[\]\-]/?/g;substr($x,0,38)};
        $p->line($n++,'WINDOW 0,0,W-1,24:SCNCLR');
        $p->print_line($n++,$clean->($d->{title}));
        my $r=$d->{record};
        for my $v ($s?($r->{name},'TOY 1: '.($r->{toy1}||'(OPEN)'),'TOY 2: '.($r->{toy2}||'(OPEN)'),"CHECKS: $r->{checks} OF 2"):
          ($r->{alias},$r->{message1},$r->{message2},PETSGI::App::Guestbook::origin_label($r),$r->{created})) {
            $p->print_line($n++,$clean->($v));
        }
        my ($back)= $s ? map {$_->[2]} grep {$_->[0] eq 'B'} @{$d->{choices}} : $d->{back};
        die 'bad back' unless $back =~ /\Alist_(?:focus_)?[1-9][0-9]{0,8}\z/;
        $p->print_line($n++,'B / RETURN BACK  Q QUIT');
        for my $ch (@{$d->{choices}||[]}) {next if $ch->[0] eq 'B';$p->print_line($n++,$clean->($ch->[0].' '.$ch->[1]))}
        $p->line(1150,'GETKEY K$');
        $p->line(1151,'IF K$="Q" THEN END');
        $p->line(1152,'IF K$="B" OR K$=CHR$(13) OR K$=CHR$(157) THEN 1180');
        my $k=1160;
        for my $ch (@{$d->{choices}||[]}) {next if $ch->[0] eq 'B';$p->line($k++,'IF K$="'.$ch->[0].'" THEN D$="'.uc($ch->[2]).'":GOTO 905')}
        $p->line(1170,'GOTO 1150');
        $p->lines(<<'BASIC');
1180 NP=BP:IF NP<1 OR NP>999 THEN 1182
1181 GOSUB 6800:IF CV=1 THEN 100
BASIC
        $p->line(1182,'D$="'.uc($back).'":GOTO 905');
    }
    # This scratch is data only, never executed. The 8502 helper checks
    # printable non-quote bytes before BASIC READ, calculates weighted sum
    # and restores scratch. Its own code/result bytes live in a separate REM.
    # Source: tools/c128-cache-check.asm; compiled by 64tass, no build-time
    # assembler dependency. Only absolute operands are relocated.
    my $hex='0878a9008d67458d68458d69458d6a458d6b458d6c45a2bfbd5634c9209042c97fb03ec922f03ae0089026186d6b458d6b459003ee6c4518ad68456d6b458d6845ad69456d6c458d6945900dee6a45d008c930900cc93ab008cae0ffd0baee674528600878a941d0040878a920a2bf9d5634cae0ffd0f82860';
    my $code=pack('H*',$hex);
    $p->line(1800,'DATA "'.('A'x192).'"');
    $p->line(1810,'REM'.('B'x127));
    my @op=unpack('C*',$code);
    my $n=9950;
    while (@op) {my @part=splice(@op,0,20);$p->line($n++,'DATA '.join(',',map {sprintf "%03d",$_} @part))}
    my $raw=$p->prg;
    my $i=index($raw,'"'.('A'x192).'"');
    my $j=index($raw,"\x8f".('B'x127)."\0");
    die 'scratch missing' if $i<0 || $j<0;
    my ($ca,$ma)=map {$p->start+$_-1} ($i,$j);
    my $mb=$ma+121;
    # STASH/FETCH use the system DMA map; keep every DMA buffer in
    # the unoverlaid lower program area, below BASIC ROM at $4000.
    die 'DMA scratch above lower RAM' if $ca+192>0x4000 || $mb+6>0x4000;
    my ($l)=grep {$_->[0]==6000} @{$p->lines};
    $l->[1]=~s/CA=00000:MA=00000:MB=00000/sprintf("CA=%05d:MA=%05d:MB=%05d",$ca,$ma,$mb)/e;
    for my $row (@row) {
        my $k=index($raw,'"'.$row->[1].'"');
        die 'row DATA address missing' if $k<0;
        die 'DMA row above lower RAM' if $p->start+$k-1+192>0x4000;
        $row->[0][1]=~s/DATA 00000/sprintf("DATA %05d",$p->start+$k-1)/e;
    }
    $code=~s/\x56\x34/pack('v',$ca)/ge;
    $code=~s/([\x67-\x6c])\x45/pack('v',$mb+ord($1)-0x67)/ge;
    @op=unpack('C*',$code);
    for my $l (sort {$a->[0]<=>$b->[0]} grep {$_->[0]>=9950 && $_->[0]<10000} @{$p->lines}) {
        my @part=splice(@op,0,20);
        $l->[1]='DATA '.join(',',map {sprintf "%03d",$_} @part);
    }
    my $bytes=$p->prg;
    die 'scratch moved' unless length($bytes)==length($raw);
    die 'cache program too large' if length($bytes)>16384;
    return $bytes;
}
1;
