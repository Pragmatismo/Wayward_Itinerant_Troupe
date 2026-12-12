extends RefCounted

const HEIGHTS={"Full":2.65,"Half":1.2,"Low":0.6}
const STYLES={
	"Unfinished":["b2ada3","8c8478",0], "Fair-faced concrete":["aaa9a0","827e75",0],
	"Running-bond brick":["a85c45","d6b59a",1], "Trellis wallpaper":["dfd3b0","798c76",2],
	"Sage dado":["e6dfc8","849e90",3], "Marina stripe":["ded4af","7d9e9a",4], "Terracotta dots":["ebd7b6","b87768",5], "Tiles":["e1e3d8","a2aaa4",7], "Dirty tiles":["c9c7b4","787765",8], "Blue pool tile":["418ead","d5d8c8",6], "Coral paint":["c88070","aa665b",0]}
# Asset ID, rough opening width and height, default sill / mounting height.
const ITEMS={
	"Louvred bedroom door":["louvre_door",.94,2.12,0.0], "Sash window":["sash_window",.83,1.32,.85],
	"Mountain print":["mountain_print",.44,.62,1.28], "Jazz print":["jazz_print",.44,.62,1.28], "Coat hooks":["hooks",.56,.67,1.15],
	"Oak passage":["oak_passage",1.0,2.17,0.0], "Painted service door":["service_door",1.08,2.2,0.0],
	"Timber casement":["timber_casement",1.24,1.04,.90], "High ribbon window":["clerestory",1.5,.52,1.68],
	"Empty bookshelf":["empty_bookshelf",.92,.70,1.15], "Framed seaside print":["seaside_print",.46,.64,1.28]}
const GROUPS={"Doors":["Oak passage","Painted service door","Louvred bedroom door"],"Windows":["Timber casement","High ribbon window","Sash window"],"Wall items":["Empty bookshelf","Framed seaside print","Mountain print","Jazz print","Coat hooks"]}
