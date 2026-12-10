%launcher none
%zeropage basicsafe
%address $2100
%encoding iso
%memtop $8000
%import textio
%import diskio
%import syslib
%import x16net

main {
    const uword ready = $1dff
    const uword page_name = $1e00
    const uword saved_url = $1e20
    str default_url = "http://89.40.31.51/cgi-bin/x16/serialcard/hello-world.cgi"
    const uword maximum_body = 4096
    uword body = memory("response_body", 4096, 0)
    ubyte[192] url
    ubyte[96] endpoint
    ubyte[96] authority
    ubyte[192] header
    ubyte[] crlf = [13,10,0]
    uword path
    uword size
    ubyte net_status
    bool net_failed
    bool launch_stub

    sub start() {
        @(ready) = 0
        txt.iso()
        defer { txt.iso_off() }
        if @(page_name) != 0 {
            copy_url(saved_url, &url)
            if parse_url() { stage_page() }
            @(page_name) = 0
            return
        }
        if diskio.load_raw("x16net.bin", $8000) == 0 or @($8024) != 88 or @($8025) != 49 or @($8026) != 54 or @($8027) != 78 or @($8028) != 1 {
            txt.print("Put the matching x16net.bin on device 8.\n")
            return
        }
        repeat {
            txt.print("Enter for ")
            txt.print(default_url)
            txt.print("\nPETSGI URL? ")
            if not read_url() { return }
            if url[0] == 0 { copy_url(&default_url, &url) }
            if not parse_url() {
                txt.print("Enter http://host[:port]/path (Esc exits).\n")
            } else {
                stage_page()
                if @(ready) != 0 {
                    copy_url(&url, saved_url)
                    return
                }
            }
        }
    }

    sub stage_page() {
        if not fetch() { return }
        if diskio.save_raw("@:PETSGI-TMP.PRG", body, size) {
            if launch_stub { @(ready) = 2 }
            else { @(ready) = 1 }
        } else {
            txt.print("Cannot save PETSGI-TMP.PRG on device 8.\n")
        }
    }

    sub copy_url(uword source, uword destination) {
        ubyte i = 0
        while @(source+i) != 0 {
            @(destination+i) = @(source+i)
            i++
        }
        @(destination+i) = 0
    }

    sub read_url() -> bool {
        ubyte n = 0
        repeat {
            ubyte key = txt.waitkey()
            if key == 27 { return false }
            if key == 13 {
                if n == 191 {
                    txt.print("\nURL too long (maximum 190 characters).\n")
                    n = 0
                    txt.print("PETSGI URL? ")
                    continue
                }
                url[n] = 0
                txt.chrout(13)
                return true
            }
            if key == 20 or key == 8 {
                if n > 0 {
                    n--
                    txt.chrout(20)
                }
            } else if key > 32 and key < 127 and n < 191 {
                url[n] = key
                n++
                txt.chrout(key)
            }
        }
    }

    sub parse_url() -> bool {
        str scheme = "http://"
        ubyte i
        for i in 0 to 6 {
            if url[i] != @(&scheme+i) { return false }
        }
        i = 7
        ubyte n = 0
        ubyte host_length = 0
        ubyte digits = 0
        uword port = 0
        bool has_port = false
        while url[i] != 0 and url[i] != '/' and url[i] != '?' {
            ubyte c = url[i]
            if n >= 91 { return false }
            if c == ':' and not has_port and n > 0 {
                has_port = true
            } else if has_port {
                if c < '0' or c > '9' or digits == 5 { return false }
                if port > 6553 or port == 6553 and c > '5' { return false }
                port = port*10 + (c-'0')
                digits++
            } else {
                if not (c >= 'a' and c <= 'z' or c >= 'A' and c <= 'Z' or c >= '0' and c <= '9' or c == '.' or c == '-') {
                    return false
                }
                host_length++
            }
            authority[n] = c
            endpoint[n] = c
            n++
            i++
        }
        if host_length == 0 or has_port and port == 0 { return false }
        authority[n] = 0
        if not has_port {
            endpoint[n] = ':'
            n++
            endpoint[n] = '8'
            n++
            endpoint[n] = '0'
            n++
        }
        endpoint[n] = 0
        path = &url + i
        while url[i] != 0 {
            if url[i] == '#' { return false }
            i++
        }
        return true
    }

    sub fetch() -> bool {
        net_status, net_failed = x16net.init(4, $9fe0)
        if not net_failed { net_status, net_failed = x16net.prepare() }
        if not net_failed { net_status, net_failed = x16net.connect(&endpoint) }
        if net_failed {
            txt.print("Serial connection failed (x16net ")
            txt.print_ub(net_status)
            txt.print(").\n")
            void x16net.shutdown()
            return false
        }
        bool sent = send("GET ")
        if sent and @(path) != '/' { sent = send("/") }
        if sent {
            if @(page_name) == 0 {
                sent = send(path)
            } else {
                sent = send_path() and send("?page=") and send(page_name)
            }
            sent = sent and send(" HTTP/1.0") and send(&crlf)
            sent = sent and send("Host: ") and send(&authority) and send(&crlf)
            sent = sent and send("X-PETSGI-Loader: 3") and send(&crlf)
            sent = sent and send("Connection: close") and send(&crlf) and send(&crlf)
        }
        bool received = false
        if sent { received = response() }
        else { txt.print("HTTP request write failed.\n") }
        void x16net.disconnect()
        void x16net.shutdown()
        return received
    }

    sub send_path() -> bool {
        uword end = path
        while @(end) != 0 and @(end) != '?' { end++ }
        ubyte delimiter = @(end)
        @(end) = 0
        bool okay = send(path)
        @(end) = delimiter
        return okay
    }

    sub send(uword message) -> bool {
        uword start = cbm.RDTIM16()
        while @(message) != 0 {
            net_status, net_failed = x16net.put_byte(@(message))
            if not net_failed { message++ }
            else if net_status != x16net.ERR_AGAIN or cbm.RDTIM16()-start >= 300 {
                return false
            }
        }
        return true
    }

    ; 256 signals EOF, timeout, or a UART error.
    sub receive() -> uword {
        uword start = cbm.RDTIM16()
        repeat {
            net_status, net_failed = x16net.get_byte()
            if not net_failed { return net_status as uword }
            if net_status != x16net.ERR_AGAIN or cbm.RDTIM16()-start >= 300 { return 256 }
        }
    }

    sub read_header_line() -> bool {
        ubyte n = 0
        repeat {
            uword value = receive()
            if value == 13 {
                if receive() != 10 { return false }
                header[n] = 0
                return true
            }
            if value < 32 or value > 126 or n >= 191 { return false }
            header[n] = value as ubyte
            n++
        }
    }

    sub starts_with(str prefix) -> bool {
        ubyte i = 0
        while @(prefix+i) != 0 {
            ubyte c = header[i]
            if c >= 'A' and c <= 'Z' { c += 32 }
            if c != @(prefix+i) { return false }
            i++
        }
        return true
    }

    sub response() -> bool {
        if not read_header_line() or not starts_with("http/1.") {
            txt.print("Missing or invalid HTTP status.\n")
            return false
        }
        if header[8] != ' ' or header[9] != '2' or header[10] != '0' or header[11] != '0' or header[12] != ' ' {
            txt.print("Server returned ")
            txt.print(&header)
            txt.chrout(13)
            return false
        }
        size = 0
        launch_stub = false
        bool binary = false
        repeat 32 {
            if not read_header_line() { break }
            if header[0] == 0 {
                if binary and size >= 4 { return receive_program() }
                break
            }
            if starts_with("content-length:") {
                if size != 0 or not parse_size() { break }
            } else if starts_with("content-type:") {
                ubyte i = 13
                while header[i] == ' ' { i++ }
                str type = "application/octet-stream"
                ubyte j = 0
                while @(&type+j) != 0 and header[i] == @(&type+j) {
                    i++
                    j++
                }
                binary = @(&type+j) == 0 and header[i] == 0
            } else if starts_with("x-petsgi-launch:") {
                ubyte launch_pos = 16
                while header[launch_pos] == ' ' { launch_pos++ }
                str kind = "basic-stub"
                ubyte kind_pos = 0
                while @(&kind+kind_pos) != 0 and header[launch_pos] == @(&kind+kind_pos) {
                    launch_pos++
                    kind_pos++
                }
                if @(&kind+kind_pos) != 0 or header[launch_pos] != 0 or launch_stub { break }
                launch_stub = true
            } else if starts_with("transfer-encoding:") or starts_with("content-encoding:") {
                break
            }
        }
        txt.print("Expected a bounded, binary PRG response.\n")
        return false
    }

    sub parse_size() -> bool {
        ubyte i = 15
        while header[i] == ' ' { i++ }
        while header[i] >= '0' and header[i] <= '9' {
            if size > 409 { return false }
            size = size*10 + (header[i]-'0')
            i++
        }
        return header[i] == 0 and size >= 4 and size <= maximum_body
    }

    sub receive_program() -> bool {
        uword offset
        for offset in 0 to size-1 {
            uword value = receive()
            if value > 255 {
                txt.print("Incomplete PRG response.\n")
                return false
            }
            @(body+offset) = value as ubyte
        }
        if valid_program() { return true }
        txt.print("Invalid X16 BASIC PRG.\n")
        return false
    }

    sub valid_program() -> bool {
        if @(body) != 1 or @(body+1) != 8 { return false }
        uword offset = 2
        uword previous = 0
        while offset+2 <= size {
            uword link = mkword(@(body+offset+1), @(body+offset))
            if link == 0 {
                if launch_stub { return offset > 2 and valid_stub(offset) }
                return offset > 2 and offset+2 == size
            }
            if link < $0801 { return false }
            uword next_line = link-$0801+2
            if next_line < offset+6 or next_line+2 > size { return false }
            uword number = mkword(@(body+offset+3), @(body+offset+2))
            if number > 63999 or offset > 2 and number <= previous { return false }
            uword i
            for i in offset+4 to next_line-2 {
                if @(body+i) == 0 { return false }
            }
            if @(body+next_line-1) != 0 { return false }
            offset = next_line
            previous = number
        }
        return false
    }

    sub valid_stub(uword end_of_basic) -> bool {
        uword first_link = mkword(@(body+3), @(body+2))
        if first_link-$0801+2 != end_of_basic or end_of_basic+2 >= size { return false }
        if @(body+6) != $9e { return false }
        uword i = 7
        while i < end_of_basic-1 and @(body+i) == ' ' { i++ }
        uword entry = 0
        while i < end_of_basic-1 and @(body+i) >= '0' and @(body+i) <= '9' {
            if entry > 819 { return false }
            entry = entry*10 + (@(body+i)-'0')
            i++
        }
        while i < end_of_basic-1 and @(body+i) == ' ' { i++ }
        if i < end_of_basic-1 {
            if @(body+i) != ':' { return false }
            i++
            while i < end_of_basic-1 and @(body+i) == ' ' { i++ }
            if @(body+i) != $8f { return false }
        }
        return entry >= $0801+end_of_basic and entry < $07ff+size
    }
}
