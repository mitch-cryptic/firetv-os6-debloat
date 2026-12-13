"""Read measure.sh output. Count one fresh focus pair per press, never past log history."""
import re
import statistics
import sys
from datetime import datetime

def millis(ts):
    t = datetime.strptime(ts, '%H:%M:%S.%f')
    return ((t.hour * 60 + t.minute) * 60 + t.second) * 1000 + t.microsecond // 1000

def elapsed(start, end):
    return (end - start) % 86400000

def report(log):
    samples = []
    seen = set()
    for group in re.split(r'(?m)^Press ', log)[1:]:
        label, _, events = group.partition('\n')
        number, stamp = label.strip().split()
        start = millis(stamp + '.000')
        amazon = None
        drawn = False
        for line in events.splitlines():
            if line in seen or not re.match(r'^\d\d-\d\d \d\d:\d\d:\d\d\.\d\d\d ', line):
                continue
            seen.add(line)
            t = millis(line.split()[1])
            if elapsed(start, t) > 12000:
                continue
            if 'com.amazon.tv.launcher/.ui.HomeActivity_vNext,' in line:
                if 'am_focused_activity' in line:
                    amazon, drawn = t, False
                elif 'am_activity_launch_time' in line and amazon is not None:
                    drawn = True
            if (amazon is not None and 'am_focused_activity' in line
                    and 'tv.dumbtv.' in line and '/.Home,moveTaskToFront' in line):
                gap = elapsed(amazon, t)
                print(f'Press {number}   {gap} ms   Amazon launch event before return = {drawn}')
                samples.append(gap)
                break
    if len(samples) != 5:
        raise SystemExit(f'Incomplete run ({len(samples)} pairs). Check raw log.')
    print(f'Median {statistics.median(samples)} ms, range {min(samples)}–{max(samples)} ms')

if __name__ == '__main__':
    report(sys.stdin.read())
