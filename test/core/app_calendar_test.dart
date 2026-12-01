import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:personal_financial_app/core/dates/app_calendar.dart';
import 'package:personal_financial_app/core/dates/calendar_system.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';

void main() {
  test(
    'formats Shamsi dates without changing the underlying Gregorian date',
    () {
      final date = DateTime(2024, 3, 20);

      expect(
        formatAppDate(
          date,
          languageCode: 'fa',
          calendarSystem: CalendarSystem.shamsi,
        ),
        '۱۴۰۳/۰۱/۰۱',
      );
      expect(date, DateTime(2024, 3, 20));
    },
  );

  test('formats Gregorian dates when selected', () {
    expect(
      formatAppDate(
        DateTime(2024, 3, 20),
        languageCode: 'en',
        calendarSystem: CalendarSystem.gregorian,
      ),
      '2024/03/20',
    );
  });

  test('localizes Gregorian dates in Persian when selected', () {
    expect(
      formatAppDate(
        DateTime(2024, 3, 20),
        languageCode: 'fa',
        calendarSystem: CalendarSystem.gregorian,
      ),
      '۲۰۲۴/۰۳/۲۰',
    );
    expect(
      formatAppMonth(
        DateTime(2024, 3, 20),
        languageCode: 'fa',
        calendarSystem: CalendarSystem.gregorian,
      ),
      'مارس ۲۰۲۴',
    );
  });

  test('formats Shamsi budget month labels', () {
    expect(
      formatAppMonth(
        DateTime(2024, 3, 20),
        languageCode: 'fa',
        calendarSystem: CalendarSystem.shamsi,
      ),
      'فروردین ۱۴۰۳',
    );
  });

  testWidgets('opens the Persian date picker for Shamsi calendar', (
    tester,
  ) async {
    DateTime? selectedDate;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
        localizationsDelegates: const [
          CustomPersianMaterialLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selectedDate = await showAppDatePicker(
                  context: context,
                  calendarSystem: CalendarSystem.shamsi,
                  initialDate: DateTime(2024, 3, 20),
                  firstDate: DateTime(2024, 3, 20),
                  lastDate: DateTime(2024, 4, 19),
                );
              },
              child: const Text('Open picker'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();

    expect(find.textContaining('فروردین'), findsWidgets);
    expect(find.text('لغو'), findsOneWidget);
    await tester.tap(find.text('تأیید'));
    await tester.pumpAndSettle();
    expect(selectedDate, DateTime(2024, 3, 20));
  });
}
