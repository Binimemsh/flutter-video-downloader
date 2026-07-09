import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/tariff_settings.dart';
import '../services/settings_service.dart';

class WaterBillScreen extends StatefulWidget {
  const WaterBillScreen({super.key});

  @override
  State<WaterBillScreen> createState() => _WaterBillScreenState();
}

class _WaterBillScreenState extends State<WaterBillScreen> {
  final _cubicMeterController = TextEditingController();
  final _settingsService = SettingsService();
  WaterTariff? _tariff;
  double _totalBill = 0;
  String _breakdown = '';
  bool _calculated = false;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _loadTariff();
  }

  Future<void> _loadTariff() async {
    final tariff = await _settingsService.getWaterTariff();
    if (!mounted) return;
    setState(() => _tariff = tariff);
  }

  void _calculateBill() {
    setState(() => _inputError = null);

    if (_cubicMeterController.text.trim().isEmpty || _tariff == null) {
      setState(() => _inputError = 'እባክዎ የፍጆታ መጠን ያስገቡ (Please enter usage)');
      return;
    }

    final cubicMeters = double.tryParse(_cubicMeterController.text.trim());
    if (cubicMeters == null || cubicMeters < 0) {
      setState(() => _inputError = 'ልክ ያልሆነ ቁጥር (Please enter a valid number)');
      return;
    }

    double bill = 0;
    String breakdown = '';

    if (cubicMeters <= 5) {
      bill = _tariff!.rate0to5;
      breakdown += '0-5 m³: ${_tariff!.rate0to5} ብር\n';
    } else if (cubicMeters <= 10) {
      bill = _tariff!.rate5to10;
      breakdown += '5.1-10 m³: ${_tariff!.rate5to10} ብር\n';
    } else if (cubicMeters <= 15) {
      bill = _tariff!.rate10to15;
      breakdown += '10.1-15 m³: ${_tariff!.rate10to15} ብር\n';
    } else if (cubicMeters <= 25) {
      bill = _tariff!.rate15to25;
      breakdown += '15.1-25 m³: ${_tariff!.rate15to25} ብር\n';
    } else if (cubicMeters <= 40) {
      bill = _tariff!.rate25to40;
      breakdown += '25.1-40 m³: ${_tariff!.rate25to40} ብር\n';
    } else {
      bill = _tariff!.rateAbove40;
      breakdown += '>40 m³: ${_tariff!.rateAbove40} ብር\n';
    }

    breakdown += '\n${'='.padRight(25, '=')}\n';
    breakdown += 'ጠቅላላ የውሃ ሂሳብ: ${bill.toStringAsFixed(2)} ብር';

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
        title: Text('የውሃ ሂሳብ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.blue.shade700,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text('የውሃ ፍጆታ መጠን ያስገቡ', style: GoogleFonts.notoSansEthiopic(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _cubicMeterController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: 'ለምሳሌ: 12',
                      prefixIcon: const Icon(Icons.water_drop, color: Colors.blue),
                      suffixText: 'm³',
                      errorText: _inputError,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _calculateBill,
                      icon: const Icon(Icons.calculate),
                      label: Text('አስላ', style: GoogleFonts.notoSansEthiopic(fontSize: 18)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn().slideY(begin: 0.1),
            const SizedBox(height: 20),
            if (_calculated) ...[
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('የሂሳብ ዝርዝር', style: GoogleFonts.notoSansEthiopic(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text(_breakdown, style: const TextStyle(fontSize: 14, height: 1.8)),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.blue.shade400, Colors.blue.shade700]),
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
              ).animate().fadeIn().slideY(begin: 0.1),
            ],
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('የውሃ ታሪፍ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text('0-5 m³: ${_tariff?.rate0to5 ?? 55} ብር'),
                  Text('5.1-10 m³: ${_tariff?.rate5to10 ?? 69} ብር'),
                  Text('10.1-15 m³: ${_tariff?.rate10to15 ?? 75} ብር'),
                  Text('15.1-25 m³: ${_tariff?.rate15to25 ?? 80} ብር'),
                  Text('25.1-40 m³: ${_tariff?.rate25to40 ?? 88} ብር'),
                  Text('>40 m³: ${_tariff?.rateAbove40 ?? 95} ብር'),
                ],
              ),
            ).animate().fadeIn(delay: 400.ms),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cubicMeterController.dispose();
    super.dispose();
  }
}