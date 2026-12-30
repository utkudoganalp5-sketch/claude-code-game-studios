import json,hashlib,shutil,os
R='/home/user/claude-code-game-studios/'; src=json.load(open(R+'assets/data/chapter_1.json')); T={t['id']:t for t in src['traces']}
F,K,C,H,B=0,1,2,3,4 # foot, knee, claw, hem, bottle
def steps(x0,z0,n,dx,ang=0,wide=.08,kind=F,first=0): return [[round(x0+i*dx,2),round(z0+(wide if (i+first)%2 else -wide),2),ang,kind,(i+first)%2] for i in range(n)]
def read(id,place,x,marks,clues,wall=None):
    t=T[id]; out=dict(place=place,x=x,title=t['title'],options=t['options'],correct=t['correct'],no=t['no'],truth=t['truth'],marks=marks,clues=clues)
    if wall is not None: out['wall']=wall
    return out
R1={
 'bedside':read('bedside','camp',-1.4,[[-1.12,.29,0,K,0],[-1.12,.55,0,K,1]]+steps(-.62,.42,6,.40),[[-1.12,.42,'Knees, pressed deep: he sat here for hours'],[.6,.42,'Small, careful steps']],1.6),
 'well':read('well','well',.6,[[-1.15,.22,90,K,0],[-.85,.22,90,K,1],[-.35,.16,20,B,0]]+steps(.15,.46,5,.36,0,.09),[[-1.0,.22,'Knees at the rim'],[-.35,.16,'Where a waterskin lay. Dry sand'],[1.0,.46,'Dragging feet']],3.0),
 'bridge':read('bridge','well',22.0,steps(-1.35,.40,8,.27,0,.05)+[[.55,.12,0,H,0]],[[-.7,.42,'One foot on every plank'],[.75,.2,'The rope is worn where a hand held it']]),
 'caravan':read('caravan','rest',.6,[[-.75,.34,0,F,0],[-.75,.52,0,F,1],[.75,.43,180,H,0],[.02,.46,10,B,0]]+steps(-1.6,.43,2,.4),[[-.75,.43,"Eli's feet, close together"],[.02,.46,'The mark of a small bottle'],[.75,.43,'Someone in a long robe, right in front of him']],5.0),
 'plate':read('plate','rest',9.0,steps(-1.35,.42,4,.42)+[[.55,.33,0,F,0],[.58,.50,0,F,1],[.50,.35,12,F,0],[.53,.53,-14,F,1],[.62,.31,-8,F,0]],[[-.6,.42,'He walked straight up to it'],[.55,.43,'Print on top of print: he stood here for a long time']]),
 'lure':read('lure','rest',33.2,steps(-1.3,.36,4,.72,0,.07)+steps(-1.55,.62,4,.62,0,.11,C),[[.15,.36,'Long strides: he was running'],[-.9,.66,'Claws, always behind him']])}
hint={
 'move':['move','Left thumb: walk. Push further to run.'],'near':['interact','Tap the footprint to read the tracks.'],'unread':['interact','There are tracks here you have not read yet.'],
 'jump':['jump','The arrow jumps. Hold it to jump higher.'],'quiet':['quiet','Walk softly. It can hear you.'],'fight':['sun',"It won't fall in the dark. Lure it into the light, then strike."],
 'through':['roll','Arms up? Roll through it, then strike.'],'counter':['attack','It stumbles! Strike now.'],'roll':['roll','Too low to walk under. Roll.'],
 'stone':['move','The stone with the eye can be moved. Push it, and climb.'],'slab':['jump',"Dry crust won't hold you for long. Keep moving."],'light':['sun','Sand only carries you in the light. Let the shadow pass, then cross.'],
 'plate':['interact','The gate needs weight on the stone. Eli stood there once. Read his tracks.'],'gate':['sun','He holds the gate as long as he stands in the light. Go!'],
 'howl':['wind',"While the wind howls, nothing hears your steps. Walk then. Wait when it's quiet."],'lure':['interact','Two of them bar the way. Read the tracks.'],'pass':['quiet','They chase his sand figure. Let them pass, then go.'],
 'giant':['sun','Wait until it steps into the light, then strike. When the ground shakes, jump.'],'climb':['jump','Climb out. The caravan is close.'],'follow':['move','Follow him.']}
places=dict(
 camp=dict(goal='Find out where Eli went',start=[-2.9,0],end=27.6,next='well',back=[[-2.9,0],[11.0,0],[23.0,0]],guide=[[9.6,'jump'],[23.2,'roll']],shafts=[-5.6,.9,7.2,11.6,21.9]),
 well=dict(goal="Follow Eli's tracks east",start=[-7.5,0],end=35.6,next='rest',back=[[-7.5,0],[3.4,0],[14.9,0],[20.9,0],[31.3,0]],guide=[[4.0,'stone'],[14.7,'slab']],shafts=[-4,2.6,7.4,14.6,21.5,32]),
 rest=dict(goal='Where did the caravan stop?',start=[-8.0,0],end=44.2,next='court',back=[[-8.0,0],[6.4,0],[14.9,0],[31.9,0]],guide=[[6.8,'plate'],[15.4,'howl'],[31.8,'lure'],[40.0,'roll']],shafts=[-4.6,.8,9.0,21.5,26.5,32.5,43]),
 court=dict(goal='Follow the caravan',start=[-6.8,0],end=34.2,next='',back=[[-6.8,0],[-3.0,0],[26.0,2.0]],guide=[],shafts=[-1,3,10,17.4,28,36]))
for k in ('bedside','well','caravan'): R1[k]['memory'] = True # the hero steps back and watches
json.dump(dict(places=places,readings=R1,hints=hint),open('data/chapter.json','w'),ensure_ascii=False,indent=1)
