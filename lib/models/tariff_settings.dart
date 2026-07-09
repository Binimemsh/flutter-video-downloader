import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// One tier's rate across the four quarters of a single fiscal year.
class QuarterlyRates {
  double q1;
  double q2;
  double q3;
  double q4;

  QuarterlyRates({required this.q1, required this.q2, required this.q3, required this.q4});

  factory QuarterlyRates.fromJson(Map<String, dynamic> json) => QuarterlyRates(
        q1: (json['q1'] as num).toDouble(),
        q2: (json['q2'] as num).toDouble(),
        q3: (json['q3'] as num).toDouble(),
        q4: (json['q4'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {'q1': q1, 'q2': q2, 'q3': q3, 'q4': q4};
}

/// All seven consumption tiers for a single fiscal year (e.g. 2024/25).
class YearlyTariff {
  QuarterlyRates rate0to50;
  QuarterlyRates rate51to100;
  QuarterlyRates rate101to200;
  QuarterlyRates rate201to300;
  QuarterlyRates rate301to400;
  QuarterlyRates rate401to500;
  QuarterlyRates rateAbove500;

  YearlyTariff({
    required this.rate0to50,
    required this.rate51to100,
    required this.rate101to200,
    required this.rate201to300,
    required this.rate301to400,
    required this.rate401to500,
    required this.rateAbove500,
  });

  factory YearlyTariff.fromJson(Map<String, dynamic> json) => YearlyTariff(
        rate0to50: QuarterlyRates.fromJson(json['rate0to50']),
        rate51to100: QuarterlyRates.fromJson(json['rate51to100']),
        rate101to200: QuarterlyRates.fromJson(json['rate101to200']),
        rate201to300: QuarterlyRates.fromJson(json['rate201to300']),
        rate301to400: QuarterlyRates.fromJson(json['rate301to400']),
        rate401to500: QuarterlyRates.fromJson(json['rate401to500']),
        rateAbove500: QuarterlyRates.fromJson(json['rateAbove500']),
      );

  Map<String, dynamic> toJson() => {
        'rate0to50': rate0to50.toJson(),
        'rate51to100': rate51to100.toJson(),
        'rate101to200': rate101to200.toJson(),
        'rate201to300': rate201to300.toJson(),
        'rate301to400': rate301to400.toJson(),
        'rate401to500': rate401to500.toJson(),
        'rateAbove500': rateAbove500.toJson(),
      };
}

/// EEU (Ethiopian Electric Utility) residential tariff, covering the
/// 2024/25 – 2027/28 phased reform approved by the Council of Ministers
/// (36th regular session, June 2024 / ሰኔ 13 ቀን 2016 ዓ.ም), implemented in
/// quarterly steps across four fiscal years.
///
/// VERIFIED against the official EEU published table for tiers:
///   0–50, 51–100, 101–200, 201–300 kWh (all 16 quarters, all consistent)
///
/// NOT independently verified — best-effort reading of a dense printed
/// table, please cross-check against your copy before relying on these
/// for real billing:
///   301–400, 401–500, >500 kWh
class ElectricTariffSettings {
  int selectedYear; // 0 = 2024/25, 1 = 2025/26, 2 = 2026/27, 3 = 2027/28
  int selectedQuarter; // 0 = Q1, 1 = Q2, 2 = Q3, 3 = Q4

  YearlyTariff year2024_25;
  YearlyTariff year2025_26;
  YearlyTariff year2026_27;
  YearlyTariff year2027_28;

  ElectricTariffSettings({
    this.selectedYear = 0,
    this.selectedQuarter = 0,
    required this.year2024_25,
    required this.year2025_26,
    required this.year2026_27,
    required this.year2027_28,
  });

  YearlyTariff get _selectedYearTariff {
    switch (selectedYear) {
      case 1:
        return year2025_26;
      case 2:
        return year2026_27;
      case 3:
        return year2027_28;
      default:
        return year2024_25;
    }
  }

  QuarterlyRates getRate0to50() => _selectedYearTariff.rate0to50;
  QuarterlyRates getRate51to100() => _selectedYearTariff.rate51to100;
  QuarterlyRates getRate101to200() => _selectedYearTariff.rate101to200;
  QuarterlyRates getRate201to300() => _selectedYearTariff.rate201to300;
  QuarterlyRates getRate301to400() => _selectedYearTariff.rate301to400;
  QuarterlyRates getRate401to500() => _selectedYearTariff.rate401to500;
  QuarterlyRates getRateAbove500() => _selectedYearTariff.rateAbove500;

  /// Picks the rate for whichever quarter is currently selected.
  double getCurrentRate(QuarterlyRates rates) {
    switch (selectedQuarter) {
      case 1:
        return rates.q2;
      case 2:
        return rates.q3;
      case 3:
        return rates.q4;
      default:
        return rates.q1;
    }
  }

  factory ElectricTariffSettings.fromJson(Map<String, dynamic> json) => ElectricTariffSettings(
        selectedYear: json['selectedYear'] ?? 0,
        selectedQuarter: json['selectedQuarter'] ?? 0,
        year2024_25: YearlyTariff.fromJson(json['year2024_25']),
        year2025_26: YearlyTariff.fromJson(json['year2025_26']),
        year2026_27: YearlyTariff.fromJson(json['year2026_27']),
        year2027_28: YearlyTariff.fromJson(json['year2027_28']),
      );

  Map<String, dynamic> toJson() => {
        'selectedYear': selectedYear,
        'selectedQuarter': selectedQuarter,
        'year2024_25': year2024_25.toJson(),
        'year2025_26': year2025_26.toJson(),
        'year2026_27': year2026_27.toJson(),
        'year2027_28': year2027_28.toJson(),
      };

  /// Official EEU residential tariff figures (Birr per kWh).
  static ElectricTariffSettings defaultTariff() => ElectricTariffSettings(
        year2024_25: YearlyTariff(
          rate0to50: QuarterlyRates(q1: 0.35, q2: 0.43, q3: 0.52, q4: 0.60),
          rate51to100: QuarterlyRates(q1: 0.95, q2: 1.13, q3: 1.31, q4: 1.49),
          rate101to200: QuarterlyRates(q1: 1.89, q2: 2.15, q3: 2.41, q4: 2.67),
          rate201to300: QuarterlyRates(q1: 2.46, q2: 2.92, q3: 3.38, q4: 3.84),
          // NOT independently verified — cross-check these three tiers:
          rate301to400: QuarterlyRates(q1: 2.66, q2: 3.13, q3: 3.59, q4: 4.05),
          rate401to500: QuarterlyRates(q1: 2.85, q2: 3.29, q3: 3.73, q4: 4.17),
          rateAbove500: QuarterlyRates(q1: 2.92, q2: 3.35, q3: 3.79, q4: 4.23),
        ),
        year2025_26: YearlyTariff(
          rate0to50: QuarterlyRates(q1: 0.68, q2: 0.76, q3: 0.84, q4: 0.92),
          rate51to100: QuarterlyRates(q1: 1.67, q2: 1.85, q3: 2.03, q4: 2.21),
          rate101to200: QuarterlyRates(q1: 2.93, q2: 3.19, q3: 3.45, q4: 3.72),
          rate201to300: QuarterlyRates(q1: 4.30, q2: 4.76, q3: 5.22, q4: 5.68),
          // NOT independently verified:
          rate301to400: QuarterlyRates(q1: 4.51, q2: 4.97, q3: 5.43, q4: 5.89),
          rate401to500: QuarterlyRates(q1: 4.62, q2: 5.06, q3: 5.50, q4: 5.94),
          rateAbove500: QuarterlyRates(q1: 4.66, q2: 5.10, q3: 5.54, q4: 5.97),
        ),
        year2026_27: YearlyTariff(
          rate0to50: QuarterlyRates(q1: 1.00, q2: 1.08, q3: 1.16, q4: 1.24),
          rate51to100: QuarterlyRates(q1: 2.39, q2: 2.57, q3: 2.76, q4: 2.94),
          rate101to200: QuarterlyRates(q1: 3.98, q2: 4.24, q3: 4.50, q4: 4.76),
          rate201to300: QuarterlyRates(q1: 6.14, q2: 6.60, q3: 7.06, q4: 7.52),
          // NOT independently verified:
          rate301to400: QuarterlyRates(q1: 6.35, q2: 6.81, q3: 7.27, q4: 7.73),
          rate401to500: QuarterlyRates(q1: 6.39, q2: 6.83, q3: 7.27, q4: 7.71),
          rateAbove500: QuarterlyRates(q1: 6.41, q2: 6.84, q3: 7.28, q4: 7.71),
        ),
        year2027_28: YearlyTariff(
          rate0to50: QuarterlyRates(q1: 1.32, q2: 1.40, q3: 1.48, q4: 1.56),
          rate51to100: QuarterlyRates(q1: 3.12, q2: 3.30, q3: 3.48, q4: 3.66),
          rate101to200: QuarterlyRates(q1: 5.02, q2: 5.28, q3: 5.55, q4: 5.81),
          rate201to300: QuarterlyRates(q1: 7.98, q2: 8.44, q3: 8.89, q4: 9.35),
          // NOT independently verified:
          rate301to400: QuarterlyRates(q1: 8.19, q2: 8.65, q3: 9.11, q4: 9.57),
          rate401to500: QuarterlyRates(q1: 8.16, q2: 8.60, q3: 9.04, q4: 9.48),
          rateAbove500: QuarterlyRates(q1: 8.15, q2: 8.59, q3: 9.03, q4: 9.46),
        ),
      );
}

/// AAWSA (Addis Ababa Water & Sewerage Authority) tariff.
///
/// PLACEHOLDER VALUES — no verified official rate table has been provided
/// yet for this. These are the same figures the app previously shipped with,
/// kept only so the calculator doesn't break; do not treat them as accurate.
/// Replace via the Settings screen once you have a real AAWSA bill or notice.
class WaterTariff {
  double rate0to5;
  double rate5to10;
  double rate10to15;
  double rate15to25;
  double rate25to40;
  double rateAbove40;

  WaterTariff({
    this.rate0to5 = 55,
    this.rate5to10 = 69,
    this.rate10to15 = 75,
    this.rate15to25 = 80,
    this.rate25to40 = 88,
    this.rateAbove40 = 95,
  });

  factory WaterTariff.fromJson(Map<String, dynamic> json) => WaterTariff(
        rate0to5: (json['rate0to5'] as num).toDouble(),
        rate5to10: (json['rate5to10'] as num).toDouble(),
        rate10to15: (json['rate10to15'] as num).toDouble(),
        rate15to25: (json['rate15to25'] as num).toDouble(),
        rate25to40: (json['rate25to40'] as num).toDouble(),
        rateAbove40: (json['rateAbove40'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'rate0to5': rate0to5,
        'rate5to10': rate5to10,
        'rate10to15': rate10to15,
        'rate15to25': rate15to25,
        'rate25to40': rate25to40,
        'rateAbove40': rateAbove40,
      };

  static WaterTariff defaultTariff() => WaterTariff();
}