# Open-source character voice credits

Character dialogue in this project is generated with **Kokoro-82M** using its
American English preset voices. The Kokoro model and inference package are
distributed under the Apache License 2.0.

| Character | Voice preset | Accent |
|---|---|---|
| Maya | af_bella | American English, female |
| Brad | am_fenrir | American English, male |
| Daniel (stranger_1) | am_michael | American English, male |
| Marcus (inmate_01) | am_onyx | American English, male |
| Tunde (inmate_02) | am_eric | American English, male |
| Andre (inmate_03) | am_adam | American English, male |
| Kelvin (inmate_04) | am_liam | American English, male |
| Officer James (attendant_prison) | am_echo | American English, male |

Model: https://huggingface.co/hexgrad/Kokoro-82M
Inference code: https://github.com/hexgrad/kokoro
License: https://www.apache.org/licenses/LICENSE-2.0

The generated WAV files are stored in `audio/voices/<character_id>/greeting.wav`.
