"""Exercise the real CPU OCR and speech models with a synthetic page."""

from tempfile import TemporaryDirectory
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from reader.ocr import load_ocr
from reader.tts import initialize_pipeline, synthesize_pages


def main() -> None:
    page = Image.new("RGB", (1400, 550), "white")
    draw = ImageDraw.Draw(page)
    draw.multiline_text(
        (75, 100),
        "The moon reflects light from the sun.\n"
        "We can see the moon in the night sky.",
        fill="black",
        font=ImageFont.load_default(size=60),
        spacing=35,
    )
    result = load_ocr().extract(np.asarray(page))
    assert "moon" in result["text"].lower(), result
    initialize_pipeline()
    with TemporaryDirectory() as directory:
        recording = synthesize_pages([result["text"]], directory)
        with wave.open(str(recording), "rb") as audio:
            assert audio.getframerate() == 24_000
            assert audio.getnframes() >= audio.getframerate()
    print("CPU OCR-to-audio smoke test passed")


if __name__ == "__main__":
    main()
