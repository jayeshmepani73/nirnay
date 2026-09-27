// ignore_for_file: avoid_print

import 'iast_to_devanagari.dart' as dev;
import 'iast_to_devanagari.dart' show IastToDevanagariString;

import 'iast_to_gujarati.dart' as guj;
import 'iast_to_gujarati.dart' show IastToGujaratiString;

import 'iast_to_plain_english.dart' as eng;
import 'iast_to_plain_english.dart' show IastToPlainEnglish;

// Shared smoke-test examples for the script transliterators.
const transliterationSmokeSamples = <String>[
  // ---------- BASIC EXAMPLES ----------
  'Kṛṣṇa',
  'Śiva',
  'Rāma',
  'vrata',
  'jñāna',
  'yajña',
  'kṣetra',
  'Gaṅgā',
  'Śrīmad Bhāgavatam',
  'saṃskāra',
  'saṃkalpa',
  'Saṃskṛta',
  'Siṃha',
  'Pāṇḍava',
  'Lakṣmaṇa',
  'Hṛṣīkeśa',
  'pañcāṅga',
  'candra',
  'Kathā',
  'Pūjā',
  'Māyā',
  'Aśvattha',
  'Sūrya',
  'Dharma',
  'oṃ',
  'ṛṣi',
  "so'ham",
  'Hare Kṛṣṇa, Rāma-Rāma!',
  'Kr̥ṣṇa',

  // ---------- LOWERCASE / ADDITIONAL VARIANT FORMS ----------
  'rāma',
  'kṛṣṇa',
  'śiva',
  'lakṣmaṇa',
  'saṃskṛta',
  'Aum',
  'baḷa',
  'dharma-kṣetra',
  'qaumī ġazal faḍa',
  'awśika',
  'uueśa',
  'oṃ namaḥ śivāya',

  // ---------- VISARGA & ANUSVĀRA EDGE CASES ----------
  'duḥkha',
  'antaḥkaraṇa',
  'niḥśvāsa',
  'duḥśāsana',
  'saṃsāra',
  'saṃyoga',
  'saṃvāda',
  'siṃha',
  'saṃhitā',
  'aṃśa',
  'saṃśaya',
  'saṅkalpa',
  'sañcaya',
  'khaṇḍa',
  'daṇḍa',

  // ---------- COMPLEX CONJUNCTS ----------
  'sattva',
  'tattva',
  'mahattva',
  'buddhi',
  'śuddhi',
  'mantra',
  'yantra',
  'kārtikeya',
  'mūrti',
  'kīrtana',
  'prakṛti',
  'vikrama',
  'cakra',
  'vajra',
  'agra',
  'nigraha',
  'pratiṣṭhā',
  'adhiṣṭhāna',
  'niṣṭhā',
  'utkṣepa',
  'saṅkṣepa',
  'sākṣī',
  'dīkṣā',
  'mokṣa',
  'vṛkṣa',
  'pakṣa',
  'sūkṣma',
  'tīkṣṇa',
  'dhyāna',
  'adhyāya',
  'madhya',
  'vidyā',
  'uddyoga',
  'paryaṅka',
  'ārya',
  'kārya',
  'vīrya',
  'sva',
  'svara',
  'svapna',
  'śvāsa',
  'īśvara',
  'aiśvarya',
  'dhvaja',
  'pakva',
  'vākya',
  'satya',
  'nitya',
  'mṛtyu',
  'bhrātṛ',
  'pitṛ',
  'mātṛ',
  'dātṛ',
  'bhrātr̥',
  'mitra',
  'citra',
  'putra',
  'rāṣṭra',
  'śāstra',
  'astra',
  'yajñopavīta',
  'vijñāna',
  'ājñā',
  'prājña',
  'yajñeśvara',
  'jñātṛ',

  // ---------- ASPIRATED CONSONANT CLUSTERS ----------
  'agni',
  'vighna',
  'cihna',
  'brāhmaṇa',
  'brahman',
  'vahni',
  'jihvā',
  'gṛhṇa',
  'uṣṇa',
  'viṣṇu',
  'vaiṣṇava',
  'kārtsnya',
  'autsukya',
  'mātsarya',

  // ---------- SPECIAL VOWEL COMBINATIONS ----------
  'gau',
  'nau',
  'vai',
  'kau',
  'aupaniṣada',
  'aihikā',
  'audārya',
  'ṛṇam',
  'ṝṇa',
  'ḷkāra',
  'ḹkāra',
  'ṛtam',
  'ṛddhi',
  'ṛṣabha',
  'kḷpta',
  'dṛṣṭi',
  'sṛṣṭi',
  'vṛddha',

  // ---------- CHANDRABINDU ----------
  'cā̐da',
  'mā̐',

  // ---------- AVAGRAHA ----------
  "te'pi",
  "sa'pi",
  "sā'dhvī",
  "tathā'pi",
  "cā'haṁ",

  // ---------- COMPOUNDS & PHRASES ----------
  'ŚrīmadBhagavadGītā',
  'saccidānanda',
  'sadānanda',
  'paramānanda',
  'brahmānanda',
  'RādhāKṛṣṇa',
  'ŚivaLiṅga',
  'nārāyaṇa',
  'nārāyaṇīya',
  'mahābhārata',
  'rāmāyaṇa',
  'vālmīki',
  'vyāsa',
  'pārvatī',
  'gaṇapati',
  'gaṇeśa',
  'durgā',
  'kālī',
  'sarasvatī',
  'lakṣmī',
  'pārvatīpati',
  'umāmaheśvara',
  'nandikeśvara',
  'viśvanātha',
  'jagannātha',
  'raghunātha',
  'sītārāma',
  'rādhāramaṇa',
  'govinda',
  'gopāla',
  'mādhava',
  'keśava',
  'vāsudeva',
  'sarvottama',
  'nirguṇa',
  'saguṇa',
  'nirākāra',
  'sākāra',
  'nirvikalpa',
  'savikalpa',
  'aham',
  'aham̐',
  'brahma',
  'brahmā',
  'brahmaṇe',
  'brahmaṇaḥ',
  'ātma',
  'ātmanaḥ',
  'paramātma',
  'paramātmā',
  'jīvātma',
  'jīvātmā',

  // ---------- NUMBERS / SPECIAL ----------
  'Om̐',
  'Oṁ',
  'oṁ',
  'śrīḥ',
  'guruḥ',
  'bhagavān',
  'mahān',
  'rājan',
  'ātman',

  // ---------- VERY LONG WORDS ----------
  'antaryāmitva',
  'vyavahārika',
  'pāramārthika',
  'ādhidaivika',
  'ādhibhautika',
  'ādhyātmika',
  'prātibhāsika',
  'vaiśeṣika',
  'sāṅkhyayoga',
  'aṣṭāṅgayoga',
  'haṭhayoga',
  'rājayoga',
  'karmayoga',
  'bhaktiyoga',
  'jñānayoga',
  'dhyānayoga',
  'prāṇāyāma',
  'pratyāhāra',
  'dhāraṇā',
  'samādhi',
  'samādhī',

  // ---------- DECLINED FORMS ----------
  'putrāya',
  'putrasya',
  'putreṇa',
  'putrebhyaḥ',
  'putrāṇām',
  'putreṣu',
  'nadyām',
  'nadyāḥ',
  'gurave',
  'guroḥ',
  'munayaḥ',
  'munīnām',
  'munibhiḥ',
  'phalam',
  'phalāni',
  'phaleṣu',

  // ---------- DECOMPOSED UNICODE (NFD) ----------
  'Śiva', // decomposed Ś
  'Rāma', // decomposed ā
  'śānti', // fully decomposed
  'kr̥ṣṇa', // lowercase decomposed

  // ---------- MIXED CONTENT ----------
  'Kṛṣṇa said "namaste" to Arjuna',
  '123 Kṛṣṇa 456',
  'Kṛṣṇa\nRāma',
  '  Śiva   ',
  '',
  'a',
  'ā',

  // ---------- ULTIMATE EDGE CASES ----------
  'kṛtsna',
  'tryambaka',
  'sāṁkhya',
  'sāṃkhya',
  'Upaniṣad',
  'upaniṣat',
  'jagat',
  'vāri',
  'madhu',
  'manāṁsi',
  'havīṁṣi',
  'ekādaśa',
  'dvādaśa',
  'trayodaśa',
  'caturdaśa',
  'pañcadaśa',
  'ṣoḍaśa',
  'saptadaśa',
  'aṣṭādaśa',
  'ūnaviṃśati',
  'viṃśati',
  'triṃśat',
  'catvāriṃśat',
  'pañcāśat',
  'ṣaṣṭi',
  'saptati',
  'aśīti',
  'navati',
  'śatam',
  'sahasram',
  'ayutam',
  'niyutam',
  'prayutam',
  'koṭi',

  // ---------- COMMON MANTRA ENDINGS ----------
  'namaḥ',
  'svāhā',
  'vaṣaṭ',
  'svadhā',
  'oṁ namaḥ śivāya',
  'oṁ namo nārāyaṇāya',
  'hariḥ oṁ',
  'śāntiḥ śāntiḥ śāntiḥ',

  // ---------- SANSKRIT / HINDI-BORROWED FORMS ----------
  'śraddhā',
  'kriyā',
  'upādhyāya',
  'anugraha',
  'saṃjñā',
  'vidyālaya',
  'bhāratīya',
  'rājya',
  'kāvya',
  'śikṣā',
  'śikṣaka',
  'saṃskṛti',
  'bhakti',
  'śakti',
  'mahimā',
  'udyoga',
  'tyāga',
  'upayoga',

  // ---------- EXTENDED INDIC / ISO-STYLE VOWEL FORMS ----------
  'ĕka',
  'ăgama',
  'êka',
  'ĕkānta',
  'ŏjas',
  'ŏmka',
  'kævalya',
  'koeśa',
  'kōeśvara',
  'kooeśa',
  'kawśika',
  'kueśa',
  'kūeśa',
  'kuueśa',
  'ê̄śa',
  'ā̂tman',
  'a̍gni',
  'a̎nna',
  'a̱tman',
  'a̲nanta',

  // Decomposed equivalents of some vowel forms
  'ăgama',
  'ĕkānta',
  'ŏmka',

  // ---------- EXTENDED INDIC / ISO-STYLE CONSONANT FORMS ----------
  'ṉāda',
  'ṟāja',
  'ḻīlā',
  'ġaṇa',
  'ǧana',
  'žaṭa',
  'ẏajña',
  'ʔāgama',
  'ɗaṇḍa',
  'ɓakti',
  'k͟haṇḍa',
  'xaṇḍa',
  'ḫāna',
  'ƞaṭa',
  'ŋaṇa',
  'ħaṭha',
  'ẖara',
  'ḏharma',
  'ṯīkā',
  'ḳarma',
  'ẓamāna',
  'ṡakti',
  'ṙṣi',
  'ḍḍa',
  'yyaśa',
  'ggaṇa',
  'jjaṭa',

  // ---------- DECOMPOSED / REORDERED COMBINING-MARK EDGE CASES ----------
  'ṝṣi',
  'ḹka',
  'ṣ́akti',
  'śaṅkara',
  'ñāna',
  'ṁaṅgala',
  'ṃ̄',
  'ā̐nanda',
  'a̐̄nanda',
  'ōṃkāra',
  'ḥṛdaya',
  'ḵṣetra',
  'g̱aṇeśa',
  'żikr',

  // Extra decomposed/reordered variants from other arrays
  'ṝṣi',
  'ṝṣi',
  'ḹka',
  'ḹka',
  'ṣ́akti',
  'śaṅkara',
  'ñāna',
  'ṁaṅgala',
  'ṃ̄',
  'ā̐nanda',
  'ōṃkāra',
  'ḥṛdaya',
  'ḵṣetra',
  'żikr',

  // ---------- AMBIGUOUS / PROFILE-SENSITIVE REGIONAL FORMS ----------
  'ṛaka',
  'ṛhaṇa',
  'ṟāma',
  'ẏogin',
  'žaṇa',
  'xaiva',
  'k͟hāna',
  'ġaurī',
  'ǧñāna',
  'ḻakṣmī',

  // ---------- VEDIC / CHANTING MARK TOLERANCE IN LATIN INPUT ----------
  'agním',
  'agnìm',
  'sómā',
  'prāṇá',
  'ṛ̀ta',
  'ṛ́ṣi',
  'ā́tman',
  'ū̀rjā',
  'ḷ́kāra',
  'm̐tra',

  // ---------- NOISY LATIN / LOANWORD DIACRITIC INPUT ----------
  'façade-mantra',
  'piñata-yajña',
  'São-saṃskāra',
  'naïve-vedānta',
  'œuvre-yoga',
  'smørrebrød-śāstra',
  'Łódź-kṣetra',
  'straße-dharma',
  'Þora-tantra',
  'ðarma-śāstra',

  // ---------- MIXED PUNCTUATION / WORD-BOUNDARY STRESS TESTS ----------
  'śrī-kṛṣṇa',
  'śrī/kṛṣṇa',
  'śrī.kṛṣṇa',
  'śrī,kṛṣṇa',
  'śrī:kṛṣṇa',
  'śrī;kṛṣṇa',
  '(kṛṣṇa)',
  '[śiva]',
  '{rāma}',
  '"gītā"',
  "'jñāna'",
  '...saṃsāra...',
  'kṛṣṇa—rāma',
  'śiva–śakti',
  'oṁ/śāntiḥ/śāntiḥ',
  "te'pi, sa'pi, tathā'pi",

  // ---------- CASE / TITLECASE / ALLCAPS STRESS TESTS ----------
  'KṚṢṆA',
  'ŚRĪMADBHAGAVADGĪTĀ',
  'JÑĀNAYOGA',
  'KĔŚAVA',
  'KǦAṆA',
  'KƊA',
  'KƁA',
  'OṂ NAMAḤ ŚIVĀYA',

  // ---------- DENSE COMPOUNDS / LONGER SCHOLARLY FORMS ----------
  'sarvajñātmabhāva',
  'paramārthasatya',
  'śabdānuśāsana',
  'adhyavasāya',
  'anirvacanīyatā',
  'prajñāpāramitā',
  'mahāvākyārtha',
  'sarvasaṃskārānityatā',
  'duḥkhānupaśyanā',
  'caitanyamātra',
  'svātantryaśakti',
  'śāstrārthavicāra',
  'brahmavidyārṇava',

  // ---------- VEDIC YAJURVEDA SHLOKAS (perfected accent-aligned IAST) ----------
  // These strings are round-trip verified: IAST → Devanagari == original text.
  'ìṣe tvòrje tvā́ vā̀yavá stha dèvo váḥ savìtā prārpáyatù śreṣṭhátamāyà karmáṇà āpyā́yadhva maghnyā̀ indrā́ya bhā̀gaṃ pràjāvátīranamī̀vā áyàkṣmā mā vá stèna ī́śatà māghaśám̐so dhrùvā àsmin gopátau syāta bàhvīryajámānasya pàśūnpā́hi || 1 ||',
  "vasóḥ pàvitrámasì dyaúrasi pṛthìvyàsi mātàriśváno ghàrmò'si vìśvadhā́ asi |",
  'paràmeṇà dhāmnā̀ dṛm̐hásvà mā hvā̀rmā té yàjñapátirhvārṣīt || 2 ||',
  'vasóḥ pàvitrámasi śàtadhā́raṁ vasóḥ pàvitrámasi sàhasrádhāram |',
  'dèvastvā́ savìtā púnātù vasóḥ pàvitréṇa śàtadhā́reṇa sùpvā kāmádhukṣaḥ || 3 ||',
  'sā vìśvāyùḥ sā vìśvakármā̀ sā vìśvadhā́yāḥ |',
  'indrásya tvā bhā̀gam̐ somènātácmì viṣṇó hàvyam̐ rákṣa || 4 ||',
  'agné vratapate vràtaṃ cáriṣyāmì tacchákeyaṁ̀ tanmé rādhyatām | ìdamàhamanṛ́tātsàtyamùpaími || 5 ||',
  'kastvā́ yunaktì sa tvā́ yunaktì kasmaí tvā yunaktì tasmaí tvā yunakti | karmáṇe vāṁ̀ veṣā́ya vām || 6 ||',
  'pratyúṣṭàm̐ rakṣàḥ pratyúṣṭā̀ arā́tayò niṣṭáptàm̐ rakṣò niṣṭáptā̀ arā́tayaḥ | ùrvantàríkṣàmanvémi || 7 ||',
  "dhū́rasì dhūrvà dhūrvántaṁ̀ dhūrvà taṃ yò'smāndhūrvátì taṃ dhū́rvà yaṃ vàyaṃ dhūrvā́maḥ |",
  'dèvā́nāmasì vahnítamàm̐ sasnítamaṁ̀ paprítamaṁ̀ juṣṭátamaṃ devàhūtámam || 8 ||',
  'viṣṇústvā kramatāmùru vātā̀yāpáhatàm̐ rakṣò yacchántāṁ̀ pañcá || 9 ||',
  "dèvasyá tvā savìtuḥ prásàve'śvinórbā̀hubhyā́m pū̀ṣṇo hastā́bhyām |",
  'àgnayè juṣṭáṃ gṛhṇāmyàgnīṣomā́bhyāṁ̀ juṣṭáṃ gṛhṇāmi || 10 ||',
  "bhū̀tā́ya tvā̀ nārā́taye svàrabhìvikhyéṣaṁ̀ dṛm̐hántāṁ̀ duryā́ḥ pṛthìvyāmùrvantàríkṣàmanvémi pṛthìvyāstvā̀ nābhaú sādayā̀myàdítīyā ùpasthe'gné hàvyam̐ rákṣa || 11 ||",
  'pàvitré stho vaiṣṇàvyaù savìturváḥ prasàva utpúnā̀myacchídreṇa pàvitréṇà sūryásya ràśmibhíḥ |',
  "devī́rāpo agreguvo agrepùvo'grá ìmamàdya yàjñaṃ náyàtāgré yàjñapátim̐ sùdhātúṃ yàjñápatiṃ devàyuvám || 12 ||",
  "yùṣmā indró'vṛṇīta vṛtràtūryé yū̀yamindrámavṛṇīdhvaṃ vṛtràtūryè prokṣítā stha |",
  'àgnayé tvā̀ juṣṭáṃ̀ prokṣā́myàgnīṣomā́bhyāṃ tvā̀ juṣṭáṃ̀ prokṣā́mi |',
  "daivyā́yà karmáṇe śundhadhvaṃ devayàjyāyaì yadvo'śúddhāḥ parājàghnurìdaṃ vàstacchúndhāmi || 13 ||",
  "śarmā̀syavádhūtàm̐ rakṣo'vádhūtā̀ arā́tayò 'dítyā̀stvagásì pratì tvādítirvettu | adrírasi vānaspàtyo grāvā́'si pṛ̀thubúdhnàḥ pratì tvā'dítyā̀stvagvéttu || 14 ||",
];

// ---------------------------------------------------------------------------
// VEDIC ROUND-TRIP TEST DATA
// Each record: (iastInput, expectedDevanagari, label)
// Pipeline: IAST → iast_to_devanagari → compare vs expected Devanagari
// ---------------------------------------------------------------------------
const _vedicRoundTrip = <(String, String, String)>[
  (
    'ìṣe tvòrje tvā́ vā̀yavá stha dèvo váḥ savìtā prārpáyatù śreṣṭhátamāyà karmáṇà āpyā́yadhva maghnyā̀ indrā́ya bhā̀gaṃ pràjāvátīranamī̀vā áyàkṣmā mā vá stèna ī́śatà māghaśám̐so dhrùvā àsmin gopátau syāta bàhvīryajámānasya pàśūnpā́hi || 1 ||',
    'इ॒षे त्वो॒र्जे त्वा॑ वा॒यव॑ स्थ दे॒वो व॑ः सवि॒ता प्रार्प॑यतु॒ श्रेष्ठ॑तमाय॒ कर्म॑ण॒ आप्या॑यध्व मघ्न्या॒ इन्द्रा॑य भा॒गं प्र॒जाव॑तीरनमी॒वा अ॑य॒क्ष्मा मा व॑ स्ते॒न ई॑शत॒ माघश॑ँसो ध्रु॒वा अ॒स्मिन् गोप॑तौ स्यात ब॒ह्वीर्यज॑मानस्य प॒शून्पा॑हि || 1 ||',
    'Mantra 1',
  ),
  (
    "vasóḥ pàvitrámasì dyaúrasi pṛthìvyàsi mātàriśváno ghàrmò'si vìśvadhā́ asi |",
    'वसो॑ः प॒वित्र॑मसि॒ द्यौ॑रसि पृथि॒व्य॒सि मात॒रिश्व॑नो घ॒र्मो॒ऽसि वि॒श्वधा॑ असि |',
    'Mantra 2a',
  ),
  (
    'paràmeṇà dhāmnā̀ dṛm̐hásvà mā hvā̀rmā té yàjñapátirhvārṣīt || 2 ||',
    'पर॒मे॒ण॒ धाम्ना॒ दृँह॑स्व॒ मा ह्वा॒र्मा ते॑ य॒ज्ञप॑तिर्ह्वार्षीत् || 2 ||',
    'Mantra 2b',
  ),
  (
    'vasóḥ pàvitrámasi śàtadhā́raṁ vasóḥ pàvitrámasi sàhasrádhāram |',
    'वसो॑ः प॒वित्र॑मसि श॒तधा॑रं वसो॑ः प॒वित्र॑मसि स॒हस्र॑धारम् |',
    'Mantra 3a',
  ),
  (
    'dèvastvā́ savìtā púnātù vasóḥ pàvitréṇa śàtadhā́reṇa sùpvā kāmádhukṣaḥ || 3 ||',
    'दे॒वस्त्वा॑ सवि॒ता पु॑नातु॒ वसो॑ः प॒वित्रे॑ण श॒तधा॑रेण सु॒प्वा काम॑धुक्षः || 3 ||',
    'Mantra 3b',
  ),
  (
    'sā vìśvāyùḥ sā vìśvakármā̀ sā vìśvadhā́yāḥ |',
    'सा वि॒श्वायु॒ः सा वि॒श्वक॑र्मा॒ सा वि॒श्वधा॑याः |',
    'Mantra 4a',
  ),
  (
    'indrásya tvā bhā̀gam̐ somènātácmì viṣṇó hàvyam̐ rákṣa || 4 ||',
    'इन्द्र॑स्य त्वा भा॒गँ सोमे॒नातन॑च्मि॒ विष्णो॑ ह॒व्यँ र॑क्ष || 4 ||',
    'Mantra 4b',
  ),
  (
    'agné vratapate vràtaṃ cáriṣyāmì tacchákeyaṁ̀ tanmé rādhyatām | ìdamàhamanṛ́tātsàtyamùpaími || 5 ||',
    'अग्ने॑ व्रतपते व्र॒तं च॑रिष्यामि॒ तच्छ॑केयं॒ तन्मे॑ राध्यताम् | इ॒द॒मह॒मनृ॑तात्स॒त्यमु॒पै॑मि || 5 ||',
    'Mantra 5',
  ),
  (
    'kastvā́ yunaktì sa tvā́ yunaktì kasmaí tvā yunaktì tasmaí tvā yunakti | karmáṇe vāṁ̀ veṣā́ya vām || 6 ||',
    'कस्त्वा॑ युनक्ति॒ स त्वा॑ युनक्ति॒ कस्मै॑ त्वा युनक्ति॒ तस्मै॑ त्वा युनक्ति | कर्म॑णे वां॒ वेषा॑य वाम् || 6 ||',
    'Mantra 6',
  ),
  (
    'pratyúṣṭàm̐ rakṣàḥ pratyúṣṭā̀ arā́tayò niṣṭáptàm̐ rakṣò niṣṭáptā̀ arā́tayaḥ | ùrvantàríkṣàmanvémi || 7 ||',
    'प्रत्यु॑ष्ट॒ँ रक्ष॒ः प्रत्यु॑ष्टा॒ अरा॑तयो॒ निष्ट॑प्त॒ँ रक्षो॒ निष्ट॑प्ता॒ अरा॑तयः | उ॒र्वन्त॒रि॑क्ष॒मन्वे॑मि || 7 ||',
    'Mantra 7',
  ),
  (
    "dhū́rasì dhūrvà dhūrvántaṁ̀ dhūrvà taṃ yò'smāndhūrvátì taṃ dhū́rvà yaṃ vàyaṃ dhūrvā́maḥ |",
    'धू॑रसि॒ धूर्व॒ धूर्व॑न्तं॒ धूर्व॒ तं यो॒ऽस्मान्धूर्व॑ति॒ तं धू॑र्व॒ यं व॒यं धूर्वा॑मः |',
    'Mantra 8a',
  ),
  (
    'dèvā́nāmasì vahnítamàm̐ sasnítamaṁ̀ paprítamaṁ̀ juṣṭátamaṃ devàhūtámam || 8 ||',
    'दे॒वा॑नामसि॒ वह्नि॑तम॒ँ सस्नि॑तमं॒ पप्रि॑तमं॒ जुष्ट॑तमं देव॒हूत॑मम् || 8 ||',
    'Mantra 8b',
  ),
  (
    'viṣṇústvā kramatāmùru vātā̀yāpáhatàm̐ rakṣò yacchántāṁ̀ pañcá || 9 ||',
    'विष्णु॑स्त्वा क्रमतामु॒रु वाता॒याप॑हत॒ँ रक्षो॒ यच्छ॑न्तां॒ पञ्च॑ || 9 ||',
    'Mantra 9',
  ),
  (
    "dèvasyá tvā savìtuḥ prásàve'śvinórbā̀hubhyā́m pū̀ṣṇo hastā́bhyām |",
    'दे॒वस्य॑ त्वा सवि॒तुः प्र॑स॒वेऽश्विनो॑र्बा॒हुभ्या॑म् पू॒ष्णो हस्ता॑भ्याम् |',
    'Mantra 10a',
  ),
  (
    'àgnayè juṣṭáṃ gṛhṇāmyàgnīṣomā́bhyāṁ̀ juṣṭáṃ gṛhṇāmi || 10 ||',
    'अ॒ग्नये॒ जुष्ट॑ं गृह्णाम्य॒ग्नीषोमा॑भ्यां॒ जुष्ट॑ं गृह्णामि || 10 ||',
    'Mantra 10b',
  ),
  (
    "bhū̀tā́ya tvā̀ nārā́taye svàrabhìvikhyéṣaṁ̀ dṛm̐hántāṁ̀ duryā́ḥ pṛthìvyāmùrvantàríkṣàmanvémi pṛthìvyāstvā̀ nābhaú sādayā̀myàdítīyā ùpasthe'gné hàvyam̐ rákṣa || 11 ||",
    'भू॒ता॑य त्वा॒ नारा॑तये स्व॒रभि॒विख्ये॑षं॒ दृँह॑न्तां॒ दुर्या॑ः पृथि॒व्यामु॒र्वन्त॒रि॑क्ष॒मन्वे॑मि पृथि॒व्यास्त्वा॒ नाभौ॑ सादया॒म्य॒दि॑तीया उ॒पस्थेऽग्ने॑ ह॒व्यँ र॑क्ष || 11 ||',
    'Mantra 11',
  ),
  (
    'pàvitré stho vaiṣṇàvyaù savìturváḥ prasàva utpúnā̀myacchídreṇa pàvitréṇà sūryásya ràśmibhíḥ |',
    'प॒वित्रे॑ स्थो वैष्ण॒व्यौ॒ सवि॒तुर्व॑ः प्रस॒व उत्पु॑ना॒म्यच्छि॑द्रेण प॒वित्रे॑ण॒ सूर्य॑स्य र॒श्मिभि॑ः |',
    'Mantra 12a',
  ),
  (
    "devī́rāpo agreguvo agrepùvo'grá ìmamàdya yàjñaṃ náyàtāgré yàjñapátim̐ sùdhātúṃ yàjñápatiṃ devàyuvám || 12 ||",
    'देवी॑रापो अग्रेगुवो अग्रेपु॒वोऽग्र॑ इ॒मम॒द्य य॒ज्ञं न॑य॒ताग्रे॑ य॒ज्ञप॑तिँ सु॒धातु॑ं य॒ज्ञ॑पतिं देव॒युव॑म् || 12 ||',
    'Mantra 12b',
  ),
  (
    "yùṣmā indró'vṛṇīta vṛtràtūryé yū̀yamindrámavṛṇīdhvaṃ vṛtràtūryè prokṣítā stha |",
    'यु॒ष्मा इन्द्रो॑ऽवृणीत वृत्र॒तूर्ये॑ यू॒यमिन्द्र॑मवृणीध्वं वृत्र॒तूर्ये॒ प्रोक्षि॑ता स्थ |',
    'Mantra 13a',
  ),
  (
    'àgnayé tvā̀ juṣṭáṃ̀ prokṣā́myàgnīṣomā́bhyāṃ tvā̀ juṣṭáṃ̀ prokṣā́mi |',
    'अ॒ग्नये॑ त्वा॒ जुष्ट॑ं॒ प्रोक्षा॑म्य॒ग्नीषोमा॑भ्यां त्वा॒ जुष्ट॑ं॒ प्रोक्षा॑मि |',
    'Mantra 13b',
  ),
  (
    "daivyā́yà karmáṇe śundhadhvaṃ devayàjyāyaì yadvo'śúddhāḥ parājàghnurìdaṃ vàstacchúndhāmi || 13 ||",
    'दैव्या॑य॒ कर्म॑णे शुन्धध्वं देवय॒ज्यायै॒ यद्वोऽशु॑द्धाः पराज॒घ्नुरि॒दं व॒स्तच्छु॑न्धामि || 13 ||',
    'Mantra 13c',
  ),
  (
    "śarmā̀syavádhūtàm̐ rakṣo'vádhūtā̀ arā́tayò 'dítyā̀stvagásì pratì tvādítirvettu | adrírasi vānaspàtyo grāvā́'si pṛ̀thubúdhnàḥ pratì tvā'dítyā̀stvagvéttu || 14 ||",
    "शर्मा॒स्यव॑धूत॒ँ रक्षोऽव॑धूता॒ अरा॑तयो॒ 'दि॑त्या॒स्त्वग॑सि॒ प्रति॒ त्वादि॑तिर्वेत्तु | अद्रि॑रसि वानस्प॒त्यो ग्रावा॑ऽसि पृ॒थुबु॑ध्न॒ः प्रति॒ त्वाऽदि॑त्या॒स्त्वग्वे॑त्तु || 14 ||",
    'Mantra 14',
  ),
];

void main() {
  print('================================================================');
  print('          IAST SCRIPT TRANSLITERATORS UNIFIED TEST SUITE         ');
  print('================================================================\n');

  runDevanagariTests();
  runGujaratiTests();
  runPlainEnglishTests();
  runVedicRoundTripTests();
}

// ---------------------------------------------------------------------------
// VEDIC ROUND-TRIP VERIFICATION
// Pipeline: IAST (roman) → iast_to_devanagari → compare vs original Devanagari
// ---------------------------------------------------------------------------
void runVedicRoundTripTests() {
  print('\n================================================================');
  print(' 4. VEDIC ROUND-TRIP: IAST → Devanagari vs Original Devanagari');
  print('================================================================');

  const opts = dev.IastToDevanagariOptions(
    punctuationPolicy: dev.IastToDevanagariPunctuationPolicy.preserve,
  );

  var pass = 0;
  var fail = 0;
  for (final (iast, expected, label) in _vedicRoundTrip) {
    final got = iast.toDevanagariFromIast(options: opts);
    final ok = got == expected;
    if (ok) {
      pass++;
      print('  ✓ $label');
    } else {
      fail++;
      print('  ✗ $label');
      // Per-character diff to pinpoint exact mismatch positions
      final gl = got.runes.toList();
      final el = expected.runes.toList();
      final len = gl.length > el.length ? gl.length : el.length;
      final sb = StringBuffer('    DIFF  got|exp@pos : ');
      for (var k = 0; k < len; k++) {
        final g = k < gl.length ? gl[k] : -1;
        final e = k < el.length ? el[k] : -1;
        if (g != e) {
          final gs = g >= 0
              ? 'U+${g.toRadixString(16).toUpperCase().padLeft(4, "0")}'
              : 'END';
          final es = e >= 0
              ? 'U+${e.toRadixString(16).toUpperCase().padLeft(4, "0")}'
              : 'END';
          sb.write('[$gs|$es@$k]');
        }
      }
      print(sb);
      print('    GOT: $got');
      print('    EXP: $expected');
    }
  }
  print(
      '\n  Result: $pass passed, $fail failed out of ${_vedicRoundTrip.length} mantras.');
}

void runDevanagariTests() {
  // ===========================================================================
  // 1. DEVANAGARI TRANSLITERATOR TESTS
  // ===========================================================================
  print('----------------------------------------------------------------');
  print(' 1. DEVANAGARI TRANSLITERATOR SAMPLES');
  print('----------------------------------------------------------------');
  for (final s in transliterationSmokeSamples) {
    print('"$s" -> "${s.toDevanagariFromIast()}"');
  }

  print('\n[Devanagari Option: Digits Policy (convertToScript)]');
  const devDigitOpts = dev.IastToDevanagariOptions(
      digitPolicy: dev.IastToDevanagariDigitPolicy.convertToScript);
  print(
      '  "12345" -> "${'12345'.toDevanagariFromIast(options: devDigitOpts)}"');

  print('\n[Devanagari Option: Danda Policy (indicDanda)]');
  const devDandaOpts = dev.IastToDevanagariOptions(
      punctuationPolicy: dev.IastToDevanagariPunctuationPolicy.indicDanda);
  print(
      '  "End. Double end.." -> "${'End. Double end..'.toDevanagariFromIast(options: devDandaOpts)}"');

  print('\n[Devanagari Option: OM Policy (useOmSign)]');
  const devOmOpts = dev.IastToDevanagariOptions(
      omPolicy: dev.IastToDevanagariOmPolicy.useOmSign);
  print(
      '  "oṃ namaḥ śivāya" -> "${'oṃ namaḥ śivāya'.toDevanagariFromIast(options: devOmOpts)}"');

  print(
      '\n[Devanagari Profile: strictIast vs extendedIndic Vowel/Flap Ambiguity]');
  const devStrict =
      dev.IastToDevanagariOptions(profile: dev.RomanizationProfile.strictIast);
  const devExtended = dev.IastToDevanagariOptions(
      profile: dev.RomanizationProfile.extendedIndic);
  for (final s in ['ṛaka', 'ṛhaṇa']) {
    print(
        '  "$s" (strictIast)     -> "${s.toDevanagariFromIast(options: devStrict)}"');
    print(
        '  "$s" (extendedIndic)  -> "${s.toDevanagariFromIast(options: devExtended)}"');
  }
}

void runGujaratiTests() {
  // ===========================================================================
  // 2. GUJARATI TRANSLITERATOR TESTS
  // ===========================================================================
  print('\n----------------------------------------------------------------');
  print(' 2. GUJARATI TRANSLITERATOR SAMPLES');
  print('----------------------------------------------------------------');
  for (final s in transliterationSmokeSamples) {
    print('"$s" -> "${s.toGujaratiFromIast()}"');
  }

  print('\n[Gujarati Option: Digits Policy (convertToScript)]');
  const gujDigitOpts = guj.IastToGujaratiOptions(
      digitPolicy: guj.IastToGujaratiDigitPolicy.convertToScript);
  print('  "12345" -> "${'12345'.toGujaratiFromIast(options: gujDigitOpts)}"');

  print('\n[Gujarati Option: Danda Policy (indicDanda)]');
  const gujDandaOpts = guj.IastToGujaratiOptions(
      punctuationPolicy: guj.IastToGujaratiPunctuationPolicy.indicDanda);
  print(
      '  "End. Double end.." -> "${'End. Double end..'.toGujaratiFromIast(options: gujDandaOpts)}"');

  print('\n[Gujarati Option: OM Policy (useOmSign)]');
  const gujOmOpts =
      guj.IastToGujaratiOptions(omPolicy: guj.IastToGujaratiOmPolicy.useOmSign);
  print(
      '  "oṃ namaḥ śivāya" -> "${'oṃ namaḥ śivāya'.toGujaratiFromIast(options: gujOmOpts)}"');

  print(
      '\n[Gujarati Profile: strictIast vs extendedIndic Vowel/Flap Ambiguity]');
  const gujStrict =
      guj.IastToGujaratiOptions(profile: guj.RomanizationProfile.strictIast);
  const gujExtended =
      guj.IastToGujaratiOptions(profile: guj.RomanizationProfile.extendedIndic);
  for (final s in ['ṛaka', 'ṛhaṇa']) {
    print(
        '  "$s" (strictIast)     -> "${s.toGujaratiFromIast(options: gujStrict)}"');
    print(
        '  "$s" (extendedIndic)  -> "${s.toGujaratiFromIast(options: gujExtended)}"');
  }
}

void runPlainEnglishTests() {
  // ===========================================================================
  // 3. PLAIN ENGLISH TRANSLITERATOR TESTS
  // ===========================================================================
  print('\n----------------------------------------------------------------');
  print(' 3. PLAIN ENGLISH TRANSLITERATOR SAMPLES (DEFAULT OPTIONS)');
  print('----------------------------------------------------------------');
  for (final s in transliterationSmokeSamples) {
    print('"$s" -> "${s.toPlainEnglishFromIast()}"');
  }

  print('\n[Plain English Option: Keep Final "a" (scholarly)]');
  const keepA = eng.IastPlainEnglishOptions(finalA: eng.FinalAPolicy.keep);
  for (final s in ['Rāma', 'vrata', 'Kṛṣṇa', 'Lakṣmaṇa', 'yātrā']) {
    print('  "$s" -> "${s.toPlainEnglishFromIast(options: keepA)}"');
  }

  print('\n[Plain English Option: Always Drop Final "a" (Hindi-style)]');
  const dropA = eng.IastPlainEnglishOptions(finalA: eng.FinalAPolicy.drop);
  for (final s in ['Rāma', 'vrata', 'Kṛṣṇa', 'Lakṣmaṇa', 'yātrā']) {
    print('  "$s" -> "${s.toPlainEnglishFromIast(options: dropA)}"');
  }

  print('\n[Plain English Option: jñ as "jna" (instead of default "gy")]');
  const jna = eng.IastPlainEnglishOptions(jna: eng.JnaPolicy.jna);
  for (final s in ['jñāna', 'yajña']) {
    print('  "$s" -> "${s.toPlainEnglishFromIast(options: jna)}"');
  }

  print('\n[Plain English Option: Extended Indic Profile (x -> kh)]');
  const engExtended = eng.IastPlainEnglishOptions(
      profile: eng.RomanizationProfile.extendedIndic);
  for (final s in ['xaṇḍa', 'xaiva', 'qaum']) {
    print('  "$s" -> "${s.toPlainEnglishFromIast(options: engExtended)}"');
  }

  print(
      '\n[Plain English Option: Hunterian Profile (v->w, visarga absorption, dynamic syncope)]');
  const hunterian =
      eng.IastPlainEnglishOptions(profile: eng.RomanizationProfile.hunterian);
  final hunterianDemos = [
    'Rāma',
    'Kṛṣṇa',
    'Lakṣmaṇa',
    'laṛkā',
    'Rāmacandra',
    'Gorakhapura',
    'Sarasvatī',
    'Īśvara',
    'pañcāṅga',
    'duḥkha',
    'Devadatta',
    'Jaideva',
    'Kalyāṇapura',
    'Nārāyaṇapura',
    'Hariprasāda',
    'Kṛṣṇadāsa'
  ];
  for (final s in hunterianDemos) {
    print('  "$s" -> "${s.toPlainEnglishFromIast(options: hunterian)}"');
  }

  print(
      '\n[Plain English Option: strictIast blocks Hunterian simplifications]');
  const engStrict =
      eng.IastPlainEnglishOptions(profile: eng.RomanizationProfile.strictIast);
  for (final s in ['Sarasvatī', 'Rāmacandra', 'duḥkha']) {
    print('  "$s" -> "${s.toPlainEnglishFromIast(options: engStrict)}"');
  }
}
