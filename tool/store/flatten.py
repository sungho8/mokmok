"""App Store는 투명 채널이 있는 그림을 받지 않는다. out/의 그림에서 투명 채널을 뺀다. (Pillow 필요)"""
from pathlib import Path
from PIL import Image

for f in Path(__file__).with_name("out").rglob("*.png"):
    Image.open(f).convert("RGB").save(f)
