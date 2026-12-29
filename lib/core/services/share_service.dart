import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/entities/business.dart';
import '../../domain/entities/customer.dart';
import '../../domain/entities/transaction.dart';
import '../utils/currency_utils.dart';
import '../utils/date_utils.dart';

/// Real share sheet and WhatsApp chat launch helpers.
/// Uses Android system share intent and wa.me deep link only (no fake WhatsApp API).
class ShareService {
  ShareService._();

  /// Normalizes Yemen / international phone numbers for wa.me links.
  /// Returns null if fewer than 7 digits remain.
  static String? normalizeWhatsAppPhone(String? rawPhone) {
    if (rawPhone == null) return null;
    var digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    }
    if (digits.length == 9 && digits.startsWith('7')) {
      digits = '967$digits';
    } else if (digits.length == 10 && digits.startsWith('07')) {
      digits = '967${digits.substring(1)}';
    }
    return digits.length >= 7 ? digits : null;
  }

  /// Launches WhatsApp chat with prefilled message (user taps send in WhatsApp).
  static Future<bool> launchWhatsApp({
    required String? phone,
    required String message,
  }) async {
    final normalized = normalizeWhatsAppPhone(phone);
    if (normalized == null) return false;
    final uri = Uri.https(
      'wa.me',
      '/$normalized',
      {'text': message},
    );
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }

  /// Shares plain text using the Android share sheet.
  static Future<void> shareText(String text, {String? subject}) async {
    await Share.share(text, subject: subject);
  }

  /// Shares a generated PDF file (optionally with summary text) via Android share sheet.
  static Future<void> sharePdf(File file, {String? text, String? subject}) async {
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/pdf')],
      text: text,
      subject: subject,
    );
  }

  /// Formats a concise Arabic or English transaction receipt message using existing shop info only.
  static String formatTransactionMessage({
    required Business? business,
    required Customer customer,
    required Transaction transaction,
    bool isArabic = true,
  }) {
    final shopName = (business?.name.trim().isNotEmpty ?? false)
        ? business!.name.trim()
        : (isArabic ? 'تموينات الكاملي' : 'Alkamly Store');
    final date = AppDateUtils.formatTimestamp(transaction.transactionDate);
    final amount = CurrencyUtils.formatCurrency(transaction.amount);
    final balance = CurrencyUtils.formatCurrency(customer.absoluteBalance);

    if (isArabic) {
      final type = transaction.isCredit ? 'تسجيل دين' : 'تسجيل سداد';
      final balanceLabel = customer.hasOutstanding
          ? 'الرصيد المتبقي عليك'
          : customer.hasCredit
              ? 'رصيد لك'
              : 'الرصيد الحالي (مصفّى)';
      final buffer = StringBuffer()
        ..writeln(shopName)
        ..writeln('━━━━━━━━━━━━')
        ..writeln('$type')
        ..writeln('العميل: ${customer.name}')
        ..writeln('المبلغ: $amount')
        ..writeln('التاريخ: $date');
      if (transaction.description?.trim().isNotEmpty ?? false) {
        buffer.writeln('البيان: ${transaction.description!.trim()}');
      }
      buffer
        ..writeln('$balanceLabel: $balance')
        ..write(
          (business?.phone?.trim().isNotEmpty ?? false)
              ? 'للتواصل: ${business!.phone!.trim()}'
              : '',
        );
      return buffer.toString().trim();
    }

    final type = transaction.isCredit ? 'Debt Recorded' : 'Payment Received';
    final balanceLabel = customer.hasOutstanding
        ? 'Remaining balance due'
        : customer.hasCredit
            ? 'Customer credit'
            : 'Current balance (Settled)';
    final buffer = StringBuffer()
      ..writeln(shopName)
      ..writeln('------------')
      ..writeln(type)
      ..writeln('Customer: ${customer.name}')
      ..writeln('Amount: $amount')
      ..writeln('Date: $date');
    if (transaction.description?.trim().isNotEmpty ?? false) {
      buffer.writeln('Note: ${transaction.description!.trim()}');
    }
    buffer
      ..writeln('$balanceLabel: $balance')
      ..write(
        (business?.phone?.trim().isNotEmpty ?? false)
            ? 'Phone: ${business!.phone!.trim()}'
            : '',
      );
    return buffer.toString().trim();
  }

  /// Formats a polite balance reminder message (user explicitly launches WhatsApp/share).
  static String formatBalanceMessage({
    required Business? business,
    required Customer customer,
    bool isArabic = true,
  }) {
    final shopName = (business?.name.trim().isNotEmpty ?? false)
        ? business!.name.trim()
        : (isArabic ? 'تموينات الكاملي' : 'Alkamly Store');
    final balance = CurrencyUtils.formatCurrency(customer.absoluteBalance);
    if (isArabic) {
      final status = customer.hasOutstanding
          ? 'عليكم مبلغ مستحق وقدره $balance'
          : customer.hasCredit
              ? 'لكم رصيد دائن وقدره $balance'
              : 'حسابكم مصفّى حالياً (0 ر.ي)';
      return 'السلام عليكم ${customer.name}،\n'
          'من $shopName: $status.\n'
          'شكراً لتعاملكم معنا.';
    }
    final status = customer.hasOutstanding
        ? 'outstanding balance of $balance'
        : customer.hasCredit
            ? 'credit balance of $balance'
            : 'settled balance (0 YER)';
    return 'Hello ${customer.name},\n'
        'From $shopName: your account shows a $status.\n'
        'Thank you.';
  }
}
