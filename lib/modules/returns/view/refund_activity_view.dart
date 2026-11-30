import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class RefundActivityView extends StatefulWidget {
  const RefundActivityView({super.key});

  @override
  State<RefundActivityView> createState() => _RefundActivityViewState();
}

class _RefundActivityViewState extends State<RefundActivityView> {
  late Future<List<Json>?> _refunds = _load();

  Future<List<Json>?> _load() async {
    if (await DemoAccountStore.restoreSession() == null) return null;
    return records(
            await customerApi.request('/returns/mine', authenticated: true))
        .where((claim) =>
            object(object(claim['workflow'])['resolution'])['type'] ==
                'refund' ||
            claim['status'] == 'Refunded')
        .toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            const PremiumAppBar(title: 'Refund activity', showBackButton: true),
        body: ResponsiveContent(
          addHorizontalPadding: true,
          child: FutureBuilder<List<Json>?>(
            future: _refunds,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                    child: TextButton(
                  onPressed: () => setState(() => _refunds = _load()),
                  child: const Text('Unable to load refunds. Try again'),
                ));
              }
              final refunds = snapshot.data;
              if (refunds == null || refunds.isEmpty) {
                return Center(
                    child: Text(refunds == null
                        ? 'Sign in to view your refunds.'
                        : 'No refund activity yet.'));
              }
              return ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  for (final refund in refunds)
                    Card(
                        child: ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      onTap: () => Get.toNamed('/returnStatus',
                          parameters: {'id': field(refund, 'orderId')}),
                      title: Text(field(refund, 'item')),
                      subtitle: Text([
                        'Order ${field(refund, 'orderId')}',
                        field(refund, 'status'),
                        if (field(refund, 'refundReference').isNotEmpty)
                          'Reference: ${field(refund, 'refundReference')}',
                      ].join('\n')),
                      trailing: Text(
                          '₹${amount(refund['amount']).toStringAsFixed(2)}'),
                    )),
                ],
              );
            },
          ),
        ),
      );
}
