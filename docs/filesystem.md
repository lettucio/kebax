# filesystem

> ext2, fat32, memfs (initrd) and pseudo filesystems

## layout

    /bin/sys/         system binaries
    /bin/usr/         user-installed binaries
    /conf/            program configuration
    /data/            data streams: null, zero, rand
    /dev/             mountable devices (hd0, ...)
    /etc/             misc files (motd, session profiles)
    /info/stats/      live kernel stats (uptime, available memory, ...)
    /info/specs/      system specs (kernel version, cpu, ...)
    /io/              virtual i/o files (console, kb, m, fb/, log)
    /mnt/             mounted filesystems
    /net/             network channels (icmp), see network.md
    /proc/            processes
    /run/             runtime state
    /svc/             service declarations
    /sys/             system files (fstab)
    /tmp/             temporary files
    /usr/<name>/      session homes (~ shorthand)

everything useful is a file. the shell searches `/bin/sys`, `/bin/usr`
and `/bin`. a session home has `Desktop`, `Pictures`, `Downloads`,
`Documents`, `Videos`, `Music`, `Config` (per-program settings) and
`Projects`.

## disks

    make disk
    make run DISK=build/disk.img

this creates a persistent ext2 image. mount it with `mnt /dev/hd0 /mnt`.

## logs

output is mirrored to `/io/log`. the kernel panics at boot if the file is 
not writable.
