#!/usr/bin/env python3
"""Builds Nordlys-Sampler-Samples-1.0.zip from the two original sample sets.

  build.py <url of MCPERSSO-310U.zip> <Eminent-310-Unique-Samples-1.0.zip> <out.zip>

Only the notes the sampler needs are fetched from the big set (HTTP range requests). If the server
cannot do that for such a big file, the whole file is downloaded instead."""
import http.client, io, os, shutil, subprocess, sys, tempfile, time, urllib.request, zipfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
UA = {"User-Agent": "nordlys-sampler-build (https://kwillu.github.io)"}

class Remote(io.RawIOBase):
    def __init__(self, url):
        r = urllib.request.urlopen(urllib.request.Request(url, headers={**UA, "Range": "bytes=0-0"}), timeout=60)
        if r.status != 206: raise OSError("The server does not support partial downloads")
        self.url, self.size, self.pos = r.geturl(), int(r.headers["Content-Range"].split("/")[1]), 0
        self.buf, self.at = b"", 0
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.pos
    def seek(self, o, w=0):
        self.pos = o if w == 0 else self.pos + o if w == 1 else self.size + o
        return self.pos
    def read(self, n=-1):
        if n < 0: n = self.size - self.pos
        n = min(n, self.size - self.pos)
        if n <= 0: return b""
        if not (self.at <= self.pos and self.pos + n <= self.at + len(self.buf)):
            end = min(self.size, self.pos + max(n, 4 << 20))
            for t in range(3):
                try:
                    q = urllib.request.Request(self.url, headers={**UA, "Range": f"bytes={self.pos}-{end-1}"})
                    self.buf = urllib.request.urlopen(q, timeout=120).read(); self.at = self.pos
                    if len(self.buf) == end - self.pos: break
                except (OSError, http.client.HTTPException) as e: print("retry", e, flush=True)
                time.sleep(3 * (t + 1))
            else: raise OSError("Download failed")
        s = self.pos - self.at; self.pos += n
        return self.buf[s:s + n]

def open_set(url, tmp):
    try: return zipfile.ZipFile(Remote(url))
    except (OSError, zipfile.BadZipFile) as e: print("Partial download does not work here:", e, "- fetching the whole file", flush=True)
    p = os.path.join(tmp, "set.zip")
    for t in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r, open(p, "wb") as f: shutil.copyfileobj(r, f, 1 << 20)
            print(os.path.getsize(p) // 10**6, "MB", flush=True); return zipfile.ZipFile(p)
        except (OSError, http.client.HTTPException, zipfile.BadZipFile) as e: print("retry", e, flush=True); time.sleep(20)
    raise SystemExit("Download failed")

def rate(p):
    return int(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "stream=sample_rate", "-of", "csv=p=0", p]).split()[0])

def convert(job):
    src, dst, cap = job
    r = min(rate(src), cap)
    subprocess.check_call(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", src, "-af", f"aresample={r}:filter_size=64:dither_method=triangular", "-c:a", "pcm_s16le", "-map_metadata", "-1", dst])
    os.remove(src)

def main(url, own, out):
    tmp = tempfile.mkdtemp(); top = "Nordlys Sampler Samples"; jobs = []
    for d in ("raw", "Eminent 310 Organ", "Eminent 310 Unique"): os.makedirs(os.path.join(tmp, d))
    names = dict(l.rstrip("\n").split("\t") for l in open(os.path.join(HERE, "names.tsv"), encoding="utf-8"))
    z = open_set(url, tmp); found = {}
    for i in z.infolist():
        b = i.filename.rsplit("/", 1)[-1]
        if b in names and i.file_size and (b not in found or i.header_offset < found[b].header_offset): found[b] = i
    missing = sorted(set(names) - set(found))
    if missing: raise SystemExit(f"{len(missing)} files are missing, for example {missing[:5]}")
    for n, (b, i) in enumerate(sorted(found.items(), key=lambda q: q[1].header_offset)):
        p = os.path.join(tmp, "raw", f"o{n}.wav")
        with open(p, "wb") as f: f.write(z.read(i))
        jobs.append((p, os.path.join(tmp, "Eminent 310 Organ", names[b]), 48000))
        if n % 40 == 0: print(n, "of", len(found), flush=True)
    n = 0
    with zipfile.ZipFile(own) as o:
        for i in o.infolist():
            b = i.filename.rsplit("/", 1)[-1]
            if b.startswith("Emament 310 Slina - ") and b.endswith(".wav"):
                p = os.path.join(tmp, "raw", f"u{n}.wav"); n += 1
                with open(p, "wb") as f: f.write(o.read(i))
                jobs.append((p, os.path.join(tmp, "Eminent 310 Unique", b), 10**9))  # loop points count samples: keep the rate
    if n != 44: raise SystemExit(f"Expected 44 string samples, got {n}")
    with ThreadPoolExecutor(os.cpu_count()) as ex: list(ex.map(convert, jobs))
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as w:
        w.write(os.path.join(HERE, "README.txt"), top + "/README.txt")
        for d in ("Eminent 310 Organ", "Eminent 310 Unique"):
            for f in sorted(os.listdir(os.path.join(tmp, d))): w.write(os.path.join(tmp, d, f), f"{top}/{d}/{f}")
    print("done", len(jobs), "samples,", os.path.getsize(out) // 10**6, "MB")

if __name__ == "__main__": main(*sys.argv[1:4])
