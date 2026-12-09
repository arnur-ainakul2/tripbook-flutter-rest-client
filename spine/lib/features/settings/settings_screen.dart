import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/storage/photo_store.dart';
import '../../core/ui/app_routes.dart';
import '../auth/auth_model.dart';
import 'settings_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickPhoto(BuildContext context) async {
    final status = await Permission.photos.request();
    if (status.isPermanentlyDenied) {
      if (!context.mounted) return;
      final open = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Photo permission is blocked'),
          content: const Text(
            'Allow photo access in the system settings to choose a profile photo.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Open settings'),
            ),
          ],
        ),
      );
      if (open == true) await openAppSettings();
      return;
    }
    if (!status.isGranted && !status.isLimited) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo permission is required.')),
        );
      }
      return;
    }
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return; // Cancel -> null
    try {
      // The picker writes to the cache; copy it to Documents before saving.
      final durable = await context.read<PhotoStore>().persist(picked.path);
      if (!context.mounted) return;
      await context.read<SettingsModel>().setAvatarPath(durable);
    } on FileSystemException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save the photo.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          _profile(context, theme, settings),
          const Divider(),
          SwitchListTile(
            value: settings.dark,
            onChanged: (value) => unawaited(settings.setDark(value)),
            title: const Text('Dark mode'),
            subtitle: const Text('Easier on the eyes at night'),
            secondary: const Icon(Icons.dark_mode_outlined),
          ),
          const Divider(),
          _links(context),
        ],
      ),
    );
  }

  Widget _profile(
    BuildContext context,
    ThemeData theme,
    SettingsModel settings,
  ) {
    final avatarPath = settings.avatarPath;
    return Column(
      children: [
        CircleAvatar(
          radius: 44,
          backgroundColor: theme.colorScheme.secondaryContainer,
          backgroundImage: avatarPath == null
              ? null
              : FileImage(File(avatarPath)),
          child: avatarPath == null ? const Icon(Icons.person, size: 44) : null,
        ),
        TextButton.icon(
          onPressed: () => unawaited(_pickPhoto(context)),
          icon: const Icon(Icons.photo_camera_outlined),
          label: const Text('Change photo'),
        ),
      ],
    );
  }

  Widget _links(BuildContext context) => Column(
    children: [
      ListTile(
        leading: const Icon(Icons.info_outline),
        title: const Text('About'),
        subtitle: const Text('Version, build mode and environment'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => unawaited(Navigator.of(context).pushNamed(Routes.about)),
      ),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('Sign out'),
        subtitle: const Text('Clears the session token'),
        onTap: () => unawaited(context.read<AuthModel>().signOut()),
      ),
    ],
  );
}
