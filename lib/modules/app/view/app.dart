import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_pages.dart';
import '../../../shared/demo/demo_account_store.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openStorefront());
  }

  Future<void> _openStorefront() async {
    final user = await DemoAccountStore.restoreSession();
    if (!mounted) return;
    final routes = AppRoutes();
    Get.offNamed(user == null ? routes.login : routes.home);
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}
