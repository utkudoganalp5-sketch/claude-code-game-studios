import json,hashlib,shutil,os
R='/home/user/claude-code-game-studios/'; src=json.load(open(R+'assets/data/chapter_1.json')); T={t['id']:t for t in src['traces']}
F,K,C,H,B,W,P,N=0,1,2,3,4,5,6,7 # foot, knee, claw, hem, bottle, wheel, pan, hand
T.update({t['id']:t for t in json.load(open(R+'assets/data/chapter_2.json'))['traces']})
T.update({t['id']:t for t in json.load(open(R+'assets/data/chapter_3.json'))['traces']})
T4={t['id']:t for t in json.load(open(R+'assets/data/chapter_4.json'))['traces']}; T4['lastgate']=T4.pop('gate'); T.update(T4)
T['roof'].update(options=['He carried her up. Then they went down, each alone','She climbed up first and called for him','They lived up here together'],correct=0,no=['','Her feet start on top of the hollow. She lay here before she walked.','One way up, two ways down. Nobody stayed.'])
T['climb'].update(options=['The little one climbed out by himself','They both waited there to be found','Eli came down alone and carried him up'],correct=2,no=['Only the first hollow is small. Nothing small ever left it on foot.','The deep steps go straight to the wall. Nobody waited.',''])
T['trail'].update(options=['He ran ahead of the caravan','He fell, and they put him on a cart','He turned back towards home'],correct=1,no=['He was on his knees. He could not have run another step.','','If he turned back, where are the tracks leading home?'])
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
R1.update({
 'trail':read('trail','road',.6,steps(-1.5,.42,3,.36)+[[-.3,.34,0,K,0],[-.3,.52,0,K,1]]+[[.35+.5*i,z,0,W,0] for i in range(4) for z in (.12,.80)]+[[.55,.46,180,F,0],[.60,.60,180,F,1]],[[-.3,.43,'His knees: he fell'],[.58,.53,'Big feet, right in front of him'],[1.4,.80,'Wheels, pressed deep']],3.6),
 'ledge':read('ledge','road',16.6,[[-1.2+.42*i,.32+(.22 if (i//2)%2 else 0),0,N if i%2 else K,i//2%2] for i in range(6)]+[[-.2+.5*i,.78,0,W,0] for i in range(3)],[[-.6,.42,'Hands, then knees, again and again'],[.4,.78,'A rope, pulled tight']]),
 'scales':read('scales','market',31.0,[[-.75,.42,0,P,0],[.75,.42,0,P,0],[-.78,.34,0,F,0],[-.74,.52,0,F,1],[1.15,.42,180,H,0]],[[-.75,.42,'Two feet, pressed deep into the pan'],[.75,.42,'The other pan stayed light'],[1.15,.42,'The merchant leaned in to read it']],33.2),
 'decoy':read('decoy','guard',-1.2,[[0,.36,0,F,0],[0,.52,0,F,1],[-1.0,.30,40,H,0],[1.0,.30,-40,H,0],[-.75,.72,20,H,0],[.75,.72,-20,H,0]],[[0,.44,'He stood in the brightest spot'],[.95,.62,'The Collector circled him, and never came closer']]),
 'mouth':read('mouth','weigh',32.6,steps(-1.5,.42,4,.42)+[[.3,.34,0,K,0],[.3,.52,0,K,1],[.62,.30,0,N,0],[.62,.54,0,N,1]],[[-.9,.42,'Calm, even steps'],[.3,.43,'He knelt at the rim'],[.75,.42,'Hands on the stone. Nobody else was here']],35.4)})
R1.update({
 'hide':read('hide','bottom',.6,[[-1.25,.34,180,F,0],[-1.25,.52,180,F,1]]+[[-.55+i*.24,.30+(.10 if i%2 else 0),0,F,i%2] for i in range(5)]+[[1.0,.34,0,K,0],[1.0,.50,0,K,1]],[[-1.25,.43,"Big feet, facing the post: he's counting"],[-.1,.36,'Tiny feet, on tiptoe'],[1.0,.42,'Somebody small, curled up behind a jar']],3.6),
 'lesson':read('lesson','bottom',21.4,[[-.7,.62,0,F,0],[0,.62,0,F,1],[.7,.62,0,F,0],[-.5,.22,180,K,0],[-.32,.22,180,K,1],[.42,.24,180,K,0],[.56,.24,180,K,1]],[[0,.70,'The same foot: light, tired, carrying a load'],[-.62,.22,'Somebody big sat here'],[.62,.22,'And somebody small, beside him']],23.6),
 'storm':read('storm','street',24.4,[[-1.3,.36,0,F,0],[-.85,.52,20,F,1],[-.45,.34,160,F,0],[-.8,.24,190,F,1],[-.3,.60,30,F,0],[.15,.42,0,F,1],[.5,.26,140,F,0],[.1,.22,200,F,1],[.9,.55,-10,F,0]],[[-.5,.30,'He turned back here'],[.45,.24,'And here. And here again'],[1.0,.55,'The wind was already covering it']],26.8),
 'fall':read('fall','lid',33.0,[[-1.4+i*.24,.42+(.10 if i%2 else 0),0,F,i%2] for i in range(7)]+[[.55,.72,12,W,0],[.8,.55,-8,W,0]],[[-.7,.47,'Small feet, right up to the boards'],[.7,.68,'The boards broke inward']],36.2),
 'climb':read('climb','voice',28.2,[[-1.1,.42,0,K,0],[-1.1,.56,0,K,1]]+steps(-.6,.36,3,.34,0,.07)+[[.75,.36,180,F,0],[.78,.54,180,F,1],[.75,.36,180,H,0]],[[-1.1,.5,'First somebody small lay here'],[-.3,.36,'Then Eli came down. Light steps'],[.76,.45,'Back to the wall, far too deep for one boy']],30.6)})
R1.update({
 'doors':read('doors','gale',.6,[[-.9,.30,0,F,0],[-.9,.48,0,F,1],[-.1,.22,90,N,0],[.35,.22,90,N,1],[.0,.50,90,F,0],[.28,.50,90,F,1],[1.0,.66,90,W,0]],[[-.9,.40,'Bare feet, toes toward the street'],[.12,.22,'Hands, all pushing against the door'],[1.0,.66,'The bar is on the inside']],3.6),
 'queue':read('queue','line',.6,[[-1.4+.34*i,.42+(.08 if i%2 else -.08),0,F,i%2] for i in range(5)]+[[1.0,.36,0,F,0],[1.34,.48,0,F,1],[.55,.10,180,H,0]],[[-.95,.50,'Before the table: deep, heavy steps'],[.55,.12,'A long robe, seated'],[1.2,.50,'After it: hardly any weight at all']],3.8),
 'name':read('name','roofs',9.,[[-1.2,.30,0,K,0],[-1.2,.52,0,K,1],[1.15,.52,0,N,0]],[[-.15,-.34,'A word, clear and firm'],[-.15,.10,'The same word, shaking'],[-.15,.56,'The same word. It stops halfway']],12.),
 'roof':read('roof','roofs',30.6,[[-1.4,.36,0,F,0],[-.95,.52,8,F,1],[-.5,.36,0,F,0],[.2,.42,0,H,0],[.75,.30,0,F,0],[1.15,.58,20,F,1],[1.5,.28,-10,F,0],[1.45,.66,25,F,1]],[[-.95,.46,'One pair of feet, very deep. The left one drags'],[.2,.44,'Then someone small was laid down here'],[1.3,.50,'Two pairs go down, not together']],33.8),
 'shutter':read('shutter','windgate',.8,[[-.7,.32,0,F,0],[-.7,.52,0,F,1],[-.15,.42,0,N,0],[.1,.42,0,N,1],[.8,.30,0,F,0],[1.1,.54,0,F,1],[1.4,.32,0,F,0]],[[-.7,.42,'Feet dug in, pushing hard'],[0.,.42,'The handle, worn smooth by two hands'],[1.1,.44,'Other feet, going up. None of them his']]),
 'lastgate':read('lastgate','windgate',25.,[[-1.5,.34,0,F,0],[-.75,.52,0,F,1],[0.,.34,0,F,0],[.75,.30,0,F,0],[.75,.50,0,F,1]]+[[1.15+.16*i,.2+.13*(i*2%4),0,F,i%2] for i in range(4)],[[-.9,.44,'Huge strides: he ran for his life'],[.72,.42,'Then he stopped, and leaned on the gate'],[1.4,.36,'Many feet went through before him']],28.2)})
hint={
 'gusts':['wind','Hide behind a wall while the wind blows. Run when it stops.'],'asleep':['quiet','Go slowly. They can hear you.'],'under':['quiet','One of them is under the sand. Walk softly.'],
 'wheel':['attack','Strike the wheel with your staff, and step into the wind. It will lift you.'],'timed':['attack','This shutter closes again. Strike it, and jump into the wind at once.'],
 'nobody':['interact','Someone has to hold this shutter open. The tracks will tell you who did.'],'holding':['wind',"Eli's sand figure is holding the shutter. Step into the wind."],'flee':['roll',"The storm is right behind you. Run, and don't stop."],'roof_foe':['sun','It stands in the sun. Strike it down.'],
 'era':['bell','Some things stand only in the memory. Some stand only now. Ring the bell to change between them.'],'planks':['bell','While the well remembers, the old bridge stands. Cross it.'],
 'people':['bell','Ring the bell, and they remember who they were. Get past before the ringing fades.'],'raft':['bell','He will ring the bell for you. Get on the raft and let the water lift you.'],
 'then_stone':['bell','The stone moves only in the memory. The wall up there stands only then, too.'],'half':['bell','The planks stand only in the memory. The crust beyond them stands only now.'],
 'day_bridge':['bell','Sand only carries you in the light. Ring the bell, and the sun rises.'],'voice':['bell','Ring the bell to bring the daylight. Only then can the Echo be hurt.'],'echo_dark':['bell','It is stronger than you in the dark. Ring the bell first, then strike.'],'heap_gone':['move','The way is free. Go on.'],
 'bell':['attack','Strike the bell with your staff. The well will remember.'],'move':['move','Left thumb: walk. Push further to run.'],'near':['interact','Tap the footprint to read the tracks.'],'unread':['interact','There are tracks here you have not read yet.'],
 'jump':['jump','The arrow jumps. Hold it to jump higher.'],'quiet':['quiet','Walk softly. It can hear you.'],'fight':['sun',"It won't fall in the dark. Lure it into the light, then strike."],
 'through':['roll','Arms up? Roll through it, then strike.'],'counter':['attack','It stumbles! Strike now.'],'roll':['roll','Too low to walk under. Roll.'],
 'stone':['move','The stone with the eye can be moved. Push it, and climb.'],'slab':['jump',"Dry crust won't hold you for long. Keep moving."],'light':['sun','Sand only carries you in the light. Let the shadow pass, then cross.'],
 'plate':['interact','The gate needs weight on the stone. Eli stood there once. Read his tracks.'],'gate':['sun','He holds the gate as long as he stands in the light. Go!'],
 'howl':['wind',"While the wind howls, nothing hears your steps. Walk then. Wait when it's quiet."],'lure':['interact','Two of them bar the way. Read the tracks.'],'pass':['quiet','They chase his sand figure. Let them pass, then go.'],
 'giant':['sun','Wait until it steps into the light, then strike. When the ground shakes, jump.'],'climb':['jump','Climb out. The caravan is close.'],'follow':['move','Follow him.'],
 'mirror':['attack','Strike the mirror with your staff. It turns the light.'],'bridge':['attack','Sand only carries you in the light. Turn the mirror until it shines on the bridge.'],'moon':['sun',"It won't fall in the dark. Lure it into the moonlight, then strike."],
 'collector':['quiet','Stay in the dark while it faces you. When it turns away, go.'],'pull':['quiet',"It's pulling your shadow. Run for the dark!"],'chain':['attack','Light can leap from mirror to mirror. Strike them until it reaches the seal.'],
 'decoy':['attack',"Turn the mirror onto Eli's sand figure. While the Collector stares at him, run past."],'digger':['quiet',"It can't see you, but it hears you run. Walk softly."],'weigher':['attack','Turn the mirrors with your staff. When the Weigher stands in the light, strike.'],'gate_open':['move','The gate is open. Follow the caravan.']}
places=dict(
 gale=dict(goal='Cross the city',start=[-7.4,0],end=34.8,next='line',back=[[-7.4,0],[7.2,0],[19.0,0]],guide=[],shafts=[-6,1,16,31]),
 line=dict(goal="Don't wake them",start=[-7.4,0],end=48.2,next='roofs',back=[[-7.4,0],[6.4,0],[28.4,0],[42.4,0]],guide=[[44.4,'roll']],shafts=[-3,12,24,38]),
 roofs=dict(goal='Get up to the roofs',fine=2.0,start=[-7.6,-2.4],end=43.8,next='windgate',back=[[-7.6,-2.4],[5.0,0],[13.6,0],[21.6,0],[35.0,0]],guide=[],shafts=[-5,7,22,35]),
 windgate=dict(goal='Find the gate',start=[-7.4,0],end=37.4,next='storm',back=[[-7.4,0],[9.4,3.2],[19.0,0]],guide=[],shafts=[-4,5,21,33]),
 storm=dict(goal='Outrun the storm',start=[-6.0,0],end=84.0,next='',back=[[-6.0,0],[27.6,0],[52.4,0]],guide=[],shafts=[]),
 camp=dict(goal='Find out where Eli went',start=[-2.9,0],end=27.6,next='well',back=[[-2.9,0],[11.0,0],[23.0,0]],guide=[[9.6,'jump'],[23.2,'roll']],shafts=[-5.6,.9,7.2,11.6,21.9]),
 well=dict(goal="Follow Eli's tracks east",start=[-7.5,0],end=35.6,next='rest',back=[[-7.5,0],[3.4,0],[14.9,0],[20.9,0],[31.3,0]],guide=[[4.0,'stone'],[14.7,'slab']],shafts=[-4,2.6,7.4,14.6,21.5,32]),
 rest=dict(goal='Where did the caravan stop?',start=[-8.0,0],end=44.2,next='court',back=[[-8.0,0],[6.4,0],[14.9,0],[31.9,0]],guide=[[6.8,'plate'],[15.4,'howl'],[31.8,'lure'],[40.0,'roll']],shafts=[-4.6,.8,9.0,21.5,26.5,32.5,43]),
 road=dict(goal='Follow the wheels',start=[-7.4,0],end=36.6,next='market',back=[[-7.4,0],[4.4,0],[12.2,0],[27.2,0]],guide=[[31.0,'moon']],shafts=[]),
 market=dict(goal='Search the market',start=[-7.6,0],end=49.6,next='guard',back=[[-7.6,0],[-1.2,0],[16.0,0],[34.0,0]],guide=[],shafts=[]),
 guard=dict(goal='Slip past the one who waits',start=[-7.6,0],end=45.2,next='weigh',back=[[-7.6,0],[-2.6,0],[13.4,0],[22.4,0]],guide=[[16.2,'slab'],[38.6,'roll']],shafts=[]),
 weigh=dict(goal='Find the one who weighs shadows',start=[-7.4,0],end=37.4,next='',back=[[-7.4,0],[-3.0,0],[25.6,0]],guide=[],shafts=[]),
 evening=dict(goal='',world='well',page=-1.5,start=[-7.4,0],end=30,next='',back=[[-7.4,0]],guide=[],shafts=[-4]),
 bottom=dict(goal='Find the voice in the well',start=[-7.0,0],end=42.6,next='street',back=[[-7.0,0],[7.0,0],[20.2,0],[28.4,0],[38.0,0]],guide=[[25.0,'era']],shafts=[]),
 street=dict(goal='Get past the ones who were neighbors',start=[-7.4,0],end=45.0,next='lid',back=[[-7.4,0],[-1.0,0],[22.6,0],[36.0,3.2]],guide=[],shafts=[]),
 lid=dict(goal='Follow the memory to its end',start=[-7.4,0],end=50.4,next='voice',back=[[-7.4,0],[15.4,0],[31.4,0],[37.0,0],[47.4,0]],guide=[],shafts=[]),
 voice=dict(goal='Silence the voice',start=[-7.4,0],end=39.4,next='',back=[[-7.4,0],[-3.0,0],[25.4,0]],guide=[],shafts=[]),
 court=dict(goal='Follow the caravan',start=[-6.8,0],end=34.2,next='',back=[[-6.8,0],[-3.0,0],[26.0,2.0]],guide=[],shafts=[-1,3,10,17.4,28,36]))
for k in ('bedside','well','caravan','trail','scales','mouth','hide','lesson','storm','fall','climb','doors','queue','name','roof','shutter','lastgate'): R1[k]['memory'] = True # the hero steps back and watches
json.dump(dict(places=places,readings=R1,hints=hint),open('data/chapter.json','w'),ensure_ascii=False,indent=1)
