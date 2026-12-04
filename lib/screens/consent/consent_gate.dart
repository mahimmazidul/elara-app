import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/consent_provider.dart';
import '../../theme/elara_theme.dart';
import '../root_scaffold.dart';
import 'consent_screen.dart';

class ConsentGate extends StatelessWidget {
  const ConsentGate({super.key});
  @override
  Widget build(BuildContext context) {
    final consent = context.watch<ConsentProvider>();
    final state = consent.state;
    switch (state) {
      case ConsentState.granted:
        return const RootScaffold();
      case ConsentState.unknown:
        if (!consent.hasFailed) return const Scaffold(body: SizedBox.shrink());
        return _StorageProblem(
          message: consent.lastError ?? 'Elara could not read its data.',
          onRetry: consent.load,
        );
      case ConsentState.notAsked:
      case ConsentState.revoked:
      case ConsentState.legacyAcknowledgementDue:
        return ConsentScreen(state: state);
    }
  }
}

class _StorageProblem extends StatelessWidget {
  const _StorageProblem({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Scaffold(
      backgroundColor: tokens.bgPrimary,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(ElaraSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Elara could not open its data',
                    style: type.title(tokens.textPrimary, size: 18),
                  ),
                  const SizedBox(height: ElaraSpacing.sm),
                  Text(message, style: type.body(tokens.textSecondaryStrong)),
                  const SizedBox(height: ElaraSpacing.lg),
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
