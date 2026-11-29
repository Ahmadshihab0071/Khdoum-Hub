import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/providers/auth_provider.dart';
import '../constants/app_assets.dart';
import '../theme/colors.dart';
import '../theme/text_styles.dart';
import 'khdoum_ui.dart';

enum HubSection { shipments, shelves }

/// Compact navy bar (logo, signed-in user, Shipments / Shelves / Logout)
/// that sits under the page title — the former sidebar of the preview.
class KhdoumTopBar extends StatelessWidget {
  const KhdoumTopBar({super.key, required this.current, this.onBeforeNavigate});

  final HubSection current;

  /// Runs before leaving the screen (e.g. to persist the map camera).
  final VoidCallback? onBeforeNavigate;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final showUser = width >= KBreakpoints.tablet;
    final iconsOnly = width < KBreakpoints.phone;
    final auth = context.watch<AuthProvider>();

    void go(String routeName) {
      onBeforeNavigate?.call();
      context.goNamed(routeName);
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      decoration: BoxDecoration(color: kDeepNavy, borderRadius: BorderRadius.circular(22)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: 'Khdoummmmmmmmmmm',
                child: SvgPicture.asset(AppAssets.logoOnNavy, height: iconsOnly ? 28 : 34),
              ),
              if (showUser) ...[const SizedBox(width: 14), _UserChip(auth: auth)],
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _NavPill(
                label: 'Shipments',
                iconsOnly: iconsOnly,
                selected: current == HubSection.shipments,
                icon: (c) => BrandIcon(AppAssets.shipments, size: 20, color: c),
                onTap: () => go('shipments'),
              ),
              const SizedBox(width: 4),
              _NavPill(
                label: 'Shelves',
                iconsOnly: iconsOnly,
                selected: current == HubSection.shelves,
                icon: (c) => ShelfGlyph(size: 20, color: c),
                onTap: () => go('shelves'),
              ),

              const SizedBox(width: 4),
              _NavPill(
                label: 'Logout',
                iconsOnly: iconsOnly,
                selected: false,
                icon: (c) => BrandIcon(AppAssets.logout, size: 19, color: c),
                onTap: () {
                  onBeforeNavigate?.call();
                  context.read<AuthProvider>().logout();
                  context.goNamed('login');
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UserChip extends StatelessWidget {
  const _UserChip({required this.auth});

  final AuthProvider auth;

  @override
  Widget build(BuildContext context) {
    final user = auth.hubUser;
    final fullName = user == null ? '' : '${user.firstName} ${user.lastName}'.trim();
    final name = fullName.isEmpty ? 'Hub staff' : fullName;
    final hub = auth.selectedHubName;

    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      padding: const EdgeInsets.fromLTRB(5, 5, 16, 5),
      decoration: BoxDecoration(color: kNavy2, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InitialAvatar(text: name, size: 36),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.strong(fontSize: 16, color: kCream).copyWith(height: 1.1),
                ),
                if (hub.isNotEmpty)
                  Text(
                    hub.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.eyebrow(fontSize: 10, color: kSacredOrange),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavPill extends StatelessWidget {
  const _NavPill({required this.label, required this.selected, required this.icon, required this.onTap, required this.iconsOnly});

  final String label;
  final bool selected;
  final bool iconsOnly;
  final Widget Function(Color color) icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? kDeepNavy : kCream;
    return Tooltip(
      message: iconsOnly ? label : '',
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? kSacredOrange : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: kNavy2,
            child: SizedBox(
              height: 46,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: iconsOnly ? 13 : 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 20, height: 20, child: Center(child: icon(fg))),
                    if (!iconsOnly) ...[
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: AppTextStyles.label(
                          fontSize: 18,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                        ).copyWith(color: fg),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
