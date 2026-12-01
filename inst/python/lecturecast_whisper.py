# Whisper runner for lecturecast's audio check. Transcribes one WAV with
# mlx-whisper and writes the recognized words with their times as JSON:
#   python lecturecast_whisper.py <in.wav> <model repo or path> <out.json>
#   out.json: {"version": str, "words": [{"text", "start", "end"}]}
# The script is never passed as a prompt: the point is to hear what the
# voice actually said, not what it was meant to say.
import json
import sys
import importlib.metadata


def main():
    wav, model, out = sys.argv[1], sys.argv[2], sys.argv[3]
    import mlx_whisper

    res = mlx_whisper.transcribe(
        wav,
        path_or_hf_repo=model,
        word_timestamps=True,
        language="en",
        condition_on_previous_text=False,
        verbose=None,
    )
    words = []
    for seg in res.get("segments", []):
        for w in seg.get("words", []) or []:
            text = w.get("word", "").strip()
            if not text:
                continue
            words.append({"text": text, "start": float(w["start"]), "end": float(w["end"])})
    with open(out, "w", encoding="utf-8") as f:
        json.dump({"version": importlib.metadata.version("mlx-whisper"), "words": words}, f)


if __name__ == "__main__":
    main()
