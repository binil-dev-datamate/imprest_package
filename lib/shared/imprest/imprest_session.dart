import 'package:get_it/get_it.dart';
import 'package:imprest_cash/session/host_session.dart';

/// Signed-in user id from the host session (used for the "not on your own
/// record" rule R1; the server enforces it too).
int? imprestCurrentUserId() =>
    GetIt.I.isRegistered<HostSessionStore>() ? GetIt.I<HostSessionStore>().session?.userId : null;
