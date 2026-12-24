#!/usr/bin/env python3
"""Stock VICE native C128 screens, local cache, BASIC 7 and read-only REU.
Local disk and isolated synthetic REU, not a firmware/hardware test."""
import os, re, socket, subprocess, sys, time, signal
from pathlib import Path
base=Path(sys.argv[1]).resolve()
base.mkdir(parents=True,exist_ok=True)
root=Path(__file__).resolve().parents[1]
rom=os.environ["VICE_ROM_PATH"]
subprocess.run(["perl","-Ilib","tools/make-c128-cache-fixture.pl",str(base)],cwd=root,check=True)

def call(s,cmd):
    s.sendall((cmd+"\n").encode())
    out=b""
    while True:
        try:
            b=s.recv(65536)
            if not b: break
            out+=b
        except TimeoutError: break
    return out.decode(errors="replace")

def screen(s,mode):
    call(s,"bank "+("vdc" if mode==80 else "cpu"))
    raw=call(s,"m 0000 07cf" if mode==80 else "m 0400 07e7")
    values=[]
    for line in raw.splitlines():
        m=re.search(r">C:[0-9a-fA-F]{4} +((?:[0-9a-fA-F]{2} +){1,16})",line)
        if m: values.extend(int(x,16)&127 for x in m.group(1).split())
    return "\n".join("".join(chr(v+64) if 1<=v<=26 else chr(v) if 32<=v<=126 else "?"
                         for v in values[i:i+mode]).rstrip() for i in range(0,len(values),mode))

def run(program,mode,reu=False,decline=False):
    label=f"{program}-{mode}"+("-decline" if decline else "-reu" if reu else "")
    disk=base/(label+".d71")
    disk_cmd=["c1541","-format","FIXTURE,01","d71",str(disk)]
    for f in sorted((base/program).iterdir()):
        disk_cmd+=["-write",str(f),f.name.lower() if f.name not in (program,"REUCACHE") else f.name]
    subprocess.run(disk_cmd,check=True)
    with socket.socket() as listener:
        listener.bind(("127.0.0.1",0)); port=listener.getsockname()[1]
    cmd=["xvfb-run","-a","x128","-default",f"-{mode}col","-directory",rom,
         "-warp","+sound","-drive8type","1571","-drive8truedrive","-8",str(disk),
         "-autostart",f"{disk}:{program}","-remotemonitor","-remotemonitoraddress",f"ip4://127.0.0.1:{port}"]
    if reu:
        image=base/"fixture.reu"
        image.write_bytes(b"".join(bytes([i+1])*65536 for i in range(4)))
        cmd+=["-reu","-reusize","256","-reuimage",str(image),"-reuimagerw"]
    else: cmd+=["+reu"]
    log=base/(label+".log")
    with log.open("w") as fd:
        proc=subprocess.Popen(cmd,stdout=fd,stderr=subprocess.STDOUT,start_new_session=True)
        def monitor():
            s=socket.create_connection(("127.0.0.1",port),3);s.settimeout(.25);return s
        def key(value):
            with monitor() as s:
                call(s,"keybuf "+value);s.sendall(b"g\n")
            time.sleep(1.5)
        def expect(name, *strings, pattern=None):
            for _ in range(180):
                with monitor() as s:
                    t=screen(s,mode)
                    if all(v in t for v in strings) and (not pattern or re.search(pattern,t)):
                        (base/(label+"-"+name+".txt")).write_text(t+"\n")
                        call(s,'screenshot "'+str(base/(label+"-"+name+".png"))+'" 2')
                        s.sendall(b"g\n")
                        return
                    s.sendall(b"g\n")
                time.sleep(.75)
            (base/(label+"-FAIL.txt")).write_text(t+"\n")
            raise AssertionError(label+" "+name+":\n"+t)
        try:
            for _ in range(175):
                if "AUTOSTART: Done." in log.read_text(errors="replace"): break
                if proc.poll() is not None: raise RuntimeError(log)
                time.sleep(.2)
            else: raise TimeoutError(log)
            time.sleep(1.5)
            expect("prompt","OPTIONAL 1764 CACHE")
            key("n" if decline else "y")
            expect("initial","PAGE 1","REU H" if reu and not decline else "REU OFF")
            key("n");expect("page2","PAGE 2")
            key("n");expect("page3","PAGE 3")
            if reu and not decline:
                key("p");expect("hit2","PAGE 2","REU H 1")
                key("p");expect("hit1","PAGE 1","REU H 2")
                key("\\n");expect("detail","A LETTER TO SANTA" if program=="SANTA" else "A CHRISTMAS GREETING","B / RETURN BACK")
                key("b");expect("back","PAGE 1","REU H 3")
                key("v");expect("stats","REU CACHE STATISTICS","VALID SLOT HEADERS",pattern=r"VALID SLOT HEADERS +3 +OF 6")
                key("x");expect("list","PAGE 1","REU H 3")
            with monitor() as s:s.sendall(b"quit\n")
            proc.wait(timeout=8)
            if reu:
                original=b"".join(bytes([i+1])*65536 for i in range(4))
                assert image.read_bytes()[:49152]==original[:49152]
                assert image.read_bytes()[65536:]==original[65536:]
                assert (image.read_bytes()[49152:65536]==original[49152:65536]) == decline
            if reu and not decline:
                before=image.read_bytes()
                # Independent stock VICE instance, same disposable REU image.
                cmd[cmd.index("-autostart")+1]=f"{disk}:REUCACHE"
                log=base/(label+"-inspector.log")
                with log.open("w") as fd2:
                    proc=subprocess.Popen(cmd,stdout=fd2,stderr=subprocess.STDOUT,start_new_session=True)
                    for _ in range(175):
                        if "AUTOSTART: Done." in log.read_text(errors="replace"): break
                        if proc.poll() is not None: raise RuntimeError(log)
                        time.sleep(.2)
                    else: raise TimeoutError(log)
                    time.sleep(1.5)
                    expect("inspect-prompt","PETSGI REU CACHE INSPECTOR")
                    key("y");expect("inspect","VALID SLOT HEADERS",pattern=r"VALID SLOT HEADERS +3 +OF 6")
                    with monitor() as s:s.sendall(b"quit\n")
                    proc.wait(timeout=8)
                assert image.read_bytes()==before,"read-only inspector modified REU"
            print("PASS",label,flush=True)
        finally:
            if proc.poll() is None: os.killpg(proc.pid,signal.SIGTERM)

cases=[(p,m,r,d) for m in (40,80) for p in ("SANTA","GUEST") for r,d in ((True,False),(False,False),(True,True))]
for p,m,r,d in cases:
    if len(sys.argv)==2 or (p+"-"+str(m)+("-decline" if d else "-reu" if r else "")) in sys.argv[2:]:
        run(p,m,r,d)
print("Evidence:",base)
