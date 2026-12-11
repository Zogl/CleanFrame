# Read-only reconnaissance for the CleanFrame-only Home remap + autostart path (Step 10).
#
# This script CHANGES NOTHING. It only reads, so it is safe to run on any TV. Its job is to show
# whether this TV can support setting the Home operation, the Home app id and the autostart flag as
# the SDK user, before anything is built or changed. Run it over the existing SDB developer
# connection (Developer Mode already points at the PC) and paste the output back.
#
#   sdb push scripts/native-home/recon.sh /tmp/cf-recon.sh
#   sdb shell sh /tmp/cf-recon.sh
#
# If `id` below is a restricted user and the vconf reads fail, the SDK-user injection route in
# run.py may be needed instead; report that so we can decide.
set -u
V() { if command -v vconftool >/dev/null 2>&1; then vconftool get "$1" 2>/dev/null || echo "(read failed)"; elif [ -x /usr/bin/vconftool ]; then /usr/bin/vconftool get "$1" 2>/dev/null || echo "(read failed)"; else echo "(no vconftool)"; fi; }
echo CLEANFRAME_RECON_BEGIN
echo "## identity"; id; uname -m
echo "## firmware"; sed -n '/^Version=/p;/^Model=/p' /etc/prd_info.ini 2>/dev/null; cat /etc/tizen-release 2>/dev/null
echo "## dotnet"; /usr/bin/dotnet --list-runtimes 2>/dev/null; ls -d /usr/share/dotnet*/shared/Microsoft.NETCore.App/* 2>/dev/null; ls -d /usr/share/dotnet.tizen/netcoreapp* 2>/dev/null
echo "## tools"; for t in vconftool aul_test app_launcher pkgcmd pkginfo; do if command -v "$t" >/dev/null 2>&1; then echo "have:$t"; elif [ -x "/usr/bin/$t" ]; then echo "have:/usr/bin/$t"; else echo "missing:$t"; fi; done
echo "## native_libs"; for l in /usr/lib/libvconf.so.0 /usr/lib/libcapi-appfw-app-operation-tv.so.0 /usr/lib/libapp-context-manager-common.so /usr/lib/libaul.so.0 /usr/lib/libbundle.so.0; do ls -l "$l" 2>/dev/null || echo "missing:$l"; done
echo "## home_prefs (read only)"; for k in db/appfw/home_appid db/appfw/startup_appid db/appfw/booting_appid_backup db/first_screen/type db/menu/smart_hub/ontvsetting/auto_start; do echo -n "$k -> "; V "$k"; done
echo "## cleanframe_package"; ls -d /opt/usr/apps/Du3XNYXC92 2>/dev/null || echo "missing CleanFrame package dir /opt/usr/apps/Du3XNYXC92"
echo "## vconf_store_perms"; ls -ld /opt/var/kdb 2>/dev/null; ls -l /opt/var/kdb/db/appfw 2>/dev/null | head
echo CLEANFRAME_RECON_END
