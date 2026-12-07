import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../services/locale_service.dart';
import '../theme/app_theme.dart';

class ZakatCalculatorScreen extends StatefulWidget {
  const ZakatCalculatorScreen({super.key});

  @override
  State<ZakatCalculatorScreen> createState() => _ZakatCalculatorScreenState();
}

class _ZakatCalculatorScreenState extends State<ZakatCalculatorScreen> {
  static const double _gramsPerVori = 11.664;
  static const double _nisabSilverGrams = 612.36; // 52.5 Vori
  static const double _nisabGoldGrams = 87.48; // 7.5 Vori

  String _currency = 'BDT';
  bool _useVori = false;
  bool _useSilverNisab = true;
  bool _isFetchingRates = false;
  String? _rateStatus;

  final _goldRateCtrl = TextEditingController(text: "12500");
  final _silverRateCtrl = TextEditingController(text: "190");

  final _cashCtrl = TextEditingController();
  final _goldWeightCtrl = TextEditingController();
  final _silverWeightCtrl = TextEditingController();
  final _businessCtrl = TextEditingController();
  final _sharesCtrl = TextEditingController();
  final _receivablesCtrl = TextEditingController();
  final _debtCtrl = TextEditingController();

  double _totalAssets = 0.0;
  double _netWealth = 0.0;
  double _nisabValue = 0.0;
  double _zakatDue = 0.0;
  bool _calculated = false;
  bool _isEligible = false;

  static const Map<String, Map<String, dynamic>> _currencyDefaults = {
    'BDT': {'symbol': '৳', 'goldPerGram': 12500.0, 'silverPerGram': 190.0},
    'SAR': {'symbol': 'SAR ', 'goldPerGram': 330.0, 'silverPerGram': 4.0},
    'INR': {'symbol': '₹', 'goldPerGram': 7800.0, 'silverPerGram': 95.0},
    'USD': {'symbol': '\$', 'goldPerGram': 88.0, 'silverPerGram': 1.05},
  };

  String get _sym => _currencyDefaults[_currency]!['symbol'] as String;

  @override
  void dispose() {
    _goldRateCtrl.dispose();
    _silverRateCtrl.dispose();
    _cashCtrl.dispose();
    _goldWeightCtrl.dispose();
    _silverWeightCtrl.dispose();
    _businessCtrl.dispose();
    _sharesCtrl.dispose();
    _receivablesCtrl.dispose();
    _debtCtrl.dispose();
    super.dispose();
  }

  void _onCurrencyChanged(String newCurr) {
    final defaults = _currencyDefaults[newCurr]!;
    setState(() {
      _currency = newCurr;
      _goldRateCtrl.text = (defaults['goldPerGram'] as double).toStringAsFixed(1);
      _silverRateCtrl.text = (defaults['silverPerGram'] as double).toStringAsFixed(2);
      _rateStatus = null;
    });
  }

  Future<void> _fetchLiveMetalRates() async {
    setState(() {
      _isFetchingRates = true;
      _rateStatus = null;
    });

    try {
      // 1) Fetch USD troy ounce spot prices from free public gold-api.com
      final goldRes = await http
          .get(Uri.parse('https://api.gold-api.com/price/XAU'))
          .timeout(const Duration(seconds: 8));
      final silverRes = await http
          .get(Uri.parse('https://api.gold-api.com/price/XAG'))
          .timeout(const Duration(seconds: 8));

      if (goldRes.statusCode != 200 || silverRes.statusCode != 200) {
        throw Exception('Metal API error');
      }

      final double goldUsdOz = (jsonDecode(goldRes.body)['price'] as num).toDouble();
      final double silverUsdOz = (jsonDecode(silverRes.body)['price'] as num).toDouble();

      double fxRate = 1.0;
      if (_currency != 'USD') {
        final fxRes = await http
            .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
            .timeout(const Duration(seconds: 8));
        if (fxRes.statusCode == 200) {
          final rates = jsonDecode(fxRes.body)['rates'] as Map<String, dynamic>?;
          if (rates != null && rates[_currency] is num) {
            fxRate = (rates[_currency] as num).toDouble();
          }
        }
      }

      // 1 troy ounce = 31.1034768 grams
      final double goldPerGram = (goldUsdOz / 31.1034768) * fxRate;
      final double silverPerGram = (silverUsdOz / 31.1034768) * fxRate;

      if (!mounted) return;
      setState(() {
        _goldRateCtrl.text = goldPerGram.toStringAsFixed(1);
        _silverRateCtrl.text = silverPerGram.toStringAsFixed(2);
        _isFetchingRates = false;
        _rateStatus = LocaleService.t(
          "লাইভ আন্তর্জাতিক বাজারদর আপডেট হয়েছে।",
          "Live international metal rates updated.",
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isFetchingRates = false;
        _rateStatus = LocaleService.t(
          "লাইভ রেট আনা যায়নি — নিচে ম্যানুয়ালি প্রতি গ্রামের দর বসান।",
          "Could not fetch live rates — enter per-gram rates manually below.",
        );
      });
    }
  }

  void _calculate() {
    final goldRatePerGram = double.tryParse(_goldRateCtrl.text.trim()) ?? 0.0;
    final silverRatePerGram = double.tryParse(_silverRateCtrl.text.trim()) ?? 0.0;

    final cash = double.tryParse(_cashCtrl.text.trim()) ?? 0.0;
    final goldQty = double.tryParse(_goldWeightCtrl.text.trim()) ?? 0.0;
    final silverQty = double.tryParse(_silverWeightCtrl.text.trim()) ?? 0.0;
    final business = double.tryParse(_businessCtrl.text.trim()) ?? 0.0;
    final shares = double.tryParse(_sharesCtrl.text.trim()) ?? 0.0;
    final receivables = double.tryParse(_receivablesCtrl.text.trim()) ?? 0.0;
    final debt = double.tryParse(_debtCtrl.text.trim()) ?? 0.0;

    final double goldGrams = _useVori ? goldQty * _gramsPerVori : goldQty;
    final double silverGrams = _useVori ? silverQty * _gramsPerVori : silverQty;

    final double goldVal = goldGrams * goldRatePerGram;
    final double silverVal = silverGrams * silverRatePerGram;
    final double totalAssets = cash + goldVal + silverVal + business + shares + receivables;
    final double netWealth = (totalAssets - debt).clamp(0.0, double.infinity);

    final double nisab = _useSilverNisab
        ? (_nisabSilverGrams * silverRatePerGram)
        : (_nisabGoldGrams * goldRatePerGram);

    final bool eligible = nisab > 0 && netWealth >= nisab;
    final double zakat = eligible ? (netWealth * 0.025) : 0.0;

    setState(() {
      _totalAssets = totalAssets;
      _netWealth = netWealth;
      _nisabValue = nisab;
      _isEligible = eligible;
      _zakatDue = zakat;
      _calculated = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final weightUnitLabel = _useVori
        ? LocaleService.t("ভরি", "Vori")
        : LocaleService.t("গ্রাম", "Gram");

    return Scaffold(
      appBar: AppBar(
        title: Text(
          LocaleService.t("অ্যাডভান্সড যাকাত ক্যালকুলেটর", "Advanced Zakat Calculator"),
          style: GoogleFonts.hindSiliguri(fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // মুদ্রা ও বাজারদর কার্ড
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.accentGold.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        LocaleService.t("সোনা ও রূপার বাজারদর (প্রতি গ্রাম)", "Gold & Silver Rate (per gram)"),
                        style: GoogleFonts.hindSiliguri(
                          color: AppTheme.accentGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      DropdownButton<String>(
                        value: _currency,
                        dropdownColor: AppTheme.surface,
                        underline: const SizedBox.shrink(),
                        style: GoogleFonts.poppins(color: AppTheme.primary, fontWeight: FontWeight.bold),
                        items: _currencyDefaults.keys
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) _onCurrencyChanged(v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _goldRateCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                          decoration: InputDecoration(
                            labelText: LocaleService.t("সোনা / গ্রাম ($_sym)", "Gold / g ($_sym)"),
                            labelStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _silverRateCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                          decoration: InputDecoration(
                            labelText: LocaleService.t("রূপা / গ্রাম ($_sym)", "Silver / g ($_sym)"),
                            labelStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppTheme.primary.withOpacity(0.6)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: _isFetchingRates
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primary),
                                )
                              : const Icon(Icons.sync_rounded, color: AppTheme.primary, size: 17),
                          label: Text(
                            LocaleService.t("লাইভ বাজারদর আনুন", "Fetch Live Rates"),
                            style: GoogleFonts.hindSiliguri(color: AppTheme.primary, fontSize: 12.5, fontWeight: FontWeight.bold),
                          ),
                          onPressed: _isFetchingRates ? null : _fetchLiveMetalRates,
                        ),
                      ),
                    ],
                  ),
                  if (_rateStatus != null) ...[
                    const SizedBox(height: 6),
                    Text(_rateStatus!, style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 11.5)),
                  ],
                ],
              ),
            ),

            // ওজন ইউনিট (গ্রাম / ভরি) এবং নিসাব স্ট্যান্ডার্ড
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    selected: !_useVori,
                    selectedColor: AppTheme.primary,
                    backgroundColor: AppTheme.surface,
                    label: Text(
                      LocaleService.t("ওজন: গ্রাম", "Unit: Gram"),
                      style: GoogleFonts.hindSiliguri(color: !_useVori ? Colors.white : AppTheme.textSecondary, fontSize: 12),
                    ),
                    onSelected: (_) => setState(() => _useVori = false),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    selected: _useVori,
                    selectedColor: AppTheme.primary,
                    backgroundColor: AppTheme.surface,
                    label: Text(
                      LocaleService.t("ওজন: ভরি", "Unit: Vori"),
                      style: GoogleFonts.hindSiliguri(color: _useVori ? Colors.white : AppTheme.textSecondary, fontSize: 12),
                    ),
                    onSelected: (_) => setState(() => _useVori = true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    selected: _useSilverNisab,
                    selectedColor: AppTheme.accentGold,
                    backgroundColor: AppTheme.surface,
                    label: Text(
                      LocaleService.t("রূপার নিসাব (৫২.৫ ভরি)", "Silver Nisab (612.36g)"),
                      style: GoogleFonts.hindSiliguri(
                        color: _useSilverNisab ? Colors.black : AppTheme.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onSelected: (_) => setState(() => _useSilverNisab = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    selected: !_useSilverNisab,
                    selectedColor: AppTheme.accentGold,
                    backgroundColor: AppTheme.surface,
                    label: Text(
                      LocaleService.t("সোনার নিসাব (৭.৫ ভরি)", "Gold Nisab (87.48g)"),
                      style: GoogleFonts.hindSiliguri(
                        color: !_useSilverNisab ? Colors.black : AppTheme.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onSelected: (_) => setState(() => _useSilverNisab = false),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _buildField(
              controller: _cashCtrl,
              label: LocaleService.t("নগদ টাকা ও ব্যাংক ব্যালেন্স ($_sym)", "Cash & Bank Balance ($_sym)"),
              icon: Icons.account_balance_wallet_rounded,
            ),
            _buildField(
              controller: _goldWeightCtrl,
              label: LocaleService.t("সোনার পরিমাণ ($weightUnitLabel)", "Gold Weight ($weightUnitLabel)"),
              icon: Icons.diamond_rounded,
            ),
            _buildField(
              controller: _silverWeightCtrl,
              label: LocaleService.t("রূপার পরিমাণ ($weightUnitLabel)", "Silver Weight ($weightUnitLabel)"),
              icon: Icons.workspace_premium_rounded,
            ),
            _buildField(
              controller: _businessCtrl,
              label: LocaleService.t("ব্যবসায়িক পণ্য ও মজুদ মাল ($_sym)", "Business Inventory ($_sym)"),
              icon: Icons.storefront_rounded,
            ),
            _buildField(
              controller: _sharesCtrl,
              label: LocaleService.t("শেয়ার, বন্ড ও বিনিয়োগ ($_sym)", "Shares & Investments ($_sym)"),
              icon: Icons.show_chart_rounded,
            ),
            _buildField(
              controller: _receivablesCtrl,
              label: LocaleService.t("অন্যের কাছে পাওনা টাকা ($_sym)", "Receivables / Money Owed ($_sym)"),
              icon: Icons.payments_rounded,
            ),
            _buildField(
              controller: _debtCtrl,
              label: LocaleService.t("মোট ঋণ / দেনা — বাদ যাবে ($_sym)", "Total Debts — Deducted ($_sym)"),
              icon: Icons.money_off_rounded,
            ),

            const SizedBox(height: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _calculate,
              child: Text(
                LocaleService.t("যাকাত হিসাব করুন (২.৫%)", "Calculate Zakat (2.5%)"),
                style: GoogleFonts.hindSiliguri(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 20),

            if (_calculated)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _isEligible ? AppTheme.primary : AppTheme.accentGold.withOpacity(0.4),
                    width: 1.3,
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: _isEligible
                            ? AppTheme.primary.withOpacity(0.2)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _isEligible
                            ? LocaleService.t("আপনার ওপর যাকাত ফরজ হয়েছে", "Zakat is Obligatory (Above Nisab)")
                            : LocaleService.t("নিসাবের নিচে — যাকাত ফরজ নয়", "Below Nisab — Zakat Not Obligatory"),
                        style: GoogleFonts.hindSiliguri(
                          color: _isEligible ? AppTheme.primary : AppTheme.accentGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _summaryRow(
                      LocaleService.t("মোট সম্পদ", "Total Assets"),
                      "$_sym${_totalAssets.toStringAsFixed(2)}",
                    ),
                    _summaryRow(
                      LocaleService.t("নিট যাকাতযোগ্য সম্পদ", "Net Zakatable Wealth"),
                      "$_sym${_netWealth.toStringAsFixed(2)}",
                    ),
                    _summaryRow(
                      LocaleService.t("বর্তমান নিসাব পরিমাণ", "Current Nisab Threshold"),
                      "$_sym${_nisabValue.toStringAsFixed(2)}",
                    ),
                    const Divider(color: Colors.white12, height: 22),
                    Text(
                      LocaleService.t("প্রদেয় যাকাত (২.৫%)", "Zakat Payable (2.5%)"),
                      style: GoogleFonts.hindSiliguri(color: AppTheme.accentGold, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "$_sym${_zakatDue.toStringAsFixed(2)}",
                      style: GoogleFonts.poppins(
                        color: AppTheme.primary,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 13)),
          Text(val, style: GoogleFonts.poppins(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          icon: Icon(icon, color: AppTheme.primary, size: 20),
          labelText: label,
          labelStyle: GoogleFonts.hindSiliguri(color: AppTheme.textSecondary, fontSize: 12.5),
          border: InputBorder.none,
        ),
      ),
    );
  }
}
