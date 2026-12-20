import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/remote/api_service.dart';
import '../../state/app_controller.dart';
import '../../utils/formatters.dart';
import '../../models/food_item.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _url;
  bool _testing = false;
  bool _savingUrl = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: context.read<AppController>().apiBaseUrl);
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _saveUrl() async {
    setState(() => _savingUrl = true);
    try {
      await context.read<AppController>().saveApiBaseUrl(_url.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backend address saved.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _savingUrl = false);
    }
  }

  Future<void> _test() async {
    setState(() => _testing = true);
    final ok = await context.read<AppController>().testConnection();
    if (!mounted) return;
    setState(() => _testing = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Backend connection successful.' : 'Cannot connect. Check the server address and backend status.')));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final user = controller.session!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(radius: 27, child: Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(user.email, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.sync_rounded),
                    const SizedBox(width: 9),
                    Text('Data synchronisation', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 14),
                _StatusLine(label: 'Connection', value: controller.isOnline ? 'Connected' : 'Offline'),
                _StatusLine(label: 'Pending changes', value: controller.pendingCount.toString()),
                _StatusLine(label: 'Conflicts to review', value: controller.conflictCount.toString()),
                _StatusLine(label: 'Last sync', value: controller.lastSyncTime == null ? 'Not synced yet' : formatDateTime(DateTime.tryParse(controller.lastSyncTime!)), last: true),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: controller.syncing ? null : controller.syncNow,
                    icon: controller.syncing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.sync),
                    label: Text(controller.syncing ? 'Synchronising...' : 'Sync now'),
                  ),
                ),
                if (controller.lastError != null) ...[
                  const SizedBox(height: 8),
                  Text(controller.lastError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
        if (controller.conflictItems.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Conflicts that need your decision', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...controller.conflictItems.map((item) => _ConflictCard(item: item)),
        ],
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Backend connection', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 7),
                const Text('Android Emulator default: http://10.53.13.160:8080. For a physical phone, use your computer’s local Wi-Fi IPv4 address and keep both devices on the same network.'),
                const SizedBox(height: 14),
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'Backend base URL', hintText: 'http://10.53.13.160:8080'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(onPressed: _savingUrl ? null : _saveUrl, child: Text(_savingUrl ? 'Saving...' : 'Save address')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonal(onPressed: _testing ? null : _test, child: Text(_testing ? 'Testing...' : 'Test connection')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('About FoodLedger', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('FoodLedger · CI6330 Food and Drink mobile application'),
                const SizedBox(height: 4),
                const Text('Provider state management · SQLite offline storage · Spring Boot REST API'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('Sign out?'),
                content: const Text('Your locally saved food records will remain on this device.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Sign out')),
                ],
              ),
            );
            if (confirm == true && context.mounted) await context.read<AppController>().signOut();
          },
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error, padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.label, required this.value, this.last = false});
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 10),
      child: Row(children: [Expanded(child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))), Text(value, style: const TextStyle(fontWeight: FontWeight.w700))]),
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({required this.item});
  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<AppController>();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('This item changed on the server after this device last downloaded it.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await controller.resolveConflictUseServer(item);
                    } catch (error) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                    }
                  },
                  child: const Text('Use server copy'),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    try {
                      await controller.resolveConflictKeepLocal(item);
                    } catch (error) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                    }
                  },
                  child: const Text('Keep my edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
