#!/usr/bin/env python3
"""Generate INFINITY CITY dialogue with the open-source Kokoro-82M TTS model.

Model/library: Kokoro-82M, Apache-2.0.
Voices: American English presets for the named cast and prison population.
"""
from pathlib import Path

import numpy as np
import soundfile as sf
from kokoro import KPipeline

ROOT = Path(__file__).resolve().parents[1]
OUTPUTS = {
    "maya": (
        "af_bella",
        "Hey, excuse me. Have you got a minute? I've misplaced a parcel near the eastern plaza. Could you help me look for it?",
    ),
    "brad": (
        "am_fenrir",
        "Franklin, good to see you. I've got a few things moving today. If you're free later, meet me downtown. We need to talk business.",
    ),
    "stranger_1": (
        "am_michael",
        "I lost my phone near the south footbridge. Can you find it before I have to leave?",
    ),
    "inmate_01": (
        "am_onyx",
        "First time in here? Keep your head down, learn the routine and stay out of other people's trouble.",
    ),
    "inmate_02": (
        "am_eric",
        "The yard is the only place we get fresh air. I am counting every day until I can go home.",
    ),
    "inmate_03": (
        "am_adam",
        "I used to run a small business outside. I am trying to make better decisions when I get released.",
    ),
    "inmate_04": (
        "am_liam",
        "Meals are served on schedule. If you miss the count, the officers send everyone back inside.",
    ),
    "attendant_prison": (
        "am_echo",
        "Keep to the marked areas. Inmates have scheduled yard time, meals and lock-up. Stay calm and follow instructions.",
    ),
}


def main() -> None:
    pipeline = KPipeline(lang_code="a")
    for character_id, (voice_id, line) in OUTPUTS.items():
        output_dir = ROOT / "audio" / "voices" / character_id
        output_dir.mkdir(parents=True, exist_ok=True)
        chunks = []
        for _graphemes, _phonemes, audio in pipeline(
            line, voice=voice_id, speed=0.96, split_pattern=r"\n+"
        ):
            chunks.append(np.asarray(audio, dtype=np.float32))
        if not chunks:
            raise RuntimeError(f"Kokoro returned no audio for {character_id}")
        waveform = np.concatenate(chunks)
        output_path = output_dir / "greeting.wav"
        sf.write(output_path, waveform, 24000, subtype="PCM_16")
        if output_path.stat().st_size < 12000:
            raise RuntimeError(f"Generated voice file is unexpectedly small: {output_path}")
        print(f"Generated {output_path.relative_to(ROOT)} ({output_path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
