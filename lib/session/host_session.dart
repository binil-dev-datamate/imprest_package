import 'dart:async';

import 'package:flutter/foundation.dart';

/// Session received from the Accounting host via INIT_SESSION.
class HostSession {
  final int companyId;
  final String companyName;
  final int branchId;
  final String branchName;
  final int financialYearId;
  final String finYear;
  final String currency;
  final String token;
  final int userId;
  final String userName;

  const HostSession({
    required this.companyId,
    required this.companyName,
    required this.branchId,
    required this.branchName,
    required this.financialYearId,
    required this.finYear,
    required this.currency,
    required this.token,
    required this.userId,
    required this.userName,
  });

  String get label => '$companyName · $branchName · $finYear';

  static HostSession? tryParse(Map payload) {
    final context = payload['context'];
    final auth = payload['auth'];
    final user = payload['user'];
    if (context is! Map) return null;

    final companyId = _asInt(context['companyId']);
    final branchId = _asInt(context['branchId']);
    final financialYearId = _asInt(context['financialYearId']);
    if (companyId == null || branchId == null || financialYearId == null) {
      return null;
    }

    return HostSession(
      companyId: companyId,
      companyName: context['companyName']?.toString() ?? '',
      branchId: branchId,
      branchName: context['branchName']?.toString() ?? '',
      financialYearId: financialYearId,
      finYear: context['finYear']?.toString() ?? '',
      currency: context['currency']?.toString() ?? '',
      token: auth is Map ? auth['token']?.toString() ?? '' : '',
      userId: user is Map ? (_asInt(user['id']) ?? 0) : 0,
      userName: user is Map ? user['name']?.toString() ?? '' : '',
    );
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

/// Holds the current host session for the whole Imprest app.
class HostSessionStore extends ChangeNotifier {
  HostSession? _session;
  final List<Completer<HostSession?>> _waiters = [];

  HostSession? get session => _session;

  /// Goes up by one each time the host sends a session.
  int get generation => _generation;
  int _generation = 0;

  String get sessionLabel => _session?.label ?? 'Waiting for session';

  void apply(HostSession session) {
    _session = session;
    _generation++;
    final waiters = List<Completer<HostSession?>>.of(_waiters);
    _waiters.clear();
    for (final waiter in waiters) {
      if (!waiter.isCompleted) waiter.complete(session);
    }
    notifyListeners();
  }

  /// Completes with the next session the host sends, or null after [timeout].
  Future<HostSession?> nextSession({Duration timeout = const Duration(seconds: 15)}) {
    final waiter = Completer<HostSession?>();
    _waiters.add(waiter);
    return waiter.future.timeout(timeout, onTimeout: () {
      _waiters.remove(waiter);
      return null;
    });
  }
}
