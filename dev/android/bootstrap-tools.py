#!/usr/bin/env python3
"""Download Google's stable Linux command-line tools using its SDK catalog."""
import hashlib, os, pathlib, re, shutil, tempfile, urllib.request, xml.etree.ElementTree as ET, zipfile

BASE = "https://dl.google.com/android/repository/"
def tag(el): return el.tag.split("}")[-1]
def child(el,name): return next((x for x in el if tag(x)==name),None)
def text(el,name): return (child(el,name).text or "").strip() if child(el,name) is not None else ""
def main():
    home=pathlib.Path(os.environ.get("ANDROID_HOME",pathlib.Path.home()/".local/share/android/sdk"))
    target=home/"cmdline-tools/latest"
    if (target/"bin/sdkmanager").is_file(): return
    if target.exists(): raise SystemExit("Existing incomplete SDK tools; move them aside manually.")
    with urllib.request.urlopen(BASE+"repository2-1.xml",timeout=60) as response:
        root=ET.fromstring(response.read())
    candidates=[]
    for p in root.iter():
        if tag(p)!="remotePackage" or p.get("path")!="cmdline-tools;latest": continue
        channel=child(p,"channelRef")
        if channel is not None and channel.get("ref")!="channel-0": continue
        for archive in p.iter():
            if tag(archive)!="archive" or text(archive,"host-os")!="linux": continue
            complete=child(archive,"complete")
            if complete is None: continue
            name=text(complete,"url"); checksum=child(complete,"checksum")
            if not re.fullmatch(r"commandlinetools-linux-\d+_latest\.zip",name) or checksum is None: continue
            digest=(checksum.text or "").strip().lower()
            algorithm=checksum.get("type") or {40:"sha1",64:"sha256"}.get(len(digest))
            if algorithm not in ("sha1","sha256"): continue
            candidates.append((name,algorithm,digest))
    if len(candidates)!=1: raise SystemExit("Cannot identify a unique stable archive in Google's catalog.")
    name,algorithm,digest=candidates[0]
    target.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as temp:
        temp=pathlib.Path(temp); archive=temp/name
        print("Downloading",name,flush=True)
        with urllib.request.urlopen(BASE+name,timeout=120) as r, archive.open("wb") as f: shutil.copyfileobj(r,f)
        h=hashlib.new(algorithm)
        with archive.open("rb") as f:
            for chunk in iter(lambda:f.read(1024*1024),b""): h.update(chunk)
        if h.hexdigest()!=digest: raise SystemExit("Google SDK catalog checksum mismatch.")
        with zipfile.ZipFile(archive) as z:
            for member in z.infolist():
                p=pathlib.PurePosixPath(member.filename)
                if p.is_absolute() or ".." in p.parts: raise SystemExit("Unsafe ZIP")
            z.extractall(temp)
        tools=temp/"cmdline-tools"
        if not (tools/"bin/sdkmanager").is_file(): raise SystemExit("Unexpected SDK archive")
        for p in (tools/"bin").iterdir():
            if p.is_file(): p.chmod(0o755)
        tools.rename(target)
    print("Installed",target)
if __name__=="__main__": main()
