# filesystem

> ext2, fat32, memfs (initrd) and pseudo filesystems

## layout

    /bin/sys/         system binaries (ksh, kwm and the utils)
    /bin/usr/         user-installed binaries
    /data/            data streams: null, zero, rand
    /dev/             mountable devices (hd0, ...)
    /etc/             misc files (motd)
    /info/            live kernel stats (display, pci, uptime, ...)
    /io/              virtual i/o files (console, kb, m, fb/, log)
    /mnt/             mounted filesystems
    /proc/            processes
    /run/             runtime state
    /svc/             service declarations
    /sys/             system files (fstab)
    /tmp/             temporary files
    /usr/             user homes

everything useful is a file. the shell searches `/bin/sys`, `/bin/usr`
and `/bin`.

## disks

    make disk
    make run DISK=build/disk.img

this creates a persistent ext2 image. mount it with `mnt /dev/hd0 /mnt`.

## logs

output is mirrored to `/io/log`. the kernel panics at boot if the file is 
not writable.
