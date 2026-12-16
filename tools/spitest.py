# Write test patterns to each spidev (TX only; no device needed). Usage: spitest.py
import os, time, glob
for d in sorted(glob.glob("/dev/spidev*")):
    f = os.open(d, os.O_RDWR)
    for n in (16, 4096):
        t = time.time(); os.write(f, (bytes(range(256)) * 16)[:n])
        print(d, n, "bytes ok", round((time.time() - t) * 1000, 1), "ms")
    os.close(f)
