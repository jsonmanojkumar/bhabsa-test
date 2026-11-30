import 'package:pdf/widgets.dart' as pdf;
import 'package:share_plus/share_plus.dart';

import '../../../storefront/store_api.dart';

String _money(Object? amount) =>
    'INR ${(double.tryParse('$amount') ?? 0).toStringAsFixed(2)}';

String orderReceiptSummary(Json order) {
  final lines = records(order['lines']);
  return [
    'BHABSA | Order receipt',
    'Order: ${order['orderNumber'] ?? order['id']}',
    'Date: ${order['date'] ?? ''}',
    'Payment: ${order['paymentMethod']} · ${order['paymentStatus']}',
    '',
    for (final item in lines)
      '${item['qty']} × ${item['name']} — ${_money(item['price'])} each',
    '',
    'Subtotal: ${_money(order['subtotal'])}',
    'Discount: ${_money(order['discountAmount'])}',
    'Shipping: ${_money(order['shipping'])}',
    'Tax: ${_money(order['tax'])}',
    'Total: ${_money(order['total'])}',
  ].join('\n');
}

Future<void> shareOrderReceipt(Json order, {required bool asPdf}) async {
  final summary = orderReceiptSummary(order);
  if (!asPdf) {
    await SharePlus.instance.share(ShareParams(text: summary));
    return;
  }
  final document = pdf.Document();
  document.addPage(pdf.MultiPage(
    maxPages: 100,
    build: (_) => [
      for (final line in summary.split('\n'))
        pdf.Padding(
          padding: const pdf.EdgeInsets.only(bottom: 7),
          child: pdf.Text(line),
        ),
    ],
  ));
  final id = order['id'];
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(await document.save(), mimeType: 'application/pdf')],
    fileNameOverrides: ['bhabsa-receipt-$id.pdf'],
  ));
}
