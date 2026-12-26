#!/bin/sh
# Builds the fast drawing library for Linux and Windows (needs g++ and x86_64-w64-mingw32-g++).
set -e
cd "$(dirname "$0")"
out=../../addons/stickframe/core/fast/bin
mkdir -p $out
flags="-std=c++17 -O2 -fno-exceptions -fno-rtti -ffp-contract=off -fvisibility=hidden -Wall -shared -static-libgcc -static-libstdc++ -s"
g++ $flags -fPIC src/*.cpp -o $out/libstickframe_fast.linux.x86_64.so &
x86_64-w64-mingw32-g++-posix $flags -static src/*.cpp -o $out/stickframe_fast.windows.x86_64.dll &
wait %1; wait %2
ls -la $out
