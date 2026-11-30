import '../../storefront/legacy_api.dart';
import '../../storefront/store_api.dart' show field;
import '../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../modules/app/controller/app_controller.dart';
import '../../modules/cart/controller/cart_controller.dart';
import '../../modules/search/controller/search_controller.dart'
    as app_search_controller;
import '../style/app_colors.dart';
import 'common_app_drawer.dart';

// These actions are used by the profile popup menu.
enum _AccountMenuAction { profile, login, orders, logout }

/// Shared header used across the storefront.
///
/// This widget keeps the brand, search, drawer, and account actions in one
/// reusable layout. The responsive logic decides whether the compact mobile
/// version or the wide web/tablet version should be shown.
class PremiumAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final double elevation;
  final Color? backgroundColor;
  final bool isSearchPageStyle;
  final bool showNotificationButton;
  final bool showCartButton;
  final bool showCartItemCount;
  final bool showMenuButton;
  final bool showProfileMenu;
  final bool showBrandLogo;
  final bool showSearchField;
  final bool showSearchIconButton;

  const PremiumAppBar({
    super.key,
    required this.title,
    this.showBackButton = true,
    this.onBackPressed,
    this.actions,
    this.leading,
    this.centerTitle = false,
    this.elevation = 2,
    this.backgroundColor,
    this.isSearchPageStyle = false,
    this.showNotificationButton = true,
    this.showCartButton = true,
    this.showCartItemCount = false,
    this.showMenuButton = true,
    this.showProfileMenu = true,
    this.showBrandLogo = true,
    this.showSearchField = true,
    this.showSearchIconButton = true,
  });

  @override
  State<PremiumAppBar> createState() => _PremiumAppBarState();

  static const toolbarHeight = 72.0;

  @override
  Size get preferredSize => const Size.fromHeight(toolbarHeight);
}

class _PremiumAppBarState extends State<PremiumAppBar> {
  int _suggestionRequest = 0;

  // Open the app drawer if the page already has one. Otherwise, show a floating
  // version of the same drawer as a dialog for the compact header layout.
  void _openDrawerIfAvailable(BuildContext context) {
    final scaffold = Scaffold.maybeOf(context);
    if (scaffold != null && scaffold.hasDrawer) {
      scaffold.openDrawer();
      return;
    }
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close navigation menu',
      barrierColor: AppColors.black.withValues(alpha: 0.42),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) =>
          const Align(
        alignment: Alignment.centerLeft,
        child: CommonAppDrawer(panelMode: true),
      ),
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final slide =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero)
              .animate(slide),
          child: child,
        );
      },
    );
  }

  // Back should work normally when a route exists, otherwise return home.
  void _handleSafeBack(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    Get.offAllNamed('/home');
  }

  // Generic icon action used by cart, menu, notification and other header tools.
  Widget _buildActionButton({
    required IconData icon,
    required VoidCallback onPressed,
    int badge = 0,
    Color? iconColor,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppColors.buttonRadius),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: WorkspacePalette.surface(context, AppColors.white),
          borderRadius: BorderRadius.circular(AppColors.buttonRadius),
          border: Border.all(
              color: WorkspacePalette.outline(context, AppColors.divider)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon,
                color: iconColor ?? Theme.of(context).colorScheme.primary,
                size: 20),
            Positioned(
              top: -7,
              right: -8,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: badge <= 0
                    ? const SizedBox.shrink()
                    : Container(
                        key: ValueKey(badge),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          border: Border.all(color: Colors.white),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        constraints:
                            const BoxConstraints(minWidth: 19, minHeight: 19),
                        alignment: Alignment.center,
                        child: Text(
                          badge > 99 ? '99+' : badge.toString(),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Profile menu with login, orders, and logout actions.
  Widget _buildAccountMenu() {
    return PopupMenuButton<_AccountMenuAction>(
      tooltip: 'Account menu',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 10),
      color: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 18,
      shadowColor: AppColors.black.withValues(alpha: 0.12),
      constraints: const BoxConstraints(minWidth: 230, maxWidth: 260),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: WorkspacePalette.outline(context, AppColors.divider),
            width: 1),
      ),
      onSelected: _handleAccountAction,
      itemBuilder: (context) {
        final user = customerApi.account.value ?? {};
        final signedIn = customerApi.userId != 0;
        final name = [field(user, 'firstName'), field(user, 'lastName')]
            .where((word) => word.isNotEmpty)
            .join(' ');
        final image = customerApi.image(user['profileImage']);
        return [
          PopupMenuItem<_AccountMenuAction>(
            value: signedIn
                ? _AccountMenuAction.profile
                : _AccountMenuAction.login,
            height: 72,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:
                    WorkspacePalette.surface(context, const Color(0xFFF5F7FF)),
                borderRadius: BorderRadius.circular(AppColors.buttonRadius),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    foregroundColor:
                        Theme.of(context).colorScheme.onPrimaryContainer,
                    foregroundImage: image.isEmpty ? null : NetworkImage(image),
                    onForegroundImageError: image.isEmpty ? null : (_, __) {},
                    child: const Icon(Icons.person_outline_rounded, size: 21),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(signedIn && name.isNotEmpty ? name : 'My Account',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: WorkspacePalette.text(
                                    context, AppColors.black1),
                                fontSize: 13,
                                fontWeight: FontWeight.w700)),
                        Text(signedIn ? 'View profile' : 'Sign in',
                            style: TextStyle(
                                color: WorkspacePalette.muted(
                                    context, AppColors.black2),
                                fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const PopupMenuDivider(height: 1),
          if (signedIn) ...[
            _accountMenuItem(
                action: _AccountMenuAction.orders,
                icon: Icons.receipt_long_outlined,
                label: 'My Orders'),
            _accountMenuItem(
                action: _AccountMenuAction.logout,
                icon: Icons.logout_rounded,
                label: 'Log out',
                isDestructive: true),
          ],
        ];
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: WorkspacePalette.surface(context, AppColors.white),
          borderRadius: BorderRadius.circular(AppColors.buttonRadius),
          border: Border.all(
              color: WorkspacePalette.outline(context, AppColors.divider)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary1.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(Icons.person_outline_rounded,
            color: Theme.of(context).colorScheme.primary, size: 20),
      ),
    );
  }

  // Builds each row inside the profile popup.
  PopupMenuItem<_AccountMenuAction> _accountMenuItem({
    required _AccountMenuAction action,
    required IconData icon,
    required String label,
    bool isDestructive = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    final color = isDestructive ? colors.error : colors.onSurface;
    return PopupMenuItem<_AccountMenuAction>(
      value: action,
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 11),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // Route handling for profile menu actions.
  void _handleAccountAction(_AccountMenuAction action) {
    switch (action) {
      case _AccountMenuAction.profile:
        Get.toNamed('/profile');
      case _AccountMenuAction.login:
        Get.toNamed('/login');
      case _AccountMenuAction.orders:
        Get.toNamed('/myOrders');
      case _AccountMenuAction.logout:
        final appController = Get.isRegistered<AppController>()
            ? Get.find<AppController>()
            : Get.put(AppController());
        appController.logoutConfirm();
    }
  }

  void _submitSearchQuery(String rawQuery) {
    final query = rawQuery.trim();
    final route = Uri.tryParse(Get.currentRoute)?.path ?? Get.currentRoute;
    final isSearch = route == '/search';
    if (isSearch) {
      app_search_controller.SearchController.ensureInitialized()
          .searchFromHeader(query);
      return;
    }
    Get.toNamed('/search',
        parameters: {if (query.isNotEmpty) 'q': query},
        arguments: {'headerSearch': true});
  }

  // Reusable storefront logo used in all header variations.
  Widget _buildBrandLogo({
    required double width,
    required double height,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
  }) {
    return Padding(
      padding: padding,
      child: SizedBox(
        width: width,
        child: InkWell(
          onTap: () {
            Get.offAllNamed('/home');
          },
          child: Image.asset(
            'assets/logo/logo-400x180.png',
            height: height,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  // Shared UI for the search field; the layout is adjusted for compact mobile use.
  Widget _buildSearchInput({
    required TextEditingController fieldController,
    required FocusNode focusNode,
    required bool isCompact,
    required bool showSearchButton,
    required ValueChanged<String> onSubmitted,
    required VoidCallback onClear,
    required Widget recentSearches,
  }) {
    final hasValue = fieldController.text.trim().isNotEmpty;
    final hintText = isCompact
        ? 'Search products...'
        : 'Search for products, brands, and more...';

    return Container(
      height: isCompact ? 44 : 48,
      decoration: BoxDecoration(
        color: WorkspacePalette.surface(context, Colors.white),
        borderRadius: BorderRadius.circular(AppColors.buttonRadius),
        border: Border.all(
          color: WorkspacePalette.outline(context, const Color(0xFFCBD5E1)),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            Icons.search_rounded,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: fieldController,
              focusNode: focusNode,
              onSubmitted: onSubmitted,
              onTapOutside: (_) => focusNode.unfocus(),
              style: TextStyle(
                fontSize: 14,
                color: WorkspacePalette.text(context, Color(0xFF111827)),
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: WorkspacePalette.muted(context, Color(0xFF475569)),
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  vertical: isCompact ? 12 : 14,
                ),
                isDense: true,
                suffixIcon: hasValue
                    ? IconButton(
                        splashRadius: 18,
                        tooltip: 'Clear search',
                        icon: Icon(
                          Icons.clear_rounded,
                          size: 18,
                          color: WorkspacePalette.muted(
                              context, Color(0xFF475569)),
                        ),
                        onPressed: onClear,
                      )
                    : recentSearches,
              ),
            ),
          ),
          if (showSearchButton) ...[
            const SizedBox(width: 10),
            Container(
              height: isCompact ? 42 : 48,
              margin: const EdgeInsets.only(right: 6),
              child: ElevatedButton(
                onPressed: () => onSubmitted(fieldController.text),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.buttonColor,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 18 : 22,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppColors.buttonRadius),
                  ),
                ),
                child: Text(
                  'Search',
                  style: TextStyle(
                    fontSize: isCompact ? 15 : 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Autocomplete + input box wrapped into one helper for simplicity and reuse.
  Widget _buildSearchAutocomplete({
    required app_search_controller.SearchController searchController,
    required bool isCompact,
    required bool showSearchButton,
  }) {
    return LayoutBuilder(builder: (context, fieldConstraints) {
      return Autocomplete<String>(
        initialValue: TextEditingValue(
            text: Get.currentRoute.startsWith('/search')
                ? searchController.searchQuery.value
                : ''),
        optionsBuilder: (TextEditingValue value) async {
          final request = ++_suggestionRequest;
          final query = value.text.trim();
          if (query.length >= 2) {
            await Future<void>.delayed(const Duration(milliseconds: 220));
          }
          if (!mounted || request != _suggestionRequest) {
            return const <String>[];
          }
          return searchController.autocompleteOptions(query);
        },
        onSelected: (value) {
          FocusManager.instance.primaryFocus?.unfocus();
          _submitSearchQuery(value);
        },
        fieldViewBuilder: (
          BuildContext context,
          TextEditingController fieldController,
          FocusNode focusNode,
          VoidCallback onFieldSubmitted,
        ) {
          return ValueListenableBuilder<TextEditingValue>(
            valueListenable: fieldController,
            builder: (context, value, _) {
              return _buildSearchInput(
                fieldController: fieldController,
                focusNode: focusNode,
                isCompact: isCompact,
                showSearchButton: showSearchButton,
                onSubmitted: (input) {
                  focusNode.unfocus();
                  _submitSearchQuery(input);
                },
                recentSearches: Obx(() {
                  final recent = searchController.recentSearches.toList();
                  if (recent.isEmpty) return const SizedBox.shrink();
                  return PopupMenuButton<String>(
                    tooltip: 'Recent searches',
                    icon: const Icon(Icons.history_rounded, size: 19),
                    onSelected: (value) {
                      fieldController.text = value;
                      focusNode.unfocus();
                      _submitSearchQuery(value);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem<String>(
                          enabled: false, child: Text('Recent searches')),
                      for (final entry in recent)
                        PopupMenuItem<String>(value: entry, child: Text(entry)),
                    ],
                  );
                }),
                onClear: () {
                  fieldController.clear();
                  if (Get.currentRoute.startsWith('/search')) {
                    searchController.clearSearch();
                  }
                  focusNode.requestFocus();
                },
              );
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(AppColors.buttonRadius),
              color: WorkspacePalette.surface(context, AppColors.white),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: 220, maxWidth: fieldConstraints.maxWidth),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final option = options.elementAt(index);
                    final highlighted =
                        AutocompleteHighlightedOption.of(context) == index;
                    return InkWell(
                      onTap: () => onSelected(option),
                      child: Container(
                        color: highlighted
                            ? Theme.of(context).colorScheme.surfaceContainerHigh
                            : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Text(
                          option,
                          style: TextStyle(
                            color: WorkspacePalette.text(
                                context, AppColors.black1),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      );
    });
  }

  // One common responsive header for mobile, tablet, and web.
  // The search bar stays visible on web/tablet while the mobile layout can switch to
  // a compact icon-only search button when the screen is tight.
  Widget _buildResponsiveHeader(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    final isTabletLayout = screenWidth >= 700 && screenWidth < 1100;
    final currentRoute = Get.currentRoute.toLowerCase();
    final isSearchPageByTitle = widget.title.toLowerCase() == 'search';
    final isSearchPageMobile = isMobileLayout &&
        (currentRoute.contains('search') || isSearchPageByTitle);
    final showSearchIconOnly =
        isMobileLayout && !isSearchPageMobile && widget.showSearchIconButton;
    final showSearchField =
        widget.showSearchField && (!isMobileLayout || isSearchPageMobile);

    final actionButtons = <Widget>[];
    if (!isSearchPageMobile && widget.showNotificationButton) {
      actionButtons.add(
        _buildActionButton(
          icon: Icons.notifications_none_rounded,
          onPressed: () => Get.toNamed('/notifications'),
        ),
      );
      actionButtons.add(SizedBox(width: isMobileLayout ? 2 : 8));
    }
    if (!isSearchPageMobile && widget.showProfileMenu) {
      actionButtons.add(_buildAccountMenu());
      actionButtons.add(SizedBox(width: isMobileLayout ? 2 : 8));
    }
    if (widget.showCartButton) {
      Widget cartButton(int count) => Semantics(
            label: 'Cart, $count ${count == 1 ? 'item' : 'items'}',
            button: true,
            container: true,
            excludeSemantics: true,
            onTap: () => Get.toNamed('/cart'),
            child: _buildActionButton(
              icon: Icons.shopping_bag_outlined,
              badge: count,
              onPressed: () => Get.toNamed('/cart'),
            ),
          );
      actionButtons.add(widget.showCartItemCount
          ? Obx(() => cartButton(CartController.ensureInitialized().itemCount))
          : cartButton(0));
      actionButtons.add(SizedBox(width: isMobileLayout ? 2 : 8));
    }
    if (widget.showMenuButton) {
      actionButtons.add(
        Tooltip(
          message: 'Open navigation',
          child: _buildActionButton(
            icon: Icons.menu_rounded,
            iconColor: Theme.of(context).colorScheme.onSurface,
            onPressed: () => _openDrawerIfAvailable(context),
          ),
        ),
      );
    }
    if (widget.actions != null && widget.actions!.isNotEmpty) {
      actionButtons.addAll(widget.actions!);
    }

    if (showSearchIconOnly) {
      actionButtons.insert(0, _buildSearchIconButton());
      actionButtons.insert(1, SizedBox(width: isMobileLayout ? 2 : 8));
    }

    return Container(
      decoration: BoxDecoration(
        color: widget.backgroundColor ??
            WorkspacePalette.surface(context, Colors.white),
        boxShadow: WorkspacePalette.surfaceShadows(context),
        border: Border(
          bottom: BorderSide(color: WorkspacePalette.surfaceBorder(context)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: PremiumAppBar.toolbarHeight,
          child: Padding(
            padding:
                EdgeInsets.fromLTRB(4, 6, widget.showMenuButton ? 12 : 6, 6),
            child: NavigationToolbar(
              centerMiddle: true,
              middleSpacing: 8,
              leading: widget.leading ??
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.showBackButton)
                        IconButton(
                          onPressed: widget.onBackPressed ??
                              () => _handleSafeBack(context),
                          icon: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.primary1.withValues(alpha: 0.08),
                              borderRadius:
                                  BorderRadius.circular(AppColors.buttonRadius),
                            ),
                            child: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: AppColors.primary1, size: 16),
                          ),
                        )
                      else if (!widget.isSearchPageStyle)
                        const SizedBox(width: 6),
                      if (widget.showBrandLogo && !widget.isSearchPageStyle)
                        _buildBrandLogo(
                          width: isMobileLayout
                              ? (screenWidth < 420 ? 64 : 104)
                              : isTabletLayout
                                  ? 180
                                  : 210,
                          height: isMobileLayout
                              ? 34
                              : isTabletLayout
                                  ? 52
                                  : 52,
                          padding: const EdgeInsets.only(right: 8),
                        )
                      else if (!widget.showBrandLogo &&
                          !widget.isSearchPageStyle)
                        const SizedBox(width: 0),
                    ],
                  ),
              middle: showSearchField
                  ? ConstrainedBox(
                      constraints:
                          BoxConstraints(maxWidth: isMobileLayout ? 520 : 620),
                      child: _buildSearchAutocomplete(
                        searchController: app_search_controller.SearchController
                            .ensureInitialized(),
                        isCompact: isMobileLayout,
                        showSearchButton: !isMobileLayout,
                      ),
                    )
                  : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: actionButtons
                    .map((button) => Padding(
                          padding:
                              EdgeInsets.only(left: isMobileLayout ? 0 : 6),
                          child: button,
                        ))
                    .toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Search icon button used on compact mobile layouts.
  Widget _buildSearchIconButton({
    VoidCallback? onPressed,
  }) {
    return _buildShopAction(
      icon: Icons.search_rounded,
      onPressed: onPressed ?? () => _submitSearchQuery(''),
    );
  }

  // Small utility button for actions like cart, menu, and search shortcuts.
  Widget _buildShopAction({
    required IconData icon,
    int? badge,
    VoidCallback? onPressed,
  }) {
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: WorkspacePalette.surface(context, AppColors.white),
            borderRadius: BorderRadius.circular(AppColors.buttonRadius),
            border: Border.all(
                color: WorkspacePalette.outline(context, AppColors.divider)),
          ),
          child: Icon(icon,
              color: WorkspacePalette.text(context, const Color(0xFF0F172A)),
              size: 22),
        ),
        if (badge != null && badge > 0)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.buttonColor,
                shape: BoxShape.circle,
              ),
              child: Text(
                badge.toString(),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );

    if (onPressed == null) {
      return content;
    }

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppColors.buttonRadius),
      child: content,
    );
  }

  // Final entry point: all screen sizes go through the same shared header.
  @override
  Widget build(BuildContext context) {
    return _buildResponsiveHeader(context);
  }
}
