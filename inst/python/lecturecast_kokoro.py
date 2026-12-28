# /// script
# requires-python = "==3.12.*"
# dependencies = [
#   "kokoro==0.9.4",
#   "soundfile==0.14.0",
#   # torch 2.16 removed torch.jit.script, which curated-transformers 0.1.1 calls.
#   "torch<2.16",
#   # misaki installs this with pip while running unless it is already here.
#   "en-core-web-sm @ https://github.com/explosion/spacy-models/releases/download/en_core_web_sm-3.8.0/en_core_web_sm-3.8.0-py3-none-any.whl",
# ]
# ///
#
# Every package under these is fixed in lecturecast_kokoro.py.lock beside this
# file. To change versions, run project/update-kokoro-lock.sh, which keeps a new
# lock only if Kokoro still voices text.
#
# Kokoro voice runner for lecturecast. Loads Kokoro once, then answers one
# JSON request per stdin line with one JSON reply per stdout line:
#   request: {"text": str, "voice": str, "speed": number, "out": "<path>.wav"}
#   reply:   {"ok": true, "seconds": number, "words": [{"text", "start", "end"}]}
#            or {"ok": false, "error": str}
# The first line written is {"ready": true, "version": str}, or
# {"ready": false, "error": str} when a package is missing or will not load.
import functools
import json
import os
import sys
import tempfile
import importlib.metadata

# Replies go to the real stdout; everything else that prints (libraries,
# model downloads, pip run by misaki) is sent to stderr so it cannot be
# mistaken for a reply.
_replies = os.fdopen(os.dup(1), "w")
os.dup2(2, 1)
sys.stdout = sys.stderr


def say(obj):
    _replies.write(json.dumps(obj) + "\n")
    _replies.flush()


# The voice model's revision on Hugging Face, so the model cannot change either.
REPO = "hexgrad/Kokoro-82M"
REVISION = "f3ff3571791e39611d31c381e3a41a3af07b4987"


# espeak, which pronounces words Kokoro does not know, cannot open its data
# folder at a path of about 160 characters or more and ends the process. uv's
# cache can sit that deep, so give espeak a short link to the folder instead.
ESPEAK_PATH_MAX = 140


def shorten_espeak_path():
    import espeakng_loader
    from phonemizer.backend.espeak.wrapper import EspeakWrapper

    data = espeakng_loader.get_data_path()
    if len(os.fsencode(data)) <= ESPEAK_PATH_MAX:
        return
    for base in (tempfile.gettempdir(), "/tmp"):
        if len(os.fsencode(base)) > ESPEAK_PATH_MAX - 40:
            continue
        try:
            link = os.path.join(tempfile.mkdtemp(prefix="espeak-", dir=base), os.path.basename(data))
            os.symlink(data, link)
        except OSError:
            continue
        # The wrapper would resolve the link back to the long path.
        EspeakWrapper.data_path = property(lambda self: link)
        return
    raise RuntimeError("the path to espeak's data is too long (" + data + "); set UV_CACHE_DIR to a shorter folder")


def main():
    try:
        shorten_espeak_path()
        import numpy as np
        import soundfile as sf
        import kokoro.model
        import kokoro.pipeline
        from kokoro import KPipeline
    except Exception as e:
        say({"ready": False, "error": (type(e).__name__ + ": " + str(e)).replace("\n", " ")})
        return
    # Kokoro has no revision setting, so fix it in the download call it uses.
    for mod in (kokoro.model, kokoro.pipeline):
        mod.hf_hub_download = functools.partial(mod.hf_hub_download, revision=REVISION)

    rate = 24000
    pipes = {}
    say({"ready": True, "version": importlib.metadata.version("kokoro")})
    for line in sys.stdin:
        if not line.strip():
            continue
        try:
            req = json.loads(line)
            voice = req["voice"]
            lang = voice[0]
            if lang not in pipes:
                pipes[lang] = KPipeline(lang_code=lang, repo_id=REPO)
            try:
                results = list(pipes[lang](req["text"], voice=voice, speed=float(req.get("speed", 1))))
            except Exception as e:
                raise RuntimeError("voice " + voice + ": " + str(e)) from e
            chunks, words, offset = [], [], 0.0
            for r in results:
                if r.audio is None:
                    continue
                a = r.audio.numpy() if hasattr(r.audio, "numpy") else np.asarray(r.audio)
                for t in r.tokens or []:
                    if t.start_ts is None or t.end_ts is None:
                        continue
                    if not any(c.isalnum() for c in t.text):
                        continue
                    words.append({"text": t.text, "start": offset + t.start_ts, "end": offset + t.end_ts})
                chunks.append(a)
                offset += len(a) / rate
            if not chunks:
                say({"ok": False, "error": "Kokoro returned no audio."})
                continue
            sf.write(req["out"], np.concatenate(chunks), rate)
            say({"ok": True, "seconds": offset, "words": words})
        except Exception as e:
            say({"ok": False, "error": str(e).replace("\n", " ")})


if __name__ == "__main__":
    main()
