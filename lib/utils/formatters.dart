import 'package:intl/intl.dart';

final NumberFormat moneyFormat = NumberFormat.currency(locale: 'en', symbol: 'Rs. ', decimalDigits: 2);
final NumberFormat wholeNumberFormat = NumberFormat.decimalPattern('en');

String formatMoney(num value) => moneyFormat.format(value);
String formatNumber(num value) => wholeNumberFormat.format(value);
String formatDateTime(DateTime? value) {
  if (value == null) return 'Not available';
  return DateFormat('d MMM yyyy, h:mm a').format(value.toLocal());
}
