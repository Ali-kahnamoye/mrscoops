
from PIL import Image
im = Image.open(r"G:\mrscoops\out\screens\01b_settings.png").convert("RGB")
print(im.size)
im.resize((640, 360)).save(r"C:\ProgramData\hermes\tmp\scoops_shots\settings_menu.jpg", quality=90)
