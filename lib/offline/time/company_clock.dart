import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/constants/app_constants.dart';

class CompanyClock {
  CompanyClock({String? timeZoneName})
      : _location = tz.getLocation(timeZoneName ?? AppConstants.companyTimeZone);

  final tz.Location _location;
  final _dayFormat = DateFormat('yyyy-MM-dd');

  tz.TZDateTime now() => tz.TZDateTime.now(_location);

  String todayKey([DateTime? value]) {
    final local = value == null
        ? now()
        : tz.TZDateTime.from(value, _location);
    return _dayFormat.format(local);
  }

  String monthKey([DateTime? value]) => todayKey(value).substring(0, 7);
}
