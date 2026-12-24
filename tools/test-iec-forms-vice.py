#!/usr/bin/env python3
"""Test the generated BASIC on stock VICE with local disk fixtures.
This is not a Meatloaf emulator or a physical IEC network test.
Set VICE_ROM_PATH to your installed, licensed VICE ROM/data search path.
"""
import argparse
import os
from pathlib import Path
import re
import signal
import socket
import subprocess
import tempfile
import time

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--output", type=Path, help="write emulator logs and evidence here")
parser.add_argument("--probes", action="store_true", help="test 257 and 16384 byte diagnostic programs, too")
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
rom = os.environ["VICE_ROM_PATH"]
base = args.output or Path(tempfile.mkdtemp(prefix="petsgi-vice-"))
base = base.resolve()
base.mkdir(parents=True, exist_ok=True)
subprocess.run(["perl", "-Ilib", "tools/make-iec-vice-fixture.pl", str(base)], cwd=root, check=True)

def call(sock, line):
    sock.sendall((line + "\n").encode())
    result = b""
    while True:
        try:
            chunk = sock.recv(65536)
            if not chunk:
                break
            result += chunk
        except TimeoutError:
            break
    return result.decode(errors="replace")

def connect(port):
    s = socket.create_connection(("127.0.0.1", port), 3)
    s.settimeout(.2)
    return s

def screen(sock, mode):
    call(sock, "bank " + ("vdc" if mode == 80 else "cpu"))
    raw = call(sock, "m 0000 07cf" if mode == 80 else "m 0400 07e7")
    values = []
    for line in raw.splitlines():
        m = re.search(r">C:[0-9a-fA-F]{4} +((?:[0-9a-fA-F]{2} +){1,16})", line)
        if m:
            values.extend(int(x, 16) & 127 for x in m.group(1).split())
    return "\n".join("".join(chr(v+64) if 1 <= v <= 26 else chr(v) if 32 <= v <= 126 else "?"
                    for v in values[i:i+mode]).rstrip() for i in range(0,len(values),mode))

def test(target, mode, program):
    with socket.socket() as listener:
        listener.bind(("127.0.0.1",0))
        port = listener.getsockname()[1]
    d = base / target
    label = f"{target}-{mode}-{program}"
    ext = "d64" if target == "c64" else "d71"
    image = base / f"{label}.{ext}"
    subprocess.run(["c1541", "-format", "FIXTURE,01", ext, str(image), "-write", str(d/program), program,
                    "-write", str(d/"FORM"), "form", "-write", str(d/"RECEIPT"), "receipt"],check=True)
    command = ["xvfb-run","-a","x64sc" if target=="c64" else "x128","-default"]
    if target == "c128":
        command += [f"-{mode}col"]
    command += ["-directory",rom,"-warp","+sound","-drive8type","1541" if target=="c64" else "1571",
                "-drive8truedrive","-8",str(image),"-autostart",f"{image}:{program}",
                "-remotemonitor","-remotemonitoraddress",f"ip4://127.0.0.1:{port}"]
    log = base / f"{label}.log"
    with log.open("w") as fd:
        proc = subprocess.Popen(command,stdout=fd,stderr=subprocess.STDOUT,start_new_session=True)
        try:
            for _ in range(175):
                if "AUTOSTART: Done." in log.read_text(errors="replace"):
                    break
                if proc.poll() is not None:
                    raise RuntimeError(f"VICE exited: {log}")
                time.sleep(.2)
            else:
                raise TimeoutError(f"Autostart: {log}")
            time.sleep(2)
            if program == "MENU":
                # Actual guest BASIC editor and ordinary IEC sequential write.
                for key in ("a","TEST\\nHELLO\\nWORLD\\n","y"):
                    with connect(port) as sock:
                        call(sock,"keybuf "+key)
                        sock.sendall(b"g\n")
                    time.sleep(2)
                expected = "LOCAL FIXTURE RECEIPT"
            else:
                expected = f"PASS {program[1:]} BYTES"
            for attempt in range(35):
                with connect(port) as sock:
                    text = screen(sock,mode)
                    if expected in text:
                        (base/f"{label}.txt").write_text(text+"\n")
                        sock.sendall(b"quit\n")
                        break
                    sock.sendall(b"g\n")
                time.sleep(1)
            else:
                raise AssertionError(f"{label}: {text}")
            proc.wait(timeout=8)
            if program == "MENU":
                output=base/f"{label}.seq"
                subprocess.run(["c1541",str(image),"-read","write",str(output)],check=True)
                assert re.fullmatch(rb"SIGN,1,[A-F0-9]{24},TEST,HELLO,WORLD\r",output.read_bytes()),output.read_bytes()
            print("PASS:",label,flush=True)
        finally:
            if proc.poll() is None:
                os.killpg(proc.pid, signal.SIGTERM)
for target,mode in (("c64",40),("c128",40),("c128",80)):
    test(target,mode,"MENU")
    if args.probes:
        for program in ("S257","S16384"):
            test(target,mode,program)
print("Evidence:",base)
