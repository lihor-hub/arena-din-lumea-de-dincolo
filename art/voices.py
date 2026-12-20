"""Build the offline Romanian dialogue bank. See godot/README.md for the model and commands."""
import argparse
import hashlib
import io
import json
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import onnxruntime as ort
import parselmouth as pm
from piper_tts import PiperVoice, SynthesisConfig
from piper_tts.config import PiperConfig
import soundfile as sf

# Vocal tract scale, median pitch in Hz, pitch range, pace (duration multiplier).
CAST = {
    '': (1.00, 127, 1.00, 1.00),
    'Vânătorul Petru': (.96, 116, 1.16, .97),
    'Fârtatul': (.94, 103, .85, 1.12),
    'Nefârtatul': (.85, 92, 1.13, 1.07),
    'Ileana Ielelor': (1.19, 215, 1.17, 1.06),
    'Mărioara': (1.29, 249, 1.26, .91),
    'Mihai': (1.25, 229, 1.20, 1.04),
    'Petru, tăietorul': (.86, 93, .93, 1.12),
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
    'Grigore, grăjdarul': (.95, 108, .92, 1.05),
    'Logofătul conacului': (.96, 123, .82, 1.04),
    'Dochia, țesătoarea': (1.16, 196, 1.13, 1.02),
    'Sima, negustorul': (1.02, 141, 1.18, .93),
    'Oprea, străjerul': (.93, 111, .88, .98),
    'Sanda': (1.15, 183, 1.03, 1.03),
    'Sânziana': (1.30, 238, 1.30, .98),
    'Jupâneasa Stanca': (1.16, 193, .84, 1.08),
    'Iana, de la bolniță': (1.10, 178, .95, .96),
    'Banul Stroe': (.89, 107, .93, 1.06),
    'Dascălul Sava': (.97, 122, .76, 1.15),
    'Pavel, omul vămii': (.92, 102, 1.04, .98),
    'Nae, temnicerul': (.94, 112, 1.04, 1.01),
    'Vochița': (1.16, 202, .92, 1.13),
    'Anica, brutăreasa': (1.19, 214, 1.25, .92),
    'Ilie, cizmarul': (.97, 115, .83, 1.13),
    'Marin, băiatul de poartă': (1.10, 167, 1.24, .93),
    'Femeia cu fusul': (1.09, 169, .80, 1.10),
    'Iovan': (.87, 100, .98, 1.05),
    'Achim': (1.00, 127, 1.09, 1.09),
    'Oana din stuf': (1.14, 186, .87, 1.09),
    'Rada, păstrătoarea răbojurilor': (1.15, 207, .89, .98),
    'Șerban, turnătorul': (.89, 106, 1.07, .97),
    'Lina de la stăvilar': (1.19, 220, 1.04, .92),
    'Tudora, luntrașa': (1.09, 168, 1.17, 1.04),
    'Sandu, păzitorul convoiului': (.91, 109, 1.08, .95),
    'Maica de Aramă': (1.06, 158, .77, 1.15),
    'Dobra': (1.06, 162, 1.14, 1.01),
    'Ruxandra': (1.22, 222, 1.27, .92),
    'Nistor': (.88, 102, .97, 1.02),
    'Gavril': (1.02, 142, 1.20, .95),
    'Paznicul din cioburi': (.87, 92, .76, 1.17),
    'Straja din uliță': (.89, 107, .90, 1.08),
    'Lazăr': (.90, 101, .84, 1.09),
    'Șoimu': (1.10, 152, 1.27, .93),
    'Toma': (.91, 115, .78, 1.10),
    'Smaranda': (1.10, 176, .83, 1.14),
    'Floarea': (1.08, 171, 1.05, 1.11),
    'Tecla': (1.11, 198, 1.12, .98),
    'Veta': (1.14, 191, .93, 1.06),
    'Sima': (1.06, 137, 1.18, .98),
    'Clopotarul': (.91, 98, .88, 1.11),
}
ROLES = json.loads((Path(__file__).resolve().parents[1] / 'godot/sounds/voice-roles.json').read_text(encoding='utf8'))
RENDER_VERSION = 2  # Bump when changing synthesis, processing or the wire format.
SHARD_LIMIT = 12 * 1024 * 1024


def profile(speaker):
    return ROLES.get(speaker, speaker)


def clip_key(role, words):
    return hashlib.sha256(f'{role}\x1f{words}'.encode('utf8')).hexdigest()


def render(voice, speaker, words):
    tract, pitch, span, pace = CAST[speaker]
    cfg = SynthesisConfig(noise_scale=.5, noise_w_scale=.333, length_scale=pace)
    # Keep eSpeak punctuation but don't restart the model and peak-normalize
    # independently at every sentence boundary in one displayed line.
    sentences = [''.join(chunk) for chunk in voice.phonemize(words) if chunk]
    audio = voice.phoneme_ids_to_audio(voice.phonemes_to_ids(list(' '.join(sentences))), cfg)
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
    # One wire rate keeps the offline Web package small and consistent.
    wire_rate = 16000
    audio = pm.Sound(audio, rate).resample(wire_rate).values[0]
    buf = io.BytesIO()
    sf.write(buf, audio, wire_rate, format='OGG', subtype='VORBIS', compression_level=.98)
    return buf.getvalue(), envelope


def init_voice(model):
    global voice
    config = PiperConfig.from_dict(json.loads(Path(str(model) + '.json').read_text(encoding='utf8')))
    options = ort.SessionOptions()
    options.intra_op_num_threads = 1
    options.inter_op_num_threads = 1
    voice = PiperVoice(ort.InferenceSession(str(model), options, providers=['CPUExecutionProvider']), config)


def render_line(pair):
    return render(voice, *pair)


def shard_path(path, shard):
    return path if shard == 0 else path.with_name(f'{path.stem}-{shard}{path.suffix}')


def read_bank(path):
    with path.open('rb') as f:
        header = json.loads(f.readline())
        blobs = {0: f.read()}
    for key, (offset, length, mouth, shard) in header['clips'].items():
        if shard not in blobs:
            with shard_path(path, shard).open('rb') as f:
                if f.readline() != (header['id'] + '\n').encode():
                    raise ValueError(f'Mixed voice bank: {path}, shard {shard}')
                blobs[shard] = f.read()
        audio = blobs[shard][offset:offset+length]
        if offset < 0 or len(audio) != length or not audio.startswith(b'OggS'):
            raise ValueError(f'Bad voice bank entry: {path}, {key}')
        yield key, (audio, mouth)


def index_lines(pairs):
    lines = {}
    for speaker, words in pairs:
        role = profile(speaker)
        if role not in CAST:
            raise ValueError(f'Missing profile: {speaker}')
        key = clip_key(role, words)
        pair = (role, words)
        if lines.setdefault(key, pair) != pair:
            raise ValueError(f'Clip key collision: {pair!r}')
    return lines


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('model', type=Path)
    cli.add_argument('lines', type=Path)
    cli.add_argument('--output', type=Path, default=Path(__file__).resolve().parents[1] / 'godot/sounds/ro.bank')
    cli.add_argument('--reuse', type=Path, help='reuse v2 clips with the same identity, text and synthesis recipe')
    cli.add_argument('--jobs', type=int, default=1)
    args = cli.parse_args()
    lines = index_lines(json.loads(args.lines.read_text(encoding='utf8')))
    recipe = [RENDER_VERSION, *[hashlib.sha256(p.read_bytes()).hexdigest()
                               for p in (args.model, Path(str(args.model) + '.json'))]]
    profiles = {role: list(spec) for role, spec in CAST.items()}
    reuse = {}
    if args.reuse:
        with args.reuse.open('rb') as f:
            old = json.loads(f.readline())
        if old.get('format') != 2:
            raise ValueError('Legacy voice bank has no identity or recipe metadata; omit --reuse')
        if old['recipe'] == recipe:
            reuse = {key: pair for key, pair in read_bank(args.reuse)
                     if key in lines and old['profiles'].get(lines[key][0]) == profiles[lines[key][0]]}
    index = {}
    clips = [bytearray()]
    with ProcessPoolExecutor(args.jobs, initializer=init_voice, initargs=(args.model,)) as pool:
        generated = pool.map(render_line, (pair for key, pair in lines.items() if key not in reuse))
        for i, (key, (speaker, _)) in enumerate(lines.items(), 1):
            clip, mouth = reuse[key] if key in reuse else next(generated)
            if len(clips[-1])+len(clip)>SHARD_LIMIT:
                clips.append(bytearray())
            index[key] = [len(clips[-1]), len(clip), mouth, len(clips)-1]
            clips[-1].extend(clip)
            print(i, speaker, len(mouth)/25, 'reused' if key in reuse else 'rendered', flush=True)
    header = {'format': 2, 'recipe': recipe, 'profiles': profiles, 'clips': index}
    generation = hashlib.sha256(json.dumps(header, sort_keys=True).encode())
    for blob in clips:
        generation.update(hashlib.sha256(blob).digest())
    header['id'] = generation.hexdigest()
    for part in range(1,len(clips)):
        shard_path(args.output, part).write_bytes((header['id'] + '\n').encode() + clips[part])
    args.output.write_bytes(json.dumps(header, separators=(',', ':')).encode() + b'\n' + clips[0])


if __name__ == '__main__':
    main()
