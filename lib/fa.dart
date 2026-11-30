abstract final class Fa {
  static const brand = 'فیلم کیس';
  static const home = 'خانه';
  static const categories = 'دسته‌ها';
  static const search = 'جستجو';
  static const community = 'جامعه';
  static const profile = 'پروفایل';
  static const watch = 'تماشا';
  static const myList = 'لیست من';
  static const latest = 'تازه‌ها';
  static const popular = 'پرطرفدار';
  static const top = '۱۰ تای برتر امروز';
  static const continuing = 'ادامه تماشا';
  static const all = 'همه';
  static const movie = 'فیلم';
  static const series = 'سریال';
  static const animation = 'انیمیشن';
  static const kids = 'کودک';
  static const filters = [all, movie, series, animation, kids];
  static const mockNotice = 'نسخهٔ نمایشی • اطلاعات فیلم‌ها نمونه است';
  static String number(Object value) => '$value'.split('').map((c) {
    final n = int.tryParse(c);
    return n == null ? c : '۰۱۲۳۴۵۶۷۸۹'[n];
  }).join();
  static String latin(String value) {
    var result = value;
    for (var i = 0; i < 10; i++) {
      result = result.replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i').replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
    }
    return result;
  }
}
