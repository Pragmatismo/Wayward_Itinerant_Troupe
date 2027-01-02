"""Somebody to disapprove of the river: a job, and the three things it consists of.

It goes round whatever there is beside the water, looks at everybody in it, and writes some of them down.
"""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
NEED='water_safety'
BANK='bathers_notice,lake_jetty,life_ring,rope_swing,sun_lounger,diving_board,pool_steps,rowing_boat'

def chain(key,name,*steps):
    nodes={};ids=['a%d'%i for i in range(len(steps))]+['end']
    for i,(op,title,arg,*rest) in enumerate(steps):
        nodes[ids[i]]={'op':op,'title':title,'arg':arg,**(rest[0] if rest else {}),'yes':ids[i+1],'no':'end','x':40+i*310,'y':60}
    nodes['end']={'op':'Finish','title':'Done','x':40+len(steps)*310,'y':60}
    at=ROOT/'behaviours'/NEED;at.mkdir(parents=True,exist_ok=True)
    (at/(key+'.beh')).write_text(json.dumps({'id':key,'name':name,'need':NEED,'start':'a0','nodes':nodes},indent=2,ensure_ascii=False)+'\n')
def task(lane,weight,**k):return {'enabled':True,'lane':lane,'weight':weight,'priority':50 if lane=='Routine' else 10,'interrupt':'step','request':'',**k}
def wears(*items):return {'mode':'replace' if items else 'remove','chance':100,'groups':{},'items':{i:True for i in items}}

if __name__=='__main__':
    near=('Find','Somewhere to look at it from','',{'models':BANK})
    chain('water_patrol','Go along the bank',near,('Move','Walk. No running',''),('Act','Count them','point_out|weigh_it_up|admire_view look'),('Act','Same number as before','thumbs_in_belt|check_watch|take_notes look'))
    chain('water_whistle','Blow the whistle',near,('Move','Go and see about that',''),('Act','Pheep','whistle_up look'),('Act','You. Yes, you. No','call_over_the_hedge|point_out look'),('Act','Write it down','take_notes look'))
    chain('water_chair','Go up the chair',('Use','Up you go','climb,keep_watch,blow_whistle|shade_eyes,tell_them|keep_watch,keep_watch*1-2,shade_eyes|doze,blow_whistle|keep_watch,climb_down',{'models':'lifeguard_chair'}),('Act','Nobody drowned','thumbs_in_belt|check_watch'))
    chain('water_stand','Look at the water',('Act','It is still there','thumbs_in_belt|admire_view|mop_brow'))
    job={'id':'lifeguard','name':'Lifeguard','parent':'hospitality','description':'Goes along the bank or round the pool, looks at everybody in the water, and blows a whistle at some of them. Sees animals off. Paint a zone to keep them to one stretch.','need':NEED,'interval':[6,22],'styles':['water_service'],
        'tasks':{'maint_chase':task('Reactive',100,priority=90,request='animal'),'water_patrol':task('Routine',60),'water_chair':task('Routine',110),'water_whistle':task('Routine',60),'water_stand':task('Idle',100)},
        'uniform':{'head':wears('cap/0'),'tops':wears('tee_polo'),'bottoms':wears('shorts_plain'),'boots':wears('tennis/0'),**{s:wears() for s in ('body','legs','full','low')}},'equipment':{}}
    (ROOT/'jobs/lifeguard.json').write_text(json.dumps(job,indent=2,ensure_ascii=False)+'\n')
    f=ROOT/'people/jobs.json';d=json.loads(f.read_text())
    d['hotel']['lifeguard']={'a':'a lifeguard','wage':2,'lean':{'rules':16,'patience':-6,'energy':10}}
    f.write_text(json.dumps(d,indent=1,ensure_ascii=False)+'\n')
