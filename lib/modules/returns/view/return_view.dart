import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../shared/widgets/premium_app_bar.dart';
import '../../../storefront/legacy_api.dart' show amount, customerApi;
import '../../../storefront/store_api.dart';
import '../controller/returns_controller.dart';

class ReturnView extends GetView<ReturnsController> {
  const ReturnView({super.key});

  @override
  Widget build(BuildContext context) {
    final orderId = Get.parameters['id'] ?? Get.arguments?.toString();
    return Scaffold(
      appBar: const PremiumAppBar(
        title: 'Return status',
        showSearchField: false,
        showSearchIconButton: false,
        showNotificationButton: false,
        showCartButton: false,
        showMenuButton: false,
        showProfileMenu: false,
      ),
      body: SafeArea(
        top: false,
        child: Obx(() {
          final claims = controller.claims
              .where((claim) =>
                  orderId == null || field(claim, 'orderId') == orderId)
              .toList();
          if (controller.loading.value && claims.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          return RefreshIndicator(
            onRefresh: controller.refreshOrders,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1060),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Return status',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w800)),
                                  if (orderId != null) Text('Order #$orderId'),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Refresh return status',
                              onPressed: controller.loading.value
                                  ? null
                                  : controller.refreshOrders,
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (controller.loadError.value != null)
                          const _ReturnPanel(
                              icon: Icons.error_outline,
                              title: 'Unable to refresh returns',
                              child:
                                  Text('Use the refresh button to try again.'))
                        else if (claims.isEmpty)
                          const _ReturnPanel(
                              icon: Icons.assignment_return_outlined,
                              title: 'No return requests yet',
                              child: Text('Submitted requests appear here.')),
                        for (final claim in claims)
                          Padding(
                            key: ValueKey(claim['id']),
                            padding: const EdgeInsets.only(bottom: 18),
                            child: _ReturnClaimCard(
                                claim: claim,
                                refresh: controller.refreshOrders),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _ReturnClaimCard extends StatefulWidget {
  const _ReturnClaimCard({required this.claim, required this.refresh});
  final Json claim;
  final Future<void> Function() refresh;

  @override
  State<_ReturnClaimCard> createState() => _ReturnClaimCardState();
}

class _ReturnClaimCardState extends State<_ReturnClaimCard> {
  static const _maxFiles = 3;
  static const _maxFileBytes = 20 * 1024 * 1024;

  final _selection = <PlatformFile>[];
  bool _busy = false;
  String? _error;
  String get _id => field(widget.claim, 'id');
  Json get _workflow => object(widget.claim['workflow']);
  List<Json> get _uploaded => records(_workflow['evidence']);
  int get _used => _uploaded.length + _selection.length;
  bool get _pendingUpload =>
      _uploaded.length > integer(_workflow['evidenceRequestedAfter']);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _choose() => _run(() async {
        final files = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'mp4'],
        );
        if (!mounted || files.isEmpty) return;
        if (_used + files.length > _maxFiles) {
          throw StoreException(
              'You can add up to ${_maxFiles - _used} more files.');
        }
        for (final file in files) {
          if (await file.length() > _maxFileBytes) {
            throw StoreException('${file.name} exceeds the 20 MB limit.');
          }
        }
        if (mounted) setState(() => _selection.addAll(files));
      });

  Future<void> _submit() => _run(() async {
        final files = <({Uint8List bytes, String name})>[];
        for (final file in _selection) {
          final bytes = await file.readAsBytes();
          if (bytes.length > _maxFileBytes) {
            throw StoreException('${file.name} exceeds the 20 MB limit.');
          }
          files.add((bytes: bytes, name: file.name));
        }
        await customerApi.submitReturnEvidence(_id, files);
        if (mounted) setState(_selection.clear);
        await widget.refresh();
      });

  Future<void> _download(Json file) => _run(() async {
        final bytes =
            await customerApi.downloadReturnEvidence(_id, field(file, 'id'));
        await SharePlus.instance.share(ShareParams(
          files: [XFile.fromData(bytes, mimeType: field(file, 'mime'))],
          fileNameOverrides: [field(file, 'name')],
        ));
      });

  Future<void> _requestResolution(String type) => _run(() async {
        final refund = type == 'refund';
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(refund ? 'Request refund?' : 'Request replacement?'),
            content: Text(refund
                ? 'Refund is queued after the returned item is received. The estimate is 5–7 working days once processing starts.'
                : 'A replacement for the same item will be added to your orders at no extra charge, subject to stock.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('Confirm')),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await customerApi.request('/returns/$_id/resolution',
            method: 'POST', authenticated: true, body: {'type': type});
        await widget.refresh();
      });

  Future<void> _refreshRefund() => _run(() async {
        await customerApi.request('/returns/$_id/refund/refresh',
            method: 'POST', authenticated: true);
        await widget.refresh();
      });

  void _clear() => setState(() {
        _selection.clear();
        _error = null;
      });

  @override
  Widget build(BuildContext context) {
    final claim = widget.claim;
    final status = field(claim, 'status');
    final data = _workflow;
    final address = object(data['pickupAddress']);
    final files = _uploaded;
    final history = records(data['history']);
    final request = field(data, 'evidenceRequest');
    final colors = Theme.of(context).colorScheme;
    final active = status == 'Evidence requested';
    final statusColor = status == 'Rejected' ? colors.error : colors.primary;
    final refundReference = field(claim, 'refundReference');
    final pickupDay = field(data, 'pickupDay');
    final pickupSlot = field(data, 'pickupSlot');

    final pickupTracking = object(data['pickupTracking']);
    final resolution = object(data['resolution']);
    final replacement = field(resolution, 'replacementOrderId');
    String date(String key) {
      final value = DateTime.tryParse(field(resolution, key));
      return value == null
          ? ''
          : MaterialLocalizations.of(context).formatMediumDate(value.toLocal());
    }

    final overview = [
      _ReturnPanel(
        icon: Icons.assignment_return_outlined,
        title: field(claim, 'item'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(status,
                    style: TextStyle(
                        color: statusColor, fontWeight: FontWeight.w700)),
              ),
              Text('₹${amount(claim['amount']).toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          Text(field(claim, 'reason')),
          if (data['note'] case final String note when note.isNotEmpty)
            Text(note),
          if (refundReference.isNotEmpty) ...[
            const SizedBox(height: 10),
            SelectableText('Refund reference: $refundReference'),
          ],
        ]),
      ),
      if (address.isNotEmpty)
        _ReturnPanel(
          icon: Icons.local_shipping_outlined,
          title: status == 'Pending' || active
              ? 'Preferred pickup'
              : 'Pickup details',
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (pickupDay.isNotEmpty || pickupSlot.isNotEmpty)
              Text('$pickupDay · $pickupSlot IST',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            if (pickupTracking.isNotEmpty)
              SelectableText(
                  '${field(pickupTracking, 'courier')} · ${field(pickupTracking, 'trackingNumber')}'),
            const SizedBox(height: 5),
            Text([
              'recipientName',
              'addressLine1',
              'addressLine2',
              'city',
              'state',
              'postalCode'
            ]
                .map((key) => field(address, key))
                .where((value) => value.isNotEmpty)
                .join(', ')),
          ]),
        ),
    ];

    final preferred = field(data, 'preferredResolution');
    final selected = preferred.isEmpty ? field(resolution, 'type') : preferred;
    final canChange = const {
      'Pending',
      'Evidence requested',
      'Approved',
      'Pickup booked',
      'Picked up',
      'Received',
      'Refund requested',
      'Replacement queued',
    }.contains(status);
    final resolutionIssue = field(data, 'resolutionIssue');

    final activity = [
      if (canChange || resolution.isNotEmpty)
        _ReturnPanel(
          icon: Icons.swap_horiz_rounded,
          title: resolution.isEmpty
              ? 'Choose a resolution'
              : resolution['type'] == 'refund'
                  ? 'Refund tracking'
                  : 'Replacement tracking',
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (canChange) ...[
              if (selected.isNotEmpty)
                Text(
                    'Selected: ${selected == 'refund' ? 'Refund' : 'Replacement'}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              if (status == 'Received')
                const Text('The returned item has been received.'),
              if (resolutionIssue.isNotEmpty)
                Text(resolutionIssue, style: TextStyle(color: colors.error)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (amount(claim['amount']) > 0 &&
                    (selected != 'refund' || status == 'Received'))
                  FilledButton(
                      onPressed:
                          _busy ? null : () => _requestResolution('refund'),
                      child: const Text('Choose refund')),
                if (selected != 'replacement' || status == 'Received')
                  OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _requestResolution('replacement'),
                      child: const Text('Choose replacement')),
              ]),
            ],
            if (resolution.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(status, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (status != 'Refunded' && date('estimatedBy').isNotEmpty)
                Text(
                    'Estimated refund: ${date('estimatedFrom')} – ${date('estimatedBy')}'),
              if (status == 'Refund processing' &&
                  field(resolution, 'providerRefundId').isNotEmpty) ...[
                SelectableText(
                    'Refund reference: ${field(resolution, 'providerRefundId')}'),
                if (resolution['providerStatus'] == 'failed')
                  const Text(
                      'The payment provider reported a problem. Contact support for an update.'),
                TextButton(
                    onPressed: _busy ? null : _refreshRefund,
                    child: const Text('Refresh refund status')),
              ],
              if (field(resolution, 'reference').isNotEmpty)
                SelectableText(
                    'Replacement ID: ${field(resolution, 'reference')}'),
              if (field(resolution, 'trackingNumber').isNotEmpty)
                SelectableText(
                    '${field(resolution, 'courier')} · ${field(resolution, 'trackingNumber')}'),
              if (replacement.isNotEmpty) ...[
                Text('New order ID: #$replacement'),
                if (field(resolution, 'replacementOrderNumber').isNotEmpty)
                  Text(field(resolution, 'replacementOrderNumber')),
              ],
              if (replacement.isNotEmpty)
                TextButton(
                    onPressed: () => Get.toNamed('/orderDetails',
                        parameters: {'id': replacement}),
                    child: const Text('View replacement order')),
            ],
            if (_busy && (canChange || status == 'Refund processing'))
              const LinearProgressIndicator(),
            if (_error case final message?
                when canChange || status == 'Refund processing')
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(message, style: TextStyle(color: colors.error))),
          ]),
        ),
      if (active || files.isNotEmpty)
        _ReturnPanel(
          icon: Icons.perm_media_outlined,
          title: active ? 'Evidence requested' : 'Evidence',
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (active) ...[
              Text(request.isEmpty
                  ? 'Add the requested evidence for review.'
                  : request),
              const SizedBox(height: 12),
              Text(
                  '$_used / $_maxFiles files · JPG, PNG, WebP or MP4 · up to 20 MB each',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 10),
              for (final file in _selection)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(file.name,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: IconButton(
                    tooltip: 'Remove ${file.name}',
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _selection.remove(file);
                              _error = null;
                            }),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton.icon(
                  onPressed: _busy || _used >= _maxFiles ? null : _choose,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add files'),
                ),
                if (_selection.isNotEmpty)
                  TextButton(
                      onPressed: _busy ? null : _clear,
                      child: const Text('Clear selection')),
                FilledButton(
                  onPressed: _busy || (_selection.isEmpty && !_pendingUpload)
                      ? null
                      : _submit,
                  child: const Text('Submit evidence'),
                ),
              ]),
            ],
            for (final file in files)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _busy ? null : () => _download(file),
                  icon: const Icon(Icons.download_outlined),
                  label: Text(field(file, 'name')),
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
            if (_error case final message?)
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(message, style: TextStyle(color: colors.error))),
          ]),
        ),
      if (history.isNotEmpty)
        _ReturnPanel(
          icon: Icons.timeline_rounded,
          title: 'Return activity',
          child: Column(children: [
            for (final event in history.reversed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: CircleAvatar(
                    radius: 15,
                    backgroundColor: colors.primaryContainer,
                    child: Icon(Icons.check_rounded,
                        size: 16, color: colors.onPrimaryContainer)),
                title: Text(field(event, 'status'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text([
                  if (DateTime.tryParse(field(event, 'at')) case final date?)
                    MaterialLocalizations.of(context)
                        .formatMediumDate(date.toLocal()),
                  if (field(event, 'note').isNotEmpty) field(event, 'note'),
                ].join(' · ')),
              ),
          ]),
        ),
    ];

    Widget stack(List<Widget> panels) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final panel in panels)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: panel)
          ],
        );

    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 760 || activity.isEmpty) {
        return stack([...overview, ...activity]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: stack(overview)),
        const SizedBox(width: 16),
        Expanded(flex: 5, child: stack(activity)),
      ]);
    });
  }
}

class _ReturnPanel extends StatelessWidget {
  const _ReturnPanel(
      {required this.icon, required this.title, required this.child});
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              DecoratedBox(
                decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(10)),
                child: Padding(
                    padding: const EdgeInsets.all(8),
                    child:
                        Icon(icon, size: 19, color: colors.onPrimaryContainer)),
              ),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}
