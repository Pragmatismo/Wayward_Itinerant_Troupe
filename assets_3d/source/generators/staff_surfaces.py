"""Generate original seamless textile and laminate images for the staff kit."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image

def generate(folder):
    folder.mkdir(parents=True, exist_ok=True)
    n = 512
    y, x = np.mgrid[:n,:n]
    s, t = x/n, y/n
    rng = np.random.default_rng(87)
    def rgb(hex_code):
        return np.array(list(bytes.fromhex(hex_code)))
    def surface(name, base, accents, pile=True):
        pixels = np.broadcast_to(rgb(base),(n,n,3)).astype(float).copy()
        for mask, colour in accents:
            pixels[mask] = rgb(colour)
        grain = rng.normal(0, 4 if pile else 1.6,(n,n))
        if pile:
            grain += 2.8*np.sin(x*np.pi/2)+2*np.cos(y*np.pi/3.999)
        pixels += grain[:,:,None]
        Image.fromarray(np.uint8(np.clip(pixels,0,255))).save(folder/(name+'.jpg'),quality=84)
    # Herringbone bands alternate warp direction every 125 mm.
    chevron=(t*8+np.abs((s*8)%2-1))%1
    surface('bedroom_weave','71877e',[(chevron<.45,'657c75'),(chevron<.09,'98a397')])
    # Axminster-inspired repeating stepped lozenges with a fine gold keyline.
    diamond=abs((s*2)%1-.5)+abs((t*4)%1-.5)
    surface('runner','344552',[(diamond<.34,'a57c53'),(diamond<.30,'814f43'),(diamond<.18,'465e62'),(diamond<.07,'d5b27c'),(diamond>.93,'b09773')])
    surface('breakroom_check','56665e',[((x%128)<32,'687568'),((y%128)<34,'778071'),(((x%128)<32)&((y%128)<34),'88907c'),((x%128)<5,'c2ac85'),((y%128)<5,'c2ac85')])
    stripes=np.sin(2*np.pi*(t*31+.23*np.sin(2*np.pi*s*2)+.09*np.sin(2*np.pi*(s*3+t*7))))
    surface('honey_veneer','a47954',[(stripes>.3,'ae8057'),(stripes>.86,'906e50')],False)
    surface('linen','c3c0ae',[((x%12)<2,'b2b2a6'),((y%10)<2,'d2cbbc')])
    surface('quilt','52787d',[(y%128<15,'779598'),(y%128<5,'d9c7a4'),(x%128<3,'66898a')])

if __name__=='__main__':
    generate(Path(sys.argv[1]))
