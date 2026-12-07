import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';
import '../widgets/vehicle_icon.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key, required this.store, this.openEditor = false});

  final ParkStore store;
  final bool openEditor;

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.openEditor) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _edit(null));
    }
  }

  Future<void> _edit(Vehicle? v) => showGlassSheet<void>(
        context,
        (_) => VehicleEditor(store: widget.store, vehicle: v),
      );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return GlassPage(
            title: 'My vehicles',
            bottom: PrimaryButton(label: 'Add my vehicle', icon: CupertinoIcons.add, onTap: () => _edit(null)),
            slivers: [SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
            sliver: SliverList.list(
            children: [
              if (store.vehicles.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                  child: Text(
                    'Add my car, bike or truck so the map shows the right one where I parked.',
                    style: TextStyle(color: context.muted),
                  ),
                ),
              for (final v in store.vehicles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Pressable(
                    scale: 0.98,
                    onTap: () => _edit(v),
                    child: Glass(
                      radius: Radii.card,
                      shadow: false,
                      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 112,
                            height: 64,
                            decoration: ShapeDecoration(
                              color: Colors.white.withValues(alpha: context.isDark ? 0.07 : 0.7),
                              shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(Radii.tile)),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: CustomPaint(painter: VehiclePainter(v.type, v.paint)),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(v.name.isEmpty ? v.type.label : v.name,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 3),
                                Text(
                                  [v.type.label, Palette.vehicleColors[v.color] ?? '', v.plate]
                                      .where((x) => x.isNotEmpty)
                                      .join(' · '),
                                  style: TextStyle(color: context.muted, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Use by default',
                            onPressed: () => store.setDefaultVehicle(v.id),
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                              child: Icon(
                                store.defaultVehicle?.id == v.id ? CupertinoIcons.star_fill : CupertinoIcons.star,
                                key: ValueKey(store.defaultVehicle?.id == v.id),
                                color: store.defaultVehicle?.id == v.id ? context.ink : context.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ))],
          );
        },
    );
  }
}

class VehicleEditor extends StatefulWidget {
  const VehicleEditor({super.key, required this.store, this.vehicle});

  final ParkStore store;
  final Vehicle? vehicle;

  @override
  State<VehicleEditor> createState() => _VehicleEditorState();
}

class _VehicleEditorState extends State<VehicleEditor> {
  late Vehicle _v = widget.vehicle ?? widget.store.newVehicle();
  late final _name = TextEditingController(text: _v.name);
  late final _plate = TextEditingController(text: _v.plate);

  bool get _isNew => widget.vehicle == null;

  @override
  void dispose() {
    _name.dispose();
    _plate.dispose();
    super.dispose();
  }

  void _save() {
    widget.store.upsertVehicle(_v.copyWith(name: _name.text.trim(), plate: _plate.text.trim().toUpperCase()));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirm(context, 'Remove this vehicle?', 'Past parking spots stay in My history.', yes: 'Remove');
    if (!ok || !mounted) return;
    widget.store.deleteVehicle(_v.id);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Live preview: colour fades, shape cross-fades.
              Container(
                height: 120,
                width: double.infinity,
                decoration: ShapeDecoration(
                  color: Colors.white.withValues(alpha: context.isDark ? 0.06 : 0.6),
                  shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(Radii.card)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 14),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: c),
                  ),
                  child: TweenAnimationBuilder<Color?>(
                    key: ValueKey(_v.type),
                    tween: ColorTween(end: _v.paint),
                    duration: const Duration(milliseconds: 300),
                    builder: (_, c, __) => CustomPaint(
                      size: Size.infinite,
                      painter: VehiclePainter(_v.type, c ?? _v.paint),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Name (e.g. Family car)'),
              ),
              const SizedBox(height: 20),
              const SectionLabel('Type'),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.95,
                children: [
                  for (final t in VehicleType.values)
                    Pressable(
                      onTap: () => setState(() => _v = _v.copyWith(type: t)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: ShapeDecoration(
                          color: _v.type == t
                              ? Colors.white.withValues(alpha: context.isDark ? 0.12 : 0.85)
                              : Colors.white.withValues(alpha: context.isDark ? 0.04 : 0.35),
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(Radii.tile),
                            side: BorderSide(
                              color: _v.type == t ? context.ink : Colors.white.withValues(alpha: context.isDark ? 0.1 : 0.8),
                              width: _v.type == t ? 1.4 : 0.9,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(child: CustomPaint(size: Size.infinite, painter: VehiclePainter(t, _v.paint, shadow: false))),
                            const SizedBox(height: 4),
                            Text(t.label, style: TextStyle(fontSize: 11, color: _v.type == t ? context.ink : context.muted)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              const SectionLabel('Colour'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final entry in Palette.vehicleColors.entries)
                    Tooltip(
                      message: entry.value,
                      child: Pressable(
                        scale: 0.85,
                        onTap: () => setState(() => _v = _v.copyWith(color: entry.key)),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36,
                          height: 36,
                          padding: EdgeInsets.all(_v.color == entry.key ? 3 : 0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _v.color == entry.key ? context.ink : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Color(entry.key),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _plate,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'Number plate (optional)'),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (!_isNew) ...[
                    SquareButton(icon: CupertinoIcons.trash, tooltip: 'Remove', onTap: _delete),
                    const SizedBox(width: 10),
                  ],
                  Expanded(child: PrimaryButton(label: _isNew ? 'Add my vehicle' : 'Save', onTap: _save)),
                ],
              ),
            ],
          ),
    );
  }
}
