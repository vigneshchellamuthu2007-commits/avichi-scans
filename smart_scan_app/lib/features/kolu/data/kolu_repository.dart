import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';

class KoluRepository {
  static const List<KoluCharacter> characters = [
    // 1. GANESHA
    KoluCharacter(
      id: 'ganesha',
      nameTamil: 'விநாயகர்',
      nameEnglish: 'Lord Ganesha',
      titleTamil: 'விிக்னஹர்த்தா (தடைகளை நீக்குபவர்)',
      titleEnglish: 'Remover of Obstacles',
      emoji: '🐘',
      assetImagePath: 'assets/images/kolu_ganesha.png',
      colorHex: '#C85A32',
      introTamil: 'விநாயகர் தடைகளை நீக்கி நல்வழிகாட்டும் முதல் கடவுளாவார். எந்த நற்காரியத்தையும் தொடங்கும் முன் இவரையே வழிபடுவோம்.',
      introEnglish: 'Lord Ganesha is the beloved deity of wisdom, prosperity, and new beginnings. He is invoked at the start of any work.',
      whoIsTamil: 'பார்வதி தேவி மற்றும் பரமசிவனின் மூத்த புதல்வர். யானை முகமும், பெரிய வயிறும் கொண்ட கருணை வடிவான தெய்வம்.',
      whoIsEnglish: 'The son of Goddess Parvati and Lord Shiva. He has an elephant head, large ears, and a compassionate nature.',
      storyTamil: 'ஒருமுறை விநாயகரும் முருகனும் உலகைச் சுற்றி வர போட்டியிட்டனர். முருகன் மயில் மீதேறி உலகை சுற்றினார். ஆனால் விநாயகர் தனது பெற்றோரையே உலகம் எனக் கருதி அவர்களை மூன்று முறை சுற்றி வந்து மாங்கனியைப் பெற்றார்.',
      storyEnglish: 'According to a famous traditional story, Ganesha and Murugan competed to circle the universe. While Murugan flew around the world, Ganesha lovingly circled his parents, declaring them to be his universe, winning the divine fruit.',
      importanceTamil: 'ஞானம், விவேகம் மற்றும் அமைதியின் வடிவாகக் கருதப்படுகிறார்.',
      importanceEnglish: 'Symbolizes intellect, modesty, and devotion to family.',
      whyInKoluTamil: 'கொலுவின் முதல் படியில் அல்லது தொடக்கத்தில் விநாயகர் சிலையை வைப்பது மங்களகரமான தொடக்கத்தைக் குறிக்கிறது.',
      whyInKoluEnglish: 'Placing Ganesha at the top/beginning of the Kolu represents an auspicious start to Navratri celebrations.',
      moralTamil: 'பெற்றோரை மதிப்பதே மேலான புண்ணியமும் உயர்ந்த அறிவும் ஆகும்.',
      moralEnglish: 'Respecting and loving parents is the highest wisdom.',
      dialogueTamil: 'வணக்கம்! நான் விநாயகர். என்னைப் பற்றி ஒரு சிறிய கதையை உங்களுடன் பகிர்ந்து கொள்கிறேன். தடைகளைத் தாண்டி வெற்றி பெற எப்போதும் முயலுங்கள்!',
      dialogueEnglish: 'Hello! I am Lord Ganesha. Welcome to our Kolu! Remember to respect your elders and face every challenge with patience.',
      sampleQuestionsTamil: [
        'விநாயகர் ஏன் முதன்மையாக வணங்கப்படுகிறார்?',
        'விநாயகரின் மாங்கனி கதை என்ன?',
        'கொலுவில் விநாயகரின் முக்கியத்துவம் என்ன?'
      ],
      sampleQuestionsEnglish: [
        'Why is Ganesha worshiped first?',
        'What is the story of Ganesha and the mango?',
        'Why is Ganesha placed on the Kolu steps?'
      ],
    ),

    // 2. KRISHNA
    KoluCharacter(
      id: 'krishna',
      nameTamil: 'கிருஷ்ணர்',
      nameEnglish: 'Lord Krishna',
      titleTamil: 'லிலா புருஷோத்தமன் (அன்பின் வடிவம்)',
      titleEnglish: 'Divine Embodiment of Love & Wisdom',
      emoji: '🦚',
      assetImagePath: 'assets/images/kolu_krishna.png',
      colorHex: '#1B1B3A',
      introTamil: 'கிருஷ்ணர் விஷ்ணுவின் எட்டாவது அவதாரமாவார். குழலூதும் கண்ணனின் லீலைகளும் பகவத் கீதையின் உபதேசங்களும் உலகப் புகழ்பெற்றவை.',
      introEnglish: 'Lord Krishna is the 8th avatar of Lord Vishnu, known for playing the enchanting flute and delivering the Bhagavad Gita.',
      whoIsTamil: 'தேவகி-வசுதேவரின் புதல்வர், யசோதா-நந்தகோபரால் ஆயர்பாடியில் வளர்க்கப்பட்ட குறும்புக்கார பாலகன்.',
      whoIsEnglish: 'Born to Devaki and Vasudeva, Krishna grew up in Gokul with Yashoda, loved by all for his playful childhood deeds.',
      storyTamil: 'கோகுல மக்கள் இந்திரனுக்கு விழா எடுத்த போது, மழை பொழிந்த இந்திரனின் கோபத்திலிருந்து மக்களைக் காக்க கிருஷ்ணர் கோவர்த்தன மலையைத் தனது சிறுவிரலால் குடைபோல் தூக்கிப் பிடித்தார்.',
      storyEnglish: 'To protect the villagers of Gokul from torrential storms, young Krishna lifted the Govardhan Hill on his little finger, serving as a shelter for all.',
      importanceTamil: 'தர்மத்தைக் காப்பதும், கடமையைச் சலனமின்றிச் செய்வதுமே வாழ்க்கையின் தத்துவம் என்பதை உணர்த்துகிறார்.',
      importanceEnglish: 'Teaches selfless action (Karma Yoga), righteousness, and eternal joy.',
      whyInKoluTamil: 'நவராத்திரி கொலுவில் கண்ணனின் புல்லாங்குழல் ஓசையும், ராதை-கிருஷ்ணர் ஜோடியும் அமைதியையும் அன்பையும் பரப்புகின்றன.',
      whyInKoluEnglish: 'Krishna dolls reflect divine joy, music, and the triumph of goodness in Navratri setups.',
      moralTamil: 'எதிர்பார்ப்பின்றி உனது கடமையைச் செய்; பலன் உன்னைத் தேடி வரும்.',
      moralEnglish: 'Perform your duties sincerely without obsessing over the outcome.',
      dialogueTamil: 'வணக்கம்! நான் கிருஷ்ணன். குழலூதி அன்பைப் பரப்புவதே என் இயற்கை. எப்போதும் மகிழ்ச்சியாகவும் தர்மத்துடனும் இருங்கள்!',
      dialogueEnglish: 'Greetings! I am Krishna. Spreading harmony and joy through my flute is my bliss. Always walk the path of virtue!',
      sampleQuestionsTamil: [
        'கிருஷ்ணர் கோவர்த்தன மலையை ஏன் தூக்கினார்?',
        'பகவத் கீதையின் முக்கிய செய்தி என்ன?',
        'கிருஷ்ணரின் புல்லாங்குழல் உணர்த்தும் தத்துவம் என்ன?'
      ],
      sampleQuestionsEnglish: [
        'Why did Krishna lift the Govardhan Hill?',
        'What is the core message of Bhagavad Gita?',
        'What does Krishna\'s flute symbolize?'
      ],
    ),

    // 3. RAMA & SITA
    KoluCharacter(
      id: 'rama',
      nameTamil: 'இராமன் & சீதை',
      nameEnglish: 'Lord Rama & Sita',
      titleTamil: 'மரியாதா புருஷோத்தமன் (தர்மத்தின் பாதுகாவலன்)',
      titleEnglish: 'Embodiment of Truth and Righteousness',
      emoji: '🏹',
      assetImagePath: 'assets/images/kolu_rama.png',
      colorHex: '#7A0016',
      introTamil: 'இராமபிரான் விஷ்ணுவின் ஏழாவது அவதாரம். உண்மை, தர்மம் மற்றும் வாக்கு மாறாமையின் உன்னத உதாரணமாக வாழந்து காட்டினார்.',
      introEnglish: 'Lord Rama is the hero of Ramayana, celebrated as the ideal human who adhered strictly to truth and duty.',
      whoIsTamil: 'அயோத்தி மன்னர் தசரதரின் மூத்த குமாரன். சீதா தேவியின் கணவர், லட்சுமணனின் அன்புச் சகோதரர்.',
      whoIsEnglish: 'The prince of Ayodhya, son of King Dasharatha, husband of Sita, and loving brother of Lakshmana.',
      storyTamil: 'தந்தையின் சொல்லைக் காப்பாற்ற 14 ஆண்டுகள் வனவாசம் சென்றார். காட்டில் சீதையை கவர்ந்து சென்ற ராவணனை வீழ்த்தி தர்மத்தை நிலைநாட்டினார்.',
      storyEnglish: 'Rama selflessly accepted 14 years of exile to honor his father\'s word, later overcoming Ravana to restore peace and virtue.',
      importanceTamil: 'ஒருவனுக்கு ஒருத்தி எனும் பண்பையும், தந்தை சொல்மிக்க மந்திரமில்லை என்பதையும் உலகிற்கு உணர்த்தினார்.',
      importanceEnglish: 'Exemplifies loyalty, humility, patience, and devotion to duty.',
      whyInKoluTamil: 'ராமாயண செட் (இராமன், சீதை, லட்சுமணன், அனுமன்) கொலுவில் தர்மத்தின் பெருமையை நினைவூட்ட வைக்கப்படுகிறது.',
      whyInKoluEnglish: 'The Ramayana set is an integral part of traditional Kolu, inspiring visitors with timeless values.',
      moralTamil: 'எந்த சூழ்நிலையிலும் சத்தியத்தையும் தர்மத்தையும் கைவிடக் கூடாது.',
      moralEnglish: 'Uphold truth and honor your promises regardless of adversity.',
      dialogueTamil: 'வணக்கம்! நான் இராமன். சீதை மற்றும் லட்சுமணனுடன் கொலுவில் உங்கள் அனைவரையும் வரவேற்பதில் மகிழ்ச்சி!',
      dialogueEnglish: 'Welcome! I am Rama. Together with Sita and Lakshmana, we welcome you to this sacred Kolu celebration.',
      sampleQuestionsTamil: [
        'இராமன் ஏன் வனவாசம் சென்றார்?',
        'சீதா தேவியின் பெருமை என்ன?',
        'இராமாயண கதையின் முக்கிய பாடம் என்ன?'
      ],
      sampleQuestionsEnglish: [
        'Why did Rama go to the forest?',
        'What makes Ramayana an enduring epic?',
        'Why is the Pattabhishekam set displayed in Kolu?'
      ],
    ),

    // 4. HANUMAN
    KoluCharacter(
      id: 'hanuman',
      nameTamil: 'அனுமன்',
      nameEnglish: 'Lord Hanuman',
      titleTamil: 'சஞ்சீவி ராயர் (பக்தி மற்றும் பலத்தின் சிகரம்)',
      titleEnglish: 'Embodiment of Devotion and Courage',
      emoji: '🐒',
      assetImagePath: 'assets/images/kolu_hanuman.png',
      colorHex: '#C85A32',
      introTamil: 'அனுமன் இராமபிரானின் தீவிர பக்தர், அளப்பரிய பலமும் கூரிய புத்தியும் நற்பண்பும் கொண்ட சிரஞ்சீவி.',
      introEnglish: 'Hanuman is the devoted emissary of Lord Rama, known for unmatched strength, humility, and unwavering loyalty.',
      whoIsTamil: 'அஞ்சனை மற்றும் கேசரியின் புதல்வர், வாயு பகவானின் அருள் பெற்றவர்.',
      whoIsEnglish: 'Son of Anjana and Kesari, blessed with divine speed and strength by Vayu (Wind God).',
      storyTamil: 'இலக்குமணன் மயக்கமடைந்த போது, மூலிகையை அடையாளம் தெரியாமல் சஞ்சீவி மலையையே தூக்கி வந்து உயிரைக் காப்பாற்றினார்.',
      storyEnglish: 'When Lakshmana was wounded in battle, Hanuman flew across the subcontinent and lifted the entire Sanjeevani mountain to bring life-saving herbs.',
      importanceTamil: 'அடக்கம், சேவை மனப்பான்மை மற்றும் தன்னலமற்ற பக்தியின் அடையாளம்.',
      importanceEnglish: 'Demonstrates that true strength lies in humility and service.',
      whyInKoluTamil: 'அனுமனின் உருவம் அனைவருக்கும் தைரியத்தையும் தன்னம்பிக்கையையும் அளிக்கிறது.',
      whyInKoluEnglish: 'Hanuman dolls represent supreme faith and heroic strength in Navratri displays.',
      moralTamil: 'உண்மையான பக்தி மற்றும் முயற்சியால் முடியாதது எதுவுமில்லை.',
      moralEnglish: 'Faith and dedication can move mountains.',
      dialogueTamil: 'ஜெய் ஸ்ரீராம்! நான் அனுமன். இராம நாமத்தின் மகிமையையும் சேவையின் பலனையும் உணருங்கள்!',
      dialogueEnglish: 'Jai Shri Ram! I am Hanuman. Pure devotion and humble service bring infinite strength into life.',
      sampleQuestionsTamil: [
        'அனுமன் சஞ்சீவி மலையை ஏன் தூக்கினார்?',
        'அனுமனின் நற்பண்புகள் என்னென்ன?',
        'அனுமனை வழிபட்டால் என்ன பலன் கிடைக்கும்?'
      ],
      sampleQuestionsEnglish: [
        'Why did Hanuman carry the Sanjeevani hill?',
        'What are the qualities of Hanuman?',
        'What does Hanuman represent in Kolu?'
      ],
    ),

    // 5. SHIVA & PARVATI
    KoluCharacter(
      id: 'shiva',
      nameTamil: 'சிவன் & பார்வதி',
      nameEnglish: 'Lord Shiva & Parvati',
      titleTamil: 'அர்த்தநாரீஸ்வரர் (இயற்கையும் புருஷனும்)',
      titleEnglish: 'Cosmic Power & Divine Motherhood',
      emoji: '🔱',
      assetImagePath: 'assets/images/kolu_shiva.png',
      colorHex: '#1B1B3A',
      introTamil: 'பரமசிவனும் பார்வதி தேவியும் பிரபஞ்சத்தின் ஆக்கலுக்கும் அழித்தலுக்கும் காரணமான அருள் தெய்வங்கள்.',
      introEnglish: 'Lord Shiva and Goddess Parvati embody the cosmic balance of nature and consciousness.',
      whoIsTamil: 'கைலாய வாசன் சிவன் மற்றும் சக்தியின் வடிவான பார்வதி அன்னை. விநாயகர் மற்றும் முருகனின் பெற்றோர்.',
      whoIsEnglish: 'The divine couple of Mount Kailash, parents of Ganesha and Murugan, representing total harmony.',
      storyTamil: 'பாற்கடலை தேவர்களும் அசுரர்களும் கடைந்தபோது வெளிவந்த ஆலால விஷத்தை உலகைக் காக்க சிவன் பருகி நீலகண்டரானார்.',
      storyEnglish: 'When the cosmic ocean was churned and lethal poison emerged, Shiva drank it to save creation, earning the name Neelakantha.',
      importanceTamil: 'தியாகம், தியானம் மற்றும் குடும்ப அமைதியின் உன்னத அடையாளம்.',
      importanceEnglish: 'Symbolizes meditation, cosmic dance (Tandava), and motherly compassion.',
      whyInKoluTamil: 'கைலாய காட்சி மற்றும் சிவன்-பார்வதி பொம்மைகள் கொலுவின் மையப்பகுதியில் தெய்வீக அதிர்வை தருகின்றன.',
      whyInKoluEnglish: 'Kailash scenes are traditionally crafted to bless homes with peace and spiritual energy.',
      moralTamil: 'உலக நன்மைக்காக சுயநலத்தைத் தியாகம் செய்வதே உயர்ந்த பண்பு.',
      moralEnglish: 'Selfless sacrifice for the greater good protects the universe.',
      dialogueTamil: 'வணக்கம்! கைலாயத்திலிருந்து பரமசிவனும் பார்வதியும் உங்களை வாழ்த்துகிறோம். தியானமும் அமைதியும் பெருகட்டும்!',
      dialogueEnglish: 'Greetings! Lord Shiva and Parvati extend blessings of peace, meditation, and balance to all of you.',
      sampleQuestionsTamil: [
        'சிவன் ஏன் ஆலால விஷத்தைப் பருகினார்?',
        'அர்த்தநாரீஸ்வரர் வடிவம் உணர்த்தும் பாடம் என்ன?',
        'பார்வதி தேவியின் நவராத்திரி சிறப்பு என்ன?'
      ],
      sampleQuestionsEnglish: [
        'Why did Lord Shiva drink the poison?',
        'What does Ardhanarishvara represent?',
        'What is Parvati\'s significance in Navratri?'
      ],
    ),

    // 6. MURUGAN
    KoluCharacter(
      id: 'murugan',
      nameTamil: 'முருகன்',
      nameEnglish: 'Lord Murugan',
      titleTamil: 'தமிழ் கடவுள் & கார்த்திகேயன்',
      titleEnglish: 'Lord of Beauty, Courage and Tamil Heritage',
      emoji: '🦚',
      assetImagePath: 'assets/images/kolu_murugan.png',
      colorHex: '#7A0016',
      introTamil: 'முருகப்பெருமான் தமிழ்க் கடவுள் என்று போற்றப்படுகிறார். வேல் ஏந்திய அழகுத் தெய்வம், தீமைகளை அழிப்பவர்.',
      introEnglish: 'Lord Murugan (Kartikeya) is revered as the patron deity of the Tamil language, courage, and youth.',
      whoIsTamil: 'சிவன்-பார்வதியின் இளைய புதல்வர், சூரபத்மனை வென்ற சேனாதிபதி, வள்ளி-தெய்வானையின் மணாளன்.',
      whoIsEnglish: 'Son of Shiva and Parvati, commander of divine forces, holder of the sacred Vel (spear).',
      storyTamil: 'சூரபத்மன் என்ற அசுரன் உலகை அச்சுறுத்திய போது, தாய் பார்வதியிடம் வேல் பெற்று சூரசம்ஹாரம் செய்து உலகைக் காத்தார்.',
      storyEnglish: 'Equipped with the divine Spear (Vel) gifted by Goddess Parvati, Murugan vanquished Surapadman, restoring balance and wisdom.',
      importanceTamil: 'தமிழ் மொழி, அறிவு, தைரியம் மற்றும் இளமையின் சின்னம்.',
      importanceEnglish: 'Represents sharp wisdom (Vel), valour, and preservation of rich heritage.',
      whyInKoluTamil: 'ஆறுபடை வீடு காட்சிகளும் முருகன் பொம்மைகளும் தமிழ் கொலுவின் அடையாளமாகும்.',
      whyInKoluEnglish: 'Arupadai Veedu sets highlight Tamil culture and spiritual devotion on Kolu steps.',
      moralTamil: 'அறிவும் தைரியமும் சேரும் போது தீமை அழிந்து நன்மை வெல்லும்.',
      moralEnglish: 'Wisdom combined with courage conquers all ignorance.',
      dialogueTamil: 'வெற்றிவேல் முருகன் புகழுக்கு அரோகரா! தமிழ் மண்ணின் வீரத்தையும் அழகையும் என்றும் போற்றுங்கள்!',
      dialogueEnglish: 'Vetrivel Muruganukku Harohara! I am Murugan. Protect standard values with wisdom and strength!',
      sampleQuestionsTamil: [
        'முருகன் ஏன் தமிழ் கடவுள் எனப்படுகிறார்?',
        'வேல் உணர்த்தும் தத்துவம் என்ன?',
        'ஆறுபடை வீடுகள் எவை?'
      ],
      sampleQuestionsEnglish: [
        'Why is Murugan called the Tamil God?',
        'What does the divine Vel symbolize?',
        'What are the 6 sacred abodes of Murugan?'
      ],
    ),

    // 7. SARASWATI
    KoluCharacter(
      id: 'saraswati',
      nameTamil: 'சரஸ்வதி',
      nameEnglish: 'Goddess Saraswati',
      titleTamil: 'கலைமகள் & கல்விக்கடவுள்',
      titleEnglish: 'Goddess of Knowledge, Music & Arts',
      emoji: '📚',
      assetImagePath: 'assets/images/kolu_saraswati.png',
      colorHex: '#D4AF37',
      introTamil: 'சரஸ்வதி தேவி கல்வி, கலை, இசை மற்றும் ஞானத்திற்கு அதிபதியான தாய்.',
      introEnglish: 'Goddess Saraswati is the revered deity of learning, arts, music, wisdom, and speech.',
      whoIsTamil: 'வெண்தாமரையில் வீற்றிருக்கும் கலைமகள், வீணை ஏந்தி அகிலத்திற்கு இசை வழங்குகிறாள்.',
      whoIsEnglish: 'Seated on a white lotus in pristine garments, holding the Veena and sacred scriptures.',
      storyTamil: 'நவராத்திரியின் ஒன்பதாம் நாள் சரஸ்வதி பூஜையாகக் கொண்டாடப்படுகிறது. அன்று புத்தகங்கள் மற்றும் கலைப் பொருட்களை வைத்து தேவியை வழிபடுவர்.',
      storyEnglish: 'Navaratri culminates with Saraswati Puja, where students and artists dedicate their books and instruments seeking her blessings.',
      importanceTamil: 'தூய்மை, கல்வி மற்றும் கலையின் உன்னத குறியீடு.',
      importanceEnglish: 'Embodiment of pure consciousness, creativity, and scholastic excellence.',
      whyInKoluTamil: 'மாணவர்களுக்கும் கலைஞர்களுக்கும் ஞானம் வழங்க கொலுவில் சரஸ்வதி சிலை சிறப்பாக அலங்கரிக்கப்படுகிறது.',
      whyInKoluEnglish: 'Essential in every Kolu display to inspire students, scholars, and musicians.',
      moralTamil: 'கல்வியே அழியாத பெருஞ்செல்வம்; அறிவைப் பகிர்வதே உண்மையான ஆனந்தம்.',
      moralEnglish: 'Knowledge is the greatest wealth that grows when shared.',
      dialogueTamil: 'வணக்கம்! நான் சரஸ்வதி. கல்வியும் கலையும் உங்கள் வாழ்க்கையை ஒளிரச் செய்யட்டும்!',
      dialogueEnglish: 'Welcome! I am Goddess Saraswati. May the light of knowledge and arts illuminate your path!',
      sampleQuestionsTamil: [
        'சரஸ்வதி பூஜை ஏன் கொண்டாடப்படுகிறது?',
        'சரஸ்வதியின் கையில் இருக்கும் வீணை உணர்த்துவது என்ன?',
        'கல்வியின் முக்கியத்துவம் என்ன?'
      ],
      sampleQuestionsEnglish: [
        'Why do we celebrate Saraswati Puja?',
        'What does the Veena represent?',
        'Why is Saraswati depicted in white?'
      ],
    ),

    // 8. LAKSHMI
    KoluCharacter(
      id: 'lakshmi',
      nameTamil: 'லட்சுமி',
      nameEnglish: 'Goddess Lakshmi',
      titleTamil: 'அலைமகள் & செல்வக்கடவுள்',
      titleEnglish: 'Goddess of Wealth and Prosperity',
      emoji: '🌸',
      assetImagePath: 'assets/images/kolu_lakshmi.png',
      colorHex: '#7A0016',
      introTamil: 'லட்சுமி தேவி செல்வம், தானியம், வெற்றி மற்றும் மங்களகரமான வாழ்வளிக்கும் அலைமகள்.',
      introEnglish: 'Goddess Lakshmi represents auspiciousness, abundance, fortune, and moral prosperity.',
      whoIsTamil: 'பாற்கடலில் அவதரித்த தேவி, விஷ்ணுவின் மார்பில் உறையும் நாயகி. அஷ்டலட்சுமியாக எட்டு வகை செல்வம் தருகிறாள்.',
      whoIsEnglish: 'Emerged from the cosmic ocean, consort of Lord Vishnu, granting 8 forms of wealth (Ashta Lakshmi).',
      storyTamil: 'தேவர்களும் அசுரர்களும் பாற்கடலைக் கடைந்தபோது கமலம் ஏந்தி அவதரித்து, திருமாலுக்கு மாலை அணிவித்து லோகமாதாவானாள்.',
      storyEnglish: 'During the Churning of the Ocean, Lakshmi emerged gracefully on a lotus and chose Vishnu as her eternal companion.',
      importanceTamil: 'பொருள் செல்வம் மட்டுமல்லாது ஆரோக்கியம், அமைதி மற்றும் நல்லெண்ணத்தின் அதிபதி.',
      importanceEnglish: 'Symbolizes holistic prosperity including health, generosity, and joy.',
      whyInKoluTamil: 'வீட்டில் லட்சுமி கடாட்சம் பெறவும் வளம் பெருகவும் நவராத்திரியில் லட்சுமி தாயாரை வணங்குகிறோம்.',
      whyInKoluEnglish: 'Decorating Lakshmi dolls invokes auspiciousness and positive vibrations in every household.',
      moralTamil: 'தர்ம வழியில் சம்பாதிக்கும் செல்வமே நிலைத்து நிற்கும்.',
      moralEnglish: 'True prosperity flourishes through righteous living and generosity.',
      dialogueTamil: 'வணக்கம்! நான் லட்சுமி தேவி. உங்கள் இல்லங்களிலும் உள்ளங்களிலும் வளமும் அமைதியும் நிரம்பட்டும்!',
      dialogueEnglish: 'Greetings! I am Goddess Lakshmi. May your home be blessed with harmony, joy, and prosperity!',
      sampleQuestionsTamil: [
        'அஷ்ட லட்சுமிகள் யார் யார்?',
        'பாற்கடலில் லட்சுமி தேவி எவ்வாறு அவதரித்தார்?',
        'லட்சுமி கடாட்சம் பெற என்ன செய்ய வேண்டும்?'
      ],
      sampleQuestionsEnglish: [
        'What are the 8 forms of Ashta Lakshmi?',
        'How did Goddess Lakshmi emerge from the ocean?',
        'What does true wealth mean in Indian culture?'
      ],
    ),

    // 9. DURGA
    KoluCharacter(
      id: 'durga',
      nameTamil: 'துர்க்கை',
      nameEnglish: 'Goddess Durga',
      titleTamil: 'மஹிஷாசுரமர்த்தினி (சக்தி தேவி)',
      titleEnglish: 'Vanquisher of Evil & Supreme Mother',
      emoji: '🪷',
      assetImagePath: 'assets/images/kolu_durga.png',
      colorHex: '#7A0016',
      introTamil: 'துர்க்கா தேவி அநீதியை அழித்து நன்மையைக் காக்கும் ஆதி பராசக்தி.',
      introEnglish: 'Goddess Durga is the warrior form of Parvati, representing cosmic strength that subdues negativity.',
      whoIsTamil: 'தேவர்களின் கூட்டுச் சக்தியால் உருவான வீரத் தாய், சிம்ம வாகனத்தில் ஏறி தீமைகளை வதம் செய்பவள்.',
      whoIsEnglish: 'Created by the combined cosmic energies of the deities, riding a lion to defend virtue.',
      storyTamil: 'துன்புறுத்திய மஹிஷாசுரனுடன் ஒன்பது நாட்கள் போர் புரிந்து பத்தாம் நாள் (விஜயதசமி) அவனை வீழ்த்தி வெற்றி பெற்றாள்.',
      storyEnglish: 'Durga fought Mahishasura for nine nights and triumphed on the tenth day (Vijayadashami), giving rise to Navratri.',
      importanceTamil: 'பெண் சக்தி, வீரம் மற்றும் தீமையை எதிர்க்கும் தைரியத்தின் அடையாளம்.',
      importanceEnglish: 'Symbolizes empowerment, protection, and the triumph of good over evil.',
      whyInKoluTamil: 'நவராத்திரி திருவிழாவே துர்க்கையின் வெற்றியைப் போற்றும் விழாவாகும். கொலுவின் மையப்புள்ளி துர்க்கையே!',
      whyInKoluEnglish: 'Navratri specifically celebrates Durga\'s victory; hence her idol is central to the entire festival.',
      moralTamil: 'அநீதியைக் கண்டு அஞ்சாமல் தைரியத்துடன் எதிர்த்து நிற்க வேண்டும்.',
      moralEnglish: 'Stand firm against injustice; light always overcomes darkness.',
      dialogueTamil: 'வணக்கம்! நான் துர்க்கை தேவி. தீமைகளை எதிர்த்துப் போராடும் வீரமும் துணிவும் உங்களில் எப்போதும் இருக்கட்டும்!',
      dialogueEnglish: 'Greetings! I am Goddess Durga. Let courage, righteousness, and inner strength protect your spirit!',
      sampleQuestionsTamil: [
        'நவராத்திரி பண்டிகை ஏன் கொண்டாடப்படுகிறது?',
        'மஹிஷாசுரமர்த்தினி கதையின் பாடம் என்ன?',
        'துர்க்கையின் சிம்ம வாகனம் உணர்த்துவது என்ன?'
      ],
      sampleQuestionsEnglish: [
        'Why do we celebrate Navratri?',
        'What is the story of Durga and Mahishasura?',
        'What does Durga\'s lion represent?'
      ],
    ),

    // 10. TRADITIONAL VILLAGE SCENE
    KoluCharacter(
      id: 'village_scene',
      nameTamil: 'கிராமிய / விவசாயி காட்சி',
      nameEnglish: 'Traditional Village & Farmer Scene',
      titleTamil: 'கிராமத்து கொலு (தமிழர் பாரம்பரியம்)',
      titleEnglish: 'Tamil Heritage Village Life',
      emoji: '🌾',
      assetImagePath: 'assets/images/kolu_village.png',
      colorHex: '#C85A32',
      introTamil: 'கிராமியக் காட்சிகள் தமிழ்நாட்டின் இயற்கை எழிலையும், உழவுத் தொழிலையும், மண்ணின் மணத்தையும் பறைசாற்றுகின்றன.',
      introEnglish: 'Traditional village sets capture the authentic culture, agriculture, and community spirit of rural Tamil Nadu.',
      whoIsTamil: 'உழவர்கள், மண்பாண்டக் கலைஞர்கள், கிராமப்புற இல்லங்கள் மற்றும் கால்நடைகள் அடங்கிய அமைதிமிகு காட்சி.',
      whoIsEnglish: 'Depicts farmers tilling fields, potters, traditional huts, and village bazaars in harmonious coexistence.',
      storyTamil: 'உழவே தலை சிறந்த தொழில். "சுழன்றும்ஏர்ப் பின்னது உலகம்" என்று திருவள்ளுவர் உழவின் பெருமையைக் கூறுகிறார்.',
      storyEnglish: 'Celebrates the philosophy of Thirukkural which declares agriculture as the backbone of human society.',
      importanceTamil: 'உணவு அளிக்கும் விவசாயிகளையும், கிராமப்புற கலைகளையும் மதிக்க நமக்கு கற்றுத் தருகிறது.',
      importanceEnglish: 'Teaches gratitude toward farmers and preserves cultural roots.',
      whyInKoluTamil: 'கொலுவின் கீழ் படிகளில் கிராமத்து சந்தை மற்றும் விவசாயக் காட்சிகளை வைப்பது தமிழ் பாரம்பரிய வழக்கமாகும்.',
      whyInKoluEnglish: 'Positioned on lower Kolu steps to honor everyday life, hard work, and rural harmony.',
      moralTamil: 'உணவு அளிக்கும் உழவர்களையும் இயற்கையையும் தெய்வமாக மதிக்க வேண்டும்.',
      moralEnglish: 'Respect nature and honor the hard work of those who feed the world.',
      dialogueTamil: 'வணக்கம்! எங்கள் கிராமத்து கொலு காட்சிக்கு உங்களை அன்போடு வரவேற்கிறோம். உழவையும் இயற்கையையும் போற்றுவோம்!',
      dialogueEnglish: 'Welcome to our traditional Tamil village set! Let us cherish our roots and honor agriculture!',
      sampleQuestionsTamil: [
        'கொலுவில் ஏன் கிராமக் காட்சிகள் வைக்கப்படுகின்றன?',
        'உழவுத் தொழிலின் முக்கியத்துவம் என்ன?',
        'கிராமிய கலைகள் எவ்வாறு பாதுகாக்கப்படுகின்றன?'
      ],
      sampleQuestionsEnglish: [
        'Why are village scenes included in Kolu?',
        'What is the significance of agriculture in Tamil culture?',
        'How does Kolu preserve rural heritage?'
      ],
    ),

    // 11. TRADITIONAL WEDDING SCENE
    KoluCharacter(
      id: 'wedding_scene',
      nameTamil: 'கல்யாண கொலு காட்சி',
      nameEnglish: 'Traditional Tamil Wedding Kolu Scene',
      titleTamil: 'மாப்பிள்ளை அழைப்பு & தாலி கட்டுதல்',
      titleEnglish: 'Sacred Tamil Wedding Heritage',
      emoji: '🪔',
      assetImagePath: 'assets/images/kolu_wedding.png',
      colorHex: '#D4AF37',
      introTamil: 'செட்டிநாடு / தமிழ் பாரம்பரிய திருமண பொம்மைகள் இரு குடும்பங்களின் இணைப்பையும் சடங்குகளையும் விளக்குகின்றன.',
      introEnglish: 'Traditional Tamil wedding sets beautifully portray the sacred rituals, music, and joy of Indian marriage.',
      whoIsTamil: 'மணமகன், மணமகள், நாதஸ்வரக் கலைஞர்கள், உறவினர்கள் மற்றும் மங்கள வாத்தியங்கள் அடங்கிய அலங்காரம்.',
      whoIsEnglish: 'Features bride and groom in traditional attire, Nadaswaram musicians, and festive feast setups.',
      storyTamil: 'தமிழர் கலாச்சாரத்தில் திருமணம் என்பது தனிநபர் இணக்கம் மட்டுமல்ல, இரு குடும்பங்கள் மற்றும் சமூகத்தின் புனித பந்தமாகும்.',
      storyEnglish: 'In Tamil tradition, marriage is a divine union linking families, ethics, and cultural traditions.',
      importanceTamil: 'மங்களம், உறவுகளின் மதிப்பு மற்றும் பாரம்பரிய சடங்குகளை இளைய தலைமுறைக்கு கற்பிக்கிறது.',
      importanceEnglish: 'Passes down sacred matrimonial values and artistic doll-making craft.',
      whyInKoluTamil: 'மரப்பாச்சி மற்றும் செட்டிநாடு கல்யாண பொம்மைகள் கொலுவின் கவர்ச்சிகரமான அம்சமாகும்.',
      whyInKoluEnglish: 'Marapachi dolls dressed as bride and groom are cherished heirlooms handed down generations.',
      moralTamil: 'குடும்ப உறவுகளையும் பாரம்பரிய சடங்குகளையும் போற்றி பாதுகாப்போம்.',
      moralEnglish: 'Foster strong family bonds, respect traditions, and celebrate togetherness.',
      dialogueTamil: 'மங்களகரமான தமிழ் திருமண காட்சிக்கு நல்வரவு! நல்வாழ்த்துகளுடன் குடும்ப பந்தத்தைப் போற்றுவோம்!',
      dialogueEnglish: 'A warm welcome to our traditional Tamil wedding presentation! Celebrating family, music, and sacred bonds!',
      sampleQuestionsTamil: [
        'மரப்பாச்சி பொம்மைகள் என்றால் என்ன?',
        'தமிழ் திருமணத்தின் முக்கிய சடங்குகள் யாவை?',
        'கொலுவில் திருமண செட் வைப்பதன் நோக்கம் என்ன?'
      ],
      sampleQuestionsEnglish: [
        'What are Marapachi wooden dolls?',
        'What are the key rituals in a Tamil wedding?',
        'Why are wedding sets passed down as heirlooms?'
      ],
    ),
  ];

  static KoluCharacter getById(String id) {
    return characters.firstWhere(
      (c) => c.id.toLowerCase() == id.toLowerCase(),
      orElse: () => characters.first,
    );
  }

  /// Intelligent fallback matcher for Demo Mode
  static KoluCharacter matchFromKeyword(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('ganesha') || lower.contains('vinayagar') || lower.contains('pillayar') || lower.contains('விநாயக')) {
      return getById('ganesha');
    }
    if (lower.contains('krishna') || lower.contains('kannan') || lower.contains('கிருஷ்ண')) {
      return getById('krishna');
    }
    if (lower.contains('rama') || lower.contains('sita') || lower.contains('ராம')) {
      return getById('rama');
    }
    if (lower.contains('hanuman') || lower.contains('anjaneya') || lower.contains('அனுமன்')) {
      return getById('hanuman');
    }
    if (lower.contains('shiva') || lower.contains('sivan') || lower.contains('parvati') || lower.contains('சிவன்')) {
      return getById('shiva');
    }
    if (lower.contains('murugan') || lower.contains('karthikeya') || lower.contains('முருகன்')) {
      return getById('murugan');
    }
    if (lower.contains('saraswati') || lower.contains('சரஸ்வதி')) {
      return getById('saraswati');
    }
    if (lower.contains('lakshmi') || lower.contains('லட்சுமி')) {
      return getById('lakshmi');
    }
    if (lower.contains('durga') || lower.contains('துர்க்கை')) {
      return getById('durga');
    }
    if (lower.contains('village') || lower.contains('farmer') || lower.contains('கிராம')) {
      return getById('village_scene');
    }
    if (lower.contains('wedding') || lower.contains('marriage') || lower.contains('கல்யாண')) {
      return getById('wedding_scene');
    }
    // Default fallback
    return getById('ganesha');
  }
}
