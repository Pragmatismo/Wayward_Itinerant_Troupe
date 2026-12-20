"""Original service motions and editable work graphs for Wayward and forks.
Run explicitly to rebuild the stock examples. This replaces edited example files.
"""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[2]
STYLE = 'bar_service'


def write(path, data):
    path = ROOT / path
    path.parent.mkdir(exist_ok=True, parents=True)
    text=json.dumps(data, indent=2, ensure_ascii=False)
    if path.suffix=='.caj':
        # Keep numeric keyframes on one line, like the animation editor.
        import re
        text=re.sub(r'\[\s*[^\[\]{}]+?\]',lambda m: json.dumps(json.loads(m.group())),text)
    path.write_text(text+'\n')


def original(model):
    return json.loads((ROOT / f'animations/default/object/{model}.caj').read_text())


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


def fixture(model, slot, actions, grounded=False):
    graph=original('bar_counter')
    if model == 'bar_counter':
        graph['variants']['Plain']['actions']['serve'].pop('gives',None)
    else:
        graph['variants']={}
    if model=='bar_table':
        # Reach across the short end or between chairs, rather than through a backrest.
        for variant,pose in [('Round for two',[.78,0,0,270]),('Square for four',[.66,0,.66,225]),('Rectangle for six',[1.34,0,0,270])]:
            graph['variants'][variant]={'slots':{'end':{'guest':pose}}}
    if model=='bar_till':
        actions['cash']['contacts']={'guest':{'R':[[0,0,.19,.31,0],[18,.09,.12,.12,1],[25,.09,.16,.12,1],[32,.02,.115,.07,1],[39,.02,.15,.07,1],[47,-.1,.116,.12,1],[60,-.1,.15,.12,1],[74,.14,.115,.08,1],[95,0,.17,.33,0]]}}
    if model=='bar_counter':
        actions['lean']['contacts']={'guest':{hand:[[0,x,1.12,-.39,0],[19,x,1.09,-.27,1],[76,x,1.09,-.27,1],[95,x,1.12,-.39,0]] for hand,x in [('L',.29),('R',-.29)]}}
    if grounded:
        for beat in actions.values():
            for held in beat.get('props',{}).get('guest',[]):
                held['fixture_height']=True
    graph.update(asset=model,slots={'front':{'guest':slot}},actions=actions,grounded=grounded)
    write(f'animations/{STYLE}/object/{model}.caj',graph)


def reuse(model,key):
    beat=original(model)['actions'][key]
    beat.pop('gives',None)
    return beat


counter = {
    'serve':reuse('bar_counter','serve'),
    'pour_wine':action('Pour house wine','pour',tool='wine_bottle',second='bar_glass:Wine:Full'),
    'open_bottle':action('Uncap and pass a bottle','handover',tool='beer_bottle'),
    'pour_soft':action('Pour cola over ice','pour',tool='drink_can',second='bar_glass:Cola:Full'),
    'measure':action('Measure spirits','pour',tool='bar_jigger',second='cocktail_shaker'),
    'shake':action('Shake cocktail','shake',tool='cocktail_shaker'),
    'pour_mix':action('Strain into cocktail glass','pour',tool='cocktail_shaker',second='bar_glass:Cocktail:Full'),
    'wipe':action('Wipe the counter','wipe'),
    'polish':action('Polish a glass','polish',tool='bar_glass:Wine:Empty'),
    'lean':action('Rest against the bar','lean'),
    'watch':action('Look out for guests','watch'),
    'chat':action('Chat across the bar','chat'),
    'tray':action('Send out a tray','handover',tool='round_tray:Default:Glasses'),
    'take_order':action('Acknowledge an order','chat'),
}
fixture('bar_counter',[0,0,-.668,0],counter)
fixture('bar_corner',[.43,0,.43,225],{k:counter[k] for k in ['wipe','lean','chat','watch']})
fixture('bar_optics',[0,-1.3,.6,180],{'pour':reuse('bar_optics','pour'),'restock':action('Change spirit bottle','stock',1.45,'wine_bottle')},True)
fixture('back_bar',[0,-1.2,.54,180],{'fetch':action('Fetch a bottle','collect',1.4,'wine_bottle'),'shelve':action('Rack clean glasses','stock',1.32,'bar_glass:Pint:Empty'),'audit':action('Check par levels','scan',tool='stock_board')},True)
fixture('bar_till',[0,-1.07,.56,180],{'cash':action('Ring up order','tap')},True)
fixture('drinks_cooler',[0,0,.65,180],{'fetch':action('Get chilled bottle','collect',.82,'beer_bottle'),'restock':action('Load bottles','stock',.76,'bar_crate:Beer'),'audit':action('Count cold drinks','scan',tool='stock_board')})
fixture('small_fridge',[.057,0,.716,180],{'fetch':reuse('small_fridge','take'),'restock':action('Restock minibar','stock',.67,'drink_can')})
fixture('snack_bowl',[0,-1.07,.48,180],{'refill':dict(action('Top up snacks','stock',1.2,'snack:Crisps'),result='Full')},True)
fixture('washup_sink',[0,0,.646,180],{'wash':reuse('washup_sink','wash'),'rinse':action('Rinse glassware','polish',.97,'bar_glass:Tumbler:Empty')})
fixture('bar_table',[0,0,1.275,180],{'collect':action('Gather empty glasses','collect',.79,'round_tray:Default:Glasses'),'wipe':action('Wipe table','wipe',.79),'inspect':action('Inspect the table','watch')})
for model in ['bar_stool','bar_chair']:
    fixture(model,[0,0,.55,180],{'straighten':action('Straighten seat','straighten',.85),'wipe':action('Wipe seat','wipe',.76 if model=='bar_stool' else .5)})


def use(title,models,arg,**opts):
    return dict(op='Use',title=title,models=models,arg=arg,**opts)


def call(title,arg):
    return dict(op='Call',title=title,arg=arg)


def chance(title,odds,limit,yes,no):
    return dict(op='Chance',title=title,arg='',chance=odds,max=limit,yes=yes,no=no)


tasks={}
def chain(key,name,lane,weight,*steps):
    need={'Routine':'bar_work','Reactive':'bar_request','Idle':'bar_idle','Support':'bar_support'}[lane]
    nodes={}
    for i,n in enumerate([*steps,dict(op='Finish',title='Done')]):
        row,col=divmod(i,3)
        n.update(x=40+320*(col if row%2==0 else 2-col),y=50+235*row)
        if n['op']!='Finish':
            n.setdefault('yes','s'+str(i+2))
            n.setdefault('no','s'+str(len(steps)+1))
        nodes['s'+str(i+1)]=n
    write(f'behaviours/bar_work/{key}.beh',dict(id=key,name=name,style=STYLE,start='s1',need=need,nodes=nodes))
    if lane!='Support':
        tasks[key]=dict(enabled=True,lane=lane,weight=weight,priority=90 if lane=='Reactive' else 50,interrupt='now' if lane=='Idle' else 'step')


chain('bar_checkout','Optional payment','Support',0,use('Ring up sale if till present','bar_till','cash'))
for key,title,steps in [
    ('draught','Pull a pint',[use('Draw and pass pint','$counter','serve')]),
    ('wine','Serve wine',[use('Fetch wine','back_bar','fetch',no='s3'),use('Pour a glass','$counter','pour_wine')]),
    ('bottle','Serve bottled beer',[use('Take chilled bottle','drinks_cooler,small_fridge','fetch',no='s3'),use('Pass bottle','$counter','open_bottle')]),
    ('soft','Serve soft drink',[use('Pour and pass cola','$counter','pour_soft')]),
    ('cocktail','Mix a cocktail',[use('Dispense spirit','bar_optics','pour',no='s3'),use('Measure, shake and strain','$counter','measure,shake,pour_mix')])]:
    chain('bar_'+key,title,'Reactive',100,use('Take order','bar_counter','take_order',remember='counter'),*steps,call('Settle bill','bar_checkout'))
    tasks['bar_'+key]['request']=key
chain('bar_clear','Clear a round of tables','Routine',85,
      use('Collect glasses','bar_table','collect',remember='table',clear_flag='empty_glasses',set_flag='dirty'),
      use('Wipe this table','$table','wipe',clear_flag='dirty',no='s3'),
      chance('Check another table?',65,3,'s1','s4'),
      call('Take tray to wash up','bar_glassware'))
chain('bar_glassware','Wash and polish glasses','Routine',70,
      use('Rinse at sink','washup_sink','rinse',no='s2'),
      use('Dry and polish','bar_counter','polish'),
      use('Put away glasses','back_bar','shelve'))
chain('bar_clean','Clean the bar','Routine',85,use('Wipe worktops','bar_counter,bar_corner','wipe',clear_flag='dirty'),use('Wash hands','washup_sink','wash'))
chain('bar_nibbles','Replenish snacks','Routine',55,use('Find empty bowls','snack_bowl','refill',condition='empty',clear_flag='empty'),chance('More bowls?',80,3,'s1','s3'))
chain('bar_stock','Stock check and refill','Routine',50,use('Count bottles','drinks_cooler,back_bar','audit',no='s2'),use('Restock chilled drinks','drinks_cooler,small_fridge','restock',clear_flag='low_stock',no='s3'),use('Change optics','bar_optics','restock',clear_flag='low_stock'))
chain('bar_seating','Inspect and straighten seating','Routine',50,use('Check tables','bar_table','inspect',no='s2'),use('Tidy chairs','bar_chair,bar_stool','straighten,wipe',clear_flag='untidy'),chance('Tidy another seat?',55,3,'s2','s4'))
chain('bar_tray','Prepare a tray','Routine',35,use('Prepare drinks for collection','bar_counter','tray'))
for action_id,label,weight in [('watch','Watch for guests',100),('lean','Lean on counter',55),('chat','Chat at the bar',30)]:
    chain('bar_'+action_id,label,'Idle',weight,use(label,'bar_counter,bar_corner',action_id),dict(op='Wait',title='Stay nearby',seconds=2,longest=6))

def wear(item,mode='replace',chance=100):
    return dict(mode=mode,chance=chance,groups={},items={item:True} if item else {})

write('jobs/hospitality.json',dict(id='hospitality',name='Hospitality',description='Front of house',need='hospitality_work',interval=[45,90],staff=True,styles=[],uniform={'head':wear('','remove'),'boots':wear('boots/1')},tasks={},equipment={}))
write('jobs/bartender.json',dict(id='bartender',name='Bartender',parent='hospitality',description='Serve drinks, keep the bar stocked and look after tables.',need='bar_work',styles=[STYLE],tasks=tasks,equipment={'drip_mat':True,'ice_bucket':True},uniform={'tops':wear('tee_plain'),'bottoms':wear('yoga_plain'),'body':wear('','remove'),'legs':wear('','remove'),'wrist_L':wear('leather_watch','optional',70)}))
