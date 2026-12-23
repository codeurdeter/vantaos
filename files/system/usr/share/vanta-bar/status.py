import datetime, json, pathlib, re, subprocess

def cmd(*args):
    try: return subprocess.run(args,capture_output=True,text=True,timeout=1,check=True).stdout.strip()
    except (OSError,subprocess.SubprocessError): return ''
def read(p):
    try: return p.read_text().strip()
    except OSError: return '?'
base=pathlib.Path('/sys/class/power_supply')
bat=next(iter(base.glob('BAT*')),None)
vol=cmd('wpctl','get-volume','@DEFAULT_AUDIO_SINK@')
match=re.search(r'Volume:\s*([\d.]+)',vol)
brightness=cmd('brightnessctl','-m').split(',')
# The CPU package sensor; other zones can be fixed placeholder values.
zones=list(pathlib.Path('/sys/class/thermal').glob('thermal_zone*'))
zone=next((z for z in zones if read(z/'type')=='x86_pkg_temp'),zones[0] if zones else None)
temp=read(zone/'temp') if zone else ''
wifi=[l.rsplit(':',1)[0] for l in cmd('nmcli','-t','-f','NAME,TYPE','connection','show','--active').splitlines() if l.endswith((':802-11-wireless',':802-3-ethernet'))]
fan=next(iter(pathlib.Path('/sys/class/hwmon').glob('hwmon*/fan1_input')),None)
print(json.dumps(dict(temp=str(round(int(temp)/1000)) if temp.isdigit() else '',network=wifi[0] if wifi else '',fan=read(fan) if fan else '?',freq=read(pathlib.Path('/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq')),watts=read(bat/'power_now') if bat else '?',batteryStatus=read(bat/'status') if bat else '',profile=cmd('/usr/local/bin/vanta-power','get'),ip=cmd('tailscale','ip','-4'),ssh=cmd('systemctl','is-active','sshd'),drive=bool(cmd('findmnt','-n','--mountpoint',str(pathlib.Path.home()/'drive'))),battery=read(bat/'capacity')+'%' if bat else 'AC',volume=round(float(match[1])*100) if match else 0,muted='[MUTED]' in vol,brightness=int(brightness[3].rstrip('%')) if len(brightness)>3 and brightness[3].rstrip('%').isdigit() else 0, clock=datetime.datetime.now().strftime('%H:%M'))))
