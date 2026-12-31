# crops, fills plank gaps, gives wares an ink edge and a soft shadow, writes ui/kit
import os
from PIL import Image,ImageFilter,ImageChops
import numpy as np
os.makedirs("ui/kit",exist_ok=True); O=lambda n:Image.open(f"ui/out/{n}.png").convert("RGBA")
def edge(im,r,col,a):
    A=im.getchannel("A"); m=A.filter(ImageFilter.MaxFilter(r)).filter(ImageFilter.GaussianBlur(.8)); b=Image.new("RGBA",im.size,col+(0,)); b.putalpha(m.point(lambda v:int(v*a))); b.alpha_composite(im); return b
def shadow(im,dx,dy,bl,a):
    b=Image.new("RGBA",im.size,(10,14,22,0)); m=ImageChops.offset(im.getchannel("A"),dx,dy).filter(ImageFilter.GaussianBlur(bl)); b.putalpha(m.point(lambda v:int(v*a))); b.alpha_composite(im); return b
for i in range(1,7):
    im=O(f"i{i}"); im=im.crop(im.getbbox()); s=212/max(im.size); im=im.resize((round(im.width*s),round(im.height*s)),Image.LANCZOS); c=Image.new("RGBA",(256,256)); c.alpha_composite(im,((256-im.width)//2,(252-im.height)//2)); shadow(edge(c,5,(26,30,38),.95),5,9,6,.45).save(f"ui/kit/i{i}.png")
b=O("board"); base=Image.new("RGBA",b.size); base.paste((24,20,20,255),(40,50,b.width-40,b.height-50)); base.alpha_composite(b); base.save("ui/kit/board.png")
for n in ("sail","sign","slot","slotB","button","close","coin","tag"): O(n).save(f"ui/kit/{n}.png")
