package PETSGI::App::PETSanta;
use strict;
use warnings;
use parent 'PETSGI::Application';
use PETSGI::App::Santa;
use PETSGI::Materializer::File;
use PETSGI::Page qw(page theme heading text rule status cursor_menu item back);
use PETSGI::Resource;
use PETSGI::Target::PET40::Christmas qw(tree_banner jingle_bells);

sub new {
    my ($class,%args)=@_;
    my $db=delete $args{db} or die "SQLite database required\n";
    my $cache=delete $args{cache};
    my $self=$class->SUPER::new(%args,
        model=>PETSGI::App::Santa->new(db=>$db,read_only=>1),
        ($cache ? (materializer=>PETSGI::Materializer::File->new(root=>$cache,ttl=>120)) : ()));
    $self->view(name=>'SANTA.PRG',render=>sub { $self->_render('list_1') });
    $self->view(name=>'JINGLE.PRG',listed=>0,render=>sub { jingle_bells($_[0],'WORKSHOP') });
    return $self;
}

sub _lookup {
    my ($self,$request)=@_;
    my $resource=$self->SUPER::_lookup($request); return $resource if $resource;
    my $name=$self->_canonical($request->resource // '');
    return unless $name =~ /\A(LIST_[1-9]\d{0,2}|LIST_FOCUS_[1-9]\d{0,5}|CHILD_[1-9]\d{0,5}_[1-9]\d{0,2}|WORKSHOP)\.PRG\z/
        && length($1)<=16;
    my $selector=lc $1;
    return PETSGI::Resource->new(name=>$name,listed=>0,role=>'VIEW',
        read=>sub { $self->_render($selector) });
}

sub _control {
    my ($key,$label,$to)=@_;
    return item(label=>"$key  $label",key=>$key,to=>$to);
}
sub _back { item(label=>'B/LEFT  BACK TO THE GOOD LIST',to=>back(page=>$_[0])) }
sub _mark { $_[0]==2?'[XX]':$_[0]==1?'[X-]':'[--]' }

sub _page {
    my ($self,$selector)=@_;
    my $d=$self->model->get($selector);
    return page {
        theme 'christmas';
        if ($d->{kind} eq 'ledger') {
            my @banner=tree_banner("SANTA'S GOOD LIST",'CHRISTMAS 2026','NORTH POLE LEDGER',
                sprintf('PAGE %d/%d [XX] TWICE',$d->{page},$d->{pages}),'READ-ONLY PET EDITION');
            heading shift @banner; text($_) for @banner;
            my @entries=map {
                item(label=>sprintf('%-25s %s',$_->{name},_mark($_->{checks})),
                     to=>join('_','child',$_->{id},$d->{page}))
            } @{$d->{records}};
            push @entries,_control('P','PREVIOUS PAGE',$d->{actions}{P}) if $d->{actions}{P};
            push @entries,_control('N','NEXT PAGE',$d->{actions}{N}) if $d->{actions}{N};
            push @entries,_control('W','SANTA\'S WORKSHOP','workshop'),_control('Q','QUIT',undef);
            text 'UP/DOWN-RETURN  N/P PAGE W/Q';
            cursor_menu {selected=>$d->{selected}}, @entries;
        } elsif ($d->{kind} eq 'letter') {
            my $r=$d->{record};
            my @banner=tree_banner('A LETTER TO SANTA','SPECIAL DELIVERY','NORTH POLE','CHRISTMAS 2026','MERRY CHRISTMAS!');
            heading shift @banner; text($_) for @banner;
            text ''; text "DEAR SANTA, MY NAME IS"; heading $r->{name};
            text ''; text 'MY CHRISTMAS WISHES:';
            text '1. '.($r->{toy1}||'(OPEN)');
            text '2. '.($r->{toy2}||'(OPEN)');
            text ''; status 'SANTA\'S CHECKS: '._mark($r->{checks});
            text $r->{checks}==2?'READY FOR THE SLEIGH!':$r->{checks}==1?'ONE MORE CHECK TO GO.':'AWAITING BOTH CHECKS.';
            text ''; text 'READ-ONLY PET EDITION';
            cursor_menu {}, _back('list_focus_'.$r->{id});
        } elsif ($d->{kind} eq 'workshop') {
            my $t=$d->{stats};
            my @banner=tree_banner("SANTA'S WORKSHOP",'CHRISTMAS EVE','PREPARATION REPORT','NORTH POLE','MERRY CHRISTMAS!');
            heading shift @banner; text($_) for @banner; text '';
            text "CHILDREN          $t->{total}";
            text "TOYS ASSIGNED     $t->{toys}";
            text "CHECKED TWICE     $t->{ready}";
            text "CHECKED ONCE      $t->{once_count}";
            text "AWAITING CHECKS   $t->{unchecked}";
            text '';
            my $n=$t->{total}?int(30*$t->{ready}/$t->{total}):0;
            text '['.('*' x $n).('.' x (30-$n)).']';
            text '             SLEIGH READINESS';
            text ''; text 'READ-ONLY PET EDITION';
            cursor_menu {}, _back('list_1'),_control('J','PLAY JINGLE BELLS','jingle');
        } else {
            heading 'NORTH POLE MESSAGE'; text($d->{message});
            cursor_menu {}, _back('list_1');
        }
    };
}

sub _render {
    my ($self,$selector)=@_;
    my $unit=$self->target->default_device;
    return $self->target->render($self->_page($selector),action=>sub {
        my ($to)=@_; die "invalid PET destination\n" unless $to =~ /\A[a-z0-9_]{1,16}\z/;
        return 'LOAD"'.uc($to).'",'.$unit;
    });
}
1;
