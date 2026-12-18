import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YemenCustomsApp());
}

String normalizeSearch(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .trim();
}

class TariffItem {
  final String code;
  final String chapter;
  final String ar;
  final String en;
  final double dutyRate;
  final double wtoBound;
  final double stRate;
  final double vatElsRate;
  final int tefMult;
  final String searchBlob;

  TariffItem({
    required this.code,
    required this.chapter,
    required this.ar,
    required this.en,
    required this.dutyRate,
    required this.wtoBound,
    required this.stRate,
    required this.vatElsRate,
    required this.tefMult,
    required this.searchBlob,
  });

  factory TariffItem.fromJson(Map<String, dynamic> m, Map<String, String> chaptersAr) {
    final code = (m['c'] ?? '').toString();
    final ch = (m['ch'] ?? '').toString().padLeft(2, '0');
    final ar = (m['a'] ?? '').toString();
    final en = (m['e'] ?? '').toString();
    final chAr = chaptersAr[ch] ?? '';
    return TariffItem(
      code: code,
      chapter: ch,
      ar: ar,
      en: en,
      dutyRate: (m['r'] is num) ? (m['r'] as num).toDouble() : 5.0,
      wtoBound: (m['b'] is num) ? (m['b'] as num).toDouble() : 0.0,
      stRate: (m['st'] is num) ? (m['st'] as num).toDouble() : 5.0,
      vatElsRate: (m['v'] is num) ? (m['v'] as num).toDouble() : 1.0,
      tefMult: (m['tef'] is num) ? (m['tef'] as num).toInt() : 1,
      searchBlob: normalizeSearch('$code $ar $en $chAr'),
    );
  }
}

class CommercialProduct {
  final String barcode;
  final String ar;
  final String en;
  final String brandAr;
  final String brandEn;
  final String hsCode;
  final String origin;
  final String category;
  final String pkg;
  final String unit;
  final bool isCustom;
  final String searchBlob;

  CommercialProduct({
    required this.barcode,
    required this.ar,
    required this.en,
    required this.brandAr,
    required this.brandEn,
    required this.hsCode,
    required this.origin,
    required this.category,
    required this.pkg,
    required this.unit,
    this.isCustom = false,
  }) : searchBlob = normalizeSearch('$barcode $ar $en $brandAr $brandEn $hsCode $category $origin');

  factory CommercialProduct.fromJson(Map<String, dynamic> m, {bool isCustom = false}) {
    return CommercialProduct(
      barcode: (m['bc'] ?? '').toString(),
      ar: (m['ar'] ?? '').toString(),
      en: (m['en'] ?? '').toString(),
      brandAr: (m['brand_ar'] ?? '').toString(),
      brandEn: (m['brand_en'] ?? '').toString(),
      hsCode: (m['hs'] ?? '').toString(),
      origin: (m['origin'] ?? 'YE').toString(),
      category: (m['cat'] ?? 'منتجات عامة').toString(),
      pkg: (m['pkg'] ?? 'CT').toString(),
      unit: (m['unit'] ?? 'KG').toString(),
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'bc': barcode,
        'ar': ar,
        'en': en,
        'brand_ar': brandAr,
        'brand_en': brandEn,
        'hs': hsCode,
        'origin': origin,
        'cat': category,
        'pkg': pkg,
        'unit': unit,
      };
}

class Gs1Prefix {
  final int start;
  final int end;
  final String cc;
  final String ar;
  final String en;

  Gs1Prefix({
    required this.start,
    required this.end,
    required this.cc,
    required this.ar,
    required this.en,
  });

  factory Gs1Prefix.fromJson(Map<String, dynamic> m) => Gs1Prefix(
        start: (m['start'] as num).toInt(),
        end: (m['end'] as num).toInt(),
        cc: (m['cc'] ?? '').toString(),
        ar: (m['ar'] ?? '').toString(),
        en: (m['en'] ?? '').toString(),
      );
}

class ProcedureRule {
  final String code;
  final String name;
  final String en;
  final String mode;
  final String desc;

  ProcedureRule({
    required this.code,
    required this.name,
    required this.en,
    required this.mode,
    required this.desc,
  });

  factory ProcedureRule.fromJson(Map<String, dynamic> m) => ProcedureRule(
        code: (m['code'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        en: (m['en'] ?? '').toString(),
        mode: (m['mode'] ?? 'standard').toString(),
        desc: (m['desc'] ?? '').toString(),
      );
}

class AgreementRule {
  final String code;
  final String name;
  final double dutyMult;
  final double vatRate;
  final String desc;

  AgreementRule({
    required this.code,
    required this.name,
    required this.dutyMult,
    required this.vatRate,
    required this.desc,
  });

  factory AgreementRule.fromJson(Map<String, dynamic> m) => AgreementRule(
        code: (m['code'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        dutyMult: (m['duty_mult'] as num).toDouble(),
        vatRate: (m['vat_rate'] as num).toDouble(),
        desc: (m['desc'] ?? '').toString(),
      );
}

class CalcResult {
  final double cifUsd;
  final double statVal;
  final double taxBase;
  final double dutyRateNominal;
  final double dutyRateEffective;
  final double duty04;
  final double stRate;
  final double st;
  final double vatRate;
  final double vat;
  final double ptRate;
  final double pt;
  final double vfRate;
  final double vf;
  final int tefMult;
  final double tef;
  final double excRate;
  final double exc;
  final double lumpPerUnit;
  final double lumpTotal;
  final double payableTotal;
  final double guaranteeAmount;
  final String modeNote;

  CalcResult({
    required this.cifUsd,
    required this.statVal,
    required this.taxBase,
    required this.dutyRateNominal,
    required this.dutyRateEffective,
    required this.duty04,
    required this.stRate,
    required this.st,
    required this.vatRate,
    required this.vat,
    required this.ptRate,
    required this.pt,
    required this.vfRate,
    required this.vf,
    required this.tefMult,
    required this.tef,
    required this.excRate,
    required this.exc,
    required this.lumpPerUnit,
    required this.lumpTotal,
    required this.payableTotal,
    required this.guaranteeAmount,
    required this.modeNote,
  });
}

class DeclarationLine {
  final String nameAr;
  final String nameEn;
  final String brand;
  final String barcode;
  final String hsCode;
  final String origin;
  final String procedureCode;
  final String agreementCode;
  final double grossWeight;
  final double netWeight;
  final double qty;
  final String unit;
  final String pkg;
  final CalcResult calc;

  DeclarationLine({
    required this.nameAr,
    required this.nameEn,
    required this.brand,
    required this.barcode,
    required this.hsCode,
    required this.origin,
    required this.procedureCode,
    required this.agreementCode,
    required this.grossWeight,
    required this.netWeight,
    required this.qty,
    required this.unit,
    required this.pkg,
    required this.calc,
  });
}

class CustomsRepository {
  List<TariffItem> items = [];
  Map<String, TariffItem> byCode = {};
  Map<String, String> chaptersAr = {};
  List<CommercialProduct> commercialProducts = [];
  List<CommercialProduct> customProducts = [];
  List<Gs1Prefix> gs1Prefixes = [];
  List<ProcedureRule> procedures = [];
  List<AgreementRule> agreements = [];
  List<Map<String, String>> offices = [];
  List<Map<String, String>> declTypes = [];
  List<Map<String, String>> packages = [];
  List<Map<String, String>> units = [];
  Map<String, String> countries = {};
  List<Map<String, String>> box47Ref = [];

  double customsDollar = 250.50;
  double baseTaxCoeff = 2.139;
  double dutyTaxCoeff = 1.5;

  Future<void> loadAll() async {
    final tariffStr = await rootBundle.loadString('assets/tariff_db.json');
    final rulesStr = await rootBundle.loadString('assets/customs_rules.json');
    final catalogStr = await rootBundle.loadString('assets/commercial_products.json');

    final tariffJson = json.decode(tariffStr) as Map<String, dynamic>;
    final rulesJson = json.decode(rulesStr) as Map<String, dynamic>;
    final catalogJson = json.decode(catalogStr) as Map<String, dynamic>;

    chaptersAr = (tariffJson['chapters_ar'] as Map<String, dynamic>)
        .map((k, v) => MapEntry(k.toString(), v.toString()));

    final rawItems = tariffJson['items'] as List<dynamic>;
    items = rawItems
        .map((e) => TariffItem.fromJson(e as Map<String, dynamic>, chaptersAr))
        .toList();
    byCode = {for (final it in items) it.code: it};

    commercialProducts = (catalogJson['products'] as List<dynamic>)
        .map((e) => CommercialProduct.fromJson(e as Map<String, dynamic>))
        .toList();
    gs1Prefixes = (catalogJson['gs1_prefixes'] as List<dynamic>)
        .map((e) => Gs1Prefix.fromJson(e as Map<String, dynamic>))
        .toList();

    procedures = (rulesJson['procedures'] as List<dynamic>)
        .map((e) => ProcedureRule.fromJson(e as Map<String, dynamic>))
        .toList();
    agreements = (rulesJson['agreements'] as List<dynamic>)
        .map((e) => AgreementRule.fromJson(e as Map<String, dynamic>))
        .toList();
    offices = (rulesJson['offices'] as List<dynamic>)
        .map((e) => Map<String, String>.from((e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
        .toList();
    declTypes = (rulesJson['declaration_types'] as List<dynamic>)
        .map((e) => Map<String, String>.from((e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
        .toList();
    packages = (rulesJson['packages'] as List<dynamic>)
        .map((e) => Map<String, String>.from((e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
        .toList();
    units = (rulesJson['units'] as List<dynamic>)
        .map((e) => Map<String, String>.from((e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
        .toList();
    countries = (rulesJson['countries'] as Map<String, dynamic>)
        .map((k, v) => MapEntry(k.toString(), v.toString()));
    box47Ref = (rulesJson['box47_reference'] as List<dynamic>)
        .map((e) => Map<String, String>.from((e as Map).map((k, v) => MapEntry(k.toString(), v.toString()))))
        .toList();

    final prefs = await SharedPreferences.getInstance();
    customsDollar = prefs.getDouble('customs_dollar') ?? 250.50;
    baseTaxCoeff = prefs.getDouble('base_tax_coeff') ?? 2.139;
    dutyTaxCoeff = prefs.getDouble('duty_tax_coeff') ?? 1.5;

    final savedCustom = prefs.getString('custom_products_v2');
    if (savedCustom != null && savedCustom.isNotEmpty) {
      final decoded = json.decode(savedCustom) as List<dynamic>;
      customProducts = decoded
          .map((e) => CommercialProduct.fromJson(e as Map<String, dynamic>, isCustom: true))
          .toList();
    }
  }

  Future<void> saveSettings(double dollar, double baseCoeff, double dutyCoeff) async {
    customsDollar = dollar;
    baseTaxCoeff = baseCoeff;
    dutyTaxCoeff = dutyCoeff;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('customs_dollar', dollar);
    await prefs.setDouble('base_tax_coeff', baseCoeff);
    await prefs.setDouble('duty_tax_coeff', dutyCoeff);
  }

  Future<void> addCustomProduct(CommercialProduct p) async {
    customProducts.insert(0, p);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'custom_products_v2',
      json.encode(customProducts.map((e) => e.toJson()).toList()),
    );
  }

  TariffItem? findTariffByCode(String hs) {
    final clean = hs.replaceAll(RegExp(r'[^0-9]'), '');
    if (byCode.containsKey(clean)) return byCode[clean];
    if (clean.length >= 6) {
      for (final it in items) {
        if (it.code.startsWith(clean.substring(0, 6))) return it;
      }
    }
    if (clean.length >= 4) {
      for (final it in items) {
        if (it.code.startsWith(clean.substring(0, 4))) return it;
      }
    }
    return null;
  }

  Gs1Prefix? decodeBarcodeCountry(String barcode) {
    final clean = barcode.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length < 3) return null;
    final p3 = int.tryParse(clean.substring(0, 3));
    if (p3 == null) return null;
    for (final g in gs1Prefixes) {
      if (p3 >= g.start && p3 <= g.end) return g;
    }
    return null;
  }

  List<CommercialProduct> get allCommercialProducts => [...customProducts, ...commercialProducts];

  CalcResult calculate({
    required double cifUsd,
    required double qty,
    required ProcedureRule procedure,
    required AgreementRule agreement,
    required double dutyRatePct,
    required double stRatePct,
    required double vatElsOverridePct,
    required double ptRatePct,
    required double vfRatePct,
    required int tefMult,
    required double excRatePct,
    required double lumpPerUnitYer,
  }) {
    final statVal = double.parse((cifUsd * customsDollar).toStringAsFixed(2));

    // Helper for full standard calculation (also used for guarantee calculation in suspended regimes)
    double calcDutyMult = agreement.dutyMult;
    double calcVatPct = agreement.code == 'ELS' ? vatElsOverridePct : agreement.vatRate;
    if (procedure.mode == 'no_els') {
      calcDutyMult = 1.0;
      calcVatPct = 5.0;
    }
    if (stRatePct == 0 && procedure.mode != 'no_els') {
      calcVatPct = 0.0;
    }

    final effDutyPct = dutyRatePct * calcDutyMult;
    final full04 = (statVal * (effDutyPct / 100.0)).roundToDouble();
    final fullTaxBase = (statVal * (baseTaxCoeff + dutyTaxCoeff * (effDutyPct / 100.0))).roundToDouble();
    final fullSt = (fullTaxBase * (stRatePct / 100.0)).roundToDouble();
    final fullVat = (fullTaxBase * (calcVatPct / 100.0)).roundToDouble();
    final fullPt = (fullTaxBase * (ptRatePct / 100.0)).roundToDouble();
    final fullVf = (statVal * (vfRatePct / 100.0)).roundToDouble();
    final fullTef = (fullVf * tefMult).roundToDouble();
    final fullExc = (statVal * (excRatePct / 100.0)).roundToDouble();
    final fullLump = (qty * lumpPerUnitYer).roundToDouble();
    final fullTotal = full04 + fullSt + fullVat + fullPt + fullVf + fullTef + fullExc + fullLump;

    switch (procedure.mode) {
      case 'inv_inputs_519':
        // Investment Law Production Inputs (4000 519): 50% duty exemption on 04, while ST (5%), VAT (1% ELS / 5%), PT (3%), VF (1%), TEF still apply!
        final i519DutyPct = dutyRatePct * 0.5 * (agreement.code == 'ELS' ? 0.5 : 1.0);
        final i519_04 = (statVal * (i519DutyPct / 100.0)).roundToDouble();
        final i519TaxBase = (statVal * (baseTaxCoeff + dutyTaxCoeff * (i519DutyPct / 100.0))).roundToDouble();
        final i519VatPct = agreement.code == 'ELS' ? vatElsOverridePct : 5.0;
        final i519St = (i519TaxBase * (stRatePct / 100.0)).roundToDouble();
        final i519Vat = (i519TaxBase * (i519VatPct / 100.0)).roundToDouble();
        final i519Pt = (i519TaxBase * (ptRatePct / 100.0)).roundToDouble();
        final i519Vf = (statVal * (vfRatePct / 100.0)).roundToDouble();
        final i519Tef = (i519Vf * tefMult).roundToDouble();
        final i519Total = i519_04 + i519St + i519Vat + i519Pt + i519Vf + i519Tef + fullExc + fullLump;
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: i519TaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: i519DutyPct,
          duty04: i519_04,
          stRate: stRatePct,
          st: i519St,
          vatRate: i519VatPct,
          vat: i519Vat,
          ptRate: ptRatePct,
          pt: i519Pt,
          vfRate: vfRatePct,
          vf: i519Vf,
          tefMult: tefMult,
          tef: i519Tef,
          excRate: excRatePct,
          exc: fullExc,
          lumpPerUnit: lumpPerUnitYer,
          lumpTotal: fullLump,
          payableTotal: i519Total,
          guaranteeAmount: 0,
          modeNote: 'الوضع 4000 519 (مدخلات إنتاج استثمارية): إعفاء 50% من الرسم الجمركي 04، مع استيفاء ST وVAT وPT تحت الحساب + VF وTEF.',
        );

      case 'inv_fixed_518':
        // Investment Law Fixed Assets (4000 518): 0% duty (04=0), 0% PT (Decree 273/2021), ST 5% + VAT + VF 1% + TEF
        final i518TaxBase = (statVal * baseTaxCoeff).roundToDouble();
        final i518VatPct = agreement.code == 'ELS' ? vatElsOverridePct : 5.0;
        final i518St = (i518TaxBase * (stRatePct / 100.0)).roundToDouble();
        final i518Vat = (i518TaxBase * (i518VatPct / 100.0)).roundToDouble();
        final i518Vf = (statVal * (vfRatePct / 100.0)).roundToDouble();
        final i518Tef = (i518Vf * tefMult).roundToDouble();
        final i518Total = i518St + i518Vat + i518Vf + i518Tef;
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: i518TaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: 0,
          duty04: 0,
          stRate: stRatePct,
          st: i518St,
          vatRate: i518VatPct,
          vat: i518Vat,
          ptRate: 0,
          pt: 0,
          vfRate: vfRatePct,
          vf: i518Vf,
          tefMult: tefMult,
          tef: i518Tef,
          excRate: 0,
          exc: 0,
          lumpPerUnit: 0,
          lumpTotal: 0,
          payableTotal: i518Total,
          guaranteeAmount: 0,
          modeNote: 'الوضع 4000 518 (موجودات ثابتة وآلات استثمارية): 0% جمرك + 0% أرباح (قرار 273/2021) + استيفاء ST وVAT وVF وTEF.',
        );

      case 'inv_law3_2025':
        // Investment Law No.3 of 2025 full duty/tax exemption + service fees (VF 1% + TEF)
        final l3Vf = (statVal * (vfRatePct / 100.0)).roundToDouble();
        final l3Tef = l3Vf;
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: 0,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: 0,
          duty04: 0,
          stRate: 0,
          st: 0,
          vatRate: 0,
          vat: 0,
          ptRate: 0,
          pt: 0,
          vfRate: vfRatePct,
          vf: l3Vf,
          tefMult: 1,
          tef: l3Tef,
          excRate: 0,
          exc: 0,
          lumpPerUnit: 0,
          lumpTotal: 0,
          payableTotal: l3Vf + l3Tef,
          guaranteeAmount: 0,
          modeNote: 'قانون الاستثمار رقم 3 لعام 2025: إعفاء 100% من الجمارك والضرائب، مع استيفاء رسوم الخدمات/القيمة (VF 1% + TEF) ما لم يُعفَ بالقرار.',
        );

      case 'exempt_all':
      case 'export_zero':
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: 0,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: 0,
          duty04: 0,
          stRate: 0,
          st: 0,
          vatRate: 0,
          vat: 0,
          ptRate: 0,
          pt: 0,
          vfRate: 0,
          vf: 0,
          tefMult: 0,
          tef: 0,
          excRate: 0,
          exc: 0,
          lumpPerUnit: 0,
          lumpTotal: 0,
          payableTotal: 0,
          guaranteeAmount: 0,
          modeNote: procedure.mode == 'export_zero'
              ? 'تصدير / إعادة تصدير: معفى بالكامل (0 ريال) من رسوم الاستيراد.'
              : 'إعفاء كامل بموجب الوضع ${procedure.code}: جميع رسوم الحقل 47 = 0 ريال.',
        );

      case 'industrial_input':
        // Reduced industrial duty (cap at 2.5% unless user set 0%), ST=0%, VAT=0%, PT=1%, VF=1%, TEF=1x
        final indDutyPct = dutyRatePct > 2.5 ? 2.5 : dutyRatePct;
        final ind04 = (statVal * (indDutyPct / 100.0)).roundToDouble();
        final indTaxBase = (statVal * (baseTaxCoeff + dutyTaxCoeff * (indDutyPct / 100.0))).roundToDouble();
        final indPtRate = ptRatePct > 1.0 ? 1.0 : ptRatePct;
        final indPt = (indTaxBase * (indPtRate / 100.0)).roundToDouble();
        final indVf = (statVal * (vfRatePct / 100.0)).roundToDouble();
        final indTef = indVf;
        final indTotal = ind04 + indPt + indVf + indTef;
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: indTaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: indDutyPct,
          duty04: ind04,
          stRate: 0,
          st: 0,
          vatRate: 0,
          vat: 0,
          ptRate: indPtRate,
          pt: indPt,
          vfRate: vfRatePct,
          vf: indVf,
          tefMult: 1,
          tef: indTef,
          excRate: 0,
          exc: 0,
          lumpPerUnit: 0,
          lumpTotal: 0,
          payableTotal: indTotal,
          guaranteeAmount: 0,
          modeNote: 'مدخلات صناعية (4000 430): رسم مخفض (${indDutyPct.toStringAsFixed(1)}%) + إعفاء المبيعات والقيمة المضافة + أرباح ${indPtRate.toStringAsFixed(0)}%.',
        );

      case 'govt_exempt':
        final gVf = (statVal * (vfRatePct / 100.0)).roundToDouble();
        final gTef = gVf;
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: 0,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: 0,
          duty04: 0,
          stRate: 0,
          st: 0,
          vatRate: 0,
          vat: 0,
          ptRate: 0,
          pt: 0,
          vfRate: vfRatePct,
          vf: gVf,
          tefMult: 1,
          tef: gTef,
          excRate: 0,
          exc: 0,
          lumpPerUnit: 0,
          lumpTotal: 0,
          payableTotal: gVf + gTef,
          guaranteeAmount: 0,
          modeNote: 'إعفاء حكومي (4000 401): إعفاء الجمارك والمبيعات والأرباح، مع احتساب رسم القيمة (VF) والمعلم (TEF) ما لم يُعفَ بالقرار.',
        );

      case 'suspended_guarantee':
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: fullTaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: effDutyPct,
          duty04: full04,
          stRate: stRatePct,
          st: fullSt,
          vatRate: calcVatPct,
          vat: fullVat,
          ptRate: ptRatePct,
          pt: fullPt,
          vfRate: vfRatePct,
          vf: fullVf,
          tefMult: tefMult,
          tef: fullTef,
          excRate: excRatePct,
          exc: fullExc,
          lumpPerUnit: lumpPerUnitYer,
          lumpTotal: fullLump,
          payableTotal: 0,
          guaranteeAmount: fullTotal,
          modeNote: 'وضع معلّق للرسوم (${procedure.code}): الواجب دفعه نهائياً الآن = 0 ريال، ومبلغ الكفالة/الضمان المطلوب = ${NumberFormat('#,##0').format(fullTotal)} ريال.',
        );

      case 'transit_guarantee':
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: fullTaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: effDutyPct,
          duty04: full04,
          stRate: stRatePct,
          st: fullSt,
          vatRate: calcVatPct,
          vat: fullVat,
          ptRate: ptRatePct,
          pt: fullPt,
          vfRate: vfRatePct,
          vf: fullVf,
          tefMult: tefMult,
          tef: fullTef,
          excRate: excRatePct,
          exc: fullExc,
          lumpPerUnit: lumpPerUnitYer,
          lumpTotal: fullLump,
          payableTotal: fullVf,
          guaranteeAmount: fullTotal,
          modeNote: 'وضع عبور/ترانزيت (8000 000): يُدفع رسم الرقابة/القيمة (VF) فقط، وتُقدم كفالة عبور بقيمة كامل الرسوم المعلّقة.',
        );

      case 'repair_value_added':
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: fullTaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: effDutyPct,
          duty04: full04,
          stRate: stRatePct,
          st: fullSt,
          vatRate: calcVatPct,
          vat: fullVat,
          ptRate: ptRatePct,
          pt: fullPt,
          vfRate: vfRatePct,
          vf: fullVf,
          tefMult: tefMult,
          tef: fullTef,
          excRate: excRatePct,
          exc: fullExc,
          lumpPerUnit: lumpPerUnitYer,
          lumpTotal: fullLump,
          payableTotal: fullTotal,
          guaranteeAmount: 0,
          modeNote: 'إعادة استيراد بعد الإصلاح (6121 000): تأكد من إدخال قيمة الإصلاح/القيمة المضافة فقط في خانة القيمة CIF.',
        );

      default:
        // standard / no_els
        if (agreement.code == 'INV') {
          return CalcResult(
            cifUsd: cifUsd,
            statVal: statVal,
            taxBase: 0,
            dutyRateNominal: dutyRatePct,
            dutyRateEffective: 0,
            duty04: 0,
            stRate: 0,
            st: 0,
            vatRate: 0,
            vat: 0,
            ptRate: 0,
            pt: 0,
            vfRate: 0,
            vf: 0,
            tefMult: 0,
            tef: 0,
            excRate: 0,
            exc: 0,
            lumpPerUnit: 0,
            lumpTotal: 0,
            payableTotal: 0,
            guaranteeAmount: 0,
            modeNote: 'اتفاقية قرار استثماري (INV): إعفاء كامل (0 ريال) لجميع رسوم الحقل 47.',
          );
        }
        return CalcResult(
          cifUsd: cifUsd,
          statVal: statVal,
          taxBase: fullTaxBase,
          dutyRateNominal: dutyRatePct,
          dutyRateEffective: effDutyPct,
          duty04: full04,
          stRate: stRatePct,
          st: fullSt,
          vatRate: calcVatPct,
          vat: fullVat,
          ptRate: ptRatePct,
          pt: fullPt,
          vfRate: vfRatePct,
          vf: fullVf,
          tefMult: tefMult,
          tef: fullTef,
          excRate: excRatePct,
          exc: fullExc,
          lumpPerUnit: lumpPerUnitYer,
          lumpTotal: fullLump,
          payableTotal: fullTotal,
          guaranteeAmount: 0,
          modeNote: procedure.mode == 'no_els'
              ? 'وضع 4000 446: رسم جمركي 100% بدون تخفيض + VAT 5%.'
              : 'احتساب قياسي (صنعاء / ذمار 2026) — اتفاقية ${agreement.code}.',
        );
    }
  }
}

class YemenCustomsApp extends StatelessWidget {
  const YemenCustomsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'حاسبة جمارك صنعاء 2026',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'YE'),
      supportedLocales: const [Locale('ar', 'YE'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0D5C63),
        scaffoldBackgroundColor: const Color(0xFFF4F6F8),
        cardTheme: CardTheme(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final CustomsRepository repo = CustomsRepository();
  bool loading = true;
  int tabIndex = 0;

  // Shared calculator selection triggered from DB tab
  TariffItem? pendingTariff;
  CommercialProduct? pendingProduct;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await repo.loadAll();
    if (mounted) setState(() => loading = false);
  }

  void _selectForCalculator({TariffItem? tariff, CommercialProduct? product}) {
    setState(() {
      pendingTariff = tariff;
      pendingProduct = product;
      tabIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('جاري تحميل قاعدة البيانات الكاملة (12,014 منتجاً وبنداً + الشركات والباركود)...'),
              ],
            ),
          ),
        ),
      );
    }

    final pages = [
      CalculatorTab(
        repo: repo,
        pendingTariff: pendingTariff,
        pendingProduct: pendingProduct,
        onConsumedPending: () {
          pendingTariff = null;
          pendingProduct = null;
        },
      ),
      DatabaseTab(
        repo: repo,
        onPickTariff: (t) => _selectForCalculator(tariff: t),
        onPickProduct: (p) => _selectForCalculator(
          product: p,
          tariff: repo.findTariffByCode(p.hsCode),
        ),
      ),
      RulesGuideTab(repo: repo),
      SettingsTab(
        repo: repo,
        onSaved: () => setState(() {}),
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('جمارك صنعاء 2026 • الشامل'),
          backgroundColor: const Color(0xFF0D5C63),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        body: IndexedStack(index: tabIndex, children: pages),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tabIndex,
          onDestinationSelected: (i) => setState(() => tabIndex = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'الحاسبة'),
            NavigationDestination(icon: Icon(Icons.qr_code_scanner), selectedIcon: Icon(Icons.inventory_2), label: 'الأصناف والباركود'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'الأوضاع والرموز'),
            NavigationDestination(icon: Icon(Icons.tune_outlined), selectedIcon: Icon(Icons.tune), label: 'الإعدادات'),
          ],
        ),
      ),
    );
  }
}

class CalculatorTab extends StatefulWidget {
  final CustomsRepository repo;
  final TariffItem? pendingTariff;
  final CommercialProduct? pendingProduct;
  final VoidCallback onConsumedPending;

  const CalculatorTab({
    super.key,
    required this.repo,
    required this.pendingTariff,
    required this.pendingProduct,
    required this.onConsumedPending,
  });

  @override
  State<CalculatorTab> createState() => _CalculatorTabState();
}

class _CalculatorTabState extends State<CalculatorTab> {
  final fmtNum = NumberFormat('#,##0.00');
  final fmtInt = NumberFormat('#,##0');

  final searchCtrl = TextEditingController();
  final barcodeCtrl = TextEditingController();
  final brandCtrl = TextEditingController();
  final cifCtrl = TextEditingController(text: '1000');
  final grossCtrl = TextEditingController(text: '100');
  final netCtrl = TextEditingController(text: '95');
  final qtyCtrl = TextEditingController(text: '10');

  // Editable rate controllers (for full flexibility on special circulars)
  final dutyRateCtrl = TextEditingController(text: '15');
  final stRateCtrl = TextEditingController(text: '5');
  final vatElsCtrl = TextEditingController(text: '1');
  final ptRateCtrl = TextEditingController(text: '3');
  final vfRateCtrl = TextEditingController(text: '1');
  final excRateCtrl = TextEditingController(text: '0');
  final lumpPerUnitCtrl = TextEditingController(text: '0');
  int selectedTefMult = 2;

  // General declaration fees (الرسوم العامة على البيان)
  final genAsyCtrl = TextEditingController(text: '0');
  final genYsmoCtrl = TextEditingController(text: '0');
  final genHealthCtrl = TextEditingController(text: '0');
  final genOtherCtrl = TextEditingController(text: '0');

  late TariffItem selectedTariff;
  String selectedOffice = '1201';
  String selectedDeclType = 'IM 4';
  late ProcedureRule selectedProcedure;
  late AgreementRule selectedAgreement;
  String selectedPkg = 'CT';
  String selectedUnit = 'KG';
  String selectedOrigin = 'EG';
  String gs1DetectedText = '';

  List<dynamic> quickMatches = [];
  final List<DeclarationLine> lines = [];

  @override
  void initState() {
    super.initState();
    selectedTariff = widget.repo.findTariffByCode('19053100') ?? widget.repo.items.first;
    selectedProcedure = widget.repo.procedures.first;
    selectedAgreement = widget.repo.agreements.first;
    _applyTariffToControllers(selectedTariff);
  }

  @override
  void didUpdateWidget(covariant CalculatorTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pendingTariff != null || widget.pendingProduct != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          if (widget.pendingProduct != null) {
            final p = widget.pendingProduct!;
            searchCtrl.text = '${p.ar} (${p.en})';
            barcodeCtrl.text = p.barcode;
            brandCtrl.text = '${p.brandAr} / ${p.brandEn}';
            selectedOrigin = widget.repo.countries.containsKey(p.origin) ? p.origin : 'CN';
            selectedPkg = p.pkg;
            selectedUnit = p.unit;
            _checkBarcode(p.barcode);
          }
          if (widget.pendingTariff != null) {
            selectedTariff = widget.pendingTariff!;
            if (widget.pendingProduct == null) {
              searchCtrl.text = selectedTariff.ar;
            }
            _applyTariffToControllers(selectedTariff);
          }
          quickMatches = [];
        });
        widget.onConsumedPending();
      });
    }
  }

  void _applyTariffToControllers(TariffItem t) {
    dutyRateCtrl.text = t.dutyRate.toStringAsFixed(t.dutyRate % 1 == 0 ? 0 : 1);
    stRateCtrl.text = t.stRate.toStringAsFixed(0);
    vatElsCtrl.text = t.vatElsRate.toStringAsFixed(0);
    ptRateCtrl.text = '3';
    vfRateCtrl.text = '1';
    selectedTefMult = t.tefMult;
  }

  void _checkBarcode(String val) {
    final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.length < 3) {
      gs1DetectedText = '';
      return;
    }
    // 1. Exact or prefix match in commercial products
    for (final p in widget.repo.allCommercialProducts) {
      if (p.barcode.isNotEmpty && p.barcode == clean) {
        brandCtrl.text = '${p.brandAr} / ${p.brandEn}';
        searchCtrl.text = '${p.ar} (${p.en})';
        if (widget.repo.countries.containsKey(p.origin)) selectedOrigin = p.origin;
        selectedPkg = p.pkg;
        selectedUnit = p.unit;
        final t = widget.repo.findTariffByCode(p.hsCode);
        if (t != null) {
          selectedTariff = t;
          _applyTariffToControllers(t);
        }
        gs1DetectedText = 'تم التعرف على المنتج: ${p.ar} • شركة: ${p.brandAr}';
        return;
      }
    }
    // 2. GS1 Country decode
    final g = widget.repo.decodeBarcodeCountry(clean);
    if (g != null) {
      if (widget.repo.countries.containsKey(g.cc)) selectedOrigin = g.cc;
      gs1DetectedText = 'بادئة باركود GS1: ${g.ar} (${g.en}) [${g.cc}]';
    } else {
      gs1DetectedText = 'باركود مسجل ($clean)';
    }
  }

  void _runQuickSearch(String query) {
    final q = normalizeSearch(query);
    if (q.length < 2) {
      setState(() => quickMatches = []);
      return;
    }
    final tokens = q.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    final List<dynamic> found = [];

    // 1. Search commercial products (Arabic + English + Brand + Barcode)
    for (final p in widget.repo.allCommercialProducts) {
      if (tokens.every((tok) => p.searchBlob.contains(tok))) {
        found.add(p);
        if (found.length >= 6) break;
      }
    }
    // 2. Search all 7,376 HS2022 tariff items (Arabic + English + HS code)
    for (final t in widget.repo.items) {
      if (tokens.every((tok) => t.searchBlob.contains(tok))) {
        found.add(t);
        if (found.length >= 16) break;
      }
    }
    setState(() => quickMatches = found);
  }

  CalcResult _computeCurrent() {
    return widget.repo.calculate(
      cifUsd: double.tryParse(cifCtrl.text.replaceAll(',', '')) ?? 0,
      qty: double.tryParse(qtyCtrl.text.replaceAll(',', '')) ?? 0,
      procedure: selectedProcedure,
      agreement: selectedAgreement,
      dutyRatePct: double.tryParse(dutyRateCtrl.text) ?? selectedTariff.dutyRate,
      stRatePct: double.tryParse(stRateCtrl.text) ?? selectedTariff.stRate,
      vatElsOverridePct: double.tryParse(vatElsCtrl.text) ?? selectedTariff.vatElsRate,
      ptRatePct: double.tryParse(ptRateCtrl.text) ?? 3.0,
      vfRatePct: double.tryParse(vfRateCtrl.text) ?? 1.0,
      tefMult: selectedTefMult,
      excRatePct: double.tryParse(excRateCtrl.text) ?? 0.0,
      lumpPerUnitYer: double.tryParse(lumpPerUnitCtrl.text) ?? 0.0,
    );
  }

  double get generalFeesTotal {
    final a = double.tryParse(genAsyCtrl.text) ?? 0;
    final y = double.tryParse(genYsmoCtrl.text) ?? 0;
    final h = double.tryParse(genHealthCtrl.text) ?? 0;
    final o = double.tryParse(genOtherCtrl.text) ?? 0;
    return a + y + h + o;
  }

  void _addLineToDeclaration(CalcResult calc) {
    setState(() {
      lines.add(DeclarationLine(
        nameAr: searchCtrl.text.trim().isEmpty ? selectedTariff.ar : searchCtrl.text.trim(),
        nameEn: selectedTariff.en,
        brand: brandCtrl.text.trim(),
        barcode: barcodeCtrl.text.trim(),
        hsCode: selectedTariff.code,
        origin: selectedOrigin,
        procedureCode: selectedProcedure.code,
        agreementCode: selectedAgreement.code,
        grossWeight: double.tryParse(grossCtrl.text) ?? 0,
        netWeight: double.tryParse(netCtrl.text) ?? 0,
        qty: double.tryParse(qtyCtrl.text) ?? 0,
        unit: selectedUnit,
        pkg: selectedPkg,
        calc: calc,
      ));
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تمت إضافة البند ${selectedTariff.code} إلى البيان (إجمالي البنود: ${lines.length})')),
    );
  }

  void _copyReport(CalcResult currentCalc) {
    final sb = StringBuffer();
    final officeName = widget.repo.offices.firstWhere(
      (o) => o['code'] == selectedOffice,
      orElse: () => {'name': selectedOffice},
    )['name'];

    sb.writeln('📋 *تقرير احتساب بيان جمركي - صنعاء / ذمار 2026*');
    sb.writeln('الدائرة: $selectedOffice - $officeName');
    sb.writeln('نوع البيان: $selectedDeclType | الدولار الجمركي: ${widget.repo.customsDollar} ريال');
    sb.writeln('════════════════════');

    final listToPrint = lines.isNotEmpty
        ? lines
        : [
            DeclarationLine(
              nameAr: searchCtrl.text.trim().isEmpty ? selectedTariff.ar : searchCtrl.text.trim(),
              nameEn: selectedTariff.en,
              brand: brandCtrl.text.trim(),
              barcode: barcodeCtrl.text.trim(),
              hsCode: selectedTariff.code,
              origin: selectedOrigin,
              procedureCode: selectedProcedure.code,
              agreementCode: selectedAgreement.code,
              grossWeight: double.tryParse(grossCtrl.text) ?? 0,
              netWeight: double.tryParse(netCtrl.text) ?? 0,
              qty: double.tryParse(qtyCtrl.text) ?? 0,
              unit: selectedUnit,
              pkg: selectedPkg,
              calc: currentCalc,
            )
          ];

    double sumPayable = 0;
    double sumGuarantee = 0;
    double sumCif = 0;

    for (int i = 0; i < listToPrint.length; i++) {
      final ln = listToPrint[i];
      final c = ln.calc;
      sumPayable += c.payableTotal;
      sumGuarantee += c.guaranteeAmount;
      sumCif += c.cifUsd;
      sb.writeln('*بند #${i + 1}:* ${ln.nameAr}');
      if (ln.brand.isNotEmpty) sb.writeln('الشركة/العلامة: ${ln.brand}');
      if (ln.barcode.isNotEmpty) sb.writeln('الباركود: ${ln.barcode}');
      sb.writeln('البند HS: ${ln.hsCode} | المنشأ: ${ln.origin} | الوضع: ${ln.procedureCode} | الاتفاقية: ${ln.agreementCode}');
      sb.writeln('الكمية: ${ln.qty} ${ln.pkg} | القائم: ${ln.grossWeight} كجم | الصافي: ${ln.netWeight} ${ln.unit}');
      sb.writeln('قيمة CIF: \$${fmtNum.format(c.cifUsd)} | القيمة الإحصائية: ${fmtNum.format(c.statVal)} ر.ي');
      sb.writeln('• جمارك (04 - ${c.dutyRateEffective.toStringAsFixed(1)}%): ${fmtInt.format(c.duty04)} ر.ي');
      sb.writeln('• مبيعات (ST - ${c.stRate.toStringAsFixed(0)}%): ${fmtInt.format(c.st)} ر.ي');
      sb.writeln('• قيمة مضافة (VAT - ${c.vatRate.toStringAsFixed(0)}%): ${fmtInt.format(c.vat)} ر.ي');
      sb.writeln('• أرباح (PT - ${c.ptRate.toStringAsFixed(0)}%): ${fmtInt.format(c.pt)} ر.ي');
      sb.writeln('• رسم قيمة (VF - ${c.vfRate.toStringAsFixed(0)}%): ${fmtInt.format(c.vf)} ر.ي');
      sb.writeln('• دعم المعلم (TEF ${c.tefMult}×): ${fmtInt.format(c.tef)} ر.ي');
      if (c.exc > 0) sb.writeln('• رسم استهلاك (EXC): ${fmtInt.format(c.exc)} ر.ي');
      if (c.lumpTotal > 0) sb.writeln('• ضريبة مقطوعة (LUMP): ${fmtInt.format(c.lumpTotal)} ر.ي');
      sb.writeln('=> واجب الدفع للصنف: ${fmtInt.format(c.payableTotal)} ريال');
      if (c.guaranteeAmount > 0) {
        sb.writeln('=> كفالة/ضمان معلّق: ${fmtInt.format(c.guaranteeAmount)} ريال');
      }
      sb.writeln('────────────────────');
    }

    final gen = generalFeesTotal;
    sb.writeln('إجمالي الفاتورة CIF: \$${fmtNum.format(sumCif)}');
    sb.writeln('إجمالي رسوم الأصناف: ${fmtInt.format(sumPayable)} ريال');
    if (gen > 0) sb.writeln('الرسوم العامة على البيان: ${fmtInt.format(gen)} ريال');
    sb.writeln('✅ *مجموع الرسوم الواجب سدادها:* ${fmtInt.format(sumPayable + gen)} ريال يمني');
    if (sumGuarantee > 0) {
      sb.writeln('🛡️ *إجمالي الكفالة/الأمانة المعلّقة:* ${fmtInt.format(sumGuarantee)} ريال يمني');
    }

    Clipboard.setData(ClipboardData(text: sb.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ تقرير البيان الجمركي الكامل (جاهز للواتساب والطباعة)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final calc = _computeCurrent();
    final itemsPayableSum = lines.fold<double>(0, (s, e) => s + e.calc.payableTotal);
    final itemsGuaranteeSum = lines.fold<double>(0, (s, e) => s + e.calc.guaranteeAmount);
    final grandPayable = (lines.isNotEmpty ? itemsPayableSum : calc.payableTotal) + generalFeesTotal;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // 1. Smart Search (Arabic / English / Company / Barcode / HS)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('1) الصنف، الشركة، أو الباركود (عربي / إنجليزي)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                TextField(
                  controller: searchCtrl,
                  onChanged: _runQuickSearch,
                  decoration: InputDecoration(
                    labelText: 'ابحث باسم المنتج (عربي/إنجليزي)، الشركة، البند HS، أو الباركود',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() {
                              searchCtrl.clear();
                              quickMatches = [];
                            }),
                          )
                        : null,
                  ),
                ),
                if (quickMatches.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 240),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FBFD),
                      border: Border.all(color: Colors.teal.shade200),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: quickMatches.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, idx) {
                        final item = quickMatches[idx];
                        if (item is CommercialProduct) {
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.qr_code_2, color: Colors.teal),
                            title: Text('${item.ar} • ${item.brandAr}', maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${item.en} | HS: ${item.hsCode} | BC: ${item.barcode}', maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () {
                              setState(() {
                                searchCtrl.text = '${item.ar} (${item.en})';
                                brandCtrl.text = '${item.brandAr} / ${item.brandEn}';
                                barcodeCtrl.text = item.barcode;
                                if (widget.repo.countries.containsKey(item.origin)) selectedOrigin = item.origin;
                                selectedPkg = item.pkg;
                                selectedUnit = item.unit;
                                final t = widget.repo.findTariffByCode(item.hsCode);
                                if (t != null) {
                                  selectedTariff = t;
                                  _applyTariffToControllers(t);
                                }
                                _checkBarcode(item.barcode);
                                quickMatches = [];
                              });
                            },
                          );
                        } else {
                          final t = item as TariffItem;
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.category_outlined, color: Colors.indigo),
                            title: Text('${t.code} — ${t.ar}', maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${t.en} | جمرك ${t.dutyRate.toStringAsFixed(0)}% | مبيعات ${t.stRate.toStringAsFixed(0)}%', maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () {
                              setState(() {
                                selectedTariff = t;
                                searchCtrl.text = t.ar;
                                _applyTariffToControllers(t);
                                quickMatches = [];
                              });
                            },
                          );
                        }
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: barcodeCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (v) => setState(() => _checkBarcode(v)),
                        decoration: const InputDecoration(
                          labelText: 'باركود الصنف (EAN-13)',
                          prefixIcon: Icon(Icons.qr_code),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: brandCtrl,
                        decoration: const InputDecoration(
                          labelText: 'الشركة / العلامة التجارية',
                          prefixIcon: Icon(Icons.business),
                        ),
                      ),
                    ),
                  ],
                ),
                if (gs1DetectedText.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(gs1DetectedText, style: TextStyle(color: Colors.teal.shade800, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5F5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('البند المختار: ${selectedTariff.code} (الفصل ${selectedTariff.chapter})',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D5C63))),
                      Text(selectedTariff.ar, style: const TextStyle(fontSize: 13)),
                      Text(selectedTariff.en, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // 2. Customs Procedure, Agreement, Office & Origin
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('2) الوضع الجمركي، الاتفاقية، والمنفذ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                DropdownButtonFormField<ProcedureRule>(
                  value: selectedProcedure,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'الوضع الجمركي (حقل 37)'),
                  items: widget.repo.procedures
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text('${p.code} — ${p.name}', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => selectedProcedure = v);
                  },
                ),
                const SizedBox(height: 6),
                Text(selectedProcedure.desc, style: TextStyle(fontSize: 11.5, color: Colors.blueGrey.shade700)),
                const SizedBox(height: 8),
                DropdownButtonFormField<AgreementRule>(
                  value: selectedAgreement,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'الاتفاقية / التخفيض (حقل 36)'),
                  items: widget.repo.agreements
                      .map((a) => DropdownMenuItem(
                            value: a,
                            child: Text('${a.code} — ${a.name}', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => selectedAgreement = v);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedOffice,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'الدائرة الجمركية'),
                        items: widget.repo.offices
                            .map((o) => DropdownMenuItem(
                                  value: o['code'],
                                  child: Text('${o['code']} - ${o['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => selectedOffice = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedOrigin,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'بلد المنشأ (حقل 34)'),
                        items: widget.repo.countries.entries
                            .map((e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text('${e.key} - ${e.value}', maxLines: 1, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => selectedOrigin = v);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // 3. Value, Weights, Quantity & Packaging
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('3) القيمة (CIF) والأوزان والكمية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cifCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'القيمة بالدولار (CIF \$)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'الكمية / عدد الطرود'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: grossCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'الوزن القائم (كجم)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: netCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(labelText: 'الوزن الصافي (كجم)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedPkg,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'نوع الطرد'),
                        items: widget.repo.packages
                            .map((p) => DropdownMenuItem(
                                  value: p['code'],
                                  child: Text('${p['code']} - ${p['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => selectedPkg = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedUnit,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'وحدة القياس'),
                        items: widget.repo.units
                            .map((u) => DropdownMenuItem(
                                  value: u['code'],
                                  child: Text('${u['code']} - ${u['name']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => selectedUnit = v);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // 4. Expandable Custom Rates & General Declaration Fees
        Card(
          child: ExpansionTile(
            title: const Text('تخصيص جميع معدلات الاحتساب والرسوم العامة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text('جمرك ${dutyRateCtrl.text}% • مبيعات ${stRateCtrl.text}% • أرباح ${ptRateCtrl.text}% • معلم $selectedTefMult× • استهلاك ${excRateCtrl.text}%', style: const TextStyle(fontSize: 12)),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: dutyRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'الرسم الجمركي 04 (%)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: stRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'ضريبة المبيعات ST (%)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: vatElsCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'VAT مع ELS (%)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ptRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'الأرباح PT (%)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: vfRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'رسم القيمة VF (%)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: selectedTefMult,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'مضاعف المعلم TEF'),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1× (عام / طبي)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 2, child: Text('2× (بسكويت/شوكولاتة)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 3, child: Text('3× (مربى)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 4, child: Text('4× (مشروبات/طاقة)', maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => selectedTefMult = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: excRateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'رسم الاستهلاك EXC (%)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: lumpPerUnitCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'ضريبة مقطوعة/وحدة (ر.ي)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('الرسوم العامة على البيان (بالريال اليمني):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: genAsyCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'أسيكودا ومكننة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: genYsmoCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'المواصفات YSMO'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: genHealthCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'فحص صحي/زراعي'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: genOtherCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(labelText: 'طرق / دمغة / أخرى'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // 5. Box 47 Calculation Results Card
        Card(
          color: const Color(0xFF0D5C63),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('نتيجة احتساب حقل 47 (أسيكودا صنعاء / ذمار 2026)',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 4),
                Text(calc.modeNote, style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
                const SizedBox(height: 10),
                _resRow('القيمة الإحصائية (حقل 46)', '${fmtNum.format(calc.statVal)} ر.ي'),
                _resRow('وعاء الضرائب (ST / VAT / PT)', '${fmtInt.format(calc.taxBase)} ر.ي'),
                const Divider(color: Colors.white24),
                _resRow('04 • الرسم الجمركي (${calc.dutyRateEffective.toStringAsFixed(1)}%)', '${fmtInt.format(calc.duty04)} ر.ي'),
                _resRow('ST • ضريبة المبيعات (${calc.stRate.toStringAsFixed(0)}%)', '${fmtInt.format(calc.st)} ر.ي'),
                _resRow('VAT • القيمة المضافة (${calc.vatRate.toStringAsFixed(0)}%)', '${fmtInt.format(calc.vat)} ر.ي'),
                _resRow('PT • ضريبة الأرباح (${calc.ptRate.toStringAsFixed(0)}%)', '${fmtInt.format(calc.pt)} ر.ي'),
                _resRow('VF • رسم القيمة الجمركية (${calc.vfRate.toStringAsFixed(0)}%)', '${fmtInt.format(calc.vf)} ر.ي'),
                _resRow('TEF • صندوق المعلم (${calc.tefMult}× VF)', '${fmtInt.format(calc.tef)} ر.ي'),
                if (calc.exc > 0) _resRow('EXC • رسم الاستهلاك (${calc.excRate.toStringAsFixed(1)}%)', '${fmtInt.format(calc.exc)} ر.ي'),
                if (calc.lumpTotal > 0) _resRow('LUMP • الضريبة المقطوعة', '${fmtInt.format(calc.lumpTotal)} ر.ي'),
                if (generalFeesTotal > 0) _resRow('الرسوم العامة على البيان', '${fmtInt.format(generalFeesTotal)} ر.ي'),
                const Divider(color: Colors.white54),
                _resRow(
                  'الإجمالي الواجب سداده الآن',
                  '${fmtInt.format(calc.payableTotal + (lines.isEmpty ? generalFeesTotal : 0))} ريال',
                  bold: true,
                  highlight: Colors.lightGreenAccent,
                ),
                if (calc.guaranteeAmount > 0)
                  _resRow(
                    'مبلغ الكفالة / الضمان المعلّق',
                    '${fmtInt.format(calc.guaranteeAmount)} ريال',
                    bold: true,
                    highlight: Colors.amberAccent,
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _addLineToDeclaration(calc),
                        icon: const Icon(Icons.add_shopping_cart),
                        label: const Text('إضافة للبيان'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: () => _copyReport(calc),
                        icon: const Icon(Icons.copy),
                        label: const Text('نسخ التقرير'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 6. Multi-item declaration summary
        if (lines.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('بنود البيان المجمّعة (${lines.length})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      TextButton(
                        onPressed: () => setState(() => lines.clear()),
                        child: const Text('مسح الكل', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                  ...lines.asMap().entries.map((e) {
                    final idx = e.key;
                    final ln = e.value;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${idx + 1}. ${ln.nameAr}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('HS: ${ln.hsCode} | ${ln.procedureCode} | واجب: ${fmtInt.format(ln.calc.payableTotal)} ر.ي'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                        onPressed: () => setState(() => lines.removeAt(idx)),
                      ),
                    );
                  }),
                  const Divider(),
                  Text('إجمالي البيان الواجب سداده (شامل الرسوم العامة): ${fmtInt.format(grandPayable)} ريال يمني',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D5C63))),
                  if (itemsGuaranteeSum > 0)
                    Text('إجمالي الكفالات المعلّقة: ${fmtInt.format(itemsGuaranteeSum)} ريال يمني',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _resRow(String label, String val, {bool bold = false, Color? highlight}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(label, style: TextStyle(color: highlight ?? Colors.white, fontWeight: bold ? FontWeight.bold : FontWeight.normal, fontSize: bold ? 14 : 13)),
          ),
          Text(val, style: TextStyle(color: highlight ?? Colors.white, fontWeight: bold ? FontWeight.bold : FontWeight.w600, fontSize: bold ? 15 : 13)),
        ],
      ),
    );
  }
}

class DatabaseTab extends StatefulWidget {
  final CustomsRepository repo;
  final void Function(TariffItem) onPickTariff;
  final void Function(CommercialProduct) onPickProduct;

  const DatabaseTab({
    super.key,
    required this.repo,
    required this.onPickTariff,
    required this.onPickProduct,
  });

  @override
  State<DatabaseTab> createState() => _DatabaseTabState();
}

class _DatabaseTabState extends State<DatabaseTab> {
  final queryCtrl = TextEditingController();
  int mode = 0; // 0: All, 1: Commercial/Brands/Barcodes, 2: All 7,376 HS, 3: ST-Exempt (0%), 4: Custom Saved

  void _openAddProductDialog() {
    final bcCtrl = TextEditingController();
    final arCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    final brandArCtrl = TextEditingController();
    final brandEnCtrl = TextEditingController();
    final hsCtrl = TextEditingController(text: '19053100');
    String origin = 'SA';

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة منتج وباركود جديد'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: bcCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الباركود (EAN-13)')),
                const SizedBox(height: 8),
                TextField(controller: arCtrl, decoration: const InputDecoration(labelText: 'اسم المنتج بالعربي *')),
                const SizedBox(height: 8),
                TextField(controller: enCtrl, decoration: const InputDecoration(labelText: 'اسم المنتج بالإنجليزي')),
                const SizedBox(height: 8),
                TextField(controller: brandArCtrl, decoration: const InputDecoration(labelText: 'اسم الشركة / العلامة (عربي)')),
                const SizedBox(height: 8),
                TextField(controller: brandEnCtrl, decoration: const InputDecoration(labelText: 'اسم الشركة (إنجليزي)')),
                const SizedBox(height: 8),
                TextField(controller: hsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رقم البند الجمركي (8 أرقام HS) *')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: origin,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'بلد المنشأ'),
                  items: widget.repo.countries.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text('${e.key} - ${e.value}', maxLines: 1, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) origin = v;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                if (arCtrl.text.trim().isEmpty || hsCtrl.text.trim().length < 4) return;
                final p = CommercialProduct(
                  barcode: bcCtrl.text.trim(),
                  ar: arCtrl.text.trim(),
                  en: enCtrl.text.trim().isEmpty ? arCtrl.text.trim() : enCtrl.text.trim(),
                  brandAr: brandArCtrl.text.trim().isEmpty ? 'شركة مخصصة' : brandArCtrl.text.trim(),
                  brandEn: brandEnCtrl.text.trim(),
                  hsCode: hsCtrl.text.trim(),
                  origin: origin,
                  category: 'منتجاتي المحفوظة',
                  pkg: 'CT',
                  unit: 'KG',
                  isCustom: true,
                );
                await widget.repo.addCustomProduct(p);
                if (mounted) {
                  Navigator.pop(ctx);
                  setState(() => mode = 4);
                }
              },
              child: const Text('حفظ في الجهاز'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = normalizeSearch(queryCtrl.text);
    final tokens = q.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();

    final List<CommercialProduct> matchedProducts = [];
    final List<TariffItem> matchedTariffs = [];

    if (mode == 0 || mode == 1 || mode == 4) {
      final source = mode == 4 ? widget.repo.customProducts : widget.repo.allCommercialProducts;
      for (final p in source) {
        if (tokens.isEmpty || tokens.every((tok) => p.searchBlob.contains(tok))) {
          matchedProducts.add(p);
          if (matchedProducts.length >= 120) break;
        }
      }
    }

    if (mode == 0 || mode == 2 || mode == 3) {
      for (final t in widget.repo.items) {
        if (mode == 3 && t.stRate != 0) continue;
        if (tokens.isEmpty || tokens.every((tok) => t.searchBlob.contains(tok))) {
          matchedTariffs.add(t);
          if (matchedTariffs.length >= 150) break;
        }
      }
    }

    final gs1Hint = RegExp(r'^\d{3,}$').hasMatch(q) ? widget.repo.decodeBarcodeCountry(q) : null;
    final totalShown = matchedProducts.length + matchedTariffs.length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: queryCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'ابحث بالعربي أو الإنجليزي أو الشركة أو الباركود أو HS',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: queryCtrl.text.isNotEmpty
                        ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => queryCtrl.clear()))
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'إضافة منتج وباركود خاص بك',
                onPressed: _openAddProductDialog,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (gs1Hint != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.amber)),
              child: Text('محلل باركود GS1: هذا الباركود يعود إلى ${gs1Hint.ar} (${gs1Hint.en}) [${gs1Hint.cc}]',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              ChoiceChip(label: const Text('الكل'), selected: mode == 0, onSelected: (_) => setState(() => mode = 0)),
              const SizedBox(width: 6),
              ChoiceChip(label: Text('الشركات والباركود (${widget.repo.allCommercialProducts.length})'), selected: mode == 1, onSelected: (_) => setState(() => mode = 1)),
              const SizedBox(width: 6),
              ChoiceChip(label: Text('كل التعريفة (${widget.repo.items.length})'), selected: mode == 2, onSelected: (_) => setState(() => mode = 2)),
              const SizedBox(width: 6),
              ChoiceChip(label: const Text('معفى مبيعات 0%'), selected: mode == 3, onSelected: (_) => setState(() => mode = 3)),
              const SizedBox(width: 6),
              ChoiceChip(label: Text('منتجاتي (${widget.repo.customProducts.length})'), selected: mode == 4, onSelected: (_) => setState(() => mode = 4)),
            ],
          ),
        ),
        Expanded(
          child: totalShown == 0
              ? const Center(child: Text('لا توجد نتائج مطابقة — يمكنك الضغط على (+) لإضافة المنتج والباركود'))
              : ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: totalShown,
                  itemBuilder: (context, idx) {
                    if (idx < matchedProducts.length) {
                      final p = matchedProducts[idx];
                      final linked = widget.repo.findTariffByCode(p.hsCode);
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: p.isCustom ? Colors.deepPurple : const Color(0xFF0D5C63),
                            foregroundColor: Colors.white,
                            child: const Icon(Icons.qr_code_2, size: 20),
                          ),
                          title: Text('${p.ar} • ${p.brandAr}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${p.en} (${p.brandEn})', style: const TextStyle(fontSize: 12)),
                              Text(
                                'باركود: ${p.barcode.isEmpty ? "—" : p.barcode} | HS: ${p.hsCode} | منشأ: ${p.origin} | جمرك: ${linked?.dutyRate.toStringAsFixed(0) ?? "?"}%',
                                style: TextStyle(fontSize: 11.5, color: Colors.teal.shade800),
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () => widget.onPickProduct(p),
                        ),
                      );
                    } else {
                      final t = matchedTariffs[idx - matchedProducts.length];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: t.stRate == 0 ? Colors.green.shade700 : Colors.blueGrey.shade700,
                            foregroundColor: Colors.white,
                            child: Text(t.chapter, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          title: Text('${t.code} — ${t.ar}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.en, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                              Text(
                                'جمرك مطبق: ${t.dutyRate.toStringAsFixed(0)}% (سقف WTO: ${t.wtoBound.toStringAsFixed(0)}%) | مبيعات ST: ${t.stRate.toStringAsFixed(0)}% | معلم TEF: ${t.tefMult}×',
                                style: TextStyle(fontSize: 11, color: Colors.indigo.shade700),
                              ),
                            ],
                          ),
                          trailing: const Icon(Icons.calculate_outlined, color: Color(0xFF0D5C63)),
                          onTap: () => widget.onPickTariff(t),
                        ),
                      );
                    }
                  },
                ),
        ),
      ],
    );
  }
}

class RulesGuideTab extends StatelessWidget {
  final CustomsRepository repo;

  const RulesGuideTab({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: ExpansionTile(
            initiallyExpanded: true,
            title: Text('الأوضاع الجمركية المعتمدة (${repo.procedures.length} وضعاً)', style: const TextStyle(fontWeight: FontWeight.bold)),
            children: repo.procedures
                .map((p) => ListTile(
                      dense: true,
                      title: Text('${p.code} — ${p.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text('${p.en}\n${p.desc}', style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            title: Text('رموز ومعادلات الحقل 47 والرسوم (${repo.box47Ref.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
            children: repo.box47Ref
                .map((r) => ListTile(
                      dense: true,
                      title: Text('${r['code']} — ${r['name']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text('${r['en']}\nالمعادلة: ${r['formula']}', style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            title: Text('الاتفاقيات والتخفيضات الجمركية (${repo.agreements.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
            children: repo.agreements
                .map((a) => ListTile(
                      dense: true,
                      title: Text('${a.code} — ${a.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text(a.desc, style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            title: Text('بادئات الباركود الدولية GS1 (${repo.gs1Prefixes.length} دولة)', style: const TextStyle(fontWeight: FontWeight.bold)),
            children: repo.gs1Prefixes
                .map((g) => ListTile(
                      dense: true,
                      title: Text('${g.start.toString().padLeft(3, '0')} – ${g.end.toString().padLeft(3, '0')} : ${g.ar}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text('${g.en} (${g.cc})', style: const TextStyle(fontSize: 12)),
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            title: Text('الدوائر والمنافذ الجمركية - صنعاء (${repo.offices.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
            children: repo.offices
                .map((o) => ListTile(
                      dense: true,
                      title: Text('${o['code']} — ${o['name']}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(o['en'] ?? '', style: const TextStyle(fontSize: 11.5)),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class SettingsTab extends StatefulWidget {
  final CustomsRepository repo;
  final VoidCallback onSaved;

  const SettingsTab({super.key, required this.repo, required this.onSaved});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController dollarCtrl;
  late final TextEditingController baseCoeffCtrl;
  late final TextEditingController dutyCoeffCtrl;

  @override
  void initState() {
    super.initState();
    dollarCtrl = TextEditingController(text: widget.repo.customsDollar.toString());
    baseCoeffCtrl = TextEditingController(text: widget.repo.baseTaxCoeff.toString());
    dutyCoeffCtrl = TextEditingController(text: widget.repo.dutyTaxCoeff.toString());
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('إعدادات قاعدة الاحتساب (أسيكودا صنعاء / ذمار 2026)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 12),
                TextField(
                  controller: dollarCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'سعر الدولار الجمركي (حقل 23) — الافتراضي 250.50'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: baseCoeffCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'معامل وعاء الضرائب الأساسي — الافتراضي 2.139'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dutyCoeffCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'معامل إضافة الجمرك للوعاء — الافتراضي 1.5'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final d = double.tryParse(dollarCtrl.text) ?? 250.50;
                          final b = double.tryParse(baseCoeffCtrl.text) ?? 2.139;
                          final c = double.tryParse(dutyCoeffCtrl.text) ?? 1.5;
                          await widget.repo.saveSettings(d, b, c);
                          widget.onSaved();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم حفظ الإعدادات بنجاح')),
                            );
                          }
                        },
                        icon: const Icon(Icons.save),
                        label: const Text('حفظ الإعدادات'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        dollarCtrl.text = '250.5';
                        baseCoeffCtrl.text = '2.139';
                        dutyCoeffCtrl.text = '1.5';
                        await widget.repo.saveSettings(250.50, 2.139, 1.5);
                        widget.onSaved();
                      },
                      child: const Text('استعادة الافتراضي'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('إحصائيات قاعدة البيانات المدمجة (بدون إنترنت)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Text('• إجمالي بنود التعريفة HS2022 (عربي + إنجليزي 100%): ${widget.repo.items.length} بنداً'),
                Text('• المنتجات التجارية بالشركات والباركود: ${widget.repo.allCommercialProducts.length} منتجاً'),
                Text('• الأوضاع الجمركية المدعومة بقواعدها: ${widget.repo.procedures.length} وضعاً'),
                Text('• بادئات باركود GS1 الدولية: ${widget.repo.gs1Prefixes.length} دولة'),
                Text('• الدوائر والمنافذ الجمركية (صنعاء): ${widget.repo.offices.length} دائرة'),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
