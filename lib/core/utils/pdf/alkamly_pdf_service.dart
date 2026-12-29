import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../domain/entities/business.dart';
import '../../../domain/entities/customer.dart';
import '../../../domain/entities/transaction.dart';
import '../currency_utils.dart';
import '../date_utils.dart';

/// Offline RTL Arabic PDF templates using bundled NotoSansArabic fonts.
/// Generates:
/// - Debt Receipt (إيصال دين)
/// - Payment Receipt (إيصال سداد)
/// - Customer Account Statement (كشف حساب عميل)
/// - Period Financial Report (تقرير فترة)
/// Uses ONLY existing shop info stored in SQLite/preferences.
class AlkamlyPdfService {
  AlkamlyPdfService._();

  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static const _primaryColor = PdfColor.fromInt(0xFF0B2E46);
  static const _accentColor = PdfColor.fromInt(0xFF0284C7);
  static const _debtColor = PdfColor.fromInt(0xFFDC2626);
  static const _paymentColor = PdfColor.fromInt(0xFF16A34A);
  static const _bgLight = PdfColor.fromInt(0xFFF7FAFC);
  static const _borderColor = PdfColor.fromInt(0xFFE2E8F0);
  static const _mutedText = PdfColor.fromInt(0xFF475569);

  static Future<pw.ThemeData> _loadArabicTheme() async {
    if (_regularFont == null) {
      final data = await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf');
      _regularFont = pw.Font.ttf(data);
    }
    if (_boldFont == null) {
      final data = await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf');
      _boldFont = pw.Font.ttf(data);
    }
    return pw.ThemeData.withFont(base: _regularFont!, bold: _boldFont!);
  }

  static Future<File> _savePdf(pw.Document doc, String fileName) async {
    final dir = await getApplicationDocumentsDirectory();
    final outDir = Directory(p.join(dir.path, 'pdfs'));
    if (!await outDir.exists()) {
      await outDir.create(recursive: true);
    }
    final sanitized = fileName.replaceAll(RegExp(r'[^\w\-.]'), '_');
    final file = File(p.join(outDir.path, sanitized));
    await file.writeAsBytes(await doc.save());
    return file;
  }

  static String _shopTitle(Business? business) {
    final name = business?.name.trim();
    return (name != null && name.isNotEmpty) ? name : 'تموينات الكاملي';
  }

  static pw.Widget _buildHeader({
    required Business? business,
    required String title,
    required String subtitle,
    required PdfColor badgeColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _primaryColor,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  _shopTitle(business),
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                if (business?.address?.trim().isNotEmpty ?? false) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    business!.address!.trim(),
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey200),
                  ),
                ],
                if (business?.phone?.trim().isNotEmpty ?? false) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'هاتف: ${business!.phone!.trim()}',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey200),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: badgeColor,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _infoRow(String label, String value, {PdfColor? valueColor}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _borderColor, width: 0.6)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: _mutedText)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: valueColor ?? PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _footer() {
    final nowText = AppDateUtils.formatTimestamp(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 14),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'تاريخ الإصدار: $nowText',
            style: const pw.TextStyle(fontSize: 8, color: _mutedText),
          ),
          pw.Text(
            'العملة: الريال اليمني (YER)',
            style: const pw.TextStyle(fontSize: 8, color: _mutedText),
          ),
        ],
      ),
    );
  }

  /// Generates an RTL Arabic Debt or Payment Receipt PDF (إيصال دين / إيصال سداد).
  static Future<File> generateTransactionReceipt({
    required Business? business,
    required Customer customer,
    required Transaction transaction,
  }) async {
    final theme = await _loadArabicTheme();
    final isDebt = transaction.isCredit;
    final badgeColor = isDebt ? _debtColor : _paymentColor;
    final title = isDebt ? 'إيصال دين' : 'إيصال سداد';
    final receiptNo = '#${transaction.id ?? transaction.createdAt}';

    final doc = pw.Document(theme: theme);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              business: business,
              title: title,
              subtitle: 'رقم: $receiptNo',
              badgeColor: badgeColor,
            ),
            pw.SizedBox(height: 18),
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: _bgLight,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(color: _borderColor),
              ),
              child: pw.Column(
                children: [
                  pw.Text(
                    isDebt ? 'مبلغ الدين المسجل' : 'المبلغ المستلم (سداد)',
                    style: const pw.TextStyle(fontSize: 11, color: _mutedText),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    CurrencyUtils.formatCurrency(transaction.amount),
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Container(
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: _borderColor),
              ),
              child: pw.Column(
                children: [
                  _infoRow('اسم العميل', customer.name),
                  if (customer.phone?.trim().isNotEmpty ?? false)
                    _infoRow('رقم الهاتف', customer.phone!.trim()),
                  _infoRow(
                    'التاريخ',
                    AppDateUtils.formatTimestamp(transaction.transactionDate),
                  ),
                  _infoRow(
                    'نوع العملية',
                    isDebt ? 'إضافة دين' : 'تسجيل سداد',
                    valueColor: badgeColor,
                  ),
                  if (transaction.paymentMode?.trim().isNotEmpty ?? false)
                    _infoRow(
                      'طريقة الدفع',
                      _paymentModeAr(transaction.paymentMode!),
                    ),
                  if (transaction.description?.trim().isNotEmpty ?? false)
                    _infoRow('البيان', transaction.description!.trim()),
                  _infoRow(
                    customer.hasOutstanding
                        ? 'الرصيد المستحق على العميل'
                        : customer.hasCredit
                            ? 'الرصيد الدائن للعميل'
                            : 'الرصيد الحالي',
                    customer.isSettled
                        ? 'تمت التصفية (0 ر.ي)'
                        : CurrencyUtils.formatCurrency(customer.absoluteBalance),
                    valueColor: customer.hasOutstanding
                        ? _debtColor
                        : customer.hasCredit
                            ? _paymentColor
                            : _primaryColor,
                  ),
                ],
              ),
            ),
            pw.Spacer(),
            _footer(),
          ],
        ),
      ),
    );

    final prefix = isDebt ? 'debt_receipt' : 'payment_receipt';
    return _savePdf(doc, '${prefix}_${transaction.id ?? transaction.createdAt}.pdf');
  }

  /// Generates an RTL Arabic Customer Account Statement PDF (كشف حساب عميل).
  static Future<File> generateCustomerStatement({
    required Business? business,
    required Customer customer,
    required List<Transaction> transactions,
    int? startDate,
    int? endDate,
  }) async {
    final theme = await _loadArabicTheme();
    final sorted = [...transactions]
      ..sort((a, b) => a.transactionDate.compareTo(b.transactionDate));

    double totalDebt = 0;
    double totalPayment = 0;
    for (final tx in sorted) {
      if (tx.isCredit) {
        totalDebt += tx.amount;
      } else {
        totalPayment += tx.amount;
      }
    }

    final doc = pw.Document(theme: theme);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 14),
          child: _buildHeader(
            business: business,
            title: 'كشف حساب عميل',
            subtitle: customer.name,
            badgeColor: _accentColor,
          ),
        ),
        footer: (_) => _footer(),
        build: (context) {
          double running = customer.openingBalanceType == 'CREDIT'
              ? customer.openingBalance
              : -customer.openingBalance;
          final rows = <pw.TableRow>[
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: _primaryColor),
              children: [
                _tableHeader('التاريخ'),
                _tableHeader('البيان'),
                _tableHeader('دين (+)'),
                _tableHeader('سداد (-)'),
                _tableHeader('الرصيد'),
              ],
            ),
          ];

          for (final tx in sorted) {
            running += tx.isCredit ? tx.amount : -tx.amount;
            rows.add(
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: _borderColor, width: 0.5)),
                ),
                children: [
                  _tableCell(AppDateUtils.formatTimestamp(tx.transactionDate)),
                  _tableCell(
                    (tx.description?.trim().isNotEmpty ?? false)
                        ? tx.description!.trim()
                        : (tx.isCredit ? 'دين' : 'سداد'),
                  ),
                  _tableCell(
                    tx.isCredit ? CurrencyUtils.formatCurrency(tx.amount) : '-',
                    color: tx.isCredit ? _debtColor : _mutedText,
                  ),
                  _tableCell(
                    tx.isDebit ? CurrencyUtils.formatCurrency(tx.amount) : '-',
                    color: tx.isDebit ? _paymentColor : _mutedText,
                  ),
                  _tableCell(
                    CurrencyUtils.formatCurrency(running),
                    color: running > 0 ? _debtColor : _paymentColor,
                  ),
                ],
              ),
            );
          }

          return [
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: _bgLight,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: _borderColor),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _summaryMini('إجمالي الديون', CurrencyUtils.formatCurrency(totalDebt), _debtColor),
                  _summaryMini('إجمالي السداد', CurrencyUtils.formatCurrency(totalPayment), _paymentColor),
                  _summaryMini(
                    'الرصيد الحالي',
                    CurrencyUtils.formatCurrency(customer.absoluteBalance),
                    customer.hasOutstanding ? _debtColor : _paymentColor,
                  ),
                ],
              ),
            ),
            if (startDate != null && endDate != null) ...[
              pw.SizedBox(height: 8),
              pw.Text(
                'الفترة: من ${AppDateUtils.formatTimestamp(startDate)} إلى ${AppDateUtils.formatTimestamp(endDate)}',
                style: const pw.TextStyle(fontSize: 9, color: _mutedText),
              ),
            ],
            pw.SizedBox(height: 14),
            if (sorted.isEmpty)
              pw.Center(
                child: pw.Padding(
                  padding: const pw.EdgeInsets.all(24),
                  child: pw.Text('لا توجد عمليات في هذه الفترة'),
                ),
              )
            else
              pw.Table(
                border: pw.TableBorder.all(color: _borderColor, width: 0.5),
                children: rows,
              ),
          ];
        },
      ),
    );

    return _savePdf(doc, 'statement_customer_${customer.id ?? 0}.pdf');
  }

  /// Generates an RTL Arabic Period Summary Report PDF (تقرير فترة مالي).
  static Future<File> generatePeriodReport({
    required Business? business,
    required String periodLabel,
    required int startDate,
    required int endDate,
    required double totalDebt,
    required double totalPayments,
    required double totalReceivable,
    required List<Customer> topDebtors,
    required int transactionCount,
  }) async {
    final theme = await _loadArabicTheme();
    final net = totalDebt - totalPayments;

    final doc = pw.Document(theme: theme);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        header: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 14),
          child: _buildHeader(
            business: business,
            title: 'تقرير الفترة',
            subtitle: periodLabel,
            badgeColor: _accentColor,
          ),
        ),
        footer: (_) => _footer(),
        build: (context) => [
          pw.Text(
            'من ${AppDateUtils.formatTimestamp(startDate)} إلى ${AppDateUtils.formatTimestamp(endDate)} • عدد العمليات: $transactionCount',
            style: const pw.TextStyle(fontSize: 10, color: _mutedText),
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _bgLight,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: _borderColor),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _summaryMini('الديون المضافة', CurrencyUtils.formatCurrency(totalDebt), _debtColor),
                _summaryMini('السدادات المحصلة', CurrencyUtils.formatCurrency(totalPayments), _paymentColor),
                _summaryMini('صافي الحركة', CurrencyUtils.formatCurrency(net), net >= 0 ? _debtColor : _paymentColor),
                _summaryMini('إجمالي المستحق الآن', CurrencyUtils.formatCurrency(totalReceivable), _primaryColor),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'أكبر المدينين الحاليين',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _primaryColor),
          ),
          pw.SizedBox(height: 8),
          if (topDebtors.isEmpty)
            pw.Text('لا توجد مديونيات قائمة حالياً', style: const pw.TextStyle(color: _mutedText))
          else
            pw.Table(
              border: pw.TableBorder.all(color: _borderColor, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: _primaryColor),
                  children: [
                    _tableHeader('#'),
                    _tableHeader('العميل'),
                    _tableHeader('الهاتف'),
                    _tableHeader('الرصيد المستحق'),
                  ],
                ),
                ...topDebtors.asMap().entries.map(
                      (entry) => pw.TableRow(
                        children: [
                          _tableCell('${entry.key + 1}'),
                          _tableCell(entry.value.name),
                          _tableCell(entry.value.phone ?? '-'),
                          _tableCell(
                            CurrencyUtils.formatCurrency(entry.value.currentBalance),
                            color: _debtColor,
                          ),
                        ],
                      ),
                    ),
              ],
            ),
        ],
      ),
    );

    return _savePdf(doc, 'period_report_${startDate}_$endDate.pdf');
  }

  static pw.Widget _summaryMini(String label, String value, PdfColor color) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 8.5, color: _mutedText)),
        pw.SizedBox(height: 3),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: color),
        ),
      ],
    );
  }

  static pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static pw.Widget _tableCell(String text, {PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 9, color: color ?? PdfColors.black),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  static String _paymentModeAr(String mode) {
    switch (mode) {
      case 'CASH':
        return 'نقدي';
      case 'BANK_TRANSFER':
        return 'تحويل بنكي';
      default:
        return 'أخرى';
    }
  }
}
