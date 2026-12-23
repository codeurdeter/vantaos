#!/usr/bin/env python3
"""Select stable SDK catalog entries; prefer Google TV over generic Android TV."""
import re,sys
def select(text):
    paths={line.split("|")[0].strip() for line in text.splitlines() if "|" in line}
    def latest(pattern):
        matches=[p for p in paths if re.fullmatch(pattern,p)]
        return max(matches,key=lambda p:tuple(map(int,re.findall(r"\d+",p)))) if matches else None
    def preferred(patterns):
        return next((p for p in (latest(x) for x in patterns) if p),None)
    packages=["platform-tools","emulator"]
    for pattern in [r"platforms;android-\d+",r"build-tools;\d+\.\d+\.\d+",r"ndk;\d+\.\d+\.\d+",r"cmake;\d+\.\d+\.\d+"]:
        p=latest(pattern)
        if p: packages.append(p)
    for variants in [
        [r"google_apis_playstore",r"google_apis"],
        [r"google-tv",r"android-tv"],
        [r"android-wear",r"android-wear-playstore",r"android-wear-signed"],
        [r"android-automotive-playstore",r"android-automotive"]
    ]:
        p=preferred([rf"system-images;android-\d+;{v};x86_64" for v in variants])
        if p: packages.append(p)
        else: print("No stable image for "+"/".join(variants),file=sys.stderr)
    return packages
if __name__=="__main__":
    print("\n".join(select(open(sys.argv[1],encoding="utf-8").read())))
