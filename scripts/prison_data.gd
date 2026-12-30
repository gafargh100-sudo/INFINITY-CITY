extends RefCounted

# Everyone who lives or works inside the correctional facility.

const PLAYER_CELL := 17 # Cell 18, upper tier, west side.
const CELLMATE := "inmate_05"

# [name, story, aggressive]. Aggressive men are lifers and are never released.
const PRISONERS := [
	["Marcus", "I drove the getaway car for people who never came back for me.", false],
	["Tunde", "I sold phones I knew were stolen. My daughter was two then; she is learning to read now.", false],
	["Andre", "I ran a small business, cooked the books to save it, and lost both.", false],
	["Kelvin", "A bar fight. One punch, a bad fall, and a man who never fully recovered.", false],
	["Femi", "I signed papers for my uncle's company without reading them. He is on holiday. I am here.", false],
	["Chinedu", "I borrowed a car without asking, from a man who turned out to be a judge.", false],
	["Bola", "Armed robbery. I do not dress it up and I do not say sorry to strangers.", true],
	["Nonso", "I fixed exam results for money until a student's father recorded me.", false],
	["Kayode", "I was a lorry driver carrying something under the yams. I never asked what.", false],
	["Ikenna", "Internet fraud. I was good at it, which is the saddest thing about me.", false],
	["Sani", "Cattle rustling, they call it. My family calls it taking back what was ours.", false],
	["Rotimi", "I set fire to my former boss's warehouse. Nobody was inside. I checked twice.", false],
	["Garba", "I ran protection money on the market traders. They still spit when they hear my name.", true],
	["Seyi", "I forged a doctor's certificate and treated people for a year. Some got better.", false],
	["Ebuka", "Counterfeit notes. The printer jammed on the day I needed it to work.", false],
	["Tayo", "I was caught at a protest holding a stone I had not yet thrown.", false],
	["Dele", "Unpaid debts, then worse decisions to pay them.", false],
	["Haruna", "I guarded a warehouse and helped empty it. My share was a motorcycle.", false],
	["Obi", "I broke a man's jaw over a parking space. I would like to say it was more than that.", true],
	["Ismail", "I smuggled fuel across the border in jerry cans. It smelled better than this place.", false],
	["Chima", "Burglary. I only took electronics, as if that makes it polite.", false],
	["Olumide", "I was an accountant. Numbers moved where my manager asked them to.", false],
	["Akin", "Street racing. My friend was in the passenger seat.", false],
	["Bashir", "I sold land that belonged to somebody else to three different people.", false],
	["Idris", "Assault. A man insulted my mother and I did not stop when he stopped.", true],
	["Felix", "I picked pockets at the bus station for twelve years. Prison is the first time I have slept well.", false],
	["Gideon", "I preached on Sunday and emptied the building fund on Monday.", false],
	["Isaac", "I hacked a betting company and then boasted about it to the wrong girl's brother.", false],
	["Jonah", "Kidnapping. The court heard everything. You do not need to.", true],
	["Kenneth", "I drove without a licence and ran from the police through a market.", false],
	["Lucky", "My name is a joke. Right place, wrong bag.", false],
	["Matthew", "I took bribes at the licensing office. Everyone did. I kept receipts.", false],
	["Nnamdi", "I shot a man during a robbery. He lived. I think about that every night.", true],
	["Osagie", "I broke into the museum for a carving my grandfather said was ours.", false],
	["Paul", "I tampered with meters so whole streets paid less. They threw me a party, then testified.", false],
	["Raymond", "Car theft, forty-one of them. I can tell you which ones had good seats.", false],
	["Stephen", "I left the scene of an accident. I should have stayed.", false],
	["Timothy", "I was the lookout. I looked the wrong way.", false],
	["Umar", "Illegal mining. The hole was deeper than my savings.", false],
	["Vincent", "I led a gang on the east side. Some of them still send me messages.", true],
	["Wasiu", "I sold fake medicine. I did not think about who would swallow it. I do now.", false],
	["Yakubu", "I refused to testify against my brother, so they found something for me.", false],
	["Zubair", "I cloned bank cards at a filling station.", false],
	["Ejike", "Armed carjacking. I was not the gentle one.", true],
	["Dike", "I cut copper cable and put half the district in darkness.", false],
	["Moses", "I threatened a landlord with a cutlass. He had it coming. The judge disagreed.", false],
	["Elijah", "I have been in so long that the crime feels like somebody else's.", false],
	["Boma", "I piloted boats that carried stolen crude. The river knows more than the court.", false],
	["Kola", "I impersonated a police inspector for free meals, then for money.", false],
]

# [name, post, shift, what they say]. Day shift 06:00-18:00, night 18:00-06:00.
const GUARDS := [
	["Officer Sunday", "gate", "day", "Nothing passes this gate without my say."],
	["Officer Blessing", "block_door", "day", "Walk, don't run, and keep your hands where I can see them."],
	["Sergeant Aliyu", "hall", "day", "I run this block. Behave and we will not need to know each other."],
	["Officer Hadiza", "upper_west", "day", "Your cell is your house. Keep it clean."],
	["Officer Emeka", "upper_east", "day", "I count heads all day. Do not make me count twice."],
	["Officer Joy", "dining", "day", "One tray each. I remember faces."],
	["Officer Peter", "dining_back", "day", "Eat, clear your plate, move on."],
	["Officer Kunle", "showers", "day", "Five minutes under the water. No arguments."],
	["Officer Ruth", "workshop", "day", "Every tool comes back to the board, or nobody leaves."],
	["Officer Yusuf", "yard_west", "day", "Lift what you like. Swing it at somebody and you stay an extra while."],
	["Officer Samuel", "yard_east", "day", "Play ball, not fists."],
	["Officer Ibrahim", "tower_sw", "day", "I see the whole yard from up here."],
	["Officer Grace", "tower_ne", "day", "Stay away from the wall."],
	["Officer David", "gate", "night", "Quiet nights are good nights."],
	["Officer Amaka", "block_door", "night", "Lights are low. Voices should be too."],
	["Sergeant Leo", "hall", "night", "Sleep. Tomorrow comes faster that way."],
	["Officer Fatima", "upper_west", "night", "I can hear you whispering."],
	["Officer Daniel", "upper_east", "night", "Back on your bunk."],
	["Officer Chika", "tower_nw", "night", "Nothing moves out there unless I allow it."],
	["Officer Aisha", "tower_se", "night", "The searchlight does not get tired. Neither do I."],
]

static func prisoner_id(index: int) -> String:
	return "inmate_%02d" % (index + 1)

static func is_aggressive(index: int) -> bool:
	return bool(PRISONERS[index][2])

## Your cell holds you and one cellmate. The first five ground-floor cells are
## crowded with four men each; the others hold two.
const CROWDED_CELLS := 5

static func _slot(index: int) -> int:
	return index - (1 if index > 4 else 0)

static func cell_of(index: int) -> int:
	if prisoner_id(index) == CELLMATE:
		return PLAYER_CELL
	var slot := _slot(index)
	if slot < CROWDED_CELLS * 4:
		return slot / 4
	var cell := CROWDED_CELLS + (slot - CROWDED_CELLS * 4) / 2
	return cell + (1 if cell >= PLAYER_CELL else 0)

static func bed_of(index: int) -> int:
	if prisoner_id(index) == CELLMATE:
		return 0
	var slot := _slot(index)
	return slot % 4 if slot < CROWDED_CELLS * 4 else (slot - CROWDED_CELLS * 4) % 2

static func term_of(index: int) -> String:
	if is_aggressive(index):
		return "Life. There is no release date for me, so do not test me."
	return "%d months, if I behave. I count every morning." % (3 + (index * 7) % 26)
