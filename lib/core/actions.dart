import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'format.dart';
import 'i18n.dart';
import 'messages.dart';
import 'models.dart';
import 'store.dart';

void toast(BuildContext context, String msg, {String? actionLabel, VoidCallback? onAction}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg),
    behavior: SnackBarBehavior.floating,
    action: actionLabel == null ? null : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
  ));
}

Future<bool> openWhatsApp(BuildContext context, String phone, String text) async {
  if (waNumber(phone).isEmpty) {
    toast(context, tr('no_phone'));
    return false;
  }
  try {
    final ok = await launchUrl(whatsappUri(phone, text), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) await shareText(text);
    return ok;
  } catch (_) {
    await shareText(text);
    return false;
  }
}

Future<void> sendReminder(BuildContext context, Member m) => openWhatsApp(context, m.phone, reminderText(m));

Future<void> sendReceipt(BuildContext context, Payment p) {
  final m = store.memberById(p.memberId);
  final text = receiptText(p, m);
  if (m != null && waNumber(m.phone).isNotEmpty) return openWhatsApp(context, m.phone, text);
  return shareText(text);
}

Future<void> callNumber(BuildContext context, String phone) async {
  final d = digitsOnly(phone);
  if (d.isEmpty) {
    toast(context, tr('no_phone'));
    return;
  }
  try {
    await launchUrl(Uri.parse('tel:$d'));
  } catch (_) {}
}

Future<void> openLink(String url) async {
  if (url.isEmpty) return;
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

Future<void> shareText(String text) async {
  await SharePlus.instance.share(ShareParams(text: text));
}

Future<void> shareFile(String fileName, String content, String mime, {String? text}) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}/$fileName');
  await f.writeAsString(content, flush: true);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(f.path, mimeType: mime)],
    text: text,
  ));
}

Future<void> copyText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) toast(context, tr('copied'));
}

Future<bool> confirm(BuildContext context, String message, {String? ok}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(ok ?? tr('delete'))),
      ],
    ),
  );
  return r ?? false;
}
