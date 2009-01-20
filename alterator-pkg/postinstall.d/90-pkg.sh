#!/bin/sh -efu

. install2-sh-functions

# clean apt cache
exec_chroot apt-get clean

# setup apt sources
sources_list()
{
	local url="$1";shift;
	local comps="$1";shift;

	mkdir -p -- "$destdir/etc/apt/sources.list.d"
	printf 'rpm %s ALTLinux %s\n' "$url" "${comps% }" > "$destdir/etc/apt/sources.list.d/sources.installer.list"
}

case "$METHOD" in
	cdrom)
		printf '%s\t%s\t%s\t%s\t%s\n' "$CDROMDEV" "$cdrom_stage3" "udf,iso9660" "ro,noauto,user,utf8" "0 0" >> "$destdir/etc/fstab"
		mkdir -p -- "$destdir/$cdrom_stage3"
		mount --bind "$image_dir" "$destdir/$cdrom_stage3"
		run_chroot apt-cdrom --cdrom "$cdrom_stage3" --no-mount -o dir::etc=/etc/apt/sources.list.d add
		umount "$destdir/$cdrom_stage3"
		;;
	http|ftp)
		sources_list "$image_url" "base"
		;;
	disk|nfs)
		#skip removable devices
		;;
esac
