# c64-cloud-toolchain

[cc65](https://cc65.github.io) and [VICE](https://vice-emu.sourceforge.io)
(headless, or its GTK window on Xvfb) for building and testing Commodore
64 programs on a machine with no screen: a GitHub Actions runner, a Claude
Code cloud session, a container. One script, `setup.sh`, for Ubuntu 24.04,
and a GitHub Action that runs it and caches the result.

What you get, on the `PATH` (linked into `/usr/local/bin`):

- **cc65 2.19**: `cl65`, `ca65`, `ld65`, `ar65` and the rest.
- **VICE 3.10**: `x64sc`, `x128`, `c1541`, `petcat` and the other
  emulators and tools, with the C64's, the C128's and the drives' ROMs
  included (Ubuntu's own VICE package leaves the ROMs out). Two builds:
  - **headless** (the default): no window and no display server. The
    emulators take no keyboard input.
  - **gtk**: VICE's usual window, on Xvfb when there is no display, for
    tests that press keys in it (with `xdotool`, say) or take screenshots of
    it. Each emulator in `/usr/local/bin` is a wrapper that starts Xvfb on
    `:99` when `$DISPLAY` is not set. GTK's libraries and Xvfb come from
    apt.

Each release builds cc65 and both VICEs from source on `ubuntu-24.04` into
`/opt/c64-toolchain` and publishes them as two tarballs, one per VICE, so
setting up takes seconds instead of minutes.

## In GitHub Actions

```yaml
steps:
  - uses: actions/checkout@v5
  - uses: wesbiggs/c64-cloud-toolchain@v1.1.0
    with:
      packages: python3-pil   # optional: extra apt packages
      ui: headless            # optional: headless (the default) or gtk
  - run: make && make test
```

The toolchain is kept in your repository's Actions cache, keyed by the
release and the VICE build, so after the first run it is restored in a few seconds. A miss
downloads the release's tarball, and if that cannot be had, builds from
source (so CI never runs a different VICE). `cache: false` turns the cache
off.

## In a cloud session or a container

Run the script as root, from a pinned release:

```sh
curl -fsSL https://raw.githubusercontent.com/wesbiggs/c64-cloud-toolchain/v1.1.0/setup.sh \
  | sudo sh -s -- python3-pil
```

For the GTK VICE, pass `C64TC_UI=gtk` through `sudo`:

```sh
curl -fsSL https://raw.githubusercontent.com/wesbiggs/c64-cloud-toolchain/v1.1.0/setup.sh \
  | sudo env C64TC_UI=gtk sh -s -- python3-pil xdotool
```

For a Claude Code cloud environment, put that in the environment's setup
script. The script is self-contained, so you can also copy it into your
project. It is safe to run again: whatever is already set up is left alone.

If GitHub's release downloads are blocked, the script falls back to Ubuntu's
own cc65 (2.19, which calls itself V2.18) and VICE (3.7, the GTK build),
fetches the ROMs from VICE's source tarball (or from VICE's GitHub mirror)
and checks them against their checksums, and installs `x64sc` and `x128`
wrappers that start Xvfb when there is no display. That VICE is the GTK
build, whichever one `C64TC_UI` asks for. Environment variables change this:

| variable | |
|---|---|
| `C64TC_UI=gtk` | the GTK VICE instead of the headless one |
| `C64TC_FALLBACK=source` | build cc65 and VICE from source instead of using Ubuntu's (a few minutes) |
| `C64TC_FALLBACK=none` | fail instead |
| `C64TC_PREBUILT=0` | skip the download and go straight to the fallback |
| `C64TC_FROM_SOURCE=1` | build from source, as the release does |

## VICE 3.10's log crash, fixed here

An unpatched VICE 3.10 crashes at startup (a segmentation fault, before the
machine runs) whenever its output goes to a file or a pipe rather than a
terminal or `/dev/null` -- which is where a CI log puts it. It logs that the
CMD drives' ROMs are missing, and the code that strips the log's colours
for a non-terminal reads a string it never made. The release's VICE is
built with that line fixed. With another VICE 3.10, pass `+logcolorize`
(no colours in the log) to avoid it.

## Checking it works

`test/run.sh` builds `test/hello.c` with `cl65`, writes it to a disk image
with `c1541`, and boots it from the disk through the 1541's own ROM, in
`x64sc` and in `x128` (in 64 mode, which still starts from the C128's own
ROMs). The program checks the screen and the character ROM and reports back
through VICE's debug cartridge (`-debugcart`, a write to `$D7FF` becomes the
emulator's exit code), so the script exits 0 only if all of it works. That
pattern is also a simple way to write your own headless tests.

`test/keys.sh` checks that the GTK VICE takes keys: it boots `test/keys.c` in
`x64sc` on its own Xvfb and presses F1 in its window with `xdotool` until
the program, which waits for F1, reports back the same way. It needs the GTK
VICE and `xdotool`.

## Making a release

1. Set `RELEASE=` in `setup.sh` to the new tag (and the versions, if they
   changed), and update the tag in this README. Commit it to `main`.
2. Run the **release** workflow on `main` with **publish** ticked (or push
   a tag of that name yourself).
3. It builds from source, runs the smoke test, creates the tag and the
   release with the tarball, and checks that a fresh runner can download
   and use it.

The tag must be `RELEASE`, because that is how the script at a given tag
knows which tarball is its own; the workflow refuses a release that is
already out. Releases are immutable, so a tag is used once: a release that
went wrong is fixed by the next number, never by changing it. Projects then move to the new tag when they are ready.

## Licence

MIT (`LICENSE`). cc65 and VICE keep their own licences (zlib and GPL-2.0
respectively). The release tarball's cc65 is built unmodified from its
`V2.19` tag, and its VICE from the 3.10 source release with the one-line
fix described below; `setup.sh` (`patch_vice()`) is the whole of the
change, and the sources are those releases.
