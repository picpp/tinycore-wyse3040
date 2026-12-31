#!/bin/bash
# Builds the kernel modules for the analog sound of a Dell Wyse 3040
# (headphone jack) as an extension for Tiny Core Linux (64-bit).
#
# Tiny Core's kernel is built without the sound framework for codec chips
# (CONFIG_SND_SOC). This script builds that framework and the drivers for the
# 3040's chips as modules, from Tiny Core's own kernel source and
# configuration, without changing the kernel itself:
#   Realtek RT5672 codec             (ACPI name 10EC5672)
#   Intel audio processor of the Atom "Cherry Trail" platform (808622A8)
#   board driver cht-bsw-rt5672
#
# Run on a Linux host with Docker, in the folder that holds this file:
#
#   docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-sound-modules.sh
#
# Options, passed with "-e NAME=value" before "debian:trixie":
#   TCVER=17.x                   Tiny Core release folder
#   KVER=6.18.35-tinycore64      kernel version to build for (default: the
#                                version of the kernel in that release)
#
# Result, in the same folder:
#   alsa-soc-cht-rt5672-<kernel version>.tcz, with .dep and .md5.txt
# The modules fit exactly one kernel version. After a Tiny Core update with a
# newer kernel, run this script again.
#
# It downloads about 160 MB of kernel source and needs about 2 GB of space
# while it runs. A file linux-<version>-patched.tar.xz that already lies in
# this folder is used instead of downloading it again.
#
# Built this way the modules were loaded on a Dell Wyse 3040 and played sound
# through its headphone jack. See the manual for what was and was not tested.

set -euo pipefail

TCVER=${TCVER:-17.x}
KVER=${KVER:-}
BASE=http://tinycorelinux.net/$TCVER/x86_64
OUTDIR=$PWD

# ---------------------------------------------------------------- tools
need() { command -v "$1" > /dev/null 2>&1; }
MISSING=""
for t in gcc make flex bison bc xz wget mksquashfs modinfo strip; do
  need $t || MISSING="$MISSING $t"
done
if [ -n "$MISSING" ]; then
  if need apt-get && [ "$(id -u)" = 0 ]; then
    echo "== Installing build tools"
    apt-get update -q
    apt-get install -y -q --no-install-recommends gcc libc6-dev make flex bison bc \
      xz-utils wget libelf-dev libssl-dev squashfs-tools kmod binutils
  else
    echo "Missing tools:$MISSING"
    echo "Run this in the Debian container."
    exit 1
  fi
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT

# ---------------------------------------------------------------- kernel version
if [ -z "$KVER" ]; then
  echo "== Reading the kernel version of release $TCVER"
  wget -nv -O "$W/vmlinuz64" "$BASE/release/distribution_files/vmlinuz64"
  KVER=$(grep -a -o '[0-9]\+\.[0-9]\+\.[0-9]\+-tinycore64' "$W/vmlinuz64" | head -n 1 || true)
  rm -f "$W/vmlinuz64"
fi
if [ -z "$KVER" ]; then
  echo "Could not read the kernel version. Pass it, for example: -e KVER=6.18.35-tinycore64"
  exit 1
fi
V=${KVER%-tinycore64}
echo "   kernel version: $KVER"
NAME=alsa-soc-cht-rt5672-$KVER

# ---------------------------------------------------------------- source and configuration
TARBALL=linux-$V-patched.tar.xz
if [ -f "$OUTDIR/$TARBALL" ]; then
  echo "== Using $TARBALL from this folder"
  SRCTAR=$OUTDIR/$TARBALL
else
  echo "== Downloading the kernel source"
  wget -nv -O "$W/$TARBALL" "$BASE/release/src/kernel/$TARBALL"
  SRCTAR=$W/$TARBALL
fi
wget -nv -O "$W/config.orig" "$BASE/release/src/kernel/linux-$V/config-$KVER"

echo "== Unpacking"
mkdir "$W/src"
tar -xJf "$SRCTAR" -C "$W/src" --strip-components=1
cd "$W/src"
cp "$W/config.orig" .config

echo "== Switching the sound framework on, as modules"
C="scripts/config --file .config"
$C -m SND_SOC -e SND_SOC_INTEL_SST_TOPLEVEL \
   -m SND_SST_ATOM_HIFI2_PLATFORM_ACPI -m SND_SST_ATOM_HIFI2_PLATFORM \
   -e SND_SOC_INTEL_MACH -m SND_SOC_INTEL_CHT_BSW_RT5672_MACH \
   -m SND_SOC_RT5670 -m SND_SOC_ACPI
make olddefconfig > "$W/config.log" 2>&1
# The SDCA helper is needed by one of the modules, but not its interrupt and
# HID parts, which would need code inside the kernel itself.
$C -m SND_SOC_SDCA_OPTIONAL -m SND_SOC_SDCA -d SND_SOC_SDCA_HID -d SND_SOC_SDCA_IRQ \
   -d SND_SOC_SDCA_FDL
make olddefconfig >> "$W/config.log" 2>&1

# Nothing may change inside the kernel itself, or the modules would not fit
# the kernel that Tiny Core ships. Options that only describe the compiler
# are left out of the comparison.
CHANGED=$(diff <(grep '=y$' "$W/config.orig" | sort) <(grep '=y$' .config | sort) |
  grep '^[<>]' | grep -v -e 'CONFIG_CC_' -e 'CONFIG_GCC_' -e 'CONFIG_AS_' -e 'CONFIG_LD_' \
    -e 'CONFIG_TOOLS_' -e 'CONFIG_PAHOLE_' -e 'CONFIG_RUSTC_' \
    -e 'CONFIG_SND_SOC_COMPRESS=y' -e 'CONFIG_SND_SOC_INTEL_MACH=y' \
    -e 'CONFIG_SND_SOC_INTEL_SST_TOPLEVEL=y' || true)
if [ -n "$CHANGED" ]; then
  echo "The configuration would change the kernel itself:"
  echo "$CHANGED"
  echo "Stopped. The modules would not be safe to load into Tiny Core's kernel."
  exit 1
fi
if [ "$(cat include/config/kernel.release 2> /dev/null || true)" != "" ]; then :; fi

# ---------------------------------------------------------------- build
# The new modules.
MINE="sound/core/snd-compress.ko
sound/soc/snd-soc-core.ko
sound/soc/snd-soc-acpi.ko
sound/soc/sdca/snd-soc-sdca.ko
sound/soc/intel/common/snd-soc-acpi-intel-sdca-quirks.ko
sound/soc/intel/common/snd-soc-acpi-intel-match.ko
sound/soc/codecs/snd-soc-rl6231.ko
sound/soc/codecs/snd-soc-rt5670.ko
sound/soc/intel/atom/snd-soc-sst-atom-hifi2-platform.ko
sound/soc/intel/atom/sst/snd-intel-sst-core.ko
sound/soc/intel/atom/sst/snd-intel-sst-acpi.ko
sound/soc/intel/boards/snd-soc-sst-cht-bsw-rt5672.ko"
# Modules that Tiny Core already ships and that the new ones call. They are
# built in the same step only so that every new module records which modules
# it depends on; Tiny Core's module loader takes the loading order from that
# record. They are not packed.
STOCK="drivers/base/regmap/regmap-i2c.ko
sound/soundcore.ko
sound/core/snd.ko
sound/core/snd-timer.ko
sound/core/snd-pcm.ko
sound/hda/core/snd-intel-dspcfg.ko"

JOBS=$(nproc 2> /dev/null || echo 2)
echo "== Preparing the kernel tree"
make -j"$JOBS" modules_prepare > "$W/prepare.log" 2>&1 ||
  { tail -n 30 "$W/prepare.log"; exit 1; }
if [ "$(cat include/config/kernel.release)" != "$KVER" ]; then
  echo "The source builds for $(cat include/config/kernel.release), not for $KVER."
  exit 1
fi
echo "== Building the modules"
make -j"$JOBS" KBUILD_MODPOST_WARN=1 $MINE $STOCK > "$W/modules.log" 2>&1 ||
  { grep -i -B2 -A6 'error' "$W/modules.log" | head -n 60; exit 1; }

# ---------------------------------------------------------------- checks
for m in $MINE; do
  if [ ! -f "$m" ]; then echo "Not built: $m"; exit 1; fi
  case "$(modinfo -F vermagic "$m")" in
    "$KVER "*) ;;
    *) echo "Wrong version stamp in $m: $(modinfo -F vermagic "$m")"; exit 1 ;;
  esac
done
# The codec driver must name the modules it needs, or it will not load.
for d in snd-soc-core snd-soc-rl6231 regmap-i2c snd-pcm; do
  modinfo -F depends sound/soc/codecs/snd-soc-rt5670.ko | tr ',' '\n' | grep -qx "$d" ||
    { echo "snd-soc-rt5670 does not record its dependency on $d."; exit 1; }
done
modinfo -F depends sound/soc/intel/common/snd-soc-acpi-intel-match.ko | tr ',' '\n' |
  grep -qx snd-soc-acpi-intel-sdca-quirks ||
  { echo "snd-soc-acpi-intel-match does not record its dependency."; exit 1; }

# ---------------------------------------------------------------- extension
echo "== Packing the extension"
P=$W/pkg
D=$P/usr/local/lib/modules/$KVER/kernel
for m in $MINE; do
  mkdir -p "$D/$(dirname "$m")"
  cp "$m" "$D/$m"
  strip --strip-debug "$D/$m"
  gzip -9 "$D/$m"
done
cd "$W"
mksquashfs pkg "$NAME.tcz" -b 4k -no-xattrs -all-root -quiet > /dev/null
printf '%s\n' "alsa-modules-$KVER.tcz" firmware-intel.tcz alsa-config.tcz alsa.tcz > "$NAME.tcz.dep"
md5sum "$NAME.tcz" > "$NAME.tcz.md5.txt"
cp "$NAME.tcz" "$NAME.tcz.dep" "$NAME.tcz.md5.txt" "$OUTDIR/"
chown "$(stat -c %u:%g "$OUTDIR")" "$OUTDIR/$NAME.tcz" "$OUTDIR/$NAME.tcz.dep" \
  "$OUTDIR/$NAME.tcz.md5.txt" 2> /dev/null || true

echo
ls -l "$OUTDIR/$NAME.tcz"
echo "Modules in the extension: $(unsquashfs -l "$NAME.tcz" | grep -c '\.ko\.gz$')"
echo "Done. Copy $NAME.tcz to the device and load it as described in the manual."
