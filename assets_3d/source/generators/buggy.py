"""Original four-place electric resort shuttle. +Z is forward."""
from kit_recipe import asset,part as box,parts,stem
from math import sin,cos,tau

def buggy(v,s):
    body='20867e'
    cream='f6e3b8'
    rubber='222c34'
    chrome='bcc9c6'
    leather='c98046'
    box(0,.195,0,1.19,.16,2.96,rubber)
    box(0,.35,0,1.24,.034,2.96,'4c5554')
    for z in [-1.13,1.13]:
        for side in [-1,1]:
            for offset,r,w,c in [(0,.44,.175,rubber),(.09,.29,.035,chrome),(.11,.19,.022,'394448'),(.125,.09,.016,chrome)]:
                box(side*(.618+offset),.22-w/2,z,r,w,r,c,'round')
                parts[-1].extend([.76,90])
    for side in [-1,1]:
        box(.612*side,.257,0,.07,.106,1.79,body)
        box(.645*side,.293,0,.014,.021,1.79,cream)
        box(.61*side,.35,0,.045,.04,1.65,chrome)
        stem((side*.58,.78,1.31),(side*.58,1.91,1.08),.028,rubber)
        stem((side*.58,.52,-1.39),(side*.58,1.91,-1.39),.03,rubber)
        box(side*.59,1.84,-.14,.045,.06,2.66,rubber)
    for z in [.32,-.87]:
        box(0,.38,z,1.14,.263,.54,body)
        for side in [-1,1]:
            x=.286*side
            box(x,.64,z,.563,.14,.52,leather,'padded')
            box(x,.723,z,.55,.07,.5,cream,'padded')
            box(x,.887,z-.256,.55,.4,.128,leather,'padded')
            box(x,.9,z-.19,.53,.36,.047,cream,'padded')
            stem((x,.48,z-.295),(x,1.19,z-.295),.022,chrome)
            stem((side*.59,.65,z-.17),(side*.59,.93,z-.17),.019,rubber)
            stem((side*.59,.93,z-.17),(side*.59,.93,z+.17),.019,rubber)
            stem((side*.59,.93,z+.17),(side*.59,.65,z+.17),.019,rubber)
    box(0,.375,-1.33,1.25,.234,.36,body,'padded')
    box(0,.36,1.29,1.27,.472,.5,body,'padded')
    box(0,.76,1.21,1.24,.114,.4,cream,'padded')
    box(0,.804,1.04,1.13,.092,.2,rubber,'padded')
    for side in [-1,1]:
        box(side*.45,.575,1.54,.232,.128,.024,'fff4c8','padded')
        box(side*.45,.445,-1.51,.17,.082,.024,'cf4230')
        box(side*.634,.68,1.35,.019,.07,.091,'ffad46')
    for i in range(3):box(0,.52+i*.06,1.545,.52,.027,.016,rubber)
    for z in [-1.54,1.59]:box(0,.293,z,1.32,.12,.115,rubber,'padded')
    # Driver on the right when looking forward.
    stem((-.29,.68,1.11),(-.29,1.065,.79),.028,rubber)
    def wheel(i):
        a=tau*i/16
        return (-.29+.165*cos(a),1.065+.11*sin(a),.79+.12*sin(a))
    for i in range(16):
        stem(wheel(i),wheel(i+1),.014,rubber)
        if i%4==0:stem((-.29,1.065,.79),wheel(i),.011,chrome)
    box(0,1.88,-.12,1.43,.095,2.99,body,'padded')
    box(0,1.926,-.12,1.456,.091,3.01,cream,'padded')

asset('golf_buggy','Golf buggy · four seats','vehicles/resort','golf buggy electric cart hotel transport outdoor shuttle',buggy)
