extends RefCounted

const HEIGHTS={"Full":2.65,"Half":1.2,"Low":0.6}
const STYLES={
	"Coastal limestone":["d6c4a6","9c886f",12],
	"Apricot stucco":["dc9c7b","eedab2",13],
	"Fluted facade":["d4cbb6","49716c",14],
	"Deco fan wallpaper":["255253","d5ac63",15],
	"Jasmine wallpaper":["e1d2b3","8d5360",16],
	"Walnut wainscot":["dfccb0","774532",17],
	"Seafoam wainscot":["ebdfc4","598582",17],
	"Service blockwork":["93988d","6e7269",9], "Plant-room painted dado":["c8c7b2","667c70",10],
	"Brushed elevator steel":["a9b3b2","576564",11], "Unfinished":["b2ada3","8c8478",0], "Fair-faced concrete":["aaa9a0","827e75",0],
	"Running-bond brick":["a85c45","d6b59a",1], "Trellis wallpaper":["dfd3b0","798c76",2],
	"Sage dado":["e6dfc8","849e90",3], "Marina stripe":["ded4af","7d9e9a",4], "Terracotta dots":["ebd7b6","b87768",5], "Tiles":["e1e3d8","a2aaa4",7], "Dirty tiles":["c9c7b4","787765",8], "Blue pool tile":["418ead","d5d8c8",6], "Coral paint":["c88070","aa665b",0]}
# Asset ID, rough opening width and height, default sill / mounting height.
const ITEMS={
	"Walk-in freezer door":["freezer_door",1.30,2.22,0],
	"Pots and pans rack":["pots_rail",1.19,.59,1.27],
	"Hand washing sign":["wash_hands",.35,.25,1.48],
	"Wet floor sign":["wet_floor",.35,.25,1.48],
	"Oven gloves sign":["oven_gloves",.35,.25,1.48],
	"Hotel entrance pane":["hotel_front_pane",1.2,2.22,0],
	"Hotel entrance bay":["hotel_front_bay",2.4,2.22,0],
	"Garden casement":["hotel_garden_window",1.6,1.44,.78],
	"Lounge window":["hotel_lounge_window",2.0,1.32,.9],
	"Fire exit":["fire_exit",1.12,2.22,0],
	"Fire exit double doors":["fire_exit_double",2.06,2.22,0],
	"Glass hotel door":["hotel_glass",1.18,2.22,0],
	"Glass hotel double doors":["hotel_glass_double",2.16,2.22,0],
	"Restaurant double doors":["restaurant_double",1.96,2.22,0],
	"Hotel staff door":["staff_smart",1.06,2.22,0],
	"Backroom staff door":["staff_backroom",1.04,2.22,0],
	"Stairwell door":["stairwell_door",1.14,2.22,0],
	"Workshop double doors":["workshop_double",1.90,2.22,0], "Elevator doors":["lift_door",1.62,2.22,0],
	"Elevator call buttons":["lift_buttons",.145,.29,1.0], "Shower head":["shower_head",.12,.212,1.65],
	"Pipe run · half metre":["plant_pipe_short",.5,.13,.85],
	"Pipe return elbow":["plant_pipe_return",.50,.4,.85],
	"Pipe run · 1 m":["plant_pipe_straight",1,0.13,0.85],
	"Pipe riser · 1 m":["plant_pipe_riser",0.1,1,0.3],
	"Pipe elbow":["plant_pipe_elbow",0.5,0.4,0.85],
	"Pipe tee":["plant_pipe_tee",1,0.33,0.85],
	"Pipe with handwheel valve":["plant_pipe_valve",1,0.27,0.85],
	"Branch breaker box":["plant_isolator",0.34,0.48,1.2],
	"Distribution breaker cabinet":["plant_breakers",0.65,0.82,0.98],
	"Hot surface warning":["hot_surface_sign",0.36,0.24,1.5],
	"High voltage warning":["voltage_sign",0.36,0.24,1.5],

	"Louvred bedroom door":["louvre_door",.94,2.12,0.0], "Sash window":["sash_window",.83,1.32,.85],
	"Mountain print":["mountain_print",.44,.62,1.28], "Jazz print":["jazz_print",.44,.62,1.28], "Coat hooks":["hooks",.56,.67,1.15],
	"Oak passage":["oak_passage",1.0,2.17,0.0], "Painted service door":["service_door",1.08,2.2,0.0],
	"Timber casement":["timber_casement",1.24,1.04,.90], "High ribbon window":["clerestory",1.5,.52,1.68],
	"Empty bookshelf":["empty_bookshelf",.92,.70,1.15], "Framed seaside print":["seaside_print",.46,.64,1.28]}
const GROUPS={"Doors":["Oak passage","Painted service door","Louvred bedroom door","Workshop double doors","Elevator doors","Fire exit","Fire exit double doors","Glass hotel door","Glass hotel double doors","Restaurant double doors","Hotel staff door","Backroom staff door","Stairwell door","Walk-in freezer door"],"Windows":["Timber casement","High ribbon window","Sash window","Hotel entrance pane","Hotel entrance bay","Garden casement","Lounge window"],"Wall items":["Empty bookshelf","Framed seaside print","Mountain print","Jazz print","Coat hooks","Pipe run · 1 m","Pipe run · half metre","Pipe return elbow","Pipe riser · 1 m","Pipe elbow","Shower head","Elevator call buttons","Pipe tee","Pipe with handwheel valve","Branch breaker box","Distribution breaker cabinet","Hot surface warning","High voltage warning","Pots and pans rack","Hand washing sign","Wet floor sign","Oven gloves sign"]}
