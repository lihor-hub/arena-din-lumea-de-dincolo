"""Build the offline Romanian dialogue bank. See godot/README.md for the model and commands."""
import argparse
import hashlib
import io
import json
from pathlib import Path

import numpy as np
import parselmouth as pm
from piper_tts import PiperVoice, SynthesisConfig
import soundfile as sf

# Vocal tract scale, median pitch in Hz, pitch range, pace (duration multiplier).
CAST = {
    '': (1.00, 127, 1.00, 1.00),
    'Vânătorul Petru': (.96, 116, 1.16, .97),
    'Fârtatul': (.94, 103, .85, 1.12),
    'Nefârtatul': (.85, 92, 1.13, 1.07),
    'Ileana Ielelor': (1.19, 215, 1.17, 1.06),
    'Mărioara': (1.29, 249, 1.26, .91),
    'Fierarul Manea': (.91, 104, .94, .94),
    'Judele Toader': (.95, 113, .84, 1.09),
    'Bătrânul clopotar': (.94, 99, .80, 1.13),
    'Zmeul cel Tânăr': (.84, 89, 1.14, 1.01),
    'Luca': (1.08, 158, 1.15, .93),
    'Strigoiul': (.89, 96, .72, 1.09),
    'Boierul Radu': (.98, 120, .82, 1.03),
    'Voievodul Mircea': (.90, 109, 1.04, 1.06),
    'Muma Pădurii': (1.05, 165, 1.27, 1.12),
    'Ilinca': (1.18, 211, 1.09, .98),
    'Zgripțuroaica': (1.13, 184, 1.38, .92),
    'Zmeul cel Bătrân': (.79, 81, .83, 1.15),
    'Glasul Apei Umbrelor': (1.20, 198, .76, 1.12),
    'Morărița Safta': (1.12, 179, 1.07, .96),
    'Ionuț, ucenicul morii': (1.06, 144, 1.22, .89),
    'Vraciul Neagu': (.97, 105, .78, 1.15),
    'Grăjdarul conacului': (1.02, 130, 1.14, .92),
    'Păstorița Ana': (1.21, 223, 1.18, .94),
    'Vătaful Costea': (1.04, 118, 1.12, .95),
    'Străjerul Dinu': (.93, 117, 1.09, .93),
    'Ciobănița Stana': (1.10, 174, 1.14, 1.02),
    'Pustnicul Onufrie': (.88, 98, .83, 1.16),
    'Stareța Irina': (1.13, 188, .88, 1.09),
    'Grigore, grămăticul': (1.07, 138, .97, .97),
    'Logofătul conacului': (.96, 123, .82, 1.04),
    'Dochia, țesătoarea': (1.16, 196, 1.13, 1.02),
    'Sima, negustorul': (1.02, 141, 1.18, .93),
    'Oprea, străjerul': (.93, 111, .88, .98),
}


def render(voice, speaker, words):
    tract, pitch, span, pace = CAST[speaker]
    cfg = SynthesisConfig(noise_scale=.5, noise_w_scale=.333, length_scale=pace)
    audio = np.concatenate([c.audio_float_array for c in voice.synthesize(words, cfg)])
    rate = voice.config.sample_rate
    sound = pm.Sound(audio, rate)
    audio = pm.praat.call(sound, 'Change gender', 70, 350, tract, pitch, span, 1).values[0]
    if speaker in ('Fârtatul', 'Nefârtatul', 'Ileana Ielelor', 'Strigoiul', 'Glasul Apei Umbrelor', 'Zmeul cel Bătrân'):
        delay = int(rate * .132)
        audio[delay:] += .22 * audio[:-delay]
    # Match perceived level across roles, then soft-limit consonant peaks.
    rms = np.sqrt(np.mean(audio**2))
    if not np.isfinite(rms) or rms < .0001:
        raise ValueError(words)
    audio = np.tanh(audio * (.15 / rms))
    # 25 mouth-opening samples per second, including pauses between sentences.
    step = rate // 25
    windows = np.pad(audio, (0, -len(audio) % step)).reshape(-1, step)
    mouth = np.clip(np.sqrt((windows**2).mean(axis=1)) * 40, 0, 9)
    envelope = ''.join(str(int(v)) for v in mouth)
    buf = io.BytesIO()
    sf.write(buf, audio, rate, format='OGG', subtype='VORBIS', compression_level=.76)
    return buf.getvalue(), envelope


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('model', type=Path)
    cli.add_argument('lines', type=Path)
    cli.add_argument('--output', type=Path, default=Path(__file__).resolve().parents[1] / 'godot/sounds/ro.bank')
    args = cli.parse_args()
    lines = json.loads(args.lines.read_text(encoding='utf8'))
    voice = PiperVoice.load(args.model)
    index = {}
    clips = bytearray()
    for i, (speaker, words) in enumerate(lines):
        if speaker == 'Luca, ucenicul':
            speaker = 'Luca'
        key = hashlib.sha256(words.encode()).hexdigest()
        if key in index:
            raise ValueError(f'Ambiguous subtitle: {words}')
        clip, mouth = render(voice, speaker, words)
        index[key] = [len(clips), len(clip), mouth]
        clips.extend(clip)
        print(i+1, speaker, len(mouth)/25, flush=True)
    header = json.dumps(index, separators=(',', ':')).encode() + b'\n'
    args.output.write_bytes(header + clips)


if __name__ == '__main__':
    main()
