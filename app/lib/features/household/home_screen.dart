import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_controller.dart';
import 'household_controller.dart';

/// Skrin utama selepas log masuk: senarai household, cipta, jemput.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(householdProvider.notifier).load());
  }

  void _createHousehold() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Cipta Household'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'cth. Keluarga Kami'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              final ok = await ref.read(householdProvider.notifier).create(name);
              if (ctx.mounted && ok) Navigator.pop(ctx);
            },
            child: const Text('Cipta'),
          ),
        ],
      ),
    );
  }

  void _invite(int householdId) async {
    final token =
        await ref.read(householdProvider.notifier).invite(householdId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text(token == null
            ? 'Gagal cipta jemputan.'
            : 'Kod jemputan: $token'),
        duration: const Duration(seconds: 8),
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'owner':
        return 'Owner';
      case 'admin':
        return 'Admin';
      case 'adult_member':
        return 'Adult Member';
      case 'member':
        return 'Member';
      case 'viewer':
        return 'Viewer';
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(householdProvider);
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('RumahKita'),
            if (auth.user != null)
              Text(
                'Hai, ${auth.user!.name}',
                style: theme.textTheme.bodySmall?.copyWith(color: const Color(0xFF6E6A60)),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Log keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_home_rounded),
        label: const Text('Cipta Household'),
        onPressed: _createHousehold,
      ),
      body: RefreshIndicator(
        color: const Color(0xFF5C7A5C),
        onRefresh: () => ref.read(householdProvider.notifier).load(),
        child: state.loading && state.households.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : state.households.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 120),
                      Column(
                        children: [
                          Icon(Icons.home_outlined,
                              size: 72, color: const Color(0xFF8FA98F).withOpacity(0.6)),
                          const SizedBox(height: 16),
                          Text(
                            'Belum ada household',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Cipta household pertama anda,\nkemudian jemput ahli keluarga.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xFF6E6A60)),
                          ),
                        ],
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 96, top: 8),
                    children: [
                      if (state.error != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(state.error!,
                              style: const TextStyle(color: Color(0xFFB3554D))),
                        ),
                      for (final hh in state.households)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF8FA98F).withOpacity(0.18),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Icon(Icons.family_restroom_rounded,
                                          color: Color(0xFF3E5A3E)),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        hh.name,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Jemput ahli',
                                      icon: const Icon(Icons.person_add_alt_rounded,
                                          color: Color(0xFF5C7A5C)),
                                      onPressed: () => _invite(hh.id),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final m in hh.members)
                                      Chip(
                                        avatar: const Icon(Icons.circle,
                                            size: 8, color: Color(0xFF8FA98F)),
                                        label: Text(
                                          '${m.name} · ${_roleLabel(m.role)}',
                                          style: const TextStyle(fontSize: 12.5),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}
