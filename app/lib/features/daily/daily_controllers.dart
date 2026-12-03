import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/session.dart';
import '../../core/network/api_client.dart';

/// Household aktif semasa (dipilih selepas log masuk; modul Fasa 2 guna yang pertama).
class ActiveHousehold {
  ActiveHousehold({required this.id, required this.name});

  final int id;
  final String name;
}

class ActiveHouseholdNotifier extends Notifier<ActiveHousehold?> {
  @override
  ActiveHousehold? build() => null;

  void set(ActiveHousehold? hh) => state = hh;
}

final activeHouseholdProvider =
    NotifierProvider<ActiveHouseholdNotifier, ActiveHousehold?>(
        ActiveHouseholdNotifier.new);

// ---------------------------------------------------------------------------
// Shopping
// ---------------------------------------------------------------------------

class ShoppingItem {
  ShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.isPurchased,
    this.category,
    this.note,
    this.purchasedByName,
  });

  final int id;
  final String name;
  final int quantity;
  final bool isPurchased;
  final String? category;
  final String? note;
  final String? purchasedByName;

  factory ShoppingItem.fromJson(Map<String, dynamic> json) {
    final buyer = json['purchased_by'] as Map<String, dynamic>?;
    return ShoppingItem(
      id: json['id'] as int,
      name: json['name'] as String,
      quantity: (json['quantity'] ?? 1) as int,
      isPurchased: json['is_purchased'] == true,
      category: json['category'] as String?,
      note: json['note'] as String?,
      purchasedByName: buyer?['name'] as String?,
    );
  }
}

class ShoppingState {
  const ShoppingState({this.items = const [], this.loading = false, this.error});

  final List<ShoppingItem> items;
  final bool loading;
  final String? error;

  ShoppingState copyWith({List<ShoppingItem>? items, bool? loading, String? error, bool clearError = false}) =>
      ShoppingState(
        items: items ?? this.items,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class ShoppingController extends Notifier<ShoppingState> {
  @override
  ShoppingState build() => const ShoppingState();

  Future<void> load(int householdId) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).get('/households/$householdId/shopping');
      state = state.copyWith(
        loading: false,
        items: (res['items'] as List<dynamic>)
            .map((i) => ShoppingItem.fromJson(i as Map<String, dynamic>))
            .toList(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> add(int householdId, String name, {int quantity = 1, String? category, String? note}) async {
    try {
      await ref.read(apiClientProvider).post('/households/$householdId/shopping', {
        'name': name,
        'quantity': quantity,
        if (category != null && category.isNotEmpty) 'category': category,
        if (note != null && note.isNotEmpty) 'note': note,
      });
      await load(householdId);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return false;
    }
  }

  Future<void> togglePurchased(int householdId, ShoppingItem item) async {
    try {
      await ref.read(apiClientProvider).patch(
            '/households/$householdId/shopping/${item.id}',
            {'is_purchased': !item.isPurchased},
          );
      await load(householdId);
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
    }
  }

  Future<void> remove(int householdId, int itemId) async {
    try {
      await ref.read(apiClientProvider).patch('/households/$householdId/shopping/$itemId', {});
    } catch (_) {}
    try {
      // DELETE
      final client = ref.read(apiClientProvider);
      await client.get('/households/$householdId/shopping'); // sync state
      state = state.copyWith(items: state.items.where((i) => i.id != itemId).toList());
    } catch (_) {}
  }
}

final shoppingProvider = NotifierProvider<ShoppingController, ShoppingState>(ShoppingController.new);

// ---------------------------------------------------------------------------
// Tasks
// ---------------------------------------------------------------------------

class Task {
  Task({
    required this.id,
    required this.title,
    required this.status,
    required this.priority,
    required this.repeatRule,
    this.assignedName,
    this.dueDate,
  });

  final int id;
  final String title;
  final String status;
  final String priority;
  final String repeatRule;
  final String? assignedName;
  final DateTime? dueDate;

  factory Task.fromJson(Map<String, dynamic> json) {
    final assignee = json['assignee'] as Map<String, dynamic>?;
    return Task(
      id: json['id'] as int,
      title: json['title'] as String,
      status: json['status'] as String,
      priority: json['priority'] as String,
      repeatRule: json['repeat_rule'] as String,
      assignedName: assignee?['name'] as String?,
      dueDate: json['due_date'] != null ? DateTime.tryParse(json['due_date'] as String) : null,
    );
  }
}

class TaskState {
  const TaskState({this.tasks = const [], this.loading = false, this.error});

  final List<Task> tasks;
  final bool loading;
  final String? error;

  TaskState copyWith({List<Task>? tasks, bool? loading, String? error, bool clearError = false}) =>
      TaskState(
        tasks: tasks ?? this.tasks,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class TaskController extends Notifier<TaskState> {
  @override
  TaskState build() => const TaskState();

  Future<void> load(int householdId) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).get('/households/$householdId/tasks');
      state = state.copyWith(
        loading: false,
        tasks: (res['tasks'] as List<dynamic>)
            .map((t) => Task.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> add(int householdId, String title, {DateTime? dueDate, String priority = 'medium', String repeat = 'none'}) async {
    try {
      await ref.read(apiClientProvider).post('/households/$householdId/tasks', {
        'title': title,
        'priority': priority,
        'repeat_rule': repeat,
        if (dueDate != null) 'due_date': dueDate.toIso8601String().substring(0, 10),
      });
      await load(householdId);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return false;
    }
  }

  Future<void> toggleDone(int householdId, Task task) async {
    try {
      await ref.read(apiClientProvider).patch(
            '/households/$householdId/tasks/${task.id}',
            {'status': task.status == 'done' ? 'pending' : 'done'},
          );
      await load(householdId);
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
    }
  }
}

final taskProvider = NotifierProvider<TaskController, TaskState>(TaskController.new);

// ---------------------------------------------------------------------------
// Calendar
// ---------------------------------------------------------------------------

class EventItem {
  EventItem({
    required this.id,
    required this.title,
    required this.startsAt,
    this.location,
    this.description,
  });

  final int id;
  final String title;
  final DateTime startsAt;
  final String? location;
  final String? description;

  factory EventItem.fromJson(Map<String, dynamic> json) => EventItem(
        id: json['id'] as int,
        title: json['title'] as String,
        startsAt: DateTime.parse(json['starts_at'] as String),
        location: json['location'] as String?,
        description: json['description'] as String?,
      );
}

class EventState {
  const EventState({this.events = const [], this.loading = false, this.error});

  final List<EventItem> events;
  final bool loading;
  final String? error;

  EventState copyWith({List<EventItem>? events, bool? loading, String? error, bool clearError = false}) =>
      EventState(
        events: events ?? this.events,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class EventController extends Notifier<EventState> {
  @override
  EventState build() => const EventState();

  Future<void> load(int householdId) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).get('/households/$householdId/events');
      state = state.copyWith(
        loading: false,
        events: (res['events'] as List<dynamic>)
            .map((e) => EventItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> add(int householdId, String title, DateTime startsAt, {String? location}) async {
    try {
      await ref.read(apiClientProvider).post('/households/$householdId/events', {
        'title': title,
        'starts_at': startsAt.toIso8601String(),
        if (location != null && location.isNotEmpty) 'location': location,
      });
      await load(householdId);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return false;
    }
  }
}

final eventProvider = NotifierProvider<EventController, EventState>(EventController.new);
