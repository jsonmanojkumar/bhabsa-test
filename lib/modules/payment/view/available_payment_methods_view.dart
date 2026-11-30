import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/demo/demo_account_store.dart';
import '../../../shared/style/app_colors.dart';
import '../../../shared/style/workspace_palette.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';
import '../model/payment_preferences.dart';

class AvailablePaymentMethodsView extends StatefulWidget {
  const AvailablePaymentMethodsView({super.key});

  @override
  State<AvailablePaymentMethodsView> createState() =>
      _AvailablePaymentMethodsViewState();
}

class _AvailablePaymentMethodsViewState
    extends State<AvailablePaymentMethodsView> {
  late Future<(List<Json>, Json)?> _payment = _load();

  Future<(List<Json>, Json)?> _load() async {
    if (await DemoAccountStore.restoreSession() == null) return null;
    final results = await Future.wait([
      customerApi.request('/orders/payment-methods', authenticated: true),
      loadPaymentPreferences(),
    ]);
    return (records(results.first), object(results.last));
  }

  Future<void> _refresh() async {
    setState(() => _payment = _load());
    try {
      await _payment;
    } catch (_) {
      // The screen presents a retry action.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor:
          WorkspacePalette.canvas(context, const Color(0xFFF7F8FA)),
      appBar: PremiumAppBar(title: 'Payment Methods'.tr, showBackButton: true),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: FutureBuilder<(List<Json>, Json)?>(
              future: _payment,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _refresh,
                      child: const Text(
                          'Unable to load payment methods. Try again'),
                    ),
                  );
                }
                final data = snapshot.data;
                if (data == null) {
                  return Center(
                    child: TextButton(
                      onPressed: () async {
                        await Get.toNamed('/login');
                        if (mounted) await _refresh();
                      },
                      child: const Text('Sign in to manage payment methods'),
                    ),
                  );
                }
                final (methods, preferences) = data;
                final online = methods.firstWhereOrNull(
                    (method) => field(method, 'id') == 'RAZORPAY');
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: AppColors.buttonGradient,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: WorkspacePalette.surfaceShadows(context),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.account_balance_wallet_outlined,
                                size: 32, color: Colors.white),
                            const SizedBox(height: 12),
                            Text('Payment methods',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                )),
                            const SizedBox(height: 8),
                            const Text(
                                'Choose the payment option selected when you check out.',
                                style: TextStyle(color: Colors.white)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _PaymentPreferenceForm(
                        preferences: preferences,
                        online: online,
                      ),
                      if (online != null) ...[
                        const SizedBox(height: 16),
                        _AddCardForm(testMode: online['testMode'] == true),
                      ],
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => showPaymentGuidelines(context),
                          icon: const Icon(Icons.shield_outlined),
                          label: const Text('RBI & NPCI payment guidelines'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentPreferenceForm extends StatefulWidget {
  const _PaymentPreferenceForm({
    required this.preferences,
    required this.online,
  });

  final Json preferences;
  final Json? online;

  @override
  State<_PaymentPreferenceForm> createState() => _PaymentPreferenceFormState();
}

class _PaymentPreferenceFormState extends State<_PaymentPreferenceForm> {
  final _form = GlobalKey<FormState>();
  late final _upi =
      TextEditingController(text: field(widget.preferences, 'upiId'));
  late String _default = field(widget.preferences, 'paymentDefault');
  String? _choice;
  bool _saving = false;

  @override
  void dispose() {
    _upi.dispose();
    super.dispose();
  }

  Future<void> _save(String choice) async {
    if (_saving || !(_form.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final preferences =
          await savePaymentPreferences(choice, upiId: _upi.text.trim());
      if (!mounted) return;
      setState(() => _default = field(preferences, 'paymentDefault'));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment preferences saved.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to save preferences. $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.online != null;
    final options = online ? paymentLabels : {'COD': paymentLabels['COD']!};
    final choice =
        _choice ?? (options.containsKey(_default) ? _default : 'COD');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: WorkspacePalette.panel(context, radius: 20),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Checkout preferences',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(paymentLabels.containsKey(_default)
                ? 'Default: ${paymentLabels[_default]}'
                : 'No default selected'),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: choice,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Default payment method',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final entry in options.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged:
                  _saving ? null : (value) => setState(() => _choice = value),
            ),
            if (online) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _upi,
                enabled: !_saving,
                maxLength: 128,
                autocorrect: false,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'UPI ID (optional)',
                  hintText: 'name@bank',
                  border: OutlineInputBorder(),
                  helperText:
                      'Saved as a reference. Authorise the payment in your UPI app.',
                  helperMaxLines: 2,
                ),
                validator: (input) {
                  final value = input?.trim() ?? '';
                  if (value.length > 128 ||
                      (value.isNotEmpty && !upiIdPattern.hasMatch(value))) {
                    return 'Enter a valid UPI ID, for example name@bank.';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : () => _save(choice),
              child: Text(_saving ? 'Saving…' : 'Save preferences'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCardForm extends StatefulWidget {
  const _AddCardForm({required this.testMode});

  final bool testMode;

  @override
  State<_AddCardForm> createState() => _AddCardFormState();
}

class _AddCardFormState extends State<_AddCardForm> {
  final _form = GlobalKey<FormState>();
  String? _type;

  void _continue() {
    if (!_form.currentState!.validate()) return;
    if (customerApi.cartCount > 0) {
      Get.toNamed('/checkout', arguments: {'paymentMethod': _type});
    } else {
      Get.toNamed('/search', arguments: {'browseAll': true});
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = customerApi.cartCount > 0;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: WorkspacePalette.panel(context, radius: 20),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add a card', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Enter your card number, expiry date and CVV in Razorpay Checkout. '
              'If Save card is available, you can choose it during payment.',
            ),
            if (widget.testMode) ...[
              const SizedBox(height: 8),
              Text('Test mode · Use a Razorpay test card.',
                  style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Card type',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final type in cardPaymentMethods)
                  DropdownMenuItem(
                      value: type, child: Text(paymentLabels[type]!)),
              ],
              onChanged: (value) => _type = value,
              validator: (value) =>
                  value == null ? 'Select credit or debit card.' : null,
            ),
            if (!hasItems) ...[
              const SizedBox(height: 10),
              const Text('Add an item to your cart to open card checkout.'),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _continue,
                  icon: Icon(hasItems
                      ? Icons.credit_card_outlined
                      : Icons.shopping_bag_outlined),
                  label: Text(
                      hasItems ? 'Continue to checkout' : 'Browse products'),
                ),
                TextButton.icon(
                  onPressed: () => _openPaymentResource(
                      context, 'https://razorpay.com/flashcheckout/manage/'),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Manage saved cards'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showPaymentGuidelines(BuildContext context) => showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: const Icon(Icons.shield_outlined),
        title: const Text('RBI & NPCI payment guidelines'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'RBI card tokenisation rules require your consent and additional authentication from your card issuer when saving a card. Enter card details only in the payment provider’s checkout.',
              ),
              TextButton(
                onPressed: () => _openPaymentResource(dialog,
                    'https://www.rbi.org.in/scripts/BS_CircularIndexDisplay.aspx?Id=12159'),
                child: const Text('Read the RBI circular'),
              ),
              const Text(
                'NPCI advises keeping your UPI PIN private. Enter it only in your UPI app when authorising a payment.',
              ),
              TextButton(
                onPressed: () => _openPaymentResource(
                    dialog, 'https://www.npci.org.in/what-we-do/upi/faqs'),
                child: const Text('Read the NPCI UPI FAQs'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Close'),
          ),
        ],
      ),
    );

Future<void> _openPaymentResource(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // Use the same feedback if the browser is unavailable.
  }
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    const SnackBar(content: Text('Unable to open the link.')),
  );
}
