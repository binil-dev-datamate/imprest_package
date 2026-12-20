import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:imprest_cash/core/router/app_router.dart';

/// App bar for Imprest screens.
///
/// Exit belongs to the Accounting host overlay. Drill-down pages show a
/// back button on the left.
class AppCustomAppbar extends StatelessWidget implements PreferredSizeWidget {
  const AppCustomAppbar({
    super.key,
    required this.title,
    this.actions,
    this.titleStyle,
    this.showSelectionInfo = true,
    this.titleTooltip,
    this.sessionLabel = 'Waiting for session',
  });

  final String title;
  final String? titleTooltip;
  final List<Widget>? actions;
  final bool showSelectionInfo;
  final TextStyle? titleStyle;

  /// Company / branch / financial-year label from the host session.
  final String sessionLabel;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    // Prefer matchedLocation when under GoRouter; fall back so a missing
    // route state cannot blank the whole screen.
    String location = ImprestRoutes.home;
    try {
      location = GoRouterState.of(context).matchedLocation;
    } catch (_) {
      location = router?.routerDelegate.currentConfiguration.uri.path ??
          ImprestRoutes.home;
    }
    final canGoBack =
        location != ImprestRoutes.home && (router?.canPop() ?? false);

    return Material(
      color: Theme.of(context).appBarTheme.backgroundColor,
      elevation: 5,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      surfaceTintColor: Colors.transparent,
      child: Container(
        height: preferredSize.height,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
        ),
        child: Row(
          children: [
            if (canGoBack) ...[
              Focus(
                skipTraversal: true,
                child: IconButton(
                  tooltip: 'Back',
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                    minimumSize: const Size(32, 32),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  icon: Icon(
                    Icons.arrow_back,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: () {
                    if (router != null && router.canPop()) {
                      router.pop();
                    }
                  },
                ),
              ),
              const Gap(12),
            ],
            Expanded(
              child: Tooltip(
                message: titleTooltip ?? title,
                waitDuration: const Duration(milliseconds: 300),
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: titleStyle ??
                      Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (actions != null) ...actions!,
                if (showSelectionInfo)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      sessionLabel,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(60);
}
