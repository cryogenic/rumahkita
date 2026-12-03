import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../daily/daily_controllers.dart';
import 'extended_controllers.dart';

/// Skrin modul lanjutan: Bil · Inventori · Nota.
class ExtendedScreen extends ConsumerStatefulWidget {
  const ExtendedScreen({super.key});

  @override
  ConsumerState<ExtendedScreen> createState() => _ExtendedScreenState();
}

class _ExtendedScreenState extends ConsumerState<ExtendedScreen> {
  int _tab = 0;
  int? _loadedHouseholdId;

  @override
  Widget build(BuildContext context) {
    final hh = ref.watch(activeHouseholdProvider);
    final theme = Theme.of(context);

    if (hh == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_loadedHouseholdId != hh.id) {
      _loadedHouseholdId = hh.id;
      Future.microtask(() {
        ref.read(expenseProvider.notifier).load(hh.id);
        ref.read(inventoryProvider.notifier).load(hh.id);
        ref.read(noteProvider.notifier).load(hh.id);
      });
    }

    Widget? fab;
    if (_tab == 0) {
      fab = FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Rekod'),
        onPressed: () => _addExpense(hh.id),
      );
    } else if (_tab == 1) {
      fab = FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Barangan'),
        onPressed: () => _addInventory(hh.id),
      );
    } else {
      fab = FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5C7A5C),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Nota'),
        onPressed: () => _addNote(hh.id),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(hh.name)),
      floatingActionButton: fab,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, icon: Icon(Icons.receipt_long_rounded), label: Text('Bil')),
                ButtonSegment(value: 1, icon: Icon(Icons.inventory_2_outlined), label: Text('Inventori')),
                ButtonSegment(value: 2, icon: Icon(Icons.sticky_note_2_outlined), label: Text('Nota')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? const _ExpenseView()
                : _tab == 1
                    ? const _InventoryView()
                    : const _NoteView(),
          ),
        ],
      ),
    );
  }

  String _rm(int sen) {
    final v = sen / 100;
    return 'RM${v.toStringAsFixed(v.truncateToDouble() == v ? 2 : 2)}';
  }

  void _addExpense(int hhId) {
    final title = TextEditingController();
    final amount = TextEditingController();
    final category = TextEditingController();
    bool isBill = false;
    DateTime? due;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Tambah Rekod'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, autofocus: true, decoration: const InputDecoration(hintText: 'cth. Bil Elektrik')),
              const SizedBox(height: 12),
              TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(hintText: 'Jumlah (RM)')),
              const SizedBox(height: 12),
              TextField(controller: category, decoration: const InputDecoration(hintText: 'Kategori (pilihan)')),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ini bil'),
                value: isBill,
                activeColor: const Color(0xFF5C7A5C),
                onChanged: (v) => setD(() => isBill = v),
              ),
              if (isBill)
                Row(children: [
                  Expanded(
                    child: Text(due == null
                        ? 'Tiada tarikh perlu bayar'
                        : 'Perlu bayar: ${due!.day}/${due!.month}/${due!.year}'),
                  ),
                  TextButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        firstDate: DateTime.now(),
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
                final amt = double.tryParse(amount.text) ?? 0;
                if (title.text.trim().isEmpty || amt <= 0) return;
                final ok = await ref.read(expenseProvider.notifier).add(
                      hhId,
                      title.text.trim(),
                      amt,
                      isBill: isBill,
                      category: category.text.trim(),
                      dueDate: due,
                    );
                if (ctx.mounted && ok) Navigator.pop(ctx);
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
  }

  void _addInventory(int hhId) {
    final name = TextEditingController();
    final qty = TextEditingController(text: '1');
    final location = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Tambah Barangan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, autofocus: true, decoration: const InputDecoration(hintText: 'cth. Peti Sejuk')),
            const SizedBox(height: 12),
            TextField(controller: qty, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'Kuantiti')),
            const SizedBox(height: 12),
            TextField(controller: location, decoration: const InputDecoration(hintText: 'Lokasi simpanan (pilihan)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              final ok = await ref.read(inventoryProvider.notifier).add(
                    hhId,
                    name.text.trim(),
                    int.tryParse(qty.text) ?? 1,
                    location: location.text.trim(),
                  );
              if (ctx.mounted && ok) Navigator.pop(ctx);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _addNote(int hhId) {
    final title = TextEditingController();
    final body = TextEditingController();
    bool pinned = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Tambah Nota'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: title, autofocus: true, decoration: const InputDecoration(hintText: 'Tajuk')),
              const SizedBox(height: 12),
              TextField(controller: body, maxLines: 3, decoration: const InputDecoration(hintText: 'Kandungan')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin nota'),
                value: pinned,
                activeColor: const Color(0xFF5C7A5C),
                onChanged: (v) => setD(() => pinned = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (title.text.trim().isEmpty) return;
                final ok = await ref
                    .read(noteProvider.notifier)
                    .add(hhId, title.text.trim(), body.text.trim(), pinned: pinned);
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

class _ExpenseView extends ConsumerWidget {
  const _ExpenseView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(expenseProvider);
    final hh = ref.watch(activeHouseholdProvider);
    final theme = Theme.of(context);

    if (hh == null) return const SizedBox.shrink();
    if (state.loading && state.expenses.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    String rm(int sen) {
      final v = sen / 100;
      return 'RM${v.toStringAsFixed(2)}';
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 4),
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(state.error!, style: const TextStyle(color: Color(0xFFB3554D))),
          ),
        if (state.summary != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ringkasan ${state.summary!.byCategory.isEmpty ? '' : ''}bulan ini',
                      style: theme.textTheme.titleSmall?.copyWith(color: const Color(0xFF3E5A3E))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dibayar', style: theme.textTheme.bodySmall),
                            Text(rm(state.summary!.totalPaid),
                                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Bil belum bayar', style: theme.textTheme.bodySmall),
                            Text(rm(state.summary!.totalUnpaidBills),
                                style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: state.summary!.totalUnpaidBills > 0
                                        ? const Color(0xFFB3554D)
                                        : const Color(0xFF3E5A3E))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        for (final e in state.expenses)
          Card(
            child: ListTile(
              leading: Icon(
                e.type == 'bill' ? Icons.receipt_long_rounded : Icons.shopping_bag_outlined,
                color: const Color(0xFF5C7A5C),
              ),
              title: Text(e.title),
              subtitle: Wrap(
                spacing: 6,
                children: [
                  if (e.category != null && e.category!.isNotEmpty)
                    Text(e.category!, style: theme.textTheme.bodySmall),
                  if (e.type == 'bill' && e.status == 'unpaid' && e.dueDate != null)
                    Text(
                      'Perlu bayar ${e.dueDate!.day}/${e.dueDate!.month}',
                      style: theme.textTheme.bodySmall?.copyWith(color: const Color(0xFFB3554D), fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              trailing: e.type == 'bill' && e.status == 'unpaid'
                  ? TextButton(
                      onPressed: () => ref.read(expenseProvider.notifier).markPaid(hh.id, e),
                      child: const Text('Bayar'),
                    )
                  : Text(
                      e.status == 'unpaid' ? 'Belum bayar' : rm(e.amountSen),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
      ],
    );
  }
}

class _InventoryView extends ConsumerWidget {
  const _InventoryView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inventoryProvider);
    final theme = Theme.of(context);

    if (state.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.items.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xFF8FA98F)),
            SizedBox(height: 12),
            Text('Tiada barangan direkod'),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 4),
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(state.error!, style: const TextStyle(color: Color(0xFFB3554D))),
          ),
        for (final i in state.items)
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
                child: Text('${i.quantity}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF3E5A3E))),
              ),
              title: Text(i.name),
              subtitle: Wrap(
                spacing: 8,
                children: [
                  if (i.location != null && i.location!.isNotEmpty)
                    Text('📍 ${i.location}', style: theme.textTheme.bodySmall),
                  if (i.category != null && i.category!.isNotEmpty)
                    Text(i.category!, style: theme.textTheme.bodySmall),
                  if (i.warrantyUntil != null)
                    Text('Jaminan smpi ${i.warrantyUntil!.year}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _NoteView extends ConsumerWidget {
  const _NoteView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(noteProvider);
    final hh = ref.watch(activeHouseholdProvider);
    final theme = Theme.of(context);

    if (hh == null) return const SizedBox.shrink();
    if (state.loading && state.notes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.notes.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sticky_note_2_outlined, size: 64, color: Color(0xFF8FA98F)),
            SizedBox(height: 12),
            Text('Tiada nota'),
          ],
        ),
      );
    }

    final pinned = state.notes.where((n) => n.isPinned).toList();
    final others = state.notes.where((n) => !n.isPinned).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 96, top: 4),
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(state.error!, style: const TextStyle(color: Color(0xFFB3554D))),
          ),
        for (final n in [...pinned, ...others])
          Card(
            child: ListTile(
              leading: Icon(
                n.isPinned ? Icons.push_pin_rounded : Icons.sticky_note_2_outlined,
                color: n.isPinned ? const Color(0xFFD9A48F) : const Color(0xFF8FA98F),
              ),
              title: Text(n.title),
              subtitle: n.body != null && n.body!.isNotEmpty
                  ? Text(n.body!, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall)
                  : null,
              trailing: IconButton(
                icon: Icon(
                  n.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  size: 20,
                  color: n.isPinned ? const Color(0xFFD9A48F) : const Color(0xFF6E6A60),
                ),
                onPressed: () => ref.read(noteProvider.notifier).togglePin(hh.id, n),
              ),
            ),
          ),
      ],
    );
  }
}
