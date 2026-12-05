import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../utils.dart';
import '../widgets/glass.dart';
import '../widgets/map_bits.dart';
import '../widgets/ui.dart';
import '../widgets/vehicle_icon.dart';
import 'photo_viewer.dart';

enum Period { today, week, month, year, all, custom }

extension PeriodX on Period {
  String get label => switch (this) {
        Period.today => 'Today',
        Period.week => 'This week',
        Period.month => 'This month',
        Period.year => 'This year',
        Period.all => 'All',
        Period.custom => 'Custom',
      };
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.store});

  final ParkStore store;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Period _period = Period.all;
  DateTimeRange? _custom;

  DateTimeRange? get _range {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (_period) {
      Period.today => DateTimeRange(start: today, end: today.add(const Duration(days: 1))),
      Period.week => DateTimeRange(
          start: today.subtract(Duration(days: now.weekday - 1)),
          end: today.add(const Duration(days: 1)),
        ),
      Period.month => DateTimeRange(start: DateTime(now.year, now.month), end: today.add(const Duration(days: 1))),
      Period.year => DateTimeRange(start: DateTime(now.year), end: today.add(const Duration(days: 1))),
      Period.all => null,
      Period.custom => _custom == null
          ? null
          : DateTimeRange(start: _custom!.start, end: _custom!.end.add(const Duration(days: 1))),
    };
  }

  Future<void> _pick(Period p) async {
    if (p != Period.custom) {
      setState(() => _period = p);
      return;
    }
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _custom ??
          DateTimeRange(start: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)), end: DateTime(now.year, now.month, now.day)),
      helpText: 'Show parking between',
    );
    if (picked != null) {
      setState(() {
        _custom = picked;
        _period = Period.custom;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final range = _range;
        final sessions = store.sessions.where((s) {
          if (range == null) return true;
          final t = s.parkedTime;
          return !t.isBefore(range.start) && t.isBefore(range.end);
        }).toList();

        final rows = <Object>[];
        String? lastDay;
        for (final s in sessions) {
          final day = fmtDay(s.parkedTime);
          if (day != lastDay) {
            rows.add(day);
            lastDay = day;
          }
          rows.add(s);
        }
        final total = sessions.fold<Duration>(Duration.zero, (sum, s) => sum + s.duration);

        return GlassPage(
          title: 'History',
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  clipBehavior: Clip.none,
                  children: [
                    for (final p in Period.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                        child: GlassChip(
                          selected: _period == p,
                          onTap: () => _pick(p),
                          icon: p == Period.custom ? CupertinoIcons.calendar : null,
                          label: p == Period.custom && _custom != null
                              ? '${fmtDate(_custom!.start)} – ${fmtDate(_custom!.end)}'
                              : p.label,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: morphTransition,
                  child: Text(
                    sessions.isEmpty
                        ? ''
                        : '${sessions.length} ${sessions.length == 1 ? 'spot' : 'spots'} · ${fmtSpan(total)} parked',
                    key: ValueKey('${_period.name}-${sessions.length}'),
                    style: TextStyle(color: context.muted),
                  ),
                ),
              ),
            ),
            if (sessions.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _Empty(filtered: store.sessions.isNotEmpty))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                sliver: SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    final child = row is String
                        ? Padding(padding: const EdgeInsets.fromLTRB(8, 18, 8, 8), child: SectionLabel(row))
                        : _SessionTile(store: store, session: row as ParkingSession);
                    return _FadeIn(key: ValueKey('${_period.name}-$i'), delay: i * 35 > 400 ? 400 : i * 35, child: child);
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.store, required this.session});

  final ParkStore store;
  final ParkingSession session;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final v = store.vehicleById(s.vehicleId);
    final ended = s.endedTime;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey(s.id),
        direction: s.isActive ? DismissDirection.none : DismissDirection.endToStart,
        confirmDismiss: (_) => confirm(context, 'Delete this spot?', 'It will be removed from History.', yes: 'Delete'),
        onDismissed: (_) => store.deleteSession(s.id),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: ShapeDecoration(
            color: Palette.danger.withValues(alpha: 0.14),
            shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(Radii.card)),
          ),
          child: const Icon(CupertinoIcons.trash, color: Palette.danger),
        ),
        child: Pressable(
          scale: 0.98,
          onTap: () => _showDetail(context, s, v),
          child: Glass(
            radius: Radii.card,
            shadow: false,
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                s.photoPath != null
                    ? ClipRSuperellipse(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(File(s.photoPath!), width: 50, height: 50, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => VehicleBadge(vehicle: v, size: 50)),
                      )
                    : VehicleBadge(vehicle: v, size: 50),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.place, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      const SizedBox(height: 3),
                      Text(
                        '${fmtDate(s.parkedTime)} · ${fmtClock(s.parkedTime)} – ${ended == null ? 'now' : fmtClock(ended)}',
                        style: TextStyle(color: context.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [v.displayName, if (s.expiresAt != null) (s.fullDay ? 'full day' : 'limit ${fmtClock(s.expiryTime!)}'), if (s.note.isNotEmpty) s.note]
                            .join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: context.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                s.isActive
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: ShapeDecoration(color: context.ink, shape: const StadiumBorder()),
                        child: Text('Now', style: TextStyle(color: context.onInk, fontSize: 12, fontWeight: FontWeight.w600)),
                      )
                    : Text(fmtSpan(s.duration), style: TextStyle(color: context.ink, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, ParkingSession s, Vehicle v) {
    showGlassSheet<void>(
      context,
      (ctx) {
        final pos = LatLng(s.lat, s.lng);
        final ended = s.endedTime;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(Radii.card),
                  child: SizedBox(
                    height: 180,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: pos,
                        initialZoom: 17,
                        backgroundColor: ctx.paper,
                        interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                      ),
                      children: [
                        quietTiles(ctx),
                        MarkerLayer(markers: [
                          Marker(
                            point: pos,
                            width: VehiclePin.size.width,
                            height: VehiclePin.size.height,
                            alignment: vehiclePinAlignment,
                            child: VehiclePin(vehicle: v),
                          ),
                        ]),
                        mapAttribution(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(s.place, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
                const SizedBox(height: 12),
                _Fact('Date', fmtDay(s.parkedTime)),
                _Fact('Time', '${fmtClock(s.parkedTime)} – ${ended == null ? 'still parked' : fmtClock(ended)}'),
                _Fact('Duration', fmtSpan(s.duration)),
                _Fact('Vehicle', v.plate.isEmpty ? v.displayName : '${v.displayName} · ${v.plate}'),
                if (s.expiresAt != null) _Fact('Time limit', s.fullDay ? 'Full day' : 'Until ${fmtClock(s.expiryTime!)}'),
                _Fact('Location', '${s.lat.toStringAsFixed(6)}, ${s.lng.toStringAsFixed(6)}'
                    '${s.accuracy == null ? '' : ' (± ${s.accuracy!.round()} m)'}'),
                if (s.note.isNotEmpty) _Fact('Note', s.note),
                if (s.photoPath != null) ...[
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).push(PageRouteBuilder(
                      opaque: false,
                      pageBuilder: (_, __, ___) => PhotoViewer(path: s.photoPath!),
                      transitionsBuilder: (_, an, __, c) => FadeTransition(opacity: an, child: c),
                    )),
                    child: Hero(
                      tag: s.photoPath!,
                      child: ClipRSuperellipse(
                        borderRadius: BorderRadius.circular(Radii.tile),
                        child: Image.file(File(s.photoPath!), height: 160, width: double.infinity, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Directions',
                        icon: CupertinoIcons.location_north_fill,
                        onTap: () => openDirections(s.lat, s.lng, TravelMode.walk),
                      ),
                    ),
                    if (!s.isActive) ...[
                      const SizedBox(width: 10),
                      SquareButton(
                        icon: CupertinoIcons.trash,
                        tooltip: 'Delete',
                        onTap: () async {
                          final ok = await confirm(ctx, 'Delete this spot?', 'It will be removed from History.', yes: 'Delete');
                          if (ok) {
                            store.deleteSession(s.id);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 92, child: Text(label, style: TextStyle(color: context.muted, fontSize: 13))),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
          ],
        ),
      );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filtered});
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 120, height: 60, child: CustomPaint(painter: VehiclePainter(VehicleType.sedan, context.line))),
            const SizedBox(height: 20),
            Text(filtered ? 'Nothing in this period' : 'No spots yet',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
              filtered ? 'Try another range.' : 'Tap “I parked here” on the map and every spot will be kept here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _FadeIn extends StatelessWidget {
  const _FadeIn({super.key, required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + delay),
      curve: Interval(delay / (280 + delay), 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 12 * (1 - v)), child: c)),
      child: child,
    );
  }
}
