import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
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
                      'Save exactly where I parked, add a photo and a time limit, and find my way back to my vehicle by foot, car, bike, bus, train or tram.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.muted, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              if (kIsWeb)
                const GlassGroup(header: 'Android app', children: [
                  _Row(
                    icon: CupertinoIcons.device_phone_portrait,
                    title: 'Get the Android app',
                    subtitle: 'Adds alerts and reminders that work with the screen off',
                    url: '${AppConfig.githubUrl}/releases/latest',
                  ),
                ])
              else
              ListenableBuilder(
                listenable: updater,
                builder: (context, _) {
                  final u = updater.latest;
                  final (String title, String sub) = switch (updater.status) {
                    UpdateStatus.checking => ('Checking for updates…', 'Looking for a newer version'),
                    UpdateStatus.available => ('Update to ${u!.version}', 'Build ${u.build} · tap to download and install'),
                    UpdateStatus.upToDate => ('I have the latest version', 'Tap to check again'),
                    UpdateStatus.failed => ("Couldn't check for updates", 'Check the connection and tap to try again'),
                    UpdateStatus.idle => ('Check for updates', 'New versions install over this one and keep my spots'),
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
                    kIsWeb
                        ? 'No account, no ads, no tracking. My spots, photos and vehicles are stored only in this browser on this device. '
                            'Location is used while this page is open to save my spot and to show how far away my vehicle is. '
                            'Map data comes from OpenStreetMap; directions open in Google Maps.'
                        : 'No account, no ads, no tracking. My spots, photos and vehicles are stored only on this phone. '
                            'Location is used to save my spot and to alert me within 15 m of my vehicle; while a vehicle is parked, '
                            'Android shows a notification so I always know location is in use. Map data comes from OpenStreetMap; '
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
