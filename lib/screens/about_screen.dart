import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../config.dart';
import '../theme.dart';
import '../updater.dart';
import '../utils.dart';
import '../widgets/glass.dart';
import '../widgets/ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.updater});

  final Updater updater;

  @override
  Widget build(BuildContext context) {
    return GlassPage(
      title: 'About',
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          sliver: SliverList.list(
            children: [
              Glass(
                radius: Radii.panel,
                shadow: false,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Column(
                  children: [
                    const AppMark(size: 76),
                    const SizedBox(height: 16),
                    const Text(AppConfig.appName,
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.7)),
                    const SizedBox(height: 6),
                    Text('Version ${AppConfig.version}', style: TextStyle(color: context.muted)),
                    Text('Build ${AppConfig.build}', style: TextStyle(color: context.muted, fontSize: 12)),
                    const SizedBox(height: 16),
                    Text(
                      'Save exactly where you parked, add a photo and a time limit, and find your way back to your vehicle by foot, car, bike, bus, train or tram.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.muted, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              ListenableBuilder(
                listenable: updater,
                builder: (context, _) {
                  final u = updater.latest;
                  final (String title, String sub) = switch (updater.status) {
                    UpdateStatus.checking => ('Checking for updates…', 'Looking for a newer version'),
                    UpdateStatus.available => ('Update to ${u!.version}', 'Build ${u.build} · tap to download and install'),
                    UpdateStatus.upToDate => ('You have the latest version', 'Tap to check again'),
                    UpdateStatus.failed => ("Couldn't check for updates", 'Check your connection and tap to try again'),
                    UpdateStatus.idle => ('Check for updates', 'New versions install over this one and keep your spots'),
                  };
                  return GlassGroup(header: 'Updates', children: [
                    _Row(
                      icon: updater.status == UpdateStatus.available
                          ? CupertinoIcons.arrow_down_circle
                          : CupertinoIcons.arrow_2_circlepath,
                      title: title,
                      subtitle: sub,
                      onTap: updater.status == UpdateStatus.checking
                          ? null
                          : () => updater.status == UpdateStatus.available
                              ? openLink(u!.apkUrl)
                              : updater.check(force: true),
                    ),
                  ]);
                },
              ),
              const SizedBox(height: 26),
              const GlassGroup(header: 'Made by', children: [
                _Row(icon: CupertinoIcons.person, title: AppConfig.authorName, subtitle: 'gacharya.com', url: AppConfig.websiteUrl),
                _Row(
                  icon: CupertinoIcons.chevron_left_slash_chevron_right,
                  title: 'Source code',
                  subtitle: 'github.com/theganeshlife/where-did-i-park',
                  url: AppConfig.githubUrl,
                ),
                _Row(icon: CupertinoIcons.heart, title: 'Buy me a plate of momo', subtitle: 'buymemomo.com/gacharya', url: AppConfig.momoUrl),
              ]),
              const SizedBox(height: 26),
              GlassGroup(header: 'Privacy', children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No account, no ads, no tracking. Your spots, photos and vehicles are stored only on this phone. '
                    'Location is used to save your spot and to alert you within 15 m of your vehicle; while a vehicle is parked, '
                    'Android shows a notification so you always know location is in use. Map data comes from OpenStreetMap; '
                    'directions open in Google Maps.',
                    style: TextStyle(color: context.muted, height: 1.45, fontSize: 13.5),
                  ),
                ),
              ]),
              const SizedBox(height: 26),
              GlassGroup(children: [
                const _Row(
                  icon: CupertinoIcons.checkmark_seal,
                  title: 'MIT licence',
                  subtitle: 'Free and open source',
                  url: '${AppConfig.githubUrl}/blob/main/LICENSE',
                ),
                _Row(
                  icon: CupertinoIcons.doc_text,
                  title: 'Open-source licences',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConfig.appName,
                    applicationVersion: '${AppConfig.version} (${AppConfig.build})',
                    applicationIcon: const Padding(padding: EdgeInsets.all(12), child: AppMark(size: 48)),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              Center(
                child: Text('Map data © OpenStreetMap contributors', style: TextStyle(color: context.muted, fontSize: 11)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.subtitle, this.url, this.onTap});

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? url;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.98,
      onTap: onTap ?? (url == null ? null : () => openLink(url!)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: ShapeDecoration(
                color: context.ink,
                shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Icon(icon, size: 16, color: context.onInk),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15.5, letterSpacing: -0.3)),
                  if (subtitle != null) Text(subtitle!, style: TextStyle(color: context.muted, fontSize: 13)),
                ],
              ),
            ),
            Icon(url != null ? CupertinoIcons.arrow_up_right : CupertinoIcons.chevron_right, size: 16, color: context.muted),
          ],
        ),
      ),
    );
  }
}
