#!/bin/bash
set -eu

MESSAGEBOT_DIR="$(pwd)"
BUILD_DIR="$MESSAGEBOT_DIR/build-linux-x64"

if [[ ! -d "$BUILD_DIR" ]]; then
	mkdir -p "$BUILD_DIR"
fi

cd "$BUILD_DIR" || exit

# OpenSSL
echo "Building openssl (x64)"
if [[ ! -f "openssl-1.1.1a.tar.gz" ]]; then
	wget https://www.openssl.org/source/openssl-1.1.1a.tar.gz && tar -xzf openssl-1.1.1a.tar.gz
fi

cd openssl-1.1.1a
./config no-shared no-tests && make -j$(nproc)
mkdir -p lib && cp ./*.a lib/
cd "$BUILD_DIR" || exit

# Zlib
echo "Building zlib (x64)"
if [[ ! -f "zlib-1.2.11.tar.gz" ]]; then
	wget https://zlib.net/fossils/zlib-1.2.11.tar.gz && tar -xzf zlib-1.2.11.tar.gz
fi

cd zlib-1.2.11
./configure -static && make -j$(nproc)
mkdir -p include && mkdir -p lib && cp ./*.h include/ && cp libz.a lib/
cd "$BUILD_DIR" || exit

# Libidn
echo "Building libidn (x64)"
if [[ ! -f "libidn2-2.0.5.tar.gz" ]]; then
	wget https://ftp.gnu.org/gnu/libidn/libidn2-2.0.5.tar.gz && tar -xzf libidn2-2.0.5.tar.gz
fi

cd libidn2-2.0.5
./configure --disable-shared --enable-static --disable-doc && make -j$(nproc)
mkdir -p include && cp lib/*.h include/ && cp lib/.libs/libidn2.a lib/
cd "$BUILD_DIR" || exit

# LibCurl
echo "Building libcurl (x64)"
if [[ ! -f "curl-7.62.0.tar.gz" ]]; then
	wget https://curl.haxx.se/download/curl-7.62.0.tar.gz && tar -xzf curl-7.62.0.tar.gz
fi

cd curl-7.62.0
./configure --with-ssl="$BUILD_DIR/openssl-1.1.1a" --with-zlib="$BUILD_DIR/zlib-1.2.11" \
 --with-libidn2="$BUILD_DIR/libidn2-2.0.5" --disable-shared --enable-static --disable-rtsp \
 --disable-ldap --disable-ldaps --disable-manual --disable-libcurl-option --without-librtmp \
 --without-libssh2 --without-nghttp2 --without-gssapi && make -j$(nproc) all ca-bundle
cd "$BUILD_DIR" || exit

# SourceMod
SMBRANCH="${SMBRANCH:-1.9-dev}"
echo "Getting sourcemod ($SMBRANCH)"
if [[ ! -d "sourcemod-${SMBRANCH}" ]]; then
	git clone https://github.com/alliedmodders/sourcemod --recursive --branch "$SMBRANCH" --single-branch "sourcemod-${SMBRANCH}"
fi

echo "Building messagebot (x64)"
cd "$MESSAGEBOT_DIR" || exit
make SMSDK="$BUILD_DIR/sourcemod-${SMBRANCH}" OPENSSL="$BUILD_DIR/openssl-1.1.1a" ZLIB="$BUILD_DIR/zlib-1.2.11" IDN="$BUILD_DIR/libidn2-2.0.5" CURL="$BUILD_DIR/curl-7.62.0"
