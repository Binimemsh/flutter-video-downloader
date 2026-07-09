import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tariff_settings.dart';

class SettingsService {
  static const _electricKey = 'electric_tariff_all';
  static const _waterKey = 'water_tariff';

  Future<ElectricTariffSettings> getElectricTariff() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_electricKey);
    if (data == null) return ElectricTariffSettings.defaultTariff();
    try {
      return ElectricTariffSettings.fromJson(jsonDecode(data));
    } catch (e) {
      return ElectricTariffSettings.defaultTariff();
    }
  }

  Future<void> saveElectricTariff(ElectricTariffSettings tariff) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_electricKey, jsonEncode(tariff.toJson()));
  }

  Future<void> updateSelectedYearQuarter(int year, int quarter) async {
    final tariff = await getElectricTariff();
    tariff.selectedYear = year;
    tariff.selectedQuarter = quarter;
    await saveElectricTariff(tariff);
  }

  Future<WaterTariff> getWaterTariff() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_waterKey);
    if (data == null) return WaterTariff.defaultTariff();
    try {
      return WaterTariff.fromJson(jsonDecode(data));
    } catch (e) {
      return WaterTariff.defaultTariff();
    }
  }

  Future<void> saveWaterTariff(WaterTariff tariff) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_waterKey, jsonEncode(tariff.toJson()));
  }

  Future<void> resetToDefaults() async {
    await saveElectricTariff(ElectricTariffSettings.defaultTariff());
    await saveWaterTariff(WaterTariff.defaultTariff());
  }
}
