"""Original bar service assets for reuse, modification and distribution in Wayward and forks."""
from kit_recipe import asset, part, parts, stem
import math
import random

metal='a8babe'
rim='d9e6de'
dark='26363c'
gold='dfab53'
oak='935233'
glass='b0dbe1'
red='c13d46'
navy='294960'
cream='efe1c8'
def disc(x,y,z,d,h,c):
    part(x,y,z,d,h,d,c,'round')

def vessel(x,y,z,sections):
    for d,h,c in sections:
        disc(x,y,z,d,h,c)
        y+=h

def shaker(v,s):
    vessel(0,0,0,[(.065,.008,dark),(.068,.042,metal),(.076,.052,rim),(.086,.064,metal),(.094,.009,gold),(.091,.023,rim),(.078,.012,metal),(.054,.012,rim),(.042,.022,metal),(.044,.005,gold)])

def jigger(v,s):
    for i in range(12):
        disc(0,i*.008,0,.023+abs(6-i)*.005,.008,gold if i in (0,6,11) else metal)

def ice(v,s):
    vessel(0,0,0,[(.165,.01,dark),(.177,.04,metal),(.193,.09,rim),(.21,.015,metal),(.2,.006,dark)])
    for side in [-1,1]:
        stem((side*.1,.13,0),(side*.08,.245,0),.006,gold)
    stem((-.08,.245,0),(.08,.245,0),.007,gold)
    for i in range(13):
        part(.067*math.cos(i*2),.157,.067*math.sin(i*2),.037,.035,.033,'caeef1','padded',i*47)
    for x in [-.022,.022]:stem((x,.156,.04),(0,.284,.1),.005,metal)

def mat(v,s):
    part(0,0,0,.46,.009,.185,dark,'padded')
    for i in range(24):part(i*.018-.207,.009,0,.007,.004,.158,'52656b')
    for z in [-.087,.087]:part(0,.009,z,.45,.004,.006,gold)

def till(v,s):
    part(0,0,0,.36,.091,.33,dark,'padded')
    part(0,.018,.166,.32,.048,.009,metal)
    part(0,.096,-.073,.32,.145,.161,cream,'padded')
    part(0,.151,.009,.265,.065,.009,dark)
    for i in range(5):
        for y in [.165,.18,.195]:part(.03+.019*i,y,.014,.013,.004,.001,'8ee4af')
    for i in range(8):
        for j in range(4):part(i*.039-.14,.091,.03+.036*j,.031,.021,.027,red if i==7 else cream,'padded')

def bottle(x,y,z,i):
    c=['365847','845434','3d5268'][i%3]
    vessel(x,y,z,[(.068,.165,c),(.06,.022,c),(.041,.013,c),(.028,.075,c),(.032,.018,gold)])
    disc(x,y+.048,z,.07,.08,[cream,red,navy][i%3])
    disc(x,y+.058,z,.071,.007,gold)

def rack(v,s):
    z=.118  # the back sits on the wall
    for x in [-.44,.44]:part(x,0,z,.034,.76,.2,oak)
    for j in range(2):
        y=.36*j
        part(0,y,z,.89,.031,.23,oak)
        part(0,y+.091,z+.104,.89,.009,.01,gold)
        for i in range(9):
            x=i*.092-.366
            if v=='Spirits':bottle(x,y+.032,z,i+j)
            else:vessel(x,y+.031,z,[(.073,.008,glass),(.014,.078,glass),(.059,.02,glass),(.071,.067,glass),(.073,.005,rim)])
    part(0,.72,z,.93,.039,.236,oak)

def cooler(v,s):
    part(0,0,-.185,.64,.88,.23,dark)
    for x in [-.302,.302]:part(x,0,0,.036,.88,.6,metal)
    for y in [.025,.415,.82]:part(0,y,0,.62,.04,.6,metal)
    for i in range(11):part(i*.044-.22,.726,.285,.017,.063,.015,dark)
    for j in range(2):
        for i in range(6):bottle(i*.09-.226,.065+.39*j,.106,i+j)
    for x in [-.27,.27]:part(x,.068,.281,.017,.746,.02,'8be0ea')
    part(0,.83,0,.66,.06,.62,dark,'padded')

def bowl(v,s):
    vessel(0,0,0,[(.09,.018,navy),(.125,.024,navy),(.155,.022,navy),(.17,.009,gold),(.16,.003,'172733')])
    rng=random.Random(834)
    if s=='Empty':return
    for i in range(47):
        a=i*2.4
        r=.066*math.sqrt(i/47)
        w=.018 if v=='Peanuts' else .033
        part(r*math.sin(a),.075+.4*(.068-r),r*math.cos(a),w,.012,w*.7,rng.choice([gold,'ffc460','cb8744']),'ball',i*23)

def towel(v,s):
    c='529999' if v=='Cleaning cloth' else cream
    part(0,0,0,.212,.019,.144,c,'padded')
    for i in range(6):part(i*.035-.088,.015,0,.035,.012,.141,c,'padded')
    for x in [-.086,-.073]:part(x,.026,0,.006,.002,.135,navy)

def tray(v,s):
    vessel(0,0,0,[(.436,.014,gold),(.421,.004,dark)])
    if s=='Glasses':
        for i in range(7):pint(.123*math.sin(i*1.047) if i else 0,.018,.123*math.cos(i*1.047) if i else 0)

def crate(v,s):
    c=red if v=='Beer' else '366554'
    part(0,0,0,.44,.025,.32,c)
    for side in [-1,1]:
        for y in [.026,.087,.145]:
            part(0,y,.155*side,.44,.044,.012,c)
            part(.215*side,y,0,.012,.044,.32,c)
        for x in [-.21,0,.21]:part(x,.02,.15*side,.016,.17,.017,c)
    for i in range(4):
        for j in range(3):
            x,z=i*.099-.15,j*.096-.096
            if v=='Beer':bottle(x,.025,z,i)
            else:pint(x,.025,z)

def pint(x,y,z):
    vessel(x,y,z,[(.064,.033,glass),(.072,.082,'8ab5bd'),(.079,.042,glass),(.081,.005,rim)])
    disc(x,y+.162,z,.073,.001,'58818a')

def drink(v,s):
    c={'Pint':'b97226','Wine':'8c283b','Tumbler':'b37538','Cocktail':'ee547a','Orange juice':'f3a126','Cola':'512d22'}[v]
    if v in ['Wine','Cocktail']:
        vessel(0,0,0,[(.072,.007,glass),(.013,.083,glass),(.041,.012,glass)])
        for i in range(9):disc(0,.102+.008*i,0,.048+.011*i if v=='Cocktail' else .074+.009*math.sin(i*.44),.008,glass)
    else:pint(0,0,0)
    if s=='Empty':return
    h=.059 if s=='Half' else .109
    if v in ['Wine','Cocktail']:
        for i in range(4 if s=='Half' else 7):disc(0,.108+i*.008,0,.061+i*.011 if v=='Cocktail' else .085,.008,c)
    else:
        disc(0,.025,0,.075,h,c)
        disc(0,.025+h,0,.081,.011,cream if v=='Pint' else c)
    if v=='Cocktail':
        stem((0,.137,0),(.066,.25,0),.0028,gold)
        part(.061,.22,0,.093,.032,.093,'4bd6b4','cone')
    if v in ['Orange juice','Cola']:stem((.02,.137,0),(.05,.246,0),.003,red)

def clipboard(v,s):
    part(0,0,0,.215,.014,.304,oak,'padded')
    part(0,.014,0,.195,.004,.27,cream)
    part(0,.018,-.13,.092,.014,.037,metal)
    for i in range(8):part(-.025,.018,i*.026-.085,.13,.001,.004,navy)

def build():
    def add(key,title,make,vs=('Default',),ss=('Default',),category='props/bar',wall=False):
        asset(key,title,category,'bar hotel service '+title.lower(),make,variants=vs,states=ss,placement='wall' if wall else 'object')
    add('cocktail_shaker','Cocktail shaker',shaker)
    add('bar_jigger','Spirit measure',jigger)
    add('ice_bucket','Ice bucket and tongs',ice)
    add('drip_mat','Bar drip mat',mat)
    add('service_cloth','Service cloth',towel,('Cleaning cloth','Polishing towel'))
    add('round_tray','Round serving tray',tray,ss=('Empty','Glasses'))
    add('bar_crate','Bottle and glass crate',crate,('Beer','Glasses'))
    add('bar_glass','Bar drinks',drink,('Pint','Wine','Tumbler','Cocktail','Orange juice','Cola'),('Full','Half','Empty'))
    add('stock_board','Stock clipboard',clipboard)
    add('bar_till','Counter till',till,category='equipment/bar')
    add('back_bar','Back bar rack',rack,('Spirits','Glassware'),category='equipment/bar',wall=True)
    add('drinks_cooler','Drinks cooler',cooler,category='equipment/bar')
    add('snack_bowl','Snack bowl',bowl,('Peanuts','Crisps'),('Full','Empty'),'equipment/bar')

if __name__=='__main__':build()
