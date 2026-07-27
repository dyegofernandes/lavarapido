import 'package:url_launcher/url_launcher.dart';

String digitsOnlyPhone(String phone) {
  final d = phone.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('55')) return d;
  return '55$d';
}

Future<bool> openWhatsApp({
  required String phone,
  required String message,
}) async {
  final uri = Uri.parse(
    'https://wa.me/${digitsOnlyPhone(phone)}?text=${Uri.encodeComponent(message)}',
  );
  if (await canLaunchUrl(uri)) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
  return false;
}
