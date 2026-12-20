"""Check every packaged waveform against its generated envelope and cast profile.

Run: python art/test_voices.py /path/to/manifest.json [godot/sounds/ro.bank]
"""
import io
import json
from pathlib import Path
import sys

import numpy as np
import parselmouth as pm
import soundfile as sf

from voices import CAST, clip_key, index_lines, read_bank


def main(manifest, bank):
    lines = index_lines(json.loads(manifest.read_text(encoding='utf8')))
    expected = index_lines([('Ana', 'Bine.'), ('Păstorița Ana', 'Bine.'), ('Ilinca', 'Bine.')])
    assert len(expected) == 2 and clip_key('Ilinca', 'Bine.') in expected
    assert len(index_lines([('Clopotarul', 'Da.'), ('Bătrânul clopotar', 'Da.')])) == 2
    seen = set()
    weak_pitch_tracks = 0
    max_span = 0
    for key, (clip, mouth) in read_bank(bank):
        role, words = lines[key]
        label = f'{role}: {words[:60]}'
        audio, rate = sf.read(io.BytesIO(clip))
        assert rate == 16000 and audio.ndim == 1 and np.isfinite(audio).all(), label
        assert np.max(np.abs(audio)) > .01, label
        step = rate // 25
        windows = np.pad(audio, (0, -len(audio) % step)).reshape(-1, step)
        energies = np.minimum(9, np.sqrt(np.mean(windows ** 2, axis=1)) * 40)
        expected = np.fromiter(mouth, dtype=int)
        assert abs(len(energies) - len(expected)) <= 1, label
        n = min(len(energies), len(expected))
        # The envelope was made before Vorbis compression; allow quantization and resampling.
        assert np.mean(np.abs(energies[:n] - expected[:n])) < 1.5, label
        pitch = pm.Sound(audio, rate).to_pitch_ac(time_step=.015, pitch_floor=60,
                                                 pitch_ceiling=500).selected_array['frequency']
        voiced = pitch[pitch > 0]
        if len(voiced) >= 25:
            target = CAST[role][1]
            assert abs(12 * np.log2(np.median(voiced) / target)) < 3, label
            # Compare sustained half-line centers, not phoneme-scale changes/intonation.
            halves = [p[p > 0] for p in np.array_split(pitch, 2)]
            if min(map(len, halves)) >= 15:
                span = abs(12 * np.log2(np.median(halves[0]) / np.median(halves[1])))
                assert span < 6, (label, span)
                max_span = max(max_span, span)
        else:
            weak_pitch_tracks += 1
        seen.add(key)
    assert seen == lines.keys(), 'manifest/bank mismatch'
    print(f'{len(seen)} mono Oggs decoded; maximum sustained half-line shift {max_span:.2f} st; '
          f'{weak_pitch_tracks} had insufficient pitch support')


if __name__ == '__main__':
    main(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else
         Path(__file__).resolve().parents[1] / 'godot/sounds/ro.bank')
