import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart'
    show Jalali, showPersianDatePicker;

import 'calendar_system.dart';

const _englishMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _persianGregorianMonths = [
  'ژانویه',
  'فوریه',
  'مارس',
  'آوریل',
  'مه',
  'ژوئن',
  'ژوئیه',
  'اوت',
  'سپتامبر',
  'اکتبر',
  'نوامبر',
  'دسامبر',
];

String formatAppDate(
  DateTime date, {
  required String languageCode,
  required CalendarSystem calendarSystem,
}) {
  final localDate = date.toLocal();
  if (calendarSystem == CalendarSystem.shamsi) {
    final formatter = Jalali.fromDateTime(localDate).formatter;
    return _persianDigits('${formatter.yyyy}/${formatter.mm}/${formatter.dd}');
  }
  final formatted =
      '${localDate.year.toString().padLeft(4, '0')}/'
      '${localDate.month.toString().padLeft(2, '0')}/'
      '${localDate.day.toString().padLeft(2, '0')}';
  return languageCode == 'fa' ? _persianDigits(formatted) : formatted;
}

String formatAppMonth(
  DateTime date, {
  required String languageCode,
  required CalendarSystem calendarSystem,
}) {
  final localDate = date.toLocal();
  if (calendarSystem == CalendarSystem.shamsi) {
    final formatter = Jalali.fromDateTime(localDate).formatter;
    return '${formatter.mN} ${_persianDigits(formatter.yyyy)}';
  }
  final month = languageCode == 'fa'
      ? _persianGregorianMonths[localDate.month - 1]
      : _englishMonths[localDate.month - 1];
  final year = localDate.year.toString();
  return '$month ${languageCode == 'fa' ? _persianDigits(year) : year}';
}

String _persianDigits(String value) {
  const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
  return value.replaceAllMapped(
    RegExp(r'\d'),
    (match) => persianDigits[int.parse(match[0]!)],
  );
}

Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required CalendarSystem calendarSystem,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  if (calendarSystem == CalendarSystem.shamsi) {
    final selected = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(initialDate),
      firstDate: Jalali.fromDateTime(firstDate),
      lastDate: Jalali.fromDateTime(lastDate),
      locale: const Locale('fa', 'IR'),
    );
    return selected?.toDateTime();
  }
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
  );
}
