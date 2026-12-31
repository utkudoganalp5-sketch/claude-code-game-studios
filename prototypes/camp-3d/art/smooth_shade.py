"""Doubles the baked shade pictures so that shadow edges on the sand are smooth. Run after baking: python art/smooth_shade.py models/*_shade.png"""
import sys
from PIL import Image, ImageFilter
for f in sys.argv[1:]:
    im = Image.open(f).convert("RGB")
    if im.width < 2048: im.resize((im.width * 2, im.height * 2), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.0)).save(f)
