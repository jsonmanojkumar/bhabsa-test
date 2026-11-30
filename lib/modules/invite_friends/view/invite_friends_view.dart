import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/style/app_colors.dart';
import '../../../shared/style/workspace_palette.dart';
import '../../../shared/widgets/premium_app_bar.dart';
import '../controller/invite_friends_controller.dart';

class InviteFriendsView extends GetView<InviteFriendsController> {
  const InviteFriendsView({super.key, this.pointsOnly = false});

  final bool pointsOnly;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;
    final supportsContacts = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    return Scaffold(
      backgroundColor:
          WorkspacePalette.canvas(context, const Color(0xFFF7F8FA)),
      appBar: isMobileLayout
          ? PremiumAppBar(
              title: pointsOnly ? 'Loyalty points' : 'Refer & Earn',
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
          : PremiumAppBar(
              title: pointsOnly ? 'Loyalty points' : 'Refer & Earn',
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
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Obx(() {
              if (controller.loading.value) {
                return const CircularProgressIndicator();
              }
              if (controller.error.value case final error?) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(error, textAlign: TextAlign.center),
                      TextButton(
                        onPressed: controller.load,
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                );
              }
              final rewards = controller.rewards.value ?? const {};
              final progress =
                  _ReferralProgress(rewards: rewards, showBalance: !pointsOnly);
              final canInvite = controller.referralCode.isNotEmpty;
              final inviting = supportsContacts && controller.inviting.value;

              return ListView(
                padding: EdgeInsets.all(isMobileLayout ? 16 : 28),
                children: [
                  if (pointsOnly) ...[
                    _PointsBalance(points: rewards['points'] ?? 0),
                    const SizedBox(height: 16),
                    progress,
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: () => Get.toNamed('/referAndEarn'),
                        icon: const Icon(Icons.card_giftcard_outlined),
                        label: const Text('Refer a friend'),
                      ),
                    ),
                  ] else ...[
                    _ReferralHero(
                        points: rewards['pointsPerReferral'] as num? ?? 0),
                    const SizedBox(height: 16),
                    LayoutBuilder(builder: (context, constraints) {
                      final invite = _InviteCard(
                        code: controller.referralCode,
                        onCopy: canInvite ? controller.copyReferralCode : null,
                        onShare: canInvite
                            ? (origin) =>
                                controller.shareReferralCode(origin: origin)
                            : null,
                        showContacts: supportsContacts,
                        inviting: inviting,
                        onInvite: canInvite && !inviting
                            ? controller.inviteFromContacts
                            : null,
                      );
                      if (constraints.maxWidth < 660) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            invite,
                            const SizedBox(height: 16),
                            progress
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: invite),
                          const SizedBox(width: 16),
                          Expanded(flex: 5, child: progress),
                        ],
                      );
                    }),
                  ],
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _PointsBalance extends StatelessWidget {
  const _PointsBalance({required this.points});

  final Object points;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.buttonGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: WorkspacePalette.surfaceShadows(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.stars_outlined, size: 32, color: Colors.white),
          const SizedBox(height: 16),
          Text('Points balance',
              style: text.titleMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          Text('$points points',
              style: text.headlineLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              )),
        ],
      ),
    );
  }
}

class _ReferralHero extends StatelessWidget {
  const _ReferralHero({required this.points});

  final num points;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.buttonGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: WorkspacePalette.surfaceShadows(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.card_giftcard_rounded,
                  size: 30, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            points > 0
                ? 'Earn $points points per referral'
                : 'Invite friends to Bhabsa',
            style: text.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            points > 0
                ? 'Share your code. You earn points after your friend signs up with it and receives their first order.'
                : 'Friends can sign up with your code. Referral points are currently disabled.',
            style: text.bodyMedium?.copyWith(color: Colors.white, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.code,
    required this.onCopy,
    required this.onShare,
    required this.showContacts,
    required this.inviting,
    required this.onInvite,
  });

  final String code;
  final VoidCallback? onCopy;
  final ValueChanged<Rect?>? onShare;
  final bool showContacts;
  final bool inviting;
  final VoidCallback? onInvite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: WorkspacePalette.panel(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Your referral code', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),
          Container(
            padding:
                const EdgeInsets.only(left: 14, right: 4, top: 4, bottom: 4),
            decoration: BoxDecoration(
              color: WorkspacePalette.field(context, const Color(0xFFF5F6FA)),
              border:
                  Border.all(color: WorkspacePalette.surfaceBorder(context)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SelectableText(
                    code.isEmpty ? 'Code unavailable' : code,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Copy code',
                  color: theme.colorScheme.onSurface,
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (context) => FilledButton.icon(
              style: FilledButton.styleFrom(shape: actionShape),
              clipBehavior: Clip.antiAlias,
              onPressed: onShare == null
                  ? null
                  : () {
                      final box = context.findRenderObject() as RenderBox?;
                      onShare?.call(box == null
                          ? null
                          : box.localToGlobal(Offset.zero) & box.size);
                    },
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Share referral'),
            ),
          ),
          if (showContacts) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(shape: actionShape),
              onPressed: onInvite,
              icon: const Icon(Icons.contacts_outlined),
              label:
                  Text(inviting ? 'Opening contacts…' : 'Invite from contacts'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReferralProgress extends StatelessWidget {
  const _ReferralProgress({required this.rewards, required this.showBalance});

  final Map<String, dynamic> rewards;
  final bool showBalance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: WorkspacePalette.panel(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Referral activity', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (showBalance) ...[
            _RewardStat(
                icon: Icons.stars_outlined,
                label: 'Points balance',
                value: rewards['points']),
            const Divider(height: 1),
          ],
          _RewardStat(
              icon: Icons.person_add_alt_1_outlined,
              label: 'Friends registered',
              value: rewards['registered']),
          const Divider(height: 1),
          _RewardStat(
              icon: Icons.local_shipping_outlined,
              label: 'Friends with a delivered order',
              value: rewards['qualified']),
        ],
      ),
    );
  }
}

class _RewardStat extends StatelessWidget {
  const _RewardStat(
      {required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 21, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          const SizedBox(width: 8),
          Text(
            '${value ?? 0}',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
