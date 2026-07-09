import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/tariff_settings.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  final _settingsService = SettingsService();
  late TabController _tabController;
  ElectricTariffSettings? _electricTariff;
  WaterTariff? _waterTariff;
  bool _isLoading = true;

  final _controllers = <String, Map<String, TextEditingController>>{};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final electric = await _settingsService.getElectricTariff();
    final water = await _settingsService.getWaterTariff();
    if (!mounted) return;
    _electricTariff = electric;
    _waterTariff = water;
    _initAllControllers();
    setState(() => _isLoading = false);
  }

  void _initAllControllers() {
    final years = ['2024/25', '2025/26', '2026/27', '2027/28'];
    final ranges = ['0-50', '51-100', '101-200', '201-300', '301-400', '401-500', '>500'];
    final quarters = ['Q1', 'Q2', 'Q3', 'Q4'];

    for (var year in years) {
      _controllers[year] = {};
      for (var range in ranges) {
        for (var q in quarters) {
          final key = '${year}_${range}_$q';
          _controllers[year]![key] = TextEditingController();
        }
      }
    }

    _controllers['water'] = {};
    final waterRanges = ['0-5', '5.1-10', '10.1-15', '15.1-25', '25.1-40', '>40'];
    for (var range in waterRanges) {
      _controllers['water']![range] = TextEditingController();
    }

    _populateControllers();
  }

  void _populateControllers() {
    if (_electricTariff == null || _waterTariff == null) return;

    final years = ['2024/25', '2025/26', '2026/27', '2027/28'];
    final yearTariffs = [
      _electricTariff!.year2024_25,
      _electricTariff!.year2025_26,
      _electricTariff!.year2026_27,
      _electricTariff!.year2027_28,
    ];

    for (int y = 0; y < years.length; y++) {
      final yearTariff = yearTariffs[y];
      final ranges = [
        yearTariff.rate0to50, yearTariff.rate51to100, yearTariff.rate101to200,
        yearTariff.rate201to300, yearTariff.rate301to400, yearTariff.rate401to500,
        yearTariff.rateAbove500,
      ];
      final rangeNames = ['0-50', '51-100', '101-200', '201-300', '301-400', '401-500', '>500'];

      for (int r = 0; r < ranges.length; r++) {
        _controllers[years[y]]!['${years[y]}_${rangeNames[r]}_Q1']!.text = ranges[r].q1.toString();
        _controllers[years[y]]!['${years[y]}_${rangeNames[r]}_Q2']!.text = ranges[r].q2.toString();
        _controllers[years[y]]!['${years[y]}_${rangeNames[r]}_Q3']!.text = ranges[r].q3.toString();
        _controllers[years[y]]!['${years[y]}_${rangeNames[r]}_Q4']!.text = ranges[r].q4.toString();
      }
    }

    _controllers['water']!['0-5']!.text = _waterTariff!.rate0to5.toString();
    _controllers['water']!['5.1-10']!.text = _waterTariff!.rate5to10.toString();
    _controllers['water']!['10.1-15']!.text = _waterTariff!.rate10to15.toString();
    _controllers['water']!['15.1-25']!.text = _waterTariff!.rate15to25.toString();
    _controllers['water']!['25.1-40']!.text = _waterTariff!.rate25to40.toString();
    _controllers['water']!['>40']!.text = _waterTariff!.rateAbove40.toString();
  }

  Future<void> _saveAllSettings() async {
    if (_electricTariff == null || _waterTariff == null) return;

    final years = ['2024/25', '2025/26', '2026/27', '2027/28'];
    final rangeNames = ['0-50', '51-100', '101-200', '201-300', '301-400', '401-500', '>500'];

    List<YearlyTariff> yearTariffs = [];
    for (var year in years) {
      List<QuarterlyRates> rates = [];
      for (var range in rangeNames) {
        rates.add(QuarterlyRates(
          q1: double.tryParse(_controllers[year]!['${year}_${range}_Q1']!.text) ?? 0,
          q2: double.tryParse(_controllers[year]!['${year}_${range}_Q2']!.text) ?? 0,
          q3: double.tryParse(_controllers[year]!['${year}_${range}_Q3']!.text) ?? 0,
          q4: double.tryParse(_controllers[year]!['${year}_${range}_Q4']!.text) ?? 0,
        ));
      }
      yearTariffs.add(YearlyTariff(
        rate0to50: rates[0], rate51to100: rates[1], rate101to200: rates[2],
        rate201to300: rates[3], rate301to400: rates[4], rate401to500: rates[5],
        rateAbove500: rates[6],
      ));
    }

    _electricTariff!.year2024_25 = yearTariffs[0];
    _electricTariff!.year2025_26 = yearTariffs[1];
    _electricTariff!.year2026_27 = yearTariffs[2];
    _electricTariff!.year2027_28 = yearTariffs[3];

    _waterTariff!.rate0to5 = double.tryParse(_controllers['water']!['0-5']!.text) ?? 55;
    _waterTariff!.rate5to10 = double.tryParse(_controllers['water']!['5.1-10']!.text) ?? 69;
    _waterTariff!.rate10to15 = double.tryParse(_controllers['water']!['10.1-15']!.text) ?? 75;
    _waterTariff!.rate15to25 = double.tryParse(_controllers['water']!['15.1-25']!.text) ?? 80;
    _waterTariff!.rate25to40 = double.tryParse(_controllers['water']!['25.1-40']!.text) ?? 88;
    _waterTariff!.rateAbove40 = double.tryParse(_controllers['water']!['>40']!.text) ?? 95;

    await _settingsService.saveElectricTariff(_electricTariff!);
    await _settingsService.saveWaterTariff(_waterTariff!);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ተቀናብሯል! ቅንብሮች ተቀምጠዋል', style: GoogleFonts.notoSansEthiopic()),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('ቅንብሮች (Settings)', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            _buildTab('2024/25'),
            _buildTab('2025/26'),
            _buildTab('2026/27'),
            _buildTab('2027/28'),
            _buildTab('ውሃ'),
            _buildTab('Info'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveAllSettings,
          ),
          IconButton(
            icon: const Icon(Icons.restore),
            onPressed: () async {
              await _settingsService.resetToDefaults();
              await _loadSettings();
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildYearTab('2024/25'),
          _buildYearTab('2025/26'),
          _buildYearTab('2026/27'),
          _buildYearTab('2027/28'),
          _buildWaterTab(),
          _buildInfoTab(),
        ],
      ),
    );
  }

  Widget _buildTab(String text) => Tab(child: Text(text, style: const TextStyle(fontSize: 12)));

  Widget _buildYearTab(String year) {
    final rangeNames = ['0-50', '51-100', '101-200', '201-300', '301-400', '401-500', '>500'];
    final quarters = ['Q1', 'Q2', 'Q3', 'Q4'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('ዓመት: $year', style: GoogleFonts.notoSansEthiopic(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 8),
          for (var range in rangeNames)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$range kWh', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue)),
                    const SizedBox(height: 8),
                    Row(
                      children: quarters.map((q) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: TextField(
                            controller: _controllers[year]!['${year}_${range}_$q'],
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: q,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            ),
                          ),
                        ),
                      )).toList(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWaterTab() {
    final ranges = ['0-5', '5.1-10', '10.1-15', '15.1-25', '25.1-40', '>40'];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('የውሃ ታሪፍ (ብር/m³)', style: GoogleFonts.notoSansEthiopic(fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 8),
          for (var range in ranges)
            Card(
              child: ListTile(
                title: Text('$range m³'),
                trailing: SizedBox(
                  width: 150,
                  child: TextField(
                    controller: _controllers['water']![range],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      suffixText: 'ብር',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      isDense: true,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('📋 መረጃ', style: GoogleFonts.notoSansEthiopic(fontSize: 22, fontWeight: FontWeight.bold)),
              const Divider(),
              Text('የኤሌክትሪክ ታሪፍ ማስተካከያ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('• እያንዳንዱ አመት ለብቻው ማስተካከል ይቻላል\n• በየሩብ አመቱ ዋጋ ይቀየራል\n• ሁሉንም ለውጦች ማስቀመጥ ይቻላል', style: GoogleFonts.notoSansEthiopic(fontSize: 14)),
              const SizedBox(height: 16),
              Text('የውሃ ታሪፍ', style: GoogleFonts.notoSansEthiopic(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('• በኪዩቢክ ሜትር ዋጋ ማስተካከል ይቻላል\n• ስድስት የዋጋ ደረጃዎች አሉ', style: GoogleFonts.notoSansEthiopic(fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var yearControllers in _controllers.values) {
      for (var controller in yearControllers.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }
}