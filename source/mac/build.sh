#!/bin/bash
# Builds the Mac versions (Intel + Apple Silicon) of Nordlys Sampler, Klang, Ekko and Faser. Usage: build.sh workdir
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"; W="$1"; mkdir -p "$W/build"; cd "$W"; export MACOSX_DEPLOYMENT_TARGET=10.15
git init -q dpf; (cd dpf; git remote add origin https://github.com/DISTRHO/DPF.git; git fetch -q --depth 1 origin b2db699be0a10fb06690313ac5e097bfb4fe5d66; git checkout -q FETCH_HEAD; git submodule update -q --init --recursive --depth 1
  # DPF does not pass the suggested file name on to the Mac save panel
  perl -0pi -e 's/(\[nsBasePanel setTitle:titleString\];)/$1\n    if (options.saving && options.defaultName != nullptr) [nsBasePanel setNameFieldStringValue:[NSString stringWithUTF8String:options.defaultName]];/' distrho/extra/FileBrowserDialogImpl.cpp
  grep -q setNameFieldStringValue distrho/extra/FileBrowserDialogImpl.cpp)
BAD=0; A="-arch x86_64 -arch arm64 -mmacosx-version-min=10.15"
for p in klang sampler; do mkdir -p build/$p; unzip -qo "$SRC/nordlys-$p-source.zip" -d build/$p; (cd build/$p; CFLAGS="$A" CXXFLAGS="$A -std=gnu++17 -Wno-misleading-indentation" LDFLAGS="$A" make -j4 PKG_CONFIG=/usr/bin/false CPU_I386_OR_X86_64= vst3) || BAD=1; done
mkdir -p juce; unzip -qo "$SRC/juce-plugins-source.zip" -d juce; [ -f "$SRC/mac/verthost.cpp" ] && cp "$SRC/mac/verthost.cpp" "$SRC/mac/cap.mm" juce/tests/ && perl -pi -e 's{tests/verthost.cpp}{tests/verthost.cpp tests/cap.mm)\ntarget_link_libraries(verthost PRIVATE "-framework OpenGL"}' juce/CMakeLists.txt
cmake -S juce -B juce/b -DCMAKE_BUILD_TYPE=Release "-DCMAKE_OSX_ARCHITECTURES=arm64;x86_64" -DCMAKE_OSX_DEPLOYMENT_TARGET=10.15 > cmake.log 2>&1 || { tail -40 cmake.log; exit 1; }
cmake --build juce/b -j4 --target NordlysFaser_VST3 NordlysEkko_VST3 verthost > juce.log 2>&1 || { grep -n -A5 'error' juce.log | head -60; tail -5 juce.log; BAD=1; }
[ $BAD = 0 ] || exit 1
O="$W/Nordlys-Mac"; rm -rf "$O"; mkdir -p "$O"
cp -R bin/NordlysSampler.vst3 "$O/Nordlys Sampler.vst3"; cp -R bin/NordlysKlang.vst3 "$O/Nordlys Klang.vst3"
cp -R "$(find juce/b -name 'Nordlys Ekko.vst3' -type d | head -1)" "$(find juce/b -name 'Nordlys Faser.vst3' -type d | head -1)" "$O/"
for v in "$O"/*.vst3; do b="$(ls -d "$v"/Contents/MacOS/*)"; strip -x "$b"; codesign --force --deep -s - "$v"; codesign --verify --strict "$v"; lipo -archs "$b"; done
cp "$SRC/mac/README.txt" "$O/READ ME FIRST.txt"; mkdir "$O/Licenses"; cp "$SRC/../LICENSE" "$O/Licenses/GPLv3.txt"; cp juce/JUCE-LICENSE.md "$O/Licenses/JUCE.md"; cp build/klang/licenses/*.txt "$O/Licenses/"
rm -f Nordlys-Mac-1.0.zip; ditto -c -k --norsrc --keepParent Nordlys-Mac Nordlys-Mac-1.0.zip; ls -l Nordlys-Mac-1.0.zip
