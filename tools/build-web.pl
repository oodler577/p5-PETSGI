#!/usr/bin/env perl
use 5.016;
use strict;
use warnings;
use utf8;
use FindBin qw($Bin);
use File::Path qw(make_path);
use File::Basename qw(dirname);
use Getopt::Long qw(GetOptions);
use JSON::PP qw(decode_json);

my $web = "$Bin/../web";
my $demo_shortcodes;
my ($out,$origin) = ("$web/public", undef);
GetOptions('output=s'=>\$out,'origin=s'=>\$origin,'demo-shortcodes!'=>\$demo_shortcodes) or die "Invalid options\n";
sub read_file {
    my ($file,$mode)=@_;
    open my $fh,$mode,$file or die "$file: $!";
    local $/; return <$fh>;
}
my $data=decode_json(read_file("$web/applications.json",'<:raw'));
my $standalone=decode_json(read_file("$web/standalone-examples.json",'<:raw'));
my %by_app=map { $_->{app} => $_ } grep {$_->{app}} @$standalone;
my $reference=$data->{origin};
$demo_shortcodes //= !defined($origin) || $origin eq $data->{origin};
$origin //= $data->{origin};
delete $_->{shortcode} for grep { !$demo_shortcodes } @{$data->{apps}};
$origin =~ s{/$}{};
die "Expected an HTTP origin, optionally with a site path\n"
    unless $origin =~ m{\Ahttp://[A-Za-z0-9.-]+(?::[0-9]{1,5})?(?:/[A-Za-z0-9_-]+)*\z};
(my $host=$origin)=~s{\Ahttp://}{};
my $template=read_file("$web/templates/page.html",'<:encoding(UTF-8)');
sub esc { my $v=shift // ''; $v=~s/&/&amp;/g;$v=~s/</&lt;/g;$v=~s/>/&gt;/g;$v=~s/"/&quot;/g;$v=~s/'/&#39;/g;return $v }
sub html_link { my ($href,$label,$class)=@_;return '<a href="'.esc($href).'"'.($class?' class="'.esc($class).'"':'').'>'.esc($label).'</a>' }
sub write_text {
    my ($name,$content)=@_; my $path="$out/$name";
    make_path(dirname($path));
    open my $fh,'>:encoding(UTF-8)',$path or die "$path: $!";
    print {$fh} $content; close $fh or die "$path: $!";
}
sub page {
    my ($name,$title,$body)=@_;
    my $root='../' x (()=$name =~ m{/}g);
    my %v=(title=>esc($title),root=>$root,body=>$body);
    (my $html=$template)=~s/\{\{(\w+)\}\}/$v{$1}/ge;
    write_text($name,$html);
}
sub connect_link { my ($a,$root)=@_;return html_link($root.'cgi-bin/'.$a->{cgi},'Connect / CGI','button') }
sub view_link {
    my ($a,$root)=@_;return '' unless $a->{view};
    return html_link($root.'cgi-bin/web/'.$a->{view}.'.cgi',$a->{view} eq 'santa'?"View Santa's List":"View Guest Book");
}
sub assets {
    my ($a,$root)=@_;
    return '' unless $a->{prg};
    return html_link($root.'downloads/'.$a->{zip},'ZIP').' '.'<a download href="'.esc($root.'downloads/'.$a->{prg}).'">PRG</a>';
}
sub shortcode {
    my ($a)=@_;
    return '' unless $a->{shortcode};
    return '<br><small>Shortcode: <code>ML:'.esc($a->{shortcode}).'</code></small>';
}
sub iec_client {
    my ($a,$root)=@_;
    return html_link($root.'cgi-bin/'.$a->{cgi}.'?download=1','Generated PRG').
        ($a->{bootstrap}?' · '.html_link($root.'x16/meatloaf/'.$a->{bootstrap},'BASIC bootstrap'):'');
}
sub standalone_link {
    my ($a,$root)=@_;
    my $e=$by_app{$a->{cgi}} or return '';
    return '<br><small>'.html_link("$reference/downloads/standalone/$e->{id}.cgi",'Single-file CGI download').
        ' · '.html_link($root.'shared-hosting/index.html#examples','Deploy it').
        ($e->{configure_directory}?' (directory required)':$e->{id} eq 'x16-conference'?' (intro only)':$e->{id} eq 'x16-serial-music'?' (music only)':'').'</small>';
}
sub app_table {
    my ($apps,$root)=@_;
    return '<div class="table-wrap"><table><thead><tr><th scope="col">Application</th><th scope="col">Connect and explore</th><th scope="col">Client</th></tr></thead><tbody>'.
        join('',map { '<tr><td><strong>'.esc($_->{title}).'</strong><br><small>'.esc($_->{description}).'</small></td><td class="links">'.connect_link($_,$root).' '.view_link($_,$root).shortcode($_).standalone_link($_,$root).'</td><td>'.($_->{prg}?assets($_,$root):$_->{unit}?'Device '.esc($_->{unit}).'<br>'.html_link($root.'cgi-bin/'.$_->{cgi}.'?file='.$_->{program}.'.PRG','Generated PRG'):iec_client($_,$root)).'</td></tr>' } @$apps).
        '</tbody></table></div>';
}
my $home=qq{<section class="hero"><div><p class="kicker">Perl · Commodore · Native BASIC</p><h1>Applications for Commodore computers</h1><p class="lede">Choose a machine, download a client, and connect to live Perl CGI applications. PETSGI generates the BASIC programs your computer loads and runs.</p><div class="actions"><a class="button" href="#applications">Browse applications</a><a class="button secondary" href="#live">View live data</a><a class="button secondary" href="shared-hosting/index.html">Host your own CGI</a></div></div><figure><img src="assets/x16-santa.png" alt="Santa's Good List running in the X16 emulator" width="624" height="464"><figcaption>A shared SQLite application running as native X16 BASIC.</figcaption></figure></section>
<section id="applications"><h2>Choose your machine and connection</h2><div class="grid">};
for my $p (@{$data->{platforms}}) {
    my @apps=grep {$_->{platform} eq $p->{id}} @{$data->{apps}};
    $home.='<article class="card"><p class="status">'.esc($p->{status}).'</p><h3>'.esc($p->{machine}).'</h3><strong>'.esc($p->{interface}).'</strong><p>'.esc($p->{description}).'</p>'.html_link("$p->{id}/index.html",scalar(@apps).(@apps==1?' application':' applications').' & setup','button').'</article>';
}
$home.=q{</div></section><section id="live"><h2>Explore live applications</h2><div class="grid">
<article class="card"><h3>Santa's Good List</h3><p>Read the shared fictional ledger. Add and edit letters from the X16 or write-enabled PET client.</p><div class="actions"><a class="button" href="cgi-bin/web/santa.cgi">View Santa's List</a><a href="cgi-bin/x16/serialcard/santa.cgi">Connect on X16</a><a href="cgi-bin/pet40/petdisk-max/santa-write.cgi">Connect on PET</a></div></article>
<article class="card"><h3>Christmas Guestbook</h3><p>Read the shared community guestbook. Leave a greeting from the X16 or write-enabled PET client.</p><div class="actions"><a class="button" href="cgi-bin/web/guestbook.cgi">View Guest Book</a><a href="cgi-bin/x16/serialcard/guestbook.cgi">Sign on X16</a><a href="cgi-bin/pet40/petdisk-max/guestbook.cgi">Sign on PET</a></div></article>
</div></section><section><h2>All applications by platform</h2>};
for my $p (@{$data->{platforms}}) {
    my @apps=grep {$_->{platform} eq $p->{id}} @{$data->{apps}};
    $home.='<h3>'.esc($p->{tag}).'</h3>'.app_table(\@apps,'');
}
$home.='<h2>Legacy and diagnostic URLs</h2><p class="muted">Kept for older clients. Use the platform-specific URLs for new applications.</p><ul>'.
 join('',map {'<li>'.html_link('cgi-bin/'.$_->{cgi},$_->{title}).'</li>'} @{$data->{legacy}}).'</ul></section>';
page('index.html','Application directory',$home);
my $starter=q{<p class="kicker">Shared hosting · No shell or CPAN required</p><h1>Run your first PETSGI CGI</h1><p class="lede">Upload one Perl file to a web host that supports CGI, check its output in your browser, then LOAD and RUN it on your Commander X16.</p>
<div class="actions"><a class="button" href="http://petsgi.org/downloads/PETSGI-HELLO-CGI.zip">Download starter ZIP</a><a class="button secondary" href="http://petsgi.org/cgi-bin/starter/hello.cgi?setup=1">Try the reference setup page</a><a href="http://petsgi.org/downloads/hello.cgi.txt" download="hello.cgi">Standalone CGI source</a></div>
<h2>Upload and check</h2><ol><li>Confirm your hosting provider supports Perl CGI and standard Perl 5.16 or later. Extract the ZIP locally.</li><li>Open the hosting File Manager. Upload <code>hello.cgi</code> to your site's CGI-enabled directory, often <code>public_html/cgi-bin</code>.</li><li>Set permissions to 755: owner read/write/execute, group and others read/execute. Do not use 777. Retain Unix LF line endings; change the first line only if your host specifies another Perl interpreter.</li><li>Open your own <code>http://YOUR-DOMAIN/cgi-bin/hello.cgi?setup=1</code> in a browser. Click Run connection check. It checks HTTP status, binary Content-Type, exact lengths, compression and X16 BASIC links. No CPAN or database is required.</li><li>Enable native Meatloaf in X16 For All Time. At READY, type the LOAD and RUN commands displayed on your setup page, adjusting unit 10 if needed.</li></ol>
<pre>LOAD"HTTP://YOUR-DOMAIN/CGI-BIN/HELLO.CGI",10
RUN</pre><p>Expected: HELLO FROM YOUR OWN WEB HOST! and POWERED BY PERL PETSGI. The serialcard loader also accepts the plain HTTP CGI URL via its URL editor.</p>
<h2>HTTP versus HTTPS</h2><p class="notice">The petsgi.org reference service is HTTP-only today. HTTP has no encryption or authenticated server identity; use it only for public, non-sensitive demos. HTTPS protects connections when certificates are validated. The serialcard loader requires HTTP, PETdisk MAX examples use HTTP, and Meatloaf TLS support depends on the device and firmware. The X16 emulator successfully loaded the standalone starter from an independent HTTPS shared host (x16files.com). Do not force HTTPS redirects until the actual client has been tested. Never enter sensitive or personal information into the HTTP demo.</p>
<h2>Troubleshooting</h2><ul><li>Raw Perl source: remove the script and ask your host to enable CGI.</li><li>403/500: check CGI support, 755 permissions, Perl path/version and the host's error log.</li><li>Browser works, LOAD fails: verify binary output, Content-Length, redirects, DNS, protocol and IEC unit. A browser pass is not an emulator or hardware pass.</li></ul>
<h2>For application authors</h2><p>Edit the two text lines in <code>sub greeting</code> near the end of the script; leave the embedded modules intact. For larger applications install PETSGI in a local Perl library. The curated build tool generates only the published examples. A general-purpose single-file application generator is planned but has not yet been released. See the <a href="https://github.com/oodler577/p5-PETSGI/blob/main/docs/SHARED-HOSTING.md">complete shared-hosting guide</a> and <a href="https://github.com/oodler577/p5-PETSGI/wiki">wiki</a>.</p>};
$starter.='<section id="examples"><h2>Single-file CGI examples</h2><p>Choose a prebuilt CGI for your target. Each download contains the application and its reviewed pure-Perl dependencies. No additional Perl modules are required at runtime on a standard supported Perl. The two file services require a directory of approved files. These are server CGIs, not emulator/client ZIPs.</p><div class="table-wrap"><table><thead><tr><th>Machine / interface</th><th>Application</th><th>Download</th></tr></thead><tbody>';
for my $e (@$standalone) {
    $starter.='<tr><td>'.esc($e->{platform}).'</td><td><strong>'.esc($e->{title}).'</strong>'.
        ($e->{notes}?'<br><small>'.esc($e->{notes}).'</small>':'').'</td><td>'.
        html_link("$reference/downloads/standalone/$e->{id}.cgi","$e->{id}.cgi",'button').
        ' '.html_link("$reference/cgi-bin/standalone/$e->{id}.cgi",'Try / instructions').'</td></tr>';
}
$starter.='</tbody></table></div><h3>Run your uploaded application</h3><p>Upload the downloaded .cgi with permission 755; open its URL in a browser for machine-specific instructions. Meatloaf: LOAD the exact CGI URL, then RUN. Serialcard: use the matching client PRG and its URL editor. PETdisk MAX: map the CGI in PETDISK.CFG and LOAD the named program on its configured device. Use HTTP for clients that do not support TLS.</p><h3>PHP-protocol file services</h3><p>Download meatloaf-files.cgi or petdisk-files.cgi. In File Manager create an administrator-controlled directory outside the public web root, place only approved files in it, then edit the CGI configuration at the end: replace <code>/home/ACCOUNT/petsgi-files</code> with your absolute directory path. Keep <code>$allow_write = 0</code> for public use. On the PET map unit 8 and use LOAD "$",8; on Meatloaf use a directory URL ending in / or the full URL of a named PRG. Never point the service at your whole account or enable writes on public endpoints. <a href="https://github.com/oodler577/p5-PETSGI/wiki/Shared-Hosting">Full configuration and upstream protocol details</a>.</p></section>';
$starter.='<section id="advanced"><h2>Advanced: build these examples</h2><p>From the extracted PETSGI 0.003 CPAN source archive, install the reviewed build-only dependencies listed in <a href="https://github.com/oodler577/p5-PETSGI/blob/main/docs/STANDALONE-EXAMPLES.md">the build guide</a>. Run:</p><pre>perl tools/pack-examples.pl --output ./standalone</pre><p>The command builds only the curated examples. A general-purpose tool to generate single-file PETSGI applications is planned, but has not yet been released. SQLite/XS, remote readers, and arbitrary application data are not embedded by this example builder.</p></section>';
page('shared-hosting/index.html','Host your own CGI',$starter);

for my $p (@{$data->{platforms}}) {
    my @apps=grep {$_->{platform} eq $p->{id}} @{$data->{apps}};
    my $root='../../';
    my $body='<p class="kicker">'.esc($p->{interface}).'</p><h1>'.esc($p->{machine}).'</h1><p class="lede">'.esc($p->{description}).'</p><p class="status">'.esc($p->{status}).'</p>';
    if ($p->{guide} eq 'x16') {
        $body.=q{<h2>Hardware and emulator</h2><p>Use the physical Serial &amp; ESP32 Network Card, or the R49 serial-network overlay in <a href="https://github.com/retrodores/x16-for-all-time/releases">X16 For All Time</a>. Select the serial card, 8 MHz 65C02 and 2 MB banked RAM. Emulator testing covers the demo applications; physical card testing is separate.</p>
<div class="actions"><a class="button" href="../../downloads/PETSGI-X16-ALL.zip">All X16 demo clients</a><a href="../../downloads/x16net.bin">x16net.bin driver</a><a href="https://github.com/oodler577/x16-emulator/releases/tag/serial-network-v0.2.1">R49 serial-network overlay</a><a href="https://github.com/retrodores/x16net">x16net project</a></div>
<h2>Run an application</h2><ol><li>Extract the app ZIP to a writable directory with its matching x16net.bin. Use that directory as the emulator filesystem, or copy both files to your hardware SD card.</li><li>Start the application PRG. Press Return at the welcome screen. To change endpoints, press U, type the HTTP CGI URL, then Return. Return again to connect.</li><li>For the physical card, configure networking using its firmware instructions. Use the corresponding PRG on your SD card.</li></ol><pre>x16emu -rom rom.bin -serialcard -fsroot . -prg PETSGI-X16.PRG -run</pre><p class="notice">The client loads executable BASIC and needs plain HTTP with valid binary Content-Length. Connect only to trusted endpoints.</p>};
    } elsif ($p->{guide} eq 'pet') {
        my $cfg="8,$host/cgi-bin/pet40/petdisk-max/petdisk.cgi\n9,$host/cgi-bin/pet40/petdisk-max/santa.cgi\n10,$host/cgi-bin/pet40/petdisk-max/conference.cgi\n11,$host/cgi-bin/pet40/petdisk-max/pilot.cgi\nssid,Your2.4GHzNetwork\npassword,YourWifiPassword\n";
        (my $write=$cfg)=~s{/santa\.cgi}{/santa-write.cgi};
        write_text("$p->{id}/PETDISK.CFG.example",$cfg);write_text("$p->{id}/PETDISK-WRITE.CFG.example",$write);
        (my $guestbook=$write)=~s{/petdisk\.cgi}{/guestbook.cgi};
        write_text("$p->{id}/PETDISK-GUESTBOOK.CFG",$guestbook);
        write_text("$p->{id}/PETSGI-GUESTBOOK.bat",join("\r\n",
          '@echo off','cd /d "%~dp0"',
          'start "" xpet.exe -default -model 4032 -directory "." -logfile PETSGI-GUESTBOOK.log -petdiskmaxcfg PETDISK-GUESTBOOK.CFG -petdiskmaxwrite8 -petdiskmaxwrite9',''));
        $body.=q{<h2>Hardware and emulator</h2><p>Connect PETdisk MAX to a Commodore PET with IEEE-488. Follow <a href="https://github.com/bitfixer/petdisk-max">Bitfixer's original hardware, power and microSD setup</a>. Use a 40-column BASIC 4.0 PET for these generated demos. The modified VICE PET 4032 emulator integrates the device firmware.</p>
<div class="actions"><a class="button" href="https://github.com/oodler577/vice-petdisk-max/releases/download/petdisk-max-0.1.0-beta.2/VICE-PETdisk-MAX-win64.zip">Download VICE beta 2 (Windows)</a><a href="https://github.com/oodler577/vice-petdisk-max/wiki">VICE PETdisk MAX instructions</a></div>
<h2>Configure your network disks</h2><p>Save the following as PETDISK.CFG in the firmware's configuration location. Replace the Wi-Fi placeholders on real hardware. VICE ignores those entries. Network lines omit the http:// prefix. Keep your actual credentials private. VICE supports network units 8–11. The sample uses unit 8 for the file service; on physical hardware replace that line with 8,SD0 to use the local SD card instead.</p>}.
        '<pre>'.esc($cfg).'</pre>'.q{<p><a href="PETDISK.CFG.example">Download read-only configuration</a> · <a href="PETDISK-WRITE.CFG.example">Download write-enabled configuration</a></p>
<p>Restart the device or emulator. For read-only VICE use PETSGI-FIRMWARE.bat. For the writable Santa use PETDISK-WRITE.CFG and PETSGI-SANTA-WRITE.bat, enabling writes on unit 9 only. Replace the old unit 9 mapping instead of adding a second one. Verify that the packaged script points at the selected configuration.</p><pre>LOAD"$",10
LIST
LOAD"HELLO",10
RUN

LOAD"START",11
RUN

LOAD"SANTA",9
RUN

LOAD"$",8
LIST
LOAD"HELLO",8
RUN</pre><p class="notice">VICE beta 2 supports the opt-in OPEN/PRINT#/CLOSE sequential form transaction. General BASIC SAVE and physical write interoperability are not certified by this demo.</p>
<h2>Sign the Christmas Guestbook on PET</h2>
<p>Read and sign the same guestbook as the X16. Since VICE supports units 8–11, the Guestbook configuration replaces the read-only file service on unit 8 and retains Santa (write-enabled), conference and pilot on 9–11. Download and extract the complete Windows Guestbook ZIP below, then run PETSGI-GUESTBOOK.bat. The ZIP includes the VICE beta 2 PET executable, DLLs, ROMs and runtime data. No separate VICE installation is required.</p>
<div class="actions"><a class="button" href="../../downloads/PETSGI-PET-GUESTBOOK.zip">Complete PET Guestbook ZIP (Windows)</a><a href="PETSGI-GUESTBOOK.bat" download>Guestbook Windows launcher</a><a href="PETDISK-GUESTBOOK.CFG" download>Guestbook CFG</a><a href="../../cgi-bin/pet40/petdisk-max/guestbook.cgi">Guestbook connection guide</a><a href="../../cgi-bin/web/guestbook.cgi">View Guest Book</a></div>
<pre>LOAD"GUESTBOOK",8
RUN</pre>
<p>Up/down and Return read a greeting; A signs, N/P page, R reloads, Q quits. Enter a nickname and one or two greeting lines, then Y to sign. DEL erases and left-arrow cancels. The screen confirms a server receipt. Keep your real Wi-Fi credentials private on physical hardware.</p>
<figure><img class="shot" src="../../assets/pet-guestbook.png" alt="PET 4032 guestbook receipt confirming a greeting was saved" width="640" height="400"><figcaption>Verified firmware-backed VICE signing with a disposable demo database.</figcaption></figure>
<h2>Use Perl in place of petdisk.php</h2><p>The <a href="https://github.com/bitfixer/petdisk-max/blob/main/www/petdisk.php">original PHP service</a> by Bitfixer serves network files. PETSGI includes a Perl CGI work-alike for PRG, SEQ and D64 access, directory and size queries, ranged reads, TIME and writes. The public unit 8 is read-only. For your own installation point PETSGI_PETDISK_ROOT at a dedicated private file directory; explicit private write configuration is documented in the project wiki. The PHP and Perl implementations have different security checks and error handling.</p>};
    } elsif ($p->{guide} eq 'meatloaf') {
        $body.=q{<h2>Native IEC emulator setup</h2><p>Use the R49 serial/network overlay with native Meatloaf support. Enable <code>-meatloaf</code> (device 10 by default). The 1541 can use device 9 and SD or HostFS usually uses 8. The two serial network cards are independent. Physical Meatloaf firmware compatibility remains experimental.</p>
<p>Download a BASIC bootstrap below and use Run once in X16 For All Time with Meatloaf enabled, or run the matching emulator command. Select device 10 for these bootstraps. No serialcard driver, SD scratch file or drive ROM is required.</p>
<pre>x16emu -rom rom.bin -meatloaf -bas PETSGI-MEATLOAF-SANTA.bas</pre><h2>Load directly from BASIC</h2>};
        if ($demo_shortcodes) {
        $body.='<h3>Registered Meatloaf shortcodes</h3><pre>'.esc(join("\n\n", map {'LOAD"ML:'.$_->{shortcode}.'",10'."\nRUN"} grep {$_->{shortcode}} @apps)).'</pre>';
        $body.='<p>These four shortcodes resolve through Meatloaf. X16HELLO uses conference.cgi/HELLO.PRG; X16PETSGI now loads the executable demo. The previous read-only directory is explicitly available at <code>conference.cgi/DISK/</code>.</p>';
        }
        $body.='<h3>Direct CGI URLs</h3>';
        my @commands;
        for my $a (@apps) {
            my $url=$origin.'/cgi-bin/'.$a->{cgi};
            $url.='/'.$a->{resource} if $a->{resource};
            my $text='LOAD"'.uc($url).'",10'. "\nRUN\n";
            write_text("$p->{id}/$a->{bootstrap}",$text);
            push @commands,$text;
        }
        $body.='<pre>'.esc(join("\n",@commands)).'</pre>'.q{<p>To use another unit for Santa or Guestbook, add <code>?UNIT=8</code> (or the selected unit) to the URL and use the same LOAD device. The server carries the unit through subsequent screens. Forms are submitted with explicit HTTP POST; they share the existing serialcard databases. Only use trusted application URLs.</p><p><a href="https://github.com/oodler577/p5-PETSGI/wiki/Meatloaf-CGI-Development">Developer documentation</a> · <a href="https://github.com/oodler577/x16-emulator/blob/serial-network-iec-meatloaf/IEC.md">IEC overlay options and limitations</a></p>};
    } elsif ($p->{guide} eq 'iec') {
        $body.=q{<h2>Experimental IEC test bench</h2><p>Configure a network-connected Meatloaf IEC device for your computer. Use its actual IEC unit number (8 in the examples). A normal emulated 1541 is not a Meatloaf device. Check the upstream <a href="https://meatloaf.cc/">Meatloaf project</a> for compatible firmware and instructions. The server generates a native BASIC program for this target; it does not emulate the client.</p><p class="notice">These profiles are initial test endpoints, not a hardware-support claim. VIC-20 tests target unexpanded memory; C128 tests target native 40-column mode, not GO64. Use correct memory configuration before loading. No shortcodes have been registered for these platforms yet.</p><h2>Load directly from BASIC</h2><p>Type LOAD, then RUN. Change 8 to the actual Meatloaf unit. Use the displayed HTTP URL; only load executable programs from a trusted server.</p>};
        my @commands;
        for my $a (@apps) {
            my $url=$origin.'/cgi-bin/'.$a->{cgi};
            push @commands,'LOAD"'.uc($url).'",8'."\nRUN";
        }
        $body.='<pre>'.esc(join("\n\n",@commands)).'</pre>';
    }
    if ($p->{guide} eq 'iec' || $p->{guide} eq 'meatloaf') {
        my ($a)=grep {$_->{id} eq 'diagnostics'} @apps;
        my $url=$origin.'/cgi-bin/'.$a->{cgi}.'/PROBE.SEQ';
        my $unit=$p->{guide} eq 'iec'?8:10;
        my $prefix=uc($origin.'/cgi-bin/');
        my $suffix=uc($a->{cgi}.'/PROBE.SEQ');
        my $basic=join("\n",'NEW', '10 U$="'.$prefix.'"', '20 U$=U$+"'.$suffix.'"',
            "30 OPEN 2,$unit,0,U\$", '40 INPUT#2,A$:CLOSE 2:PRINT A$',
            "50 OPEN 2,$unit,1,U\$", '60 PRINT#2,"PETSGI-OK":CLOSE 2',
            "70 OPEN 15,$unit,15", '80 INPUT#15,E,M$,T,S:CLOSE 15',
            '90 PRINT E;M$', 'RUN');
        $body.='<h2>Read/write probe (no persistence)</h2><p>LOAD and RUN the diagnostics CGI first. At READY, enter this small BASIC program to read the fixed marker and send it back using an ordinary IEC output channel (secondary address 1). It destroys only the current BASIC program with NEW. Device/firmware support for raw sequential writes varies; 0 and an OK status indicate device acceptance. Confirm HTTP status in the client trace. Nothing is persisted.</p><pre>'.esc($basic).'</pre>';
        $body.='<p>From a modern terminal, the following checks the server separately from the IEC transport. GET must return PETSGI-OK followed by CR. POST and PUT accept only that marker (optional CR), with HTTP 200 and no stored data. A rejected marker returns 400.</p><pre>'.esc("curl -i '$url'\ncurl -i -X POST --data-binary 'PETSGI-OK' '$url'\ncurl -i -X PUT --data-binary 'PETSGI-OK' '$url'").'</pre>';
    }
    $body.='<h2>Applications</h2>' .app_table(\@apps,$root);
    if ($p->{guide} eq 'iec' || $p->{guide} eq 'meatloaf') {
        $body.='<p>'.html_link("$reference/downloads/standalone/meatloaf-files.cgi",'Download the Meatloaf single-file CGI file service').' · '.html_link($root.'shared-hosting/index.html#examples','Deployment instructions').' (dedicated directory required).</p>';
    }
    $body.='<h2>Build your own application</h2><p>Install <code>cpanm PETSGI</code> and read <a href="https://metacpan.org/pod/PETSGI::Manual::QuickStart">the quick start</a>. Use the matching platform CGI source in the release archive and the <a href="https://github.com/oodler577/p5-PETSGI/wiki">wiki</a> to deploy it.</p>';
    page("$p->{id}/index.html",$p->{tag},$body);
}
