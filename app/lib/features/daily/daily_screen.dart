import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'daily_controllers.dart';

/// Skrin modul harian dengan tab: Beli · Tugasan · Kalendar.
class DailyScreen extends ConsumerStatefulWidget {
  const DailyScreen({super.key});

  @override
  ConsumerState<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends ConsumerState<DailyScreen> {
  int _tab = 0;
  int? _loadedHouseholdId;

  @override
  Widget build(BuildContext context) {
    final hh = ref.watch(activeHouseholdProvider);
    final theme = Theme.of(context);

    if (hh == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Muat data sekali bagi household ini (elak load berulang dalam build)
    if (_loadedHouseholdId != hh.id) {
      _loadedHouseholdId = hh.id;
      Future.microtask(() {
        ref.read(shoppingProvider.notifier).load(hh.id);
        ref.read(taskProvider.notifier).load(hh.id);
        ref.read(eventProvider.notifier).load(hh.id);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(hh.name),
      ),
      floatingActionButton: _fab(hh.id),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, icon: Icon(Icons.shopping_cart_outlined), label: Text('Beli')),
                ButtonSegment(value: 1, icon: Icon(Icons.checklist_rounded), label: Text('Tugasan')),
                ButtonSegment(value: 2, icon: Icon(Icons.event_rounded), label: Text('Kalendar')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? const _ShoppingList()
                : _tab == 1
                    ? const _TaskList()
                    : const _EventList(),
          ),
        ],
      ),
    );
  }

  Widget? _fab(int hhId) {
    if (_tab == 0) {
      return FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Item'),
        onPressed: () => _addShopping(hhId),
      );
    }
    if (_tab == 1) {
      return FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Tugasan'),
        onPressed: () => _addTask(hhId),
      );
    }
    if (_tab == 2) {
      return FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Acara'),
        onPressed: () => _addEvent(hhId),
      );
    }
    return null;
  }

  void _addShopping(int hhId) {
    final name = TextEditingController();
    final qty = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Tambah Item Belian'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'cth. Telur'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Kuantiti'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              final ok = await ref
                  .read(shoppingProvider.notifier)
                  .add(hhId, name.text.trim(), quantity: int.tryParse(qty.text) ?? 1);
              if (ctx.mounted && ok) Navigator.pop(ctx);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _addTask(int hhId) {
    final title = TextEditingController();
    String priority = 'medium';
    String repeat = 'none';
    DateTime? due;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Tambah Tugasan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'cth. Kemas dapur'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: priority,
                    decoration: const InputDecoration(labelText: 'Keutamaan'),
                    items: const [
                      DropdownMenuItem(value: 'low', child: Text('Rendah')),
                      DropdownMenuItem(value: 'medium', child: Text('Sederhana')),
                      DropdownMenuItem(value: 'high', child: Text('Tinggi')),
                    ],
                    onChanged: (v) => setD(() => priority = v ?? 'medium'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: repeat,
                    decoration: const InputDecoration(labelText: 'Ulang'),
                    items: const [
                      DropdownMenuItem(value: 'none', child: Text('Tiada')),
                      DropdownMenuItem(value: 'weekly', child: Text('Mingguan')),
                      DropdownMenuItem(value: 'monthly', child: Text('Bulanan')),
                    ],
                    onChanged: (v) => setD(() => repeat = v ?? 'none'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text(due == null
                      ? 'Tiada tarikh akhir'
                      : 'Tarikh: ${due!.day}/${due!.month}/${due!.year}'),
                ),
                TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setD(() => due = d);
                  },
                  child: const Text('Pilih'),
                ),
              ]),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (title.text.trim().isEmpty) return;
                final ok = await ref
                    .read(taskProvider.notifier)
                    .add(hhId, title.text.trim(), dueDate: due, priority: priority, repeat: repeat);
                if (ctx.mounted && ok) Navigator.pop(ctx);
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  void _addEvent(int hhId) {
    final title = TextEditingController();
    final location = TextEditingController();
    DateTime start = DateTime.now().add(const Duration(hours: 1));
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Tambah Acara'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'cth. Sesam kedai'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: location,
                decoration: const InputDecoration(hintText: 'Lokasi (pilihan)'),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text(
                    '${start.day}/${start.month} ${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setD(() => start = DateTime(d.year, d.month, d.day, start.hour, start.minute));
                  },
                  child: const Text('Tarikh'),
                ),
                TextButton(
                  onPressed: () async {
                    final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(start));
                    if (t != null) setD(() => start = DateTime(start.year, start.month, start.day, t.hour, t.minute));
                  },
                  child: const Text('Masa'),
                ),
              ]),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (title.text.trim().isEmpty) return;
                final ok = await ref
                    .read(eventProvider.notifier)
                    .add(hhId, title.text.trim(), start, location: location.text.trim());
                if (ctx.mounted && ok) Navigator.pop(ctx);
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShoppingList extends ConsumerWidget {
  const _ShoppingList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shoppingProvider);
    final hh = ref.watch(activeHouseholdProvider);
    final theme = Theme.of(context);

    if (hh == null) return const SizedBox.shrink();

    if (state.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.items.isEmpty) {
      return _empty('Senarai masih kosong', 'Tambah barangan yang perlu dibeli.');
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 4),
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(state.error!, style: const TextStyle(color: Color(0xFFB3554D))),
          ),
        for (final item in state.items)
          Card(
            child: ListTile(
              leading: Checkbox(
                value: item.isPurchased,
                activeColor: const Color(0xFF5C7A5C),
                onChanged: (_) =>
                    ref.read(shoppingProvider.notifier).togglePurchased(hh.id, item),
              ),
              title: Text(
                item.isPurchased ? item.name : item.name,
                style: TextStyle(
                  decoration: item.isPurchased ? TextDecoration.lineThrough : null,
                  color: item.isPurchased ? const Color(0xFF6E6A60) : null,
                ),
              ),
              subtitle: Text(
                'x${item.quantity}${item.note != null ? ' · ${item.note}' : ''}'
                '${item.isPurchased && item.purchasedByName != null ? ' · dibeli oleh ${item.purchasedByName}' : ''}',
                style: theme.textTheme.bodySmall?.copyWith(color: const Color(0xFF6E6A60)),
              ),
            ),
          ),
      ],
    );
  }
}

class _TaskList extends ConsumerWidget {
  const _TaskList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(taskProvider);
    final hh = ref.watch(activeHouseholdProvider);
    final theme = Theme.of(context);

    if (hh == null) return const SizedBox.shrink();

    if (state.loading && state.tasks.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.tasks.isEmpty) {
      return _empty('Tiada tugasan', 'Tambah tugasan rumah untuk dikongsi.');
    }

    final pending = state.tasks.where((t) => t.status == 'pending').toList();
    final done = state.tasks.where((t) => t.status == 'done').toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 4),
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(state.error!, style: const TextStyle(color: Color(0xFFB3554D))),
          ),
        for (final t in pending) _taskCard(context, ref, hh.id, t, theme),
        if (done.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text('Selesai', style: theme.textTheme.titleSmall?.copyWith(color: const Color(0xFF6E6A60))),
          ),
          for (final t in done) _taskCard(context, ref, hh.id, t, theme),
        ],
      ],
    );
  }

  Widget _taskCard(BuildContext context, WidgetRef ref, int hhId, Task t, ThemeData theme) {
    final priorityColor = t.priority == 'high'
        ? const Color(0xFFB3554D)
        : t.priority == 'low'
            ? const Color(0xFF8FA98F)
            : const Color(0xFFD9A48F);

    return Card(
      child: ListTile(
        leading: Checkbox(
          value: t.status == 'done',
          activeColor: const Color(0xFF5C7A5C),
          onChanged: (_) => ref.read(taskProvider.notifier).toggleDone(hhId, t),
        ),
        title: Text(
          t.title,
          style: TextStyle(
            decoration: t.status == 'done' ? TextDecoration.lineThrough : null,
            color: t.status == 'done' ? const Color(0xFF6E6A60) : null,
          ),
        ),
        subtitle: Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (t.assignedName != null) Text('👥 ${t.assignedName}', style: theme.textTheme.bodySmall),
            if (t.dueDate != null)
              Text('📅 ${t.dueDate!.day}/${t.dueDate!.month}', style: theme.textTheme.bodySmall),
            if (t.repeatRule != 'none')
              Text(t.repeatRule == 'weekly' ? '🔁 Mingguan' : '🔁 Bulanan', style: theme.textTheme.bodySmall),
          ],
        ),
        trailing: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: priorityColor, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _EventList extends ConsumerWidget {
  const _EventList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(eventProvider);
    final theme = Theme.of(context);

    if (state.loading && state.events.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.events.isEmpty) {
      return _empty('Tiada acara', 'Tambah acara keluarga akan datang.');
    }

    // Kumpul mengikut tarikh
    final byDay = <String, List<EventItem>>{};
    for (final e in state.events) {
      final key = '${e.startsAt.day}/${e.startsAt.month}/${e.startsAt.year}';
      byDay.putIfAbsent(key, () => []).add(e);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 4),
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(state.error!, style: const TextStyle(color: Color(0xFFB3554D))),
          ),
        for (final entry in byDay.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Text(entry.key, style: theme.textTheme.titleSmall?.copyWith(color: const Color(0xFF3E5A3E))),
          ),
          for (final e in entry.value)
            Card(
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8FA98F).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${e.startsAt.hour.toString().padLeft(2, '0')}:${e.startsAt.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFF3E5A3E)),
                  ),
                ),
                title: Text(e.title),
                subtitle: e.location != null && e.location!.isNotEmpty
                    ? Text('📍 ${e.location}', style: theme.textTheme.bodySmall)
                    : null,
              ),
            ),
        ],
      ],
    );
  }
}

Widget _empty(String title, String subtitle) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.inbox_outlined, size: 64, color: const Color(0xFF8FA98F).withOpacity(0.6)),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF6E6A60))),
      ],
    ),
  );
}
