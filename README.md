# Customize HiSilicon Linux based Video Doorbells
This project describes some ideas on customizaiton of Smart Video Doorbells (HiSilicon hi3518ev200 SoC) compatible with YooSee firmware. The project describes how to add new functionality to stock devices:
* Integration with Smart Home System (Home Assistant)
	- sending messages to a MQTT broker triggered by ring button keypress
	- uploading images created on ring button press via FTP
* Direct notifications on ring button press (optional)
	- sending messages to a Telegram bot with attached image
	- sending PushOver notifictions with attached image
* A busybox with extended command set
* Cron job support
	- to reboot the device on schedule
	- clean up image file directories.

Additionally, for extra security it is possible to disable WiFi daemon if the doorbell uses wired network connection.


** Update 2026-12-28 **
* This version uses standard Linux functions to catch the doorbell ring button keypresses *


## Compatible devices
There are many video doorbell devices and IP cameras available from various makers with similar hardware compatible with firmware from Gwelltimes or YooSee. This project covers doorbell devices with HiSilicon hi3518ev200 SoC using firmware named as 13.xx.xx.xx. Compatibility with other devices is not tested.

This project assumes the use of the old YooSee mobile app (the best is Yoosee-00.46.00.47.apk) only to make the initial settings and trigger the upgrade of the doorbell firmware to the modified version. After that the doorbell can be accessed over telnet on the LAN and its external WAN connection to cloud servers can be blocked. The YooSee app will become blocked too.


## Installing ready to use modified firmware
This firmware was prepared by [Florissilfhout](https://ipcamtalk.com/members/florissilfhout.113940) at the [IPCamTalk](https://ipcamtalk.com/threads/yoosee-sd-m5-doorbell-1080p-poe-rtsp-onvif-only-66.40569/page-27) forum and available in this repository as [npcupg.bin](/mnt/disc1/npcupg.bin). It features:

* Patched Firmware 13.01.01.31 based on 13.01.01.30
* Telnet enabled
* Improved FPS, steady on 15fps

Instructions to install:
1. Clone the repository or download zipped archive [doorbell-customize-main.zip](https://github.com/phpcoder/doorbell-customize/archive/refs/heads/main.zip) and unzip.
2. Copy the whole contents of [/mnt/disc1](mnt/disc1) to the root of (empty) SD Card.
3. Insert SD Card into slot on doorbell.
4. Before modifying the firmware a good idea is to make all required settings using a compatible YooSee mobile app.
5. Using YooSee App -> Settings -> Firmware select install. This will install new firmware from the file at the root of your SD named `npcupg.bin`.
6. After device boots, find the doorbell IP on your LAN (replace 192.168.1.2 to your doorbell IP) and connect using telnet (login as root without password):

```bash
$ telnet 192.168.1.2
Trying 192.168.1.2...
Connected to 192.168.1.2.
Escape character is '^]'.

(none) login: root
Welcome to HiLinux.
```
7. Congratulations, you are now able to set up local access to your doorbell. If you have installed the modified firmware 13.01.01.31 skip the next section.


## Alternative: Add telnet and repack firmware yourself
Customization described in this project requires an access to the divice Linux Cli. By default the device firmware does not provide external telnet access. To enable it, it is necessary to unpack the stock firmware, make modifications enabling a telnet daemon, then repack it.

It is easy to unpack the stock YooSee firmware package and add a few lines into `/npc/dhcp.script` to start telnet daemon at boot time and then repack it:

```bash
echo "** Start telnetd"
/usr/sbin/telnetd
```
However, before flashing a modified firmware into your device the package needs to be signed. Signing is possible using the [Firmware packing tools](https://github.com/zzerrg/gmfwtools) by @zzerrg. The firmware unpacking/packing process is described there in detail. The latest firmware version successfully repacked by the author was 13.01.00.98.

A repacked firmware shall be copied to the SD Card root as `npcupg.bin`. The YooSee mobile app will indicate the update available, and after updating the doorbell can be accessed via telnet using the doorbell's IP and user `root` without password as indicated above.


## CPU and device info
After successful login the information on the SoC used in the device can be seen. The system customized in this project shows the following info:

```bash
cat /proc/cpuinfo
Processor       : ARM926EJ-S rev 5 (v5l)
BogoMIPS        : 269.10
Features        : swp half fastmult edsp java 
CPU implementer : 0x41
CPU architecture: 5TEJ
CPU variant     : 0x0
CPU part        : 0x926
CPU revision    : 5

Hardware        : hi3518ev200
Revision        : 0000
Serial          : 0000000000000000
```

For convenience, this project repository contains some binaries cross-compiled for HiSilicon SoC. With the help of a provided [busybox binary](mnt/disc1/busybox) placed to the SD Card root, the Linux version can be seen:

```
# /mnt/disc1/busybox uname -a
Linux (none) 3.4.35 #61 Wed Aug 30 18:45:19 CST 2017 armv5tejl GNU/Linux
```

The space on a device's writable partition `/npc` (which we are interested in) is limited and almost full with files in stock firmware:

```bash
/mnt/disc1/busybox df -h
Filesystem                Size      Used Available Use% Mounted on
/dev/root                 2.5M      2.5M         0 100% /
tmpfs                    11.9M      4.0K     11.9M   0% /dev
/dev/ram0                62.0M      1.3M     57.4M   2% /mnt/ramdisk
/dev/ram0                62.0M      1.3M     57.4M   2% /etc
/dev/ram0                62.0M      1.3M     57.4M   2% /tmp
/dev/mtdblock3          320.0K    208.0K    112.0K  65% /rom
/dev/mtdblock4            2.8M      2.7M     80.0K  97% /npc
/dev/mmcblk0p1            7.5G     52.0M      7.5G   1% /mnt/disc1
```
A remaining space is enough only for a few scripts, but it maybe short even for a small size binary. Therefore, all necessary files will be placed on an SD Card mounted at `/mnt/disc1`.


## How it works
All stock functionality of compatible doorbells/IP cam devices is coded into a single binary `/npc/npc`. Instead of reverse engineering this binary we will add a few bash scripts to extend its core functions.

To integrate our doorbell into a Smart Home system (Home Assistant) we need to:
* trigger on ring button keypress, and then
	- upload created image to Home Assistant local media storage
	- send a ring command to a MQTT broker
The Home Assistant automation can then perform all necessary actions like trigger chime, send notifications, etc.

A simple way to to detect a keypress on a doorbell ring button is by monitoring and parsing the log output of the main executable `/npc/npc`. In this version it is achieved by listening the output of `/proc/kmsg`.


## Customizing your doorbell
After successful installation of a telnet enabled firmware, you can start customizing your doorbell, no other firmware modification is necessary. Everything else is added to the existing writable partition and to the mounted SD Card. 

1. You now have all files from [/mnt/disc1](mnt/disc1) copied to the root of your SD Card mounted now at `/mnt/disc1`. It maybe useful to have an FTP access to your doorbell. Run the following command to start an FTP daemon:
```bash
/mnt/disc1/busybox tcpsvd -vE 0.0.0.0 21 ftpd -w /
```

2. As mentioned above the core point of all doorbell customization is to replace the main binary `/npc/npc`. Rename `/npc/npc` into `/npc/npc_FPS_NoReboot` and add a new bash script with the same name [/npc/npc](npc/npc). Also replace the existing `/npc/dhcp.script` with a modified [/npc/dhcp.script](npc/dhcp.script). It maybe necessary to adjust permissions/ownership of new files.

```bash
/mnt/disc1/busybox chmod 0744 /npc/dhcp.script
/mnt/disc1/busybox chmod 0744 /npc/npc
/mnt/disc1/busybox chown 1000:1000 /npc/dhcp.script
/mnt/disc1/busybox chown 1000:1000 /npc/npc
```

3. If you renamed main executable as advised, no more modifications in `/npc` partition is required. The rest of the setup process is done on your mounted SD Card. Check files in `/mnt/disc1` for proper permissions of scrpts and binaries. Here is a short description of files found on the SD Card.
	* `/mnt/disc1/busybox` - extended version of busybox binary
	* `/mnt/disc1/nano` - helper script to run nano file editor
	* `/mnt/disc1/npcupg.bin` - modified firmware 13.01.01.31
	* [/mnt/disc1/MONITORING](mnt/disc1/MONITORING) contains: 
		- scripts run on ring button keypress: Home Assistant notification, Pushover/Telegram notification
		- scripts run on boot and by Cron: Time Zone/Time sync with local time server, Image storage cleanup.
	* [/mnt/disc1/UTILITIES](mnt/disc1/UTILITIES) contains:
		- TERMINFO for terminal support
		- some useful binaries: nano editor, curl, mosquitto_pub, wget
		- certificate file to support SSL via curl/wget
	* [/mnt/disc1/CRON](mnt/disc1/CRON) contains files to run cron jobs.


You need to enter your own info into placeholders of a few scripts following the provided comments. If you prefer your doorbell notifies you directly bypassing the Home Assistant notifications, uncomment one of supported notification methods in [/mnt/disc1/MONITORING/send_bell_mqtt.sh](mnt/disc1/MONITORING/send_bell_mqtt.sh).


## Optional: Cross-compile binaries for arm5l
This project includes some binaries suitable for the use with a compatible hardware. If you want to customize the devices with a different CPU type, you need to set up your own toolchain and create new binaries configuring [buildroot](http://nightly.buildroot.org/manual.html#_buildroot_quick_start). Detailed instructions can be found elsewhere. As a side note, for the target `HiSilicon hi3518ev200 arm5l` the compiler `arm-buildroot-linux-uclibcgnueabi-gcc` was used with the following compilation flags:

```
CFLAGS=-Wall --static -O2
CFLAGS+=-march=armv5te -mcpu=arm926ej-s -mtune=arm926ej-s -msoft-float -mfloat-abi=soft
```

To create binaries, needed for this project, the following libraries should be cross-compiled first:
* [OpenSSL](https://github.com/openssl/openssl)
* [Zlib](https://www.zlib.net/)


Finally, some instructions on the required binaries:
* [busybox](https://www.busybox.net/)
* [curl](http://www.matteomattei.com/how-to-cross-compile-curl-library-with-ssl-and-zlib-support/)
* [mosquitto_pub](https://github.com/eclipse/mosquitto)


## Credits
This project would not be possible without the work of other authors:
* [@Florissilfhout](https://ipcamtalk.com/members/florissilfhout.113940) - working Patched Firmware 13.01.01.31.
* [@zzerrg](https://github.com/zzerrg/gmfwtools) - firmware packing tools.
* [@riogrande75](https://github.com/riogrande75/doorbell/) - some ideas and useful contribution in forums by @riogrande75, who was the first to customize similar devices.
* [@whoamiTM](https://github.com/whoamiTM) - useful contributions of various new features.


## Links
Some useful links to the forums and other resources.
* [Domoticz Forum](https://www.domoticz.com/forum/viewtopic.php?p=71267) - discussion of integration of the doorbells into a Smart Home system.
* [IPCamtalk Forum](https://ipcamtalk.com/threads/yoosee-sd-m5-doorbell-1080p-poe-rtsp-onvif-only-66.40569/) - ideas of possible customization of YooSee SD-M5 doorbell.


## License
Released under the [MIT License](http://www.opensource.org/licenses/mit-license.php) - see the [LICENSE](LICENSE) file for details.