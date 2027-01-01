class ToneService {
  static const List<String> allTones = [
    'All',
    'Positive',
    'Angry',
    'Sad',
    'Fear',
    'Questioning',
    'Neutral',
  ];

  // Unicode-aware separator: preserves English, Urdu, Hindi, Spanish, French, German letters
  static final RegExp _nonWordUnicode = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  // Curated keyword sets across all 6 supported languages: EN, UR, HI, ES, FR, DE
  static const Map<String, Set<String>> _emotionMap = {
    'Positive': {
      // English
      'love', 'happy', 'joy', 'great', 'awesome', 'amazing', 'good', 'thanks',
      'thank', 'excited', 'wonderful', 'perfect', 'yes', 'smile', 'glad', 'brilliant',
      'beautiful', 'best', 'nice', 'hope', 'congratulations', 'welcome',
      // Urdu (script)
      'محبت', 'پیار', 'خوش', 'خوشی', 'اچھا', 'بہترین', 'شکریہ', 'شاندار', 'زبردست',
      'کمال', 'مسکراہٹ', 'امید', 'خوبصورت', 'بہت', 'مبارک', 'پرجوش', 'ہاں',
      // Hindi (Devanagari)
      'प्यार', 'प्रेम', 'खुश', 'खुशी', 'अच्छा', 'बेहतरीन', 'धन्यवाद', 'शुक्रिया', 'शानदार',
      'बढ़िया', 'मुस्कान', 'उम्मीद', 'सुंदर', 'बधाई', 'हाँ', 'अद्भुत', 'मज़ेदार',
      // Spanish
      'amor', 'feliz', 'alegría', 'alegria', 'genial', 'increíble', 'bueno', 'gracias',
      'emocionado', 'maravilloso', 'perfecto', 'sí', 'sonrisa', 'esperanza', 'excelente',
      // French
      'amour', 'heureux', 'joie', 'génial', 'incroyable', 'bon', 'merci', 'excité',
      'merveilleux', 'parfait', 'oui', 'sourire', 'espoir', 'magnifique', 'super',
      // German
      'liebe', 'glücklich', 'freude', 'toll', 'großartig', 'gut', 'danke', 'begeistert',
      'wunderbar', 'perfekt', 'ja', 'lächeln', 'hoffnung', 'schön', 'fantastisch',
    },
    'Angry': {
      // English
      'hate', 'angry', 'mad', 'kill', 'shut', 'stop', 'annoying', 'stupid',
      'worst', 'hell', 'crazy', 'disgusting', 'furious', 'liar', 'idiot', 'fight',
      // Urdu (script)
      'نفرت', 'غصہ', 'ناراض', 'مار', 'بند', 'رکو', 'بیوقوف', 'بدتمیز', 'پاگل',
      'برا', 'گھٹیا', 'جھوٹ', 'جھوٹا', 'لڑائی', 'تنگ', 'دفع',
      // Hindi (Devanagari)
      'नफ़रत', 'नफरत', 'गुस्सा', 'नाराज़', 'नाराज', 'मार', 'बंद', 'रुको', 'मूर्ख',
      'बेवकूफ', 'पागल', 'बुरा', 'घटिया', 'झूठ', 'लड़ाई', 'बकवास', 'क्रोधित',
      // Spanish
      'odio', 'enojado', 'enfadado', 'furioso', 'matar', 'cállate', 'basta', 'tonto',
      'estúpido', 'peor', 'loco', 'asqueroso', 'mentiroso', 'pelea',
      // French
      'haine', 'colère', 'fâché', 'furieux', 'tuer', 'tais', 'arrête', 'stupide',
       'pire', 'fou', 'dégoûtant', 'menteur', 'déteste',
      // German
      'hass', 'wütend', 'sauer', 'töten', 'stopp', 'halt', 'dumm', 'blöd',
      'schlimmste', 'verrückt', 'ekelhaft', 'lügner', 'streit', 'hasse',
    },
    'Sad': {
      // English
      'cry', 'sad', 'unhappy', 'sorry', 'miss', 'alone', 'depressed', 'pain',
      'hurt', 'lost', 'tears', 'goodbye', 'broken', 'grief', 'regret', 'lonely',
      // Urdu (script)
      'رو', 'رونا', 'اداس', 'غم', 'غمگین', 'افسوس', 'معاف', 'یاد', 'اکیلا', 'تنہا',
      'درد', 'تکلیف', 'کھو', 'آنسو', 'الوداع', 'ٹوٹا', 'پریشان', 'مایوس',
      // Hindi (Devanagari)
      'रो', 'रोना', 'उदास', 'दुख', 'दुखी', 'अफसोस', 'माफ़', 'याद', 'अकेला', 'तन्हा',
      'दर्द', 'तकलीफ', 'खो', 'आंसू', 'आँसू', 'अलविदा', 'टूटा', 'निराश', 'शोक',
      // Spanish
      'llorar', 'triste', 'infeliz', 'perdón', 'lo siento', 'solo', 'deprimido',
      'dolor', 'herido', 'perdido', 'lágrimas', 'adiós', 'roto',
      // French
      'pleurer', 'malheureux', 'désolé', 'seul', 'déprimé', 'douleur',
      'blessé', 'perdu', 'larmes', 'adieu', 'brisé', 'peine',
      // German
      'weinen', 'traurig', 'unglücklich', 'entschuldigung', 'allein', 'einsam',
      'schmerz', 'verletzt', 'verloren', 'tränen', 'abschied', 'gebrochen', 'leid',
    },
    'Fear': {
      // English
      'fear', 'scared', 'afraid', 'panic', 'dark', 'run', 'hide', 'terror',
      'danger', 'worry', 'anxious', 'ghost', 'help', 'threat', 'warning', 'safe',
      // Urdu (script)
      'ڈر', 'خوف', 'خوفزدہ', 'گھبراہٹ', 'اندھیرا', 'بھاگو', 'چھپ', 'خطرہ', 'فکر',
      'پریشانی', 'مدد', 'بھوت', 'دھمکی', 'خبردار', 'دہشت',
      // Hindi (Devanagari)
      'डर', 'भय', 'डरा', 'घबराहट', 'अंधेरा', 'भागो', 'छिप', 'खतरा', 'चिंता',
      'मदद', 'भूत', 'चेतावनी', 'आतंक', 'संकट',
      // Spanish
      'miedo', 'asustado', 'pánico', 'oscuro', 'corre', 'esconde',
      'peligro', 'preocupado', 'ansioso', 'fantasma', 'ayuda', 'amenaza',
      // French
      'peur', 'effrayé', 'panique', 'sombre', 'fuis', 'cache', 'terreur',
      'inquiet', 'anxieux', 'fantôme', 'aide', 'menace',
      // German
      'angst', 'erschrocken', 'panik', 'dunkel', 'renn', 'versteck',
      'gefahr', 'sorge', 'ängstlich', 'geist', 'hilfe', 'warnung', 'bedrohung',
    },
    'Questioning': {
      // English
      'why', 'how', 'who', 'what', 'where', 'when', 'really', 'perhaps', 'which',
      // Urdu (script)
      'کیوں', 'کیسے', 'کون', 'کیا', 'کہاں', 'کب', 'واقعی', 'شاید', 'کونسا',
      // Hindi (Devanagari)
      'क्यों', 'कैसे', 'कौन', 'क्या', 'कहाँ', 'कहां', 'कब', 'सच', 'शायद', 'किस',
      // Spanish
      'qué', 'que', 'cómo', 'como', 'quién', 'quien', 'dónde', 'donde', 'cuándo', 'por qué',
      // French
      'pourquoi', 'comment', 'qui', 'quoi', 'où', 'quand', 'vraiment', 'peut',
      // German
      'warum', 'wie', 'wer', 'was', 'wo', 'wann', 'wirklich', 'vielleicht', 'welche',
    },
  };

  /// Detects the dominant tone across English, Urdu, Hindi, Spanish, French, and German.
  static String detectTone(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Neutral';

    final lower = trimmed.toLowerCase();
    final words = lower.split(_nonWordUnicode).where((w) => w.isNotEmpty);
    final scores = <String, int>{
      for (final tone in _emotionMap.keys) tone: 0,
    };

    // Match both standard '?' and Arabic/Urdu '؟' (\u061F)
    if (trimmed.contains('?') || trimmed.contains('؟')) {
      scores['Questioning'] = (scores['Questioning'] ?? 0) + 2;
    }

    for (final word in words) {
      _emotionMap.forEach((tone, keywords) {
        if (keywords.contains(word)) {
          scores[tone] = (scores[tone] ?? 0) + 1;
        }
      });
    }

    // Light phrase check for multi-word expressions (e.g., "lo siento", "por qué")
    if (lower.contains('lo siento')) scores['Sad'] = (scores['Sad'] ?? 0) + 1;
    if (lower.contains('por qué')) scores['Questioning'] = (scores['Questioning'] ?? 0) + 1;

    final best = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return best.value > 0 ? best.key : 'Neutral';
  }
}