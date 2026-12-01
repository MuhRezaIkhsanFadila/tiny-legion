extends RefCounted

# Kamus teks Tiny Legion: key -> {"id": ..., "en": ...}.
# Dipakai oleh main.gd dan semua view lewat Locale.render() / Locale.t().
# Semua key wajib punya teks id dan en tidak kosong (dikunci tests/test_locale.gd).

const LANGS := ["id", "en"]
const DEFAULT_LANG := "id"
const SETTINGS_PATH := "user://tiny_legion_settings.json"

const KEYS := {
	# --- Menu ---
	"MENU_TITLE": {"id": "TINY  LEGION", "en": "TINY  LEGION"},
	"MENU_SUBTITLE": {"id": "COMMAND DECK · TURNAMEN ROBOT KAMPUS", "en": "COMMAND DECK · CAMPUS ROBOT TOURNAMENT"},
	"MENU_NEW_GAME": {"id": "MAIN BARU", "en": "NEW GAME"},
	"MENU_CONTINUE": {"id": "LANJUTKAN", "en": "CONTINUE"},
	"MENU_SAVED_RUN": {"id": "MISI %d · HP %d · KOIN %d", "en": "MISSION %d · HP %d · COINS %d"},
	"MENU_TAGLINE": {"id": "Lima robot · dua garis depan · tiga cadangan · sinergi tipe", "en": "Five robots · two frontline · three bench · type synergy"},
	"MENU_HOW_TO_PLAY": {"id": "CARA MAIN", "en": "HOW TO PLAY"},
	"MENU_LANGUAGE": {"id": "BAHASA: %s", "en": "LANGUAGE: %s"},

	# --- Cara main ---
	"HOWTO_TITLE": {"id": "CARA MAIN · EMPAT LANGKAH", "en": "HOW TO PLAY · FOUR STEPS"},
	"HOWTO_STEP_1": {"id": "1. TOKO — beli robot dengan koin. Tiga salinan robot yang sama otomatis menyatu dan bintangnya naik (★★).", "en": "1. SHOP — buy robots with coins. Three copies of the same robot merge automatically and gain a star (★★)."},
	"HOWTO_STEP_2": {"id": "2. FORMASI — isi lima slot: dua garis depan, tiga garis belakang. Sinergi tipe memberi bonus HP, ATK, dan gauge.", "en": "2. FORMATION — fill five slots: two frontline, three backline. Type synergy grants HP, ATK, and gauge bonuses."},
	"HOWTO_STEP_3": {"id": "3. BERTANDING — lima lawan lima berjalan otomatis. Tiap hero memakai skill elemennya sendiri.", "en": "3. BATTLE — five versus five resolves automatically. Each hero casts its own elemental skill."},
	"HOWTO_STEP_4": {"id": "4. HADIAH — menang memberi 6 koin lalu pilih upgrade, +4 koin, atau +15 HP. Kalah memotong 15 HP markas.", "en": "4. REWARD — winning grants 6 coins, then choose an upgrade, +4 coins, or +15 HP. Losing costs 15 base HP."},
	"HOWTO_FOOTER": {"id": "Lima misi kampus. HP markas 0 = permainan berakhir.", "en": "Five campus missions. Base HP at 0 = game over."},

	# --- HUD / umum ---
	"COMMON_BACK": {"id": "KEMBALI", "en": "BACK"},
	"COMMON_CHOOSE": {"id": "PILIH", "en": "CHOOSE"},
	"UPGRADE_PICK_TITLE": {"id": "PILIH ROBOT", "en": "CHOOSE A ROBOT"},
	"UPGRADE_PICK_SUBTITLE": {"id": "UPGRADE SATU KARTU YANG LAYAK", "en": "UPGRADE ONE ELIGIBLE CARD"},
	"CAMPUS_NORTH": {"id": "KAMPUS 1", "en": "CAMPUS 1"},
	"CAMPUS_EAST": {"id": "KAMPUS 2", "en": "CAMPUS 2"},
	"CAMPUS_SOUTH": {"id": "KAMPUS 3", "en": "CAMPUS 3"},
	"CAMPUS_WEST": {"id": "KAMPUS 4", "en": "CAMPUS 4"},
	# Nama tempat misi (MissionData.location). Acronym yang sudah lazim dipakai
	# resmi (FISIP, FTI) tetap dipertahankan, bukan dikarang ulang.
	"CAMPUS_NAME_HUKUM": {"id": "HUKUM", "en": "LAW"},
	"CAMPUS_NAME_FISIP": {"id": "FISIP", "en": "SOCIAL & POLITICAL SCIENCES"},
	"CAMPUS_NAME_STUDI_ISLAM": {"id": "STUDI ISLAM", "en": "ISLAMIC STUDIES"},
	"CAMPUS_NAME_FTI": {"id": "FTI", "en": "FTI"},
	"CAMPUS_NAME_LAPANGAN_UTAMA": {"id": "LAPANGAN UTAMA", "en": "MAIN FIELD"},
	"COMMON_MENU": {"id": "MENU", "en": "MENU"},
	"COMMON_SKIP": {"id": "LEWATI", "en": "SKIP"},
	"HUD_MISSION": {"id": "MISI %d/5", "en": "MISSION %d/5"},
	"HUD_HP": {"id": "HP %d", "en": "HP %d"},
	"HUD_COINS": {"id": "KOIN %d", "en": "COINS %d"},
	"HUD_DECK": {"id": "DECK %d/5", "en": "DECK %d/5"},

	# --- Toko / command deck ---
	"SHOP_BRAND": {"id": "TINY  LEGION    /    COMMAND DECK", "en": "TINY  LEGION    /    COMMAND DECK"},
	"SHOP_HUD": {"id": "MISI %d / 5     MARKAS %d HP     %d / 5 UNIT     %d KOIN", "en": "MISSION %d / 5     BASE %d HP     %d / 5 UNITS     %d COINS"},
	"SHOP_HEADLINE": {"id": "SIAPKAN LEGION", "en": "PREPARE THE LEGION"},
	"SHOP_LOCATION": {"id": "%s · %s   /   Pilih robot, lalu klik slot untuk menukar posisi.", "en": "%s · %s   /   Pick a robot, then click a slot to swap positions."},
	"SHOP_FORMATION": {"id": "FORMASI TEMPUR     /     2 GARIS DEPAN · 3 GARIS BELAKANG", "en": "BATTLE FORMATION     /     2 FRONTLINE · 3 BACKLINE"},
	"SHOP_OFFERS": {"id": "REKRUTMEN  /  KARTU LEVEL 1", "en": "RECRUITMENT  /  LEVEL 1 CARDS"},
	"SHOP_OFFER_STATS": {"id": "%s · HP %d ATK %d", "en": "%s · HP %d ATK %d"},
	"SHOP_OFFER_SKILL": {"id": "%s · INIT %d · RNG %d", "en": "%s · INIT %d · RNG %d"},
	"SHOP_BUY": {"id": "BELI · %d", "en": "BUY · %d"},
	"SHOP_NO_COINS": {"id": "KOIN KURANG", "en": "NOT ENOUGH COINS"},
	"SHOP_REROLL": {"id": "REROLL\n1 KOIN", "en": "REROLL\n1 COIN"},
	"SHOP_BENCH": {"id": "CADANGAN\nKlik untuk memilih", "en": "BENCH\nClick to select"},
	"SHOP_SELL": {"id": "JUAL PILIHAN", "en": "SELL SELECTED"},
	"SHOP_DESELECT": {"id": "BATAL PILIH", "en": "CLEAR SELECTION"},
	"SHOP_UNBENCH": {"id": "KE CADANGAN", "en": "TO BENCH"},
	"SHOP_PLACE": {"id": "+ TEMPATKAN", "en": "+ PLACE"},
	"SHOP_LAUNCH": {"id": "MULAI MISI  /  5v5", "en": "START MISSION  /  5v5"},
	"SHOP_READY": {"id": "SIAP BERANGKAT", "en": "READY TO DEPLOY"},
	"SHOP_NEED_UNITS": {"id": "BUTUH %d/5 UNIT DI FORMASI", "en": "NEED %d/5 UNITS IN FORMATION"},
	"SHOP_HINT": {"id": "Pilih unit sesuai mode sebelum mulai.  /  Sinergi menghitung hero unik, bukan salinan.", "en": "Pick units for your mode before starting.  /  Synergy counts unique heroes, not copies."},
	"SHOP_RECRUIT_FUNDS": {"id": "DANA REKRUTMEN", "en": "RECRUITMENT FUNDS"},
	"SHOP_COINS_VALUE": {"id": "%d KOIN", "en": "%d COINS"},
	"SHOP_SLOT": {"id": "%02d   /   %s", "en": "%02d   /   %s"},
	"SHOP_SLOT_TOOLTIP": {"id": "Klik untuk memilih / menukar robot.", "en": "Click to select / swap robots."},
	"SHOP_TYPE_PROGRESS": {"id": "%s  %d/4   %s", "en": "%s  %d/4   %s"},
	"SHOP_BENCH_CARD": {"id": "%s  %s\nLV.%d", "en": "%s  %s\nLV.%d"},
	"SHOP_UNIT_TITLE": {"id": "%s  %s", "en": "%s  %s"},
	"SHOP_UNIT_META": {"id": "%s · LV.%d", "en": "%s · LV.%d"},
	"SHOP_SYNERGY": {"id": "SINERGI · HERO UNIK", "en": "SYNERGY · UNIQUE HEROES"},
	"SHOP_STARS": {"id": "Level 2 ×1.25 · Level 3 ×1.5 (hadiah)\n3 salinan sama otomatis menyatu. ★ ×1.4/×1.8", "en": "Level 2 ×1.25 · Level 3 ×1.5 (rewards)\n3 identical copies merge automatically. ★ ×1.4/×1.8"},
	"SHOP_STATS": {"id": "HP %d    ATK %d    INIT %d", "en": "HP %d    ATK %d    INIT %d"},
	"SHOP_BONUS_HP": {"id": "HP +%d%%", "en": "HP +%d%%"},
	"SHOP_BONUS_ATK": {"id": "ATK +%d%%", "en": "ATK +%d%%"},
	"SHOP_BONUS_GAUGE": {"id": "GAUGE +%d", "en": "GAUGE +%d"},
	"SHOP_NOTICE_POOR": {"id": "KOIN TIDAK CUKUP UNTUK %s", "en": "NOT ENOUGH COINS FOR %s"},
	"SHOP_NOTICE_REROLL": {"id": "REKRUTMEN DIPERBARUI", "en": "RECRUITMENT REFRESHED"},
	"SHOP_NOTICE_MERGE": {"id": "MERGE %s · %s · 3 SALINAN MENYATU", "en": "MERGE %s · %s · 3 COPIES FUSED"},
	"SHOP_NOTICE_DESELECT": {"id": "PILIHAN DIBATALKAN", "en": "SELECTION CLEARED"},
	"SHOP_NOTICE_SELECTED": {"id": "UNIT DIPILIH · KLIK SLOT LAIN UNTUK MENUKAR", "en": "UNIT SELECTED · CLICK ANOTHER SLOT TO SWAP"},
	"SHOP_NOTICE_BENCH": {"id": "UNIT DIPINDAH KE CADANGAN", "en": "UNIT MOVED TO BENCH"},
	"SHOP_NOTICE_SELL_BLOCKED": {"id": "UNIT TIDAK BISA DIJUAL SEKARANG", "en": "UNIT CANNOT BE SOLD RIGHT NOW"},
	"SHOP_NOTICE_SLOT_BLOCKED": {"id": "SLOT ITU BELUM BISA DIISI", "en": "THAT SLOT CANNOT BE FILLED YET"},
	"SHOP_NOTICE_PICK_FIRST": {"id": "PILIH UNIT DULU DARI CADANGAN ATAU SLOT", "en": "SELECT A UNIT FROM THE BENCH OR A SLOT FIRST"},

	"CARD_LEVEL": {"id": "LV.%d", "en": "LV.%d"},
	"CARD_PREDICTION_ADVANTAGE": {"id": "UNGGUL", "en": "ADVANTAGE"},
	"CARD_PREDICTION_BALANCED": {"id": "SEIMBANG", "en": "BALANCED"},
	"CARD_PREDICTION_RISKY": {"id": "BERISIKO", "en": "RISKY"},
	"CARD_USED": {"id": "DIPAKAI", "en": "USED"},
	"CARD_SKILL_OVERCLOCK": {"id": "Inisiatif dihitung dua kali", "en": "Initiative counts twice"},
	"CARD_SKILL_BULWARK": {"id": "Kontribusi HP +30%", "en": "HP contribution +30%"},
	"CARD_SKILL_MARKSMAN": {"id": "ATK +35% melawan Power", "en": "ATK +35% vs Power"},
	"CARD_SKILL_CLEAVE": {"id": "Kekuatan akhir +18%", "en": "Final power +18%"},
	"CARD_SKILL_FORTRESS": {"id": "Batasi keunggulan tipe lawan", "en": "Caps enemy type advantage"},
	"CARD_SKILL_BARRAGE": {"id": "Tambahkan Range x2", "en": "Adds Range ×2"},
	"CARD_SKILL_UNBREAKABLE": {"id": "Abaikan kerugian tipe", "en": "Ignores disadvantage"},
	"CARD_SKILL_DEMOLITION": {"id": "Kekuatan +15%, HP -10%", "en": "Power +15%, HP -10%"},

	# --- Briefing ---
	"BRIEF_TITLE": {"id": "MISI %d · %s", "en": "MISSION %d · %s"},
	"BRIEF_OPPONENT": {"id": "GAYA LAWAN · %s · %s", "en": "OPPONENT STYLE · %s · %s"},
	"BRIEF_REWARD": {"id": "HADIAH · 6 KOIN, LALU PILIH: UPGRADE / +4 KOIN / +15 HP", "en": "REWARD · 6 COINS, THEN CHOOSE: UPGRADE / +4 COINS / +15 HP"},
	"BRIEF_ENEMY_DECK": {"id": "DECK LAWAN · lima kartu", "en": "ENEMY DECK · five cards"},
	"BRIEF_PLAYER_DECK": {"id": "DECK KAMU · tiap kartu sekali per misi", "en": "YOUR DECK · each card once per mission"},
	"BRIEF_READY": {"id": "SIAP BERTANDING", "en": "READY TO FIGHT"},
	"BRIEF_COMMIT": {"id": "MULAI PERTEMPURAN", "en": "START BATTLE"},
	"BRIEF_PREVIEW_NOTE": {"id": "FASE INTEL · DECK LAWAN TERBUKA, FORMASI MASIH BISA DIUBAH", "en": "INTEL PHASE · ENEMY DECK IS OPEN, FORMATION STILL EDITABLE"},
	"SHOP_TARGET_FRONT": {"id": "SASARAN UTAMA", "en": "PRIMARY TARGET"},
	"SHOP_TARGET_TAUNT": {"id": "TAUNT DEPAN", "en": "FRONT TAUNT"},

	# --- Duel / hasil ronde (jalur 1v1 lama) ---
	"DUEL_ENEMY_CARD": {"id": "KARTU MUSUH", "en": "ENEMY CARD"},
	"DUEL_YOUR_PICK": {"id": "PILIHAN KAMU", "en": "YOUR PICK"},
	"DUEL_PICK_HINT": {"id": "KARTU KAMU · KLIK UNTUK MEMILIH", "en": "YOUR CARDS · CLICK TO SELECT"},
	"DUEL_START": {"id": "MULAI DUEL", "en": "START DUEL"},
	"DUEL_PICK_FIRST": {"id": "PILIH KARTU DI BAGIAN BAWAH", "en": "PICK A CARD FROM THE BOTTOM ROW"},
	"DUEL_TITLE": {"id": "HASIL RONDE", "en": "ROUND RESULT"},
	"DUEL_YOUR_MATH": {"id": "PERHITUNGAN KAMU", "en": "YOUR MATH"},
	"DUEL_ENEMY_MATH": {"id": "PERHITUNGAN LAWAN", "en": "ENEMY MATH"},
	"DUEL_SCORE": {"id": "%s   ·   KAMU %.1f  —  %.1f LAWAN", "en": "%s   ·   YOU %.1f  —  %.1f ENEMY"},
	"DUEL_CLAIM": {"id": "AMBIL HADIAH", "en": "CLAIM REWARD"},
	"DUEL_CONTINUE": {"id": "LANJUTKAN RONDE", "en": "CONTINUE"},
	"DUEL_NEXT_ROUND": {"id": "RONDE BARU", "en": "NEXT ROUND"},
	"RESULT_WIN": {"id": "KAMU MENANG", "en": "YOU WIN"},
	"RESULT_LOSE": {"id": "KAMU KALAH", "en": "YOU LOSE"},
	"RESULT_DRAW": {"id": "SERI", "en": "DRAW"},

	# --- Hasil pertempuran 5v5 ---
	"TEAM_RESULT_TITLE": {"id": "HASIL PERTEMPURAN", "en": "BATTLE RESULT"},
	"TEAM_RESULT_WIN": {"id": "LEGION BERTAHAN", "en": "LEGION HOLDS"},
	"TEAM_RESULT_LOSE": {"id": "AKADEMI MENANG", "en": "THE ACADEMY WINS"},
	"TEAM_RESULT_SUMMARY": {"id": "KOIN %d   ·   HP MARKAS %d   ·   %d AKSI", "en": "COINS %d   ·   BASE HP %d   ·   %d ACTIONS"},
	"TEAM_RESULT_SURVIVORS": {"id": "UNIT SELAMAT · %d/5", "en": "UNITS ALIVE · %d/5"},
	"TEAM_RESULT_NOBODY": {"id": "Tidak ada unit yang bertahan.", "en": "No unit survived."},
	"TEAM_RESULT_REWARDS": {"id": "HADIAH · UPGRADE SATU KARTU   /   +4 KOIN   /   +15 HP", "en": "REWARD · ONE CARD UPGRADE   /   +4 COINS   /   +15 HP"},
	"TEAM_RESULT_CLAIM": {"id": "PILIH HADIAH", "en": "CHOOSE REWARD"},
	"TEAM_RESULT_ADVANCE": {"id": "LANJUT", "en": "CONTINUE"},

	# --- Hadiah ---
	"REWARD_TITLE": {"id": "PILIH SATU HADIAH", "en": "CHOOSE ONE REWARD"},
	"REWARD_UPGRADE": {"id": "UPGRADE SATU KARTU", "en": "UPGRADE ONE CARD"},
	"REWARD_COINS": {"id": "TAMBAH 4 KOIN", "en": "ADD 4 COINS"},
	"REWARD_HEAL": {"id": "PULIHKAN 15 HP", "en": "RESTORE 15 HP"},
	"REWARD_HEAL_HINT": {"id": "Markas kembali lebih aman", "en": "Keeps the base safer"},
	"REWARD_COINS_HINT": {"id": "Bekal untuk toko misi berikutnya", "en": "Stock for the next mission shop"},
	"REWARD_UPGRADE_HINT": {"id": "Naikkan level 1 kartu pilihanmu · Level 2 stat ×1.25 · Level 3 stat ×1.5", "en": "Raise 1 card by one level · Level 2 stats ×1.25 · Level 3 stats ×1.5"},
	"REWARD_NO_ELIGIBLE": {"id": "Tidak ada kartu yang bisa di-upgrade — semua sudah level 3.", "en": "No card can be upgraded — all are level 3."},
	"REWARD_UPGRADE_FAILED": {"id": "Tidak ada kartu yang bisa dipilih", "en": "No eligible card to choose"},

	# --- Akhir run ---
	"END_CHAMPION": {"id": "JUARA TURNAMEN", "en": "TOURNAMENT CHAMPION"},
	"END_GAME_OVER": {"id": "PERMAINAN BERAKHIR", "en": "GAME OVER"},
	"END_MISSION_DONE": {"id": "MISI SELESAI", "en": "MISSION COMPLETE"},
	"END_MISSION_LOST": {"id": "MISI GAGAL", "en": "MISSION LOST"},
	"END_KEEP_PROGRESS": {"id": "MAIN LAGI mengulang dari awal: koleksi dan koin direset.", "en": "PLAY AGAIN restarts from scratch: collection and coins reset."},
	"END_ALL_MISSIONS": {"id": "Lima misi tuntas. Kamu juara kampus.", "en": "All five missions cleared. You are the campus champion."},
	"END_BACK_TO_SHOP": {"id": "KEMBALI KE TOKO", "en": "BACK TO SHOP"},
	"END_PLAY_AGAIN": {"id": "MAIN LAGI", "en": "PLAY AGAIN"},

	# --- Layar pertempuran 5v5 ---
	"TEAM_BATTLE_VICTORY": {"id": "MENANG · LEGION BERTAHAN", "en": "VICTORY · LEGION HOLDS"},
	"TEAM_BATTLE_DEFEAT": {"id": "KALAH · AKADEMI MENAHAN", "en": "DEFEAT · THE ACADEMY HOLDS"},
	"TEAM_BATTLE_DRAW": {"id": "SERI · HASIL SEIMBANG", "en": "DRAW · EVEN RESULT"},
	"TEAM_BATTLE_LOCKED": {"id": "HASIL TERKUNCI", "en": "RESULT LOCKED"},
	"TEAM_BATTLE_LOG": {"id": "CATATAN TEMPUR · 5 TERAKHIR", "en": "COMBAT LOG · LAST 5"},
	"TEAM_BATTLE_FRONT": {"id": "GARIS DEPAN →", "en": "FRONT LINE →"},
	"TEAM_BATTLE_FORMATION": {"id": "DEPAN 2 · BELAKANG 3", "en": "FRONT 2 · BACK 3"},
	"TEAM_BATTLE_ACTIONS": {"id": "AKSI %d / %d", "en": "ACTIONS %d / %d"},
	"TEAM_BATTLE_ALIVE": {"id": "5 / 5 HIDUP", "en": "5 / 5 ALIVE"},
	"TEAM_BATTLE_HP_TOTAL": {"id": "%d / %d HP", "en": "%d / %d HP"},
	"TEAM_BATTLE_ALIVE_COUNT": {"id": "%d / %d HIDUP", "en": "%d / %d ALIVE"},
	"TEAM_BATTLE_WAITING": {"id": "Replay berjalan otomatis. Pemenang belum ditentukan.", "en": "Replay is running automatically. The winner is not decided yet."},
	"TEAM_BATTLE_PLAY": {"id": "PUTAR", "en": "PLAY"},
	"TEAM_BATTLE_PAUSE": {"id": "JEDA", "en": "PAUSE"},
	"TEAM_BATTLE_DONE": {"id": "SELESAI", "en": "DONE"},
	"TEAM_BATTLE_HP_NOTE": {"id": "HP dihitung dari formula unit", "en": "HP is computed from the unit formula"},
	"TEAM_BATTLE_FRONT_LABEL": {"id": "DEPAN", "en": "FRONT"},
	"TEAM_BATTLE_BACK_LABEL": {"id": "BELAKANG", "en": "BACK"},
	"TEAM_BATTLE_EYEBROW": {"id": "TAYANGAN ULANG · 5 VS 5 · DETERMINISTIK", "en": "LIVE REPLAY · 5 VS 5 · DETERMINISTIC"},
	"TEAM_BATTLE_HEADLINE": {"id": "KONTAK DI GARIS DEPAN", "en": "FRONT LINE CONTACT"},
	"TEAM_BATTLE_ROSTER_PLAYER": {"id": "LEGION KAMU", "en": "YOUR LEGION"},
	"TEAM_BATTLE_ROSTER_ENEMY": {"id": "AKADEMI TEKNIK", "en": "ENGINEERING ACADEMY"},
	"TEAM_BATTLE_FRONT_INBOUND": {"id": "← GARIS DEPAN", "en": "← FRONT LINE"},
	"TEAM_BATTLE_SPEED": {"id": "KECEPATAN", "en": "SPEED"},
	"TEAM_BATTLE_REVEAL_HINT": {"id": "Pemenang terbuka setelah peristiwa terakhir.", "en": "The winner is revealed after the final event."},
	"TEAM_BATTLE_LOG_END": {"id": "Pertempuran selesai", "en": "Battle finished"},
	"TEAM_BATTLE_LOG_HEAL": {"id": "%s · PULIH +%d", "en": "%s · HEAL +%d"},
	"TEAM_BATTLE_LOG_SHIELD": {"id": "%s · PERISAI %d", "en": "%s · SHIELD %d"},
	"TEAM_BATTLE_LOG_STATUS": {"id": "%s · %s AKTIF", "en": "%s · %s ACTIVE"},
	"TEAM_BATTLE_LOG_STATUS_END": {"id": "%s · efek elemen berakhir", "en": "%s · element effect faded"},
	"TEAM_BATTLE_BANNER_HEAL": {"id": "%s · PULIH", "en": "%s · HEAL"},
	"TEAM_BATTLE_BANNER_SHIELD": {"id": "%s · PERISAI", "en": "%s · SHIELD"},

	# --- Elemen & status (id internal engine tetap Indonesia) ---
	"ELEMENT_API": {"id": "API", "en": "FIRE"},
	"ELEMENT_AIR": {"id": "AIR", "en": "WATER"},
	"ELEMENT_UDARA": {"id": "UDARA", "en": "AIR"},
	"ELEMENT_TANAH": {"id": "TANAH", "en": "EARTH"},
	"ELEMENT_PETIR": {"id": "PETIR", "en": "LIGHTNING"},
	"ELEMENT_ES": {"id": "ES", "en": "ICE"},
	"ELEMENT_LOGAM": {"id": "LOGAM", "en": "METAL"},
	"ELEMENT_CAHAYA": {"id": "CAHAYA", "en": "LIGHT"},

	# --- Preset kesulitan (deck 3 pemula / 5 normal) ---
	# Key lama yang menyebut "5" tetap utuh; layar memakai versi berparameter
	# ini supaya angka mengikuti ukuran deck aktif.
	"MENU_NEW_GAME_BEGINNER": {"id": "MAIN BARU · PEMULA · 3 HERO", "en": "NEW GAME · BEGINNER · 3 HEROES"},
	"SHOP_HUD_COUNT": {"id": "MISI %d / 5     MARKAS %d HP     %d / %d UNIT     %d KOIN", "en": "MISSION %d / 5     BASE %d HP     %d / %d UNITS     %d COINS"},
	"SHOP_FORMATION_COUNT": {"id": "FORMASI TEMPUR     /     %d GARIS DEPAN · %d GARIS BELAKANG", "en": "BATTLE FORMATION     /     %d FRONTLINE · %d BACKLINE"},
	"SHOP_LAUNCH_COUNT": {"id": "MULAI MISI  /  %dv%d", "en": "START MISSION  /  %dv%d"},
	"SHOP_NEED_UNITS_COUNT": {"id": "BUTUH %d/%d UNIT DI FORMASI", "en": "NEED %d/%d UNITS IN FORMATION"},
	"SHOP_HINT_COUNT": {"id": "Pilih %d unit sebelum mulai.  /  Sinergi menghitung hero unik, bukan salinan.", "en": "Pick %d units before starting.  /  Synergy counts unique heroes, not copies."},
	"BRIEF_ENEMY_DECK_COUNT": {"id": "DECK LAWAN · %d KARTU", "en": "ENEMY DECK · %d CARDS"},
	"TEAM_RESULT_SURVIVORS_COUNT": {"id": "UNIT SELAMAT · %d/%d", "en": "UNITS ALIVE · %d/%d"},
	"HUD_DECK_COUNT": {"id": "DECK %d/%d", "en": "DECK %d/%d"},
	"HUD_RANK": {"id": "PANGKAT %d", "en": "RANK %d"},
	"END_RANK_XP": {"id": "PANGKAT %d · XP %d/%d", "en": "RANK %d · XP %d/%d"},
	"END_RANK_UP": {"id": "NAIK KE PANGKAT %d!", "en": "RANKED UP TO RANK %d!"},
	"MAP_TITLE": {"id": "PETA KAMPUS", "en": "CAMPUS MAP"},
	"MAP_SUBTITLE": {"id": "LIMA MISI TURNAMEN", "en": "FIVE TOURNAMENT MISSIONS"},
	"MAP_STATE_DONE": {"id": "TUNTAS", "en": "DONE"},
	"MAP_STATE_ACTIVE": {"id": "AKTIF", "en": "ACTIVE"},
	"MAP_STATE_NEXT": {"id": "BERIKUTNYA", "en": "NEXT"},
	"MAP_STATE_LOCKED": {"id": "TERKUNCI", "en": "LOCKED"},
	"RESULT_XP_GAINED": {"id": "+%d XP · PANGKAT %d", "en": "+%d XP · RANK %d"},
	"MISSION_THEME_1": {"id": "Pemanasan tier 1 dan counter dasar", "en": "Tier 1 tutorial and basic counters"},
	"MISSION_THEME_2": {"id": "Kombo kecepatan dan inisiatif", "en": "Speed and initiative combos"},
	"MISSION_THEME_3": {"id": "HP tinggi dan pertahanan kuat", "en": "High HP and defense"},
	"MISSION_THEME_4": {"id": "Teknik dan skill andalan", "en": "Technique and strong skills"},
	"MISSION_THEME_5": {"id": "Deck bos yang seimbang", "en": "Balanced boss deck"},

	# --- Profil komandan (PRD 4.4) ---
	# Hadiah pangkat murni kosmetik; key nama hadiah mengikuti id unlock di
	# MetaProgressScript.rewards_for_rank (PROFILE_REWARD_<ID>).
	"PROFILE_TITLE": {"id": "PROFIL KOMANDAN", "en": "COMMANDER PROFILE"},
	"PROFILE_SUBTITLE": {"id": "PANGKAT, XP, DAN HADIAH KOSMETIK", "en": "RANK, XP, AND COSMETIC REWARDS"},
	"PROFILE_MENU": {"id": "PROFIL", "en": "PROFILE"},
	"PROFILE_XP_LABEL": {"id": "XP DALAM PANGKAT INI", "en": "XP IN THIS RANK"},
	"PROFILE_XP_VALUE": {"id": "%d / %d XP", "en": "%d / %d XP"},
	"PROFILE_RUNS_LABEL": {"id": "RUN SELESAI", "en": "RUNS COMPLETED"},
	"PROFILE_RUNS_VALUE": {"id": "%d RUN", "en": "%d RUNS"},
	"PROFILE_REWARDS_LABEL": {"id": "HADIAH PANGKAT", "en": "RANK REWARDS"},
	"PROFILE_REWARDS_HINT": {"id": "HADIAH KOSMETIK · TIDAK PERNAH MENGUNCI KARTU", "en": "COSMETIC REWARDS · NEVER LOCKS CARDS"},
	"PROFILE_STATE_UNLOCKED": {"id": "TERBUKA", "en": "UNLOCKED"},
	"PROFILE_STATE_LOCKED": {"id": "MASIH TERKUNCI", "en": "STILL LOCKED"},
	"PROFILE_REQUIREMENT": {"id": "BUTUH PANGKAT %d", "en": "RANK %d REQUIRED"},
	"PROFILE_BACK": {"id": "KEMBALI KE MENU", "en": "BACK TO MENU"},
	"PROFILE_REWARD_THEME_DUSK": {"id": "TEMA SENJA", "en": "DUSK THEME"},
	"PROFILE_REWARD_STARTER_B": {"id": "DECK AWAL B", "en": "STARTER DECK B"},
	"PROFILE_REWARD_AVATAR_FRAME": {"id": "BINGKAI AVATAR", "en": "AVATAR FRAME"},
	"PROFILE_REWARD_INTRO_SPARK": {"id": "PERCIKAN PEMBUKA", "en": "INTRO SPARK"},
	"PROFILE_REWARD_STARTER_C": {"id": "DECK AWAL C", "en": "STARTER DECK C"},
	"PROFILE_REWARD_ARENA_THEME": {"id": "TEMA ARENA", "en": "ARENA THEME"},
	"PROFILE_REWARD_TITLE_COMMANDER": {"id": "GELAR KOMANDAN", "en": "COMMANDER TITLE"},
	"PROFILE_REWARD_FRAME_GOLD": {"id": "BINGKAI EMAS", "en": "GOLD FRAME"},

}

const PLACES := {
	"Hukum": "CAMPUS_NAME_HUKUM",
	"FISIP": "CAMPUS_NAME_FISIP",
	"Studi Islam": "CAMPUS_NAME_STUDI_ISLAM",
	"FTI": "CAMPUS_NAME_FTI",
	"Lapangan Utama": "CAMPUS_NAME_LAPANGAN_UTAMA",
}

static var active_lang: String = DEFAULT_LANG
static var _exact: Dictionary = {}
static var _en_exact: Dictionary = {}
static var _templates: Array = []
static var _ready_cache := false
static var _test_settings_path := ""


static func normalize_lang(lang: String) -> String:
	var value := str(lang).strip_edges().to_lower()
	if value in LANGS:
		return value
	return DEFAULT_LANG


static func set_lang(lang: String) -> String:
	active_lang = normalize_lang(lang)
	return active_lang


static func get_lang() -> String:
	return active_lang


static func toggle_lang() -> String:
	return set_lang("en" if active_lang == "id" else "id")


static func has_key(key: String) -> bool:
	return KEYS.has(key)


# Nama tempat misi tersimpan berbahasa Indonesia di MissionData.location.
# Semua tampilan tempat wajib lewat sini supaya mode EN tidak menampilkan
# "Hukum"/"FISIP"/"FTI" mentah-mentah.
static func place(location: String) -> String:
	var key: String = str(PLACES.get(str(location).strip_edges(), ""))
	if key.is_empty() or not has_key(key):
		return location
	return t(key)


static func t(key: String, lang := "") -> String:
	var target: String = normalize_lang(lang) if str(lang) != "" else active_lang
	var entry: Dictionary = KEYS.get(key, {})
	if entry.is_empty():
		push_warning("Locale: key tidak ditemukan: %s" % key)
		return key
	return str(entry.get(target, entry.get(DEFAULT_LANG, key)))


# Terjemahkan teks tampilan yang sudah diformat (mis. "KOIN 12") saat bahasa
# aktif bukan id. Teks yang tidak dikenal dikembalikan apa adanya.
static func render(text: String) -> String:
	if active_lang == DEFAULT_LANG or text == "":
		return text
	_ensure_cache()
	if _exact.has(text):
		return str(_exact[text])
	# Teks yang sudah EN jangan ditranslasikan dua kali (mis. L.t() lalu render()).
	if _en_exact.has(text):
		return text
	var match_text := _normalize_spacing(text)
	for item in _templates:
		var re: RegEx = item.re
		var found := re.search(match_text)
		if found == null:
			continue
		var args: Array = []
		var valid := true
		for index in range(item.specs.size()):
			var raw := found.get_string(index + 1)
			match str(item.specs[index]):
				"d":
					# Jangan pernah int(raw): String.to_int() membuang pemisah dan
					# menempelkan angka ("7 · 100 · 38" -> 710038).
					if not _is_digits(raw):
						valid = false
						break
					args.append(int(raw))
				"f":
					if not _is_decimal(raw):
						valid = false
						break
					args.append(float(raw))
				_:
					args.append(raw)
		if not valid:
			continue
		var template: String = str(item.en)
		if args.is_empty():
			return template
		return template % args
	return text


static func _normalize_spacing(text: String) -> String:
	var re := RegEx.new()
	re.compile("[\\t ]+")
	return re.sub(text.strip_edges(), " ", true)


static func _is_digits(raw: String) -> bool:
	if raw.is_empty():
		return false
	for index in raw.length():
		if not "0123456789".contains(raw.substr(index, 1)):
			return false
	return true


static func _is_decimal(raw: String) -> bool:
	var body := raw.trim_prefix("-")
	if body.is_empty() or body.begins_with(".") or body.ends_with("."):
		return false
	var parts := body.split(".")
	if parts.size() > 2:
		return false
	for part in parts:
		if not _is_digits(part):
			return false
	return true


static func _ensure_cache() -> void:
	if _ready_cache:
		return
	_ready_cache = true
	_exact.clear()
	_en_exact.clear()
	_templates.clear()
	for key in KEYS:
		var entry: Dictionary = KEYS[key]
		var id_text := str(entry.get("id", ""))
		var en_text := str(entry.get("en", ""))
		if id_text == "" or en_text == "":
			continue
		if en_text != id_text:
			_en_exact[en_text] = true
		if not _has_format(id_text):
			_exact[id_text] = en_text
			continue
		var built := _template_regex(id_text)
		if built.is_empty():
			continue
		var re := RegEx.new()
		if re.compile(str(built.pattern)) != OK:
			continue
		_templates.append({"re": re, "en": en_text, "specs": built.specs, "literal": id_text})
	# Urutkan dari paling spesifik (literal terpanjang) ke paling umum supaya
	# "KOIN %d · HP %d · %d AKSI" menang atas "KOIN %d".
	_templates.sort_custom(func(a, b): return str(a.literal).length() > str(b.literal).length())


static func _has_format(text: String) -> bool:
	return text.contains("%d") or text.contains("%s") or text.contains("%.1f")


static func _template_regex(text: String) -> Dictionary:
	var pattern := "^"
	var specs: Array = []
	var index := 0
	var literal := ""
	text = _normalize_spacing(text)
	while index < text.length():
		var rest := text.substr(index)
		if rest.begins_with("%d"):
			pattern += _escape(literal) + "([0-9]+)"
			literal = ""
			specs.append("d")
			index += 2
			continue
		if rest.begins_with("%s"):
			pattern += _escape(literal) + "(.+?)"
			literal = ""
			specs.append("s")
			index += 2
			continue
		if rest.begins_with("%.1f"):
			pattern += _escape(literal) + "(-?[0-9]+(?:\\.[0-9]+)?)"
			literal = ""
			specs.append("f")
			index += 4
			continue
		if rest.begins_with("%%"):
			literal += "%"
			index += 2
			continue
		literal += text.substr(index, 1)
		index += 1
	pattern += _escape(literal) + "$"
	if specs.is_empty():
		return {}
	return {"pattern": pattern, "specs": specs}


static func _escape(text: String) -> String:
	var out := ""
	for index in text.length():
		var ch := text.substr(index, 1)
		if "\\^$.|?*+()[]{}".contains(ch):
			out += "\\"
		out += ch
	return out


static func keys_missing_translation() -> Array:
	var missing: Array = []
	for key in KEYS:
		var entry: Dictionary = KEYS[key]
		for lang in LANGS:
			if str(entry.get(lang, "")).strip_edges() == "":
				missing.append("%s:%s" % [key, lang])
		if not _has_format(str(entry.get("id", ""))):
			continue
		if placeholder_specs(str(entry.get("id", ""))) != placeholder_specs(str(entry.get("en", ""))):
			missing.append("%s:placeholder" % key)
	return missing


static func _count_placeholders(text: String) -> int:
	var total := text.count("%d") + text.count("%s") + text.count("%.1f")
	return total


# Spesifikasi placeholder lengkap (tipe, urutan, lebar, presisi) supaya teks id/en
# tidak hanya cocok jumlah: "%02d %s" vs "%s %02d" juga harus dianggap beda.
static func placeholder_specs(text: String) -> Array:
	var specs: Array = []
	var index := 0
	while index < text.length():
		if text.substr(index, 1) != "%":
			index += 1
			continue
		var start := index
		index += 1
		if index >= text.length():
			break
		if text.substr(index, 1) == "%":
			specs.append("%%")
			index += 1
			continue
		while index < text.length() and "0123456789+-# 0".contains(text.substr(index, 1)):
			index += 1
		if index < text.length() and text.substr(index, 1) == ".":
			index += 1
			while index < text.length() and "0123456789".contains(text.substr(index, 1)):
				index += 1
		if index >= text.length():
			break
		if text.substr(index, 1) not in ["s", "d", "i", "f", "x", "X"]:
			# Bukan placeholder (mis. "35%"): lewati '%' apa adanya.
			continue
		specs.append(text.substr(start, index - start + 1))
		index += 1
	return specs


static func duplicate_id_texts() -> Array:
	var seen := {}
	var dupes: Array = []
	for key in KEYS:
		var id_text := str(KEYS[key].get("id", ""))
		if seen.has(id_text):
			dupes.append(id_text)
		seen[id_text] = key
	return dupes


# --- Persistensi bahasa (dipisah dari save run supaya tidak merusak kontrak save) ---
static func settings_path() -> String:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script"):
		# Satu path per proses supaya save lalu load di tes menunjuk file yang sama.
		if _test_settings_path == "":
			_test_settings_path = "user://tests/settings-%d.json" % Time.get_ticks_usec()
		return _test_settings_path
	return SETTINGS_PATH


static func load_lang() -> String:
	var path := settings_path()
	if not FileAccess.file_exists(path):
		active_lang = DEFAULT_LANG
		return active_lang
	var raw := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary and parsed.has("lang"):
		return set_lang(str(parsed.lang))
	active_lang = DEFAULT_LANG
	return active_lang


static func save_lang() -> bool:
	var path := settings_path()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify({"lang": active_lang}))
	file.close()
	return true
