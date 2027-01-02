"""The pastimes and the chains of behaviour that go with them.

A pastime is assets_3d/pastimes/<id>.json. Its chains are in behaviours/pastimes/<id>, and the ones
several share are in behaviours/pastimes/anywhere. Both can be edited afterwards in Character Studio:
running this again puts back what is written here, so change it here if it is to stay.
"""
import json
import shutil
from pose_kit import ROOT

CHAINS={}
OUT=ROOT/'behaviours/pastimes'


def chain(folder,key,name,*steps,counts=None,company=False,**extra):
    """Steps in order. Each is (op, title, arg, settings). When one cannot be done the next is tried,
    unless no= says where to go: 'end', or the label of another step."""
    ids=['s%d'%(i+1) for i in range(len(steps))];end='s%d'%(len(steps)+1)
    marks={s[3].get('label'):ids[i] for i,s in enumerate(steps) if len(s)>3 and s[3].get('label')}
    nodes={}
    for i,s in enumerate(steps):
        op,title,arg=s[:3];k=dict(s[3]) if len(s)>3 else {};k.pop('label',None)
        after=ids[i+1] if i+1<len(ids) else end
        go=lambda v:end if v=='end' else marks[v]
        nodes[ids[i]]={'op':op,'title':title,'arg':arg,'x':45+i%4*310,'y':65+i//4*220,'yes':go(k.pop('yes')) if 'yes' in k else after,'no':go(k.pop('no')) if 'no' in k else after,**k}
    n=len(steps);nodes[end]={'op':'Finish','title':'Finished','arg':'','x':45+n%4*310,'y':65+n//4*220}
    CHAINS[key]=(folder,{'id':key,'name':name,'need':'pastime',**({'counts':counts} if counts else {}),**({'company':True} if company else {}),**extra,'start':'s1','nodes':nodes})
    return key

def act(title,clips,facing='look',**k):return ('Act',title,(clips+' '+facing).strip(),k)
def walk(title,where,legs=1,**k):return ('Stroll',title,'%s %d'%(where,legs),k)
def spot(title,steps,**k):return ('Spot',title,steps,k)
def share(title,steps,**k):return ('Share',title,steps,{'no':'end',**k})
def scene(title,steps,**k):return ('Activity',title,steps,{'no':'end',**k})
def use(title,models,steps='',**k):return ('Use',title,steps,{'models':models,**k})
def pet(title,want,kinds='',**k):return ('Creature',title,(want+' '+kinds).strip(),{'no':'end',**k})
def maybe(title,chance,trait='fun',**k):return ('Chance',title,trait,{'chance':chance,'bias':.3,'max':1,**k})
def swim(title,where='',**k):return ('Swim',title,where,{'no':'end',**k})
END={'no':'end'}

SEATS='@armchairs,@garden_seats'
SIT='people_watch|hum_a_tune'


# ------------------------------------------------------------------ anywhere at all
def anywhere():
    A='anywhere'
    chain(A,'pt_wander','Have a wander round',walk('See what is over there','zone',2),act('Take it all in','admire_view|check_watch|stretch_yawn',''))
    chain(A,'pt_stretch','Stretch',act('A good stretch','stretch_yawn|loosen_up',''))
    chain(A,'pt_breathe','Stop and breathe',walk('Find a good spot','zone'),act('Breathe it in','deep_breath|admire_view','sea'))
    chain(A,'pt_snap','Take a holiday snap',walk('Find something worth a photo','zone'),act('Click','take_a_photo','look'),maybe('Is that any good?',35),act('Point it out','point_out','mate'))
    chain(A,'pt_look_at_that','Look at that',act('Point something out','point_out','mate'),company=False)
    chain(A,'pt_people','See what the others are up to',walk('Go over','people',1,no='end'),act('Say something about it','point_out|tall_story|belly_laugh','mate'))
    chain(A,'pt_snaps_together','Take photos of each other',share('Say cheese','activity_garden_pair pose'))
    chain(A,'pt_sit','Sit and watch the world go by',use('Find a seat',SEATS,'sit,people_watch|hum_a_tune|magazine*1-2,stand',**END),counts='garden_seats')
    chain(A,'pt_ice_cream','Have an ice cream',use('Help yourself','ice_cream_cart','cannot_decide,treat',**END),act('Eat it before it runs','lick_ice_cream','sea'),maybe('Any left?',60),act('Finish it off','lick_ice_cream','mate'),counts='treats')
    chain(A,'pt_candyfloss','Have some candyfloss',use('Spin some','candyfloss_cart','cannot_decide,treat',**END),act('Tuck in','eat_candyfloss',''),maybe('More?',55),act('And the rest','eat_candyfloss','mate'),counts='treats')
    chain(A,'pt_tap_along','Tap along to the music',walk('Over to the music','music'),act('Tap along','tap_along','look'),act('And again','tap_along|smarten_up','look'))
    chain(A,'pt_fetch','Throw a ball for a dog',pet('Fetch! …Fetch?','fetch','collie|corgi'),act('It is soaking','wipe_your_hand|polite_applause',''),maybe('Again?',60),pet('Go on, then','fetch','collie|corgi'),counts='pets')
    chain(A,'pt_fuss','Make a fuss of a dog',pet('Who is a good dog?','stroke','collie|corgi'),act('You are. Yes you are','belly_laugh|point_out','mate'),counts='pets')
    chain(A,'pt_quiet_sit','Sit on the ground and be at one with things',scene('Cross-legged','activity_calm sit,breathe,palms|reach_up|twist*1-2,peek|breathe'),counts='yoga')

# ------------------------------------------------------------------ by the water
def beach():
    B='beach_time'
    chain(B,'beach_settle','Put the towel down',spot('Claim a patch','lotion_legs|look_out,wiggle_toes|lie_back|sift_sand',no='end'),counts='sunbathing',company=True)
    chain(B,'beach_swim','Go in the sea and dry off',act('Get ready for it','loosen_up|windmill_arms','sea'),swim('In','sea'),act('Rub down','towel_off|shake_out_sand','sea'),spot('Back to the towel','lie_down,bask|doze'),counts='sea_swimming',company=True)
    chain(B,'beach_walk','Walk along the edge of the water',walk('Down to the water','shore',2,no='end'),act('Look what I found','pick_up_shell|skim_a_stone|dip_a_toe','sea'),walk('Further along','shore',3),act('Look at that','admire_view|wave_out_to_sea|deep_breath','sea'),walk('Turn round','shore',2),walk('Back to the same towel','spot'),spot('Sit back down','brush_off,hug_knees|sift_sand'),counts='shore',company=True)
    chain(B,'beach_paddle','Paddle',walk('Down to the water','shore',1,no='end'),act('Is it cold?','dip_a_toe','sea'),act('Jump the waves','hop_a_wave','sea'),maybe('Again?',60),act('And again','hop_a_wave|wave_out_to_sea','sea'),act('Get the sand out','shake_out_sand',''),counts='shore',company=True)
    chain(B,'beach_castle','Build a sandcastle',('Place','Find some good sand','sandcastle',{'remember':'castle','no':'end'}),use('Build it','$castle','kneel,dig,first_tower,pat,dig,more_towers,decorate|dig_the_moat,dig,finish_it,pat,decorate|dig_the_moat,admire*1-2',no='end'),act('Record it for the nation','take_a_photo|fist_pump|photograph_a_flower','look'),maybe('One little jump?',14,'rules',bias=-.4,no='end'),use('Oops','$castle','stamp_on_it'),counts='sandcastles',company=True)
    chain(B,'beach_games','Play on the beach',share('Beach games','activity_beach_games catch|keep_it_up|disc|long_jump'),maybe('Best of three?',65),share('Again','activity_beach_games catch|keep_it_up|disc|long_jump'),counts='sunbathing')
    chain(B,'beach_tan','An even tan',spot('Lotion on','lotion_legs',no='end'),spot('Front','lie_down,turn_over,toast'),spot('Back','lie_down,bask|doze'),spot('Up and at it','sit,brush_off,wave|look_out'),counts='sunbathing')
    chain(B,'beach_roast','Lotion, front, back, sea',act('Lotion on','lotion_arms','sea'),spot('Lie on your front','prop_up,flop,toast,turn_back,bask',no='end'),act('Too hot','mop_brow','sea'),swim('Cool off','sea'),act('Rub down','towel_off','sea'),counts='sunbathing')
    chain(B,'beach_read','Read on the towel',spot('A magazine','prop_up,read*1-2,kick_feet,read',no='end'),counts='sunbathing')
    chain(B,'beach_shells','Look for shells',walk('Eyes down','shore',1,no='end'),act('That one','pick_up_shell','sea'),walk('A bit further','shore',2),act('Or that one','pick_up_shell|skim_a_stone','sea'),counts='shore')
    chain(B,'beach_doze','Doze off on the towel',spot('Out for the count','lie_down,doze*1-2',no='end'),counts='sunbathing')
    chain(B,'beach_sit','Sit on the towel',spot('This is the life','hug_knees|sift_sand|wiggle_toes|look_out|wave|read_up*2-4',no='end'),counts='sunbathing')
    chain(B,'beach_hum','Lie there humming',spot('A tune','lie_down,hum,bask',no='end'),counts='sunbathing')
    chain(B,'beach_sand','Get the sand out',act('Out of everything','shake_out_sand',''))
    chain(B,'beach_sea_air','Take the sea air',walk('To the water','shore',1),act('Lovely','deep_breath|admire_view|wave_out_to_sea','sea'),counts='shore')
    chain(B,'beach_pack','Pick up the towel',walk('Back to the towel','spot',1,no='end'),spot('Shake it out','pack',no='end'),act('Last look','admire_view','sea'))

def pool():
    P='pool_time'
    chain(P,'pool_swim','Do some lengths',act('Loosen up','loosen_up|windmill_arms|stretch_yawn','sea'),swim('In','pool'),act('Rub down','towel_off',''),counts='swimming',company=True)
    chain(P,'pool_edge','Sit on the edge with your feet in',scene('Feet in','activity_poolside sit,kick|splash|scoop|lean_back*2-4'),counts='swimming',company=True)
    chain(P,'pool_dip','Test it, then get in',scene('Feet first','activity_poolside sit,kick,scoop'),swim('In you go','pool'),act('Rub down','towel_off|shake_out_sand',''),counts='swimming')
    chain(P,'pool_dive','Have a go on the diving board',act('Work up to it','windmill_arms|deep_breath|loosen_up','sea'),swim('Off the board','dive'),act('Did anybody see?','fist_pump|head_in_hands|towel_off','mate'),counts='diving')
    chain(P,'pool_lounger','Lie on a lounger',act('Lotion on','lotion_arms',''),use('Take a lounger','sun_lounger','sit,read|puzzle|postcard|people_watch,recline,shade,sleep,wake,sit_up,stand',**END),counts='sunbathing')
    chain(P,'pool_nap','Doze by the pool',use('Take a lounger','sun_lounger','sit,recline,sleep,wake,shade,sit_up,stand',**END),counts='sunbathing')
    chain(P,'pool_ball','Knock a ball about',share('Beach ball','activity_beach_games catch|keep_it_up'),counts='swimming')
    chain(P,'pool_pack','One last look',act('Ready to go','smarten_up|stretch_yawn|check_watch',''))

def hot_tub():
    H='hot_tub_soak'
    chain(H,'tub_test','See how hot it is',('Find','Which one?','',{'models':'@hot_tub','no':'end'}),('Move','Go over','',{'no':'end'}),act('Test the water','test_the_water','look'),counts='hot_tub')
    chain(H,'tub_soak','Have a soak',use('In you get','@hot_tub','sit,relax,toes|chat,relax*1-2,splash|chat|toes,relax',no='end'),act('Goodness, that is warm','mop_brow|deep_breath|towel_off',''),counts='hot_tub',company=True)
    chain(H,'tub_bubbles','Turn the bubbles on',use('In you get','@hot_tub','sit,jets_on,relax*2,splash,relax,jets_off',no='end'),act('Wobbly legs','deep_breath|stretch_yawn',''),counts='hot_tub',company=True)
    chain(H,'tub_cool','Cool off between soaks',act('Steam gently','mop_brow|deep_breath|towel_off',''),walk('Walk about a bit','zone'))

def spa():
    S='spa_day'
    chain(S,'spa_unwind','Unwind',act('Shoulders down','loosen_up|deep_breath',''),scene('Sit quietly','activity_calm sit,breathe*1-2,palms|reach_up|twist,peek|breathe'),counts='yoga')
    chain(S,'spa_wait','Wait to be called',use('Take a seat',SEATS,'sit,magazine|nod_off|people_watch*1-2,stand',**END),counts='armchairs')
    chain(S,'spa_mud','Wallow in mud',use('In you get','mud_bath','get_in,relax,smooth_arms|toes|plop,face_mask,drift_off,wipe_face,relax,get_out',no='end'),act('Ten years younger','deep_breath|stretch_yawn',''),counts='mud_bath')
    chain(S,'spa_dryer','Sit under the dryer',use('Hood down','hood_dryer','sit,read|nap|nails*1-3,stand',**END),counts='hair')
    chain(S,'spa_make_up','Do your face',use('At the mirror','makeup_station','sit,lipstick|powder*1-2,admire,stand',**END),act('Gorgeous','smarten_up',''),counts='beauty')
    chain(S,'spa_couch','Lie there and be left alone',use('Lie down','beauty_couch','lie_down,rest*1-2,get_up',**END),counts='beauty')
    chain(S,'spa_mirror','Admire the results',act('Ten years younger','smarten_up|deep_breath',''))

# ------------------------------------------------------------------ after dark
def bar():
    N='night_at_the_bar'
    chain(N,'bar_entrance','Make an entrance',act('Smarten up','smarten_up',''),counts='bar')
    chain(N,'bar_cheers','Cheers',share('Bottoms up','activity_bar_fun cheers'),counts='bar')
    chain(N,'bar_joke','Tell a joke',share('Have you heard the one...','activity_bar_fun joke'),maybe('Another?',45),share('Go on','activity_bar_fun joke|gossip|cheers'),counts='bar')
    chain(N,'bar_gossip','Swap gossip',share('You never heard it from me','activity_bar_fun gossip'),counts='bar')
    chain(N,'bar_song','Arm in arm, and sing',walk('Towards the music','music'),share('Everybody knows this one','activity_bar_fun sing'),counts='jukebox')
    chain(N,'bar_story','Tell a tall story',act('It was this big','tall_story','mate'),act('Honestly','belly_laugh|tall_story','mate'),counts='bar')
    chain(N,'bar_peanut','Catch a peanut in your mouth',act('Watch this','toss_a_peanut','mate'),counts='bar')
    chain(N,'bar_darts','Play darts',use('To the oche','dartboard','take_darts,throw_well|throw_wild,take_a_bow|blame_the_darts,throw_well|throw_wild|throw_wild,take_a_bow|blame_the_darts',**END),counts='darts')
    chain(N,'bar_sway','Sway to the music',walk('Near the music','music'),act('Sway','tap_along','look'),counts='jukebox')
    chain(N,'bar_laugh','Laugh till it hurts',act('Oh dear','belly_laugh','mate'))
    chain(N,'bar_time','Is that the time?',act('It cannot be','check_watch|stretch_yawn',''))

def dancing():
    D='night_dancing'
    MOVES='step_touch|robot|air_guitar|sprinkler|mow_the_lawn|big_fish|swing_the_hips|chicken|clap_along'
    chain(D,'dance_entrance','Take to the floor',act('Smarten up','smarten_up',''),walk('Onto the floor','floor'),scene('Ease into it','activity_groove step_touch|clap_along*1-2'),counts='dancing')
    chain(D,'dance_moves','Do your own moves',walk('Find some room','floor'),scene('Go for it','activity_groove '+MOVES+'*2-4,spin'),counts='dancing',company=True)
    chain(D,'dance_classics','The classics',walk('Find some room','floor'),scene('You never forget','activity_dance dance|disco_point|twist|raise_roof|sway|running_man*2-4'),counts='dancing',company=True)
    chain(D,'dance_together','Dance with somebody',walk('Onto the floor','floor'),share('Together','activity_groove_pair hip_bump|jive|copy_me*2-3'),counts='dancing')
    chain(D,'dance_show_off','Clear a space',walk('Middle of the floor','floor'),scene('Watch this','activity_groove spin,air_guitar|robot|sprinkler,spin,breather'),act('Thank you','flex_muscles|fist_pump','mate'),counts='dancing')
    chain(D,'dance_breather','Catch your breath',scene('Hands on knees','activity_groove breather'),act('Phew','mop_brow',''))
    chain(D,'dance_watch','Watch from the side',walk('Stand by the music','music'),act('Tap along','tap_along','look'),counts='jukebox')

def arcade():
    A='arcade_time'
    chain(A,'arcade_ready','Get ready to win',act('This is it','crack_knuckles|blow_on_your_hands',''))
    chain(A,'arcade_go','Have a go on something',act('Fingers ready','crack_knuckles|blow_on_your_hands',''),use('Pick a machine','@arcade','',**END),act('Well?','fist_pump|sulk|head_in_hands','look'),counts='arcade')
    chain(A,'arcade_slots','Try your luck',act('For luck','blow_on_your_hands',''),use('Spin','@slots','',**END),act('Well?','fist_pump|sulk|count_your_coins','look'),counts='slots')
    chain(A,'arcade_change','Count what is left',act('Two, four...','count_your_coins',''))
    chain(A,'arcade_watch','Look over somebody else\'s shoulder',walk('See how they are doing','people',1,no='end'),act('You want to go left','point_out|belly_laugh','mate'))

# ------------------------------------------------------------------ sports and games
def workout():
    W='workout'
    chain(W,'gym_warm_up','Warm up',act('Arms','windmill_arms|loosen_up',''),act('Legs','jog_on_the_spot|touch_your_toes',''),act('Everything','star_jumps|lunges',''),counts='gym',company=True)
    chain(W,'gym_circuit','Do a circuit',act('First','star_jumps|skip_rope|jog_on_the_spot',''),act('Second','squats|lunges|shadow_box',''),act('Third','press_ups|sit_ups|plank',''),act('And rest','mop_brow',''),maybe('Once more?',45,'energy'),act('Again','star_jumps|skip_rope|squats',''),act('And again','press_ups|sit_ups|plank',''),counts='gym',company=True)
    chain(W,'gym_box','Shadow boxing',act('Left, right','shadow_box',''),act('Float like a butterfly','shadow_box|skip_rope',''),act('Champion','flex_muscles',''),counts='gym')
    chain(W,'gym_skip','Skip',act('Mind the rope','skip_rope',''),maybe('Again?',60,'energy'),act('Faster','skip_rope',''),counts='gym')
    chain(W,'gym_floor','Floor work',act('Up, down','press_ups',''),act('Up, down','sit_ups',''),act('Hold it','plank',''),counts='gym')
    chain(W,'gym_yoga','Do some yoga',use('Take a mat','yoga_mat','step_on,stretch|squat|bend|balance*3-5,step_off',**END),counts='yoga')
    chain(W,'gym_flex','Admire yourself',act('Not bad','flex_muscles','mate'))
    chain(W,'gym_rest','Have a breather',act('Puff','mop_brow|touch_your_toes|loosen_up',''),walk('Walk it off','zone'))
    chain(W,'gym_cool_down','Cool down',act('Slowly','touch_your_toes|loosen_up',''),act('And breathe','deep_breath',''),counts='gym')

def tennis():
    T='tennis_match'
    chain(T,'tennis_warm_up','Warm up',act('Arms','windmill_arms|loosen_up',''),act('Keep the ball up','keep_the_ball_up|twirl_the_racket',''),counts='tennis',company=True)
    chain(T,'tennis_play','Play a few points',act('Ready','twirl_the_racket','mate'),use('Onto the court','tennis_net','',**END),act('Was that out?','fist_pump|sulk|mop_brow','mate'),counts='tennis')
    chain(T,'tennis_practise','Practise on your own',act('Keep the ball up','keep_the_ball_up',''),act('Again','keep_the_ball_up|twirl_the_racket',''),counts='tennis')
    chain(T,'tennis_rest','Sit out a game',use('The bench','court_bench','sit,chat,stand',**END))
    chain(T,'tennis_shake','Shake hands at the net',share('Well played','activity_social shake|five'),counts='tennis')

def golf():
    G='crazy_golf'
    chain(G,'golf_round','Play a round',use('Collect a club and ball','golf_kiosk','collect',remember='booth'),act('Line it up','line_up_a_putt','look',label='line'),
        use('Play the hole','golf_hole','address,putt,leave',ordered=True,label='hole',no='sums'),act('How was that?','fist_pump|head_in_hands|lean_on_your_putter|line_up_a_putt','look'),act('Write it down','fill_in_the_score',''),
        ('Chance','Next hole?','patience',{'chance':94,'rain':-17,'bias':.1,'max':4,'yes':'line','no':'sums'}),act('Add it all up','fill_in_the_score','',label='sums'),use('Hand it all back','$booth','return_gear',yes='end'),('Change','Leave the ball','drop golf_ball'),('Change','Leave the club','drop golf_putter'),counts='mini_golf',company=True)
    chain(G,'golf_wait','Lean on your putter',act('In your own time','lean_on_your_putter|check_watch','look'),counts='mini_golf')
    chain(G,'golf_practise','Practise a putt',act('Read the green','line_up_a_putt','look'),act('Hmm','lean_on_your_putter|line_up_a_putt','look'),counts='mini_golf')

def fair():
    F='fair'
    chain(F,'fair_limber','Limber up',act('Stand back','loosen_up|flex_muscles|windmill_arms',''))
    chain(F,'fair_archery','Shoot some arrows',act('Steady','practise_the_throw|loosen_up',''),use('Take the bow','archery_lane','',**END),act('Well?','fist_pump|sulk|win_a_teddy','mate'),counts='archery')
    chain(F,'fair_axes','Throw some axes',act('Practise the throw','practise_the_throw',''),use('Step up','axe_lane','',**END),act('Well?','fist_pump|sulk|win_a_teddy','mate'),counts='axe_throwing')
    chain(F,'fair_strength','Test your strength',act('Show them','flex_muscles','mate'),use('Take the mallet','high_striker','take_mallet,spit_on_hands,swing_feeble|swing_fair|swing_fair|ring_the_bell,swing_fair|ring_the_bell',**END),act('And the prize goes to','win_a_teddy|flex_muscles|head_in_hands','mate'),counts='strength')
    chain(F,'fair_prize','Hug the prize',act('Mine','win_a_teddy','mate'))

# ------------------------------------------------------------------ gentler things
def floral():
    F='floral_beauty'
    chain(F,'floral_smell','Smell the flowers',walk('Follow your nose','flowers',1,no='end'),act('Mmm','smell_the_flowers','look'),walk('And those','flowers',1),act('Mmm','smell_the_flowers|deep_breath','look'),counts='gardens',company=True)
    chain(F,'floral_photo','Photograph the flowers',walk('Find a good one','flowers',1,no='end'),act('Click','take_a_photo','look'),act('Closer','photograph_a_flower','look'),counts='gardens')
    chain(F,'floral_butterfly','Make friends with a butterfly',walk('Keep very still','flowers',1,no='end'),act('Hello, you','butterfly_on_a_finger',''),counts='butterflies')
    chain(F,'floral_sketch','Draw the flowers',walk('Find a subject','flowers',1,no='end'),act('Do a little drawing','sketch','look'),maybe('Another?',45,'patience'),act('A bit more shading','sketch','look'),counts='gardens')
    chain(F,'floral_posy','Help yourself to a flower or two',walk('Nobody looking?','flowers',1,no='end'),act('It would only have been wasted','pick_a_posy','look'),counts='gardens')
    chain(F,'floral_bench','Rest on a bench among the flowers',use('Sit down','@garden_seats','sit,people_watch|hum_a_tune|magazine|postcard*1-2,stand',**END),counts='garden_seats',company=True)
    chain(F,'floral_calm','Sit in the grass',walk('Somewhere soft','flowers'),scene('Cross-legged','activity_calm sit,breathe,reach_up|palms|twist,peek|breathe'),counts='gardens')
    chain(F,'floral_wander','Stroll through the garden',walk('Along the beds','flowers',3),act('Isn\'t it lovely','admire_view|deep_breath|point_out','look'),counts='gardens',company=True)
    chain(F,'floral_together','In the garden together',share('Come and see this','activity_garden_pair look_at_this|pose|give_flowers'),counts='gardens')
    chain(F,'floral_hammock','Lie in the hammock',use('Climb in','tree_hammock','climb_in,swing*2-3,doze,wake,climb_out',**END),counts='hammocks')

def quiet():
    Q='quiet_hour'
    for key,name,title,what in (('quiet_knit','Do some knitting','Knit one, purl one','knit*1-2,people_watch|nod_off'),('quiet_crossword','Do the crossword','Seven letters','puzzle*1-2,people_watch|hum_a_tune'),('quiet_postcard','Write some postcards','Wish you were here','postcard*2-3,people_watch'),('quiet_read','Read a magazine','Other people\'s kitchens','magazine*2-3'),('quiet_nap','Nod off in a chair','Just resting the eyes','magazine,nod_off*1-2')):
        chain(Q,key,name,use(title,SEATS,'sit,%s,stand'%what,**END),counts='armchairs')
    chain(Q,'quiet_hammock','Nap in the hammock',use('Climb in','tree_hammock','climb_in,swing*2,doze,wake,swing,climb_out',**END),counts='hammocks')
    chain(Q,'quiet_look','Look out at nothing much',act('Hm','admire_view|deep_breath|stretch_yawn','sea'))

def meal():
    M='long_meal'
    chain(M,'meal_smarten','Smarten up for dinner',act('Presentable','smarten_up',''),counts='dining')
    chain(M,'meal_menu','Study the menu',use('Take a seat','restaurant_chair','sit,read_menu*1-2,gaze,stand',**END),counts='dining')
    chain(M,'meal_eat','Eat',('Service','Fetch something','hunger',{'no':'end'}),('Service','Sit down to it','eat',{}),act('That hit the spot','pat_your_stomach',''),counts='dining')
    chain(M,'meal_linger','Linger over it',use('Stay at the table','restaurant_chair','sit,pat_stomach|gaze|chat*2-4,stand',**END),counts='dining',company=True)
    chain(M,'meal_drink','Another drink',('Service','To drink','thirst',{'no':'end'}),counts='dining')
    chain(M,'meal_toast','A toast',share('To us','activity_bar_fun cheers'),counts='dining')
    chain(M,'meal_full','Pat a full stomach',act('No more','pat_your_stomach',''))

def shopping():
    S='shopping'
    chain(S,'shop_browse','Look at everything',('Find','What have they got?','',{'models':'@gifts','no':'end'}),('Move','Go over','',{'no':'end'}),act('Look closer','peer_in','look'),act('Do I need it?','weigh_it_up','look'),counts='gifts')
    chain(S,'shop_window','Compare two things',walk('Along the shelves','zone'),act('This one or that one','weigh_it_up|peer_in',''),counts='gifts')
    chain(S,'shop_change','Count your change',act('That much?','count_your_coins',''))
    chain(S,'shop_bored','Wait while somebody else shops',act('Take your time','check_watch|stretch_yawn|sulk','mate'))

# ------------------------------------------------------------------ boats, nets and a market
def harbour():
    H='harbour_walk'
    chain(H,'hb_boats','Look at the boats',walk('Down to the boats','@harbour',1,no='end'),act('She is a beauty','admire_view|point_out','look'),walk('And that one','@harbour',1),act('You could live on that','point_out|tall_story|weigh_it_up','mate'),counts='harbour',company=True)
    chain(H,'hb_photo','Photograph something with a rope on it',walk('Find a good one','@harbour',1,no='end'),act('Hold it there','take_a_photo','look'),maybe('One more?',50),walk('From over here','@harbour',1),act('Click','take_a_photo','look'),counts='harbour')
    chain(H,'hb_peer','See what is in there',walk('What is that?','@harbour',1,no='end'),act('Something moved','peer_in','look'),act('Well, I never','belly_laugh|weigh_it_up|stretch_yawn','mate'),counts='harbour')
    chain(H,'hb_gulls','Feed the gulls',walk('To the edge','@harbour',1,no='end'),act('Here, birdies','throw_a_peanut','look'),act('That one had two','throw_a_peanut|point_out','look'),counts='harbour')
    chain(H,'hb_round','Walk all the way round',walk('Along the quay','@harbour',3,no='end'),act('Sea air','deep_breath|admire_view','look'),counts='harbour',company=True)
    chain(H,'hb_wave','Wave at a boat',walk('To the edge','@harbour',1,no='end'),act('Ahoy','wave_out_to_sea','look'),act('It is empty','sulk|belly_laugh','mate'),counts='harbour')
    chain(H,'hb_sketch','Draw the harbour',walk('Find a subject','@harbour',1,no='end'),act('Do a little drawing','sketch','look'),maybe('Another boat?',55,'patience'),act('Boats are harder than they look','sketch','look'),counts='harbour')
    chain(H,'hb_smell','Say something about the smell',act('Is that the fish?','deep_breath|point_out','mate'),counts='harbour')
    L='lantern_walk'
    chain(L,'ln_round','Round the harbour with everybody',walk('Off we go','@harbour',4,no='end'),act('Look at them all','admire_view|deep_breath','look'),walk('And on','@harbour',4),counts='harbour',company=True)
    chain(L,'ln_boats','Show the boats',walk('To the edge','@harbour',1,no='end'),act('Good night, boats','wave_out_to_sea|admire_view','look'),counts='harbour')
    M='market_morning'
    chain(M,'mk_look','Go along the stalls',walk('Start here','@market',2,no='end'),act('Hm','weigh_it_up|peer_in','look'),counts='market',company=True)
    chain(M,'mk_smell','Smell the fruit',walk('Follow your nose','@market',1,no='end'),act('Ripe','smell_the_flowers|peer_in','look'),act('Needs a day or two','weigh_it_up|point_out','mate'),counts='market')
    chain(M,'mk_change','Count your change',act('That much?','count_your_coins',''))
    chain(M,'mk_wait','Wait while somebody else shops',act('Take your time','check_watch|stretch_yawn|sulk','mate'))
    chain(M,'mk_gossip','Catch up',share('You never heard it from me','activity_bar_fun gossip|joke'),counts='market')
    chain(M,'mk_show','Show off a bargain',act('Guess how much','point_out|tall_story|fist_pump','mate'),counts='market')


# ------------------------------------------------------------------ a picnic
def picnic():
    G='a_picnic';RUG='picnic_blanket'
    chain(G,'pn_down','Sit down on the rug',use('There is room','picnic_blanket','sit,sandwich|tea|chat|lie_back|laugh*2-4,stand',**END),counts='picnics',company=True)
    chain(G,'pn_eat','Have something else',use('Just the one','picnic_blanket','sit,sandwich|tea*2-3,wasp,chat|laugh,stand',**END),counts='picnics',company=True)
    chain(G,'pn_sun','Lie in the sun',use('Five minutes','picnic_blanket','sit,lie_back,people_watch|hum_a_tune|lie_back*1-2,stand',**END),counts='picnics')
    chain(G,'pn_gate','Go and look at the cows',use('Lean','field_gate,field_fence','lean|gaze,nod|gaze',**END),act('Say what you think about cows','point_out|tall_story','mate'),counts='countryside')
    chain(G,'pn_horse','Say hello to a horse',use('Hello, you','loose_box','stroke|carrot*1-2',**END),act('It likes you. It likes carrots','point_out|pat_your_stomach','mate'),counts='countryside')
    chain(G,'pn_big','Say hello to something big',pet('Is it meant to be that warm?','stroke','horse|cow|sheep'),act('It leaned on you','tall_story|smarten_up','mate'),counts='countryside')
    chain(G,'pn_boot','Step in something',walk('The short way','zone'),act('It was not mud','step_in_something',''),act('Say nothing','look_at_the_sky|check_watch',''))
    chain(G,'pn_sky','Wonder about the weather',act('It was nice when you left','look_at_the_sky','mate'))
    chain(G,'pn_straw','Be rural',act('One lives here now','chew_a_straw',''))
# ------------------------------------------------------------------ a day on a farm
def farm():
    F='on_the_farm'
    chain(F,'fm_low','Pick some strawberries',walk('Out to the rows','@picking',1,no='end'),act('Right in the middle','pick_low','look'),act('One for the box','quality_control',''),maybe('A few more?',55),act('A few more','pick_low','look'),act('Look at the size of that','would_you_look_at_that','mate'),counts='picking')
    chain(F,'fm_high','Get some off the top',walk('Under the trees','@orchards',1,no='end'),act('Up on your toes','pick_high','look'),act('See what one is like','quality_control',''),act('It had a worm in it','step_in_something|tall_story','mate'),counts='orchards')
    chain(F,'fm_shop','Buy a jar of something from nobody',walk('Is there anybody there?','@farm_shop',1,no='end'),act('Look at all of it','weigh_it_up|look_down_your_nose|smell_the_flowers','look'),act('Put something in the tin','be_honest','look'),act('It was more or less right','look_at_the_sky|smarten_up',''),counts='farm_shop')
    chain(F,'fm_path','Find out where the path goes',walk('It went this way','zone',1),act('It is on the map','which_way','mate'),act('It is through the cow','point_out|sulk','mate'))
    chain(F,'fm_snap','Have your photo taken with something',pet('Say grass','photo','cow|sheep|horse|goat'),act('It had its eyes shut','look_at_your_photos|belly_laugh','mate'),counts='countryside')
    chain(F,'fm_sheep','Count the sheep',act('One. Two','point_out','look'),act('That one moved','look_at_the_sky|sulk',''),act('One','point_out|doze_standing',''))
def life_class():
    L='life_drawing'
    chain(L,'lc_paint','Paint the cow',use('She has moved','cow_easel','paint,measure_it|step_back,paint,not_quite|step_back|measure_it',**END),counts='painting')
    chain(L,'lc_again','Paint the other end',use('She has turned round','cow_easel','not_quite,paint*1-2,step_back',**END),act('Art','look_down_your_nose|take_a_bow_to_yourself',''),counts='painting')
    chain(L,'lc_look','Look at somebody else\'s',walk('Go and see','@painting',1,no='end'),act('Say nothing for a while','look_down_your_nose|weigh_it_up','look'),act('Say something','point_out|polite_applause|belly_laugh','mate'),counts='painting')
def field_yoga():
    Y='field_yoga'
    chain(Y,'fy_flow','Salute the sun',use('Mind what is on the mat','yoga_mat','step_on,stretch|bend|balance*3-5,step_off',**END),counts='yoga')
    chain(Y,'fy_sheep','Share a mat with a sheep',act('It is in your space','point_out|shoo_away|belly_laugh','mate'),use('Carry on','yoga_mat','step_on,balance|squat*2-3,step_off',**END),counts='yoga')
    chain(Y,'fy_still','Be at one with the field',scene('Cross-legged','activity_calm sit,breathe,palms|reach_up|twist*1-2,peek|breathe'),act('Something has been at one with your bag','stretch_yawn|sulk',''),counts='yoga')
# ------------------------------------------------------------------ a river
def river():
    """about is one of the things water/dip.gd knows how to do, or several. They do that first and then see how they feel."""
    R='river_day';DRY=[act('Rub down','towel_off|shake_out_sand','sea'),spot('Back to the towel','lie_down,bask|doze')]
    chain(R,'rv_settle','Put the towel down',spot('Somewhere flat, without a cow in it','lotion_legs|look_out,wiggle_toes|lie_back',no='end'),counts='sunbathing',company=True)
    chain(R,'rv_swim','Go in',act('Get ready for it','loosen_up|windmill_arms','sea'),swim('In','about about|back|splash|chat'),*DRY,counts='sea_swimming',company=True)
    chain(R,'rv_ring','Lie in a rubber ring',swim('Bottom first','about ring|about'),*DRY,counts='sea_swimming',company=True)
    chain(R,'rv_bed','Lie on something that floats',swim('Without getting the magazine wet','about bed|ring'),*DRY,counts='sea_swimming',company=True)
    chain(R,'rv_sticks','Diving sticks',swim('Three in, and no pushing','about sticks|handstand'),act('And that is why you have a cabinet','tall_story|fist_pump','mate'),*DRY,counts='sea_swimming',company=True)
    chain(R,'rv_jump','Jump in',act('Get ready for it','windmill_arms|deep_breath','sea'),swim('Mind your heads','about jump|splash|handstand'),*DRY,counts='sea_swimming',company=True)
    chain(R,'rv_swing','Have a go on the rope',swim('It has held worse','about swing|jump|about'),act('Did anybody see that?','fist_pump|tall_story','mate'),*DRY,counts='sea_swimming')
    chain(R,'rv_toe','Put a toe in',walk('Down to the water','shore',1,no='end'),act('Is it cold?','dip_a_toe','sea'),act('It is, rather','tall_story|look_at_the_sky','mate'),counts='shore',company=True)
    chain(R,'rv_skim','Skim stones',walk('Find a good one','shore',1,no='end'),act('Seven. Call it seven','skim_a_stone','sea'),act('And again','skim_a_stone|admire_view','sea'),counts='shore',company=True)
    chain(R,'rv_tan','Turn over at half time',spot('Front','lie_down,turn_over,toast',no='end'),spot('Back','lie_down,bask|doze'),counts='sunbathing')
    chain(R,'rv_read','Read on the bank',spot('The same page','prop_up,read*1-2,kick_feet,read',no='end'),counts='sunbathing')
    chain(R,'rv_sit','Watch everybody else go in',spot('You will go in a minute','hug_knees|wiggle_toes|look_out|wave|read_up*2-4',no='end'),counts='sunbathing')
    chain(R,'rv_lounger','Lie on a lounger',act('Lotion on','lotion_arms',''),use('Take a lounger','sun_lounger','sit,read|puzzle|postcard|people_watch,recline,shade,sleep,wake,sit_up,stand',**END),counts='sunbathing')
    chain(R,'rv_even','Do the other side',use('Take a lounger','sun_lounger','sit,recline,shade,sleep*1-2,wake,sit_up,stand',**END),counts='sunbathing')
    chain(R,'rv_rug','Have something off the rug',use('There is pie','picnic_blanket','sit,sandwich|tea|chat|lie_back|laugh*2-4,stand',**END),counts='picnics',company=True)
    chain(R,'rv_pack','Wring everything out',act('Shake it','towel_off|shake_out_sand','sea'),spot('Fold up the towel','pack',no='end'))
def angling():
    F='gone_fishing'
    chain(F,'af_sit','Sit down and be quiet',use('Good morning. Shh','angling_pitch','sit,watch_float,choose_a_maggot|flask,watch_float*1-2,a_bite,watch_float,stand',**END),counts='angling')
    chain(F,'af_bite','Nearly have one',use('He is down there','angling_pitch','sit,choose_a_maggot,watch_float,a_bite|nod_off,watch_float,a_bite,this_big,stand',**END),act('That was him','tall_story|look_at_the_sky',''),counts='angling')
    chain(F,'af_doze','Rest your eyes',use('Five minutes','angling_pitch','sit,watch_float,nod_off*1-2,flask,watch_float,stand',**END),counts='angling')
    chain(F,'af_tell','Tell somebody about it',act('It was this big','tall_story','mate'),act('Bigger','point_out|tall_story','mate'),counts='angling')
    chain(F,'af_stretch','Get the feeling back in something',act('Oof','stretch_yawn|feet_are_killing_you',''),act('He is still down there. You can tell','admire_view|look_at_the_sky','look'),counts='angling')
# ------------------------------------------------------------------ a garden party
def garden_party():
    G='tea_on_the_lawn'
    chain(G,'gp_arrive','Be introduced',share('How do you do','activity_garden_manners how_do_you_do'),counts='garden_party',company=True)
    chain(G,'gp_kiss','Greet somebody warmly',share('Mwah. Mwah.','activity_garden_manners air_kiss'),counts='garden_party')
    chain(G,'gp_table','See what there is to eat',use('To the table','long_tea_table','linger,cake|sandwich|tea|champagne',**END),act('Delicious','pat_your_stomach|look_down_your_nose',''),counts='garden_party',company=True)
    chain(G,'gp_tea','Take tea',use('A cup, and hold it properly','long_tea_table','tea|champagne',**END),counts='garden_party')
    chain(G,'gp_sip','Stand about with a glass',act('A sip','sip_champagne|sip_tea',''),act('And look at what everybody has on','look_down_your_nose|sip_champagne|raise_your_hat','mate'))
    chain(G,'gp_health','Drink somebody\'s health',share('Chink','activity_garden_manners chink'),counts='garden_party')
    chain(G,'gp_scandal','Repeat something shocking',share('You did not hear it from me','activity_garden_manners scandal'),maybe('There is more',55),share('And that is not all','activity_garden_manners scandal|chink'),counts='garden_party')
    chain(G,'gp_hats','Compare hats',share('Is that a real one?','activity_garden_manners compare_hats'),counts='garden_party')
    chain(G,'gp_mingle','Mingle',walk('Over to them','people',1,no='end'),act('Say something charming','raise_your_hat|curtsey|bow_low','mate'),act('Hear something dull','listen_through_a_trumpet|check_watch|doze_standing','mate'))
    chain(G,'gp_parasol','Take a turn with a parasol',walk('Somewhere to be seen','@garden_party',1),act('Twirl it','twirl_a_parasol',''),counts='garden_party')
    chain(G,'gp_warm','Be too warm',act('Goodness','fan_yourself|mop_brow',''))
    chain(G,'gp_deaf','Be deaf on purpose',act('Eh?','listen_through_a_trumpet','mate'))
    chain(G,'gp_notes','Put it all in a book',act('That will do for chapter nine','take_notes','mate'))
    chain(G,'gp_nose','Look down your nose',act('Hm','look_down_your_nose','mate'))
    chain(G,'gp_doze','Rest your eyes',act('Only for a moment','doze_standing',''))
    chain(G,'gp_important','Be important',act('Ahem','admire_your_own_chain|take_a_bow_to_yourself',''))
    chain(G,'gp_hat','Hold on to your hat',act('It was that or the wind','mind_your_hat|smarten_up',''))
    C='croquet_match'
    chain(C,'cq_choose','Choose a mallet',use('Not that one','croquet_stand','choose',**END),counts='croquet')
    chain(C,'cq_play','Play a shot',use('Line it up','croquet_hoop','through|hit_the_hoop|through|cheat',**END),act('Well?','polite_applause|fist_pump|look_down_your_nose','mate'),counts='croquet',company=True)
    chain(C,'cq_round','Go round the hoops',use('The first','croquet_hoop','through|hit_the_hoop',**END),use('The next','croquet_hoop','through|hit_the_hoop|cheat',**END),maybe('Another?',55),use('And another','croquet_hoop','through|hit_the_hoop|cheat',**END),counts='croquet')
    chain(C,'cq_watch','Watch somebody else cheat',walk('Get a good view','@croquet',1,no='end'),act('I saw that','look_down_your_nose|polite_applause|tall_story','look'),counts='croquet')
    chain(C,'cq_wait','Wait for your turn',act('Any time you like','check_watch|sip_tea|practise_the_throw',''))
    M='lost_in_the_hedges'
    chain(M,'mz_in','In we go',walk('It cannot be difficult','@topiary',2,no='end'),act('Left, I think','which_way','look'),counts='topiary',company=True)
    chain(M,'mz_on','Get lost',walk('Along here','@topiary',2,no='end'),act('We have been here before','which_way|peer_in|check_watch','look'),walk('Then this way','@topiary',1),act('Definitely before','which_way|head_in_hands','mate'),counts='topiary',company=True)
    chain(M,'mz_call','Call over the hedge',act('Is anybody there?','call_over_the_hedge',''),act('Nobody','sulk|call_over_the_hedge|which_way',''),counts='topiary')
    chain(M,'mz_look','Decide what it is meant to be',walk('What is that?','@topiary',1,no='end'),act('An elephant, or a teapot','weigh_it_up|take_a_photo|point_out','look'),counts='topiary')
    chain(M,'mz_out','Out, by accident',act('I knew where I was the whole time','fist_pump|look_down_your_nose|mop_brow','mate'))
    F='round_the_flower_show'
    chain(F,'fs_admire','Look along the entries',use('One after the other','show_table','admire,sniff|tut',**END),counts='flower_show',company=True)
    chain(F,'fs_judge','Judge them, unasked',use('Hm','show_table','tut,admire',**END),act('Put it in writing','take_notes','look'),counts='flower_show')
    chain(F,'fs_own','See how your own is doing',use('Second?','show_table','sniff,tut',**END),act('Second','sulk|head_in_hands|disapprove_of_a_rose','look'),counts='flower_show')
    chain(F,'fs_growing','Find fault with one still growing',walk('That one','flowers',1,no='end'),act('Greenfly','disapprove_of_a_rose|smell_the_flowers|peer_in','look'),counts='gardens')
    chain(F,'fs_clap','Clap for whoever won',act('Well done, I suppose','polite_applause','mate'))
    S='a_few_words'
    chain(S,'sp_practise','Go over it once more',act('Unaccustomed as I am','take_a_bow_to_yourself',''))
    chain(S,'sp_speak','Say a few words',use('Up you go','speech_stand','step_up,throat,speak,pages|throat,speak,applause,step_down',**END),act('I think that went well','admire_your_own_chain|bow_low','mate'),counts='speeches')
    chain(S,'sp_listen','Listen, more or less',walk('Near the front, but not too near','@speeches',1,no='end'),act('Look interested','polite_applause|doze_standing|listen_through_a_trumpet','look'),act('Is it over?','polite_applause|check_watch|doze_standing','look'),counts='speeches')
    chain(S,'sp_notes','Take it all down',walk('Within earshot','@speeches',1,no='end'),act('Word for word','take_notes','look'),counts='speeches')
    chain(S,'sp_clap','Clap at what might be the end',act('Hear, hear','polite_applause','look'))
    W='a_waltz'
    chain(W,'wz_listen','Listen to the quartet',walk('Over to the music','music',1,no='end'),act('Lovely','polite_applause|tap_along|fan_yourself','look'),counts='quartet')
    chain(W,'wz_ask','Ask somebody to dance',act('May I?','bow_low|curtsey','mate'),share('Round we go','activity_waltz waltz*1-2'),counts='quartet',company=True)
    chain(W,'wz_waltz','Waltz',share('One two three','activity_waltz waltz|waltz|waltz_badly,waltz'),counts='quartet')
    chain(W,'wz_sit_out','Sit one out',act('I shall sit this one out','fan_yourself|sip_champagne|look_down_your_nose',''))
    chain(W,'wz_clap','Applaud the band',walk('Nearer','music',1),act('Bravo','polite_applause','look'))


# ------------------------------------------------------------------ a day at the shops
def mall():
    S='round_the_shops';T='activity_shopping '
    chain(S,'ml_arrive','Find out where you are',use('You are here','mall_directory','look',**END),act('It is that way','which_way|point_out','mate'),counts='mall')
    chain(S,'ml_racks','Go through the rails',use('See what they have','clothes_rail','browse,hold_up,hold_up',**END),act('With what, though?','weigh_it_up',''),counts='mall',company=True)
    chain(S,'ml_try_on','Try something on',use('In behind the curtain','fitting_room','try_it_on,not_sure',**END),counts='mall')
    chain(S,'ml_suit','Ask somebody if it suits you',share('Be honest','activity_shopping does_it_suit_me'),counts='mall')
    chain(S,'ml_films','Argue about a film',use('There is nothing in','video_rack','browse|look_low,inspect',**END),act('Seen it','point_out|weigh_it_up|sulk','mate'),use('What about this one?','video_rack','inspect',**END),counts='mall',company=True)
    chain(S,'ml_case','Lean on the glass',use('Just looking','glass_counter,jewel_counter','browse,try_it',**END),act('Very nice','look_down_your_nose|weigh_it_up',''),counts='mall')
    chain(S,'ml_shades','Be somebody else for a minute',use('Who is that?','mall_cart','browse,inspect',**END),act('Nobody would know','smarten_up|flex_muscles',''),counts='mall')
    chain(S,'ml_booth','Four photographs',use('Squash in','photo_booth','four_for_a_pound',**END),act('That is not my face','look_at_your_photos',''),maybe('Show somebody',50),act('Look at this one','belly_laugh|point_out','mate'),counts='mall')
    chain(S,'ml_bags','Show what you got',share('Guess how much','activity_shopping compare_bags'),counts='mall')
    chain(S,'ml_park','Remember where the car is',share('It was by a tree','activity_shopping where_did_we_park'),counts='mall')
    chain(S,'ml_window','Look in the window',walk('Along the shops','@mall',1,no='end'),act('Not at that price','peer_in|weigh_it_up|tap_the_glass','look'),counts='mall',company=True)
    chain(S,'ml_wish','Wish for something',('Find','Over to the water','',{'models':'grand_fountain,courtyard_fountain','no':'end'}),('Move','Up to the edge','',{'no':'end'}),act('Do not say what','toss_a_coin','look'),counts='mall')
    chain(S,'ml_ride','Have a go on the elephant',use('Nobody is looking','kiddie_ride','ride',**END),act('Was anybody looking?','smarten_up|check_watch',''),counts='mall')
    chain(S,'ml_gum','Get some gum',use('The blue ones are best','gum_machines','turn',**END),act('Pop','blow_a_bubble',''),maybe('Bigger',55),act('Pop','blow_a_bubble','mate'),counts='mall')
    chain(S,'ml_ring','Ring home',use('Has he eaten?','pay_phones','ring_home',**END),act('He has not eaten','head_in_hands|weigh_it_up|check_watch',''),counts='mall')
    chain(S,'ml_row','Have it out with somebody on the telephone',use('I am in PUBLIC, Roger','pay_phones','argue',**END),act('There','smarten_up|deep_breath|sulk',''),counts='mall')
    chain(S,'ml_feet','Your feet are killing you',act('Ow','feet_are_killing_you',''),use('Sit down, just for a minute',SEATS,'sit,people_watch|hum_a_tune|magazine,stand',**END),counts='mall')
    chain(S,'ml_wait','Wait outside with the bags',act('She said two minutes','check_watch|stretch_yawn|sulk|feet_are_killing_you','mate'),counts='mall')
    chain(S,'ml_show','Hold up a bag',act('I got the last one','show_what_you_bought','mate'),counts='mall')
    F='at_the_pictures'
    chain(F,'fl_ticket','Get the tickets',use('Two for the one with the boat','ticket_booth','cannot_decide,buy',**END),act('Row F','weigh_it_up|point_out','mate'),counts='cinema',company=True)
    chain(F,'fl_popcorn','Have a bucket of popcorn',use('A bucket, please','popcorn_machine','treat',**END),act('Just to get the level down','eat_popcorn',''),counts='cinema',company=True)
    WATCH='watch_film|laugh_film|gasp_film|popcorn_film|watch_film'
    chain(F,'fl_watch','Watch the film',use('Shuffle along','cinema_seats','sit,watch_film,'+WATCH+'*3-5,watch_film,stand',**END),counts='cinema',company=True)
    chain(F,'fl_weep','Have a cry in the dark',use('It is the music','cinema_seats','sit,watch_film,cry_film,watch_film,cry_film,stand',**END),act('I have a cold','deep_breath|smarten_up',''),counts='cinema')
    chain(F,'fl_sleep','Sleep through it',use('Just resting your eyes','cinema_seats','sit,watch_film,nod_off,watch_film|popcorn_film,stand',**END),act('Very good. I liked the man','stretch_yawn','mate'),counts='cinema')
    chain(F,'fl_shush','Be annoyed by somebody',use('Some people','cinema_seats','sit,watch_film,shush_film,watch_film,shush_film,stand',**END),counts='cinema')
    chain(F,'fl_poster','Say what it is going to be like',walk('Over to the posters','@cinema',1,no='end'),act('He is in everything','point_out|tall_story|weigh_it_up','mate'),counts='cinema')
    chain(F,'fl_after','Say what it was like',act('The book was better','tall_story|belly_laugh|weigh_it_up|stretch_yawn','mate'),counts='cinema')
    P='just_looking'
    chain(P,'pp_look','Go round all of them',walk('Start with the noisy ones','@pets',1,no='end'),act('Look at his little face','tap_the_glass|peer_in','look'),walk('And that one','@pets',1),act('Oh, look','tap_the_glass|peer_in|point_out','look'),counts='pets',company=True)
    chain(P,'pp_talk','Teach one of them something',walk('Find one that listens','@pets',1,no='end'),act('Say hello. Say HELLO','tap_the_glass|point_out','look'),act('It said it','belly_laugh|fist_pump','mate'),counts='pets')
    chain(P,'pp_no','Explain why not',act('Because where would it sleep?','weigh_it_up|point_out|sulk','mate'),counts='pets')
    chain(P,'pp_snap','Photograph one of them',walk('Hold still','@pets',1,no='end'),act('It moved','take_a_photo','look'),counts='pets')


# ------------------------------------------------------------------ what each one is made of
BOOK={}
def pastime(id,name,description,icon,wear,minutes,when,place,things,tasks,suits,**k):
    """tasks: {part: {chain: weight}}. In Arrive and Leave the weight is how likely it is, out of 100.
    One that is in two parts has the higher of the weights in both."""
    lanes={}
    for part,rows in tasks.items():
        for c,w in rows.items():
            q=lanes.setdefault(c,{'enabled':True,'lane':part,'weight':w})
            if q['lane']!=part:q['lane']+=' '+part;q['weight']=max(q['weight'],w)
    BOOK[id]={'id':id,'name':name,'description':description,'icon':icon,'wear':wear,'minutes':list(minutes),'when':when,'place':place,'suits':suits,'things':things,
        'tasks':lanes,**k}

def files():
    pastime('beach_time','Beach time','A towel, the sea and nowhere to be.','bucket','swimming',(60,300),'morning midday afternoon',['sea_swimming'],
        {'sunbathing':45,'beach_food':55,'picnics':25,'bar':20,'hammocks':20,'garden_seats':8},
        {'Arrive':{'beach_settle':92},'Main':{'beach_swim':100,'beach_walk':70,'beach_paddle':55,'beach_castle':60,'beach_games':65,'beach_tan':60,'beach_roast':45,'beach_shells':30,'pt_ice_cream':45},'Easy':{'beach_doze':90,'beach_sit':85,'beach_read':70,'beach_hum':35,'beach_sand':14,'beach_sea_air':30,'pt_look_at_that':8,'pt_snap':16,'pt_snaps_together':16,'pt_quiet_sit':10},'Leave':{'beach_pack':90}},
        {'fun':.5,'pleasant':.4,'energy':.2,'modesty':-.4},fair=True,most=6,share=80,at_least=3,ground='beach')
    pastime('pool_time','Pool time','Lengths, loungers and a bit of splashing.','swim','swimming',(60,240),'morning midday afternoon',['swimming'],
        {'sunbathing':80,'swimming':40,'diving':30,'bar':15,'beach_food':20},
        {'Arrive':{'pool_lounger':45,'pool_edge':30},'Main':{'pool_swim':100,'pool_edge':65,'pool_dip':50,'pool_dive':40,'pool_ball':40,'pt_ice_cream':40},'Easy':{'pool_nap':80,'pool_lounger':90,'pt_snap':10,'pt_stretch':10,'pt_wander':12,'pt_look_at_that':8},'Leave':{'pool_pack':40}},
        {'energy':.4,'fun':.4,'modesty':-.4},fair=True,most=6,share=75,at_least=3)
    pastime('hot_tub_soak','Hot tub','Bubbles, with or without company.','hottub','swimming',(45,120),'',['hot_tub'],
        {'hot_tub':70,'garden_seats':12},{'Arrive':{'tub_test':70},'Main':{'tub_soak':100,'tub_bubbles':60},'Easy':{'tub_cool':50,'pt_sit':30,'pt_breathe':20}},
        {'energy':-.3,'pleasant':.4,'sociability':.3,'modesty':-.5},most=4,share=70)
    pastime('spa_day','Spa day','Be kneaded, wrapped, painted and left alone.','slippers','relaxing',(120,300),'morning midday afternoon',['massage','mud_bath','beauty','hair'],
        {'massage':100,'mud_bath':90,'beauty':60,'hair':45,'hot_tub':50,'armchairs':30,'yoga':20},
        {'Arrive':{'spa_unwind':45},'Main':{'spa_mud':80,'spa_make_up':45,'spa_dryer':40},'Easy':{'spa_wait':60,'spa_unwind':45,'spa_couch':45,'spa_mirror':15,'pt_breathe':20},'Leave':{'spa_mirror':80}},
        {'spending':.5,'pleasant':.6,'patience':.3,'energy':-.2},most=3,share=60)
    pastime('night_at_the_bar','A night at the bar','Good company and one more for the road.','cocktail','formal',(60,300),'evening night',['bar','bar_tables'],
        {'bar':100,'bar_tables':90,'bar_games':60,'jukebox':35,'bar_meals':30,'slots':12,'darts':50},
        {'Arrive':{'bar_entrance':75},'Main':{'bar_cheers':70,'bar_joke':65,'bar_gossip':55,'bar_song':45,'bar_darts':70,'bar_story':40,'bar_peanut':25},'Easy':{'bar_sway':40,'bar_laugh':20,'bar_time':10,'bar_peanut':15,'pt_people':25},'Leave':{'bar_time':50}},
        {'sociability':.7,'fun':.4,'spending':.3},most=6,share=80,at_least=4)
    pastime('night_dancing','Dancing','Every move they have, in no order.','disco','formal',(60,180),'evening night',['dancing'],
        {'dancing':35,'jukebox':45,'bar':30},
        {'Arrive':{'dance_entrance':90},'Main':{'dance_moves':100,'dance_classics':80,'dance_together':90,'dance_show_off':35},'Easy':{'dance_breather':50,'dance_watch':60,'bar_sway':20,'bar_joke':12},'Leave':{'dance_breather':50}},
        {'energy':.4,'fun':.6,'sociability':.4,'modesty':-.2},most=6,share=80,at_least=1)
    pastime('arcade_time','Arcade','Flashing lights and small change.','arcade','',(30,180),'',['arcade','slots'],
        {'arcade':100,'slots':60,'bar_games':45,'jukebox':8},
        {'Arrive':{'arcade_ready':60},'Main':{'arcade_go':100,'arcade_slots':50},'Easy':{'arcade_change':40,'arcade_watch':45,'pt_tap_along':15,'pt_stretch':8},'Leave':{'arcade_change':60}},
        {'fun':.6,'spending':.3,'patience':-.2},most=4,share=65,at_least=2)
    pastime('workout','Workout','Working off yesterday and making room for tonight.','dumbbell','sports',(30,90),'morning midday afternoon',['gym','yoga'],
        {'gym':100,'yoga':50},
        {'Arrive':{'gym_warm_up':90},'Main':{'gym_circuit':55,'gym_box':35,'gym_skip':35,'gym_floor':35,'gym_yoga':50},'Easy':{'gym_rest':60,'gym_flex':35},'Leave':{'gym_cool_down':80}},
        {'energy':.9,'patience':.2},most=3,share=50)
    pastime('tennis_match','Tennis','Best of three, or until somebody sulks.','racket','sports',(60,120),'morning midday afternoon evening',['tennis'],
        {'tennis':100,'garden_seats':12},
        {'Arrive':{'tennis_warm_up':90},'Main':{'tennis_play':100,'tennis_practise':18},'Easy':{'tennis_rest':50,'tennis_practise':25,'gym_rest':20},'Leave':{'tennis_shake':80}},
        {'energy':.7,'fun':.3,'rules':.2},fair=True,most=4,share=85)
    pastime('crazy_golf','Crazy golf','Five holes, in order, with a score card.','golf','',(45,90),'morning midday afternoon',['mini_golf'],
        {'mini_golf':5},{'Main':{'golf_round':100},'Easy':{'golf_wait':50,'golf_practise':35,'pt_look_at_that':20,'pt_snap':12},'Leave':{'golf_wait':20}},
        {'patience':.4,'fun':.4,'rules':.2},fair=True,most=4,share=85,at_least=2)
    pastime('fair','All the fun of the fair','Arrows, axes, mallets and candyfloss.','strongman','',(30,90),'midday afternoon evening',['archery','axe_throwing','strength'],
        {'archery':40,'axe_throwing':40},
        {'Arrive':{'fair_limber':70},'Main':{'fair_archery':90,'fair_axes':90,'fair_strength':90,'pt_candyfloss':45,'pt_ice_cream':25},'Easy':{'pt_wander':20,'pt_people':30,'pt_candyfloss':30,'pt_snap':15},'Leave':{'fair_prize':35}},
        {'adventure':.7,'fun':.5,'temper':.2},fair=True,most=5,share=75)
    pastime('floral_beauty','Enjoy floral beauty','Flowers, butterflies and somewhere to sit and look at them.','flower','relaxing',(30,180),'morning midday afternoon evening',['gardens','butterflies'],
        {'garden_seats':55,'hammocks':40},
        {'Arrive':{'floral_wander':70},'Main':{'floral_smell':100,'floral_photo':75,'floral_butterfly':70,'floral_sketch':60,'floral_wander':70,'floral_together':60,'floral_posy':18},'Easy':{'floral_bench':100,'floral_calm':40,'floral_hammock':40,'pt_breathe':25,'pt_snaps_together':15}},
        {'pleasant':.8,'patience':.4,'energy':-.1},fair=True,most=4,share=70,at_least=4)
    pastime('harbour_walk','A turn round the harbour','Boats, nets, gulls and an opinion about each.','ship','',(30,150),'morning midday afternoon evening',['harbour'],
        {'garden_seats':38,'treats':25,'bar_tables':18,'beach_food':25},
        {'Arrive':{'hb_round':60},'Main':{'hb_boats':100,'hb_photo':70,'hb_peer':60,'hb_gulls':65,'hb_round':60,'hb_wave':35,'hb_sketch':35,'pt_ice_cream':40},'Easy':{'pt_sit':90,'hb_smell':25,'pt_people':35,'pt_snaps_together':35,'pt_look_at_that':25,'pt_breathe':25,'pt_wander':25},'Leave':{'pt_snap':35}},
        {'pleasant':.4,'adventure':.4,'patience':.3},fair=True,most=6,share=75,at_least=5)
    pastime('lantern_walk','The lantern walk','All the way round with a light on a stick. Nobody knows who started it.','candle','',(40,100),'evening',['harbour'],
        {'beach_food':10},
        {'Arrive':{'ln_round':100},'Main':{'ln_round':100,'ln_boats':25},'Easy':{'hb_smell':10,'pt_look_at_that':25}},
        {'sociability':.4,'pleasant':.4,'fun':.2},most=6,share=90,at_least=8,brings=['walking_lantern|Moon','walking_lantern|Fish','walking_lantern|Star'])
    pastime('market_morning','Round the market','Prodding things, mostly, and coming home with a jug.','shopping','',(30,120),'morning midday afternoon',['market'],
        {'market':90,'gifts':45,'treats':25,'beach_food':25},
        {'Arrive':{'mk_look':75},'Main':{'mk_look':60,'mk_smell':50,'mk_show':25,'mk_gossip':45,'pt_ice_cream':20},'Easy':{'mk_change':25,'mk_wait':40,'pt_people':35,'pt_look_at_that':20,'pt_sit':35,'pt_wander':20},'Leave':{'mk_show':50}},
        {'spending':.5,'sociability':.4,'fun':.2},fair=True,most=6,share=70,at_least=3)
    pastime('quiet_hour','A quiet hour','A chair, a flask and being left alone.','book','',(30,120),'morning midday afternoon evening',['armchairs','garden_seats'],
        {'armchairs':25,'garden_seats':20,'hammocks':35,'coffee':25},
        {'Main':{'quiet_crossword':80,'quiet_knit':70,'quiet_postcard':60,'quiet_read':90},'Easy':{'quiet_nap':80,'quiet_hammock':50,'quiet_look':20,'pt_quiet_sit':12}},
        {'sociability':-.7,'patience':.6,'energy':-.5},most=2,share=30)
    pastime('long_meal','A long meal','Three courses and no hurry.','plate','formal',(45,120),'midday evening',['dining'],
        {'dining':20,'bar':20},
        {'Arrive':{'meal_smarten':50,'meal_menu':85},'Main':{'meal_eat':100,'meal_drink':45,'meal_toast':40},'Easy':{'meal_linger':100,'meal_full':25,'pt_tap_along':12},'Leave':{'meal_full':70}},
        {'spending':.4,'sociability':.4,'patience':.3},most=5,share=90,at_least=2)
    pastime('shopping','Shopping','Buying a stick of rock for everybody at home.','shopping','',(20,60),'morning midday afternoon',['gifts'],
        {'gifts':100},{'Main':{'shop_browse':80,'shop_window':40},'Easy':{'shop_change':30,'shop_bored':35,'pt_look_at_that':10},'Leave':{'shop_change':40}},
        {'spending':.9,'patience':.2},most=3,share=60,at_least=2)
    pastime('tea_on_the_lawn','A garden party','Tea, champagne, enormous hats and what everybody thinks of them.','champagne','',(60,240),'midday afternoon evening',['garden_party'],
        {'garden_party':70,'garden_seats':35,'flower_show':20,'croquet':14},
        {'Arrive':{'gp_arrive':80,'gp_kiss':35},'Main':{'gp_table':100,'gp_scandal':90,'gp_hats':60,'gp_health':55,'gp_mingle':70,'gp_kiss':35,'gp_parasol':30,'gp_notes':22,'gp_important':16},'Easy':{'gp_sip':90,'gp_tea':45,'gp_warm':35,'gp_nose':40,'gp_deaf':25,'gp_doze':22,'gp_hat':25,'pt_sit':45,'pt_people':25},'Leave':{'gp_kiss':60}},
        {'sociability':.7,'spending':.4,'rules':.2,'energy':-.2},fair=True,most=6,share=85,at_least=3,brings=['']*7+['lace_parasol|Blush|mara','lace_parasol|Ivory|mara','lace_parasol|Sky|mara','lace_parasol|Lemon|mara','champagne_flute|Default'])
    pastime('croquet_match','Croquet','A quiet game, played by people who will never forgive each other.','gavel','',(40,120),'morning midday afternoon',['croquet'],
        {'croquet':45,'garden_seats':15},
        {'Arrive':{'cq_choose':85},'Main':{'cq_play':100,'cq_round':90},'Easy':{'cq_watch':60,'cq_wait':45,'gp_nose':25,'pt_sit':25},'Leave':{'gp_sip':30}},
        {'rules':.4,'temper':.3,'patience':.3,'fun':.2},fair=True,most=4,share=85,at_least=3)
    pastime('lost_in_the_hedges','Lost in the hedges','In is easy. Everybody says so, later.','maze','',(25,90),'morning midday afternoon evening',['topiary'],
        {'garden_seats':12},{'Arrive':{'mz_in':95},'Main':{'mz_on':100,'mz_look':70,'mz_call':45},'Easy':{'mz_call':30,'pt_look_at_that':20,'pt_sit':15},'Leave':{'mz_out':80}},
        {'adventure':.6,'fun':.4,'patience':.3},most=4,share=80,at_least=4)
    pastime('round_the_flower_show','The flower show','Other people\'s roses, and what is wrong with them.','flower','',(25,75),'morning midday afternoon',['flower_show'],
        {'flower_show':60,'garden_seats':15},{'Arrive':{'fs_admire':80},'Main':{'fs_admire':90,'fs_judge':60,'fs_own':45,'fs_growing':40},'Easy':{'fs_clap':35,'fs_growing':30,'gp_sip':25,'gp_nose':25},'Leave':{'fs_clap':40}},
        {'patience':.5,'rules':.4,'pleasant':.2},fair=True,most=4,share=70,at_least=1)
    pastime('a_few_words','A few words','Somebody says them. Everybody else is very good about it.','microphone','',(20,60),'midday afternoon evening',['speeches'],
        {'garden_seats':10},{'Arrive':{'sp_practise':35},'Main':{'sp_speak':60,'sp_listen':100,'sp_notes':25},'Easy':{'sp_clap':60,'gp_doze':40,'gp_deaf':25,'gp_sip':30},'Leave':{'sp_clap':90}},
        {'rules':.4,'sociability':.4,'patience':.4},fair=True,most=6,share=80,at_least=1)
    pastime('a_picnic','A picnic','A rug, a pie, and a wasp that has been waiting since May.','picnic','',(45,180),'midday afternoon evening',['picnics'],
        {'picnics':80,'countryside':35,'garden_seats':8},
        {'Arrive':{'pn_sky':50,'pn_down':70},'Main':{'pn_down':100,'pn_eat':80,'pn_gate':40,'pn_horse':25,'pt_fetch':75,'pt_fuss':70,'pn_big':35},'Easy':{'pn_sun':90,'pn_straw':25,'pn_sky':25,'pn_boot':14,'pt_look_at_that':20,'pt_snap':15},'Leave':{'pn_gate':35,'pn_boot':20}},
        {'pleasant':.4,'patience':.3,'adventure':.2,'spending':-.3},most=4,share=85,at_least=1)
    pastime('river_day','A day on the river','A rope, a rubber ring, and a good look at everybody\'s legs.','swim','swimming',(60,300),'morning midday afternoon',['sea_swimming'],
        {'sunbathing':75,'picnics':45,'beach_food':25,'garden_seats':8},
        {'Arrive':{'rv_settle':60,'rv_swim':30},'Main':{'rv_swim':70,'rv_ring':100,'rv_bed':95,'rv_sticks':60,'rv_jump':65,'rv_swing':75,'rv_toe':22,'rv_skim':25,'rv_rug':30,'rv_lounger':80,'pt_ice_cream':30},'Easy':{'rv_ring':45,'rv_even':85,'rv_tan':45,'rv_read':35,'rv_sit':45,'rv_rug':30,'pt_snap':10,'pt_look_at_that':12},'Leave':{'rv_pack':90}},
        {'fun':.5,'adventure':.3,'pleasant':.3,'modesty':-.4},most=6,share=85,at_least=3,ground='bank')
    pastime('on_the_farm','A day on the farm','Strawberries, a cow, and a shop with nobody in it.','wellies','',(60,300),'morning midday afternoon evening',['picking','farm_shop','countryside'],
        {'countryside':45,'picnics':30,'garden_seats':14},{'Arrive':{'fm_path':55},'Main':{'fm_low':100,'fm_high':75,'fm_shop':70,'fm_snap':55,'pn_gate':45,'pn_horse':45,'pn_big':30,'pt_fuss':35,'pt_fetch':25},'Easy':{'fm_path':35,'fm_sheep':25,'pn_boot':25,'pn_straw':30,'pt_sit':55,'pt_people':25,'pt_snap':15,'pn_sky':15},'Leave':{'fm_shop':60}},
        {'pleasant':.4,'adventure':.3,'energy':.2},fair=True,most=4,share=85,at_least=5,brings=['']*4+['jam_jar|Strawberry','jam_jar|Honey','punnet|Strawberries','punnet|Plums','pork_pie|Default'])
    pastime('life_drawing','Life drawing','There is a model. She is a Friesian, and she will not hold still.','paintbrush','',(60,240),'morning midday afternoon',['painting'],
        {'painting':100},{'Arrive':{'lc_paint':90},'Main':{'lc_paint':100,'lc_again':60},'Easy':{'lc_look':45,'pt_stretch':15},'Leave':{'lc_look':50}},
        {'patience':.5,'fun':.2,'energy':-.2},fair=True,most=3,share=80,at_least=1)
    pastime('field_yoga','Yoga, with sheep','Stretching, in a field, with company.','yoga','sports',(45,120),'morning midday afternoon evening',['yoga'],
        {'yoga':60},{'Arrive':{'fy_flow':90},'Main':{'fy_flow':100,'fy_sheep':60},'Easy':{'fy_still':70,'pt_stretch':20},'Leave':{'fy_still':60}},
        {'energy':.5,'patience':.3,'fun':.2},fair=True,most=4,share=85,at_least=3,outdoors=True)
    pastime('gone_fishing','Gone fishing','A stool, a flask, and something down there that is cleverer than you are.','fishingrod','',(90,420),'morning midday afternoon evening',['angling'],
        {'angling':100},{'Arrive':{'af_sit':90},'Main':{'af_sit':100,'af_bite':90,'af_doze':45},'Easy':{'af_stretch':30,'af_tell':35},'Leave':{'af_tell':60}},
        {'patience':.7,'energy':-.3,'sociability':-.4},most=1,share=100,at_least=1)
    pastime('a_waltz','A waltz or two','A string quartet and somebody\'s foot.','violin','',(30,120),'afternoon evening night',['quartet'],
        {'garden_seats':15,'garden_party':15},{'Arrive':{'wz_listen':90},'Main':{'wz_ask':90,'wz_waltz':100,'wz_listen':35},'Easy':{'wz_sit_out':60,'wz_clap':40,'gp_sip':25},'Leave':{'wz_clap':90}},
        {'fun':.4,'sociability':.4,'pleasant':.3},fair=True,most=6,share=85,at_least=3)
    pastime('round_the_shops','Round the shops','Looking at everything, and going home with a bag of something else.','shopping','',(60,240),'morning midday afternoon evening',['mall'],
        {'mall':55,'gifts':30,'treats':30,'beach_food':30,'food':10,'garden_seats':20,'beauty':12,'hair':12,'arcade':14,'pets':16},
        {'Arrive':{'ml_arrive':70,'ml_window':50},'Main':{'ml_racks':90,'ml_try_on':70,'ml_films':70,'ml_case':65,'ml_shades':50,'ml_booth':45,'ml_window':80,'ml_suit':45,'ml_bags':45,'ml_ride':16,'ml_wish':30,'pp_look':35},'Easy':{'ml_feet':70,'ml_wait':55,'ml_gum':40,'ml_ring':25,'ml_row':10,'ml_show':45,'pt_people':35,'pt_sit':55,'pt_look_at_that':20},'Leave':{'ml_park':75,'ml_show':40}},
        {'spending':.7,'sociability':.3,'fun':.2},most=6,share=80,at_least=5,brings=['']*3+['gift_bag|Default'])
    pastime('at_the_pictures','At the pictures','A bucket of popcorn and two hours in the dark with strangers.','popcorn','',(60,150),'midday afternoon evening night',['cinema'],
        {'cinema':40,'treats':20},
        {'Arrive':{'fl_ticket':90,'fl_popcorn':70,'fl_poster':30},'Main':{'fl_watch':100,'fl_weep':22,'fl_sleep':25,'fl_shush':18},'Easy':{'fl_popcorn':20,'fl_poster':15},'Leave':{'fl_after':90}},
        {'fun':.4,'patience':.3,'energy':-.3},most=6,share=90,at_least=2)
    pastime('just_looking','Looking in the pet shop','Nobody is buying anything. Nobody is to give it a name.','parrot','',(15,50),'morning midday afternoon',['pets'],
        {'pets':8,'garden_seats':12},{'Main':{'pp_look':100,'pp_talk':55,'pp_snap':30},'Easy':{'pp_no':60,'pt_look_at_that':20},'Leave':{'pp_no':70}},
        {'pleasant':.6,'patience':.2},most=4,share=65,at_least=3)


if __name__=='__main__':
    for f in (anywhere,beach,pool,hot_tub,spa,bar,dancing,arcade,workout,tennis,golf,fair,floral,quiet,meal,shopping,harbour,garden_party,picnic,river,farm,life_class,field_yoga,angling,mall,files):f()
    if OUT.exists():shutil.rmtree(OUT)
    for folder,d in CHAINS.values():
        at=OUT/folder;at.mkdir(parents=True,exist_ok=True);(at/(d['id']+'.beh')).write_text(json.dumps(d,indent=1,ensure_ascii=False)+'\n')
    (ROOT/'pastimes').mkdir(exist_ok=True)
    for d in BOOK.values():(ROOT/'pastimes'/(d['id']+'.json')).write_text(json.dumps(d,indent=1,ensure_ascii=False)+'\n')
    # Everything asked for exists, and everything there is gets used.
    used={c for d in BOOK.values() for c in d['tasks']}
    print(len(BOOK),'pastimes,',len(CHAINS),'chains. Missing:',sorted(used-set(CHAINS)),'Unused:',sorted(set(CHAINS)-used))
