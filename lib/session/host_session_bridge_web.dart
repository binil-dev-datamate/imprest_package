import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:imprest_cash/session/host_session.dart';
import 'package:web/web.dart' as web;

/// Listens for INIT_SESSION from the Accounting host and announces PLUGIN_READY.
///
/// Covers:
/// - iframe `postMessage` from Chrome Accounting
/// - `MessageEvent` injected by the Windows WebView2 host via executeScript
void startHostSessionBridge(HostSessionStore store) {
  if (!kIsWeb) return;

  web.window.addEventListener(
    'message',
    (web.Event event) {
      if (!event.isA<web.MessageEvent>()) return;
      final data = (event as web.MessageEvent).data.dartify();
      if (data is! Map || data['type'] != 'INIT_SESSION') return;
      final payload = data['payload'];
      if (payload is! Map) return;

      final session = HostSession.tryParse(payload);
      if (session == null) {
        debugPrint('[Imprest] INIT_SESSION missing integer company/branch/year.');
        return;
      }
      store.apply(session);
      _focusFlutterView();
    }.toJS,
  );

  // The host moves keyboard focus into this iframe (iframe.focus()), which
  // leaves the DOM focus on <body>. Flutter only routes keys to its widgets
  // while its view element holds focus, so pass the focus on to it.
  web.window.addEventListener('focus', ((web.Event _) => _focusFlutterView()).toJS);

  _announcePluginReady();
}

void _focusFlutterView() {
  try {
    final active = web.document.activeElement;
    if (active != null && active != web.document.body) return; // something inside already has focus
    final view = web.document.querySelector('flutter-view');
    if (view != null && view.isA<web.HTMLElement>()) (view as web.HTMLElement).focus();
  } catch (_) {}
}

void _announcePluginReady() {
  // Use parentCrossOrigin so DDC never type-checks the parent Window
  // (web.window.parent throws SecurityError under cross-origin iframe).
  web.window.parentCrossOrigin?.postMessage(
    {'type': 'PLUGIN_READY'}.jsify(),
    '*'.toJS,
  );

  try {
    web.document.dispatchEvent(web.Event('imprest-plugin-ready'));
  } catch (_) {}

  _postChromeWebViewReady();
}

@JS('chrome')
external JSChrome? get _chrome;

@JS()
@staticInterop
class JSChrome {}

extension on JSChrome {
  external JSObject? get webview;
}

@JS()
@staticInterop
class JSWebView {}

extension on JSObject {
  external void postMessage(JSAny? message);
}

void _postChromeWebViewReady() {
  try {
    final webview = _chrome?.webview;
    if (webview != null) {
      webview.postMessage('PLUGIN_READY'.toJS);
    }
  } catch (_) {
    // Not running inside WebView2.
  }
}

/// Ask the Accounting host to close this addon (same path as the host red X).
///
/// Used when Esc is pressed on the Imprest dashboard while focus is inside
/// the iframe / WebView2, so the host Flutter keyboard handler never sees Esc.
void requestHostClose() {
  if (!kIsWeb) return;

  web.window.parentCrossOrigin?.postMessage(
    {'type': 'PLUGIN_REQUEST_CLOSE'}.jsify(),
    '*'.toJS,
  );

  try {
    final webview = _chrome?.webview;
    if (webview != null) {
      webview.postMessage('PLUGIN_REQUEST_CLOSE'.toJS);
    }
  } catch (_) {
    // Not running inside WebView2.
  }
}

/// Ask the Accounting host to renew the gateway session and send
/// INIT_SESSION again. Sent when the gateway reports the session expired.
void requestSessionRenewal() {
  if (!kIsWeb) return;

  web.window.parentCrossOrigin?.postMessage(
    {'type': 'PLUGIN_SESSION_EXPIRED'}.jsify(),
    '*'.toJS,
  );

  try {
    final webview = _chrome?.webview;
    if (webview != null) {
      webview.postMessage('PLUGIN_SESSION_EXPIRED'.toJS);
    }
  } catch (_) {
    // Not running inside WebView2.
  }
}
