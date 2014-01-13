#!/bin/sh -efu

. install2-init-functions

# these packages have been installed already
run_chroot apt-get clean
