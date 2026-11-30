import 'package:shamsi_date/shamsi_date.dart';
import 'fa.dart';

abstract final class CinemaDate {
  static String jalali(String value) {
    final date=DateTime.tryParse(value);
    if(date==null) return 'تاریخ مشخص نشده';
    final j=Jalali.fromDateTime(date).formatter;
    return '${Fa.number(j.d)} ${j.mN} ${Fa.number(j.yyyy)}';
  }
  static String both(String value) => '${jalali(value)} • ${Fa.number(value)} میلادی';
}
