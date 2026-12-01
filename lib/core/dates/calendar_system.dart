enum CalendarSystem {
  shamsi,
  gregorian;

  String get storageValue => name;

  static CalendarSystem fromStorage(String? value) =>
      CalendarSystem.values.firstWhere(
        (calendar) => calendar.storageValue == value,
        orElse: () => CalendarSystem.shamsi,
      );
}
