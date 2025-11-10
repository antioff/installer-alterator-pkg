#!/bin/sh -efu
#
# Copyright (C) 2025  Anton Midyukov <antohami@altlinux.org>
# Copyright (C) 2025  Mikhail Efremov <sem@altlinux.org>
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
# See alterator backend pkg-size

. install2-sh-functions
. alterator-pkg-functions

request_package_sizes()
{
	[ "$#" -gt 0 ] || return

# make apt manifest
	local templist="$(mktemp -t pkg-size.XXXXXX)"
	cd "$lists_dir"
	paste -d\\n "$@" |
	sed -r \
	    -e '/^[[:space:]]*$/ d'\
	    -e '/-[[:space:]]*$/ d'\
	    -e '/^[[:space:]]*#/ d' >"$templist"

# calculate pkg size
	local pkg_size="$(echo "n"|apt-get --simple-output install --manifest "$templist" 2>&1 |
		grep apt-get:status:disk-size:)"

	rm -f "$templist"
	pkg_size="${pkg_size#apt-get:status:disk-size:}"
	pkg_size="$(pkg_size_to_bytes ${pkg_size:-0})"
	echo "$pkg_size"
}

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

# calculate pkg size
pkg_size=''
read_use_edition_conf && \
for list in $(find "$lists_dir" -type d -name 'edition_*' -printf '%f ')
do
	tmp_size="$(request_package_sizes ${list}/base)"
	if [ $tmp_size -gt ${pkg_size:-0} ]; then pkg_size=${tmp_size}; fi
done
if [ -z $pkg_size ]; then pkg_size="$(request_package_sizes .base)"; fi

[ -z "$pkg_size" ] || echo "$pkg_size" > "$pkg_size_file"

# cleanup destsir
[ -n "$destdir_not_empty" ] || rm -r "$destdir"/var
