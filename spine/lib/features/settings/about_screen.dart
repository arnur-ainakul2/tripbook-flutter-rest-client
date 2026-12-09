import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/env.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  String get _mode {
    if (kReleaseMode) return 'release';
    if (kProfileMode) return 'profile';
    return 'debug';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About')),
    body: FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final info = snapshot.data;
        return ListView(
          children: [
            const SizedBox(height: 16),
            const Icon(Icons.auto_stories, size: 72),
            const SizedBox(height: 8),
            Center(
              child: Text(
                info == null
                    ? 'Version ...'
                    : 'Version ${info.version} (${info.buildNumber})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 24),
            ..._details(context, info),
          ],
        );
      },
    ),
  );

  List<Widget> _details(BuildContext context, PackageInfo? info) => [
    ListTile(
      leading: const Icon(Icons.build_outlined),
      title: const Text('Build mode'),
      subtitle: Text(_mode),
    ),
    ListTile(
      leading: const Icon(Icons.eco_outlined),
      title: const Text('Environment'),
      subtitle: Text(Env.name),
    ),
    ListTile(
      leading: const Icon(Icons.public),
      title: const Text('Catalogue host'),
      subtitle: Text(Env.booksHost),
    ),
    ListTile(
      leading: const Icon(Icons.cloud_outlined),
      title: const Text('Shelf host'),
      subtitle: Text(Env.shelfHost),
    ),
    ListTile(
      leading: const Icon(Icons.fingerprint),
      title: const Text('applicationId'),
      subtitle: Text(info?.packageName ?? 'kz.arnur.spine'),
    ),
    const Divider(),
    ListTile(
      leading: const Icon(Icons.description_outlined),
      title: const Text('Open-source licences'),
      subtitle: const Text('Packages bundled with this build'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => showLicensePage(
        context: context,
        applicationName: info?.appName ?? 'Spine',
        applicationVersion: info == null
            ? null
            : '${info.version} (${info.buildNumber})',
      ),
    ),
  ];
}
