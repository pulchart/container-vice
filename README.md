# container-vice

Image with the Commodore emulator [VICE](https://github.com/pulchart/vice) without a window, for tests in workflows and on a computer. The VICE in it has the [sd2iec](https://github.com/pulchart/sd2iec) as a drive type, which runs the real firmware.

## Image

`ghcr.io/pulchart/vice` and `docker.io/pulchart/vice` carry the same tags and digests.

| tag | contents |
|---|---|
| `<build date>`, e.g. `20270101` | one build |
| `latest` | newest build |

| tool | path |
|---|---|
| `x64sc`, `x128`, `xvic`, `xplus4` and the other emulators, `c1541`, `petcat` | `/opt/vice/bin` |
| `xa`, `python3`, `mkfs.fat`, `mcopy` | `/usr/bin` |

The image has no sd2iec firmware, the tests mount the one they check. The labels `vice.version`, `vice.commit`, `fedora.version`, `build.date` and `org.opencontainers.image.revision` name the contents.

## Use

This makes an SD card with a program, loads the program from the sd2iec and saves the last screen. Run it in a directory with `sd2iec-larsp.bin` and `test.prg`.

```sh
podman run --rm -v "$PWD:/work:z" -w /work ghcr.io/pulchart/vice sh -ec '
  mkfs.fat -C card.img 65536
  mcopy -i card.img test.prg ::TEST.PRG
  x64sc -default -warp -debugcart -limitcycles 60000000 -exitscreenshot screen.png \
    -drive8type 5344 -drive8truedrive -drive8sd2iecfirmware sd2iec-larsp.bin -drive8sd2ieccard card.img \
    -keybuf "load\"test*\",8\\x0drun\\x0d"'
```

With `-debugcart` the program ends VICE by a write to `$D7FF`, and the value is the exit code of the container. `-limitcycles` ends a program that hangs.

## Build

```sh
podman build --format docker --target vice -t vice .
podman build --format docker --target test .
```

The second command runs the tests of the VICE fork in the image. To build from a local clone of VICE, add `--build-context vice-source=<dir>` with the clone in `<dir>/src`.

A pull request that changes the image builds and tests it, and the merge publishes the tested image. A weekly build takes in the Fedora updates. The workflow `Copy to Docker Hub` copies the release tags on demand. Renovate updates `VICE_COMMIT`, `FEDORA_VERSION` and the lint images.

## Licence

The files of this repository are under the Mozilla Public License 2.0. VICE in the image is under the GNU General Public License 2 or later, its text is `/opt/vice/share/licenses/COPYING`, and the label `vice.commit` names its source.

The image also has the ROMs of the Commodore computers and drives that VICE distributes. They are not under either licence.
