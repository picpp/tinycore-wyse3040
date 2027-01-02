# Installing Tiny Core Linux on a Dell Wyse 3040

Prepared by Claude · revised 1 January 2027

This guide puts 64-bit Tiny Core Linux 17.1 on the Wyse 3040's internal eMMC storage. You build one ISO file on a Linux PC and start it from a Ventoy stick. The ISO gives you a live system, a backup tool and an installer for UEFI machines. Nothing in the ISO is specific to the 3040, so it can be used on other UEFI PCs as well.

**Status:** the build script, the ISO, the installer and the backup tool were tested in the QEMU emulator with UEFI firmware. On a real Wyse 3040 (16 GB model), the live system was started from a Ventoy stick, and the network, power-off, reboot and the backup were checked. **The installation, and starting Tiny Core from the eMMC, also worked on a 3040**, including the installer's questions for SSH, desktop, time zone and hostname. Three later changes have run in the emulator only: the installer's keyboard question, copying only the needed extensions, and the backup tool's choice of drive. All three passed there. Sound through the headphone jack works on the 3040 with the modules from section 8. Appendix E lists what passed where and what is not covered. Steps marked *unverified* could not be checked.

**Warning:** the installation erases the internal storage, including ThinOS or ThinLinux. Dell withdrew its USB Imaging Tool on 4 April 2025, so restoring the original system may not be possible without a backup of your own. Section 5 makes that backup.

## What you need

- A Dell Wyse 3040 with its power adapter. The 3040 was sold with a 5 V label and, later, with a 12 V label. A 5 V power supply also works with a device labelled 12 V: the test unit of this guide (Appendix E) is labelled 12 V and ran on a 5 V supply for all the tests listed there, including the full backup of the eMMC, without problems. This matches Parkytowers, which found no difference between the two boards and quotes correspondents whose units ran on any voltage from 5 V to 12 V, whatever the label says. Dell does not document this, and there is no long-term experience with it, so the adapter that matches the label remains the safe choice. Do not go above 12 V: one report describes a unit destroyed by a 24 V supply.
- A monitor on DisplayPort, directly or through an adapter, for example DisplayPort to HDMI, and a USB keyboard. A passive DisplayPort to HDMI adapter works, as reported by the owner of the test unit.
- Wired Ethernet, if you want to reach the device over SSH or add software after the installation. The live system, the backup and the installation work without network.
- A Linux PC with Docker and internet access, to build the ISO
- A USB stick with [Ventoy](https://www.ventoy.net/) installed
- Room for the backup. The Ventoy stick itself can hold it if it has enough free space; a separate USB drive formatted ext4, exFAT or FAT32 works too. See section 5 for how much space to expect.
- The files `build-tc-iso.sh` and `qvwm-setup.sh`. They are kept in the separate project [tinycore-uefi-installer](https://github.com/picpp/tinycore-uefi-installer); both are also printed in full in Appendices G and H
- For sound through the headphone jack, section 8: the file `build-sound-modules.sh`, printed in Appendix I, and headphones

The 3040 boots in UEFI mode only. Tiny Core's own installer, `tc-install`, is not used: its description in the 17.x repository lists the methods frugal, USB-HDD and USB-ZIP, depends on `syslinux` and mentions neither UEFI nor GRUB, which points to legacy BIOS boot only. The installer script itself was not read, so this is a conclusion from its description.

## 1. Build the ISO

On the Linux PC, put `build-tc-iso.sh` and `qvwm-setup.sh` in an empty folder, open a terminal in that folder and run:

```sh
docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-tc-iso.sh
```

The script installs its build tools inside the container, downloads the Tiny Core kernel, the system image and the extensions it bundles, checks every download against its checksum, and writes `CorePure64-UEFI-17.1.iso` to the folder. The name follows Tiny Core's own `CorePure64-17.1.iso`; the number is read from the downloaded system image, so a later release gives a later number. The ISO is about 180 MB. Without `qvwm-setup.sh` in the folder the ISO is still built, but its installer does not offer the `qvwm` desktop. The downloads use plain HTTP, so the checksums guard against damaged files, not against tampering.

The ISO needs no network and no access to its own file once it has started: the extensions, the tools and a copy of the kernel and system image are packed into its boot image and run from RAM.

Options are passed with `-e NAME=value` before `debian:trixie`. None is needed.

| Option | Effect |
| --- | --- |
| `KMAP=qwertz/de-latin1` | Keyboard layout that is selected when the boot menu opens. Without it the menu starts with US English. The layout can always be changed in the menu |
| `LAYOUTS="qwerty/uk=UK English;qwertz/hu=Hungarian"` | Replaces the list of layouts offered in the menu |
| `SSHKEY="ssh-ed25519 AAAA... me"` | Public key that may log in over SSH as user `tc`. *Not tested* |
| `SSHPW=secret` | Fixed SSH password for user `tc`. It is stored readable in the ISO |
| `EXTRA="nano"` | More extensions to load in the live system |

With `SSHKEY` or `SSHPW`, the SSH server starts in every menu entry, not only in **Live system with SSH**. User `tc` can become root without a password, so anyone who can log in can erase the drives. Use these two options only for an ISO you keep to yourself.

Optional check on the PC, if QEMU and OVMF are installed. The path to `OVMF.fd` differs between distributions.

```sh
qemu-system-x86_64 -m 2048 -bios /usr/share/ovmf/OVMF.fd -cdrom CorePure64-UEFI-17.1.iso
```

## 2. Put the ISO on the Ventoy stick

Copy `CorePure64-UEFI-17.1.iso` onto the Ventoy stick as an ordinary file. On the test 3040 the ISO started from Ventoy without further settings.

## 3. Change the BIOS settings

The key names, the password and the Secure Boot setting come from a user report. The menu names in steps 4 and 5 are *unverified*.

1. Power on and tap **F2** to enter BIOS setup.
2. If asked, unlock with the password. The factory default is `Fireport`.
3. Note how Secure Boot is set, then set it to **Disabled**. The boot loader that gets installed is unsigned and will not start with Secure Boot on.
4. Under USB Configuration, turn on **Enable USB Boot Support**.
5. Optional: under Power Management, set **AC Recovery** to Power On if the box should restart after a power cut.
6. Apply the changes and exit.

## 4. Start the live system

1. Insert the stick, power on and tap **F12**.
2. Choose the USB stick, then `CorePure64-UEFI-17.1.iso` in the Ventoy menu.
3. The ISO's own menu appears:

| Menu entry | What it starts |
| --- | --- |
| **Tiny Core Linux 17.1 - live system** | A text prompt as user `tc`. Starts by itself after 10 seconds |
| **Live system with SSH** | The same, plus an SSH server. The screen shows the address and a random password |
| **Live system with Desktop** | The same, plus Tiny Core's default desktop, with the keyboard layout chosen in the menu |
| **Install Tiny Core Linux to this computer** | The live system, then the installer from section 6. Use it only when the backup exists |
| **Keyboard layout: US English** | A list of 21 layouts. After a choice the menu comes back, shows the new layout and waits without a countdown |

4. Pick your keyboard layout first if it is not US English, then choose the first entry. The layout you pick is also used by the installed system.
5. At the prompt, check that the internal storage is there:

```sh
grep mmc /proc/partitions
```

You should see `mmcblk0`. The second number in its line is the size in KB; the 16 GB test unit shows 15388672. If the line is missing, run this and check again:

```sh
sudo modprobe pinctrl-cherryview
sudo modprobe sdhci-acpi
sudo modprobe mmc_block
```

Leave the entries `mmcblk0boot0`, `mmcblk0boot1` and `mmcblk0rpmb` alone. They are hardware areas of the eMMC.

**The number can differ.** The kernel numbers the eMMC at every start. On the test unit it once appeared as `mmcblk1` and at the next start as `mmcblk0` again. Go by the size in the list, and wherever this guide writes `mmcblk0`, use the name you see. The installed system finds its partitions by their label, so it starts either way.

The live system shows that the 3040 starts Tiny Core and that the keyboard, the screen, the network and the internal storage work. It cannot show that the 3040 will start the installed system from the eMMC.

### Working over SSH (optional)

To type on a PC instead of on the 3040, connect Ethernet and choose **Live system with SSH**. After the start, the screen shows two lines like these:

```
SSH is on:   ssh tc@192.168.1.57
Password:    k7m2xq9d
```

The password is made up at every start. In the plain live system, the command `tc-live-ssh` does the same at any time.

## 5. Back up the original system

Run:

```sh
tc-backup
```

1. The command lists the drives and partitions with their sizes.
2. Press Enter to accept the drive it offers, the internal eMMC, normally `mmcblk0`.
3. Type the partition that receives the backup. For the Ventoy stick this is its large first partition, usually `sda1`. Go by the size in the list.
4. The copy starts and shows its progress as a percentage, refreshed every 5 seconds. Then the file is read back completely as a check, again with a percentage.
5. Continue only if it ends with `Backup complete and readable`, followed by the amount copied and the size of the backup file.

The result is the file `backup-mmcblk0.img.gz` on that partition; the name follows the drive, so it is `backup-mmcblk1.img.gz` if the eMMC was listed as `mmcblk1`. Copy it to a PC as a second copy before you install.

**Space.** The backup is compressed. On the 16 GB test unit with ThinOS the file was 800 MB. A drive with more data on it gives a larger file, in the worst case about as large as the eMMC itself. A FAT32 drive cannot hold a file over 4 GB; the Ventoy stick's exFAT partition and ext4 drives have no such limit.

**What the check proves.** It proves that the file is complete and can be unpacked to exactly the size of the eMMC. It does not prove that a restored system will boot. Restoring is described in Appendix B.

**Safeguards.** The command never overwrites an existing backup: if `backup-mmcblk0.img.gz` is already on the drive, it stops. If the copy fails, for example because the drive is full, it removes the incomplete file and unmounts the drive, so you can simply try again. Only if the run is cut off, by a power loss or Ctrl+C, does a partial file stay behind; mount the drive and delete that file before the next attempt, and only if you are sure it is from the interrupted run.

## 6. Install

```sh
tc-uefi-install
```

1. The installer lists the drives. Type the name of the internal storage, normally `mmcblk0`.
2. It asks five questions. Nothing is erased while you answer them, and Enter alone picks the answer in square brackets.

| Question | Answers |
| --- | --- |
| **Keyboard layout** | A number from the list of 21 layouts. Enter keeps the layout that is active, which is the one chosen in the boot menu. A choice takes effect at once, before the password is typed |
| **Enable SSH on the installed system?** | `y` or Enter for no. With `y` you set the password for user `tc` right away, typing it twice. It is the password for SSH logins |
| **Desktop** | `1` none, text console only · `2` `flwm_topside`, Tiny Core's default · `3` `jwm`, with taskbar and start menu · `4` `qvwm`, Windows 95 look |
| **Time zone** | A number from the list, for example `2` for Europe/Berlin, or a fixed offset from UTC such as `+1` or `-5`. Enter keeps UTC |
| **Hostname** | A name from letters, digits and hyphens, 63 characters at most. Enter keeps Tiny Core's name `box` |

3. It shows your answers and the drive with its size, and asks you to type the drive name again. **This is the step that erases the device.**
4. When it has finished, check that the four files it lists are there and not 0 bytes.
5. Run `sudo poweroff` and remove the stick once the power is off.

Notes on the questions:

- **No network is needed.** SSH and the desktop are copied from the ISO to the eMMC. Only what your answers need is copied, with everything it depends on; in the tests that was 90 MB for SSH with `qvwm`, 40 MB for SSH with `jwm` and 6 MB for SSH alone.
- **The password is not checked for strength.** Any password is accepted if it is typed the same way twice. If the two entries differ, the installer offers to try again.
- **The setup finishes at the first start.** With SSH or a desktop chosen, the installed system prints `First start: finishing the setup ...` once, turns on what you chose and saves it. Do not switch off or restart while that line is the last one on the screen; wait for the prompt or the desktop.
- **Prefer a city to an offset.** A fixed offset such as `+1` has no summer time, and `date` then labels the time `UTC` although it is shifted.
- **The desktop uses your keyboard layout.** The layout from the first question is set for the text console and for the desktop. With Russian the desktop starts in US English and switches with Alt+Shift, so commands can still be typed.
- **A message `aoe: unknown ioctl`** was seen on the test unit during the installation. It comes from the kernel's driver for network storage, which this installation does not use. The installation was complete all the same. Which step triggers it is not known; in the emulator it did not appear.
- **Five times Enter** (keyboard kept, no SSH, no desktop, UTC, `box`) gives a plain system with a text prompt. Everything can still be added later, as described in section 7.

What the installer does is listed command by command in Appendix D.

### Updating an installed system

To bring an installed system up to a newer ISO without erasing it, start the ISO and run the installer in the same way. If the drive holds an installation made by this installer, it asks first:

```
An installation made by this installer is on /dev/mmcblk0.
  1) Update it. Replaced: kernel, system image, boot loader and the
     extensions this ISO carries. Kept: /home, /opt, saved settings,
     passwords and all other extensions
  2) Erase the drive and install anew
```

With `1` it asks no installation questions. Keyboard, time zone, hostname, SSH and password stay as they are.

- **Replaced:** kernel and system image, the boot loader, and each extension on the eMMC for which the ISO carries another version. The graphics extension is exchanged for the one that fits the new kernel.
- **Kept:** `/home`, `/opt`, the saved settings, the boot menu with its options, and every extension that is not on the ISO, for example a browser you installed later.
- **Warned about:** extensions made for the old kernel that the ISO cannot replace. The sound modules from section 8 are such a case: after an update to an ISO with a newer kernel they no longer load and must be built again for that kernel. With the same kernel they keep working.
- **Two questions with `qvwm`:** whether to switch to the flat look, if the ISO carries it, and whether to set up the desktop again at the next start. The setup rewrites `~/.qvwmrc` and the files in `~/.qvwm`, so your own changes to them are lost; a copy of the old `~/.qvwmrc` is kept as `~/.qvwmrc.before-update`. Answer `n` to keep your changes.

The installer then lists what it will replace, keep and warn about, and asks for the drive name once more. Files are replaced in place: make a backup first (section 5) and do not switch off while it runs. The update has been tested in the emulator only, see Appendix E.

## 7. First boot and setup

Power on. With a desktop chosen in the installer, the desktop starts by itself; otherwise you reach a text prompt as user `tc`. Connect Ethernet now if it is not connected, and check with `ifconfig` that `eth0` has an address.

The installer's questions replace the steps "Hostname and time zone", "Desktop" and "SSH access" below, and the installer corrects the backup list in every case. Skip what you have already; the steps stay here for adding things later.

### Fix the backup list first

Not needed after an installation with the current ISO: its installer writes the corrected list. It may be needed on a system installed with an ISO from an earlier version of the script. Check with `cat /opt/.filetool.lst`: if it shows `opt` and `home`, run the commands below.

`/home` and `/opt` are kept on the eMMC by the boot settings. The default backup list still names both, so every backup would pack them a second time. Remove the two entries, and add `etc/shadow`, which keeps your passwords:

```sh
sed -i '/^opt$/d; /^home$/d' /opt/.filetool.lst
grep -qx 'etc/shadow' /opt/.filetool.lst || echo 'etc/shadow' >> /opt/.filetool.lst
filetool.sh -b
```

The list must not be empty. With an empty list, the backup that is preselected at shutdown ends with an error.

### Hostname and time zone (optional)

The installer asks for both. To change them later, use the commands below. The hostname and the time zone were tested as the installer sets them, in the emulator and on the test 3040. That is the same change to the same files; the commands below themselves were not run.

**Hostname.** Tiny Core sets it in `/opt/bootsync.sh`, with the line `/usr/bin/sethostname box`. Replace `box` with your own name, here `wyse3040`, using letters, digits and hyphens only:

```sh
sudo sed -i 's/sethostname .*/sethostname wyse3040/' /opt/bootsync.sh
grep sethostname /opt/bootsync.sh
```

`/opt` is on the eMMC, so no `filetool.sh -b` is needed.

**Time zone (Europe/Berlin).** Tiny Core takes the time zone from the boot setting `tz=`. It expects a rule, not a name such as `Europe/Berlin`. The rule below covers Central European Time and the change to summer time. Run these commands only once:

```sh
sudo mount /dev/mmcblk0p1
sudo sed -i '/^  linux /s|$| tz=CET-1CEST,M3.5.0,M10.5.0/3|' \
  /mnt/mmcblk0p1/EFI/BOOT/grub/grub.cfg
grep linux /mnt/mmcblk0p1/EFI/BOOT/grub/grub.cfg
sudo umount /mnt/mmcblk0p1
sudo reboot
```

After the restart, `hostname` shows the new name and `date` shows local time with `CET` or `CEST`. The installer sets the hostname the same way, in `/opt/bootsync.sh`.

Tiny Core reads the computer's hardware clock as UTC. If `date` is off by exactly your distance from UTC, the hardware clock holds local time; Tiny Core's boot script has the boot setting `noutc` for that case. *Not tested.*

### Desktop (optional)

The installer's desktop question does this for you. By hand:

```sh
tce-load -wi Xorg-7.7 flwm_topside aterm wbar Xprogs graphics-KERNEL
sudo reboot
```

Type `graphics-KERNEL` as written; `tce-load` replaces `KERNEL` with the running kernel version. The desktop starts by itself at the next login. It is Tiny Core's default: the window manager `flwm_topside` and an icon bar at the bottom, without taskbar or start menu. In the emulator it used 89 MB of memory after the start.

**Keyboard layout on the desktop.** The boot setting `kmap=` covers the text console only. The desktop takes its layout from a settings file of the graphics server. The installer writes that file when you choose a desktop there. If you add the desktop by hand and your layout is not US English, create the file yourself, here for German, and add it to the backup list:

```sh
sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/10-keyboard.conf << 'EOF'
Section "InputClass"
	Identifier "keyboard layout"
	MatchIsKeyboard "on"
	Option "XkbLayout" "de"
EndSection
EOF
echo 'etc/X11/xorg.conf.d/10-keyboard.conf' >> /opt/.filetool.lst
filetool.sh -b
```

Other layout names are those of the X keyboard system, for example `gb`, `fr`, `ch`, `es`, `it`. These commands were *not run* as written; the file itself is the one the installer writes, and that was tested with German.

**A desktop with a taskbar.** If you want a taskbar and a start menu, `jwm` is the smallest window manager in the repository that has both. Install it in addition and tell Tiny Core to start it:

```sh
tce-load -wi jwm
sudo mount /dev/mmcblk0p1
sudo sed -i '/^  linux /s/$/ desktop=jwm/' /mnt/mmcblk0p1/EFI/BOOT/grub/grub.cfg
sudo umount /mnt/mmcblk0p1
sudo reboot
```

In the emulator `jwm` started cleanly this way, with its taskbar at the top and the icon bar free at the bottom. These commands were tested on a system that also had other window managers and the 3D graphics libraries installed. On a fresh installation `jwm` was tested through the installer's desktop question, which makes the same two changes. To go back, remove ` desktop=jwm` from that line. Appendix F compares the other window managers that were tried.

**A Windows 95 look.** `qvwm` has a Start button and a taskbar at the bottom. The installer sets it up completely; the Windows key and Ctrl+Esc open the start menu. Adding it by hand needs more steps than `jwm`; they are in Appendix F, with what was tested.

### Start an app automatically (optional)

This needs the desktop from the step above. The example starts the Firefox browser after every login.

```sh
tce-load -wi firefox-ESR
echo 'firefox &' > ~/.X.d/firefox
sudo reboot
```

- `firefox-ESR` in the 17.x repository is version 140.8.0, about 111 MB, and installs the command `firefox`. Its notes say sound needs the `alsa` extension.
- In the emulator the browser opened by itself after the reboot. Its window is titled "Nightly", not "Firefox". With the browser open the system used about 480 MB of memory; the 3040 has 2 GB.
- Commands in files under `~/.X.d` are run when the desktop starts.
- For a full-screen browser on one page, write `firefox --kiosk https://example.com &` instead. *Not tested.*
- To start a different app, put its command in a file of its own in `~/.X.d`, ending with `&`.
- To stop the auto-start, delete the file: `rm ~/.X.d/firefox`.

Other browsers in the repository: `ungoogled-chromium` is version 115 and `chromium-browser` is version 66, both too old to recommend. Google Chrome itself is not in the repository.

**The current Firefox with `firefox_getLatest`.** This extension is a script that downloads Mozilla's current release and builds an extension from it:

```sh
tce-load -wi firefox_getLatest
firefox_getLatest.sh
echo firefox.tcz >> /etc/sysconfig/tcedir/onboot.lst
```

- The third line is needed. The script stores `firefox.tcz` on the eMMC, about 164 MB on the test unit, but it does not put it into the list of extensions loaded at start; it only prints a note about that. Without the line, Firefox is gone after a restart, although the file is still there. To load it at once without restarting, run `tce-load -i firefox`. This happened on the test 3040 and was put right this way.
- Let the script finish before you restart. It downloads into memory, and an unfinished download is lost.
- `firefox_getLatest.tcz` itself is only needed for fetching a newer version. It can be taken out of the start list with `sed -i '/^firefox_getLatest.tcz$/d' /etc/sysconfig/tcedir/onboot.lst`; `tce-load -i firefox_getLatest` brings it back.
- If it finds `firefox-ESR`, the script removes it in favour of its own build.
- This Firefox has no sound on a system set up as in section 8. The script's description says that PulseAudio is required, because Mozilla's builds come without ALSA support. It also names `Xorg-7.7-3d` for graphics acceleration and a codec library for audio and video streaming. *Not tested.* `firefox-ESR` from the repository is described as needing only the `alsa` extension for sound; that was *not tested* either.

### Windows programs with Wine (optional)

Wine runs programs written for Windows. This needs the desktop from the step above and a network connection for the download of about 100 MB.

```sh
tce-load -wi wine-latest
```

That loads Wine now and at every start. A Windows program is then started with `wine` and its name or path:

```sh
wine notepad
wine /home/tc/setup.exe
```

- **The first start is slow.** Wine first sets up its Windows folder `~/.wine`, which took several minutes in the emulator and about 280 MB on the drive. Later starts are quick.
- **An offer at the first start.** Wine asks whether to download the add-on Mono, which programs written for .NET need. It can be declined; Notepad ran without it. Wine has a second add-on of this kind, Gecko, for programs that show web pages; its offer did not come up in the test.
- **Two versions exist.** The Tiny Core repository also has `wine.tcz`, version 4.4 from 2019, which runs 64-bit programs only. `wine-latest` is version 9.21 and also runs 32-bit programs, which most Windows software still is. Its maker labels it unstable and the 32-bit support experimental.
- **Memory.** Having Wine loaded costs next to nothing: with it, 1,716 MB of 1,987 MB were available after a start. What a Windows program needs comes on top.
- **Window position.** Wine's Notepad opens in the top-left corner and moves a little further down and right each time it is started. A rule for its position in `~/.qvwmrc` had no effect. The window can be dragged like any other.

Tested in the emulator only, and only with the Notepad that comes with Wine, once as a 64-bit and once as a 32-bit program; see Appendix E. Whether a particular Windows program works is a separate question; the Wine project collects user reports at [appdb.winehq.org](https://appdb.winehq.org/).

### Java programs (optional)

Java programs run, but not out of the box: each of the three Java versions tried needed a fix first. A network connection is needed for the downloads.

**A current Java from an archive.** The Tiny Core repository has no current Java. The Linux x64 archives from [Adoptium](https://adoptium.net/) (Temurin) and from [Oracle](https://www.oracle.com/java/technologies/downloads/) both work when unpacked into the home folder, which is kept on the drive. Oracle's JDK comes under Oracle's own licence terms; Temurin is the same Java without them. One of the two is enough:

```sh
tce-load -wi curl
mkdir -p ~/java && cd ~/java
curl -L -o temurin.tgz https://api.adoptium.net/v3/binary/latest/21/ga/linux/x64/jdk/hotspot/normal/eclipse
tar xzf temurin.tgz && rm -f temurin.tgz
```

For Oracle's JDK 25 the address is `https://download.oracle.com/java/25/latest/jdk-25_linux-x64_bin.tar.gz`.

Started like this, `java` reports "not found" although the file is there. The archives expect the system's loader in `/lib64`, and Tiny Core keeps it in `/lib`. A link fixes that, and the second line makes it again at every start:

```sh
sudo ln -s /lib /lib64
echo 'ln -s /lib /lib64' | sudo tee -a /opt/bootlocal.sh
```

```sh
~/java/jdk-21*/bin/java -version
~/java/jdk-21*/bin/java -jar program.jar
```

**Java 8 from the repository.** The extension `adoptopenjdk-8-jre` (57 MB, last updated in August 2024) is the only ready-made Java. Programs that need Java 11 or newer do not run with it.

```sh
tce-load -wi adoptopenjdk-8-jre
```

On Tiny Core 17 it stops with "cannot enable executable stack as shared object requires", because the system library of this release no longer loads the kind of library this Java brings. A setting for the loader allows it again, either in front of one command or, with the second line, for every login from the next start on:

```sh
GLIBC_TUNABLES=glibc.rtld.execstack=2 java -jar program.jar
echo "echo 'export GLIBC_TUNABLES=glibc.rtld.execstack=2' > /etc/profile.d/java8.sh" | sudo tee -a /opt/bootlocal.sh
```

The second form applies to every program, not only to Java 8, and switches off a protection that is on by default. The same line in `~/.profile` has no effect on the desktop.

**Programs with windows** need one more library, with any of the three:

```sh
tce-load -wi libXtst libXi libXrender
```

Without it a Swing program ends with an error naming `libXtst.so.6`. With it, a Swing test window was drawn completely under the flat `qvwm`, with its frame and all three title buttons.

- **Storage.** An unpacked JDK takes about 350 MB (Temurin 21: 346 MB, Oracle 25: 377 MB), so one of them is enough on a small drive.
- **Memory.** The small test window cost about 30 MB with Java 8, 50 MB with Temurin 21 and 65 MB with Oracle 25, on a machine with 2 GB. Large Java programs need far more.

Tested in the emulator only, with a small test program; see Appendix E.

### SSH access (optional)

The installer's SSH question does this for you. By hand:

```sh
tce-load -wi openssh
sudo cp /usr/local/etc/ssh/sshd_config.orig /usr/local/etc/ssh/sshd_config
passwd
sudo /usr/local/etc/init.d/openssh start
echo 'usr/local/etc/ssh' >> /opt/.filetool.lst
echo 'etc/shadow' >> /opt/.filetool.lst
echo '/usr/local/etc/init.d/openssh start' | sudo tee -a /opt/bootlocal.sh
filetool.sh -b
```

- `passwd`, run like this as user `tc`, refuses weak passwords, for example short ones or ones that resemble the user name. If it does, nothing is set; run it again with a stronger password. The installer sets the password with root rights, which is why it accepts any password.
- The first start of the server prints `unknown key type dsa`. That message is harmless.
- The extension's own notes warn that the default `sshd_config` has possible security concerns. Review it before exposing the box to a network you do not control.

### Saving changes

Tiny Core runs from RAM. Extensions installed with `tce-load -wi` load again at each boot, and `/home` and `/opt` are on the eMMC. Any other file survives a reboot only if it is listed in `/opt/.filetool.lst` and you run `filetool.sh -b`.

## 8. Sound and video (optional)

Tiny Core 17.1 gives the 3040 no sound from its headphone jack as it comes: the kernel is built without the framework that the 3040's sound chip needs. This section adds it with a set of kernel modules built from Tiny Core's own kernel source. Everything here was done on the test 3040 on 30 December 2026.

What the 3040 can and cannot do:

| Output | Status |
| --- | --- |
| Headphone jack | Works with the modules from this section. Tested on the 3040 |
| DisplayPort, to a display with speakers | The driver is part of Tiny Core's `alsa-modules` extension and loads on the 3040. *Not tested*: the test monitor has no speakers |
| Internal speaker | The 3040 has none. Dell's user guide lists no speaker among the main components and names one universal audio jack as the only audio item; three tests on the unit stayed silent |
| Microphone, headset microphone | *Not tested* |
| Hardware video decoding | Offered by the graphics chip for H.264, HEVC and VP8, see below. *Not tested* with a player |

### Build the sound modules

On the Linux PC, put `build-sound-modules.sh` (Appendix I) in a folder and run:

```sh
docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-sound-modules.sh
```

The script downloads Tiny Core's kernel source for the current kernel, about 160 MB, switches the sound framework on as modules, checks that nothing changes inside the kernel itself, builds twelve modules and packs them as `alsa-soc-cht-rt5672-6.18.35-tinycore64.tcz`, about 220 KB. It needs about 2 GB of space while it runs.

The modules fit exactly one kernel version. After a Tiny Core update that brings a newer kernel, run the script again and install the new file. The script stops with a message if the newer kernel cannot be extended this way.

### Install them on the 3040

1. Install sound support and the firmware for the audio processor. This needs the network:

```sh
tce-load -wi alsa alsa-config firmware-intel
```

2. Copy the extension from the PC to the 3040, for example over SSH, with the address of your device:

```sh
scp alsa-soc-cht-rt5672-6.18.35-tinycore64.tcz tc@192.168.1.57:/tmp/
```

3. On the 3040, install it so that it loads at every start, and load it now:

```sh
cp /tmp/alsa-soc-cht-rt5672-6.18.35-tinycore64.tcz /etc/sysconfig/tcedir/optional/
echo alsa-soc-cht-rt5672-6.18.35-tinycore64.tcz >> /etc/sysconfig/tcedir/onboot.lst
tce-load -i alsa-soc-cht-rt5672-6.18.35-tinycore64
```

4. Start the driver and switch the output to the headphones at every start. These lines go into `/opt/bootlocal.sh`, which is on the eMMC:

```sh
printf '%s\n' 'modprobe snd-intel-sst-acpi' 'sleep 3' \
  'alsaucm -c hw:chtbswrt5672 set _verb HiFi set _enadev Headphones' |
  sudo tee -a /opt/bootlocal.sh
```

5. Make the headphone jack the default sound card, so programs use it without being told:

```sh
printf '%s\n' 'defaults.pcm.!card chtbswrt5672' 'defaults.ctl.!card chtbswrt5672' > ~/.asoundrc
```

6. Restart, then play a test tone. **Keep the headphones off your ears at first: the chip starts at a very loud level.** Stop the tone with Ctrl+C.

```sh
sudo reboot
```

```sh
amixer sset HP 50%
speaker-test -c 2 -t sine
```

`aplay -l` should list two cards, `cht-bsw-rt5672` and `Intel HDMI/DP LPE Audio`. Which of them is card 0 changes from start to start, so always use the name `chtbswrt5672`, never a number.

On the test unit these steps were not typed in exactly this order: the modules were first loaded from `/tmp` for a trial and installed afterwards. The result after a reboot was checked.

### Volume

The level is the mixer control `HP`, on a scale from 0 to 39. The chip starts at 31, which is very loud in headphones; 50 % was comfortable on the test unit.

**With the `qvwm` desktop**, the setup script from Appendix H adds **Start → Settings → Volume** with the entries Louder, Quieter, Mute on/off and Mixer. The level is remembered and set again whenever the desktop starts; the first start is at 50 %. On a system that was set up with an earlier version of the script, copy the current `qvwm-setup.sh` to the device, run `sh qvwm-setup.sh` and choose **Restart qvwm** from the desktop's right-click menu. Tested on the 3040.

**Without that menu**, set the level by hand, for example `amixer sset HP 50%`. To keep it over a restart, save it once and add a line that brings it back after the lines from step 4. *Not tested.*

```sh
sudo alsactl --file /opt/asound.state store chtbswrt5672
echo 'alsactl --file /opt/asound.state restore chtbswrt5672' | sudo tee -a /opt/bootlocal.sh
```

**The mixer.** `alsamixer` shows all controls of the chip, and this chip has very many. Its keys:

| Key | Effect |
| --- | --- |
| Left, Right | Move to the next control. The name of the selected one is shown in red and in the line `Item:` at the top |
| Up, Down | Raise or lower the selected control |
| Page Up, Page Down | The same in larger steps |
| `1` to `9` | Set the selected control to 10 % to 90 % |
| `M` | Mute or unmute, for controls that have a switch. `MM` below a control means muted, `OO` means on |
| F3, F4, F5 | Show playback controls, capture controls, or all |
| F6 | Choose another sound card |
| F1 | Help with all keys |
| Esc | Leave |

For the headphone level, move to `HP`. Leave the many other controls alone; they route the signal inside the chip and are set by the profile from step 4.

On the test unit, in a terminal 80 characters wide, the mixer showed only one control of this chip at a time, starting with the switch `Headphone`, with arrows at both sides for the others. Reaching `HP` that way takes many presses of the Right key. For this chip the direct command `amixer sset HP 50%` or the Volume menu is the quicker way.

The graphical mixer `alsamixergui` from the repository crashed on the test unit with a segmentation fault and is not recommended.

### Sound over DisplayPort

The card `Intel HDMI/DP LPE Audio` appears as soon as the `alsa` extension is loaded. It has three devices, one for each possible display output. It can only play to a display that announces sound, such as a television or a monitor with speakers. With the test monitor, which has no speakers, every attempt ended with `Broken pipe`, and the display's audio description held by the driver was empty. That is the expected behaviour for such a monitor and not a fault.

To see whether your display is recognised, count the non-empty entries of that description. `0` means no display with sound was found:

```sh
amixer -c Audio contents 2>/dev/null | grep -A 2 "name='ELD'" | grep -c '0x[1-9a-f]'
```

### Hardware video decoding

```sh
tce-load -wi intel-vaapi-driver libva22-utils
vainfo
```

On the test unit `vainfo` loaded the driver `Intel i965 driver for Intel(R) CherryView` and listed these formats:

| Format | Decoding | Encoding |
| --- | --- | --- |
| H.264 | Yes | Yes |
| HEVC (H.265), 8-bit Main | Yes | No |
| VP8 | Yes | Yes |
| MPEG-2 | Yes | Yes |
| VC-1 | Yes | No |
| JPEG | Yes | Yes |
| VP9, AV1 | No | No |

This shows what the graphics chip offers. Whether a player or a browser uses it was not tested. Most video sites deliver VP9 or AV1, which this chip does not decode, so their video is computed by the processor.

## Troubleshooting

| Problem | What to try |
| --- | --- |
| USB stick does not appear under F12 | Recheck USB boot and Secure Boot settings, and try another port |
| The ISO does not start from Ventoy | See Appendix C |
| `tc-backup` cannot mount the target | Use a partition formatted ext4, exFAT or FAT32, and name the partition (`sda1`), not the drive (`sda`) |
| `tc-uefi-install` says a tool is not loaded | Run the `tce-load` command it prints, then start it again |
| Device does not boot from eMMC | Start the live system, mount `/dev/mmcblk0p1` and check that `EFI/BOOT/BOOTX64.EFI` exists; in the BIOS boot options, add that file if no entry is listed |
| GRUB starts but Tiny Core does not | Check the two file names in `boot` on partition 1 and the spelling in `grub.cfg` |
| Tiny Core starts but extensions or `/home` are missing | Run `blkid` and check that partition 2 carries the label `TCDATA` |
| No network | Load `firmware-rtl_nic` from another connection or a copied extension. On the test unit the network worked without it |
| `aoe: unknown ioctl` during the installation | Seen on the test unit, without ill effect. See the notes in section 6 |
| Hangs on power off or reboot | See the note below |
| Screen sleeps and never wakes | Add `intel_idle.max_cstate=1` to the `linux` line in `grub.cfg`. One Slackware user reported this fix on the 3040; it is not confirmed for Tiny Core and raises idle power use |
| Wrong keyboard layout on the desktop, right one on the console | See "Keyboard layout on the desktop" in section 7 |
| No sound from the headphone jack | See section 8. Tiny Core has no driver for the jack as it comes |
| Sound is far too loud | `amixer sset HP 50%`, or the Volume menu under `qvwm`. See "Volume" in section 8 |
| `speaker-test` ends with `Broken pipe` on the DisplayPort card | The display announces no sound. See "Sound over DisplayPort" in section 8 |
| Desktop does not start | Run `startx` and read the error; check with `lsmod` that `i915` is loaded |

**Hang on power off or reboot.** Debian and Slackware users report that the 3040 hangs unless the `dw_dmac` DMA driver is blocked. On the test unit, `sudo poweroff` and `sudo reboot` both worked in the text-mode live system and on the installed system. They also worked with the desktop and its graphics driver loaded. If it does hang, a `module_blacklist` setting cannot help in the Tiny Core 17.1 kernel: the platform driver `dw_dmac` is not built at all, and `dw_dmac_core` is compiled into the kernel, where a module blacklist cannot reach it. Hold the power button and report it on the Tiny Core forum.

## References

- [Wyse 3040 hardware, including the 5 V and 12 V power supplies, Parkytowers](https://www.parkytowers.me.uk/thin/wyse/3040/)
- [Running Linux on the Wyse 3040, Parkytowers](https://www.parkytowers.me.uk/thin/wyse/3040/linux.shtml)
- [Tiny Core UEFI install on Wyse thin clients, Parkytowers](https://www.parkytowers.me.uk/thin/Linux/TinycoreUEFI.shtml)
- [Debian on the Wyse 3040, including boot and reboot quirks](https://mcgarrah.org/dell-wyse-3040-debian12/)
- [Dell KB 000314232: the Wyse USB Imaging Tool is no longer available](https://www.dell.com/support/kbdoc/en-us/000314232)
- [Tiny Core Linux 17.x x86_64 repository](http://tinycorelinux.net/17.x/x86_64/)
- [Tiny Core kernel source and configuration](http://tinycorelinux.net/17.x/x86_64/release/src/kernel/)
- [Dell Wyse 3040 Thin Client user guide, online edition](https://www.dell.com/support/manuals/de-de/wyse-3040-thin-client/3040_ug/)

## Appendix A: Quick reference

| Item | Value |
| --- | --- |
| BIOS setup | **F2** at power on |
| Boot menu | **F12** at power on |
| Default BIOS password | `Fireport` |
| Back up a drive (live system) | `tc-backup` |
| Install (live system) | `tc-uefi-install` |
| Start SSH (live system) | `tc-live-ssh` |
| Internal storage | `/dev/mmcblk0` |
| EFI partition (boot loader, kernel, system image) | `/dev/mmcblk0p1` |
| Tiny Core partition (label `TCDATA`) | `/dev/mmcblk0p2` |
| Boot menu file on the EFI partition | `EFI/BOOT/grub/grub.cfg` |
| List of extra files to keep | `/opt/.filetool.lst` |
| Save changes | `filetool.sh -b` |
| Show active boot settings | `cat /proc/cmdline` |
| Sound card of the headphone jack (section 8) | `chtbswrt5672` |
| Headphone level | `amixer sset HP 50%` |

## Appendix B: Restore the original system

Dell removed the Wyse USB Imaging Tool (version 3.5.0) on 4 April 2025 and declared it end of life ([Dell KB 000314232](https://www.dell.com/support/kbdoc/en-us/000314232)). The article lists the Wyse 3040 as affected. It points to Dell's ISO imaging and OS recovery tools on the support site, reached with the Service Tag, and tells owners of thin clients past end of service support to contact Dell support. Whether Dell still provides a recovery image for the 3040 that way could not be checked; the download list is behind a sign-in.

Treat the backup from section 5 as the only way back. In the emulator, a backup was written back to an erased card and the card was then identical to the original, byte for byte. On a 3040, restoring has not been tested; in particular it is not known whether a restored ThinOS starts.

Start the live system, plug in the drive with the backup and run the following. The commands assume the backup is on `sda1`. The `modprobe` line is only needed for an exFAT partition, such as the one on the Ventoy stick.

```sh
sudo modprobe exfat
sudo mkdir -p /mnt/sda1
sudo mount /dev/sda1 /mnt/sda1
sudo sh -c 'gunzip -c /mnt/sda1/backup-mmcblk0.img.gz | dd of=/dev/mmcblk0 bs=4M'
sync
sudo umount /mnt/sda1
```

`dd` overwrites its target without asking, so check the device names first. After a restore, set Secure Boot in the BIOS back to what it was before you started.

If you still have a copy of the Dell Wyse USB Imaging Tool, an image pull to a USB stick is its backup and an image push its restore. *Unverified:* Dell's documentation could not be opened for this review. The tool formats the stick, so do not use the Ventoy stick for it.

## Appendix C: If the ISO does not start from Ventoy

On the test 3040 the ISO started from Ventoy. If it does not on your device:

- **Check Secure Boot.** Ventoy can work with Secure Boot on, but only after a key has been enrolled. With Secure Boot disabled as in section 3 this does not apply.
- **Write the ISO directly to a stick.** ISOs made with `grub-mkrescue` can be started without Ventoy. On the Linux PC, with `sdX` as the stick: `sudo dd if=CorePure64-UEFI-17.1.iso of=/dev/sdX bs=4M`, then `sync`. This erases the stick. *Not tested.*

## Appendix D: What the installer does

These are the steps of `tc-uefi-install`, for reference and for doing the installation by hand. In the live system the tools are already loaded.

Create a 256 MB EFI partition and give the rest to Tiny Core:

```sh
sudo parted -s /dev/mmcblk0 mklabel gpt
sudo parted -s /dev/mmcblk0 mkpart ESP fat32 1MiB 257MiB
sudo parted -s /dev/mmcblk0 set 1 esp on
sudo parted -s /dev/mmcblk0 mkpart tc ext4 257MiB 100%
sudo mkfs.vfat -F 32 -n EFI /dev/mmcblk0p1
sudo mkfs.ext4 -F -E nodiscard -L TCDATA /dev/mmcblk0p2
```

`-E nodiscard` skips erasing the whole partition before formatting. In the emulator test that erase step did not finish within several minutes.

Copy the kernel and the system image to the EFI partition, next to the boot loader. That way the boot loader never has to read the ext4 partition.

```sh
sudo mkdir -p /mnt/mmcblk0p1 /mnt/mmcblk0p2
sudo mount /dev/mmcblk0p1 /mnt/mmcblk0p1
sudo mount /dev/mmcblk0p2 /mnt/mmcblk0p2
sudo mkdir -p /mnt/mmcblk0p1/boot /mnt/mmcblk0p2/tce/optional
sudo cp /opt/tcinstall/vmlinuz64 /opt/tcinstall/corepure64.gz /mnt/mmcblk0p1/boot/
sudo chown -R tc:staff /mnt/mmcblk0p2/tce
```

Install GRUB. The `--removable` option writes it to `EFI/BOOT/BOOTX64.EFI`; user reports say the 3040's firmware needs the boot loader at this path.

```sh
sudo grub-install --target=x86_64-efi --removable --no-nvram \
  --efi-directory=/mnt/mmcblk0p1 \
  --boot-directory=/mnt/mmcblk0p1/EFI/BOOT
```

Write the boot menu to `EFI/BOOT/grub/grub.cfg`. The `linux` entry is one line.

```
insmod all_video
set gfxpayload=keep
set default=0
set timeout=3

menuentry "Tiny Core Linux" {
  linux /boot/vmlinuz64 tce=LABEL=TCDATA/tce home=LABEL=TCDATA opt=LABEL=TCDATA waitusb=10:LABEL=TCDATA
  initrd /boot/corepure64.gz
}
```

`waitusb=10:LABEL=TCDATA` waits up to 10 seconds for the eMMC partition to appear and continues as soon as it does. If the keyboard layout is not US English, whether chosen in the ISO's menu or in the installer's first question, the installer also copies the `kmaps` extension and adds the matching `kmap=` setting to this line.

The answers to the installer's questions add the following:

- **Backup list.** In every case the installer creates `/opt` on partition 2 and writes `/opt/.filetool.lst` with the single entry `etc/shadow`. At the first start Tiny Core copies its own files into `/opt` only where none exists, so this list is kept. The default list would name `opt` and `home`, which are on the eMMC already.
- **Hostname.** For a name other than `box`, the installer copies `bootsync.sh` into the same `/opt` and changes its line `sethostname box` to the chosen name.
- **Time zone.** A setting `tz=` with the rule for the chosen zone is added to the `linux` line, for example `tz=CET-1CEST,M3.5.0,M10.5.0/3` for Europe/Berlin. A fixed offset is written the POSIX way, with the sign turned round: `+1` becomes `tz=UTC-1`.
- **Desktop `jwm` or `qvwm`.** A setting `desktop=jwm` or `desktop=qvwm` is added to the `linux` line.
- **Keyboard layout.** The first question lists the layouts from the file `/opt/tcinstall/layouts` in the ISO. A choice is loaded at once with `loadkmap` and noted in `/etc/sysconfig/keymap`, from where the rest of the installer takes it.
- **SSH or any desktop.** The extensions for the chosen options are copied from the ISO to `tce/optional` on partition 2, each with the extensions named in its dependency list, and so on down the chain. The chosen ones are listed in `tce/onboot.lst`, which Tiny Core loads at every start. Bundled extensions that were not chosen are not copied. For `qvwm` the icon bar `wbar` is left out and the file manager `xfe` is added.
- **First-start setup.** The installer writes a small file `tce/mydata.tgz`. Tiny Core unpacks it at the first start. It holds a script that runs once at the first login of user `tc` on the console: it sets up and starts the SSH server, copies the desktop's start files into the home folder, runs `qvwm-setup.sh` for `qvwm`, and then saves everything with `filetool.sh -b`. That backup replaces `mydata.tgz`, so the script is gone after the first start.
- **SSH password.** The password is set in the live system, and its entry in `/etc/shadow` travels in the same `mydata.tgz`.
- **Keyboard layout of the desktop.** With a desktop and a layout other than US English, the same `mydata.tgz` carries `/etc/X11/xorg.conf.d/10-keyboard.conf`, written by the helper `tc-xkbconf`, and the first-start script adds that file to the backup list.

Finally it lists the installed files and unmounts both partitions.

## Appendix E: Test results

Each section names its date. The tests of 28 December 2026 and the first two sections of 30 December used ISOs built from earlier versions of the scripts. Only the section "The last changes" ran with the scripts as printed in Appendices G and H.

### On a Dell Wyse 3040 (16 GB model)

The unit is labelled 12 V and was powered from a 5 V supply during all of these tests. Reported by the owner of the unit. The ISO used was an earlier build without the SSH and desktop menu entries and without the progress display. Installation with `tc-uefi-install` and starting from the eMMC without the stick, as well as reboot and power-off of the installed system, were reported as working later; the ISO build used for that was not recorded.

| Test | Result |
| --- | --- |
| ISO starts from a Ventoy stick and reaches the `tc@box` prompt | Passed |
| Internal storage is found | Passed. `mmcblk0`, 15388672 KB |
| Network: `eth0` gets an address | Passed |
| `sudo poweroff` in the live system | Passed. Device switches off |
| `sudo reboot` in the live system | Passed. Device restarts |
| `tc-backup` of the eMMC onto the Ventoy stick's exFAT partition | Passed after `sudo modprobe exfat` by hand; the file is 800 MB (839,758,659 bytes). The current script loads the driver itself |

**With the installer's questions, 30 December 2026.** Reported by the owner of the unit, with an ISO built that day before the keyboard question was added.

| Test | Result |
| --- | --- |
| Installation with SSH, `qvwm`, Europe/Berlin and hostname `dell3040` | Passed |
| A simple SSH password, typed the same way twice | Accepted |
| Keyboard layout on the desktop | Correct, with the layout chosen in the boot menu before |
| Hostname in the running system | `dell3040` in the prompt and in the network client's request |
| eMMC device name | Once `mmcblk1`, at the next start `mmcblk0`. The system started both times |
| Message `aoe: unknown ioctl` during the installation | Seen. Installation complete all the same |
| Windows key opens the `qvwm` start menu | Passed, after adding the two lines by hand as in Appendix F |

**Sound and video, 30 December 2026.** Reported by the owner of the unit, with the commands and their output.

| Test | Result |
| --- | --- |
| Sound chips present | Codec `10EC5672` and audio processor `808622A8`, both active |
| Sound cards with Tiny Core's own extensions | Only `Intel HDMI/DP LPE Audio` |
| First build of the modules | Did not load: two modules did not name the modules they depend on. Fixed by building all of them in one step |
| Second build: modules load, card `cht-bsw-rt5672` appears, headset jack registered | Passed |
| Test tone in headphones; firmware loaded, version 01.0b.02.02 | Passed. Very loud at the default level |
| After installing permanently and rebooting: card present, modules loaded, start lines in place | Passed. The card numbers had swapped |
| After the reboot: test tone without naming a device, which relies on `~/.asoundrc` | Passed. `speaker-test` reported `Playback device is default` and ran without errors |
| Long runs of the test tone after the reboot, about 90 and 190 seconds | No errors |
| During the first trial, before the permanent installation | Two runs of the test tone ended with `Write error: -5, Input/output error`, after about 45 and 8 seconds. Cause not known; it did not recur after the reboot |
| Speaker route of the sound chip | Silent |
| Beep through the kernel's beeper driver, on the console and in a desktop terminal | Silent |
| Headphone level 50 % | Comfortable |
| `alsamixergui` | Crashed with a segmentation fault |
| `firefox_getLatest.sh` | Built `firefox.tcz`, 164 MB, but did not add it to the start list; Firefox was missing after a restart. Adding `firefox.tcz` to `onboot.lst` and `tce-load -i firefox` brought it back |
| Volume menu under `qvwm`: Louder, Quieter, Mute, Mixer | Reported as working |
| DisplayPort sound to a monitor without speakers, all three devices | `Broken pipe`, audio description empty. Expected for this monitor |
| `vainfo` | i965 driver loaded; formats as listed in section 8 |

The build script from Appendix I was run once more on the PC afterwards. Its twelve modules were identical, byte for byte, to the ones tested on the unit.

### In the emulator

QEMU 8.2 with OVMF UEFI firmware and 2 GB of memory.

| Test | Result |
| --- | --- |
| Build: downloads, checksums, kernel and release number detection, dependency resolution, packing, ISO creation | Passed. ISO 115 MB at that time, named `CorePure64-UEFI-17.1.iso` |
| ISO starts under UEFI as a virtual CD drive and shows its menu | Passed |
| ISO starts from a real Ventoy 1.1.19 installation on an emulated USB stick, in Ventoy's "normal mode" | Passed. Read from the serial port, because screenshots failed after Ventoy's hand-over |
| Live system reaches the prompt; `parted`, `grub-install` and `mkfs.vfat` are loaded from the boot image | Passed |
| Keyboard layout submenu: choosing German returns to the menu without countdown; the live system then has the German layout, including AltGr characters | Passed |
| Menu entry "Live system with SSH" | Passed in part. Address and random password are shown and the server answers; logging in with that password was not tried |
| Menu entry "Live system with Desktop" | Passed. The desktop comes up |
| Menu entry "Install" starts the installer; an empty answer stops it without changes | Passed |
| Installer on an emulated 8 GB `mmcblk0`: partitioning, formatting, copying, GRUB, file check | Passed, after adding `-E nodiscard` to `mkfs.ext4` |
| Installed disk starts by itself with factory-fresh firmware settings | Passed, with the disk attached as SATA |
| Boot settings arrive; extensions folder, `/home` and `/opt` are found by the label `TCDATA` | Passed |
| The keyboard layout chosen in the menu is carried into the installed system | Passed |
| A file in the home folder survives a reboot; `sudo reboot` and `sudo poweroff` work | Passed |
| `tc-backup` onto the Ventoy stick's exFAT partition: driver loaded by the tool, progress display, check, result message | Passed with the final script. The run before it found a bug (the check called `stat`, which Tiny Core does not have), which is fixed |
| `tc-backup`: backup content compared with the source by checksum | Passed |
| `tc-backup`: refuses to overwrite an existing backup | Passed, on ext4 and on exFAT |
| `tc-backup`: target drive too small | Passed with an earlier version of the script. Incomplete file removed, drive unmounted |
| Restore: backup, erase the card, write the backup back | Passed. Card identical to the original by checksum |
| Network on the installed system | Passed. Address by DHCP |
| SSH on the installed system as in section 7: login from outside, still working after power-off and after reboot | Passed |
| Desktop as in section 7: installs and starts by itself at login | Passed. 89 MB of memory in use |
| Firefox auto-start as in section 7 | Passed. About 480 MB of memory in use |
| Other window managers | See Appendix F |

One emulator quirk, for anyone repeating the tests: with the emulated `e1000` network card a reboot hung in the firmware, and with `rtl8139` it did so once. Starts from power-off always worked. This looks like a property of the emulator and was not seen on the 3040.

### The installer's questions, in the emulator

Tested on 30 December 2026 with QEMU 8.2 and OVMF, with ISOs built from that day's versions of the scripts, before the keyboard question and the reduced copying of extensions were added. German was preselected as keyboard layout for the three installations with a hostname. Each line is a complete installation on an emulated 4 GB SATA disk, started afterwards from that disk.

| Installation | Result |
| --- | --- |
| SSH, `qvwm`, Europe/Berlin, hostname `kiosk-01` | Passed |
| SSH, `jwm`, Australia/Sydney, hostname `wyse3040` | Passed |
| SSH, text console only, offset `-5`, hostname left at `box` | Passed |
| No SSH, `flwm_topside`, offset `+1` | Passed, with a build from the morning, before the hostname question existed. Checked by screenshot and by reading the disk afterwards |
| No SSH, no desktop, UTC, hostname `plainbox` | Passed |

What was checked on them:

| Check | Result |
| --- | --- |
| Build with `jwm`, `qvwm`, `xfe` and `qvwm-setup.sh` bundled | Passed. ISO 180 MB |
| The questions accept the answers and show them before the drive name is asked again | Passed |
| SSH: login from outside with the password set in the installer, at the first start and after a reboot | Passed |
| SSH: the server's keys are saved; the key fingerprint is the same before and after a reboot | Passed |
| Desktop starts by itself at the first start and after a reboot | Passed for `qvwm`, `jwm` and `flwm_topside` |
| `qvwm`: start menu icons, desktop shortcuts, no icon bar, Tiny Core background, Tiny Core sphere on the Start button | Passed |
| Time zone: `date` shows `CET`, `AEDT` and the shifted time for `-5` | Passed. With a fixed offset the label reads `UTC` |
| Hostname: prompt, `hostname`, `/etc/hosts` and `/opt/bootsync.sh` show the chosen name, also after a reboot | Passed |
| Backup list reads `etc/shadow` right after the first start, on the plain installation too | Passed |
| Keyboard layout on the desktop: German key positions typed into a terminal under `jwm` and `qvwm` give German characters; the graphics server's log shows layout `de` | Passed |
| `sudo reboot` over SSH | Passed on five installations. On one earlier run the emulator did not come back, see the note on the emulator's reboot quirk above; the repeat came back |

Two findings from these runs:

- **A bug in an intermediate version of the installer.** With a desktop and a non-US layout it stopped with an error while writing the first-start script, before installing the boot loader. It was fixed the same day, and the two affected installations were repeated and passed.
- **Do not restart during the first-start setup.** In one run the test restarted the system seconds after the first login. Afterwards the saved settings held the password but not the SSH keys. The most likely cause is that the restart cut off the backup that the first-start script was writing; this could not be proven. With a pause of 25 seconds it did not happen again.

### Wrong answers and all layouts, in the emulator

Tested on 30 December 2026.

| Test | Result |
| --- | --- |
| ISO built without `qvwm-setup.sh` | Passed. The build prints a note; the installer lists three desktops and asks again after `4` |
| Two different passwords | `Passwords don't match`, then the offer to try again |
| Weak password `abc`, typed twice | Accepted without a warning |
| Invalid answers: desktop `7`, time zone `99` and `+15` | Each asked again |
| Hostnames `-bad` and `a.b` | Refused and asked again; `ok-name` accepted |
| Enter at the last prompt, where the drive name is asked again | `Stopped. Nothing was changed.` The disk had no partitions afterwards |
| "Live system with Desktop" with French preselected at build time, entry chosen in the boot menu | Passed. Settings file written; US key positions gave `azertyuiop qsdfghjkl wxcvbn` |
| Each of the 20 layouts of the menu: settings file from the helper, desktop restarted, log of the graphics server read | Passed. Layout and variant accepted every time, no keyboard error |
| Typed output compared with the expected characters | Done for French, Swiss French, Turkish and Russian. The other layouts were checked through the log only |
| Build option `SSHPW` | Passed. The live system started its SSH server and the test logged in with that password |

### The last changes, in the emulator

These changes came after the installation on the 3040: the installer's keyboard question, copying only the needed extensions, the backup tool offering the first eMMC under any number, and the Windows key under `qvwm`.

| Test | Result |
| --- | --- |
| Installation with the keyboard kept, SSH, `qvwm`, Europe/Berlin, hostname `kiosk-01`; first start and reboot | Passed. 86 extensions on the disk, 86 loaded, 90 MB |
| Windows key opens the `qvwm` start menu on that installation | Passed |
| Kernel messages read right after that installation | No `aoe` line |
| Installation with the keyboard switched in the installer from German to US English, SSH, `jwm`, Australia/Sydney, hostname `wyse3040`; first start and reboot | Passed. The password typed after the switch worked for the SSH login; the installed system has no `kmap=` setting and no keyboard file, as intended for US English. 78 extensions on the disk, 78 loaded, 40 MB |
| Installation with the keyboard kept, SSH only, offset `-5`; first start and reboot | Passed. 3 extensions on the disk, 3 loaded, 6 MB |
| `tc-backup` on an emulated eMMC | Passed. It offers `mmcblk0`. A unit whose eMMC is numbered `mmcblk1` could not be emulated |

### The flat qvwm look, in the emulator

Tested on 31 December 2026 with an ISO built from the scripts in Appendices G and H and the extension from the project qvwm-flat, in QEMU with UEFI firmware.

| Test | Result |
| --- | --- |
| Build with `qvwm-flat.tcz` next to the build script | Passed. The build names the extension and packs it into the ISO |
| Installer's desktop list | Shows "4) qvwm (flat look, light and dark)" |
| Installation with that choice, no SSH, hostname `flatbox` | Passed. `onboot.lst` on the disk lists `qvwm-flat.tcz` and not `qvwm.tcz` |
| First start from the disk | Passed. Desktop in the light look with the Tiny Core background, the three shortcuts and the taskbar |
| Windows key, then arrow keys to Programs → Terminal | Passed. The terminal opens |
| `tc-theme dark` in that terminal | Passed. Frames, taskbar and desktop turn dark; the terminal stays open |
| Restart in the dark look | Passed. The dark look is kept, with the dark desktop colour |
| `tc-theme light` | Passed. Light look and Tiny Core background are back; the terminal stays open |
| A first build of the extension, linked for Ubuntu's program loader | Failed: the desktop stayed black and the shell said `qvwm: not found`, because Tiny Core has no `/lib64`. The build script now links for Tiny Core's loader in `/lib` and checks that |

The rows above were tested with the extension as it was before smooth text. The same day the extension got smooth text, and these tests ran with a new ISO and the hostname `fontbox`:

| Test | Result |
| --- | --- |
| Build of the ISO with the new extension | Passed. The build also fetches `libXft.tcz` and what it needs |
| Installation with "4) qvwm (flat look, light and dark)", no SSH | Passed, no error reported |
| First start from the disk | Passed. Light look; title bars, start menu, taskbar, clock and icon labels in Selawik with smooth edges |
| The font file's name changed in the setting | `qvwm` falls back to the bitmap fonts and the text looks different. This shows the smooth text is Selawik and not another font |
| `tc-theme dark`, `tc-theme light`, `tc-theme dark` in one session | Passed. Each switch takes effect; the terminal stays open |
| Restart in the dark look | Passed. The dark look and the smooth text are kept |
| Two switches in one session, before the repair | Failed: the second switch did nothing. `qvwm` ignored every restart request after the first one. The patch now repairs that |

On 1 January 2027 `tc-theme` got the choice `classic`. These tests ran with a new ISO, the same extension and the hostname `classicbox`:

| Test | Result |
| --- | --- |
| Installation with "4) qvwm (flat look, light and dark)", no SSH | Passed, no error reported |
| First start from the disk | Passed. Light look with smooth text |
| **Start → Settings → Appearance → Classic**, chosen with the Windows key and the arrow keys | Passed. The menu shows Light, Dark and Classic; the original `qvwm` look with bitmap text appears and the Tiny Core background stays |
| `tc-theme light`, then `tc-theme classic`, in a terminal | Passed. Each switch takes effect; the terminal stays open |
| `tc-theme toggle` in the classic look | Passed. Changes to the dark look |
| Restart in the classic look | Passed. The classic look is kept |
| The key S in the start menu | Failed: it opened **Shut down**, because **Settings** and **Shut down** both used S. Shut down now uses U |

After that repair, with one more ISO and the hostname `keybox`:

| Test | Result |
| --- | --- |
| Installation with "4) qvwm (flat look, light and dark)", no SSH | Passed, no error reported |
| Windows key, then S | Passed. Opens **Settings** |
| Windows key, then U | Passed. Opens the Shut down dialog |
| Right-click on the desktop, then F | Passed. The menu shows; F starts the file manager. Before, **Refresh** and **Files** both used F; Refresh now uses R |

Later the same day the extension got hover highlights and a new place for the accent bar. With an ISO built with that extension and the hostname `hoverbox`:

| Test | Result |
| --- | --- |
| Installation with "4) qvwm (flat look, light and dark)", no SSH | Passed; the flat light desktop starts |
| Pointer over the close button | Passed. The button turns red |
| Pointer over the maximise button | Passed. The button turns grey, and close is no longer red |
| Accent bar of the active window's taskbar button | Passed. A short bar at the left, under the icon |
| Pointer over the Start button | Not confirmed. In the light look the change is small and did not show clearly in the picture of the whole screen; on the virtual screen it was visible |

Further checks ran on a virtual screen on the build PC and are listed in the README of qvwm-flat. Not tested: the flat look on a real 3040, and the menu entries **Light** and **Dark** (the switch to those two was done with the command).

### Updating an installed system, in the emulator

Tested on 1 January 2027. A system was installed from an ISO with Tiny Core 16.2 (kernel 6.12.11), with SSH, `qvwm`, Europe/Berlin and the hostname `oldbox`. On it a file was put into `/home/tc`, a line was added to `~/.qvwmrc`, and two extensions were added that no ISO carries: `myown.tcz` and `mymod-6.12.11-tinycore64.tcz`. Then the installer of an ISO with Tiny Core 17.1 (kernel 6.18.35) and the flat look was run on that drive.

| Test | Result |
| --- | --- |
| Installer on the empty drive | Passed. No update is offered; it installs as before |
| Installer on the installed drive | Passed. It offers "Update it" and "Erase the drive and install anew" |
| Choice 2, erase | Passed as far as checked: the installation questions follow. Stopped there |
| Choice 1, update: the two `qvwm` questions, both answered yes | Passed |
| The list before the update | Passed. Kernel 6.12.11 to 6.18.35; 46 extensions to replace; `graphics` and `i2c` exchanged for the new kernel; `myown` kept; a warning for `mymod-6.12.11-tinycore64` |
| The update itself | Passed, "Update finished. No error reported." The boot menu file kept its old date |
| First start after the update | Passed. The flat light desktop appears. The one-time setup has run and removed its own trigger; its message on the screen was not captured |
| Kernel, hostname, time zone | Passed: `6.18.35-tinycore64`, `oldbox`, `CET` |
| File in `/home/tc`, password of `tc`, SSH server | Passed: the file is there, the password entry is set, the SSH server runs |
| Extensions | Passed. `graphics` and `i2c` exist for the new kernel only; `qvwm-flat.tcz` is loaded at start in place of `qvwm.tcz`; `myown.tcz` and the old `mymod` are still on the drive |
| `~/.qvwmrc` | Passed. Rewritten; the old file with the added line is kept as `~/.qvwmrc.before-update` |
| Restart of the updated system | Passed. The flat desktop comes back, with an own change to `~/.qvwmrc` (clock shown as `12.50` instead of `12:50`) in effect |
| Second update with the same ISO, desktop setup declined | Passed. Nothing to replace, 85 extensions already current, no error |
| Start after the second update | Passed. The flat desktop appears and the own clock format is still in effect |

The whole sequence ran twice from the same old system, with the same result.

One finding that is not about the update: a line starting with `#` in `~/.qvwmrc` makes `qvwm` ignore the whole file and start with its built-in settings, without the shortcuts and menus. With the line removed the desktop was back. Comments in that file start with `;`.

Not tested: the update on a real 3040; a drive installed by an ISO built before 1 January 2027 (its layout is the same, by its script); an update while SSH is not installed or with `jwm` or `flwm_topside` as desktop; a drive that is nearly full; and a power cut during the update.

### Wine, in the emulator

Tested on 1 January 2027, on a system installed from the ISO with the flat `qvwm` desktop, with 2 GB of memory and a network connection.

| Test | Result |
| --- | --- |
| `tce-load -wi wine-latest` | Passed. 99 MB downloaded; no further extension was needed |
| `wine --version` | `wine-9.21` |
| `wine notepad`, the 64-bit Notepad | Passed. The window opens inside a `qvwm` frame |
| The 32-bit Notepad from Wine's `syswow64` folder | Passed. The file's header shows a 32-bit program, and Wine's log names its 32-bit mode |
| Restart | Passed. `wine` is available again, and Notepad starts |
| Memory after the restart, Wine loaded, nothing running | 105 MB used, 1,716 MB available, of 1,987 MB |
| Storage | `~/.wine` 282 MB; 471 MB used on the data partition in total |
| Window position | Wine asks for the top-left corner itself. A position rule for `notepad.exe` in `~/.qvwmrc` did not move the window to the place named |
| Maximise button | Missing on Notepad's frame, although the window's hints allow maximising. The cause was not looked into |

Not tested: any Windows program other than Wine's own Notepad, an installer, sound, printing, 3D graphics, the add-ons Mono and Gecko, and Wine on a real 3040.

### Java, in the emulator

Tested on 2 January 2027, on systems installed from the ISO with the flat `qvwm` desktop, with 2 GB of memory and a network connection. The test program prints the Java version and opens a Swing window with a label, a text field, a button, a check box and a selection list.

| Test | Result |
| --- | --- |
| `tce-load -wi adoptopenjdk-8-jre`, then `java -version` | Failed: "cannot enable executable stack as shared object requires: Invalid argument". `java` itself is found at once, without a new login |
| The same with `GLIBC_TUNABLES=glibc.rtld.execstack=2` in front | Passed. Version 1.8.0_422 |
| Temurin 21 and Oracle 25 archives, unpacked in `~/java` | Failed at first: "not found", as there is no `/lib64` |
| The same after `sudo ln -s /lib /lib64` | Passed. Versions 21.0.13.1 and 25.0.5.1 |
| Compiling the test program with Temurin's `javac --release 8` | Passed |
| Swing window, all three versions | Failed at first: `libXtst.so.6` missing, and `libXi.so.6` once |
| The same after `tce-load -wi libXtst libXi libXrender` | Passed with all three. The window is drawn completely, inside a `qvwm` frame with three title buttons |
| Memory in use with the window open | Temurin 21: 160 MB, Oracle 25: 176 MB, Java 8: 142 MB; 113 MB without it |
| Storage | Temurin 21: 346 MB, Oracle 25: 377 MB unpacked; the downloads are 208 MB and 217 MB |
| Restart with `ln -s /lib /lib64` in `/opt/bootlocal.sh` | Passed. The link is there, both archives in `~/java` start |
| Restart with the loader setting in `~/.profile` | Failed. The setting is not active in a terminal on the desktop, and Java 8 stops as before |
| Restart with the line in `/opt/bootlocal.sh` that writes `/etc/profile.d/java8.sh` | Passed, once, on a second test system. The setting is active and `java -version` prints 1.8.0_422 |

Not tested: a real Java application, JavaFX, sound, a JRE-only archive, the repository's `java-installer` and `mkjavapkg`, the setting written from `/opt/bootsync.sh`, and Java on a real 3040. `bootlocal.sh` runs while the system is still starting, so on other hardware the login could come before the setting is written; in the one run in the emulator it did not.

### Not covered

- **Details of the first installation on the 3040**, made before the installer had questions. It worked, but the ISO build and the individual checks were not recorded.
- **On a 3040: the installer's keyboard question, the installation with only the needed extensions, and the desktops `jwm` and `flwm_topside` chosen in the installer.** The unit was installed with `qvwm`, before the keyboard question and the reduced copying existed.
- **Every key of every layout.** For 16 of the 20 layouts only the acceptance by the graphics server was checked.
- **The answer `n` after a failed password.**
- **A complete backup with the current build.** The backup tool's only change since 28 December is the drive it offers. That prompt was checked; a full backup was not run again.
- **"Live system with SSH" with the current build.** It is unchanged and was last started on 28 December.
- **Restoring a backup on a 3040**, and whether a restored ThinOS starts.
- **Starting the firmware from an eMMC or SD device in the emulator.** Its firmware could not boot from the emulated card, so the installed disk was attached as a SATA drive for the boot tests. The installation itself ran on `mmcblk0`.
- **The Docker command in section 1.** The build ran in Ubuntu 24.04 with the same tools (GRUB 2.12, xorriso, mtools) unpacked by hand, and only with the UEFI part of GRUB. The step that installs the tools inside the Debian container, and the legacy BIOS boot part of the ISO, did not run.
- **The build options `SSHKEY`, `LAYOUTS` and `EXTRA`.**
- **Sound: the microphone inputs, sound over DisplayPort to a display with speakers, and the steps of section 8 typed in the order printed there.** Also not covered: playing for longer than a few minutes, and the cause of the two input/output errors seen in the first trial.
- **The Docker command for `build-sound-modules.sh`.** The script ran with a compiler unpacked by hand (GCC 13.2), not in the Debian container, which brings a newer compiler. Tiny Core builds its kernel with GCC 15.2.
- **Video playback with hardware decoding.** Only the list of formats was read.
- **Logging in with the random password** of "Live system with SSH". The server answered and the password was shown; the login itself was tested only with a password set by hand.
- **A backup onto an NTFS drive**, and Firefox's `--kiosk` option.

## Appendix F: Window managers compared

The desktop step in section 7 installs Tiny Core's default window manager, `flwm_topside`. These alternatives from the 17.x repository were each started once in the emulator, on the installed system, with one terminal window open. A window manager is chosen with the boot setting `desktop=<name>`, as shown for `jwm` in section 7.

| Window manager | Taskbar shows open windows | Start menu | Worked right after `tce-load` | Overlaps the icon bar | Memory in use after start |
| --- | --- | --- | --- | --- | --- |
| `flwm_topside` (default) | No taskbar | No | Yes | No | 89 MB |
| `jwm` | Yes, at the top | Yes | Yes | No | 146 MB |
| `fluxbox` | Yes, at the top | No, right-click menu | Yes | No | 135 MB |
| `icewm` | Yes, at the top | Yes | Yes | No | 142 MB |
| `qvwm` | Yes, at the bottom | Yes | Yes | Yes | 139 MB |
| `openbox` with `tint2` | Yes, at the bottom | No, right-click menu | No | Yes | Not measured |
| `flwm_topside` with `tint2` | No | No | Panel only | Yes | 125 MB |

Notes on single entries:

- **`jwm`:** thin taskbar with window list, four workspaces, clock and exit button. The only message at start was a warning about an optional menu file. Extension size about 100 KB.
- **`fluxbox`:** toolbar with workspace switcher, window buttons and clock. It replaces the Tiny Core background with its own dark pattern.
- **`icewm`:** taskbar with start button, quick-launch icons, five workspaces and clock. With its default theme the terminal opened at the top-left, with its title bar under the taskbar.
- **`qvwm`:** imitates Windows 95. As it comes, its setup shows a "Netscape Navigator" icon and several missing icon images. The section below sets it up properly.
- **`openbox` with `tint2`:** `openbox` has no taskbar of its own; `tint2` provides it and is started from a file in `~/.X.d`. The `openbox` extension does not start on 17.x as it comes, because libraries it needs are not declared as dependencies. It worked after also loading `Xorg-7.7-3d`, `libEGL`, `libGLESv2` and `pcre`, in addition to `openbox-config`. Loading only part of the graphics libraries made the graphics server crash. `tint2` is marked "TESTING" in the repository.
- **`flwm_topside` with `tint2`:** the panel appears with workspace number and clock, but open windows get no button. This combination does not give a working taskbar.

Limits of this comparison:

- **Memory figures.** All figures except the default's were measured with the 3D graphics libraries loaded, left over from the `openbox` attempts. They are higher than on a fresh installation and comparable only with each other.
- **"Worked right after `tce-load`".** The window managers were installed one after another on the same test system, so this is not proof that each one needs nothing else on a fresh installation.
- **Overlap with the icon bar.** The icon bar is the extension `wbar`. Without it the overlap is gone; this was tested for `qvwm` only, see below.
- **Real hardware.** Of these, only `qvwm` ran on a 3040, set up by the installer.

Not tested: `hackedbox`, `windowmaker`, `i3`, `ratpoison` and `wmfs2`, which by their design have no taskbar with window buttons, and `Xorg-jwm-desktop`, which was only seen by name in the repository listing.

### Setting up `qvwm`

The installer sets `qvwm` up completely if you answer its desktop question with `4`; the steps below are then not needed. They are for adding `qvwm` to an existing installation.

`qvwm` is the only window manager in the repository that deliberately looks like Windows 95. The extension is version 1.1.12, whose last upstream release dates from 2006, and its packager warns that it may not be stable everywhere. As it comes, its configuration points to a Debian theme and to images that are not in the extension. The script `qvwm-setup.sh`, which comes with this guide, repairs that.

Install the desktop without the icon bar `wbar`, plus `qvwm` and the file manager `xfe`:

```sh
tce-load -wi Xorg-7.7 flwm_topside aterm Xprogs graphics-KERNEL qvwm xfe
```

The script is listed in full in Appendix H. Copy `qvwm-setup.sh` to the device, for example on a USB stick or over SSH, and run it as user `tc`:

```sh
sh qvwm-setup.sh
```

Then set the boot setting and restart:

```sh
sudo mount /dev/mmcblk0p1
sudo sed -i '/^  linux /s/$/ desktop=qvwm/' /mnt/mmcblk0p1/EFI/BOOT/grub/grub.cfg
sudo umount /mnt/mmcblk0p1
sudo reboot
```

What the script does:

- **Start menu.** Programs (Files, Web browser, Terminal, Editor, Install software), Settings (Control Panel, taskbar position), Run, Shut down and Exit to prompt. Every entry starts a program that exists on Tiny Core. The entry "Web browser" needs `firefox-ESR` from section 7.
- **Desktop shortcuts.** Files, Web browser and Terminal replace the old shortcuts.
- **Icons.** It writes 18 simple icons of its own to `~/.qvwm/images` and uses them for the menu, the shortcuts, title bars and taskbar buttons.
- **Windows key.** The left and right Windows keys open the start menu, in addition to Ctrl+Esc.
- **Volume.** The Settings menu gets a Volume submenu with Louder, Quieter, Mute on/off and Mixer. It calls a small helper, `~/.local/bin/tc-volume`, which finds the playback control of the default sound card by itself, remembers the level in `~/.tc-volume` and sets it again when the desktop starts. The entries need a working sound card, see section 8.
- **Tiny Core look.** The Start button shows the Tiny Core sphere, drawn from Tiny Core's own icon `core.png`. `qvwm` has no setting for the Start button; it shows the default icon, so the sphere also marks windows that have no icon of their own. The Tiny Core background, a colour gradient with the logo, is painted again a few seconds after `qvwm` has started, by a start file `~/.X.d/background`; without it `qvwm` paints its plain blue over it.
- **Clock and pager.** 24-hour clock, and the 3×3 workspace pager is switched off.
- **Window positions.** The terminal and `xfe` open clear of the desktop shortcuts instead of on top of them.

It writes `~/.qvwmrc`, `~/.qvwm`, `~/.X.d/background`, `~/.X.d/volume`, `~/.local/bin/tc-volume` and, only if it does not exist yet, `~/.config/xfe/xferc`. An existing `~/.qvwmrc` is kept as `~/.qvwmrc.old`. All of them are in `/home`, so they survive a reboot. To change the menu later, edit the sections `[StartMenu]` and `[Shortcuts]` in `~/.qvwmrc`.

Tested in the emulator, on the installed test system:

| Test | Result |
| --- | --- |
| `qvwm` without `wbar` | Passed. The taskbar is free |
| `xfe` installs and starts | Passed. No missing libraries |
| Script run from a clean state, then desktop restarted | Passed. `qvwm` reported no errors |
| Start menu opened by keyboard, with icons | Passed |
| Desktop shortcuts shown with icons | Passed |
| 24-hour clock, no pager | Passed |
| Terminal and `xfe` open clear of the shortcuts, both in the taskbar | Passed |
| Memory in use with `xfe` and a terminal open | 137 MB, with the 3D graphics libraries still loaded |
| Tiny Core background and sphere on the Start button, on a system installed with the installer's choice `4` | Passed on 30 December. 92 MB of memory in use after the start, without the 3D libraries |
| On the test 3040, installed with the installer's choice `4` | Reported as working by the owner, with the right keyboard layout. The Windows key worked after the two lines below were added by hand |

Not tested:

- **Clicking with the mouse, in the emulator.** The menu was opened with Ctrl+Esc, and `xfe` and the terminal were started from outside, not through the menu or a shortcut.
- **Firefox and the other menu entries under `qvwm`.** Only that the commands exist was checked.
- **The install command above as one step, typed by hand.** The installer loads the same set of extensions, and that was tested.
- **Other programs' window positions.** Only the terminal and `xfe` were given a position; other programs may still open at the top-left.

**Adding the Windows key by hand.** On a `qvwm` system set up with an earlier version of the script, where `grep Super_L ~/.qvwmrc` prints nothing, run these two commands once and then choose **Restart qvwm** from the right-click menu of the desktop. This was done on the test 3040 and worked.

```sh
cp ~/.qvwmrc ~/.qvwmrc.bak
awk '{print} /^\[ShortCutKeys\]/{print "Super_L\tNone\tQVWM_POPUP_START_MENU"; print "Super_R\tNone\tQVWM_POPUP_START_MENU"}' ~/.qvwmrc.bak > ~/.qvwmrc
```

Known side effects: the labels of the desktop shortcuts keep a small blue box behind their text, and for the first seconds after login the desktop is plain blue before the Tiny Core background appears.

### Flat look instead of the Windows 95 look (optional)

The separate project [qvwm-flat](https://github.com/picpp/qvwm-flat) patches `qvwm` and builds it as the extension `qvwm-flat.tcz`. With it, windows get flat frames with rounded corners and thin line symbols for minimise, maximise and close, and the taskbar, menus and dialogs lose their raised edges. The text of title bars, menus, taskbar and icon labels is drawn with smooth edges in the font Selawik, Microsoft's open font with the letter widths of the Windows font Segoe UI; it comes with the extension. The start menu stays a cascading list.

To get it, put the three files that project builds (`qvwm-flat.tcz`, `qvwm-flat.tcz.dep`, `qvwm-flat.tcz.md5.txt`) next to `build-tc-iso.sh` before building the ISO in section 1. The installer then shows its fourth desktop choice as "qvwm (flat look, light and dark)" and installs that extension in place of Tiny Core's own `qvwm`.

The setup script from Appendix H notices the patched `qvwm` and sets up a light and a dark look. **Start → Settings → Appearance** switches between them, and so does this command in a terminal:

```sh
tc-theme dark
```

`tc-theme light` switches back and `tc-theme toggle` changes to the other one. `tc-theme classic` brings back the original `qvwm` look with its bitmap text; the menu has it as **Classic**. Open windows stay open, and the choice is kept across restarts. The dark look paints the desktop in a dark colour; the light and the classic look keep the Tiny Core background. Only the parts `qvwm` draws change: the inside of each program keeps its own colours and its own fonts.

In the light and the dark look the buttons react to the pointer. Minimise and maximise get a grey background while the pointer is over them, and close turns red. The Start button and the taskbar buttons of windows that are not active lighten. The active window's taskbar button carries a short coloured bar at the left, under its icon. The colours are the settings `FlatHoverColor`, `ButtonHoverColor` and `FlatAccentColor` in the two theme files.

An extension built before smooth text was added switches only once per login; a second `tc-theme` call does nothing until the next login. The current extension repairs that.

This was tested in the emulator and not on a 3040; see Appendix E. To change an installation that already runs `qvwm`, use the installer's update (section 6): it offers the switch to the flat look.

## Appendix G: The build script

This is the complete `build-tc-iso.sh`. It writes five pieces into the ISO: the installer (`tc-uefi-install`), the backup tool (`tc-backup`), the SSH starter (`tc-live-ssh`), the keyboard helper for the desktop (`tc-xkbconf`) and a login script that runs what was chosen in the boot menu. It also writes the list of keyboard layouts for the installer and packs `qvwm-setup.sh` from Appendix H into the ISO, if that file lies next to it.

```bash
#!/bin/bash
# Builds a UEFI live and installer ISO of Tiny Core Linux (64-bit).
#
# Run on a Linux host with Docker, in the folder that holds this file:
#
#   docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-tc-iso.sh
#
# Options, passed with "-e NAME=value" before "debian:trixie":
#   KMAP=qwertz/de-latin1   keyboard layout selected when the menu opens
#                           (default: US; the boot menu can change it)
#   LAYOUTS="qwerty/uk=UK English;qwertz/hu=Hungarian"
#                           replaces the list in the boot menu's layout submenu
#   SSHKEY="ssh-ed25519 AAAA... me"
#                           public key that may log in over SSH as user tc
#   SSHPW=secret            fixed SSH password for user tc (stored readable in
#                           the ISO). With SSHKEY or SSHPW, SSH starts in every
#                           menu entry; without them only "Live system with
#                           SSH" starts it, with a random password on screen
#   EXTRA="nano"            more extensions to load at boot (space separated)
#   TCVER=17.x              Tiny Core release folder
#
# Result: CorePure64-UEFI-<version>.iso in the same folder, for example
# CorePure64-UEFI-17.1.iso, named after the release it was built from.
# The keyboard layout is chosen in the boot menu and is carried over to the
# installed system. Layout names are the paths below /usr/share/kmap in the
# kmaps extension, without ".kmap".
# Everything the ISO needs is packed into its boot image, so the live system
# and the installer work without network and without access to the ISO file.
#
# The desktop of "Live system with Desktop" is Tiny Core's default,
# flwm_topside. The installer also offers jwm and qvwm.
#
# The installer asks for keyboard, SSH, desktop, time zone and hostname before it erases
# anything. Put qvwm-setup.sh next to this file, or qvwm is not offered.
# Put qvwm-flat.tcz and qvwm-flat.tcz.dep (from the project qvwm-flat) next to
# this file as well, and the installer's qvwm choice installs that patched
# qvwm with its flat light and dark look in place of the Windows 95 look.
#
# If the chosen drive already holds an installation made by this installer,
# it offers to update it instead: kernel, system image, boot loader and the
# extensions the ISO carries are replaced; /home, /opt, saved settings and
# all other extensions are kept.
#
# Tested in the QEMU emulator with UEFI firmware and on a Dell Wyse 3040
# (live system, backup tool, installation with SSH, qvwm, time zone and
# hostname). See README.md for what was and was not verified.

set -euo pipefail

TCVER=${TCVER:-17.x}
KMAP=${KMAP:-}
EXTRA=${EXTRA:-}
SSHKEY=${SSHKEY:-}
SSHPW=${SSHPW:-}
BASE=http://tinycorelinux.net/$TCVER/x86_64
EXT="parted dosfstools grub2-multi kmaps"
ONDEMAND="openssh Xorg-7.7 flwm_topside aterm wbar Xprogs graphics-KERNEL jwm qvwm xfe"
LAYOUTS=${LAYOUTS:-"qwerty/uk=UK English;qwertz/de-latin1=German;\
qwertz/de-latin1-nodeadkeys=German (no dead keys);qwertz/sg-latin1=Swiss German;\
qwertz/fr_CH-latin1=Swiss French;azerty/fr-latin1=French;azerty/be-latin1=Belgian;\
qwerty/es=Spanish;qwerty/it=Italian;qwerty/pt-latin1=Portuguese;\
qwerty/br-abnt2=Brazilian;qwerty/nl=Dutch;qwerty/dk-latin1=Danish;\
qwerty/no-latin1=Norwegian;qwerty/fi-latin1=Swedish and Finnish;qwerty/pl=Polish;\
qwertz/cz=Czech;qwertz/hu=Hungarian;qwerty/tr_q-latin5=Turkish;qwerty/ru=Russian"}

# ---------------------------------------------------------------- tools
need() { command -v "$1" > /dev/null 2>&1; }
if ! need grub-mkrescue || ! need xorriso || ! need mformat || ! need cpio \
   || ! need wget || [ ! -d /usr/lib/grub/x86_64-efi ]; then
  if need apt-get && [ "$(id -u)" = 0 ]; then
    echo "== Installing build tools"
    apt-get update -q
    apt-get install -y -q --no-install-recommends wget cpio gzip xorriso squashfs-tools \
      mtools grub-common grub-pc-bin grub-efi-amd64-bin
  else
    echo "Missing tools. Needed: grub-mkrescue with the x86_64-efi modules,"
    echo "xorriso, mtools, cpio, wget. Run this in the Debian container."
    exit 1
  fi
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
ISO=$W/iso
ST=$W/stage
OPT=$ST/tmp/builtin/optional
mkdir -p "$ISO/boot/grub" "$OPT" "$ST/opt/tcinstall" "$ST/usr/bin" "$ST/etc/profile.d"

# ---------------------------------------------------------------- kernel and system image
echo "== Downloading kernel and system image ($TCVER)"
for f in vmlinuz64 corepure64.gz; do
  wget -nv -O "$ST/opt/tcinstall/$f" "$BASE/release/distribution_files/$f"
  wget -nv -O "$W/$f.md5.txt" "$BASE/release/distribution_files/$f.md5.txt"
  (cd "$ST/opt/tcinstall" && md5sum -c "$W/$f.md5.txt")
done

KVER=${KVER:-$(grep -a -o '[0-9]\+\.[0-9]\+\.[0-9]\+-tinycore64' "$ST/opt/tcinstall/vmlinuz64" |
  head -n 1 || true)}
if [ -z "$KVER" ]; then
  echo "Could not read the kernel version from vmlinuz64."
  echo "Pass it by hand, for example: -e KVER=6.18.35-tinycore64"
  exit 1
fi
echo "   kernel version: $KVER"

# Release number, read from the system image itself (for example 17.1).
REL=$( (gzip -dc "$ST/opt/tcinstall/corepure64.gz" 2> /dev/null |
  cpio -i --quiet --to-stdout usr/share/doc/tc/release.txt 2> /dev/null || true) |
  tr -cd '0-9A-Za-z.' | head -c 20)
if [ -z "$REL" ]; then
  REL=$(wget -q -O - "$BASE/release/" |
    grep -o 'CorePure64-[0-9][0-9.]*\.iso' | head -n 1 |
    sed 's/^CorePure64-//; s/\.iso$//' || true)
fi
[ -n "$REL" ] || REL=$TCVER
echo "   release: $REL"
OUT=$PWD/CorePure64-UEFI-$REL.iso

# ---------------------------------------------------------------- extensions
fetch_ext() {
  local n d
  n=${1%.tcz}
  n=${n/%-KERNEL/-$KVER}
  [ -f "$OPT/$n.tcz" ] && return 0
  echo "   $n.tcz"
  wget -q -O "$OPT/$n.tcz" "$BASE/tcz/$n.tcz" || { echo "Download failed: $n.tcz"; exit 1; }
  wget -q -O "$OPT/$n.tcz.md5.txt" "$BASE/tcz/$n.tcz.md5.txt" ||
    { echo "Download failed: $n.tcz.md5.txt"; exit 1; }
  (cd "$OPT" && md5sum -c --quiet "$n.tcz.md5.txt")
  if wget -q -O "$OPT/$n.tcz.dep" "$BASE/tcz/$n.tcz.dep"; then
    for d in $(tr -d '\r' < "$OPT/$n.tcz.dep" | awk '{print $1}'); do
      fetch_ext "$d"
    done
  else
    rm -f "$OPT/$n.tcz.dep"
  fi
}

EXT="$EXT $EXTRA"
echo "== Downloading extensions and their dependencies"
: > "$ST/tmp/builtin/onboot.lst"
for e in $EXT; do
  fetch_ext "$e"
  e=${e%.tcz}
  echo "${e/%-KERNEL/-$KVER}.tcz" >> "$ST/tmp/builtin/onboot.lst"
done
# Bundled but loaded only when chosen in the boot menu: SSH server and desktop.
for e in $ONDEMAND; do
  fetch_ext "$e"
done
# Optional: the patched qvwm with the flat look, if it lies next to this file.
# Its dependencies are those of qvwm, which were fetched just above.
if [ -f "$PWD/qvwm-flat.tcz" ]; then
  if [ ! -f "$PWD/qvwm-flat.tcz.dep" ]; then
    echo "qvwm-flat.tcz is here but qvwm-flat.tcz.dep is missing."; exit 1
  fi
  echo "   qvwm-flat.tcz (from this folder)"
  if [ -f "$PWD/qvwm-flat.tcz.md5.txt" ]; then (cd "$PWD" && md5sum -c --quiet qvwm-flat.tcz.md5.txt); fi
  cp "$PWD/qvwm-flat.tcz" "$PWD/qvwm-flat.tcz.dep" "$OPT/"
  for d in $(tr -d '\r' < "$PWD/qvwm-flat.tcz.dep" | awk '{print $1}'); do
    fetch_ext "$d"
  done
fi

# Keyboard layouts the installer offers: the same list as the boot menu.
{ echo "us=US English"; echo "$LAYOUTS" | tr ';' '\n' | sed '/^$/d'; } > "$ST/opt/tcinstall/layouts"
if [ -n "$KMAP" ] && ! grep -q "^$KMAP=" "$ST/opt/tcinstall/layouts"; then
  echo "$KMAP=$KMAP" >> "$ST/opt/tcinstall/layouts"
fi

# ---------------------------------------------------------------- installer
cat > "$ST/usr/bin/tc-uefi-install" << 'INSTALLER_END'
#!/bin/sh
# Installs Tiny Core Linux to one drive for UEFI boot.
#   tc-uefi-install            asks for the drive
#   tc-uefi-install mmcblk0    installs to the named drive
# EVERYTHING ON THE DRIVE IS ERASED, unless the drive holds an installation
# made by this installer and you choose to update it. Run as user tc.

set -e
SRC=/opt/tcinstall

# ---- optional settings, asked before anything is erased
SSH=no; DESK=none; TZR=""; HN=""
ask_options() {
  # Keyboard first, so that the password below is typed with the right layout.
  KEYMAP=""
  if [ -f /etc/sysconfig/keymap ]; then . /etc/sysconfig/keymap; fi
  KEYMAP=${KEYMAP:-us}
  if [ -f $SRC/layouts ]; then
    echo "Keyboard layout:"
    awk -F= '{n[NR] = $2} END {h = int((NR + 1) / 2)
      for (i = 1; i <= h; i++) printf "  %2d) %-28s %s\n", i, n[i],
        (i + h <= NR ? sprintf("%2d) %s", i + h, n[i + h]) : "")}' $SRC/layouts
    while :; do
      printf "Choice [keep %s]: " "$KEYMAP"; read A
      case "$A" in
        "") break ;;
        *[!0-9]*) continue ;;
      esac
      K=$(sed -n "${A}p" $SRC/layouts | cut -d= -f1)
      if [ -z "$K" ]; then continue; fi
      F=/usr/share/kmap/$K.kmap
      if [ "$K" = us ]; then F=/usr/share/kmap/qwerty/us.kmap; fi
      if [ ! -f $F ]; then echo "This layout is not in the ISO."; continue; fi
      sudo loadkmap < $F
      echo "KEYMAP=$K" | sudo tee /etc/sysconfig/keymap > /dev/null
      KEYMAP=$K
      echo "Keyboard layout is now $K."
      break
    done
    echo
  fi

  printf "Enable SSH on the installed system? [y/N]: "
  read A
  case "$A" in
    y|Y)
      SSH=yes
      echo "Set the password for user tc (used for SSH)."
      until sudo passwd tc; do
        printf "Password not set. Try again? [Y/n]: "; read A
        case "$A" in n|N) SSH=no; break ;; esac
      done ;;
  esac

  echo
  echo "Desktop:"
  echo "  1) none, text console only"
  echo "  2) flwm_topside (Tiny Core default)"
  echo "  3) jwm (taskbar and start menu)"
  if [ -f $SRC/qvwm-setup.sh ]; then
    if [ -f /tmp/builtin/optional/qvwm-flat.tcz ]; then echo "  4) qvwm (flat look, light and dark)"
    else echo "  4) qvwm (Windows 95 look)"; fi
  fi
  while :; do
    printf "Choice [1]: "; read A
    case "$A" in
      ""|1) DESK=none ;;
      2) DESK=flwm_topside ;;
      3) DESK=jwm ;;
      4) [ -f $SRC/qvwm-setup.sh ] || continue; DESK=qvwm ;;
      *) continue ;;
    esac
    break
  done

  echo
  echo "Time zone:"
  echo "   0) UTC, no setting           8) Asia/Kolkata"
  echo "   1) Europe/London             9) Asia/Shanghai"
  echo "   2) Europe/Berlin            10) Asia/Tokyo"
  echo "   3) Europe/Athens            11) Australia/Sydney"
  echo "   4) Europe/Moscow            12) America/Sao_Paulo"
  echo "   5) America/New_York         13) America/Chicago"
  echo "   6) America/Los_Angeles      14) America/Denver"
  echo "   7) Asia/Dubai"
  echo "  or a fixed offset from UTC without summer time, such as +1 or -5"
  while :; do
    printf "Choice [0]: "; read A
    case "$A" in
      ""|0) TZR="" ;;
      1) TZR="GMT0BST,M3.5.0/1,M10.5.0" ;;
      2) TZR="CET-1CEST,M3.5.0,M10.5.0/3" ;;
      3) TZR="EET-2EEST,M3.5.0/3,M10.5.0/4" ;;
      4) TZR="MSK-3" ;;
      5) TZR="EST5EDT,M3.2.0,M11.1.0" ;;
      6) TZR="PST8PDT,M3.2.0,M11.1.0" ;;
      7) TZR="GST-4" ;;
      8) TZR="IST-5:30" ;;
      9) TZR="CST-8" ;;
      10) TZR="JST-9" ;;
      11) TZR="AEST-10AEDT,M10.1.0,M4.1.0/3" ;;
      12) TZR="BRT3" ;;
      13) TZR="CST6CDT,M3.2.0,M11.1.0" ;;
      14) TZR="MST7MDT,M3.2.0,M11.1.0" ;;
      # POSIX counts the other way round: UTC+1 is written UTC-1
      +[1-9]|+1[0-4]) TZR="UTC-${A#+}" ;;
      -[1-9]|-1[0-2]) TZR="UTC+${A#-}" ;;
      *) continue ;;
    esac
    break
  done

  echo
  while :; do
    printf "Hostname, from letters, digits and hyphens [box]: "; read A
    case "$A" in
      "") HN="" ;;
      -*|*-|*[!A-Za-z0-9-]*) echo "Not a valid hostname."; continue ;;
      *) if [ ${#A} -gt 63 ]; then echo "Too long, 63 characters at most."; continue; fi
         HN=$A ;;
    esac
    break
  done
}

# Copies one bundled extension ($1, without .tcz) and everything it depends on
# to the data partition. Extensions that were not chosen stay off the drive.
copy_ext() {
  local d
  if [ -f $T/optional/$1.tcz ]; then return 0; fi
  if [ ! -f /tmp/builtin/optional/$1.tcz ]; then echo "Missing in the ISO: $1.tcz"; exit 1; fi
  sudo cp /tmp/builtin/optional/$1.tcz* $T/optional/
  if [ -f /tmp/builtin/optional/$1.tcz.dep ]; then
    for d in $(tr -d '\r' < /tmp/builtin/optional/$1.tcz.dep); do
      d=${d%.tcz}
      case "$d" in *-KERNEL) d=${d%-KERNEL}-$(uname -r) ;; esac
      copy_ext $d
    done
  fi
}

# Puts extensions and a first-login setup onto the data partition ($1).
write_options() {
  if [ $SSH = no ] && [ $DESK = none ]; then return 0; fi
  T=$1/tce
  L=""
  if [ $SSH = yes ]; then L="openssh"; fi
  if [ $DESK != none ]; then
    L="$L Xorg-7.7 flwm_topside aterm Xprogs graphics-$(uname -r)"
    case $DESK in
      flwm_topside) L="$L wbar" ;;
      jwm) L="$L wbar jwm" ;;
      qvwm)
        if [ -f /tmp/builtin/optional/qvwm-flat.tcz ]; then L="$L qvwm-flat xfe"
        else L="$L qvwm xfe"; fi ;;
    esac
  fi
  for e in $L; do
    copy_ext $e
    echo $e.tcz | sudo tee -a $T/onboot.lst > /dev/null
  done

  W=$(mktemp -d)
  mkdir -p $W/etc/profile.d $W/usr/local/share/tcsetup $W/etc/X11/xorg.conf.d
  F="etc/profile.d/tcsetup.sh"
  # The desktop gets the keyboard layout of the console.
  XKB=""
  if [ $DESK != none ] && [ -n "$(tc-xkbconf)" ]; then
    XKB=etc/X11/xorg.conf.d/10-keyboard.conf
    tc-xkbconf > $W/$XKB
  fi
  {
    echo 'if [ "$(id -un)" = tc ] && [ -z "$SSH_CONNECTION" ] && [ ! -e "$HOME/.tcsetup_done" ]; then'
    echo '  echo "First start: finishing the setup ..."'
    echo "  sed -i '/^opt\$/d; /^home\$/d' /opt/.filetool.lst"
    echo '  add() { grep -qx "$1" /opt/.filetool.lst || echo "$1" >> /opt/.filetool.lst; }'
    echo '  add etc/shadow'
    if [ $SSH = yes ]; then
      echo '  [ -f /usr/local/etc/ssh/sshd_config ] || sudo cp /usr/local/etc/ssh/sshd_config.orig /usr/local/etc/ssh/sshd_config'
      echo '  add usr/local/etc/ssh'
      echo "  grep -q 'init.d/openssh' /opt/bootlocal.sh || echo '/usr/local/etc/init.d/openssh start' | sudo tee -a /opt/bootlocal.sh > /dev/null"
      echo '  sudo /usr/local/etc/init.d/openssh start'
    fi
    if [ -n "$XKB" ]; then echo "  add $XKB"; fi
    if [ $DESK != none ]; then
      echo '  for f in .xsession .Xdefaults .setbackground; do [ -e "$HOME/$f" ] || cp -p "/etc/skel/$f" "$HOME/"; done'
      echo '  mkdir -p "$HOME/.X.d"'
    fi
    if [ $DESK = qvwm ]; then echo '  sh /usr/local/share/tcsetup/qvwm-setup.sh'; fi
    echo '  touch "$HOME/.tcsetup_done"'
    echo '  filetool.sh -b'
    echo 'fi'
  } > $W/$F
  if [ -n "$XKB" ]; then F="$F $XKB"; fi
  if [ $DESK = qvwm ]; then
    cp $SRC/qvwm-setup.sh $W/usr/local/share/tcsetup/
    F="$F usr/local/share/tcsetup/qvwm-setup.sh"
  fi
  if [ $SSH = yes ]; then sudo cp -p /etc/shadow $W/etc/shadow; F="$F etc/shadow"; fi
  # Only files are packed, so system folders keep their owners and modes.
  sudo tar -C $W -czf $T/mydata.tgz $F
  sudo rm -rf $W
}

# ---- update of an existing installation
# Label of a partition ($1), empty if it has none.
label_of() {
  sudo blkid $1 2> /dev/null | sed -n 's/.* LABEL="\([^"]*\)".*/\1/p'
}

# True if the drive holds an installation made by this installer: the two
# partitions with their labels, the boot files and the tce folder.
find_existing() {
  local ok
  if [ ! -b /dev/${P}1 ] || [ ! -b /dev/${P}2 ]; then return 1; fi
  if [ "$(label_of /dev/${P}1)" != EFI ] || [ "$(label_of /dev/${P}2)" != TCDATA ]; then return 1; fi
  sudo mkdir -p /mnt/${P}1 /mnt/${P}2
  if ! sudo mount -o ro /dev/${P}1 /mnt/${P}1 2> /dev/null; then return 1; fi
  if ! sudo mount -o ro /dev/${P}2 /mnt/${P}2 2> /dev/null; then sudo umount /mnt/${P}1; return 1; fi
  ok=yes
  for f in /mnt/${P}1/boot/vmlinuz64 /mnt/${P}1/boot/corepure64.gz \
           /mnt/${P}1/EFI/BOOT/BOOTX64.EFI /mnt/${P}1/EFI/BOOT/grub/grub.cfg; do
    if [ ! -f $f ]; then ok=no; fi
  done
  if [ ! -d /mnt/${P}2/tce/optional ]; then ok=no; fi
  if [ $ok = yes ] && ! grep -q 'tce=LABEL=TCDATA/tce' /mnt/${P}1/EFI/BOOT/grub/grub.cfg; then ok=no; fi
  sudo umount /mnt/${P}1 /mnt/${P}2
  [ $ok = yes ]
}

# Kernel version an extension name ($1, without .tcz) is bound to, or empty.
kver_of() {
  echo "$1" | sed -n 's/.*-\([0-9][0-9.]*-tinycore64\)$/\1/p'
}

# Replaces what this ISO carries and keeps everything else.
do_update() {
  local E M B NEWK OLDK SYS REPL OLDMOD NOMOD OWN SAMEN n v b f A NEED FREE FLATSW SETUP HASQ DEF
  E=/mnt/${P}1; M=/mnt/${P}2; T=$M/tce; B=/tmp/builtin/optional
  NEWK=$(uname -r)
  sudo mount /dev/${P}1 $E
  sudo mount /dev/${P}2 $M
  trap 'sudo umount /mnt/'${P}'1 /mnt/'${P}'2 2> /dev/null || true' EXIT

  # ---- what would change; nothing is written yet
  OLDK=$(strings $E/boot/vmlinuz64 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+-tinycore64' | head -n 1 || true)
  SYS=same
  for f in vmlinuz64 corepure64.gz; do
    if ! cmp -s $SRC/$f $E/boot/$f; then SYS=differs; fi
  done
  REPL=""; OLDMOD=""; NOMOD=""; OWN=""; SAMEN=0
  for f in $T/optional/*.tcz; do
    if [ ! -f "$f" ]; then continue; fi
    n=$(basename $f .tcz)
    v=$(kver_of $n)
    if [ -n "$v" ] && [ "$v" != "$NEWK" ]; then
      b=${n%-$v}
      if [ -f $B/$b-$NEWK.tcz ]; then OLDMOD="$OLDMOD $n"; else NOMOD="$NOMOD $n"; fi
    elif [ -f $B/$n.tcz ]; then
      if cmp -s $f $B/$n.tcz; then SAMEN=$((SAMEN + 1)); else REPL="$REPL $n"; fi
    else
      OWN="$OWN $n"
    fi
  done

  HASQ=no
  if [ -f $T/onboot.lst ]; then
    if grep -qx 'qvwm.tcz' $T/onboot.lst; then HASQ=classic; fi
    if grep -qx 'qvwm-flat.tcz' $T/onboot.lst; then HASQ=flat; fi
  fi
  FLATSW=no; SETUP=no
  if [ $HASQ = classic ] && [ -f $B/qvwm-flat.tcz ]; then
    echo
    echo "The installed desktop is qvwm with the Windows 95 look. This ISO carries"
    echo "qvwm with the flat look (light, dark and classic)."
    printf "Switch to it? [Y/n]: "; read A
    case "$A" in n|N) ;; *) FLATSW=yes ;; esac
  fi
  if [ $HASQ != no ] && [ -f $SRC/qvwm-setup.sh ] && [ -f $M/opt/bootsync.sh ]; then
    echo
    echo "The qvwm desktop can be set up again at the next start, with the menus,"
    echo "shortcuts and themes of this ISO. That rewrites ~/.qvwmrc and the files in"
    echo "~/.qvwm; your own changes to them are lost. A copy of ~/.qvwmrc is kept"
    echo "as ~/.qvwmrc.before-update."
    if [ $FLATSW = yes ]; then
      echo "Without it the flat themes are not set up and the look stays as it is."
      DEF=y; printf "Set up the desktop again? [Y/n]: "
    else
      DEF=n; printf "Set up the desktop again? [y/N]: "
    fi
    read A
    case "${A:-$DEF}" in y|Y) SETUP=yes ;; esac
  fi

  # ---- room for the new extensions
  NEED=4096
  for n in $REPL; do NEED=$((NEED + $(wc -c < $B/$n.tcz) / 1024)); done
  for n in $OLDMOD; do v=$(kver_of $n); NEED=$((NEED + $(wc -c < $B/${n%-$v}-$NEWK.tcz) / 1024)); done
  if [ $FLATSW = yes ]; then NEED=$((NEED + 1024)); fi
  FREE=$(df -k $M | tail -n 1 | awk '{print $(NF - 2)}')
  if [ "$FREE" -lt "$NEED" ]; then
    echo "Not enough room on the data partition: $NEED KB needed, $FREE KB free."
    echo "Stopped. Nothing was changed."
    exit 1
  fi

  echo
  echo "Update of /dev/$D ($MODEL):"
  if [ $SYS = differs ]; then
    echo "  Kernel and system image: replaced (${OLDK:-unknown} -> $NEWK)"
  else
    echo "  Kernel and system image: already the same as in this ISO"
  fi
  echo "  Boot loader: installed again; the boot menu and its options are kept"
  echo "  Extensions replaced by this ISO's version:${REPL:- none}"
  if [ -n "$OLDMOD" ]; then echo "  Replaced by the version for the new kernel:$OLDMOD"; fi
  if [ $FLATSW = yes ]; then echo "  qvwm: replaced by qvwm-flat"; fi
  if [ $SETUP = yes ]; then echo "  qvwm desktop: set up again at the next start"; fi
  echo "  Already current: $SAMEN extensions"
  echo "  Kept as they are: /home, /opt, saved settings and passwords,"
  echo "    and the extensions that are not on this ISO:${OWN:- none}"
  if [ -n "$NOMOD" ]; then
    echo "  WARNING: made for the old kernel, and this ISO has no newer version:"
    echo "   $NOMOD"
    echo "    They stay on the drive but will not load until you replace them."
  fi
  echo "Have you made a backup? If not, stop here and run: tc-backup"
  printf "Type the drive name again to update: "
  read A
  if [ "$A" != "$D" ]; then
    echo "Stopped. Nothing was changed."
    exit 1
  fi

  echo "== Updating extensions"
  for n in $REPL; do
    sudo rm -f $T/optional/$n.tcz.dep $T/optional/$n.tcz.md5.txt
    sudo cp $B/$n.tcz* $T/optional/
    cmp $B/$n.tcz $T/optional/$n.tcz
  done
  # A newer version may depend on extensions the old one did not need.
  for n in $REPL; do
    if [ -f $B/$n.tcz.dep ]; then
      for b in $(tr -d '\r' < $B/$n.tcz.dep); do
        b=${b%.tcz}
        case "$b" in *-KERNEL) b=${b%-KERNEL}-$NEWK ;; esac
        copy_ext $b
      done
    fi
  done
  for n in $OLDMOD; do v=$(kver_of $n); copy_ext ${n%-$v}-$NEWK; done
  if [ $FLATSW = yes ]; then copy_ext qvwm-flat; fi
  if [ -f $T/onboot.lst ]; then
    cp $T/onboot.lst /tmp/onboot.new
    for n in $OLDMOD; do
      v=$(kver_of $n)
      sed -i "s/^$n\.tcz\$/${n%-$v}-$NEWK.tcz/" /tmp/onboot.new
    done
    if [ $FLATSW = yes ]; then sed -i 's/^qvwm\.tcz$/qvwm-flat.tcz/' /tmp/onboot.new; fi
  fi
  sync

  if [ $SYS = differs ]; then
    echo "== Replacing kernel and system image"
    sudo cp $SRC/vmlinuz64 $SRC/corepure64.gz $E/boot/
  fi
  if [ -f /tmp/onboot.new ]; then
    sudo cp /tmp/onboot.new $T/onboot.lst
    rm -f /tmp/onboot.new
  fi
  for n in $OLDMOD; do
    sudo rm -f $T/optional/$n.tcz $T/optional/$n.tcz.dep $T/optional/$n.tcz.md5.txt
  done

  if [ $SETUP = yes ]; then
    # One-time setup at the next login of user tc, before the desktop starts.
    sudo mkdir -p $M/opt/tcsetup
    sudo cp $SRC/qvwm-setup.sh $M/opt/tcsetup/qvwm-setup.sh
    sudo tee $M/opt/tcsetup/pending.sh > /dev/null << 'PENDING_END'
if [ "$(id -un)" = tc ] && [ -z "$SSH_CONNECTION" ] && [ -f /opt/tcsetup/pending.sh ]; then
  echo "After the update: setting up the qvwm desktop again ..."
  if [ -f "$HOME/.qvwmrc" ]; then cp -p "$HOME/.qvwmrc" "$HOME/.qvwmrc.before-update"; fi
  if sh /opt/tcsetup/qvwm-setup.sh; then
    sudo rm -f /opt/tcsetup/pending.sh /etc/profile.d/tcupdate.sh
    sudo sed -i '/tcsetup\/pending.sh/d' /opt/bootsync.sh
  fi
fi
PENDING_END
    if ! grep -q 'tcsetup/pending.sh' $M/opt/bootsync.sh; then
      echo '[ -f /opt/tcsetup/pending.sh ] && cp /opt/tcsetup/pending.sh /etc/profile.d/tcupdate.sh' |
        sudo tee -a $M/opt/bootsync.sh > /dev/null
    fi
  fi
  sudo chown -R tc:staff $T

  echo "== Installing the boot loader again"
  sudo cp $E/EFI/BOOT/grub/grub.cfg /tmp/grub.cfg.keep
  sudo grub-install --target=x86_64-efi --removable --no-nvram \
    --efi-directory=$E --boot-directory=$E/EFI/BOOT
  if ! cmp -s /tmp/grub.cfg.keep $E/EFI/BOOT/grub/grub.cfg; then
    sudo cp /tmp/grub.cfg.keep $E/EFI/BOOT/grub/grub.cfg
  fi
  sudo rm -f /tmp/grub.cfg.keep

  echo "== Result"
  ls -l $E/EFI/BOOT/BOOTX64.EFI $E/EFI/BOOT/grub/grub.cfg $E/boot
  cmp $SRC/vmlinuz64 $E/boot/vmlinuz64
  cmp $SRC/corepure64.gz $E/boot/corepure64.gz
  sync
  sudo umount $E $M
  trap - EXIT
  echo
  echo "Update finished. No error reported."
  echo "Now run: sudo poweroff"
  echo "Remove the installation medium once the power is off."
}

if [ "$(id -u)" = "0" ]; then
  echo "Run this as user tc, without sudo."
  exit 1
fi
for t in parted mkfs.vfat grub-install; do
  if ! which $t > /dev/null 2>&1; then
    echo "The tool $t is not loaded. The bundled extensions did not start."
    echo "Try: tce-load -i -t /tmp/builtin parted dosfstools grub2-multi"
    exit 1
  fi
done

D="$1"
if [ -z "$D" ]; then
  echo
  echo "Drives in this computer:"
  awk '$4 ~ /^(sd[a-z]+|mmcblk[0-9]+|nvme[0-9]+n[0-9]+)$/ {
    printf "  %-10s %7d MB\n", $4, $3/1024}' /proc/partitions
  echo
  echo "Internal eMMC storage is mmcblk0, NVMe is nvme0n1, SATA and USB drives are sda, sdb, ..."
  printf "Drive to install to (empty = stop): "
  read D
fi
if [ -z "$D" ]; then
  echo "Stopped. Nothing was changed."
  exit 1
fi
if [ ! -b "/dev/$D" ]; then
  echo "/dev/$D is not a drive."
  exit 1
fi
if grep -q "^/dev/$D" /proc/mounts; then
  echo "/dev/$D is in use (mounted). Unmount it first, or pick the right drive."
  exit 1
fi

case "$D" in
  mmcblk*|nvme*) P="${D}p" ;;
  *)             P="$D" ;;
esac

BLOCKS=$(awk -v d="$D" '$4 == d {print $3}' /proc/partitions)
MODEL=$(cat /sys/block/$D/device/model /sys/block/$D/device/name 2> /dev/null | head -n 1)

if find_existing; then
  echo
  echo "An installation made by this installer is on /dev/$D."
  echo "  1) Update it. Replaced: kernel, system image, boot loader and the"
  echo "     extensions this ISO carries. Kept: /home, /opt, saved settings,"
  echo "     passwords and all other extensions"
  echo "  2) Erase the drive and install anew"
  while :; do
    printf "Choice [1]: "; read A
    case "$A" in
      ""|1) do_update; exit 0 ;;
      2) break ;;
    esac
  done
  echo
fi

ask_options
echo
echo "Selected: keyboard $KEYMAP, SSH $SSH, desktop $DESK, time zone ${TZR:-UTC}, hostname ${HN:-box}"
echo "Drive /dev/$D ($MODEL), about $((BLOCKS / 1024)) MB, will be ERASED completely."
echo "Have you made a backup? If not, stop here and run: tc-backup"
printf "Type the drive name again to erase it and install: "
read ANSWER
if [ "$ANSWER" != "$D" ]; then
  echo "Stopped. Nothing was changed."
  exit 1
fi

echo "== Partitioning and formatting /dev/$D"
sudo parted -s /dev/$D mklabel gpt
sudo parted -s /dev/$D mkpart ESP fat32 1MiB 257MiB
sudo parted -s /dev/$D set 1 esp on
sudo parted -s /dev/$D mkpart tc ext4 257MiB 100%
sudo partprobe /dev/$D 2> /dev/null || true
N=0
while [ ! -b /dev/${P}2 ] && [ $N -lt 10 ]; do sleep 1; N=$((N + 1)); done
sudo mkfs.vfat -F 32 -n EFI /dev/${P}1
sudo mkfs.ext4 -F -E nodiscard -L TCDATA /dev/${P}2

echo "== Copying Tiny Core"
sudo mkdir -p /mnt/${P}1 /mnt/${P}2
sudo mount /dev/${P}1 /mnt/${P}1
sudo mount /dev/${P}2 /mnt/${P}2
sudo mkdir -p /mnt/${P}1/boot /mnt/${P}2/tce/optional
sudo cp $SRC/vmlinuz64 $SRC/corepure64.gz /mnt/${P}1/boot/
cmp $SRC/vmlinuz64 /mnt/${P}1/boot/vmlinuz64
cmp $SRC/corepure64.gz /mnt/${P}1/boot/corepure64.gz

# Keep the keyboard layout of the live system.
KOPT=""
KEYMAP=""
if [ -f /etc/sysconfig/keymap ]; then . /etc/sysconfig/keymap; fi
if [ -n "$KEYMAP" ] && [ "$KEYMAP" != "us" ] && [ -f /tmp/builtin/optional/kmaps.tcz ]; then
  sudo cp /tmp/builtin/optional/kmaps.tcz* /mnt/${P}2/tce/optional/
  echo kmaps.tcz | sudo tee -a /mnt/${P}2/tce/onboot.lst > /dev/null
  KOPT=" kmap=$KEYMAP"
fi
write_options /mnt/${P}2
if [ $DESK != none ] && [ $DESK != flwm_topside ]; then KOPT="$KOPT desktop=$DESK"; fi
if [ -n "$TZR" ]; then KOPT="$KOPT tz=$TZR"; fi
# /opt on the data partition. At the first start Tiny Core copies its own
# files into it only where none exists, so the files written here are kept.
sudo mkdir -p /mnt/${P}2/opt
# Backup list: /home and /opt are on this partition already, so the default
# entries "opt" and "home" would only pack them a second time. The list must
# not be empty; etc/shadow keeps the passwords.
echo etc/shadow | sudo tee /mnt/${P}2/opt/.filetool.lst > /dev/null
sudo chown root:staff /mnt/${P}2/opt/.filetool.lst
sudo chmod 664 /mnt/${P}2/opt/.filetool.lst
# Hostname: Tiny Core sets it in /opt/bootsync.sh.
if [ -n "$HN" ]; then
  sudo cp -p /opt/bootsync.sh /mnt/${P}2/opt/bootsync.sh
  sudo sed -i "s/sethostname .*/sethostname $HN/" /mnt/${P}2/opt/bootsync.sh
  grep -q "sethostname $HN\$" /mnt/${P}2/opt/bootsync.sh
fi
sudo chown -R tc:staff /mnt/${P}2/tce

echo "== Installing the boot loader"
sudo grub-install --target=x86_64-efi --removable --no-nvram \
  --efi-directory=/mnt/${P}1 \
  --boot-directory=/mnt/${P}1/EFI/BOOT

sudo tee /mnt/${P}1/EFI/BOOT/grub/grub.cfg > /dev/null << GRUBCFG_END
insmod all_video
set gfxpayload=keep
set default=0
set timeout=3

menuentry "Tiny Core Linux" {
  linux /boot/vmlinuz64 tce=LABEL=TCDATA/tce home=LABEL=TCDATA \
opt=LABEL=TCDATA waitusb=10:LABEL=TCDATA$KOPT
  initrd /boot/corepure64.gz
}
GRUBCFG_END

echo "== Result"
ls -l /mnt/${P}1/EFI/BOOT/BOOTX64.EFI /mnt/${P}1/EFI/BOOT/grub/grub.cfg /mnt/${P}1/boot
sudo umount /mnt/${P}1 /mnt/${P}2

echo
echo "Finished. The four files above must be listed and not 0 bytes."
echo "Now run: sudo poweroff"
echo "Remove the installation medium once the power is off."
INSTALLER_END

if [ -f "$PWD/qvwm-setup.sh" ]; then cp "$PWD/qvwm-setup.sh" "$ST/opt/tcinstall/"
else echo "   note: qvwm-setup.sh not found here, the installer will not offer qvwm"; fi

# ---------------------------------------------------------------- keyboard layout for the desktop
cat > "$ST/usr/bin/tc-xkbconf" << 'XKB_END'
#!/bin/sh
# Prints a settings file for the graphics server that gives the desktop the
# same keyboard layout as the console. Prints nothing for US English.
# The console layout comes from the boot setting kmap=, the desktop has its own.
KEYMAP=""
if [ -f /etc/sysconfig/keymap ]; then . /etc/sysconfig/keymap; fi
K=${1:-$KEYMAP}
K=${K##*/}
V=""; O=""
case "$K" in
  ""|us) exit 0 ;;
  uk) L=gb ;;
  de-latin1) L=de ;;
  de-latin1-nodeadkeys) L=de; V=nodeadkeys ;;
  sg-latin1) L=ch ;;
  fr_CH-latin1) L=ch; V=fr ;;
  fr-latin1) L=fr ;;
  be-latin1) L=be ;;
  pt-latin1) L=pt ;;
  br-abnt2) L=br ;;
  dk-latin1) L=dk ;;
  no-latin1) L=no ;;
  fi-latin1) L=fi ;;
  tr_q-latin5) L=tr ;;
  ru) L=us,ru; O=grp:alt_shift_toggle ;;
  *) L=${K%%[-_]*} ;;
esac
echo 'Section "InputClass"'
echo '	Identifier "keyboard layout"'
echo '	MatchIsKeyboard "on"'
echo "	Option \"XkbLayout\" \"$L\""
if [ -n "$V" ]; then echo "	Option \"XkbVariant\" \"$V\""; fi
if [ -n "$O" ]; then echo "	Option \"XkbOptions\" \"$O\""; fi
echo 'EndSection'
XKB_END

# ---------------------------------------------------------------- backup helper
cat > "$ST/usr/bin/tc-backup" << 'BACKUP_END'
#!/bin/sh
# Copies a whole drive into a compressed image file on another drive
# and checks the copy. Run as user tc.

set -e
if [ "$(id -u)" = "0" ]; then
  echo "Run this as user tc, without sudo."
  exit 1
fi

echo "Drives and partitions:"
awk '$4 ~ /^(sd[a-z]+[0-9]*|mmcblk[0-9]+(p[0-9]+)?|nvme[0-9]+n[0-9]+(p[0-9]+)?)$/ {
    printf "  %-12s %7d MB\n", $4, $3/1024}' /proc/partitions
echo
# Shows how far a running program has read its input: name, total bytes.
show_progress() {
  SEEN=""
  sleep 1
  while PID=$(pidof -s "$1") && [ -n "$PID" ]; do
    POS=$(sudo awk '/^pos:/ {print $2}' /proc/$PID/fdinfo/0 2> /dev/null || true)
    if [ -n "$POS" ] && [ "$2" -gt 0 ]; then
      printf "\r   %3d %%   %d of %d MB   " $((POS * 100 / $2)) $((POS / 1048576)) $(($2 / 1048576))
      SEEN=1
    fi
    sleep 5
  done
  if [ -n "$SEEN" ]; then echo; fi
}

# The internal eMMC is not always mmcblk0; take the first one that is there.
DEF=$(awk '$4 ~ /^mmcblk[0-9]+$/ {print $4; exit}' /proc/partitions)
printf "Drive to back up [%s]: " "$DEF"
read S
if [ -z "$S" ]; then S=$DEF; fi
if [ -z "$S" ]; then
  echo "No drive named. Stopped."
  exit 1
fi
printf "Partition to store the backup on (for example sdb1): "
read T

if [ ! -b "/dev/$S" ] || [ ! -b "/dev/$T" ]; then
  echo "/dev/$S or /dev/$T does not exist."
  exit 1
fi
case "$T" in
  "$S"*) echo "The backup cannot be stored on the drive it copies."; exit 1 ;;
esac
if grep -q "^/dev/$T " /proc/mounts; then
  echo "/dev/$T is already mounted. Unmount it first."
  exit 1
fi

sudo mkdir -p /mnt/$T
# mount does not load file system drivers by itself.
sudo modprobe exfat 2> /dev/null || true
sudo modprobe ntfs3 2> /dev/null || true
if ! sudo mount /dev/$T /mnt/$T; then
  echo "Could not mount /dev/$T. Use a drive formatted ext4, exFAT or FAT32."
  exit 1
fi
if grep -q "^/dev/$T .* vfat " /proc/mounts; then
  echo "Note: this drive is FAT32, which cannot hold a file over 4 GB."
  echo "If the backup stops with an error, use an ext4 drive."
fi

F=/mnt/$T/backup-$S.img.gz
if sudo test -e "$F"; then
  echo "$F already exists and is not overwritten."
  echo "Move or rename it first, or use another drive."
  sudo umount /mnt/$T
  exit 1
fi
WANT=$(awk -v d="$S" '$4 == d {print $3 * 1024}' /proc/partitions)
echo "== Copying /dev/$S to $F. This takes several minutes."
# The file did not exist before this run, so a failed copy can be removed safely.
sudo sh -c "dd if=/dev/$S bs=4M 2> /tmp/tc-backup.dd | gzip -c > $F" &
JOB=$!
show_progress dd "$WANT"
if ! wait $JOB; then
  cat /tmp/tc-backup.dd 2> /dev/null || true
  echo "BACKUP FAILED while writing. Is the drive full, or FAT32 with a file over 4 GB?"
  sudo rm -f "$F"
  sudo umount /mnt/$T
  echo "The incomplete file was removed. Do not install."
  exit 1
fi
sync
echo "== Checking the copy"
FSIZE=$(sudo ls -l "$F" | awk '{print $5}')
sudo sh -c "gunzip -c < $F 2> /dev/null | wc -c > /tmp/tc-backup.count" &
JOB=$!
show_progress gunzip "$FSIZE"
wait $JOB || true
GOT=$(cat /tmp/tc-backup.count)
if [ "$GOT" != "$WANT" ]; then sudo rm -f "$F"; fi
sudo umount /mnt/$T

if [ "$GOT" = "$WANT" ]; then
  echo "Backup complete and readable."
  echo "  Copied:      $((GOT / 1048576)) MB from /dev/$S"
  echo "  Backup file: $((FSIZE / 1048576)) MB, backup-$S.img.gz"
  echo "To restore later: mount the drive and run"
  echo "  sudo sh -c 'gunzip -c /mnt/$T/backup-$S.img.gz | dd of=/dev/$S bs=4M'"
else
  echo "BACKUP FAILED: expected $WANT bytes, the file held $GOT."
  echo "The incomplete file was removed. Do not install."
  exit 1
fi
BACKUP_END

# ---------------------------------------------------------------- SSH in the live system
cat > "$ST/usr/bin/tc-live-ssh" << 'LIVESSH_END'
#!/bin/sh
# Starts an SSH server in the live system and shows how to connect.
# Uses the key or password given when the ISO was built; otherwise it makes
# up a random password. Run as user tc.

if [ "$(id -u)" = "0" ]; then
  echo "Run this as user tc, without sudo."
  exit 1
fi
tce-load -i -t /tmp/builtin openssh > /dev/null 2>&1
if [ ! -x /usr/local/etc/init.d/openssh ]; then
  echo "The openssh extension could not be loaded."
  exit 1
fi
if [ ! -f /usr/local/etc/ssh/sshd_config ]; then
  sudo cp /usr/local/etc/ssh/sshd_config.orig /usr/local/etc/ssh/sshd_config
fi

PW=""
SHOW=""
KEY=""
if [ -f /opt/tcinstall/authorized_keys ]; then
  mkdir -p ~/.ssh
  cp /opt/tcinstall/authorized_keys ~/.ssh/authorized_keys
  chmod 700 ~/.ssh
  chmod 600 ~/.ssh/authorized_keys
  KEY=1
fi
if [ -f /opt/tcinstall/sshpw ]; then
  PW=$(cat /opt/tcinstall/sshpw)
  SHOW="the one set when the ISO was built"
elif [ -z "$KEY" ]; then
  PW=$(tr -dc 'a-hjkm-z2-9' < /dev/urandom | head -c 8)
  SHOW=$PW
fi
if [ -n "$PW" ]; then
  echo "tc:$PW" | sudo chpasswd > /dev/null 2>&1 \
    || printf '%s\n%s\n' "$PW" "$PW" | sudo passwd tc > /dev/null 2>&1
fi
sudo /usr/local/etc/init.d/openssh start > /dev/null 2>&1

N=0
IP=""
while [ $N -lt 20 ]; do
  IP=$(ifconfig 2> /dev/null | awk '/inet addr:/ && !/127\.0\.0\.1/ {
    sub("addr:", "", $2); print $2; exit}')
  if [ -n "$IP" ]; then break; fi
  sleep 1
  N=$((N + 1))
done
echo
if [ -n "$IP" ]; then
  echo "SSH is on:   ssh tc@$IP"
else
  echo "SSH is on, but this computer has no network address yet. Check with: ifconfig"
fi
if [ -n "$SHOW" ]; then echo "Password:    $SHOW"; fi
if [ -n "$KEY" ]; then echo "Key login:   with the key given when the ISO was built"; fi
echo
LIVESSH_END

if [ -n "$SSHKEY" ]; then echo "$SSHKEY" > "$ST/opt/tcinstall/authorized_keys"; fi
if [ -n "$SSHPW" ]; then echo "$SSHPW" > "$ST/opt/tcinstall/sshpw"; fi

# Runs when user tc logs in on the console: the extras chosen in the boot menu.
cat > "$ST/etc/profile.d/tcinstall.sh" << 'PROFILE_END'
if [ "$(id -un)" = "tc" ] && [ -z "$SSH_CONNECTION" ] && [ ! -e /tmp/tclive.started ]; then
  touch /tmp/tclive.started
  if grep -qw tcssh /proc/cmdline ||
     [ -e /opt/tcinstall/authorized_keys ] || [ -e /opt/tcinstall/sshpw ]; then
    tc-live-ssh
  fi
  if grep -qw tcdesktop /proc/cmdline; then
    echo "Loading the desktop ..."
    tce-load -i -t /tmp/builtin Xorg-7.7 flwm_topside aterm wbar Xprogs graphics-KERNEL \
      > /tmp/tcdesktop.log 2>&1
    for f in .xsession .Xdefaults .setbackground; do
      if [ ! -e "$HOME/$f" ] && [ -e "/etc/skel/$f" ]; then cp -p "/etc/skel/$f" "$HOME/"; fi
    done
    mkdir -p "$HOME/.X.d"
    if [ -n "$(tc-xkbconf)" ]; then
      sudo mkdir -p /etc/X11/xorg.conf.d
      tc-xkbconf | sudo tee /etc/X11/xorg.conf.d/10-keyboard.conf > /dev/null
    fi
  fi
  if grep -qw tcinstall /proc/cmdline; then
    tc-uefi-install
  fi
fi
PROFILE_END

chmod 755 "$ST/usr/bin/tc-uefi-install" "$ST/usr/bin/tc-backup" "$ST/usr/bin/tc-live-ssh" \
  "$ST/usr/bin/tc-xkbconf"
chmod 644 "$ST/etc/profile.d/tcinstall.sh"
chmod -R a+rX "$ST"

# ---------------------------------------------------------------- boot image
# Only new paths are packed, so folders of the base system keep their modes.
echo "== Packing the boot image"
(cd "$ST" && find tmp/builtin opt/tcinstall usr/bin/tc-uefi-install usr/bin/tc-backup \
    usr/bin/tc-live-ssh usr/bin/tc-xkbconf etc/profile.d/tcinstall.sh | cpio -o -H newc --quiet |
      gzip -1) > "$W/extra.gz"
cp "$ST/opt/tcinstall/vmlinuz64" "$ISO/boot/vmlinuz64"
cat "$ST/opt/tcinstall/corepure64.gz" "$W/extra.gz" > "$ISO/boot/tcinst.gz"

# Boot menu. The layout submenu sets two variables and loads this file again;
# after a choice the menu waits instead of counting down.
DEFNAME="US English"
DEFOPT=""
SUBMENU=""
KLIST=""
IFS=';' read -r -a ITEMS <<< "$LAYOUTS"
for item in "${ITEMS[@]}"; do
  [ -n "$item" ] || continue
  kpath=${item%%=*}
  kname=${item#*=}
  [ "$kname" != "$item" ] || kname=$kpath
  KLIST="$KLIST $kpath"
  if [ "$kpath" = "$KMAP" ]; then DEFNAME=$kname; DEFOPT="kmap=$kpath"; fi
  SUBMENU="$SUBMENU
  menuentry \"$kname\" {
    set layout=\"$kname\"
    set kopt=\"kmap=$kpath\"
    set picked=1
    export layout
    export kopt
    export picked
    configfile /boot/grub/grub.cfg
  }"
done
if [ -n "$KMAP" ] && [ -z "$DEFOPT" ]; then
  DEFNAME=$KMAP; DEFOPT="kmap=$KMAP"; KLIST="$KLIST $KMAP"; fi

# Every layout offered must exist in the kmaps extension.
if need unsquashfs; then
  unsquashfs -l "$OPT/kmaps.tcz" > "$W/kmaps.lst"
  for kpath in $KLIST; do
    grep -q "/usr/share/kmap/$kpath.kmap\$" "$W/kmaps.lst" \
      || { echo "Keyboard layout not found in kmaps.tcz: $kpath"; exit 1; }
  done
else
  echo "   note: unsquashfs not available, keyboard layout names were not checked"
fi

cat > "$ISO/boot/grub/grub.cfg" << GRUBCFG_END
insmod all_video
set gfxpayload=keep
set default=0
if [ -z "\$picked" ]; then
  set layout="$DEFNAME"
  set kopt="$DEFOPT"
  set timeout=10
else
  set timeout=-1
fi

menuentry "Tiny Core Linux $REL - live system" {
  linux /boot/vmlinuz64 base norestore \$kopt
  initrd /boot/tcinst.gz
}

menuentry "Live system with SSH" {
  linux /boot/vmlinuz64 base norestore tcssh \$kopt
  initrd /boot/tcinst.gz
}

menuentry "Live system with Desktop" {
  linux /boot/vmlinuz64 base norestore tcdesktop \$kopt
  initrd /boot/tcinst.gz
}

menuentry "Install Tiny Core Linux to this computer" {
  linux /boot/vmlinuz64 base norestore tcinstall \$kopt
  initrd /boot/tcinst.gz
}

submenu "Keyboard layout: \$layout" {
  menuentry "US English" {
    set layout="US English"
    set kopt=""
    set picked=1
    export layout
    export kopt
    export picked
    configfile /boot/grub/grub.cfg
  }$SUBMENU
}
GRUBCFG_END

# ---------------------------------------------------------------- ISO
echo "== Building the ISO"
grub-mkrescue -o "$OUT" "$ISO" -- -volid TCUEFI > "$W/mkrescue.log" 2>&1 \
  || { cat "$W/mkrescue.log"; exit 1; }
chown "$(stat -c %u:%g "$PWD")" "$OUT" 2> /dev/null || true

echo
ls -lh "$OUT"
echo "Done. Boot this ISO on a UEFI machine."
```

## Appendix H: The qvwm setup script

This is the complete `qvwm-setup.sh` that Appendix F uses. Most of its length is the icons, which are stored as text.

```sh
#!/bin/sh
# Sets up the qvwm window manager on Tiny Core Linux for user tc:
# start menu and desktop shortcuts for programs that exist, icons, the
# Tiny Core background and logo, 24-hour clock, no workspace pager.
# Writes ~/.qvwmrc, ~/.qvwm/images, ~/.X.d/background, ~/.X.d/volume
# and the volume helper ~/.local/bin/tc-volume.
# With the patched qvwm from the extension qvwm-flat it sets up the flat
# look instead of the Windows 95 look, with a light and a dark theme and
# the helper ~/.local/bin/tc-theme to switch between them.
# Run as user tc on the installed system. The desktop restarts with the
# next login; an existing ~/.qvwmrc is kept as ~/.qvwmrc.old.
SRC=/usr/local/share/qvwm/system.qvwmrc
IMG=$HOME/.qvwm/images
if [ ! -f $SRC ]; then
  echo "qvwm is not installed. Run: tce-load -wi qvwm"
  exit 1
fi
mkdir -p "$IMG"
[ -f ~/.qvwmrc ] && cp ~/.qvwmrc ~/.qvwmrc.old

# ---------------------------------------------------------------- icons
cat > "$IMG/folder32.xpm" << 'XPM_END'
/* XPM */
static char *folder32[] = {
"32 32 4 1",
". c None",
"Y c #B7950B",
"w c #FFFFFF",
"y c #F4D03F",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"...YYYYYYYYYYY..................",
"...YyyyyyyyyyY..................",
"...YyyyyyyyyyY..................",
"...YYYYYYYYYYYYYYYYYYYYYYYYYY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YwwwwwwwwwwwwwwwwwwwwwwwwY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YyyyyyyyyyyyyyyyyyyyyyyyyY...",
"...YYYYYYYYYYYYYYYYYYYYYYYYYY...",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/folder16.xpm" << 'XPM_END'
/* XPM */
static char *folder16[] = {
"16 16 3 1",
". c None",
"Y c #B7950B",
"y c #F4D03F",
"................",
"................",
"................",
".YYYYYY.........",
".YyyyyYYYYYYYY..",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
".YyyyyyyyyyyyyY.",
"..YYYYYYYYYYYY..",
"................",
"................"
};
XPM_END
cat > "$IMG/globe32.xpm" << 'XPM_END'
/* XPM */
static char *globe32[] = {
"32 32 4 1",
". c None",
"B c #1A3F73",
"b c #2E6FBF",
"c c #7EC8E3",
"................................",
"................................",
"................................",
"................B...............",
"...........BBBBBBBBBBB..........",
"..........BBBBbbcbbBBBB.........",
"........BBBbbbbbcbbbbbBBB.......",
".......BBBbbbbbbcbbbbbbBBB......",
"......BBbbcbbbbbcbbbbbcbbBB.....",
"......BBbbcbbbbbcbbbbbcbbBB.....",
".....BBcccccccccccccccccccBB....",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"...BBcccccccccccccccccccccccBB..",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"....BbbbbbcbbbbbcbbbbbcbbbbbB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
"....BBbbbbcbbbbbcbbbbbcbbbbBB...",
".....BBcccccccccccccccccccBB....",
"......BBbbcbbbbbcbbbbbcbbBB.....",
"......BBbbcbbbbbcbbbbbcbbBB.....",
".......BBBbbbbbbcbbbbbbBBB......",
"........BBBbbbbbcbbbbbBBB.......",
"..........BBBBbbcbbBBBB.........",
"...........BBBBBBBBBBB..........",
"................B...............",
"................................",
"................................"
};
XPM_END
cat > "$IMG/globe16.xpm" << 'XPM_END'
/* XPM */
static char *globe16[] = {
"16 16 4 1",
". c None",
"B c #1A3F73",
"b c #2E6FBF",
"c c #7EC8E3",
"................",
"................",
".....BBbBBB.....",
"....BbbbbbbBB...",
"...BbbbbbbbbbB..",
"..BbbcbbcbbcbB..",
"..BbbbbbbbbbbbB.",
"..bbbbbbbbbbbbB.",
"..BbbcbbcbbcbbB.",
"..BbbbbbbbbbbbB.",
"..BbbbbbbbbbbbB.",
"...BbcbbcbbccB..",
"...BbbbbbbbbB...",
"....BBbbbbbB....",
"......BBBBB.....",
"................"
};
XPM_END
cat > "$IMG/term32.xpm" << 'XPM_END'
/* XPM */
static char *term32[] = {
"32 32 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"e c #39D353",
"n c #101820",
"................................",
"................................",
"................................",
"................................",
"................................",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"..GbbbbbbbbbbbbbbbbbbbbbbbbbbG..",
"..GbbbbbbbbbbbbbbbbbbbbbbbbbbG..",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnneennnnnnnnnnnnnnnnnnnnnG..",
"..GnnnneennnnnnnnnnnnnnnnnnnnG..",
"..GnnnnneennnnnnnnnnnnnnnnnnnG..",
"..GnnnnnneennnnnnnnnnnnnnnnnnG..",
"..GnnnnneennnnnnnnnnnnnnnnnnnG..",
"..GnnnneennnnnnnnnnnnnnnnnnnnG..",
"..GnnneennnnneeeeeeeennnnnnnnG..",
"..GnnnnnnnnnneeeeeeeennnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GnnnnnnnnnnnnnnnnnnnnnnnnnnG..",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/term16.xpm" << 'XPM_END'
/* XPM */
static char *term16[] = {
"16 16 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"e c #39D353",
"n c #101820",
"................",
"................",
".GGGGGGGGGGGGGG.",
".bbbbbbbbbbbbbb.",
".GGGGGGGGGGGGGG.",
".GnnnnnnnnnnnnG.",
".GnennnnnnnnnnG.",
".GnnennnnnnnnnG.",
".GnnennnnnnnnnG.",
".GnennneeennnnG.",
".GnnnnneeennnnG.",
".GnnnnnnnnnnnnG.",
".GnnnnnnnnnnnnG.",
".GGGGGGGGGGGGGG.",
"................",
"................"
};
XPM_END
cat > "$IMG/page32.xpm" << 'XPM_END'
/* XPM */
static char *page32[] = {
"32 32 3 1",
". c None",
"G c #707070",
"p c #F5F5F0",
"................................",
"................................",
"................................",
".......GGGGGGGGGGGGGGGGGG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppGGGGGGGGGGGGppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GppppppppppppppppG.......",
".......GGGGGGGGGGGGGGGGGG.......",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/page16.xpm" << 'XPM_END'
/* XPM */
static char *page16[] = {
"16 16 3 1",
". c None",
"G c #707070",
"p c #F5F5F0",
"................",
"....GGGGGGGG....",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"...GppppppppG...",
"....GGGGGGGG....",
"................"
};
XPM_END
cat > "$IMG/gear32.xpm" << 'XPM_END'
/* XPM */
static char *gear32[] = {
"32 32 4 1",
". c None",
"G c #707070",
"g c #C0C0C0",
"w c #FFFFFF",
"................................",
"................................",
"..............GGGGG.............",
"..............GgggG.............",
"..............GgggG.............",
"..............GgggG.............",
"............GGGGGGGGG...........",
"..........GGGGgggggGGGG.........",
".........GGGgggggggggGGG........",
"........GGgggggggggggggGG.......",
".......GGgggggggggggggggGG......",
".......GGgggggggggggggggGG......",
"......GGggggggggGggggggggGG.....",
"......GGggggggGGGGGggggggGG.....",
"..GGGGGggggggGGwwwGGggggggGGGGG.",
"..GgggGggggggGwwwwwGggggggGgggG.",
"..GgggGgggggGGwwwwwGGgggggGgggG.",
"..GgggGggggggGwwwwwGggggggGgggG.",
"..GGGGGggggggGGwwwGGggggggGGGGG.",
"......GGggggggGGGGGggggggGG.....",
"......GGggggggggGggggggggGG.....",
".......GGgggggggggggggggGG......",
".......GGgggggggggggggggGG......",
"........GGgggggggggggggGG.......",
".........GGGgggggggggGGG........",
"..........GGGGgggggGGGG.........",
"............GGGGGGGGG...........",
"..............GgggG.............",
"..............GgggG.............",
"..............GgggG.............",
"..............GGGGG.............",
"................................"
};
XPM_END
cat > "$IMG/gear16.xpm" << 'XPM_END'
/* XPM */
static char *gear16[] = {
"16 16 4 1",
". c None",
"G c #707070",
"g c #C0C0C0",
"w c #FFFFFF",
"................",
".......GGG......",
".......GgG......",
".....GGGGGG.....",
"....GGgggggG....",
"...GGgggggggG...",
"...GgggGGgggGG..",
".GGGggGwwGgggGGG",
".GgGggGwwGgggGgG",
".GGGgggGGGgggGG.",
"...GggggggggG...",
"....GgggggggG...",
".....GGgggGG....",
"......GGGG......",
".......GgG......",
".......GG......."
};
XPM_END
cat > "$IMG/app32.xpm" << 'XPM_END'
/* XPM */
static char *app32[] = {
"32 32 5 1",
". c None",
"B c #1A3F73",
"G c #707070",
"b c #2E6FBF",
"w c #FFFFFF",
"................................",
"................................",
"................................",
"................................",
"................................",
"...BBBBBBBBBBBBBBBBBBBBBBBBBB...",
"...BbbbbbbbbbbbbbbbbbbbbbbbbB...",
"...BbbbbbbbbbbbbbbbbbbbbbbbbB...",
"...BbbbbbbbbbbbbbbbbbbbbbbbbB...",
"...BBBBBBBBBBBBBBBBBBBBBBBBBB...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GwwwwwwwwwwwwwwwwwwwwwwwwG...",
"...GGGGGGGGGGGGGGGGGGGGGGGGGG...",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/app16.xpm" << 'XPM_END'
/* XPM */
static char *app16[] = {
"16 16 5 1",
". c None",
"B c #1A3F73",
"G c #707070",
"b c #2E6FBF",
"w c #FFFFFF",
"................",
"................",
"..BBBBBBBBBBBB..",
".BbbbbbbbbbbbbB.",
".BbbbbbbbbbbbbB.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwwwwwG.",
"..GGGGGGGGGGGG..",
"................",
"................"
};
XPM_END
cat > "$IMG/power32.xpm" << 'XPM_END'
/* XPM */
static char *power32[] = {
"32 32 4 1",
". c None",
"k c #000000",
"r c #D03020",
"w c #FFFFFF",
"................................",
"................................",
"................................",
".............rrrrrrr............",
".............rrwwwrr............",
".............rrwwwrr............",
"............krrwwwrrk...........",
"..........kkkrrwwwrrkkk.........",
".........kkrrrrwwwrrrrkk........",
"........kkrrrrrwwwrrrrrkk.......",
".......kkrrrrrrwwwrrrrrrkk......",
"......kkrrrrrrrwwwrrrrrrrkk.....",
"......krrrrrwrrwwwrrwrrrrrk.....",
".....kkrrrrwwrrwwwrrwwrrrrkk....",
".....kkrrrwwrrrwwwrrrwwrrrkk....",
".....krrrrwwrrrwwwrrrwwrrrrk....",
".....krrrrwwrrrwwwrrrwwrrrrk....",
"....kkrrrwwrrrrrrrrrrrwwrrrkk...",
".....krrrrwwrrrrrrrrrwwrrrrk....",
".....krrrrwwrrrrrrrrrwwrrrrk....",
".....kkrrrwwrrrrrrrrrwwrrrkk....",
".....kkrrrrwwrrrrrrrwwrrrrkk....",
"......krrrrrwwwwrwwwwrrrrrk.....",
"......kkrrrrrwwwwwwwrrrrrkk.....",
".......kkrrrrrrrwrrrrrrrkk......",
"........kkrrrrrrrrrrrrrkk.......",
".........kkrrrrrrrrrrrkk........",
"..........kkkkrrrrrkkkk.........",
"............kkkkkkkkk...........",
"................k...............",
"................................",
"................................"
};
XPM_END
cat > "$IMG/power16.xpm" << 'XPM_END'
/* XPM */
static char *power16[] = {
"16 16 4 1",
". c None",
"k c #000000",
"r c #D03020",
"w c #FFFFFF",
"................",
".......rrr......",
"......rwwr......",
".....kkwwrk.....",
"....krrwwrrk....",
"...krrrwwrrrk...",
"...krrwwwrwrrk..",
"..krrwrwwrwwrk..",
"..krrwrrwrrwrk..",
"..krrwrrrrwwrk..",
"..kkrwrrrrwrrk..",
"...krrwwwwrrrk..",
"....krrrrrrrk...",
".....kkrrrkk....",
"......kkkk......",
"................"
};
XPM_END
cat > "$IMG/box32.xpm" << 'XPM_END'
/* XPM */
static char *box32[] = {
"32 32 5 1",
". c None",
"G c #707070",
"Y c #B7950B",
"p c #F5F5F0",
"y c #F4D03F",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"....YYYYYYYYYYGGGGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YYYYYYYYYYGppGYYYYYYYYYY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGppGyyyyyyyyyY....",
"....YyyyyyyyyyGGGGyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YyyyyyyyyyyyyyyyyyyyyyyY....",
"....YYYYYYYYYYYYYYYYYYYYYYYY....",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/box16.xpm" << 'XPM_END'
/* XPM */
static char *box16[] = {
"16 16 5 1",
". c None",
"G c #707070",
"Y c #B7950B",
"p c #F5F5F0",
"y c #F4D03F",
"................",
"................",
"................",
"................",
"................",
"..YYYYYGGYYYYY..",
"..YYYYYppYYYYY..",
"..YYYYYppYYYYY..",
"..Yyyyyppyyyyy..",
"..Yyyyyppyyyyy..",
"..Yyyyyyyyyyyy..",
"..Yyyyyyyyyyyy..",
"..Yyyyyyyyyyyy..",
"..YyyyyyyyyyyY..",
"................",
"................"
};
XPM_END
cat > "$IMG/run32.xpm" << 'XPM_END'
/* XPM */
static char *run32[] = {
"32 32 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"k c #000000",
"w c #FFFFFF",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GwwwwwwwwwwwwwwwwwbwwwwbwwwG..",
"..GwwwwwwwwwwwwwwwwwbbwwbbwwwG..",
"..GwwkkwwwwwwwwwwwwwbbbbbbwwwG..",
"..GwwkkwwwwwwwwwwwwwbbbbbbwwwG..",
"..GwwkkwwwwwwwwwwwwwbbbbbbwwwG..",
"..GwwwwwwwwwwwwwwwwwbbwwbbwwwG..",
"..GwwwwwwwwwwwwwwwwwbwwwwbwwwG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GwwwwwwwwwwwwwwwwwwwwwwwwwwG..",
"..GGGGGGGGGGGGGGGGGGGGGGGGGGGG..",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................",
"................................"
};
XPM_END
cat > "$IMG/run16.xpm" << 'XPM_END'
/* XPM */
static char *run16[] = {
"16 16 5 1",
". c None",
"G c #707070",
"b c #2E6FBF",
"k c #000000",
"w c #FFFFFF",
"................",
"................",
"................",
"................",
"................",
".GGGGGGGGGGGGGG.",
".GwwwwwwwwwwwwG.",
".GwwwwwwwwbbbwG.",
".GkwwwwwwwbbbwG.",
".GwwwwwwwwbwbwG.",
".GwwwwwwwwwwwwG.",
".GGGGGGGGGGGGGG.",
"................",
"................",
"................",
"................"
};
XPM_END

# Tiny Core's sphere, drawn from its own icon core.png, for the Start button.
cat > "$IMG/tclogo16.xpm" << 'XPM_END'
/* XPM */
static char *tclogo16[] = {
"16 16 11 1",
". c None",
"a c #303030",
"b c #484848",
"c c #606060",
"d c #C0C0C0",
"e c #787878",
"f c #789090",
"g c #A8A8A8",
"h c #909090",
"i c #D8D8D8",
"j c #A8A890",
".......aaa......",
"....bbbbbbba....",
"...bbccccccbbd..",
"..bcceeefeecdg..",
".bceehhgghhdgba.",
".bcehggddgggecb.",
"abcehgdidgghecba",
"abchgdiiggdghcba",
"abehgdiggidghcba",
"abcejgggidghecba",
".bcehggdddghecb.",
".bbcgghggghecbb.",
".abggehhheeccb..",
"..ggccceccccb...",
"...bbbbccbbb....",
".....aaaaa......"
};
XPM_END

# ---------------------------------------------------------------- settings
# The images that come with qvwm go into the same folder, so one path is enough.
cp /usr/local/share/qvwm/images/* "$IMG/" 2> /dev/null
# Own copy of the default theme, with default icons that exist.
# The Start button shows the default icon, so that is the Tiny Core sphere.
sed -e 's/^DefaultIcon[[:space:]].*/DefaultIcon = "tclogo16.xpm"/' \
    -e 's/^DefaultLargeIcon[[:space:]].*/DefaultLargeIcon = "app32.xpm"/' \
    -e 's/^DefaultShortcutIcon[[:space:]].*/DefaultShortcutIcon = "app32.xpm"/' \
    -e '/qvwmdesk\.ani/d' \
    /usr/local/share/qvwm/default.qvwm-theme > "$HOME/.qvwm/default.qvwm-theme"

# Tiny Core paints its background right after the window manager starts, and
# qvwm then paints over it. Paint it once more a few seconds later.
mkdir -p ~/.X.d
printf '(sleep 4; [ -x "$HOME/.setbackground" ] && "$HOME/.setbackground") &\n' > ~/.X.d/background

# ---------------------------------------------------------------- volume
# Volume control for the start menu. It works on the default sound card and
# finds the playback control by itself. The level is remembered in
# ~/.tc-volume and set again whenever the desktop starts; without a
# remembered level it starts at 50 %, because some sound chips start very loud.
mkdir -p ~/.local/bin
cat > ~/.local/bin/tc-volume << 'VOL_END'
#!/bin/sh
# tc-volume up | down | mute | restore | mixer
CTL=""
for c in HP Master Headphone PCM Speaker; do
  if amixer sget "$c" 2> /dev/null | grep -q pvolume; then CTL=$c; break; fi
done
if [ -z "$CTL" ]; then exit 1; fi
S=$HOME/.tc-volume
now() { amixer sget "$CTL" | sed -n 's/.*Playback \([0-9][0-9]*\) \[.*/\1/p' | head -n 1; }
case "$1" in
  up)   amixer -q sset "$CTL" 5%+; now > "$S" ;;
  down) amixer -q sset "$CTL" 5%-; now > "$S" ;;
  mute)
    V=$(now)
    if [ "$V" != 0 ]; then
      echo "$V" > "$S"; amixer -q sset "$CTL" 0
    else
      amixer -q sset "$CTL" "$(cat "$S" 2> /dev/null || echo 50%)"
    fi ;;
  restore)
    V=$(cat "$S" 2> /dev/null || true)
    case "$V" in ""|0) V=50% ;; esac
    amixer -q sset "$CTL" "$V" ;;
  mixer) exec aterm -T Volume -e alsamixer -V playback ;;
  *) echo "usage: tc-volume up|down|mute|restore|mixer"; exit 1 ;;
esac
VOL_END
chmod 755 ~/.local/bin/tc-volume
printf '(sleep 6; "$HOME/.local/bin/tc-volume" restore) > /dev/null 2>&1 &\n' > ~/.X.d/volume

# ---------------------------------------------------------------- flat look
# The extension qvwm-flat brings a patched qvwm with a flat light and a flat
# dark theme. If it is installed, use them; "tc-theme light|dark|classic|toggle"
# switches, also from Start > Settings > Appearance. "classic" is qvwm's own
# look, from the default theme written above. The choice is kept in ~/.tc-theme.
FLAT=no
THEME=default
if [ -f /usr/local/share/qvwm/flat-light.qvwm-theme ]; then
  FLAT=yes
  THEME=current
  for t in light dark; do
    { cat /usr/local/share/qvwm/flat-$t.qvwm-theme
      printf 'DefaultIcon\t\t= "tclogo16.xpm"\n'
      printf 'DefaultLargeIcon\t= "app32.xpm"\n'
      printf 'DefaultShortcutIcon\t= "app32.xpm"\n'
      printf 'DefaultMenuItemIcon\t= "blank16.xpm"\n'
    } > "$HOME/.qvwm/flat-$t.qvwm-theme"
  done
  # Menu entries without an icon of their own get an empty one.
  {
    echo '/* XPM */'
    echo 'static char *blank16[] = {'
    echo '"16 16 1 1",'
    echo '". c None",'
    i=0
    while [ $i -lt 15 ]; do echo '"................",'; i=$((i + 1)); done
    echo '"................"};'
  } > "$IMG/blank16.xpm"
  T=$(cat ~/.tc-theme 2> /dev/null || true)
  case "$T" in light|dark|classic) ;; *) T=light ;; esac
  echo $T > ~/.tc-theme
  if [ $T = classic ]; then
    cp "$HOME/.qvwm/default.qvwm-theme" "$HOME/.qvwm/current.qvwm-theme"
  else
    cp "$HOME/.qvwm/flat-$T.qvwm-theme" "$HOME/.qvwm/current.qvwm-theme"
  fi
  cat > ~/.local/bin/tc-theme << 'THEME_END'
#!/bin/sh
# tc-theme light | dark | classic | toggle | background
D=$HOME/.qvwm
CUR=$(cat "$HOME/.tc-theme" 2> /dev/null || echo light)

# Paints the desktop for the current mode: the Tiny Core background for
# light and classic, the dark theme's desktop colour for dark.
background() {
  if [ "$CUR" = dark ] && which hsetroot > /dev/null 2>&1; then
    C=$(sed -n 's/^DesktopColor[^"]*"\(#[0-9A-Fa-f]*\)".*/\1/p' "$D/flat-dark.qvwm-theme" | head -n 1)
    hsetroot -solid "${C:-#0b3a66}"
  elif [ -x "$HOME/.setbackground" ]; then
    "$HOME/.setbackground"
  fi
}

case "$1" in
  light|dark|classic) NEW=$1 ;;
  # toggle changes between light and dark; from classic it goes to dark.
  toggle) if [ "$CUR" = dark ]; then NEW=light; else NEW=dark; fi ;;
  background) background; exit 0 ;;
  *) echo "usage: tc-theme light|dark|classic|toggle|background"; exit 1 ;;
esac
# classic is qvwm's own look: the default theme, without the flat settings.
if [ $NEW = classic ]; then F=$D/default.qvwm-theme; else F=$D/flat-$NEW.qvwm-theme; fi
if [ ! -f "$F" ]; then
  echo "No theme $F. Run qvwm-setup.sh with the extension qvwm-flat loaded."
  exit 1
fi
cp "$F" "$D/current.qvwm-theme"
echo $NEW > "$HOME/.tc-theme"
# qvwm reads its settings again on this signal; open windows stay open.
pkill -HUP -x qvwm
# qvwm paints the desktop in one colour when it starts; paint the background
# for the new mode over it a moment later.
CUR=$NEW
(sleep 4; background) > /dev/null 2>&1 &
THEME_END
  chmod 755 ~/.local/bin/tc-theme
  # At login the background follows the mode as well.
  printf '(sleep 4; "$HOME/.local/bin/tc-theme" background) > /dev/null 2>&1 &\n' > ~/.X.d/background
fi

# The file manager xfe places its own window; start it clear of the shortcuts.
if [ ! -f ~/.config/xfe/xferc ]; then
  mkdir -p ~/.config/xfe
  printf '[OPTIONS]\nxpos=110\nypos=30\n\n[SETTINGS]\nsave_win_pos=1\n' > ~/.config/xfe/xferc
fi

awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-startmenu.txt << 'M'
[StartMenu]
"\&Programs"\t\t"folder32.xpm"
+
\t"\&Files"\t\t"folder16.xpm"\t"xfe"
\t"\&Web browser"\t\t"globe16.xpm"\t"firefox"
\t"\&Terminal"\t\t"term16.xpm"\t"aterm"
\t"\&Editor"\t\t"page16.xpm"\t"editor"
\t"\&Install software"\t"box16.xpm"\t"apps"
-
"\&Settings"\t\t"gear32.xpm"
+
\t"\&Control Panel"\t"gear16.xpm"\t"cpanel"
\t"\&Volume"\t\t"gear16.xpm"
\t+
\t\t"\&Louder"\t""\t"tc-volume up"
\t\t"\&Quieter"\t""\t"tc-volume down"
\t\t"\&Mute on/off"\t""\t"tc-volume mute"
\t\t"Mi\&xer"\t""\t"tc-volume mixer"
\t-
\t"\&Appearance"\t"gear16.xpm"
\t+
\t\t"\&Light"\t""\t"tc-theme light"
\t\t"\&Dark"\t\t""\t"tc-theme dark"
\t\t"\&Classic"\t""\t"tc-theme classic"
\t-
\t"\&Taskbar"\t\t"app16.xpm"
\t+
\t\t"\&Bottom"\t""\tQVWM_BOTTOM
\t\t"\&Top"\t\t""\tQVWM_TOP
\t\t"\&Left"\t""\tQVWM_LEFT
\t\t"\&Right"\t""\tQVWM_RIGHT
\t-
-
"\&Run"\t\t\t"run32.xpm"\t"flrun"
""\t\t\t""\t\tQVWM_SEPARATOR
"Sh\&ut down"\t\t"power32.xpm"\t"exittc"
"E\&xit to prompt"\t"term32.xpm"\tQVWM_EXIT

M

# The Appearance menu only makes sense with the flat themes.
if [ $FLAT = no ]; then
  awk '/Appearance/ { n = 6 } n > 0 { n--; next } { print }' /tmp/qv-startmenu.txt > /tmp/qv-startmenu.tmp
  mv /tmp/qv-startmenu.tmp /tmp/qv-startmenu.txt
fi

awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-desktopmenu.txt << 'M'
[DesktopMenu]
"\&Refresh"\t\t""\t\t"xrefresh"
"Re\&start qvwm"\t""\t\tQVWM_RESTART
""\t\t\t""\t\tQVWM_SEPARATOR
"\&Terminal"\t\t"term16.xpm"\t"aterm"
"\&Files"\t\t"folder16.xpm"\t"xfe"
""\t\t\t""\t\tQVWM_SEPARATOR
"L\&ineup Icon"\t\t""\t\tQVWM_LINEUP_ICON
"Taskbar"\t\t""\t\tQVWM_TOGGLE_TASKBAR
""\t\t\t""\t\tQVWM_SEPARATOR
"\&Exit qvwm"\t\t""\t\tQVWM_EXIT

M

awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-shortcuts.txt << 'M'
[Shortcuts]
"Files"\t\t\t"folder32.xpm"\t"xfe"
"Web browser"\t\t"globe32.xpm"\t"firefox"
"Terminal"\t\t"term32.xpm"\t"aterm"

M

# Windows that ask for the top-left corner would cover the shortcuts.
awk '{gsub(/\\t/, "\t"); print}' > /tmp/qv-apps.txt << 'M'
[Applications]
"Xfe"\t\tSMALL_PIX="folder16.xpm", LARGE_PIX="folder32.xpm", GEOMETRY="+110+30"
"aterm"\t\tSMALL_PIX="term16.xpm", LARGE_PIX="term32.xpm", GEOMETRY="+150+70"
"XTerm"\t\tSMALL_PIX="term16.xpm", LARGE_PIX="term32.xpm"
"firefox"\tSMALL_PIX="globe16.xpm", LARGE_PIX="globe32.xpm"
"Nightly"\tSMALL_PIX="globe16.xpm", LARGE_PIX="globe32.xpm"
"desktop_icon"\tSTICKY, NO_FOCUS, NO_TBUTTON
"panel"\t\tSTICKY, NO_FOCUS, NO_TBUTTON

M

printf '[Indicators]\n\n' > /tmp/qv-indicators.txt

awk '
function put(f,   l) { while ((getline l < f) > 0) print l; close(f) }
/^\[StartMenu\]/    { put("/tmp/qv-startmenu.txt");   skip = 1; next }
/^\[DesktopMenu\]/  { put("/tmp/qv-desktopmenu.txt"); skip = 1; next }
/^\[Shortcuts\]/    { put("/tmp/qv-shortcuts.txt");   skip = 1; next }
/^\[Applications\]/ { put("/tmp/qv-apps.txt");        skip = 1; next }
/^\[Indicators\]/   { put("/tmp/qv-indicators.txt");  skip = 1; next }
# The Windows key opens the start menu, like Ctrl+Esc.
/^\[ShortCutKeys\]/ { skip = 0; print
  print "Super_L\t\tNone\t\tQVWM_POPUP_START_MENU"
  print "Super_R\t\tNone\t\tQVWM_POPUP_START_MENU"; next }
/^\[/ { skip = 0 }
skip { next }
/^ImagePath[ \t]/   { print "ImagePath\t\t= \"" img "\""; next }
/^ClockFormat[ \t]/ { print "ClockFormat\t\t= \"%H:%M\""; next }
/^UsePager[ \t]/    { print "UsePager\t\t= False"; next }
/^PagingSize[ \t]/  { print "PagingSize\t\t= 1x1"; next }
/^TopLeftPage[ \t]/ { print "TopLeftPage\t\t= +0+0"; next }
/^include.*debian.qvwm-theme/ { print "include\t\t\t" home "/.qvwm/" theme ".qvwm-theme"; next }
{ print }
' img="$IMG" home="$HOME" theme="$THEME" $SRC > ~/.qvwmrc
rm -f /tmp/qv-*.txt
echo "Written: ~/.qvwmrc and $(ls "$IMG" | wc -l) icons in $IMG"
```

## Appendix I: The sound module build script

This is the complete `build-sound-modules.sh` that section 8 uses. It builds the kernel modules for the 3040's headphone jack from Tiny Core's kernel source and packs them as an extension.

```bash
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
```
