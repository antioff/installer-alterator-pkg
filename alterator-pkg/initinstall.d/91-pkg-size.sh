#!/bin/sh -efu
# See alterator backend pkg-size

. install2-sh-functions
. alterator-pkg-functions

# cleanup previous trying
rm -f "$pkg_size_file"

# for unpack squash
if grep -q installer-livecd-install /usr/share/install2/installer-steps; then
	pkg_size="$(du -sk /.ro | sed 's/[^0-9]//g')k"
	[ -z "$pkg_size" ] || pkg_size_to_file "$pkg_size" /tmp/live-size
	exit 0
fi

# destdir is not empty?
destdir_not_empty=
[ -z  "$(find "$destdir" -mount -type f -print -quit)" ] || destdir_not_empty=1

# initial apt
[ -n "$destdir_not_empty" ] || pkg_apt_skeleton_init

# make apt manifest
templist="$(mktemp -t pkg-size.XXXXXX)"
cd "$lists_dir"
paste -d\\n ".base" |
sed -r \
    -e '/^[[:space:]]*$/ d'\
    -e '/-[[:space:]]*$/ d'\
    -e '/^[[:space:]]*#/ d' >"$templist"

# calculate pkg size
pkg_size="$(echo "n"|apt-get --simple-output install --manifest "$templist" 2>&1 |
	grep apt-get:status:disk-size:)"

rm -f "$templist"

[ -z "$pkg_size" ] || pkg_size_to_file "$pkg_size"

# cleanup destsir
[ -n "$destdir_not_empty" ] || rm -r "$destdir"/var
