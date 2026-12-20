// TEMP MOCK: remove during backend integration (with the rest of lib/mock).
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:imprest_cash/core/testing/imprest_semantic_ids.dart';
import 'package:imprest_cash/core/testing/semantics_id.dart';
import 'package:imprest_cash/mock/mock_imprest_server.dart';
import 'package:imprest_cash/mock/mock_personas.dart';
import 'package:imprest_cash/mock/mock_session.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Lets a tester switch the signed-in person and the data scenario while
/// the app runs on mock data. Shown only when mock mode is on.
class MockControlPanel extends StatelessWidget {
  const MockControlPanel({super.key, required this.onChanged});

  /// Called after the session changes, so the screen can reload.
  final VoidCallback onChanged;

  void _apply() {
    applyMockSession(GetIt.I<HostSessionStore>());
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return withSemanticsId(
      ImprestIds.homeMockPanel,
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: Colors.amber.shade50,
        child: Wrap(
          spacing: 16,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Mock data', style: TextStyle(fontWeight: FontWeight.bold)),
            ValueListenableBuilder<MockPersona>(
              valueListenable: MockControl.persona,
              builder: (context, persona, _) => Tooltip(
                message: persona.description,
                child: DropdownButton<MockPersona>(
                  value: persona,
                  isDense: true,
                  items: [
                    for (final p in MockPersonas.all) DropdownMenuItem(value: p, child: Text('Signed in as ${p.name}')),
                  ],
                  onChanged: (p) {
                    if (p == null) return;
                    MockControl.persona.value = p;
                    _apply();
                  },
                ),
              ),
            ),
            ValueListenableBuilder<MockScenario>(
              valueListenable: MockControl.scenario,
              builder: (context, scenario, _) => DropdownButton<MockScenario>(
                value: scenario,
                isDense: true,
                items: [for (final s in MockScenario.values) DropdownMenuItem(value: s, child: Text(s.label))],
                onChanged: (s) {
                  if (s == null) return;
                  MockControl.scenario.value = s;
                  _apply();
                },
              ),
            ),
            TextButton.icon(
              icon: const Icon(Icons.restart_alt, size: 18),
              label: const Text('Reset data'),
              onPressed: () {
                MockImprestServer.reset();
                _apply();
              },
            ),
          ],
        ),
      ),
    );
  }
}
