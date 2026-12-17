#!/bin/sh
# Builds build/volte-manager.bar (plus a copy named with its version), the Cascades UI that swaps the dial-domain request files
# with the root daemon: qmake in the 10.3.1 Native SDK image, packaged unsigned for the user
# to install with Sachesi/DDPB.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
IMAGE=${BB10_NDK_IMAGE:-yamsergey/bb10-ndk:0.6}
[ -f "$ROOT/build/app-buildid.txt" ] || echo 1 >"$ROOT/build/app-buildid.txt"
# The cleanup and debug scripts the app runs as root come from the addon repo
# (https://github.com/zsavajji/bb10-volte); when it is cloned alongside this one, refresh the bundled copies.
# The docker mount covers only this project, so they have to be real copies.
for s in volte-cleanup.sh volte-debug.sh; do
	[ -f "$ROOT/../bb10-volte/$s" ] && cp "$ROOT/../bb10-volte/$s" "$ROOT/app/assets/$s"
done

docker run --rm -v "$ROOT:/src" -w /src "$IMAGE" bash -c '
	source /root/bbndk/bbndk-env_10_3_1_995.sh >/dev/null
	set -eu
	mkdir -p build/app
	# Objects from another compiler would be reused as they are: gcc 4.8.3 since 0.1.0.35.
	[ -f build/app/.gcc483 ] || { rm -rf build/app/obj build/app/moc build/app/app build/app/Makefile; touch build/app/.gcc483; }
	# Qt 4.8 parses the QML exactly as the phone does; a syntax error fails here, not at launch.
	if lupdate app/assets/*.qml -ts /tmp/qml-check.ts 2>&1 | grep -A2 "error:"; then
		echo "build-app.sh: QML that Qt 4.8 cannot parse" >&2
		exit 1
	fi
	(cd build/app && qmake -spec blackberry-armv7le-qcc CONFIG+=device ../../app/volte-domain.pro >/dev/null &&
		make -j"$(nproc)" >/dev/null)
	qcc -Vgcc_ntoarmv7le -O2 -o build/app/volte-newapp app/helper/volte-newapp.c
	cd app && blackberry-nativepackager -package ../build/volte-manager.bar \
		-buildIdFile ../build/app-buildid.txt bar-descriptor.xml -configuration Device-Release
	rm -f assets/.assets.index
'
BAR=$ROOT/build/volte-manager.bar
unzip -p "$BAR" META-INF/MANIFEST.MF | grep -E '^(Package-(Id|Version)|Entry-Point(-Type)?):'
VERSION=$(unzip -p "$BAR" META-INF/MANIFEST.MF | sed -n 's/^Package-Version: *//p' | tr -d '\r')
cp "$BAR" "$ROOT/build/volte-manager-$VERSION.bar"
echo "build/volte-manager-$VERSION.bar"
