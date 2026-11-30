import 'modules/settings/storefront_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'modules/settings/controller/theme_controller.dart';
import 'routes/app_pages.dart';
import 'storefront/store_api.dart';
import 'shared/demo/demo_account_store.dart';
import 'shared/style/app_style.dart';
import 'shared/style/workspace_palette.dart';
import 'shared/widgets/storefront_alert_host.dart';

class InitApp extends StatefulWidget {
  const InitApp({super.key});

  @override
  State<InitApp> createState() => _InitAppState();
}

class _InitAppState extends State<InitApp> {
  static const _darkButtonAccent = Color(0xFFFFB4AB);
  static final _buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppColors.buttonRadius));
  static final _primaryButton = FilledButton.styleFrom(
    backgroundColor: Colors.transparent,
    foregroundColor: AppColors.white,
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
    shape: _buttonShape,
  ).copyWith(
    backgroundBuilder: (context, states, child) =>
        states.contains(WidgetState.disabled)
            ? child!
            : Ink(
                decoration: BoxDecoration(
                  gradient: AppColors.buttonGradient,
                  borderRadius: _buttonShape.borderRadius,
                ),
                child: child),
  );

  static ButtonStyle _outlinedButton(Color color) => OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
        shape: _buttonShape,
      ).copyWith(
        backgroundBuilder: _secondaryButtonBackground,
        side: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.disabled)
                ? null
                : BorderSide(color: color, width: 1.5)),
      );

  static Widget _secondaryButtonBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    if (states.contains(WidgetState.disabled)) return child!;
    final opacity = Theme.of(context).brightness == Brightness.dark ? .24 : .06;
    return Ink(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AppColors.buttonGradient.begin,
          end: AppColors.buttonGradient.end,
          colors: AppColors.buttonGradient.colors
              .map((color) => color.withValues(alpha: opacity))
              .toList(),
        ),
      ),
      child: child,
    );
  }

  static ButtonStyle _textButton(Color color) =>
      TextButton.styleFrom(foregroundColor: color, shape: _buttonShape)
          .copyWith(backgroundBuilder: _secondaryButtonBackground);

  static CardThemeData _cardTheme(Color border, Color shadow) => CardThemeData(
        elevation: 3,
        shadowColor: shadow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: border),
        ),
      );

  late final StoreApi _api;
  late final Worker _accountWorker;
  int _lastAccount = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    if (!Get.isRegistered<ThemeController>()) {
      Get.put(ThemeController(), permanent: true);
    }
    _api = Get.isRegistered<StoreApi>()
        ? Get.find<StoreApi>()
        : Get.put(StoreApi(), permanent: true);
    DemoAccountStore.bind();
    _accountWorker = ever(_api.account, (_) => _syncPreferences());
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncPreferences());
  }

  Future<void> _syncPreferences() async {
    final id = _api.userId;
    if (id == _lastAccount) return;
    _lastAccount = id;
    if (id == 0) return;
    try {
      final values = object(
          await _api.request('/customer/preferences', authenticated: true));
      if (!mounted || _api.userId != id) return;
      final language = switch (values['language']) {
        'Hindi' => const Locale('hi', 'IN'),
        'Spanish' => const Locale('es', 'ES'),
        _ => const Locale('en', 'US'),
      };
      Get.updateLocale(language);
      if (values['theme'] case final String theme) {
        for (final mode in ThemeMode.values) {
          if (mode.name == theme) {
            await ThemeController.to.setMode(mode);
            break;
          }
        }
      }
    } catch (_) {
      // Local appearance still applies if preferences cannot be loaded.
    }
  }

  @override
  void dispose() {
    _accountWorker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      color: AppColors.white,
      defaultTransition: kIsWeb ? Transition.noTransition : Transition.fadeIn,
      debugShowCheckedModeBanner: false,
      translations: StorefrontTranslations(),
      locale: const Locale('en', 'US'),
      fallbackLocale: const Locale('en', 'US'),
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.white,
        cardTheme: _cardTheme(
          WorkspacePalette.lightBorder,
          WorkspacePalette.lightShadow,
        ).copyWith(color: AppColors.white),
        inputDecorationTheme: const InputDecorationTheme(
          fillColor: AppColors.white1,
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
              foregroundColor: AppColors.white, shape: _buttonShape),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(style: _primaryButton),
        filledButtonTheme: FilledButtonThemeData(style: _primaryButton),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: _outlinedButton(AppColors.buttonColor)),
        textButtonTheme: TextButtonThemeData(
          style: _textButton(AppColors.buttonColor),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: AppColors.white,
          surfaceTintColor: AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(15),
            ),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: AppColors.white,
          surfaceTintColor: AppColors.white,
          modalBackgroundColor: AppColors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary2,
          titleTextStyle: TextStyle(
            color: AppColors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
          elevation: 2,
          scrolledUnderElevation: 3,
          shadowColor: WorkspacePalette.lightShadow,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary1,
          surface: AppColors.white,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        cardTheme: _cardTheme(
          ColorScheme.fromSeed(
            seedColor: AppColors.primary1,
            brightness: Brightness.dark,
          ).outlineVariant,
          WorkspacePalette.darkShadow,
        ),
        iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(shape: _buttonShape)),
        elevatedButtonTheme: ElevatedButtonThemeData(style: _primaryButton),
        filledButtonTheme: FilledButtonThemeData(style: _primaryButton),
        outlinedButtonTheme:
            OutlinedButtonThemeData(style: _outlinedButton(_darkButtonAccent)),
        textButtonTheme: TextButtonThemeData(
          style: _textButton(_darkButtonAccent),
        ),
        scaffoldBackgroundColor: const Color(0xFF131216),
        inputDecorationTheme: const InputDecorationTheme(
          fillColor: Color(0xFF242329),
          filled: true,
          border: OutlineInputBorder(),
        ),
        dialogTheme: const DialogThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(15)),
          ),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary1,
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary2,
          titleTextStyle: TextStyle(
            color: AppColors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
          elevation: 2,
          scrolledUnderElevation: 3,
          shadowColor: WorkspacePalette.darkShadow,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      initialRoute: AppRoutes().home, // newHome
      getPages: AppPages().routes,
      builder: (context, child) => StorefrontAlertHost(
        api: _api,
        navigatorKey: Get.key,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
