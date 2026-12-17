"""Original Wayward billiard balls. Both table sizes use a bed height of 759 mm."""
from kit_recipe import asset, part

colours={'Cue':'f5eddc','Red':'b83029','Yellow':'f1bb35','Black':'252527'}


def ball(v,s):
    d=.052 if v.endswith(' small') else .057
    part(0,0,0,d,d,d,colours[v.split()[0]],'ball')


asset('pool_ball','Pool ball','props/sports','billiards sport snooker cue pub',ball,
      variants=tuple(colours)+tuple(c+' small' for c in colours))
