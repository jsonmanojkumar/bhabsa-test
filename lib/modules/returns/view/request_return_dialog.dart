import 'package:flutter/material.dart';

import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

bool canRequestItemReturn(Json order, Json item) {
  if (order['status'] != 'Delivered' || field(item, 'orderItemId').isEmpty) {
    return false;
  }
  final snapshot = object(item['returnPolicySnapshot']);
  final days = integer(snapshot['returnDays']);
  if (days <= 0) return true;
  final delivered = DateTime.tryParse(
      (order['deliveredAt'] ?? order['updatedAt'])?.toString() ?? '');
  return delivered == null ||
      !DateTime.now().isAfter(delivered.add(Duration(days: days)));
}

Future<bool> requestReturnForOrder(BuildContext context, Json order) async {
  final orderId = field(order, 'id');
  if (orderId.isEmpty || field(order, 'status') != 'Delivered') {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Returns can be requested after delivery.'),
    ));
    return false;
  }
  final options = object(await customerApi.request('/returns/options/$orderId',
      authenticated: true));
  if (!context.mounted) return false;
  if (records(options['items']).isEmpty) {
    final unavailable = records(options['unavailable']);
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Return availability'),
        content: SingleChildScrollView(
          child: Text(unavailable.isEmpty
              ? 'No items are available for return on this order.'
              : unavailable
                  .map((item) =>
                      '${field(item, 'name')}: ${field(item, 'reason')}')
                  .join('\n\n')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Close')),
        ],
      ),
    );
    return false;
  }
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            _ReturnRequestDialog(orderId: orderId, options: options),
      ) ??
      false;
}

class _ReturnRequestDialog extends StatefulWidget {
  const _ReturnRequestDialog({required this.orderId, required this.options});
  final String orderId;
  final Json options;

  @override
  State<_ReturnRequestDialog> createState() => _ReturnRequestDialogState();
}

class _ReturnRequestDialogState extends State<_ReturnRequestDialog> {
  final _reasons = <String>{};
  final _note = TextEditingController();
  late String _item = field(records(widget.options['items']).first, 'id');
  bool get _policyException => records(widget.options['items']).any(
      (item) => field(item, 'id') == _item && item['policyException'] == true);

  bool get _refundable => !records(widget.options['items'])
      .any((item) => field(item, 'id') == _item && item['refundable'] == false);
  String? _preferredResolution;
  String? _address;
  String? _day;
  String? _slot;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (_submitting) return;
    if (_reasons.isEmpty || _address == null || _day == null || _slot == null) {
      setState(
          () => _error = 'Select a reason, pickup address, day and time slot.');
      return;
    }
    if (_preferredResolution == null) {
      setState(() => _error = 'Choose refund or replacement.');
      return;
    }
    if (_reasons.contains('Other') && _note.text.trim().isEmpty) {
      setState(() => _error = 'Explain your reason when selecting Other.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await customerApi
          .request('/returns', method: 'POST', authenticated: true, body: {
        'orderId': widget.orderId,
        'orderItemId': _item,
        'reasons': _reasons.toList(),
        'note': _note.text.trim(),
        'pickupAddressId': _address,
        'pickupDay': _day,
        'pickupSlot': _slot,
        'preferredResolution': _preferredResolution,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _submitting = false;
        });
      }
    }
  }

  List<String> _strings(String key) =>
      (widget.options[key] as List? ?? []).whereType<String>().toList();

  Widget _select(String label, String? value, List<(String, String)> options,
          ValueChanged<String?> onChange) =>
      DropdownButtonFormField<String>(
        key: ValueKey((label, value)),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final (key, text) in options)
            DropdownMenuItem(
                value: key, child: Text(text, overflow: TextOverflow.ellipsis))
        ],
        onChanged:
            _submitting ? null : (next) => setState(() => onChange(next)),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_submitting,
        child: AlertDialog(
          title: const Text('Request a return'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _select('Item', _item, [
                    for (final item in records(widget.options['items']))
                      (field(item, 'id'), field(item, 'name')),
                  ], (value) {
                    _item = value ?? _item;
                    if (!_refundable && _preferredResolution == 'refund') {
                      _preferredResolution = null;
                    }
                  }),
                  if (_policyException)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                          'This item needs an exception review. Staff will check your reason and may ask for evidence.'),
                    ),
                  const SizedBox(height: 16),
                  Text('Why are you returning this item?',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final reason in _strings('reasons'))
                      FilterChip(
                          label: Text(reason),
                          selected: _reasons.contains(reason),
                          onSelected: _submitting
                              ? null
                              : (checked) => setState(() {
                                    if (checked) {
                                      _reasons.add(reason);
                                    } else {
                                      _reasons.remove(reason);
                                    }
                                  })),
                  ]),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _note,
                      enabled: !_submitting,
                      maxLines: 2,
                      maxLength: 800,
                      decoration: const InputDecoration(
                          labelText: 'Additional details')),
                  _select(
                      'Pickup address',
                      _address,
                      [
                        for (final address
                            in records(widget.options['addresses']))
                          (
                            field(address, 'id'),
                            [
                              if (field(address, 'id') == 'delivery')
                                'Original delivery address',
                              field(address, 'addressLine1'),
                              field(address, 'city'),
                              field(address, 'postalCode'),
                            ].where((part) => part.isNotEmpty).join(', ')
                          ),
                      ],
                      (value) => _address = value),
                  if (_address != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(records(widget.options['addresses'])
                          .where((row) => field(row, 'id') == _address)
                          .map((row) => [
                                'recipientName',
                                'addressLine1',
                                'addressLine2',
                                'city',
                                'state',
                                'postalCode'
                              ]
                                  .map((key) => field(row, key))
                                  .where((value) => value.isNotEmpty)
                                  .join(', '))
                          .join()),
                    ),
                  const SizedBox(height: 12),
                  _select(
                      'Preferred pickup day',
                      _day,
                      [
                        for (final day in _strings('pickupDays'))
                          (
                            day,
                            MaterialLocalizations.of(context)
                                .formatFullDate(DateTime.parse(day))
                          ),
                      ],
                      (value) => _day = value),
                  const SizedBox(height: 12),
                  _select(
                      'Preferred pickup time (IST)',
                      _slot,
                      [
                        for (final slot in _strings('slots')) (slot, slot),
                      ],
                      (value) => _slot = value),
                  const SizedBox(height: 12),
                  _select(
                      'Preferred resolution',
                      _preferredResolution,
                      [
                        if (_refundable) ('refund', 'Refund'),
                        ('replacement', 'Replacement'),
                      ],
                      (value) => _preferredResolution = value),
                  const SizedBox(height: 10),
                  const Text(
                      'You can change your choice before refund processing or replacement dispatch.'),
                  const SizedBox(height: 10),
                  const Text(
                      'Pickup preferences will be reviewed before approval.'),
                  if (_error case final message?)
                    Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(message,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error))),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: _submitting ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: _submitting ? null : _request,
                child:
                    Text(_submitting ? 'Submitting…' : 'Submit for approval')),
          ],
        ),
      );
}
