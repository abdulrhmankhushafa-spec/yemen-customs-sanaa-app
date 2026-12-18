import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YemenCustomsApp());
}

class YemenCustomsApp extends StatelessWidget {
  const YemenCustomsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حاسبة جمارك صنعاء',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'YE'),
      supportedLocales: const [Locale('ar', 'YE'), Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B365D),
          primary: const Color(0xFF1B365D),
          secondary: const Color(0xFFC9A227),
          surface: const Color(0xFFF4F6FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B365D),
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 2,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E0)),
          ),
        ),
      ),
      home: const CustomsHomePage(),
    );
  }
}

class TariffItem {
  final String code;
  final String chapter;
  final String descEn;
  final String descAr;
  final double wtoRate;
  final double? localRate;
  final double vatElsRate;
  final double tefMult;
  final int status; // 0=normal, 1=exempt, 2=prohibited

  const TariffItem({
    required this.code,
    required this.chapter,
    required this.descEn,
    required this.descAr,
    required this.wtoRate,
    this.localRate,
    required this.vatElsRate,
    required this.tefMult,
    required this.status,
  });

  double get effectiveDefaultRate => localRate ?? wtoRate;

  String get formattedCode => code.length == 8
      ? '${code.substring(0, 4)}.${code.substring(4, 6)}.${code.substring(6, 8)}'
      : code;

  String get statusLabel {
    if (status == 2) return 'ممنوع الاستيراد (P)';
    if (status == 1 || effectiveDefaultRate == 0) return 'معفى (0%)';
    return 'خاضع للرسم';
  }

  factory TariffItem.fromJson(Map<String, dynamic> j) {
    return TariffItem(
      code: (j['c'] ?? '').toString(),
      chapter: (j['ch'] ?? '').toString(),
      descEn: (j['e'] ?? '').toString(),
      descAr: (j['a'] ?? '').toString(),
      wtoRate: (j['r'] as num?)?.toDouble() ?? 0.0,
      localRate: (j['lr'] as num?)?.toDouble(),
      vatElsRate: (j['ve'] as num?)?.toDouble() ?? 1.0,
      tefMult: (j['tm'] as num?)?.toDouble() ?? 1.0,
      status: (j['st'] as num?)?.toInt() ?? 0,
    );
  }
}

class CalcSettings {
  double customsUsdRate = 250.50;
  double taxBaseMultiplier = 2.139;
  double dutyInTaxBaseFactor = 1.5;
  double stRate = 5.0;
  double vatElsRate = 1.0;
  double vatNoElsRate = 5.0;
  double ptRate = 3.0;
  double vfRate = 1.0;
  String officeCode = '1201';
  String declarationType = 'IM 4';
}

class Box47Result {
  final double statValue;
  final double taxBase;
  final double duty04;
  final double st;
  final double vat;
  final double pt;
  final double vf;
  final double tef;
  final double effectiveDutyPct;
  final double appliedVatPct;

  const Box47Result({
    required this.statValue,
    required this.taxBase,
    required this.duty04,
    required this.st,
    required this.vat,
    required this.pt,
    required this.vf,
    required this.tef,
    required this.effectiveDutyPct,
    required this.appliedVatPct,
  });

  double get total => duty04 + st + vat + pt + vf + tef;
}

class DeclarationLine {
  final String itemName;
  final String hsCode;
  final double cifUsd;
  final double grossWeight;
  final double netWeight;
  final double qty;
  final String pkgCode;
  final String unitCode;
  final String procedureCode;
  final String agreementCode;
  final double dutyPct;
  final double tefMult;
  final Box47Result calc;

  const DeclarationLine({
    required this.itemName,
    required this.hsCode,
    required this.cifUsd,
    required this.grossWeight,
    required this.netWeight,
    required this.qty,
    required this.pkgCode,
    required this.unitCode,
    required this.procedureCode,
    required this.agreementCode,
    required this.dutyPct,
    required this.tefMult,
    required this.calc,
  });
}

class CustomsHomePage extends StatefulWidget {
  const CustomsHomePage({super.key});

  @override
  State<CustomsHomePage> createState() => _CustomsHomePageState();
}

class _CustomsHomePageState extends State<CustomsHomePage> {
  int _tabIndex = 0;
  bool _loading = true;
  String? _loadError;

  List<TariffItem> _allItems = [];
  Map<String, String> _chaptersAr = {};
  Map<String, dynamic> _rules = {};
  final CalcSettings _settings = CalcSettings();

  // Calculator Controllers
  final _nameCtrl = TextEditingController(text: 'بسكويت حلو شطيرة شوكولاتة');
  final _hsCtrl = TextEditingController(text: '19053100');
  final _cifCtrl = TextEditingController(text: '670.32');
  final _grossCtrl = TextEditingController(text: '159.60');
  final _netCtrl = TextEditingController(text: '159.60');
  final _qtyCtrl = TextEditingController(text: '35');
  final _dutyCtrl = TextEditingController(text: '15.0');
  final _generalFeesCtrl = TextEditingController(text: '0');

  String _procedureCode = '4000 000';
  String _agreementCode = 'ELS';
  String _pkgCode = 'CT';
  String _unitCode = 'KG';
  double _tefMult = 2.0;
  double _itemVatEls = 1.0;
  TariffItem? _selectedItem;

  final List<DeclarationLine> _declarationItems = [];

  // Search Tab state
  final _searchCtrl = TextEditingController();
  String _selectedChapterFilter = 'ALL';
  List<TariffItem> _filteredItems = [];

  final _numFmt = intl.NumberFormat('#,##0.00', 'en_US');
  final _intFmt = intl.NumberFormat('#,##0', 'en_US');

  @override
  void initState() {
    super.initState();
    _loadAssets();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _hsCtrl.dispose();
    _cifCtrl.dispose();
    _grossCtrl.dispose();
    _netCtrl.dispose();
    _qtyCtrl.dispose();
    _dutyCtrl.dispose();
    _generalFeesCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAssets() async {
    try {
      final dbStr = await rootBundle.loadString('assets/tariff_db.json');
      final rulesStr = await rootBundle.loadString('assets/customs_rules.json');
      final dbMap = jsonDecode(dbStr) as Map<String, dynamic>;
      final rulesMap = jsonDecode(rulesStr) as Map<String, dynamic>;

      final chMap = <String, String>{};
      final rawCh = dbMap['chapters_ar'] as Map<String, dynamic>? ?? {};
      rawCh.forEach((k, v) => chMap[k] = v.toString());

      final rawList = dbMap['items'] as List<dynamic>? ?? [];
      final parsed = rawList
          .map((e) => TariffItem.fromJson(e as Map<String, dynamic>))
          .toList();

      TariffItem? initial;
      for (final it in parsed) {
        if (it.code == '19053100') {
          initial = it;
          break;
        }
      }

      setState(() {
        _chaptersAr = chMap;
        _allItems = parsed;
        _filteredItems = parsed.take(100).toList();
        _rules = rulesMap;
        _selectedItem = initial;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loadError = 'تعذر تحميل قاعدة البيانات: $e';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _ruleList(String key) {
    final v = _rules[key];
    if (v is List) {
      return v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  Box47Result _calculateCurrent() {
    final cif = double.tryParse(_cifCtrl.text.trim()) ?? 0.0;
    final dutyRatePct = double.tryParse(_dutyCtrl.text.trim()) ?? 0.0;

    final procs = _ruleList('procedures');
    final proc = procs.firstWhere(
      (p) => p['code'] == _procedureCode,
      orElse: () => {'exempt_all': false, 'force_no_els': false},
    );
    final bool exemptAll =
        proc['exempt_all'] == true || _agreementCode == 'INV';
    final bool forceNoEls = proc['force_no_els'] == true;

    final statVal = double.parse((cif * _settings.customsUsdRate).toStringAsFixed(2));

    if (exemptAll || cif <= 0) {
      return Box47Result(
        statValue: statVal,
        taxBase: 0,
        duty04: 0,
        st: 0,
        vat: 0,
        pt: 0,
        vf: 0,
        tef: 0,
        effectiveDutyPct: 0,
        appliedVatPct: 0,
      );
    }

    double dutyMult = 1.0;
    String vatMode = 'full';
    if (!forceNoEls) {
      if (_agreementCode == 'ELS') {
        dutyMult = 0.5;
        vatMode = 'els';
      } else if (_agreementCode == 'GAFTA') {
        dutyMult = 0.0;
        vatMode = 'els';
      }
    }

    final effDutyPct = dutyRatePct * dutyMult;
    final duty04 = (statVal * (effDutyPct / 100.0)).roundToDouble();

    final taxBase = (statVal *
            (_settings.taxBaseMultiplier +
                _settings.dutyInTaxBaseFactor * (effDutyPct / 100.0)))
        .roundToDouble();

    final st = (taxBase * (_settings.stRate / 100.0)).roundToDouble();
    final vatPct =
        vatMode == 'els' ? _itemVatEls : _settings.vatNoElsRate;
    final vat = (taxBase * (vatPct / 100.0)).roundToDouble();
    final pt = (taxBase * (_settings.ptRate / 100.0)).roundToDouble();
    final vf = (statVal * (_settings.vfRate / 100.0)).roundToDouble();
    final tef = (vf * _tefMult).roundToDouble();

    return Box47Result(
      statValue: statVal,
      taxBase: taxBase,
      duty04: duty04,
      st: st,
      vat: vat,
      pt: pt,
      vf: vf,
      tef: tef,
      effectiveDutyPct: effDutyPct,
      appliedVatPct: vatPct,
    );
  }

  void _applyTariffItem(TariffItem item) {
    setState(() {
      _selectedItem = item;
      _hsCtrl.text = item.code;
      _nameCtrl.text = item.descAr.isNotEmpty
          ? item.descAr
          : '${_chaptersAr[item.chapter]?.split(' ').take(3).join(' ') ?? ''} - ${item.descEn}';
      _dutyCtrl.text = item.effectiveDefaultRate.toStringAsFixed(1);
      _tefMult = item.tefMult;
      _itemVatEls = item.vatElsRate;
      _tabIndex = 0;
    });
  }

  void _runSearch(String query) {
    final q = query.trim().toLowerCase();
    final chFilter = _selectedChapterFilter;
    final results = <TariffItem>[];

    for (final it in _allItems) {
      if (chFilter != 'ALL' && it.chapter != chFilter) continue;
      if (q.isEmpty) {
        results.add(it);
        if (results.length >= 120) break;
        continue;
      }
      final chAr = (_chaptersAr[it.chapter] ?? '').toLowerCase();
      if (it.code.contains(q) ||
          it.descAr.toLowerCase().contains(q) ||
          it.descEn.toLowerCase().contains(q) ||
          chAr.contains(q)) {
        results.add(it);
        if (results.length >= 150) break;
      }
    }
    setState(() {
      _filteredItems = results;
    });
  }

  Future<void> _openQuickItemPicker() async {
    final qCtrl = TextEditingController();
    List<TariffItem> matches = _allItems.where((e) => e.descAr.isNotEmpty).toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            void filterModal(String text) {
              final q = text.trim().toLowerCase();
              final res = <TariffItem>[];
              if (q.isEmpty) {
                res.addAll(_allItems.where((e) => e.descAr.isNotEmpty));
              } else {
                for (final it in _allItems) {
                  final chAr = (_chaptersAr[it.chapter] ?? '').toLowerCase();
                  if (it.code.contains(q) ||
                      it.descAr.toLowerCase().contains(q) ||
                      it.descEn.toLowerCase().contains(q) ||
                      chAr.contains(q)) {
                    res.add(it);
                    if (res.length >= 100) break;
                  }
                }
              }
              setModalState(() => matches = res);
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.78,
                child: Column(
                  children: [
                    const Text(
                      'اختر الصنف من جميع البنود (7,376 بند HS2022)',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: qCtrl,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText:
                            'اكتب اسم الصنف (بسكويت، دواء، سيارة، طاقة، إسفنج...) أو رقم البند',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: filterModal,
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.separated(
                        itemCount: matches.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final it = matches[i];
                          return ListTile(
                            dense: true,
                            title: Text(
                              it.descAr.isNotEmpty ? it.descAr : it.descEn,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'بند: ${it.formattedCode} | الرسم: ${it.effectiveDefaultRate.toStringAsFixed(1)}% | TEF: ${it.tefMult.toInt()}×',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: const Icon(Icons.arrow_back_ios_new,
                                size: 14),
                            onTap: () {
                              Navigator.pop(ctx);
                              _applyTariffItem(it);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _addLineToDeclaration() {
    final calc = _calculateCurrent();
    final line = DeclarationLine(
      itemName: _nameCtrl.text.trim().isEmpty
          ? 'صنف ${_hsCtrl.text.trim()}'
          : _nameCtrl.text.trim(),
      hsCode: _hsCtrl.text.trim(),
      cifUsd: double.tryParse(_cifCtrl.text.trim()) ?? 0.0,
      grossWeight: double.tryParse(_grossCtrl.text.trim()) ?? 0.0,
      netWeight: double.tryParse(_netCtrl.text.trim()) ?? 0.0,
      qty: double.tryParse(_qtyCtrl.text.trim()) ?? 1.0,
      pkgCode: _pkgCode,
      unitCode: _unitCode,
      procedureCode: _procedureCode,
      agreementCode: _agreementCode,
      dutyPct: double.tryParse(_dutyCtrl.text.trim()) ?? 0.0,
      tefMult: _tefMult,
      calc: calc,
    );
    setState(() {
      _declarationItems.add(line);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تمت إضافة "${line.itemName}" إلى البيان (${_declarationItems.length} أصناف)'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _buildShareableReport() {
    final offices = _ruleList('offices');
    final officeName = offices.firstWhere(
      (o) => o['code'] == _settings.officeCode,
      orElse: () => {'name': 'مكتب جمارك ورقابة ذمار'},
    )['name'];

    final lines = _declarationItems.isNotEmpty
        ? _declarationItems
        : [
            DeclarationLine(
              itemName: _nameCtrl.text.trim(),
              hsCode: _hsCtrl.text.trim(),
              cifUsd: double.tryParse(_cifCtrl.text.trim()) ?? 0,
              grossWeight: double.tryParse(_grossCtrl.text.trim()) ?? 0,
              netWeight: double.tryParse(_netCtrl.text.trim()) ?? 0,
              qty: double.tryParse(_qtyCtrl.text.trim()) ?? 1,
              pkgCode: _pkgCode,
              unitCode: _unitCode,
              procedureCode: _procedureCode,
              agreementCode: _agreementCode,
              dutyPct: double.tryParse(_dutyCtrl.text.trim()) ?? 0,
              tefMult: _tefMult,
              calc: _calculateCurrent(),
            ),
          ];

    double sumCif = 0,
        sumGross = 0,
        sumNet = 0,
        sumQty = 0,
        sumStat = 0,
        sum04 = 0,
        sumSt = 0,
        sumVat = 0,
        sumPt = 0,
        sumVf = 0,
        sumTef = 0;

    final buf = StringBuffer();
    buf.writeln('══════════════════════════════');
    buf.writeln('بيان احتساب جمركي – مصلحة الجمارك (صنعاء)');
    buf.writeln('الدائرة: ${_settings.officeCode} - $officeName');
    buf.writeln('نوع البيان: ${_settings.declarationType} | الدولار الجمركي: ${_settings.customsUsdRate}');
    buf.writeln('══════════════════════════════');

    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      sumCif += l.cifUsd;
      sumGross += l.grossWeight;
      sumNet += l.netWeight;
      sumQty += l.qty;
      sumStat += l.calc.statValue;
      sum04 += l.calc.duty04;
      sumSt += l.calc.st;
      sumVat += l.calc.vat;
      sumPt += l.calc.pt;
      sumVf += l.calc.vf;
      sumTef += l.calc.tef;

      buf.writeln('${i + 1}) ${l.itemName}');
      buf.writeln('   البند: ${l.hsCode} | الوضع: ${l.procedureCode} | الاتفاقية: ${l.agreementCode}');
      buf.writeln('   الكمية: ${_intFmt.format(l.qty)} ${l.pkgCode} | الوزن: ${l.grossWeight} كجم | CIF: \$${_numFmt.format(l.cifUsd)}');
      buf.writeln('   القيمة الإحصائية: ${_numFmt.format(l.calc.statValue)} | الوعاء الضريبي: ${_intFmt.format(l.calc.taxBase)}');
      buf.writeln('   04: ${_intFmt.format(l.calc.duty04)} | ST: ${_intFmt.format(l.calc.st)} | VAT: ${_intFmt.format(l.calc.vat)} | PT: ${_intFmt.format(l.calc.pt)} | VF: ${_intFmt.format(l.calc.vf)} | TEF: ${_intFmt.format(l.calc.tef)}');
      buf.writeln('   إجمالي الصنف: ${_intFmt.format(l.calc.total)} ريال');
    }

    final genFees = double.tryParse(_generalFeesCtrl.text.trim()) ?? 0;
    final itemsGrand = sum04 + sumSt + sumVat + sumPt + sumVf + sumTef;
    final grandTotal = itemsGrand + genFees;

    buf.writeln('──────────────────────────────');
    buf.writeln('ملخص البيان الكلي (${lines.length} أصناف):');
    buf.writeln('إجمالي CIF: \$${_numFmt.format(sumCif)} | إجمالي الطرود: ${_intFmt.format(sumQty)}');
    buf.writeln('الوزن القائم: ${_numFmt.format(sumGross)} كجم | الصافي: ${_numFmt.format(sumNet)} كجم');
    buf.writeln('القيمة الإحصائية: ${_numFmt.format(sumStat)} ريال');
    buf.writeln('• 04 الرسم الجمركي: ${_intFmt.format(sum04)} ريال');
    buf.writeln('• ST المبيعات: ${_intFmt.format(sumSt)} ريال');
    buf.writeln('• VAT القيمة المضافة: ${_intFmt.format(sumVat)} ريال');
    buf.writeln('• PT الأرباح التجارية: ${_intFmt.format(sumPt)} ريال');
    buf.writeln('• VF رسم 1%: ${_intFmt.format(sumVf)} ريال');
    buf.writeln('• TEF صندوق المعلم: ${_intFmt.format(sumTef)} ريال');
    if (genFees > 0) {
      buf.writeln('• الرسوم العامة على البيان: ${_intFmt.format(genFees)} ريال');
    }
    buf.writeln('══════════════════════════════');
    buf.writeln('الإجمالي الكلي المستحق: ${_intFmt.format(grandTotal)} ريال يمني');
    return buf.toString();
  }

  Future<void> _copyReport() async {
    final text = _buildShareableReport();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ تقرير البيان الجمركي بالكامل — يمكنك لصقه في واتساب مباشرة'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('جاري تحميل قاعدة بيانات 7,376 بند جمركي...'),
            ],
          ),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('حاسبة جمارك صنعاء')),
        body: Center(child: Text(_loadError!)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('حاسبة جمارك صنعاء / ذمار'),
        actions: [
          IconButton(
            tooltip: 'نسخ التقرير',
            icon: const Icon(Icons.copy_all),
            onPressed: _copyReport,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildCalculatorTab(),
          _buildTariffDbTab(),
          _buildCodesReferenceTab(),
          _buildSettingsTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'الحاسبة',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'البنود (7,376)',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'الرموز والأوضاع',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorTab() {
    final calc = _calculateCurrent();
    final procs = _ruleList('procedures');
    final agreements = _ruleList('agreements');
    final pkgs = _ruleList('packages');
    final units = _ruleList('units');

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Item selection card
        Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.inventory_2, color: Color(0xFF1B365D)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'بيانات الصنف والبند الجمركي',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _openQuickItemPicker,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('بحث صنف'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الصنف / التسمية التجارية',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _hsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'رقم البند (HS 8 أرقام)',
                        ),
                        onChanged: (v) {
                          if (v.trim().length == 8) {
                            for (final it in _allItems) {
                              if (it.code == v.trim()) {
                                _applyTariffItem(it);
                                break;
                              }
                            }
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _cifCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'قيمة الصنف CIF (\$)',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                if (_selectedItem != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'الوصف الرسمي: ${_selectedItem!.descEn} | ${_selectedItem!.statusLabel}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: Color(0xFF4A5568)),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _grossCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'الوزن القائم (كجم)'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _netCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'الوزن الصافي (كجم)'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'الكمية / الطرود'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _pkgCode,
                        decoration:
                            const InputDecoration(labelText: 'نوع الطرد (31)'),
                        items: pkgs
                            .map((p) => DropdownMenuItem<String>(
                                  value: p['code'].toString(),
                                  child: Text(
                                    '${p['code']} - ${p['name']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _pkgCode = v ?? 'CT'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _unitCode,
                        decoration:
                            const InputDecoration(labelText: 'الوحدة (41)'),
                        items: units
                            .map((u) => DropdownMenuItem<String>(
                                  value: u['code'].toString(),
                                  child: Text(
                                    '${u['code']} - ${u['name']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _unitCode = v ?? 'KG'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _procedureCode,
                  decoration:
                      const InputDecoration(labelText: 'الوضع الجمركي (حقل 37)'),
                  items: procs
                      .map((p) => DropdownMenuItem<String>(
                            value: p['code'].toString(),
                            child: Text(
                              '${p['code']} — ${p['name']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _procedureCode = v ?? '4000 000'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _agreementCode,
                  decoration:
                      const InputDecoration(labelText: 'الاتفاقية / الإعفاء (حقل 36)'),
                  items: agreements
                      .map((a) => DropdownMenuItem<String>(
                            value: a['code'].toString(),
                            child: Text(
                              '${a['code']} — ${a['name']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _agreementCode = v ?? 'ELS'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _dutyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'نسبة الرسم الجمركي (%)',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        isExpanded: true,
                        value: _tefMult,
                        decoration: const InputDecoration(
                            labelText: 'فئة صندوق المعلم TEF'),
                        items: const [
                          DropdownMenuItem(
                              value: 1.0,
                              child: Text('1× (عام / طبي / مكملات)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(
                              value: 2.0,
                              child: Text('2× (بسكويت / شوكولاتة)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(
                              value: 3.0,
                              child: Text('3× (مربى وفواكه محفوظة)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(
                              value: 4.0,
                              child: Text('4× (مشروبات غازية وطاقة)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                        ],
                        onChanged: (v) =>
                            setState(() => _tefMult = v ?? 1.0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Live Box 47 Breakdown Card
        Card(
          color: const Color(0xFF1B365D),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'حقل (47) احتساب الرسوم والضرائب لهذا الصنف',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _calcRowLight('القيمة الإحصائية (46)',
                    '${_numFmt.format(calc.statValue)} ريال'),
                _calcRowLight('الوعاء الضريبي (ST/VAT/PT)',
                    '${_intFmt.format(calc.taxBase)} ريال'),
                const Divider(color: Color(0xFF4A6FA5)),
                _calcRowLight(
                    '04 الرسم الجمركي (الفعلي ${calc.effectiveDutyPct.toStringAsFixed(1)}%)',
                    '${_intFmt.format(calc.duty04)} ريال'),
                _calcRowLight('ST ضريبة المبيعات (${_settings.stRate}%)',
                    '${_intFmt.format(calc.st)} ريال'),
                _calcRowLight(
                    'VAT القيمة المضافة (${calc.appliedVatPct.toStringAsFixed(1)}%)',
                    '${_intFmt.format(calc.vat)} ريال'),
                _calcRowLight('PT الأرباح التجارية (${_settings.ptRate}%)',
                    '${_intFmt.format(calc.pt)} ريال'),
                _calcRowLight('VF رسم 1% على القيمة',
                    '${_intFmt.format(calc.vf)} ريال'),
                _calcRowLight('TEF صندوق دعم المعلم (${_tefMult.toInt()}×)',
                    '${_intFmt.format(calc.tef)} ريال'),
                const Divider(color: Color(0xFFC9A227), thickness: 1.5),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'إجمالي الصنف المستحق',
                      style: TextStyle(
                          color: Color(0xFFFFE082),
                          fontSize: 16,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${_intFmt.format(calc.total)} ريال',
                      style: const TextStyle(
                          color: Color(0xFFFFE082),
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC9A227),
                          foregroundColor: const Color(0xFF1B365D),
                        ),
                        onPressed: _addLineToDeclaration,
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('إضافة للبيان',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: _copyReport,
                        icon: const Icon(Icons.share),
                        label: const Text('نسخ التقرير'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Multi-item declaration summary
        if (_declarationItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDeclarationSummaryCard(),
        ],
      ],
    );
  }

  Widget _calcRowLight(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildDeclarationSummaryCard() {
    double sumItems = 0, sumGross = 0, sumCif = 0;
    for (final l in _declarationItems) {
      sumItems += l.calc.total;
      sumGross += l.grossWeight;
      sumCif += l.cifUsd;
    }
    final genFees = double.tryParse(_generalFeesCtrl.text.trim()) ?? 0;
    final grand = sumItems + genFees;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'أصناف البيان المضافة (${_declarationItems.length})',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => _declarationItems.clear()),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('مسح الكل',
                      style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
            ...List.generate(_declarationItems.length, (i) {
              final l = _declarationItems[i];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${i + 1}. ${l.itemName}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                    'بند ${l.hsCode} | ${l.procedureCode} | ${l.agreementCode} | CIF \$${_numFmt.format(l.cifUsd)}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${_intFmt.format(l.calc.total)} ر.ي',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () =>
                          setState(() => _declarationItems.removeAt(i)),
                    ),
                  ],
                ),
              );
            }),
            const Divider(),
            TextField(
              controller: _generalFeesCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'الرسوم العامة على البيان (اختياري - ريال)',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Text(
              'إجمالي CIF: \$${_numFmt.format(sumCif)} | إجمالي الوزن: ${_numFmt.format(sumGross)} كجم',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 4),
            Text(
              'الإجمالي الكلي للبيان: ${_intFmt.format(grand)} ريال يمني',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B365D)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTariffDbTab() {
    final chapterKeys = _chaptersAr.keys.toList()..sort();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'ابحث بأي اسم صنف عربي أو إنجليزي أو رقم بند...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            _runSearch('');
                          },
                        )
                      : null,
                ),
                onChanged: _runSearch,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _selectedChapterFilter,
                decoration: const InputDecoration(labelText: 'تصفية حسب الفصل (01–97)'),
                items: [
                  const DropdownMenuItem(
                    value: 'ALL',
                    child: Text('جميع الفصول الـ 97 (7,376 بند)',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  ...chapterKeys.map((k) => DropdownMenuItem(
                        value: k,
                        child: Text(
                          'فصل $k — ${_chaptersAr[k]}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )),
                ],
                onChanged: (v) {
                  setState(() => _selectedChapterFilter = v ?? 'ALL');
                  _runSearch(_searchCtrl.text);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _filteredItems.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final it = _filteredItems[i];
              return ListTile(
                title: Text(
                  it.descAr.isNotEmpty ? it.descAr : it.descEn,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${it.formattedCode} | رسم: ${it.effectiveDefaultRate.toStringAsFixed(1)}%${it.localRate != null ? ' (محلي ذمار)' : ' (سقف WTO)'} | TEF ${it.tefMult.toInt()}×',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: FilledButton.tonal(
                  onPressed: () => _applyTariffItem(it),
                  child: const Text('احسب'),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCodesReferenceTab() {
    final box47 = _ruleList('box47_reference');
    final procs = _ruleList('procedures');
    final agreements = _ruleList('agreements');
    final offices = _ruleList('offices');
    final pkgs = _ruleList('packages');

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _refSection('رموز حقل (47) ومعادلات الاحتساب (صنعاء / ذمار)', box47,
            'code', 'name', 'formula'),
        _refSection('رموز الأوضاع الجمركية (حقل 37)', procs, 'code', 'name', null),
        _refSection(
            'رموز الاتفاقيات والإعفاءات (حقل 36)', agreements, 'code', 'name', null),
        _refSection('رموز الدوائر الجمركية', offices, 'code', 'name', null),
        _refSection('رموز أنواع الطرود (حقل 31)', pkgs, 'code', 'name', null),
      ],
    );
  }

  Widget _refSection(String title, List<Map<String, dynamic>> rows,
      String codeKey, String nameKey, String? extraKey) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B365D))),
            const Divider(),
            ...rows.map((r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEBF4FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          r[codeKey].toString(),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B365D)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r[nameKey].toString(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                            if (extraKey != null && r[extraKey] != null)
                              Text(
                                r[extraKey].toString(),
                                style: const TextStyle(
                                    fontSize: 12, color: Color(0xFF4A5568)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab() {
    final offices = _ruleList('offices');
    final declTypes = _ruleList('declaration_types');

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إعدادات أسعار الصرف ونسب آسيكودا (صنعاء / ذمار)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _settings.officeCode,
                  decoration: const InputDecoration(labelText: 'الدائرة الجمركية'),
                  items: offices
                      .map((o) => DropdownMenuItem<String>(
                            value: o['code'].toString(),
                            child: Text('${o['code']} - ${o['name']}',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _settings.officeCode = v ?? '1201'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _settings.declarationType,
                  decoration: const InputDecoration(labelText: 'نوع البيان (حقل 1)'),
                  items: declTypes
                      .map((d) => DropdownMenuItem<String>(
                            value: d['code'].toString(),
                            child: Text('${d['code']} - ${d['name']}',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _settings.declarationType = v ?? 'IM 4'),
                ),
                const SizedBox(height: 10),
                _numSettingField(
                  'سعر الدولار الجمركي (ريال)',
                  _settings.customsUsdRate,
                  (v) => setState(() => _settings.customsUsdRate = v),
                ),
                _numSettingField(
                  'معامل الوعاء الضريبي (ذمار 2026 = 2.139)',
                  _settings.taxBaseMultiplier,
                  (v) => setState(() => _settings.taxBaseMultiplier = v),
                ),
                _numSettingField(
                  'نسبة ضريبة المبيعات ST (%)',
                  _settings.stRate,
                  (v) => setState(() => _settings.stRate = v),
                ),
                _numSettingField(
                  'نسبة VAT بدون ELS (%)',
                  _settings.vatNoElsRate,
                  (v) => setState(() => _settings.vatNoElsRate = v),
                ),
                _numSettingField(
                  'نسبة الأرباح التجارية PT (%)',
                  _settings.ptRate,
                  (v) => setState(() => _settings.ptRate = v),
                ),
                _numSettingField(
                  'نسبة رسم VF (%)',
                  _settings.vfRate,
                  (v) => setState(() => _settings.vfRate = v),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _settings.customsUsdRate = 250.50;
                      _settings.taxBaseMultiplier = 2.139;
                      _settings.dutyInTaxBaseFactor = 1.5;
                      _settings.stRate = 5.0;
                      _settings.vatElsRate = 1.0;
                      _settings.vatNoElsRate = 5.0;
                      _settings.ptRate = 3.0;
                      _settings.vfRate = 1.0;
                      _settings.officeCode = '1201';
                      _settings.declarationType = 'IM 4';
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('تمت استعادة إعدادات ذمار 2026 الافتراضية')),
                    );
                  },
                  icon: const Icon(Icons.restore),
                  label: const Text('استعادة إعدادات ذمار 2026 الافتراضية'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _numSettingField(
      String label, double initial, ValueChanged<double> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        key: ValueKey('$label-$initial'),
        initialValue: initial.toString(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (s) {
          final v = double.tryParse(s.trim());
          if (v != null && v >= 0) onChanged(v);
        },
      ),
    );
  }
}
