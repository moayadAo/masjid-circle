import 'package:masjid/core/format/arabic_format.dart';

enum PeriodPreset {
  today('اليوم'),
  week('هذا الأسبوع'),
  month('هذا الشهر'),
  cycle('الدورة'),
  custom('مخصص');

  const PeriodPreset(this.label);
  final String label;
}

/// The days a report is about, `yyyy-MM-dd`, both included.
class ReportPeriod {
  const ReportPeriod._(this.preset, this.from, this.to);

  /// From its start to today. The server knows when the cycle started.
  factory ReportPeriod.of(PeriodPreset preset, DateTime today) {
    final from = switch (preset) {
      PeriodPreset.today => today,
      // The week starts on Saturday.
      PeriodPreset.week => DateTime(
        today.year,
        today.month,
        today.day - (today.weekday - DateTime.saturday) % 7,
      ),
      PeriodPreset.month => DateTime(today.year, today.month),
      PeriodPreset.cycle || PeriodPreset.custom => null,
    };
    return ReportPeriod._(
      preset,
      from == null ? null : isoDate(from),
      from == null ? null : isoDate(today),
    );
  }

  const ReportPeriod.custom(this.from, this.to) : preset = PeriodPreset.custom;

  final PeriodPreset preset;
  final String? from;
  final String? to;

  Map<String, dynamic> toQuery() => {'from': ?from, 'to': ?to};
}
