import 'package:imprest_cash/session/host_session.dart';

/// No-op bridge when Imprest is not running as web inside a host.
void startHostSessionBridge(HostSessionStore store) {}

/// No-op when there is no host to close.
void requestHostClose() {}

/// No-op when there is no host to renew the session.
void requestSessionRenewal() {}
