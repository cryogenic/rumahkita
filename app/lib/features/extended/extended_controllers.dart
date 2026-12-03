import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

// ---------------------------------------------------------------------------
// Expenses
// ---------------------------------------------------------------------------

class Expense {
  Expense({
    required this.id,
    required this.title,
    required this.type,
    required this.amountSen,
    required this.spentAt,
    required this.status,
    this.category,
    this.dueDate,
  });

  final int id;
  final String title;
  final String type; // bill, expense
  final int amountSen;
  final DateTime spentAt;
  final String status; // paid, unpaid
  final String? category;
  final DateTime? dueDate;

  double get amount => amountSen / 100;

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
        id: json['id'] as int,
        title: json['title'] as String,
        type: json['type'] as String,
        amountSen: json['amount_sen'] as int,
        spentAt: DateTime.parse(json['spent_at'] as String),
        status: json['status'] as String,
        category: json['category'] as String?,
        dueDate: json['due_date'] != null ? DateTime.parse(json['due_date'] as String) : null,
      );
}

class ExpenseSummary {
  ExpenseSummary({required this.totalPaid, required this.totalUnpaidBills, required this.byCategory});

  final int totalPaid;
  final int totalUnpaidBills;
  final Map<String, int> byCategory;

  factory ExpenseSummary.fromJson(Map<String, dynamic> json) => ExpenseSummary(
        totalPaid: json['total_paid_sen'] as int,
        totalUnpaidBills: json['total_unpaid_bills_sen'] as int,
        byCategory: (json['by_category_sen'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, v as int)),
      );
}

class ExpenseState {
  const ExpenseState({this.expenses = const [], this.summary, this.loading = false, this.error});

  final List<Expense> expenses;
  final ExpenseSummary? summary;
  final bool loading;
  final String? error;

  ExpenseState copyWith({List<Expense>? expenses, ExpenseSummary? summary, bool? loading, String? error, bool clearError = false}) =>
      ExpenseState(
        expenses: expenses ?? this.expenses,
        summary: summary ?? this.summary,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class ExpenseController extends Notifier<ExpenseState> {
  @override
  ExpenseState build() => const ExpenseState();

  Future<void> load(int householdId) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final now = DateTime.now();
      final res = await ref
          .read(apiClientProvider)
          .get('/households/$householdId/expenses?month=${now.month}&year=${now.year}');
      state = state.copyWith(
        loading: false,
        expenses: (res['expenses'] as List<dynamic>)
            .map((e) => Expense.fromJson(e as Map<String, dynamic>))
            .toList(),
        summary: ExpenseSummary.fromJson(res['summary'] as Map<String, dynamic>),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> add(int householdId, String title, double amount, {required bool isBill, String? category, DateTime? dueDate}) async {
    try {
      final now = DateTime.now();
      await ref.read(apiClientProvider).post('/households/$householdId/expenses', {
        'title': title,
        'type': isBill ? 'bill' : 'expense',
        if (category != null && category.isNotEmpty) 'category': category,
        'amount_sen': (amount * 100).round(),
        'spent_at': now.toIso8601String().substring(0, 10),
        if (isBill && dueDate != null) 'due_date': dueDate.toIso8601String().substring(0, 10),
        if (isBill) 'status': 'unpaid',
      });
      await load(householdId);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return false;
    }
  }

  Future<void> markPaid(int householdId, Expense e) async {
    try {
      await ref.read(apiClientProvider).patch('/households/$householdId/expenses/${e.id}', {'status': 'paid'});
      await load(householdId);
    } on ApiException catch (e2) {
      state = state.copyWith(error: e2.message);
    }
  }
}

final expenseProvider = NotifierProvider<ExpenseController, ExpenseState>(ExpenseController.new);

// ---------------------------------------------------------------------------
// Inventory
// ---------------------------------------------------------------------------

class InventoryItem {
  InventoryItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.category,
    this.location,
    this.warrantyUntil,
    this.expiresAt,
  });

  final int id;
  final String name;
  final int quantity;
  final String? category;
  final String? location;
  final DateTime? warrantyUntil;
  final DateTime? expiresAt;

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
        id: json['id'] as int,
        name: json['name'] as String,
        quantity: (json['quantity'] ?? 1) as int,
        category: json['category'] as String?,
        location: json['location'] as String?,
        warrantyUntil: json['warranty_until'] != null ? DateTime.parse(json['warranty_until'] as String) : null,
        expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at'] as String) : null,
      );
}

class InventoryState {
  const InventoryState({this.items = const [], this.loading = false, this.error});

  final List<InventoryItem> items;
  final bool loading;
  final String? error;

  InventoryState copyWith({List<InventoryItem>? items, bool? loading, String? error, bool clearError = false}) =>
      InventoryState(
        items: items ?? this.items,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class InventoryController extends Notifier<InventoryState> {
  @override
  InventoryState build() => const InventoryState();

  Future<void> load(int householdId, {String? search}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/households/$householdId/inventory${search != null && search.isNotEmpty ? '?search=$search' : ''}');
      state = state.copyWith(
        loading: false,
        items: (res['items'] as List<dynamic>)
            .map((i) => InventoryItem.fromJson(i as Map<String, dynamic>))
            .toList(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> add(int householdId, String name, int quantity, {String? location, String? category}) async {
    try {
      await ref.read(apiClientProvider).post('/households/$householdId/inventory', {
        'name': name,
        'quantity': quantity,
        if (location != null && location.isNotEmpty) 'location': location,
        if (category != null && category.isNotEmpty) 'category': category,
      });
      await load(householdId);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return false;
    }
  }
}

final inventoryProvider = NotifierProvider<InventoryController, InventoryState>(InventoryController.new);

// ---------------------------------------------------------------------------
// Notes
// ---------------------------------------------------------------------------

class Note {
  Note({
    required this.id,
    required this.title,
    required this.isPinned,
    this.body,
    this.category,
  });

  final int id;
  final String title;
  final bool isPinned;
  final String? body;
  final String? category;

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: json['id'] as int,
        title: json['title'] as String,
        isPinned: json['is_pinned'] == true,
        body: json['body'] as String?,
        category: json['category'] as String?,
      );
}

class NoteState {
  const NoteState({this.notes = const [], this.loading = false, this.error});

  final List<Note> notes;
  final bool loading;
  final String? error;

  NoteState copyWith({List<Note>? notes, bool? loading, String? error, bool clearError = false}) =>
      NoteState(
        notes: notes ?? this.notes,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class NoteController extends Notifier<NoteState> {
  @override
  NoteState build() => const NoteState();

  Future<void> load(int householdId, {String? search}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/households/$householdId/notes${search != null && search.isNotEmpty ? '?search=$search' : ''}');
      state = state.copyWith(
        loading: false,
        notes: (res['notes'] as List<dynamic>)
            .map((n) => Note.fromJson(n as Map<String, dynamic>))
            .toList(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> add(int householdId, String title, String? body, {bool pinned = false}) async {
    try {
      await ref.read(apiClientProvider).post('/households/$householdId/notes', {
        'title': title,
        if (body != null && body.isNotEmpty) 'body': body,
        'is_pinned': pinned,
      });
      await load(householdId);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return false;
    }
  }

  Future<void> togglePin(int householdId, Note note) async {
    try {
      await ref.read(apiClientProvider).patch('/households/$householdId/notes/${note.id}', {'is_pinned': !note.isPinned});
      await load(householdId);
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
    }
  }
}

final noteProvider = NotifierProvider<NoteController, NoteState>(NoteController.new);
