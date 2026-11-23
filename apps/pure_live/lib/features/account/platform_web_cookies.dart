import 'dart:developer';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:live_core/live_core.dart';
import 'package:pure_live/features/account/platform_web_login.dart';

// The in-app browser's copy of a platform's stored login (K01.3): the
// account page's login lives in secure storage and feeds only the app's
// requests, while the WebView has cookies of its own, so a platform's web
// page (the web search) said "not signed in" while the settings said
// signed in.

/// The header name a copied cookie may still carry (`Cookie: a=1`).
final RegExp _cookieHeaderPrefix = RegExp(r'^\s*cookie\s*:\s*', caseSensitive: false);

/// The `name=value` pairs of a stored cookie header, in order: blanks and
/// fields without a name are dropped, a value may itself contain `=`, and a
/// copied `Cookie:` name is ignored.
List<({String name, String value})> cookiePairs(String cookie) {
  final pairs = <({String name, String value})>[];
  final text = cookie.replaceFirst(_cookieHeaderPrefix, '');
  for (final field in text.split(';')) {
    final pair = field.trim();
    if (pair.isEmpty) continue;
    final equals = pair.indexOf('=');
    if (equals <= 0) continue;
    final name = pair.substring(0, equals).trim();
    if (name.isEmpty) continue;
    pairs.add((name: name, value: pair.substring(equals + 1).trim()));
  }
  return pairs;
}

/// The cookie names that mean the in-app browser is signed in on
/// [platform]: the platform's own sign-in page's signals (K01.3), Bilibili's
/// `SESSDATA`, and none for a platform whose sign-in has no reliable one
/// (its stored login is then always copied).
Set<String> webLoginSignals(String platform) {
  final signals = platformWebLogins[platform]?.signals ?? const <String>{};
  if (signals.isNotEmpty) return signals;
  return platform == SiteIds.bilibili ? const {'SESSDATA'} : const <String>{};
}

/// Whether the browser already holds the login [cookie] describes: one of
/// the platform's sign-in cookies ([signals]) has the same value as its
/// stored pair. A browser holding another login is not "the same": the
/// account page's login is the one the app shows, so the web pages follow
/// it.
bool browserHasStoredLogin({
  required String cookie,
  required Iterable<({String name, String value})> browser,
  required Set<String> signals,
}) {
  if (signals.isEmpty) return false;
  final stored = {for (final pair in cookiePairs(cookie)) pair.name: pair.value};
  return browser.any((entry) => signals.contains(entry.name) && stored[entry.name] == entry.value);
}

/// The pairs to copy into the browser for [cookie]: none when it already
/// holds that same login ([browserHasStoredLogin]), every one otherwise
/// (nobody signed in there, or someone else: the account page's login wins,
/// as it does everywhere else in the app).
List<({String name, String value})> webCookiesToWrite({
  required String cookie,
  required Iterable<({String name, String value})> browser,
  required Set<String> signals,
}) {
  if (browserHasStoredLogin(cookie: cookie, browser: browser, signals: signals)) return const [];
  return cookiePairs(cookie);
}

/// Copies [platform]'s stored login [cookie] into the in-app browser for
/// the [domains] its pages use, so its web pages show the same sign-in as
/// the account page.
///
/// Every pair is written, not only the missing ones: a login's `ttwid` and
/// `sessionid` must come from the same sign-in, an old anonymous `ttwid`
/// with a new `sessionid` signs in nobody. Nothing is written when the
/// browser already holds the same login ([browserHasStoredLogin]); one
/// holding a different login is overwritten, so the page shows the account
/// page's.
///
/// Callers check that the device has an in-app browser; [read] and [write]
/// are replaceable for tests (there is no WebView). Failures are logged and
/// never thrown: the page opens signed out rather than not at all.
Future<void> syncStoredCookieToWeb({
  required String platform,
  required List<Uri> domains,
  required String cookie,
  Future<List<({String name, String value})>> Function(List<Uri> domains)? read,
  Future<bool> Function(Uri domain, String name, String value)? write,
}) async {
  if (cookie.trim().isEmpty || domains.isEmpty) return;
  final List<({String name, String value})> browser;
  try {
    browser = await (read ?? readWebCookies)(domains);
  } on Object catch (error) {
    log('Reading the in-app browser cookies failed: $error', name: 'AccountPage');
    return;
  }
  final pairs = webCookiesToWrite(cookie: cookie, browser: browser, signals: webLoginSignals(platform));
  if (pairs.isEmpty) return;
  // One write per site: the cookie of `.douyin.com` reaches every subdomain,
  // so the sign-in page's address and the page's own need it once.
  final sites = <String, Uri>{};
  for (final domain in domains) {
    sites.putIfAbsent(siteDomain(domain.host), () => domain);
  }
  final put = write ?? _setCookie;
  for (final domain in sites.values) {
    for (final pair in pairs) {
      try {
        await put(domain, pair.name, pair.value);
      } on Object catch (error) {
        log('Writing ${pair.name} for ${domain.host} into the in-app browser failed: $error', name: 'AccountPage');
      }
    }
  }
}

/// Writes one cookie for [domain]'s site as the sign-in page's are: the
/// registrable domain, the root path and secure.
Future<bool> _setCookie(Uri domain, String name, String value) => CookieManager.instance().setCookie(
  url: WebUri.uri(domain),
  name: name,
  value: value,
  domain: '.${siteDomain(domain.host)}',
  path: '/',
  isSecure: true,
);
