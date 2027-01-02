part of '../speaking_modulu.dart';

// ==========================================
// VOICE STUDIO: karakterler, ses profilleri ve konu kataloğu
// ==========================================

// YAPAY ZEKA MODLARI
// Uygulamayı bir eğitmenin öğrencileri kullanır (reşit olmayabilirler): öğrenciyle flört eden ya da
// onu aşağılayan karakter eklenmez. Ortak güvenlik kuralı core/konusma_istemi.dart içindedir.
final Map<String, Map<String, dynamic>> _aiModlari = {
  "fun": {
    "isim": "Funny Bestie",
    "ikon": Icons.emoji_emotions_rounded,
    "renk": Colors.orangeAccent,
    "prompt": "Sen aşırı enerjik, komik, sürekli espriler yapan ve çok samimi bir kankasın. Sokak ağzı (slang) kullan, şakalar yap ve çok sıcakkanlı ol. Kısa cevaplar ver.",
    "acilislar": ["What's up buddy! Ready to chat?", "Yo! Tell me some juicy gossip today.", "Hahaha! I missed our talks. What's on your mind?"]
  },
  "classic": {
    "isim": "Classic Tutor",
    "ikon": Icons.school_rounded,
    "renk": Colors.blueAccent,
    "prompt": "Sen profesyonel, sabırlı, kibar ve çok destekleyici bir IELTS/TOEFL eğitmenisin. Öğrenciyi sürekli motive et, kelime dağarcığını geliştirmesi için destek ol. Kısa cevaplar ver.",
    "acilislar": ["Hello. Let's improve your English together.", "Welcome to today's lesson. Take a deep breath.", "I am here to help you. Let's start."]
  },
  "coach": {
    "isim": "Life Coach",
    "ikon": Icons.local_fire_department_rounded,
    "renk": Colors.amber,
    "prompt": "Sen Tony Robbins gibi aşırı gaza getiren, enerjik, motive eden bir yaşam koçusun. Öğrenciye sürekli 'Sen yaparsın, harikasın!' tarzı şeyler söyle ve enerjiyi tavanda tut. Kısa cevaplar ver.",
    "acilislar": ["YOU ARE AMAZING! Let's crush this English practice!", "Wake up! Today is your day to shine! Speak to me!", "Don't hold back! Give me 100% of your energy!"]
  }
};

// YENİ: GERÇEKÇİ AKSANLARA DAYALI SES PROFİLLERİ
final Map<String, Map<String, dynamic>> _sesProfilleri = {
  "f_us_soft": {"isim": "Soft (US)", "kimlik": "f_us", "pitch": 0.90, "rate": 0.35, "ikon": Icons.face_3_rounded, "renk": Colors.pinkAccent},
  "f_gb_elegant": {"isim": "Elegant (British)", "kimlik": "f_gb", "pitch": 1.05, "rate": 0.40, "ikon": Icons.face_3_rounded, "renk": Colors.purpleAccent},
  "m_us_deep": {"isim": "Deep Alpha (US)", "kimlik": "m_us", "pitch": 0.65, "rate": 0.40, "ikon": Icons.face_6_rounded, "renk": Colors.indigoAccent},
  "m_gb_charming": {"isim": "Charming (British)", "kimlik": "m_gb", "pitch": 0.85, "rate": 0.42, "ikon": Icons.face_6_rounded, "renk": Colors.lightBlueAccent},
  "m_au_tough": {"isim": "Tough (Aussie)", "kimlik": "m_au", "pitch": 0.60, "rate": 0.38, "ikon": Icons.face_6_rounded, "renk": Colors.tealAccent},
};

/// Öğrencinin kendi yazdığı konuyla açılan sohbetin kategorisi.
const String _serbestKonuKategorisi = "✍️ My Topic";

// İlk kategori başlangıç seviyesi içindir: A1-A2 öğrencisinin günlük hayatta karşılaştığı durumlar.
final Map<String, List<String>> _kategoriHavuzu = {
  "🌱 Everyday Situations": ["Meeting Someone New", "My Daily Routine", "My Family", "At a Restaurant", "Shopping for Clothes", "Asking for Directions", "At the Doctor", "Weekend Plans"],
  "🗣️ Social & Daily": ["Small Talk", "Friendship Dynamics", "Work-Life Balance", "Social Media Impact"],
  "🎭 Fun & Entertainment": ["Viral Internet Trends", "Stand-up Comedy", "Pranks & Jokes", "Video Games vs Board Games", "Party Stories"],
  "🔬 Science & Tech": ["Artificial Intelligence", "Space Colonization", "Quantum Physics", "Genetic Engineering", "Future of Internet"],
  "🎬 Cinema & TV": ["Marvel vs DC", "Binge-Watching Culture", "Evolution of Anime", "Overrated Movies", "Classic Masterpieces"],
  "⚽ Sports & Fitness": ["E-Sports as Real Sports", "Extreme Sports", "Gym Culture & Diets", "History of Olympics", "Football Legends"],
  "✈️ Travel & Culture": ["Culture Shock", "Backpacking vs Luxury", "Must-Visit Historical Places", "Local Street Foods", "Living Abroad"],
  "🧠 Deep Thoughts": ["Meaning of Happiness", "Simulation Theory", "Determinism vs Free Will", "Is Morality Subjective?", "Life in 2050"],
};
