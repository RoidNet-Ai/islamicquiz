import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/reminder_service.dart';
import 'core/strings.dart';

/// Opt-in daily study reminder. Off by default; asks for notification
/// permission only when the user turns it on.
class ReminderTile extends StatefulWidget {
  const ReminderTile({super.key, required this.lang});
  final String lang;
  @override
  State<ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends State<ReminderTile> {
  static const _kOn = 'reminder_on';
  static const _kMin = 'reminder_minutes';
  bool _on = false;
  int _min = 19 * 60;
  SharedPreferences? _p;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      _p = p;
      _on = p.getBool(_kOn) ?? false;
      _min = p.getInt(_kMin) ?? 19 * 60;
      if (_on) _schedule();
      if (mounted) setState(() {});
    });
  }

  Future<bool> _schedule() {
    final s = S(widget.lang);
    return ReminderService.instance.schedule(
      hour: _min ~/ 60,
      minute: _min % 60,
      title: s.t('reminder_notif'),
      body: s.t('reminder_body'),
      channelName: s.t('reminder_channel'),
    );
  }

  Future<void> _toggle(bool v) async {
    final p = _p;
    if (p == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final denied = S(widget.lang).t('reminder_denied');
    if (!v) {
      await ReminderService.instance.cancel();
      await p.setBool(_kOn, false);
      if (mounted) setState(() => _on = false);
      return;
    }
    final ok = await ReminderService.instance.requestPermission();
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(denied)));
      return;
    }
    final set = await _schedule();
    await p.setBool(_kOn, set);
    if (mounted) setState(() => _on = set);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _min ~/ 60, minute: _min % 60),
    );
    if (t == null || _p == null) return;
    _min = t.hour * 60 + t.minute;
    await _p!.setInt(_kMin, _min);
    if (_on) await _schedule();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);
    final hh = (_min ~/ 60).toString().padLeft(2, '0');
    final mm = (_min % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        SwitchListTile(
          key: const Key('reminder_switch'),
          secondary: const Icon(Icons.notifications_outlined),
          title: Text(s.t('reminder_title')),
          subtitle: Text(s.t('reminder_sub')),
          value: _on,
          onChanged: _toggle,
        ),
        if (_on)
          ListTile(
            title: Text(s.t('reminder_time')),
            trailing: Text(s.numerals('$hh:$mm')),
            onTap: _pickTime,
          ),
      ],
    );
  }
}
