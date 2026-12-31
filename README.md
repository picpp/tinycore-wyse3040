# Tiny Core Linux on a Dell Wyse 3040

A guide for putting 64-bit Tiny Core Linux 17.1 on the internal eMMC of a Dell Wyse 3040 thin client, and a script that builds the sound driver for its headphone jack.

**The installation erases the internal storage of the device.** Read the guide, make the backup it describes, and note what is and is not tested before you use any of this.

## Contents

| File | What it is |
| --- | --- |
| [Installing_Tiny_Core_Linux_on_a_Dell_Wyse_3040.md](Installing_Tiny_Core_Linux_on_a_Dell_Wyse_3040.md) | The guide. Start here |
| [build-sound-modules.sh](build-sound-modules.sh) | Builds the kernel modules for the 3040's headphone jack from Tiny Core's kernel source and packs them as an extension |

The installation itself uses a general UEFI installer ISO. Its build script `build-tc-iso.sh` and the desktop setup script `qvwm-setup.sh` are kept in the companion project [tinycore-uefi-installer](https://github.com/picpp/tinycore-uefi-installer), because nothing in them is specific to the 3040.

The sound modules are for the 3040's chips: the Realtek RT5672 codec on an Intel Cherry Trail board.

## Quick start

Build the ISO as described in [tinycore-uefi-installer](https://github.com/picpp/tinycore-uefi-installer), copy it to a Ventoy stick and follow the guide from section 2.

For sound, see section 8 of the guide. On a Linux PC with Docker, in a folder with `build-sound-modules.sh`:

```sh
docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-sound-modules.sh
```

## Status

The guide records in detail what was tested and where, in its Appendix E. In short:

- **On a real Wyse 3040 (16 GB model):** live system, backup, installation with the installer's questions for SSH, `qvwm` desktop, time zone and hostname, and sound through the headphone jack.
- **In the QEMU emulator only:** the installer's keyboard question, the other desktop choices, and many edge cases.
- **Not tested:** the Docker command above as written. The build ran with the same tools unpacked by hand. Restoring a backup on a 3040 is also untested.

The sound modules fit exactly one kernel version, 6.18.35 at the time of writing. After a Tiny Core update with a newer kernel they must be rebuilt.

## Keeping the guide and the scripts in step

Appendices G, H and I of the guide print three scripts in full, so that the PDF version is complete on its own.

- Appendix I is `build-sound-modules.sh` from this repository. After changing the script, copy it into the appendix again.
- Appendices G and H are copies of `build-tc-iso.sh` and `qvwm-setup.sh` from [tinycore-uefi-installer](https://github.com/picpp/tinycore-uefi-installer). When those change there, the appendices here must be refreshed by hand, or they fall behind.

## Not in this repository

- The ISO and the sound extension. Both are build results; the ISO is also larger than GitHub allows for a single file.
- The PDF of the guide. It is generated from the Markdown file.

## Origin

The guide and the script were written with Claude (Anthropic) in December 2026 and tested step by step on one Dell Wyse 3040. This project is not affiliated with Dell or with the Tiny Core Linux project.

## Licence

MIT, see [LICENSE](LICENSE). It covers the guide and the script, including the copies of the installer scripts printed in Appendices G and H.

Not covered by it: the small sphere icon inside the listing in Appendix H is derived from the Tiny Core Linux logo and remains the Tiny Core project's artwork. The kernel modules that `build-sound-modules.sh` builds are Linux kernel code under GPL-2.0.
