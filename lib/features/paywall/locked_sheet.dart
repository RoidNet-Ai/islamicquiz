import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ads/rewarded_ad.dart';
import '../../core/config/app_config.dart';
import '../../core/monetization/free_tier.dart';
import '../../core/strings.dart';

/// What a locked entry point opens: how much of this category is open,
/// how much is locked, the rewarded-ad unlock (+10 in this category)
/// and the way to Pro. The free questions stay reachable behind it.
Future<void> showLockedSheet(
  BuildContext context, {
  required S s,
  required String cat,
}) => showModalBottomSheet<void>(
  context: context,
  builder: (_) => LockedSheet(s: s, cat: cat),
);

class LockedSheet extends ConsumerStatefulWidget {
  const LockedSheet({super.key, required this.s, required this.cat});

  final S s;
  final String cat;

  @override
  ConsumerState<LockedSheet> createState() => _LockedSheetState();
}

class _LockedSheetState extends ConsumerState<LockedSheet> {
  bool _watching = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final gate = ref.watch(gateProvider);
    final free = gate.unlockedCount(widget.cat);
    final locked = gate.lockedCount(widget.cat);
    final total = gate.categorySize(widget.cat);
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.lock_rounded, size: 32),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${s.t('locked_title')} · ${s.t(widget.cat)}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                s
                    .t('locked_body')
                    .replaceAll('{free}', s.digits(free))
                    .replaceAll('{total}', s.digits(total))
                    .replaceAll('{locked}', s.digits(locked)),
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.55,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s
                    .t('free_locked_counts')
                    .replaceAll('{free}', s.digits(free))
                    .replaceAll('{locked}', s.digits(locked)),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              if (locked > 0)
                FilledButton.icon(
                  key: const Key('locked_rewarded'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(60),
                  ),
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(
                    s
                        .t('unlock_rewarded')
                        .replaceAll(
                          '{n}',
                          s.digits(AppConfig.rewardedUnlockCount),
                        ),
                  ),
                  onPressed: _watching
                      ? null
                      : () async {
                          setState(() => _watching = true);
                          final messenger = ScaffoldMessenger.of(context);
                          final earned = await ref.read(
                            rewardedAdRunnerProvider,
                          )();
                          if (!mounted) return;
                          setState(() => _watching = false);
                          if (earned) {
                            await ref
                                .read(rewardedUnlocksProvider.notifier)
                                .addUnlock(widget.cat);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  s
                                      .t('rewarded_done')
                                      .replaceAll(
                                        '{n}',
                                        s.digits(
                                          AppConfig.rewardedUnlockCount,
                                        ),
                                      ),
                                ),
                              ),
                            );
                          } else {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(s.t('rewarded_unavailable')),
                              ),
                            );
                          }
                        },
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('locked_pro'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(60),
                ),
                icon: const Icon(Icons.workspace_premium_outlined),
                label: Text(s.t('unlock_pro')),
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/paywall');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
