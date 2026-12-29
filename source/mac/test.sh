#!/bin/bash
# Loads the finished plugins like a music program does, on both processor types
W="$1"; O="$2"; HERE="$(cd "$(dirname "$0")" && pwd)"; cd "$O"; F=0
cp "$HERE/test.mm" "$W/build/sampler/"; (cd "$W/build/sampler" && clang++ -std=gnu++17 -mmacosx-version-min=10.15 -w test.mm Mac.mm -framework Cocoa -o /tmp/mactest) && (perl -e 'alarm 90; exec @ARGV' /tmp/mactest || echo "FAIL mac parts")
[ -f "$W/Nordlys-Mac-1.0.zip" ] || exit 1
rm -rf "$HOME/Library/Audio/Plug-Ins/VST3"/Nordlys*; mkdir -p "$HOME/Library/Audio/Plug-Ins/VST3" /tmp/z; ditto -x -k "$W/Nordlys-Mac-1.0.zip" /tmp/z; cp -R /tmp/z/Nordlys-Mac/*.vst3 "$HOME/Library/Audio/Plug-Ins/VST3/"
# test tones in place of the sample pack
python3 - "$W/build/sampler/Eminent.inc" <<'P'
import sys,re,os,wave,struct,math,shutil
d=os.path.expanduser('~/Music/Nordlys Sampler/Samples/'); t='/tmp/tone.wav'; n=44100
one=b''.join(struct.pack('<hh',*[int(12000*math.sin(2*math.pi*220*i/n))]*2) for i in range(n))
w=wave.open(t,'wb'); w.setparams((2,2,n,0,'NONE','')); w.writeframes(one*25); w.close()
for f in re.findall(r'\{"([^"]+)"',open(sys.argv[1]).read()): os.makedirs(os.path.dirname(d+f),exist_ok=True); shutil.copy(t,d+f)
P
curl -sL -o /tmp/pv.zip https://github.com/Tracktion/pluginval/releases/latest/download/pluginval_macOS.zip && ditto -x -k /tmp/pv.zip /tmp/pv
PV=/tmp/pv/pluginval.app/Contents/MacOS/pluginval; VH="$(find "$W/juce/b" -path '*verthost.app/Contents/MacOS/verthost' | head -1)"
AR="x86_64"; [ "$(uname -m)" = arm64 ] && AR="arm64 x86_64"
for a in $AR; do for p in Sampler Klang Ekko Faser; do V="$HOME/Library/Audio/Plug-Ins/VST3/Nordlys $p.vst3"
  if arch -$a $PV --strictness-level 8 --timeout-ms 300000 --validate "$V" > pluginval-$p-$a.log 2>&1; then echo "OK   pluginval $p $a"; else echo "FAIL pluginval $p $a"; F=1; fi
  arch -$a "$VH" "$V" "$O/host-$p-$a.txt" & H=$!; sleep 9; screencapture -x shot-$p-$a.png; for i in $(seq 60); do kill -0 $H 2>/dev/null || break; sleep 1; done; kill -9 $H 2>/dev/null; echo "== $p $a"; cat host-$p-$a.txt
done; done
find "$HOME/Music" -maxdepth 4 -not -name '*.wav' | head -30; ls "$HOME/Library/Logs/DiagnosticReports" 2>/dev/null
exit $F
