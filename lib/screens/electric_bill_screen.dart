import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/tariff_settings.dart';
import '../services/settings_service.dart';

class ElectricBillScreen extends StatefulWidget {
  const ElectricBillScreen({super.key});

  @override
  State<ElectricBillScreen> createState() => _ElectricBillScreenState();
}

class _ElectricBillScreenState extends State<ElectricBillScreen> {
  final _unitsController = TextEditingController();
  final _settingsService = SettingsService();
  ElectricTariffSettings? _tariffSettings;
  double _totalBill = 0;
  String _breakdown = '';
  bool _calculated = false;
  String? _inputError;

  final List<String> _years = ['2024/25', '2025/26', '2026/27', '2027/28'];
  final List<String> _quarters = ['Q1 (1ኛ ሩብ)', 'Q2 (2ኛ ሩብ)', 'Q3 (3ኛ ሩብ)', 'Q4 (4ኛ ሩብ)'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _settingsService.getElectricTariff();
    if (!mounted) return;
    setState(() => _tariffSettings = settings);
  }

  Future<void> _updateYear(int year) async {
    if (_tariffSettings == null) return;
    await _settingsService.updateSelectedYearQuarter(year, _tariffSettings!.selectedQuarter);
    await _loadSettings();
    if (!mounted) return;
    if (_calculated) _calculateBill();
  }

  Future<void> _updateQuarter(int quarter) async {
    if (_tariffSettings == null) return;
    await _settingsService.updateSelectedYearQuarter(_tariffSettings!.selectedYear, quarter);
    await _loadSettings();
    if (!mounted) return;
    if (_calculated) _calculateBill();
  }

  void _calculateBill() {
    setState(() => _inputError = null);

    if (_unitsController.text.trim().isEmpty || _tariffSettings == null) {
      setState(() => _inputError = 'እባክዎ የፍጆታ መጠን ያስገቡ (Please enter units)');
      return;
    }

    final units = double.tryParse(_unitsController.text.trim());
    if (units == null || units < 0) {
      setState(() => _inputError = 'ልክ ያልሆነ ቁጥር (Please enter a valid number)');
      return;
    }

    final tariff = _tariffSettings!;
    double bill = 0;
    String breakdown = 'ታሪፍ: ${_years[tariff.selectedYear]} - ${_quarters[tariff.selectedQuarter]}\n\n';

    final rate0to50 = tariff.getCurrentRate(tariff.getRate0to50());
    final rate51to100 = tariff.getCurrentRate(tariff.getRate51to100());
    final rate101to200 = tariff.getCurrentRate(tariff.getRate101to200());
    final rate201to300 = tariff.getCurrentRate(tariff.getRate201to300());
    final rate301to400 = tariff.getCurrentRate(tariff.getRate301to400());
    final rate401to500 = tariff.getCurrentRate(tariff.getRate401to500());
    final rateAbove500 = tariff.getCurrentRate(tariff.getRateAbove500());

    if (units <= 50) {
      bill = units * rate0to50;
      breakdown += '0-50 kWh: $units × $rate0to50 ብር = ${bill.toStringAsFixed(2)} ብር\n';
    } else if (units <= 100) {
      bill = 50 * rate0to50;
      breakdown += '0-50 kWh: 50 × $rate0to50 ብር = ${(50 * rate0to50).toStringAsFixed(2)} ብር\n';
      final remaining = units - 50;
      final cost = remaining * rate51to100;
      bill += cost;
      breakdown += '51-100 kWh: $remaining × $rate51to100 ብር = ${cost.toStringAsFixed(2)} ብር\n';
    } else if (units <= 200) {
      bill = 50 * rate0to50 + 50 * rate51to100;
      breakdown += '0-50 kWh: 50 × $rate0to50 ብር = ${(50 * rate0to50).toStringAsFixed(2)} ብር\n';
      breakdown += '51-100 kWh: 50 × $rate51to100 ብር = ${(50 * rate51to100).toStringAsFixed(2)} ብር\n';
      final remaining = units - 100;
      final cost = remaining * rate101to200;
      bill += cost;
      breakdown += '101-200 kWh: $remaining × $rate101to200 ብር = ${cost.toStringAsFixed(2)} ብር\n';
    } else if (units <= 300) {
      bill = 50 * rate0to50 + 50 * rate51to100 + 100 * rate101to200;
      breakdown += '0-50 kWh: 50 × $rate0to50 ብር = ${(50 * rate0to50).toStringAsFixed(2)} ብር\n';
      breakdown += '51-100 kWh: 50 × $rate51to100 ብር = ${(50 * rate51to100).toStringAsFixed(2)} ብር\n';
      breakdown += '101-200 kWh: 100 × $rate101to200 ብር = ${(100 * rate101to200).toStringAsFixed(2)} ብር\n';
      final remaining = units - 200;
      final cost = remaining * rate201to300;
      bill += cost;
      breakdown += '201-300 kWh: $remaining × $rate201to300 ብር = ${cost.toStringAsFixed(2)} ብር\n';
    } else if (units <= 400) {
      bill = 50 * rate0to50 + 50 * rate51to100 + 100 * rate101to200 + 100 * rate201to300;
      breakdown += '0-50 kWh: 50 × $rate0to50 ብር = ${(50 * rate0to50).toStringAsFixed(2)} ብር\n';
      breakdown += '51-100 kWh: 50 × $rate51to100 ብር = ${(50 * rate51to100).toStringAsFixed(2)} ብር\n';
      breakdown += '101-200 kWh: 100 × $rate101to200 ብር = ${(100 * rate101to200).toStringAsFixed(2)} ብር\n';
      breakdown += '201-300 kWh: 100 × $rate201to300 ብር = ${(100 * rate201to300).toStringAsFixed(2)} ብር\n';
      final remaining = units - 300;
      final cost = remaining * rate301to400;
      bill += cost;
      breakdown += '301-400 kWh: $remaining × $rate301to400 ብር = ${cost.toStringAsFixed(2)} ብር\n';
    } else if (units <= 500) {
      bill = 50 * rate0to50 + 50 * rate51to100 + 100 * rate101to200 + 100 * rate201to300 + 100 * rate301to400;
      breakdown += '0-50 kWh: 50 × $rate0to50 ብር = ${(50 * rate0to50).toStringAsFixed(2)} ብር\n';
      breakdown += '51-100 kWh: 50 × $rate51to100 ብር = ${(50 * rate51to100).toStringAsFixed(2)} ብር\n';
      breakdown += '101-200 kWh: 100 × $rate101to200 ብር = ${(100 * rate101to200).toStringAsFixed(2)} ብር\n';
      breakdown += '201-300 kWh: 100 × $rate201to300 ብር = ${(100 * rate201to300).toStringAsFixed(2)} ብር\n';
      breakdown += '301-400 kWh: 100 × $rate301to400 ብር = ${(100 * rate301to400).toStringAsFixed(2)} ብር\n';
      final remaining = units - 400;
      final cost = remaining * rate401to500;
      bill += cost;
      breakdown += '401-500 kWh: $remaining × $rate401to500 ብር = ${cost.toStringAsFixed(2)} ብር\n';
    } else {
      bill = 50 * rate0to50 + 50 * rate51to100 + 100 * rate101to200 + 100 * rate201to300 + 100 * rate301to400 + 100 * rate401to500;
      breakdown += '0-50 kWh: 50 × $rate0to50 ብር = ${(50 * rate0to50).toStringAsFixed(2)} ብር\n';
      breakdown += '51-100 kWh: 50 × $rate51to100 ብር = ${(50 * rate51to100).toStringAsFixed(2)} ብር\n';
      breakdown += '101-200 kWh: 100 × $rate101to200 ብር = ${(100 * rate101to200).toStringAsFixed(2)} ብር\n';
      breakdown += '201-300 kWh: 100 × $rate201to300 ብር = ${(100 * rate201to300).toStringAsFixed(2)} ብር\n';
      breakdown += '301-400 kWh: 100 × $rate301to400 ብር = ${(100 * rate301to400).toStringAsFixed(2)} ብር\n';
      breakdown += '401-500 kWh: 100 × $rate401to500 ብር = ${(100 * rate401to500).toStringAsFixed(2)} ብር\n';
      final remaining = units - 500;
      final cost = remaining * rateAbove500;
      bill += cost;
      breakdown += '>500 kWh: $remaining × $rateAbove500 ብር = ${cost.toStringAsFixed(2)} ብር\n';
    }

    breakdown += '\n${'='.padRight(30, '=')}\n';
    breakdown += 'ጠቅላላ የኤሌክትሪክ ሂሳብ: ${bill.toStringAsFixed(2)} ብር';

    setState(() {
      _totalBill = bill;
      _breakdown = breakdown;
      _calculated = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('የኤሌክትሪክ ሂሳብ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.amber.shade700,
        elevation: 0,
      ),
      body: _tariffSettings == null
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Year Selector
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ዓመት ምረጥ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: List.generate(4, (i) => ChoiceChip(
                            label: Text(_years[i]),
                            selected: _tariffSettings!.selectedYear == i,
                            onSelected: (_) => _updateYear(i),
                            selectedColor: Colors.amber.shade200,
                          )),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(),
                const SizedBox(height: 8),
                // Quarter Selector
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ሩብ ዓመት ምረጥ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: List.generate(4, (i) => ChoiceChip(
                            label: Text(_quarters[i], style: const TextStyle(fontSize: 12)),
                            selected: _tariffSettings!.selectedQuarter == i,
                            onSelected: (_) => _updateQuarter(i),
                            selectedColor: Colors.amber.shade200,
                          )),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 100.ms),
                const SizedBox(height: 16),
                // Input
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text('የፍጆታ መጠን (kWh)', style: GoogleFonts.notoSansEthiopic(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _unitsController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            hintText: 'ለምሳሌ: 250',
                            prefixIcon: const Icon(Icons.electric_bolt, color: Colors.amber),
                            suffixText: 'kWh',
                            errorText: _inputError,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _calculateBill,
                            icon: const Icon(Icons.calculate),
                            label: Text('አስላ', style: GoogleFonts.notoSansEthiopic(fontSize: 18)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 16),
                // Result
                if (_calculated) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('የሂሳብ ዝርዝር', style: GoogleFonts.notoSansEthiopic(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text(_breakdown, style: const TextStyle(fontSize: 14, height: 1.6)),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [Colors.amber.shade400, Colors.orange.shade600]),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'ጠቅላላ ክፍያ: ${_totalBill.toStringAsFixed(2)} ብር',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.notoSansEthiopic(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn().slideY(),
                ],
              ],
            ),
          ),
    );
  }

  @override
  void dispose() {
    _unitsController.dispose();
    super.dispose();
  }
}