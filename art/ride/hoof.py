"""Generate the original dirt impact used by the Murg hoof-contact event."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUTPUT = Path(__file__).resolve().parents[2] / "godot/ride/assets/copita.wav"


def main():
    randomizer = random.Random(612)
    low_pass = 0.0
    data = bytearray()
    for i in range(round(0.135 * RATE)):
        time = i / RATE
        noise = randomizer.uniform(-1, 1)
        low_pass += .31 * (noise - low_pass)
        attack = min(1.0, time * 1500)
        impact = .67 * math.sin(math.tau * (117 * time - 240 * time * time))
        grit = .55 * low_pass * math.exp(-57 * time)
        sample = attack * (impact * math.exp(-75 * time) + grit)
        data.extend(struct.pack("<h", round(sample * 24500)))
    with wave.open(str(OUTPUT), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(data)


if __name__ == "__main__":
    main()
