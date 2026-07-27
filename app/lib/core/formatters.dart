import 'package:intl/intl.dart';

final _brl = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
final _date = DateFormat('dd/MM/yyyy', 'pt_BR');
final _time = DateFormat('HH:mm', 'pt_BR');
final _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

String formatBrl(num value) => _brl.format(value);
String formatDate(DateTime d) => _date.format(d);
String formatTime(DateTime d) => _time.format(d);
String formatDateTime(DateTime d) => _dateTime.format(d);

String normalizePlaca(String placa) =>
    placa.toUpperCase().replaceAll(RegExp(r'\s+'), '');
