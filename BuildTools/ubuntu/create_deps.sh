#!/usr/bin/env bash
# Jammy ships wx 3.0, which lacks wxWindow::FromDIP and xh_auitoolb.h.
set -euo pipefail
prefix=${1:?Pass an absolute install prefix}
if [[ -x "$prefix/bin/wx-config" && "$("$prefix/bin/wx-config" --version)" == 3.2.4 && -f "$prefix/.complete" ]]; then
  exit 0
fi
mkdir -p "$prefix"
cd "$(mktemp -d "$prefix/../wx-build.XXXXXXXX")"
curl -fsSL --retry 5 --retry-all-errors -o wx.tar.bz2 \
  https://github.com/wxWidgets/wxWidgets/releases/download/v3.2.4/wxWidgets-3.2.4.tar.bz2
echo '0640e1ab716db5af2ecb7389dbef6138d7679261fbff730d23845ba838ca133e  wx.tar.bz2' | sha256sum -c -
tar -xf wx.tar.bz2
cd wxWidgets-3.2.4
chmod +x configure
./configure --with-gtk=3 --disable-shared --enable-monolithic --with-opengl \
  --enable-postscript --without-libtiff --disable-debug --enable-webview --prefix="$prefix"
make -j"${CMAKE_BUILD_PARALLEL_LEVEL:-$(nproc)}"
make install
touch "$prefix/.complete"
