import 'package:flutter/material.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/style/workspace_palette.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class ContactUsForm extends StatefulWidget {
  const ContactUsForm({super.key});

  @override
  State<ContactUsForm> createState() => _ContactUsFormState();
}

class _ContactUsFormState extends State<ContactUsForm>
    with AutomaticKeepAliveClientMixin {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _phonePattern = RegExp(r'^\+?[0-9][0-9 ()-]{5,18}[0-9]$');
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;
  String? _error;
  String? _reference;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final api = customerApi;
    if (!api.ready.value) {
      await api.ready.stream.firstWhere((ready) => ready, orElse: () => false);
    }
    if (!mounted) return;
    final account = api.account.value ?? {};
    if (_name.text.isEmpty) {
      _name.text = [field(account, 'firstName'), field(account, 'lastName')]
          .where((part) => part.isNotEmpty)
          .join(' ');
    }
    if (_email.text.isEmpty) _email.text = field(account, 'email');
    final phone = field(account, 'phone');
    if (_phone.text.isEmpty && _phonePattern.hasMatch(phone)) {
      _phone.text = phone;
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _email, _phone, _subject, _message]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
      _reference = null;
    });
    try {
      final data = object(await customerApi.request(
        '/contact-us',
        method: 'POST',
        body: {
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
          'subject': _subject.text.trim(),
          'message': _message.text.trim(),
        },
      ));
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      setState(() => _reference = field(data, 'id'));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is StoreException
            ? error.toString()
            : 'Could not send your message. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: AppColors.buttonGradient,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: WorkspacePalette.surfaceShadows(context),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.support_agent_rounded,
                          size: 32, color: Colors.white),
                      const SizedBox(height: 10),
                      Text('Get in touch',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          )),
                      const SizedBox(height: 6),
                      const Text(
                          'Tell us what you need help with. We’ll use your email to respond.',
                          style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: WorkspacePalette.panel(context, radius: 20),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Send a message',
                            style: theme.textTheme.titleLarge),
                        const SizedBox(height: 14),
                        LayoutBuilder(builder: (context, constraints) {
                          final name = _input(_name, 'Full name',
                              autoFill: AutofillHints.name, maxLength: 255);
                          final email = _input(_email, 'Email',
                              keyboard: TextInputType.emailAddress,
                              autoFill: AutofillHints.email,
                              maxLength: 255,
                              check: (value) => _emailPattern.hasMatch(value)
                                  ? null
                                  : 'Enter a valid email address.');
                          if (constraints.maxWidth < 540) {
                            return Column(children: [name, email]);
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: name),
                              const SizedBox(width: 12),
                              Expanded(child: email),
                            ],
                          );
                        }),
                        _input(_phone, 'Phone (optional)',
                            keyboard: TextInputType.phone,
                            autoFill: AutofillHints.telephoneNumber,
                            maxLength: 20,
                            requiredField: false,
                            check: (value) => _phonePattern.hasMatch(value)
                                ? null
                                : 'Enter a valid phone number.'),
                        _input(_subject, 'Subject', maxLength: 255),
                        _input(_message, 'Message',
                            maxLength: 4000,
                            lines: 5,
                            keyboard: TextInputType.multiline),
                        if (_error != null)
                          Semantics(
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(_error!,
                                  style: TextStyle(
                                      color: theme.colorScheme.error)),
                            ),
                          ),
                        if (_reference case final reference?)
                          Semantics(
                            liveRegion: true,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(reference.isEmpty
                                  ? 'Message sent.'
                                  : 'Message sent. Reference MSG-$reference.'),
                            ),
                          ),
                        FilledButton.icon(
                          onPressed: _sending ? null : _send,
                          icon: _sending
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.send_outlined),
                          label: Text(_sending ? 'Sending…' : 'Send message'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    required int maxLength,
    bool requiredField = true,
    int lines = 1,
    String? autoFill,
    TextInputType? keyboard,
    String? Function(String)? check,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          enabled: !_sending,
          maxLength: maxLength,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 8,
          keyboardType: keyboard,
          textInputAction:
              lines == 1 ? TextInputAction.next : TextInputAction.newline,
          autofillHints: autoFill == null ? null : [autoFill],
          decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: lines > 1,
            border: const OutlineInputBorder(),
            counterText: lines == 1 ? '' : null,
          ),
          validator: (input) {
            final value = input?.trim() ?? '';
            return value.isEmpty
                ? (requiredField ? 'Enter ${label.toLowerCase()}.' : null)
                : check?.call(value);
          },
        ),
      );
}
