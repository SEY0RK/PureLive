import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/features/account/platform_web_cookies.dart';

void main() {
  group('cookiePairs', () {
    test('reads every name=value, and a value may hold =', () {
      expect(cookiePairs(' a=1; b=2=3 ; ; c= '), [
        (name: 'a', value: '1'),
        (name: 'b', value: '2=3'),
        (name: 'c', value: ''),
      ]);
    });

    test('a header without a pair has none', () {
      expect(cookiePairs(''), isEmpty);
      expect(cookiePairs('Cookie:'), isEmpty);
      expect(cookiePairs('; ;'), isEmpty);
    });
  });

  group('webCookiesToWrite', () {
    test('copies the whole login into a browser signed out', () {
      expect(
        webCookiesToWrite(
          cookie: 'sessionid=a; ttwid=b',
          browser: [(name: 'ttwid', value: 'old')],
          signals: const {'sessionid'},
        ),
        [(name: 'sessionid', value: 'a'), (name: 'ttwid', value: 'b')],
        reason: "the browser's old anonymous ttwid is overwritten with the login's",
      );
    });

    test('leaves a browser holding the same login alone', () {
      expect(
        webCookiesToWrite(
          cookie: 'sessionid=a; ttwid=b',
          browser: [(name: 'sessionid', value: 'a')],
          signals: const {'sessionid'},
        ),
        isEmpty,
      );
    });

    test('overwrites a browser holding another login', () {
      expect(
        webCookiesToWrite(
          cookie: 'sessionid=a',
          browser: [(name: 'sessionid', value: 'b')],
          signals: const {'sessionid'},
        ),
        [(name: 'sessionid', value: 'a')],
      );
    });

    test('a platform without a signal is always copied', () {
      expect(
        webCookiesToWrite(
          cookie: 'a=1',
          browser: [(name: 'a', value: '1')],
          signals: const {},
        ),
        [(name: 'a', value: '1')],
      );
    });
  });

  group('syncStoredCookieToWeb', () {
    final domains = [Uri.parse('https://www.douyin.com'), Uri.parse('https://live.douyin.com')];

    test('writes every pair once for the site of both domains', () async {
      final writes = <String>[];
      await syncStoredCookieToWeb(
        platform: 'douyin',
        domains: domains,
        cookie: 'sessionid=a; ttwid=b',
        read: (domains) async => [(name: 'ttwid', value: 'old')],
        write: (domain, name, value) async {
          writes.add('${domain.host} $name=$value');
          return true;
        },
      );
      expect(writes, ['www.douyin.com sessionid=a', 'www.douyin.com ttwid=b']);
    });

    test('nothing is written over the same login already in the browser', () async {
      var writes = 0;
      await syncStoredCookieToWeb(
        platform: 'douyin',
        domains: domains,
        cookie: 'sessionid=a; ttwid=b',
        read: (domains) async => [(name: 'sessionid', value: 'a')],
        write: (domain, name, value) async {
          writes++;
          return true;
        },
      );
      expect(writes, 0);
    });

    test('nothing stored means nothing read or written', () async {
      var calls = 0;
      await syncStoredCookieToWeb(
        platform: 'douyin',
        domains: domains,
        cookie: ' ',
        read: (domains) async {
          calls++;
          return const [];
        },
        write: (domain, name, value) async {
          calls++;
          return true;
        },
      );
      expect(calls, 0);
    });

    test('a failing read writes nothing and does not throw', () async {
      var writes = 0;
      await syncStoredCookieToWeb(
        platform: 'douyin',
        domains: domains,
        cookie: 'sessionid=a',
        read: (domains) async => throw StateError('no cookie store'),
        write: (domain, name, value) async {
          writes++;
          return true;
        },
      );
      expect(writes, 0);
    });
  });
}
