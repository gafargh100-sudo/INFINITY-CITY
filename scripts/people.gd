extends RefCounted

# Keeps every person's name and character model in agreement.

const FEMALE := ["Ada", "Dami", "Funmi", "Halima", "Ife", "Kemi", "Ngozi", "Praise", "Rukayat", "Yemi", "Zainab",
	"Maya", "Amina", "Sarah", "Grace", "Chika", "Zara", "Fatima", "Aisha", "Hauwa", "Nadia", "Amara", "Amaka", "Blessing", "Joy", "Ruth", "Hadiza"]
const MALE := ["Bayo", "Chidi", "Efe", "Gbenga", "Jide", "Lanre", "Musa", "Obinna", "Segun", "Tobi", "Uche", "Victor", "Wale",
	"Daniel", "David", "Ibrahim", "Leo", "Brad", "Musty", "Yusuf", "Tunde", "Samuel", "Emeka", "Peter", "Kunle",
	"Marcus", "Andre", "Kelvin", "Femi", "Chinedu", "Michael", "James", "Bello", "Bola", "Nonso", "Kayode", "Ikenna", "Sani", "Rotimi", "Garba", "Seyi", "Ebuka", "Tayo", "Dele",
	"Haruna", "Obi", "Ismail", "Chima", "Olumide", "Akin", "Bashir", "Idris", "Felix", "Gideon", "Isaac", "Jonah", "Kenneth", "Lucky",
	"Matthew", "Nnamdi", "Osagie", "Paul", "Raymond", "Stephen", "Timothy", "Umar", "Vincent", "Wasiu", "Yakubu", "Zubair", "Ejike",
	"Dike", "Moses", "Elijah", "Boma", "Kola", "Sunday", "Aliyu"]

# Only models whose gender is certain; "doctor" is left out on purpose.
const FEMALE_MODELS := ["casual-woman", "business-woman", "runner-woman", "woman-summer-dress", "woman-denim-jacket",
	"woman-oversized-sweater", "woman-puffer-jacket", "woman-dungarees", "woman-tracksuit"]
const MALE_MODELS := ["brad", "casual-man", "business-man", "construction-worker", "soldier", "man-hoodie", "man-shorts-cap",
	"man-flannel-shirt", "older-man-cardigan", "man-with-backpack", "man-polo-shirt"]

## True or false, or null for a name that is not listed. Titles are ignored.
static func is_female(full_name: String) -> Variant:
	for part in full_name.split(" ", false):
		if part in FEMALE:
			return true
		if part in MALE:
			return false
	return null


static func model_is_female(asset_id: String) -> Variant:
	if asset_id in FEMALE_MODELS:
		return true
	if asset_id in MALE_MODELS:
		return false
	return null


## A character model that suits the name; "variety" picks between the options.
static func model_for(full_name: String, variety: int) -> String:
	var looks: Array = FEMALE_MODELS if is_female(full_name) == true else MALE_MODELS.slice(1) # Not Brad's own face.
	return looks[posmod(variety, looks.size())]
