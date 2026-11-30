/* SPDX-License-Identifier: MIT */
/*
 * The GTK VICE's keyboard test. test/keys.sh boots this in x64sc on Xvfb
 * and presses F1 in VICE's window with xdotool until it exits. The key goes
 * through VICE's keymap, the keyboard matrix and the KERNAL's scan, and
 * cgetc() gets it from the keyboard buffer. Exit code (through the debug
 * cartridge at $D7FF, -debugcart): 0 for F1, 4 for any other key. F1 does
 * nothing at BASIC's READY, so pressing it before RUN is harmless.
 */
#include <conio.h>
#include <peekpoke.h>

#define DEBUGCART 0xD7FF

int main(void)
{
    char c;

    cputs("press f1");
    c = cgetc();
    POKE(DEBUGCART, c == CH_F1 ? 0 : 4);
    for (;;)
        ;
    return 0;
}
