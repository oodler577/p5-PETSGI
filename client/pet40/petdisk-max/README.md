# PET 4032 Christmas Guestbook client

The live application is generated as tokenized BASIC 4.0 by PETSGI::App::PETGuestbook.
No local program or extra client driver is required. Use the PETdisk MAX firmware
or the firmware-backed modified VICE beta 2.

1. Extract [VICE beta 2](https://github.com/oodler577/vice-petdisk-max/releases/tag/petdisk-max-0.1.0-beta.2) into a writable directory.
2. Copy PETDISK-GUESTBOOK.CFG and PETSGI-GUESTBOOK.bat there (from the PET setup ZIP or the server guide).
3. Run PETSGI-GUESTBOOK.bat. It enables sequential writes on units 8 (Guestbook)
   and 9 (Santa); the configuration preserves conference and pilot on 10 and 11.
4. At the PET READY prompt:

       LOAD"GUESTBOOK",8
       RUN

Use up/down and Return to read a greeting; A signs, N/P page, R reloads, Q quits.
Type a public nickname and one or two greeting lines. Each permits 24 characters.
Return finishes each field, DEL erases, left-arrow cancels, Y confirms signing.
The server returns a saved greeting receipt.

The optional GUESTBOOK-START.PRG is a small local BASIC bootstrap that LOADs the
fresh application from unit 8. Generate it from the source tree:

    perl client/pet40/petdisk-max/guestbook-bootstrap.pl > GUESTBOOK-START.PRG

The direct native CGI is http://89.40.31.51/cgi-bin/pet40/petdisk-max/guestbook.cgi.
The guide at http://89.40.31.51/pet40/petdisk-max/ lists all configurations.
For physical PETdisk MAX, set your real Wi-Fi credentials; do not share them.
The firmware-backed Linux VICE test passed; physical sequential writes and the
Windows launcher itself remain unverified. The dedicated file-service mapping
is temporarily replaced on unit 8 while this configuration is in use.
