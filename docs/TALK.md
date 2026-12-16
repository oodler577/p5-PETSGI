# PETSGI on PETSGI: the conference talk

The December 18, 2026 talk is also an X16 serialcard application. This is
the 29-slide text transcription of the editable conference presentation,
including application anatomy, payload limits, multi-file packages, Santa's Good List and the three comparison slides. It omits
pictures and speaker notes. The title screen includes speaker and date.
Smart punctuation is normalized for the native screen; code preserves
case, indentation and line breaks (with wrapping at the screen width).

## Run

Download http://89.40.31.51/downloads/PETSGI-TALK.zip and extract into a
writable directory. Run PETSGI-TALK.PRG with its matching x16net.bin,
R49 serial/network overlay, 8 MHz and 2 MiB banked RAM. Press Return at
the welcome screen to Enter; U edits the URL and Q/Escape quits before connecting. The endpoint is
http://89.40.31.51/cgi-bin/x16/serialcard/talk.cgi.

- N: next slide; P, B or Left: previous slide
- T: table of contents; Up/Down and Return select a slide
- Left/B in contents returns to the slide from which it was opened
- Q: quit on any slide or the contents menu
- At the first/last slide, navigation stops at the appropriate boundary.
- If a load fails, use R to retry or Left/B to return to the current screen.

Each navigation is a GET requesting a PRG. The target displays the PRG's
native text and handles the keyboard. The 29-entry TOC is a small second
binary download of fixed-width labels and destinations, not an image.

## Adapt this example

* `server/x16/apps/talk/slides.json`: editable source, ordered title and
  blocks. A string is a paragraph; `{"code":"..."}` preserves layout
  and literal characters. Add `"language": "perl"` or `"language": "basic"`
to a code block to opt into native color syntax highlighting. Plain code
blocks (raw bytes, HTTP requests, startup output) remain white.
No remote content or AI service is needed.
* `cgi-bin/x16/serialcard/talk.cgi`: short, readable application entry
  point. Converts JSON to the reader DSL; maps page tokens to views.
* `PETSGI::Reader::deck_screen`: reusable linear deck helper, using
  reader/section/preformatted, the existing renderer and cursor menu.
  Maximum 54 slides, 26 rendered rows per slide, full-screen loader 4 (40-column slides and 80-column contents).
  An oversized slide fails rather than truncates; split it explicitly.
  Implement/test another target's deck renderer before claiming parity.
* `client/x16/serialcard/Makefile`: `make talk` builds a specialized
  convenience loader with a local, application-specific welcome screen.
* `t/101-talk.t`: validates every slide, cursor destinations, controls,
  dimensions, PRG load addresses and lengths.

Shared hosting: install base PETSGI dependencies and core JSON::PP, copy
the CGI with 0755 permissions, the JSON to the corresponding private
server directory, and the matching Reader.pm into the module tree.
No database, credentials, writable CGI files or Apache change is
required. The application uses loader v4, CGI::Tiny and Dispatch::Fu
through the existing X16 CGI adapter. Its untrusted query tokens never
select a pathname.

## Syntax highlighting

The deck's Perl and BASIC examples use cyan keywords, light-green
strings, light-blue variables, yellow numbers, and light-gray comments.
The display lexer (PETSGI::Reader::Syntax) emits semantic text spans
with no machine-specific colors. Wrapping preserves all characters and
the X16 renderer applies the palette; the example source remains data.
This covers common forms used in the talk, not complete language
grammars, and does not claim highlighting on other platforms.
Syntax highlighting is server-rendered; it does not require a new PRG.
The separate welcome-screen update does require the new ZIP.

## Human-directed agentic development

Specify the desired presentation, platform/access, controls, source and
deployment constraints. Let the agent translate the approved content,
reuse existing DSLs, produce a small CGI, and build and test the client.
Keep the document source human-editable and reviewable. A human decides
what the application means and accepts the result. The agent should
capture a test transcript and identify what still needs physical testing.
See AGENTS.md and PETSGI::Manual::AgenticDevelopment.

## Switching between the conventional talk and the X16

The conventional editable presentation and the X16 deck have identical
29 slide titles, order, text and code (ignoring layout, wrapping, and
the conventional Santa screenshot). Both display 01/29 through 29/29.
The conventional slides' editable code panels use the same semantic
syntax roles as the X16, with a projection-friendly dark palette.

During the talk, note the slide number, switch to PETSGI-TALK.PRG,
press T for the numbered contents, select the matching number with
Up/Down, and press Return. N and P continue in the same order.
When switching back to the conventional slideshow, type the slide
number and press Enter in PowerPoint's slideshow mode. The two
presentations are not automatically connected to one another.
If editing the talk, keep the JSON and conventional deck synchronized.

Slides 15 and 16 explain the current X16 serialcard loader 4 limits and reviewed asset installation; slide 24 includes the Christmas guestbook demo. The 29-entry TOC asset is 3,161 bytes.
