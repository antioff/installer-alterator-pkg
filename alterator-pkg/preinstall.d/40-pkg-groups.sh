#!/bin/sh -efu

. install2-init-functions

[ ! -f /tmp/pkg-groups.tar ] || return

if cp-metadata /tmp/pkg-groups.tar ;then
    mkdir -p "$destdir/var/lib/install3"
    tar -C "$destdir/var/lib/install3" -xvpf /tmp/pkg-groups.tar
fi
