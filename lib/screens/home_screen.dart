import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../config.dart';
import '../location_hub.dart';
import '../models.dart';
import '../notifications.dart';
import '../photos/photos.dart';
import '../store.dart';
import '../theme.dart';
import '../updater.dart';
import '../utils.dart';
import '../widgets/glass.dart';
import '../widgets/map_bits.dart';
import '../widgets/ui.dart';
import '../widgets/vehicle_icon.dart';
import 'about_screen.dart';
import 'history_screen.dart';
import 'park_details_sheet.dart';
import 'photo_viewer.dart';
import 'vehicles_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, required this.hub, required this.notifier, required this.updater});

  final ParkStore store;
  final LocationHub hub;
  final Notifier notifier;
  final Updater updater;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _start = LatLng(20, 10);

  ParkStore get store => widget.store;
  LocationHub get hub => widget.hub;

  final _map = MapController();
  bool _mapReady = false;
  bool _centeredOnce = false;
  bool _locating = false;
  bool _promptOpen = false;
  int _burst = 0;
  String? _selectedVehicleId;
  Timer? _clock;
  AnimationController? _move;
  String? _warnedFor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onChange);
    hub.addListener(_onHub);
    hub.backAtVehicle.addListener(_maybePromptEnd);
    widget.notifier.tappedPayload.addListener(_onNotificationTap);
    widget.updater.addListener(_onChange);
    _selectedVehicleId = store.defaultVehicle?.id;
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      setState(() {});
      if (kIsWeb) _webLimitCheck();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _locate(initial: true);
      _onNotificationTap();
      _maybePromptEnd();
      widget.updater.check();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_onChange);
    hub.removeListener(_onHub);
    hub.backAtVehicle.removeListener(_maybePromptEnd);
    widget.notifier.tappedPayload.removeListener(_onNotificationTap);
    widget.updater.removeListener(_onChange);
    _clock?.cancel();
    _move?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _maybePromptEnd();
    }
  }

  void _onChange() {
    if (!mounted) return;
    if (_selectedVehicleId == null || !store.vehicles.any((v) => v.id == _selectedVehicleId)) {
      _selectedVehicleId = store.defaultVehicle?.id;
    }
    setState(() {});
  }

  void _onHub() {
    if (!mounted) return;
    final p = hub.position;
    if (p != null && !_centeredOnce && _mapReady) {
      _centeredOnce = true;
      store.active != null ? _fitBoth() : _animateTo(LatLng(p.latitude, p.longitude), 17.5);
    }
    setState(() {});
  }

  /// Browsers can't schedule notifications, so the web version shows the
  /// 15-minute warning in the page while it's open.
  void _webLimitCheck() {
    final a = store.active;
    final expiry = a?.expiryTime;
    if (a == null || expiry == null || _warnedFor == a.id) return;
    if (expiry.difference(DateTime.now()) > const Duration(minutes: 15)) return;
    _warnedFor = a.id;
    final v = store.vehicleById(a.vehicleId);
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Parking time almost up'),
        content: Text('My ${v.displayName} can stay until ${fmtClock(expiry)}.'),
        actions: [CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  void _onNotificationTap() {
    final payload = widget.notifier.tappedPayload.value;
    if (payload == null) return;
    widget.notifier.tappedPayload.value = null;
    if (payload == 'back') {
      hub.backAtVehicle.value = true;
    } else {
      _fitBoth();
    }
  }

  Future<void> _maybePromptEnd() async {
    if (!mounted || _promptOpen || !hub.backAtVehicle.value) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    final a = store.active;
    if (a == null) {
      hub.backAtVehicle.value = false;
      return;
    }
    _promptOpen = true;
    final v = store.vehicleById(a.vehicleId);
    final end = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text("Back at my ${v.displayName}"),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            children: [
              SizedBox(width: 84, height: 42, child: CustomPaint(painter: VehiclePainter(v.type, v.paint))),
              const SizedBox(height: 6),
              Text('Parked for ${fmtSpan(a.duration)}. End this parking and save it to my history?'),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not yet')),
          CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx, true), child: const Text('End parking')),
        ],
      ),
    );
    _promptOpen = false;
    hub.backAtVehicle.value = false;
    if (end == true) _end();
  }

  // ---------------- map helpers ----------------

  void _animateTo(LatLng target, double zoom) {
    if (!_mapReady) return;
    final cam = _map.camera;
    final from = cam.center;
    final fromZoom = cam.zoom;
    _move?.dispose();
    final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _move = c;
    final curve = CurvedAnimation(parent: c, curve: Curves.easeInOutCubic);
    c.addListener(() {
      final t = curve.value;
      _map.move(
        LatLng(from.latitude + (target.latitude - from.latitude) * t, from.longitude + (target.longitude - from.longitude) * t),
        fromZoom + (zoom - fromZoom) * t,
      );
    });
    c.forward();
  }

  void _fitBoth() {
    final a = store.active;
    if (a == null || !_mapReady) return;
    final p = hub.position;
    final car = LatLng(a.lat, a.lng);
    if (p == null || (hub.distanceToActive() ?? 0) < 40) {
      _animateTo(car, 18);
      return;
    }
    final fit = CameraFit.bounds(
      bounds: LatLngBounds(car, LatLng(p.latitude, p.longitude)),
      padding: EdgeInsets.fromLTRB(60, MediaQuery.paddingOf(context).top + 90, 60, 340),
    ).fit(_map.camera);
    _animateTo(fit.center, math.min(fit.zoom, 18));
  }

  // ---------------- actions ----------------

  Future<void> _locate({bool initial = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    final r = await hub.locate();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (r == LocateResult.ok) _burst++;
    });
    switch (r) {
      case LocateResult.ok:
        HapticFeedback.lightImpact();
        final p = hub.position!;
        _centeredOnce = true;
        if (initial && store.active != null) {
          _fitBoth();
        } else {
          _animateTo(LatLng(p.latitude, p.longitude), 18);
        }
      case LocateResult.serviceOff:
        _toast('Turn on Location to find me');
        await Geolocator.openLocationSettings();
      case LocateResult.deniedForever:
        _toast('Location is blocked for this app. Allow it in Settings.');
        await Geolocator.openAppSettings();
      case LocateResult.denied:
        _toast('Location permission is needed to save my spot');
      case LocateResult.timeout:
        _toast('Still searching for GPS. Try near open sky.');
      case LocateResult.failed:
        _toast("Couldn't get my location");
    }
  }

  Future<void> _park() async {
    var p = hub.position;
    if (p == null || DateTime.now().difference(p.timestamp).inSeconds > 15) {
      await _locate();
      p = hub.position;
    }
    if (p == null || !mounted) return;
    if (store.active != null) {
      final ok = await confirm(context, 'Replace saved spot?', 'My current spot will move to My history.', yes: 'Replace');
      if (!ok) return;
      await widget.notifier.cancelLimit();
    }
    HapticFeedback.mediumImpact();
    final pos = p;
    final s = await store.park(lat: pos.latitude, lng: pos.longitude, accuracy: pos.accuracy, vehicleId: _selectedVehicleId);
    hub.markAtVehicle();
    await widget.notifier.requestPermission();
    _animateTo(LatLng(pos.latitude, pos.longitude), 18.5);
    if (!mounted) return;
    await showParkDetails(context, store, widget.notifier, store.byId(s.id) ?? s, justParked: true);
  }

  /// "I'm back": ends the parking, but warns first if the phone is clearly
  /// not at the vehicle, so a stray tap doesn't lose the spot.
  Future<void> _imBack() async {
    final a = store.active;
    if (a == null) return;
    final p = hub.position;
    final d = hub.distanceToActive();
    final slack = p == null ? 0.0 : p.accuracy.clamp(0, 35).toDouble();
    if (d == null || d > AppConfig.nearRadius + slack) {
      final v = store.vehicleById(a.vehicleId);
      HapticFeedback.heavyImpact();
      final end = await showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: Text(d == null ? "Can't confirm I'm at the vehicle" : 'Not at the vehicle yet'),
          content: Text(d == null
              ? 'My location is unknown, so ending now may lose the spot of my ${v.displayName}.'
              : "I'm ${fmtDistance(d)} from my ${v.displayName}. Ending now removes the spot from the map."),
          actions: [
            CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(ctx, true), child: const Text('End anyway')),
          ],
        ),
      );
      if (end != true) return;
    }
    await _end();
  }

  Future<void> _end() async {
    HapticFeedback.mediumImpact();
    await widget.notifier.cancelLimit();
    store.endActive();
    _toast('Saved to My history');
  }

  Future<void> _takeMe(ParkingSession a) async {
    final v = store.vehicleById(a.vehicleId);
    final d = hub.distanceToActive();
    final p = hub.position;
    final bearing = p == null ? null : Geolocator.bearingBetween(p.latitude, p.longitude, a.lat, a.lng);
    final go = await showGlassSheet<bool>(
      context,
      (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Find my way back', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
              const SizedBox(height: 14),
              Row(
                children: [
                  VehicleBadge(vehicle: v, size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d == null ? v.displayName : '${fmtDistance(d)}${bearing == null ? '' : ' ${cardinal(bearing)}'}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.3),
                        ),
                        const SizedBox(height: 2),
                        Text(a.place, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: ctx.muted)),
                      ],
                    ),
                  ),
                ],
              ),
              if (a.note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(a.note, style: const TextStyle(fontWeight: FontWeight.w500)),
              ],
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'Navigate with Google Maps',
                icon: CupertinoIcons.map,
                onTap: () => Navigator.pop(ctx, true),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text('Choose walking, public transport, driving or cycling in Google Maps.',
                    textAlign: TextAlign.center, style: TextStyle(color: ctx.muted, fontSize: 12.5)),
              ),
            ],
          ),
        ),
      ),
    );
    if (go != true) return;
    final ok = await openDirections(a.lat, a.lng);
    if (!ok) _toast('Google Maps is not available on this phone');
  }

  void _toast(String m) {
    if (mounted) showToast(context, m);
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final a = store.active;
    final p = hub.position;
    final me = p == null ? null : LatLng(p.latitude, p.longitude);
    final car = a == null ? null : LatLng(a.lat, a.lng);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: _start,
                initialZoom: 2.5,
                minZoom: 2,
                maxZoom: 20,
                backgroundColor: context.paper,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
                onMapReady: () {
                  _mapReady = true;
                  _onHub();
                },
              ),
              children: [
                quietTiles(context),
                if (me != null && car != null)
                  PolylineLayer(polylines: [
                    Polyline(
                      points: [me, car],
                      color: context.ink.withValues(alpha: 0.6),
                      strokeWidth: 3,
                      pattern: StrokePattern.dashed(segments: const [10, 8]),
                    ),
                  ]),
                if (p != null)
                  CircleLayer(circles: [
                    CircleMarker(
                      point: me!,
                      radius: p.accuracy.clamp(0, 150).toDouble(),
                      useRadiusInMeter: true,
                      color: context.accent.withValues(alpha: 0.07),
                      borderColor: context.accent.withValues(alpha: 0.2),
                      borderStrokeWidth: 1,
                    ),
                  ]),
                MarkerLayer(markers: [
                  if (car != null)
                    Marker(
                      key: ValueKey(a!.id),
                      point: car,
                      width: VehiclePin.size.width,
                      height: VehiclePin.size.height,
                      alignment: vehiclePinAlignment,
                      child: GestureDetector(onTap: _fitBoth, child: VehiclePin(vehicle: store.vehicleById(a.vehicleId))),
                    ),
                  if (me != null)
                    Marker(point: me, width: 160, height: 160, child: IgnorePointer(child: PulseDot(burstKey: _burst))),
                ]),
                mapAttribution(),
              ],
            ),
          ),
          Positioned(top: pad.top + 10, left: 16, right: 16, child: _topBar()),
          Positioned(
            top: pad.top + 70,
            left: 16,
            right: 16,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: morphTransition,
              child: widget.updater.bannerVisible ? _updateBanner(widget.updater.latest!) : const SizedBox.shrink(),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(offset: Offset(0, 48 * (1 - v)), child: child),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (c, an) => ScaleTransition(scale: an, child: c),
                          child: a != null
                              ? Padding(
                                  key: const ValueKey('fit'),
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: RoundIconButton(icon: CupertinoIcons.arrow_up_left_arrow_down_right, tooltip: 'Show me and my vehicle', onTap: _fitBoth),
                                )
                              : const SizedBox.shrink(key: ValueKey('nofit')),
                        ),
                        RoundIconButton(
                          icon: CupertinoIcons.location_fill,
                          tooltip: 'Locate me',
                          onTap: _locate,
                          child: _locating
                              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: context.accent))
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sheet(pad.bottom),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Glass(
              capsule: true,
              height: 50,
              padding: const EdgeInsets.only(left: 9, right: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppMark(size: 30),
                  const SizedBox(width: 10),
                  const Flexible(
                    child: Text(
                      AppConfig.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: -0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        GlassToolbar(items: [
          (
            icon: CupertinoIcons.clock,
            tooltip: 'My history',
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => HistoryScreen(store: store))),
          ),
          (
            icon: CupertinoIcons.car_detailed,
            tooltip: 'My vehicles',
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => VehiclesScreen(store: store))),
          ),
          (
            icon: CupertinoIcons.info,
            tooltip: 'About',
            onTap: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => AboutScreen(updater: widget.updater))),
          ),
        ]),
      ],
    );
  }

  Widget _updateBanner(UpdateInfo u) {
    return Glass(
      key: ValueKey(u.code),
      capsule: true,
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      child: Row(
        children: [
          Icon(CupertinoIcons.arrow_down_circle_fill, color: context.accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Version ${u.version} is available',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, letterSpacing: -0.2)),
          ),
          Pressable(
            onTap: () => widget.updater.dismiss(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text('Later', style: TextStyle(color: context.muted, fontWeight: FontWeight.w500)),
            ),
          ),
          Pressable(
            onTap: () => openLink(u.apkUrl),
            child: InkGlass(
              height: 38,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text('Update', style: TextStyle(color: context.onInk, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheet(double bottomInset) {
    final a = store.active;
    return Padding(
      padding: EdgeInsets.fromLTRB(Glass.inset, 0, Glass.inset, Glass.inset + bottomInset),
      child: Glass(
      radius: Radii.panel,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: morphTransition,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.bottomCenter,
            children: [...previous, if (current != null) current],
          ),
          child: a == null
              ? KeyedSubtree(key: const ValueKey('idle'), child: _idleCard())
              : KeyedSubtree(key: ValueKey('parked-${a.id}'), child: _parkedCard(a)),
        ),
      ),
      ),
    );
  }

  Widget _idleCard() {
    final p = hub.position;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const SectionLabel('Ready to park'),
            const Spacer(),
            if (p != null) Text('± ${p.accuracy.round()} m', style: TextStyle(color: context.muted, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 14),
        _VehiclePicker(
          store: store,
          selectedId: _selectedVehicleId,
          onSelect: (id) => setState(() => _selectedVehicleId = id),
          onAdd: () => Navigator.of(context).push(CupertinoPageRoute(builder: (_) => VehiclesScreen(store: store, openEditor: true))),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'I parked here',
          icon: CupertinoIcons.car_fill,
          busy: _locating && p == null,
          onTap: _park,
        ),
      ],
    );
  }

  Widget _parkedCard(ParkingSession a) {
    final v = store.vehicleById(a.vehicleId);
    final d = hub.distanceToActive();
    final p = hub.position;
    final near = d != null && d <= AppConfig.nearRadius;
    final bearing = (p == null) ? null : Geolocator.bearingBetween(p.latitude, p.longitude, a.lat, a.lng);
    final expiry = a.expiryTime;
    final left = expiry?.difference(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            VehicleBadge(vehicle: v, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.displayName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text('Parked ${fmtAgo(a.duration)} · ${fmtClock(a.parkedTime)}',
                      style: TextStyle(color: context.muted, fontSize: 13)),
                ],
              ),
            ),
            if (d != null)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: near
                      ? context.sage.withValues(alpha: 0.18)
                      : Colors.white.withValues(alpha: context.isDark ? 0.1 : 0.7),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!near && bearing != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: bearing * math.pi / 180),
                          duration: const Duration(milliseconds: 400),
                          builder: (_, angle, child) => Transform.rotate(angle: angle, child: child),
                          child: Icon(CupertinoIcons.location_north_fill, size: 14, color: context.ink),
                        ),
                      ),
                    Text(
                      near ? 'Here' : fmtDistance(d),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: near ? context.sage : context.ink),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _InfoRow(icon: CupertinoIcons.location, text: a.place),
        if (expiry != null)
          _InfoRow(
            icon: CupertinoIcons.timer,
            text: left!.isNegative
                ? "Time's up (was ${fmtClock(expiry)})"
                : 'Until ${fmtClock(expiry)} · ${fmtSpan(left)} left',
            color: (left.inMinutes < 15) ? Palette.danger : null,
          ),
        if (a.note.isNotEmpty) _InfoRow(icon: CupertinoIcons.text_bubble, text: a.note, strong: true),
        if (a.photoPath != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Pressable(
              scale: 0.97,
              onTap: () => Navigator.of(context).push(PageRouteBuilder(
                opaque: false,
                pageBuilder: (_, __, ___) => PhotoViewer(path: a.photoPath!),
                transitionsBuilder: (_, an, __, c) => FadeTransition(opacity: an, child: c),
              )),
              child: Hero(
                tag: a.photoPath!,
                child: ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(Radii.tile),
                  child: photoImage(a.photoPath!, height: 84, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
        const SizedBox(height: 18),
        PrimaryButton(label: 'Find my way back', icon: CupertinoIcons.location_north_fill, onTap: () => _takeMe(a)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(label: "I'm back", icon: CupertinoIcons.checkmark_alt, tonal: true, onTap: _imBack),
            ),
            const SizedBox(width: 10),
            SquareButton(
              icon: CupertinoIcons.pencil,
              tooltip: 'Photo, time limit, note',
              onTap: () => showParkDetails(context, store, widget.notifier, a),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, this.color, this.strong = false});

  final IconData icon;
  final String text;
  final Color? color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final c = color ?? (strong ? context.ink : context.muted);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color ?? context.muted),
          const SizedBox(width: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                text,
                key: ValueKey(text),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: c, fontSize: 13, fontWeight: strong ? FontWeight.w500 : FontWeight.w400),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehiclePicker extends StatelessWidget {
  const _VehiclePicker({required this.store, required this.selectedId, required this.onSelect, required this.onAdd});

  final ParkStore store;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          for (final v in store.vehicles)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Pressable(
                onTap: () => onSelect(v.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
                  decoration: ShapeDecoration(
                    color: v.id == selectedId
                        ? Colors.white.withValues(alpha: context.isDark ? 0.10 : 0.7)
                        : Colors.white.withValues(alpha: context.isDark ? 0.04 : 0.3),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(Radii.tile),
                      side: BorderSide(color: v.id == selectedId ? context.ink : Colors.white.withValues(alpha: context.isDark ? 0.12 : 0.8),
                          width: v.id == selectedId ? 1.4 : 0.9),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 56, height: 46, child: CustomPaint(painter: VehiclePainter(v.type, v.paint, shadow: false))),
                      const SizedBox(width: 8),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(v.displayName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          if (v.plate.isNotEmpty) Text(v.plate, style: TextStyle(color: context.muted, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Pressable(
            onTap: onAdd,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: ShapeDecoration(
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(Radii.tile),
                  side: BorderSide(color: context.muted.withValues(alpha: 0.35), width: 0.9),
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.add, size: 18, color: context.muted),
                  const SizedBox(width: 6),
                  Text(store.vehicles.isEmpty ? 'Add my vehicle' : 'Add',
                      style: TextStyle(color: context.muted, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
