"""Counter motions shared by the bar and the beach kitchen. Frames 0 to 95, facing the counter."""


def prop(key, points, hand='R', grip=.065):
    name, variant, state = (key+':Default:Default').split(':')[:3]
    keys = []
    for frame, x, y, z, tilt in points:
        amount = int(frame not in (0, 95))
        keys.append([frame,'stage',x,y,z,0,0,tilt,amount if hand=='R' else 0,amount if hand=='L' else 0])
    return dict(asset=name,variant=variant,state=state,grip_R=[-.035,grip,0,75,0,0],
                grip_L=[.035,grip,0,75,0,0],keys=keys)


def action(label, motion, height=1.077, tool='', second=''):
    # Stage tracks move with the operator. Hand contacts use fixture space.
    tracks, props = {}, []
    lean = 6 if height >= 1 else 21
    if motion in ('watch','chat','lean'):
        lean = 12 if motion=='lean' else 2
    turns = [-8,8,-6,6] if motion in ('wipe','shake','scan') else [-4,3,1,-3]
    tracks['spine'] = [[t,lean,y,0] for t,y in zip((15,36,59,79),turns)]
    tracks['head'] = [[t,9 if lean>=6 else -2,y,2] for t,y in zip((15,36,59,79),[-24,3,24,0] if motion=='watch' else turns)]
    beat = dict(label=label,to='standing',frames=96,roles={'guest':tracks})
    beat['from'] = 'standing'
    if motion=='wipe':
        pts=[(t,x,height,z,0) for t,x,z in [(0,-.3,.29),(14,-.3,.29),(27,.22,.46),(41,-.32,.48),(55,.22,.35),(68,-.28,.33),(82,-.2,.31),(95,-.2,.31)]]
        props.append(prop(tool or 'service_cloth:Cleaning cloth',pts,grip=.025))
    elif motion in ('shake','polish'):
        pts=[(0,-.2,height,.37,0),(15,-.18,height,.37,0)]
        for i in range(8):
            high=i%2
            pts.append((23+7*i,-.18+high*.1,round(1.2+high*(.24 if motion=='shake' else .065),3),.37,35 if high else -15))
        pts.extend([(84,-.2,height,.37,0),(95,-.2,height,.37,0)])
        props.append(prop(tool,pts))
        if motion=='polish':
            props.append(prop('service_cloth:Polishing towel',[(t,round(x+.09,3),y+.08,z,r) for t,x,y,z,r in pts],'L',.02))
        else:props[0]['keys']=[row[:-1]+[row[-2]] for row in props[0]['keys']]
    elif motion in ('pour','handover','stock','scan','collect'):
        if motion=='handover' and tool=='beer_bottle':
            beat['contacts']={'guest':{'L':[[0,.1,1.25,-.38,0],[14,-.21,1.345,-.38,1],[23,-.20,1.36,-.35,1],[29,-.15,1.42,-.33,1],[38,.09,1.43,-.28,0]]}}
        if motion=='pour':
            pts=[(0,-.34,height,.38,0),(15,-.34,height,.38,0),(31,-.23,1.38,.42,-58),(59,-.2,1.35,.42,-95),(80,-.34,height,.38,0),(95,-.34,height,.38,0)]
            props.append(prop(second,[(0,.1,height,.42,0),(21,.1,height,.42,0),(60,.1,height,.42,0),(80,.2,height,.56,0),(95,.2,height,.56,0)],'L'))
        elif motion=='handover':
            pts=[(0,-.22,height,.28,0),(16,-.22,height,.28,0),(35,-.12,height+.08,.39,0),(59,.04,height+.04,.57,0),(75,.04,height,.62,0),(95,.04,height,.62,0)]
        elif motion=='scan':
            pts=[(0,-.24,1,.32,0),(18,-.24,1.23,.4,0),(44,-.13,1.29,.4,8),(69,-.18,1.25,.38,0),(95,-.24,1,.32,0)]
        else:
            pts=[(0,-.22,1,.29,0),(18,-.22,1,.29,0),(43,-.11,height+.09,.47,0),(64,-.05,height,.51,0),(82,-.05,height,.51,0),(95,-.05,height,.51,0)]
            if motion=='collect':pts=[(95-t,x,y,z,r) for t,x,y,z,r in reversed(pts)]
        props.append(prop(tool,pts,grip=.02 if motion=='scan' else .075))
    elif motion in ('lean','chat','tap','straighten'):
        for side,sign in [('L',1),('R',-1)]:
            tracks['upper_arm_'+side]=[[t,a,0,-9*sign] for t,a in zip([15,36,54,74],[28,42,26,38] if motion!='lean' else [30]*4)]
            tracks['forearm_'+side]=[[t,a,0,0] for t,a in zip([15,36,54,74],[30,68,42,65] if motion=='chat' else [25,38,26,33])]
    if props:beat['props']={'guest':props}
    return beat
