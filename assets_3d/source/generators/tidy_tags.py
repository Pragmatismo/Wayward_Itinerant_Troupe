"""Apply source/tag_rules.json to every finished kit. Only the tags change.

python3 source/generators/tidy_tags.py          write corrections
python3 source/generators/tidy_tags.py --check  fail if anything needs correcting
"""
import json,sys
from kit_recipe import TAG_RULES,root,tidy_tags

changed=0
ids=set();folders=set();faults=[]
for path in sorted(root.rglob('*.kit')):
    text=path.read_text()
    data=json.loads(text)
    ids.add(data['id']);folders.add(data['category'])
    old=data.get('tags',[])
    new=tidy_tags(data['id'],data['category'],old)
    if not {'indoor','outdoor'}&set(new):faults.append(data['id']+' is neither indoor nor outdoor')
    if new==old:continue
    changed+=1
    before='"tags":'+json.dumps(old,separators=(',',':'))
    if text.count(before)!=1:raise SystemExit('Unexpected tag layout in %s'%path)
    if '--check' not in sys.argv:path.write_text(text.replace(before,'"tags":'+json.dumps(new,separators=(',',':'))))
for rule in TAG_RULES['rules']:
    faults+=['No such object '+k for k in rule.get('objects','').split() if k not in ids]
    faults+=['No such folder '+k for k in rule.get('folder','').split() if k not in folders]
print('%d kits %s'%(changed,'need correcting' if '--check' in sys.argv else 'corrected'))
print('\n'.join(faults))
sys.exit(bool(faults or ('--check' in sys.argv and changed)))
