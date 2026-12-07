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

const _shamsiMonths = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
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

Future<DateTime?> showAppMonthPicker({
  required BuildContext context,
  required CalendarSystem calendarSystem,
  required DateTime initialDate,
}) async {
  final isShamsi = calendarSystem == CalendarSystem.shamsi;
  final isPersian = Localizations.localeOf(context).languageCode == 'fa';

  int selectedYear;
  int selectedMonth; // 1..12

  if (isShamsi) {
    final jalali = Jalali.fromDateTime(initialDate);
    selectedYear = jalali.year;
    selectedMonth = jalali.month;
  } else {
    selectedYear = initialDate.year;
    selectedMonth = initialDate.month;
  }

  return showDialog<DateTime>(
    context: context,
    builder: (context) {
      return StatefulBuilder(
        builder: (context, setState) {
          final monthNames = isShamsi
              ? _shamsiMonths
              : (isPersian ? _persianGregorianMonths : _englishMonths);

          final displayedYear = isPersian || isShamsi
              ? _persianDigits(selectedYear.toString())
              : selectedYear.toString();

          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(() => selectedYear--),
                ),
                Text(
                  displayedYear,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(() => selectedYear++),
                ),
              ],
            ),
            content: SizedBox(
              width: 300,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 2.2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: 12,
                itemBuilder: (context, index) {
                  final monthNum = index + 1;
                  final isSelected = monthNum == selectedMonth;
                  return InkWell(
                    onTap: () {
                      setState(() => selectedMonth = monthNum);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest
                                .withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        monthNames[index],
                        style: TextStyle(
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isPersian ? 'لغو' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  if (isShamsi) {
                    final resultJalali = Jalali(selectedYear, selectedMonth, 1);
                    Navigator.pop(context, resultJalali.toDateTime());
                  } else {
                    Navigator.pop(
                      context,
                      DateTime(selectedYear, selectedMonth, 1),
                    );
                  }
                },
                child: Text(isPersian ? 'تأیید' : 'OK'),
              ),
            ],
          );
        },
      );
    },
  );
}
