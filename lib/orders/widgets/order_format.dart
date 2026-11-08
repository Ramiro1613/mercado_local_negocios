import 'package:intl/intl.dart';

final _mxn = NumberFormat.currency(
  locale: 'es_MX',
  symbol: '\$',
  decimalDigits: 2,
);
String money(int cents) => _mxn.format(cents / 100);
String orderTime(DateTime? date) => date == null
    ? 'Sin fecha'
    : DateFormat('dd/MM HH:mm', 'es_MX').format(date.toLocal());
