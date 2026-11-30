import 'package:flutter/material.dart';

import '../../../shared/utils/responsive_util.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../../../storefront/legacy_api.dart';
import '../../../storefront/store_api.dart';

class PrivacyPolicyView extends StatefulWidget {
  const PrivacyPolicyView({super.key, this.terms = false, this.about = false});

  final bool terms;
  final bool about;

  @override
  State<PrivacyPolicyView> createState() => _PrivacyPolicyViewState();
}

class _PrivacyPolicyViewState extends State<PrivacyPolicyView> {
  late Future<Json> _information = _load();

  Future<Json> _load() async => object(await customerApi.request(
      '/store/information/${widget.about ? 'about' : widget.terms ? 'terms' : 'privacy'}'));

  @override
  Widget build(BuildContext context) {
    final title = widget.about
        ? 'About us'
        : widget.terms
            ? 'Terms & Conditions'
            : 'Privacy Policy';
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    return Scaffold(
      appBar: isMobileLayout
          ? const PremiumAppBar(
              title: 'Profile',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: false,
              showSearchIconButton: true,
              showNotificationButton: false,
              showCartButton: false,
              showMenuButton: true,
              showProfileMenu: false,
            )
          : const PremiumAppBar(
              title: 'Profile',
              showBackButton: true,
              isSearchPageStyle: false,
              showBrandLogo: true,
              showSearchField: true,
              showSearchIconButton: true,
              showNotificationButton: true,
              showCartButton: true,
              showMenuButton: true,
              showProfileMenu: true,
            ),
      body: ResponsiveContent(
        addHorizontalPadding: true,
        child: FutureBuilder<Json>(
          future: _information,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                  child: TextButton(
                onPressed: () => setState(() => _information = _load()),
                child: const Text('Could not load this page. Try again'),
              ));
            }
            final page = snapshot.data ?? const {};
            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              children: [
                Text(page['title']?.toString() ?? title,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                SelectableText(page['text']?.toString() ??
                    'This page has not been published yet.'),
              ],
            );
          },
        ),
      ),
    );
  }
}
