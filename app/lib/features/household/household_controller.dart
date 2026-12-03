import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';

class Household {
  Household({required this.id, required this.name, required this.members});

  final int id;
  final String name;
  final List<Member> members;

  factory Household.fromJson(Map<String, dynamic> json) => Household(
        id: json['id'] as int,
        name: json['name'] as String,
        members: ((json['active_members'] ?? json['members']) as List<dynamic>? ?? [])
            .map((m) => Member.fromJson(m as Map<String, dynamic>))
            .toList(),
      );
}

class Member {
  Member({required this.id, required this.role, required this.name, required this.email});

  final int id;
  final String role;
  final String name;
  final String email;

  factory Member.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    return Member(
      id: json['id'] as int,
      role: json['role'] as String,
      name: user?['name'] as String? ?? '',
      email: user?['email'] as String? ?? '',
    );
  }
}

class HouseholdState {
  const HouseholdState({this.households = const [], this.loading = false, this.error, this.lastInviteToken});

  final List<Household> households;
  final bool loading;
  final String? error;
  final String? lastInviteToken;

  HouseholdState copyWith({
    List<Household>? households,
    bool? loading,
    String? error,
    bool clearError = false,
    String? inviteToken,
    bool clearInvite = false,
  }) {
    return HouseholdState(
      households: households ?? this.households,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      lastInviteToken: clearInvite ? null : (inviteToken ?? lastInviteToken),
    );
  }
}

class HouseholdController extends Notifier<HouseholdState> {
  @override
  HouseholdState build() => const HouseholdState();
  Future<void> load() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await ref.read(apiClientProvider).get('/households');
      state = state.copyWith(
        loading: false,
        households: (res['households'] as List<dynamic>)
            .map((h) => Household.fromJson(h as Map<String, dynamic>))
            .toList(),
      );
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
    }
  }

  Future<bool> create(String name) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      await ref.read(apiClientProvider).post('/households', {'name': name});
      await load();
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(loading: false, error: e.message);
      return false;
    }
  }

  Future<String?> invite(int householdId) async {
    state = state.copyWith(clearError: true);
    try {
      final res = await ref
          .read(apiClientProvider)
          .post('/households/$householdId/invitations', {});
      final token = res['invitation']['token'] as String;
      state = state.copyWith(inviteToken: token);
      return token;
    } on ApiException catch (e) {
      state = state.copyWith(error: e.message);
      return null;
    }
  }
}

final householdProvider =
    NotifierProvider<HouseholdController, HouseholdState>(HouseholdController.new);
