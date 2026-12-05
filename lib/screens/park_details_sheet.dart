import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models.dart';
import '../notifications.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

/// No limit, a duration on an hours/minutes dial, the rest of the day,
/// or a custom end time picked on a clock dial.
enum _Limit { none, duration, fullDay, custom }

/// Shown right after "I parked here" (and from Edit): photo, time limit, note.
Future<void> showParkDetails(BuildContext context, ParkStore store, Notifier notifier, ParkingSession s,
    {bool justParked = false}) {
  return showGlassSheet<void>(
    context,
    (_) => ParkDetailsSheet(store: store, notifier: notifier, session: s, justParked: justParked),
  );
}

class ParkDetailsSheet extends StatefulWidget {
  const ParkDetailsSheet({
    super.key,
    required this.store,
    required this.notifier,
    required this.session,
    this.justParked = false,
  });

  final ParkStore store;
  final Notifier notifier;
  final ParkingSession session;
  final bool justParked;

  @override
  State<ParkDetailsSheet> createState() => _ParkDetailsSheetState();
}

class _ParkDetailsSheetState extends State<ParkDetailsSheet> {
  late String? _photo = widget.session.photoPath;
  late final _note = TextEditingController(text: widget.session.note);
  _Limit _limit = _Limit.none;
  Duration _duration = const Duration(hours: 2);
  late DateTime _until = _roundUp(DateTime.now().add(const Duration(hours: 2)));
  bool _busyPhoto = false;
  bool _exactOk = true;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    if (s.fullDay) {
      _limit = _Limit.fullDay;
    } else if (s.expiresAt != null) {
      _limit = _Limit.duration;
      final d = s.expiryTime!.difference(s.parkedTime);
      _duration = Duration(minutes: d.inMinutes.clamp(1, 24 * 60 - 1));
      _until = s.expiryTime!;
    }
    widget.notifier.canUseExactAlarms().then((ok) {
      if (mounted) setState(() => _exactOk = ok);
    });
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  DateTime? get _expiry {
    final start = widget.session.parkedTime;
    return switch (_limit) {
      _Limit.none => null,
      _Limit.duration => _duration == Duration.zero ? null : start.add(_duration),
      _Limit.fullDay => DateTime(start.year, start.month, start.day, 23, 59),
      _Limit.custom => _nextOccurrence(_until),
    };
  }

  Future<void> _takePhoto() async {
    setState(() => _busyPhoto = true);
    try {
      final shot = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1600, imageQuality: 75);
      if (shot == null) return;
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
      await dir.create(recursive: true);
      final path = '${dir.path}/${widget.session.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(shot.path).copy(path);
      final old = _photo;
      if (old != null && old != widget.session.photoPath) {
        try {
          File(old).deleteSync();
        } catch (_) {}
      }
      setState(() => _photo = path);
    } catch (_) {
      if (mounted) showToast(context, "Couldn't open the camera");
    } finally {
      if (mounted) setState(() => _busyPhoto = false);
    }
  }

  Future<void> _save() async {
    final expiry = _expiry;
    final updated = widget.session.copyWith(
      note: _note.text.trim(),
      photoPath: _photo,
      clearPhoto: _photo == null,
      expiresAt: expiry?.millisecondsSinceEpoch,
      clearExpiry: expiry == null,
      fullDay: _limit == _Limit.fullDay,
    );
    widget.store.update(updated);
    if (updated.isActive) {
      if (expiry == null) {
        await widget.notifier.cancelLimit();
      } else {
        await widget.notifier.requestPermission();
        await widget.notifier.scheduleLimit(updated, widget.store.vehicleById(updated.vehicleId).displayName);
      }
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final expiry = _expiry;
    return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.justParked ? 'Spot saved' : 'Parking details',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.6),
              ),
              const SizedBox(height: 4),
              Text(
                widget.justParked ? 'Add a photo or a time limit if you like.' : widget.session.place,
                style: TextStyle(color: context.muted),
              ),
              const SizedBox(height: 20),
              const SectionLabel('Photo'),
              const SizedBox(height: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _photo == null
                    ? PrimaryButton(
                        key: const ValueKey('take'),
                        label: 'Take a photo of the spot',
                        icon: CupertinoIcons.camera,
                        tonal: true,
                        busy: _busyPhoto,
                        onTap: _takePhoto,
                      )
                    : Row(
                        key: ValueKey(_photo),
                        children: [
                          ClipRSuperellipse(
                            borderRadius: BorderRadius.circular(Radii.small),
                            child: Image.file(File(_photo!), width: 96, height: 72, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          TextButton.icon(
                            onPressed: _busyPhoto ? null : _takePhoto,
                            icon: const Icon(CupertinoIcons.arrow_counterclockwise, size: 17),
                            label: const Text('Retake'),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _photo = null),
                            child: Text('Remove', style: TextStyle(color: context.muted)),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 22),
              const SectionLabel('Time limit'),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<_Limit>(
                  groupValue: _limit,
                  thumbColor: context.isDark ? const Color(0xFF3A3D42) : Colors.white,
                  backgroundColor: context.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
                  padding: const EdgeInsets.all(3),
                  onValueChanged: (v) => setState(() => _limit = v ?? _Limit.none),
                  children: {
                    for (final (l, label) in [
                      (_Limit.none, 'No limit'),
                      (_Limit.duration, 'Duration'),
                      (_Limit.fullDay, 'Full day'),
                      (_Limit.custom, 'Custom'),
                    ])
                      l: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, letterSpacing: -0.2)),
                      ),
                  },
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: morphTransition,
                  child: switch (_limit) {
                    _Limit.duration => _Dial(
                        key: const ValueKey('duration'),
                        caption: 'Hours and minutes you can stay',
                        child: CupertinoTimerPicker(
                          mode: CupertinoTimerPickerMode.hm,
                          initialTimerDuration: _duration,
                          onTimerDurationChanged: (d) => setState(() => _duration = d),
                        ),
                      ),
                    _Limit.custom => _Dial(
                        key: const ValueKey('custom'),
                        caption: 'Parking ends at',
                        child: CupertinoDatePicker(
                          mode: CupertinoDatePickerMode.time,
                          initialDateTime: _until,
                          onDateTimeChanged: (t) => setState(() => _until = t),
                        ),
                      ),
                    _ => const SizedBox(key: ValueKey('none'), width: double.infinity),
                  },
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: expiry == null
                    ? const SizedBox.shrink()
                    : Padding(
                        key: ValueKey(expiry),
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'Until ${fmtClock(expiry)}${_dayHint(expiry)} · reminder 15 min before',
                          style: TextStyle(color: context.muted, fontSize: 13),
                        ),
                      ),
              ),
              if (expiry != null && !_exactOk)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () async {
                      await widget.notifier.requestExactAlarms();
                      final ok = await widget.notifier.canUseExactAlarms();
                      if (mounted) setState(() => _exactOk = ok);
                    },
                    child: const Text('Allow on-time reminders'),
                  ),
                ),
              const SizedBox(height: 22),
              const SectionLabel('Note'),
              const SizedBox(height: 10),
              TextField(
                controller: _note,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Level 3, bay B12'),
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Save', icon: CupertinoIcons.checkmark_alt, onTap: _save),
            ],
          ),
    );
  }

  String _dayHint(DateTime t) {
    final now = DateTime.now();
    if (t.year == now.year && t.month == now.month && t.day == now.day) return ' today';
    return ', ${fmtDay(t)}';
  }
}

DateTime _roundUp(DateTime t) {
  final m = (t.minute / 5).ceil() * 5;
  return DateTime(t.year, t.month, t.day, t.hour).add(Duration(minutes: m));
}

/// A time picked on the clock dial means the next time that clock time comes round.
DateTime _nextOccurrence(DateTime picked) {
  final now = DateTime.now();
  var t = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
  if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
  return t;
}

/// Glass well that holds an iOS-style picker wheel.
class _Dial extends StatelessWidget {
  const _Dial({super.key, required this.caption, required this.child});

  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
        decoration: ShapeDecoration(
          color: Colors.white.withValues(alpha: context.isDark ? 0.06 : 0.55),
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(Radii.card),
            side: BorderSide(color: Colors.white.withValues(alpha: context.isDark ? 0.12 : 0.85), width: 0.9),
          ),
        ),
        child: Column(
          children: [
            Text(caption, style: TextStyle(color: context.muted, fontSize: 12.5)),
            SizedBox(height: 170, child: child),
          ],
        ),
      ),
    );
  }
}
