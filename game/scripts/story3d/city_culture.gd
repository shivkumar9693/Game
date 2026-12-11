extends RefCounted
## Authentic Indian city language profiles, regional Edge-TTS voices, local food, metro, and starter phrases.

const STATE_LANG_MAP := {
	"Karnataka": {"language": "Kannada", "tts_voice": "kn-IN-GaganNeural"},
	"Maharashtra": {"language": "Marathi", "tts_voice": "mr-IN-ManoharNeural"},
	"Tamil Nadu": {"language": "Tamil", "tts_voice": "ta-IN-ValluvarNeural"},
	"Telangana": {"language": "Telugu", "tts_voice": "te-IN-MohanNeural"},
	"Andhra Pradesh": {"language": "Telugu", "tts_voice": "te-IN-MohanNeural"},
	"West Bengal": {"language": "Bengali", "tts_voice": "bn-IN-BashkarNeural"},
	"Tripura": {"language": "Bengali", "tts_voice": "bn-IN-BashkarNeural"},
	"Kerala": {"language": "Malayalam", "tts_voice": "ml-IN-MidhunNeural"},
	"Gujarat": {"language": "Gujarati", "tts_voice": "gu-IN-NiranjanNeural"},
	"Punjab": {"language": "Punjabi", "tts_voice": "hi-IN-MadhurNeural"},
	"Goa": {"language": "Konkani / Marathi", "tts_voice": "mr-IN-ManoharNeural"},
	"Odisha": {"language": "Odia", "tts_voice": "hi-IN-MadhurNeural"},
	"Assam": {"language": "Assamese", "tts_voice": "bn-IN-BashkarNeural"},
}

const CITY_PROFILES := {
	"Bengaluru": {
		"language": "Kannada",
		"tts_voice": "kn-IN-GaganNeural",
		"park_name": "CUBBON PARK • ಕಬ್ಬನ್ ಪಾರ್ಕ್",
		"metro_name": "NAMMA METRO • MG ROAD",
		"traffic_meme": "SILK BOARD JUNCTION ->\n(SWALPA ADJUST MAADI!)",
		"stall_name": "NAMMA DARSHINI\nFILTER COFFEE & DOSA",
		"hello_phrase": "ನಮಸ್ಕಾರ, ಹೇಗಿದ್ದೀರಾ? (Namaskara, hegiddira?) — Hello, how are you?",
		"phrases": [
			"ನಮಸ್ಕಾರ (Namaskara) = Hello",
			"ಎಷ್ಟು ಆಯ್ತು? (Eshtu aaytu?) = How much?",
			"ಸ್ವಲ್ಪ ಅಡ್ಜಸ್ಟ್ ಮಾಡಿ (Swalpa adjust maadi) = Please adjust a bit",
			"ಧನ್ಯವಾದಗಳು (Dhanyavaadagalu) = Thank you",
		],
		"facts": "Bengaluru speaks Kannada! Locals love Darshini filter coffee, Cubbon Park walks, Namma Metro, and saying 'Swalpa adjust maadi' in traffic.",
	},
	"Mumbai": {
		"language": "Marathi",
		"tts_voice": "mr-IN-ManoharNeural",
		"park_name": "SHIVAJI PARK • शिवाजी पार्क",
		"metro_name": "MUMBAI METRO • ANDHERI",
		"traffic_meme": "DADAR STATION ->\n(CHALA PATKAN!)",
		"stall_name": "BOMBAY VADA PAV\n& CUTTING CHAI",
		"hello_phrase": "नमस्कार, कसे आहात? (Namaskar, kase aahat?) — Hello, how are you?",
		"phrases": [
			"नमस्कार (Namaskar) = Hello",
			"किती पैसे झाले? (Kiti paise jhale?) = How much?",
			"पुढे चला (Pudhe chala) = Move forward",
			"धन्यवाद (Dhanyavaad) = Thank you",
		],
		"facts": "Mumbai's local language is Marathi alongside Bambaiya Hindi! Iconic for Marine Drive, Local trains, Vada Pav, and warm 'Kase aahat?' greetings.",
	},
	"Chennai": {
		"language": "Tamil",
		"tts_voice": "ta-IN-ValluvarNeural",
		"park_name": "SEMMOZHI POONGA • செம்மொழி பூங்கா",
		"metro_name": "CHENNAI METRO • CENTRAL",
		"traffic_meme": "MARINA BEACH RD ->\n(VANAKKAM CHENNAI!)",
		"stall_name": "SARAVANA FILTER\nKAAPI & IDLI",
		"hello_phrase": "வணக்கம், எப்படி இருக்கீங்க? (Vanakkam, eppadi irukkeenga?) — Hello, how are you?",
		"phrases": [
			"வணக்கம் (Vanakkam) = Hello",
			"எவ்வளவு ஆச்சு? (Evvalavu aachu?) = How much?",
			"நன்றி (Nandri) = Thank you",
			"ஒரு காபி கொடுங்க (Oru kaapi kodunga) = One coffee please",
		],
		"facts": "Chennai speaks Tamil — one of the world's oldest classical languages! Famous for Marina Beach, Chennai Metro, Filter Kaapi, and warm 'Vanakkam!'.",
	},
	"Hyderabad": {
		"language": "Telugu",
		"tts_voice": "te-IN-MohanNeural",
		"park_name": "KBR PARK • KBR పార్క్",
		"metro_name": "HYDERABAD METRO • AMEERPET",
		"traffic_meme": "CHARMINAR CHOWK ->\n(ELA UNNARU!)",
		"stall_name": "IRANI CHAI &\nHYDERABADI BIRYANI",
		"hello_phrase": "నమస్కారం, ఎలా ఉన్నారు? (Namaskaram, ela unnaru?) — Hello, how are you?",
		"phrases": [
			"నమస్కారం (Namaskaram) = Hello",
			"ఎంత అయింది? (Entha ayindi?) = How much?",
			"ధన్యవాదాలు (Dhanyavaadalu) = Thank you",
			"ఒక చాయ్ ఇవ్వండి (Oka chai ivvandi) = Give one chai",
		],
		"facts": "Hyderabad speaks Telugu & Deccani! Famous for Charminar, HITEC City, Irani Chai, Dum Biryani, and friendly 'Namaskaram, baagunnara?' greetings.",
	},
	"Kolkata": {
		"language": "Bengali",
		"tts_voice": "bn-IN-BashkarNeural",
		"park_name": "ECO PARK • ইকো পার্ক",
		"metro_name": "KOLKATA METRO • ESPLANADE",
		"traffic_meme": "HOWRAH BRIDGE ->\n(KEMON ACHEN?)",
		"stall_name": "PARK STREET\nCHAI & PUCHKA",
		"hello_phrase": "নমস্কার, কেমন আছেন? (Nomoshkar, kemon achen?) — Hello, how are you?",
		"phrases": [
			"নমস্কার (Nomoshkar) = Hello",
			"কত টাকা হলো? (Koto taka holo?) = How much?",
			"ধন্যবাদ (Dhonnobad) = Thank you",
			"এক কাপ চা দিন (Ek kap cha din) = Give one cup tea",
		],
		"facts": "Kolkata speaks Bengali (Bangla)! Famous for Howrah Bridge, India's oldest Metro, yellow taxis, Puchka, and intellectual evening 'Adda' over chai.",
	},
	"Kochi": {
		"language": "Malayalam",
		"tts_voice": "ml-IN-MidhunNeural",
		"park_name": "SUBHASH PARK • സുഭാഷ് പാർക്ക്",
		"metro_name": "KOCHI METRO • MG ROAD",
		"traffic_meme": "MARINE DRIVE ->\n(SUKHAMANO?)",
		"stall_name": "MALABAR CHAYA\n& PAZHAM PORI",
		"hello_phrase": "നമസ്കാരം, സുഖമാണോ? (Namaskaram, sukhamaano?) — Hello, how are you?",
		"phrases": [
			"നമസ്കാരം (Namaskaram) = Hello",
			"എത്ര രൂപയായി? (Ethra roopayaayi?) = How much?",
			"നന്ദി (Nandi) = Thank you",
			"ഒരു ചായ തരൂ (Oru chaya tharoo) = Give one tea",
		],
		"facts": "Kochi speaks Malayalam! Known as the Queen of the Arabian Sea — famous for Kochi Metro, Fort Kochi backwaters, and hot Chaya with banana fritters.",
	},
	"Ahmedabad": {
		"language": "Gujarati",
		"tts_voice": "gu-IN-NiranjanNeural",
		"park_name": "RIVERFRONT PARK • રિવરફ્રન્ટ",
		"metro_name": "AHMEDABAD METRO • KALUPUR",
		"traffic_meme": "SG HIGHWAY ->\n(KEM CHO MAJA MA!)",
		"stall_name": "MANEK CHOWK\nFAFDA & CHAI",
		"hello_phrase": "નમસ્તે, કેમ છો? (Namaste, kem cho?) — Hello, how are you?",
		"phrases": [
			"કેમ છો? (Kem cho?) = How are you?",
			"મજામાં (Majama) = I am fine!",
			"કેટલા રૂપિયા થયા? (Ketla rupiya thaya?) = How much?",
			"આભાર (Aabhar) = Thank you",
		],
		"facts": "Ahmedabad speaks Gujarati! Famous for Sabarmati Riverfront, Manek Chowk night food market, Fafda-Jalebi, and cheerful 'Kem Cho? Majama!' greetings.",
	},
}


static func get_profile(city_dict: Dictionary) -> Dictionary:
	var city_name: String = String(city_dict.get("city", "New Delhi"))
	if CITY_PROFILES.has(city_name):
		return CITY_PROFILES[city_name] as Dictionary

	var state_n: String = String(city_dict.get("state", "India"))
	var landmark: String = String(city_dict.get("landmark", "City Chowk"))
	var lang_info: Dictionary = STATE_LANG_MAP.get(state_n, {"language": "Hindi", "tts_voice": "hi-IN-MadhurNeural"})
	var lang_name: String = String(lang_info["language"])
	var voice_id: String = String(lang_info["tts_voice"])

	return {
		"language": lang_name,
		"tts_voice": voice_id,
		"park_name": "%s CITY PARK" % city_name.to_upper(),
		"metro_name": "%s METRO • CENTRAL" % city_name.to_upper(),
		"traffic_meme": "%s CHOWK ->\n(BHASHA YATRA!)" % city_name.to_upper(),
		"stall_name": "%s CHAI\n& SNACK CORNER" % city_name.to_upper(),
		"hello_phrase": "नमस्ते! आप कैसे हैं? (Namaste! Aap kaise hain?) — Hello, how are you?",
		"phrases": [
			"नमस्ते (Namaste) = Hello (%s)" % lang_name,
			"कितने पैसे हुए? (Kitne paise hue?) = How much?",
			"यहाँ मेट्रो किधर है? (Yahan metro kidhar hai?) = Where is metro?",
			"धन्यवाद (Dhanyavaad) = Thank you",
		],
		"facts": "%s (%s) welcomes travelers! Local language: %s. Walk around %s, Metro, Park & Chai Shop to practice speaking with locals!" % [city_name, state_n, lang_name, landmark],
	}
