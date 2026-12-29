#!/bin/sh
# A failed or unavailable driver must never prevent package configuration.
[ "${1:-}" = configure ] || exit 0
printf '%s\n' 'Installed XtalRefine GPU 1.0.4 (@VERSION@) for Linux @ARCH@, application @APP@.'
if [ -n "${DPKG_ROOT:-}" ]; then
    echo 'Staged installation. Run xtalrefine-hardware on the target system.'
    exit 0
fi
cd / || exit 0
/usr/bin/env -i PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C \
    /usr/bin/timeout -k 1s 6s /usr/bin/xtalrefine-hardware ||
    echo 'Hardware check unavailable. A compatible NVIDIA GPU is required.'
echo 'As your normal user, run xtalrefine --device-info and xtalrefine --doctor.'
exit 0
