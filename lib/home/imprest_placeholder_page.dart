import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:get_it/get_it.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:imprest_cash/shared/widgets/appbar.dart';
import 'package:imprest_cash/shared/wrappers/escape_pop_wrapper_v2.dart';

/// Placeholder for an Imprest page that is not built yet.
class ImprestPlaceholderPage extends StatelessWidget {
  const ImprestPlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final sessionStore = GetIt.I<HostSessionStore>();

    return EscapePoppableWrapperV2(
      child: ListenableBuilder(
        listenable: sessionStore,
        builder: (context, _) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppCustomAppbar(
              title: title,
              sessionLabel: sessionStore.sessionLabel,
            ),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Gap(8),
                  Text(
                    'This screen is not built yet.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: Colors.grey.shade600),
                  ),
                  const Gap(8),
                  Text(
                    'Use Back or Esc to return to the dashboard.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
