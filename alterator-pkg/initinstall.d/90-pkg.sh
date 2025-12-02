#!/bin/sh -efu
#
# Copyright (C) 2009  Andriy Stepanov <stanv@altlinux.ru>
# Copyright (C) 2009  Stanislav Ievlev <inger@altlinux.org>
# Copyright (C) 2011  Michael Shigorin <mike@altlinux.org>
# Copyright (C) 2014-2021  Evgeny Sinelnikov <sin@altlinux.org>
# Copyright (C) 2022  Alexey Sheplyakov <asheplyakov@basealt.ru>
# Copyright (C) 2022-2025  Anton Midyukov <antohami@altlinux.org>
# Copyright (C) 2024  Ajrat Makhmutov <rauty@altlinux.org>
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

. install2-sh-functions

# Options for curl
release_file="$(mktemp --quiet --tmpdir release.XXXXX)"
curl_opt_cmn="--connect-timeout 2 \
                 --max-time 2 \
                 --output $release_file \
                 --silent \
                 --write-out %{http_code}"
curl_opt_ftp="$curl_opt_cmn --ftp-pasv"
curl_opt_http="$curl_opt_cmn"

get_comps()
{
    local url=$1
    local ret=-1
    local curl_opt=
    local is_http=$(expr match "$url" '\(http\)')
    local is_ftp=$(expr match "$url" '\(ftp\)')

    [ -z "$url" ] && return $ret
    [ -z "$release_file" ] && return $ret
    [ -x "/usr/bin/curl" ] || return $ret

    if [ -n "$is_ftp}" ]; then
        curl_opt="$curl_opt_ftp"
    elif [ -n "$is_http" ]; then
        curl_opt="$curl_opt_http"
    else
        return $ret
    fi

    ret_code="$(curl $curl_opt --url "$url")"

    if [ -n "$is_ftp" ]; then
        [ $ret_code -eq 226 ] && ret=0
    elif [ -n "$is_http" ]; then
        [ $ret_code -eq 200 ] && ret=0
    fi

    return $ret
}

# disable sources.list.d/*.list
find /etc/apt/sources.list.d/ -type f -name '*.list' -exec sed -i 's/^rpm /#rpm /' {} \;

# create sources.list
if [ -d "$image_url/ALTLinux" ]; then
	# cdrom, disk, nfs, cifs: repo is always at /image/ALTLinux
	# http, ftp: repo might be at /image/ALTLinux if
	#            the whole ISO has been copied to tmpfs
	url="copy:$image_url"
	comps="$(find "$image_url"/ALTLinux \
		    -mindepth 1 -maxdepth 1 -type d -name 'RPMS.*' -printf '%f\n' |
		    sed -e 's/^RPMS\.//' |
		    tr '\n' ' ')"
else
	case "$METHOD" in
		http|ftp)
		# repo is not available locally
		url="$image_url"
		if get_comps "$url/ALTLinux/base/release" ; then
			comps="$(cat "$release_file" | sed -n -e '/\/release\./p' |
			    sed -e 's/.*\.//' | sort -u | tr '\n' ' ')"
		else
			comps="main"
		fi
		;;
	esac
fi

printf 'rpm %s ALTLinux %s\n' "$url" "${comps% }" >/etc/apt/sources.list

# create special apt.conf
# NB: http://mailman.nginx.org/pipermail/nginx-ru/2011-July/042020.html
cat >/etc/apt/apt.conf <<__EOF__
Dir::State "$destdir/var/lib/apt/";
Dir::Cache "$destdir/var/cache/apt/";
RPM::RootDir "$destdir";
APT::Install::Virtual "true";
APT::Install::VirtualVersion "true";
Acquire::CDROM::Copy-All "false";
Acquire::http::Pipeline-Depth "0";
__EOF__

temp_file=/tmp/pkg-groups.tar
if ! [ -f "$temp_file" ] && ${install2_bindir:+$install2_bindir/}cp-metadata "$temp_file" ;then
    mkdir -p -- /var/lib/install3
    tar -C /var/lib/install3 -xpf "$temp_file"
fi
