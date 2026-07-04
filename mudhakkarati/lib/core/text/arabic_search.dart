/// بحثٌ عربيّ ذكيّ للنصّ داخل الملاحظة.
///
/// يطابق مع تجاهل الفروق الشكليّة الشائعة كي يجد المستخدم مبتغاه مهما كتبه:
/// - الهمزات وأشكال الألف: أ إ آ ٱ ا ⇐ «ا».
/// - الألف المقصورة/الياء (ى ⇐ ي)، والتاء المربوطة/الهاء (ة ⇐ ه)، وواو/ياء
///   الهمزة (ؤ ⇐ و، ئ ⇐ ي).
/// - التشكيل والتطويل (ـَ ـِ ـُ ـّ ـْ ... و«ـ») تُهمَل تمامًا.
/// - «ال» التعريف في بداية الكلمة تُتجاهَل (فـ«كتاب» يطابق «الكتاب» والعكس).
///
/// يعيد مواضع التطابق كمدَيات `(start, end)` في **النصّ الأصليّ** كي يصحّ التحديد
/// والتمرير إليها في المحرّر.

// حروف التشكيل والعلامات فوق/تحت الحرف والتطويل — تُهمَل في المطابقة.
const Set<int> _diacritics = {
  0x0610, 0x0611, 0x0612, 0x0613, 0x0614, 0x0615, 0x0616, 0x0617, 0x0618,
  0x0619, 0x061A,
  0x064B, 0x064C, 0x064D, 0x064E, 0x064F, 0x0650, 0x0651, 0x0652, 0x0653,
  0x0654, 0x0655, 0x0656, 0x0657, 0x0658, 0x0670,
  0x0640, // التطويل (ـ)
  0x06D6, 0x06D7, 0x06D8, 0x06D9, 0x06DA, 0x06DB, 0x06DC, 0x06DF, 0x06E0,
  0x06E1, 0x06E2, 0x06E3, 0x06E4, 0x06E7, 0x06E8, 0x06EA, 0x06EB, 0x06EC,
  0x06ED,
};

bool _isDiacritic(int cu) => _diacritics.contains(cu);

bool _isArabicLetter(int cu) =>
    (cu >= 0x0620 && cu <= 0x064A) ||
    (cu >= 0x0671 && cu <= 0x06D3) ||
    (cu >= 0x0750 && cu <= 0x077F);

bool _isWordChar(int cu) =>
    _isArabicLetter(cu) ||
    (cu >= 0x0660 && cu <= 0x0669) || // أرقام عربيّة-هنديّة
    (cu >= 0x0030 && cu <= 0x0039) || // أرقام
    (cu >= 0x0041 && cu <= 0x005A) || // A-Z
    (cu >= 0x0061 && cu <= 0x007A); // a-z

/// طيّ الحرف إلى صورته الموحّدة للمطابقة.
String _fold(String ch) {
  switch (ch) {
    case 'أ':
    case 'إ':
    case 'آ':
    case 'ٱ':
    case 'ٲ':
    case 'ٳ':
    case 'ا':
      return 'ا';
    case 'ى':
    case 'ئ':
      return 'ي';
    case 'ؤ':
      return 'و';
    case 'ة':
      return 'ه';
    default:
      return ch.toLowerCase();
  }
}

class _Norm {
  final String text; // النصّ المطبّع
  final List<int> map; // map[i] = فهرس الحرف الأصليّ المقابل للحرف المطبّع i
  const _Norm(this.text, this.map);
}

_Norm _normalize(String src) {
  final sb = StringBuffer();
  final map = <int>[];
  var atWordStart = true;
  var i = 0;
  while (i < src.length) {
    final cu = src.codeUnitAt(i);
    // تشكيل/تطويل ⇒ إسقاط (لا يغيّر بداية الكلمة).
    if (_isDiacritic(cu)) {
      i++;
      continue;
    }
    // فاصل (مسافة/رمز/سطر) ⇒ يُبقى كما هو ويبدأ كلمة جديدة.
    if (!_isWordChar(cu)) {
      sb.write(src[i].toLowerCase());
      map.add(i);
      atWordStart = true;
      i++;
      continue;
    }
    // «ال» التعريف في بداية الكلمة ⇒ تخطٍّ (بشرط أن يتلوها حرف عربيّ فعليّ).
    if (atWordStart && _fold(src[i]) == 'ا') {
      var j = i + 1;
      while (j < src.length && _isDiacritic(src.codeUnitAt(j))) {
        j++;
      }
      if (j < src.length && src[j] == 'ل') {
        var k = j + 1;
        while (k < src.length && _isDiacritic(src.codeUnitAt(k))) {
          k++;
        }
        if (k < src.length && _isArabicLetter(src.codeUnitAt(k))) {
          i = j + 1; // تخطّى الألف واللام
          atWordStart = false;
          continue;
        }
      }
    }
    sb.write(_fold(src[i]));
    map.add(i);
    atWordStart = false;
    i++;
  }
  return _Norm(sb.toString(), map);
}

/// مواضع تطابق [rawNeedle] داخل [haystack] كمدَيات `(start, end)` في النصّ الأصليّ.
List<(int, int)> smartSearchRanges(String haystack, String rawNeedle) {
  final needle = _normalize(rawNeedle).text;
  if (needle.isEmpty) return const [];
  final hay = _normalize(haystack);
  final res = <(int, int)>[];
  var from = 0;
  while (true) {
    final idx = hay.text.indexOf(needle, from);
    if (idx < 0) break;
    final start = hay.map[idx];
    final end = hay.map[idx + needle.length - 1] + 1;
    res.add((start, end));
    from = idx + needle.length;
  }
  return res;
}
