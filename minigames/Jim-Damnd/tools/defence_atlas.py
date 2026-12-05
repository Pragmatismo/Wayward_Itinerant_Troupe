"""Print the six field kits from their shipped sprites, at the game's camera angle."""
from PIL import Image, ImageDraw, ImageFont
from asset_reference import ASSETS, ROOT, catalog, read_json
from campaign_atlas import fit, frame
from ramraid.defence_sets import SETS

W, H = 1776, 1332
INK = (42, 44, 43)
GOLD = (242, 198, 112)
PAPER = (244, 237, 216)
DARK = (35, 44, 49)
DEVICES = read_json(ASSETS / "heraldry.json")
RIBBONS = {"golden_apple": (144, 95, 50), "silver_horseshoe": (72, 112, 135)}
ROW = (
    ("Crown Tithe", "golden_apple"),
    ("Harebell Ford", "silver_horseshoe"),
    ("Briar March", "bronze_antler"),
    ("Iron Hollow", "iron_cog"),
    ("Ember Vale", "ember_brand"),
    ("Blackthorn Pass", "sable_rose"),
)


def font(size, family="book"):
    return ImageFont.truetype(str(ASSETS/"fonts"/(family+".ttf")),size)


def sheet():
    page=Image.new("RGB",(W,H),PAPER)
    d=ImageDraw.Draw(page)
    d.rectangle((0,0,W,150),fill=DARK)
    d.rectangle((48,31,54,118),fill=GOLD)
    d.text((78,24),"Jim Damnd’s Battering Ram 2",font=font(23),fill=GOLD)
    d.text((76,56),"Valley defences",font=font(55,"serif"),fill=(249,239,209))
    d.text((W-56,88),"30 voxel models  /  6 regional kits",font=font(20,"mono"),fill=(207,218,203),anchor="rm")
    left, width = 263, (W-310)//5
    titles=("Charging unit","Ranged unit","Armed trap","Lookout","Mantlet")
    for j,name in enumerate(titles):
        d.text((left+width*(j+.5),178),name,font=font(24,"serif"),fill=INK,anchor="mm")
    for row,((theme,ids),(name,medal)) in enumerate(zip(SETS.items(),ROW)):
        y=200+row*181
        band=RIBBONS[medal] if medal in RIBBONS else tuple(DEVICES[medal]["ribbon"])
        pale=tuple(round(.91*v+.09*b) for v,b in zip(PAPER,band))
        d.rectangle((44,y,W-46,y+177),fill=pale)
        d.rectangle((44,y,50,y+177),fill=band)
        d.line((44,y,W-46,y),fill=(188,174,147),width=1)
        # Use the same house devices as the keep's medal cabinet.
        cx,cy=155,y+70
        d.polygon([(cx-26,cy-33),(cx+26,cy-33),(cx+26,cy+2),(cx,cy+28),(cx-26,cy+2)],fill=band,outline=INK,width=2)
        badge=fit(frame(medal,"i0.0")[0],49,50,4)
        page.paste(badge,(cx-badge.width//2,cy-3-badge.height//2),badge)
        d.text((cx,y+128),name,font=font(22,"serif"),fill=INK,anchor="mm")
        for col,key in enumerate(ids):
            x=round(left+(col+.5)*width)
            # A three-quarter angle keeps both the hand weapon and the face exposed.
            direction=3 if col<2 else 0
            pose=3 if col==0 else 1 if catalog[key].get("cycle_hz") else 0
            art,_,_=frame(key,f"i{pose}.{direction}")
            force=2.45 if col<2 else 1.65
            img=fit(art,215,125 if col==3 else 108,force)
            base=y+131
            d.ellipse((x-img.width*.36,base-6,x+img.width*.38,base+1),fill=tuple(round(v*.85) for v in pale))
            page.paste(img,(x-img.width//2,base-img.height),img)
            d.text((x,y+151),catalog[key]["name"],font=font(20),fill=INK,anchor="mm")
    d.text((48,H-25),"Troops enlarged for identification.",font=font(15,"mono"),fill=(94,91,80))
    return page


if __name__=="__main__":
    sheet().save(ROOT/"VALLEY-DEFENCES.png",optimize=True)
