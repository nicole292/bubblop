import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pop/online/leaderboard_api.dart';
import 'package:project_pop/online/online.dart';
import 'package:project_pop/online/studio_mail.dart';
import 'package:project_pop/progress/power_ups.dart';
import 'package:project_pop/progress/progress.dart';
import 'package:project_pop/services/settings.dart';
import 'package:project_pop/ui/letter_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A server that can lose its connection, and where the studio renames.
class _Api extends DemoApi {
  bool offline = false;
  String? studioName;
  final renamed = <String>[];

  void _check() {
    if (offline) throw const OnlineFailure(OnlineError.offline);
  }

  @override
  Future<void> rename(String id, String secret, String name) async {
    _check();
    await super.rename(id, secret, name);
    renamed.add(name);
  }

  @override
  Future<Inbox> inbox(String id, String secret) async {
    _check();
    final box = await super.inbox(id, secret);
    return Inbox(name: studioName ?? box.name, settings: box.settings, letters: box.letters);
  }

  @override
  Future<void> openLetter(String id, String secret, int letter) async {
    _check();
    await super.openLetter(id, secret, letter);
  }
}

const _gift = Letter(id: 7, title: 'Thank you!', body: 'For testing.', coins: 200, item: PowerUp.bomb, count: 2);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 22, 12);

  test('a gift is given once, even if the server never hears of it', () async {
    SharedPreferences.setMockInitialValues({});
    final api = _Api()..letters.add(_gift);
    final online = await Online.load(api: api);
    await online.setName('Lucky');
    final progress = Progress.memory();
    final letter = (await online.newLetters(now: now)).single;
    api.offline = true;
    online.open(letter, progress);
    online.open(letter, progress);
    expect(progress.coins, 200);
    expect(progress.stock(PowerUp.bomb), 2);

    // Next start: it is still waiting on the server, but not given again.
    api.offline = false;
    final again = await Online.load(api: api);
    expect(await again.newLetters(now: now), isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(api.letters, isEmpty, reason: 'the server was told now');
  });

  test('letters are only looked for every few minutes', () async {
    final api = _Api();
    final online = Online.memory(api: api);
    await online.setName('Patient');
    await online.newLetters(now: now);
    api.letters.add(_gift);
    expect(await online.newLetters(now: now.add(const Duration(minutes: 1))), isEmpty);
    expect(await online.newLetters(now: now.add(const Duration(minutes: 4))), hasLength(1));
  });

  test('the studio sets double coins, the prizes and the bots', () async {
    SharedPreferences.setMockInitialValues({});
    final soon = DateTime.now().add(const Duration(hours: 2));
    final api = _Api()..settings = GameSettings(crew: false, boost: 2, boostEnds: soon, prizes: const [900, 500, 250, 50]);
    final online = await Online.load(api: api);
    await online.setName('Doubled');
    expect((await online.standings(Board.stars)).$1.any((e) => e.bot), isTrue);
    await online.newLetters();
    expect((await online.standings(Board.stars)).$1.any((e) => e.bot), isFalse);
    expect([1, 2, 3, 4, 10, 11].map(online.prizeFor), [900, 500, 250, 50, 50, 0]);

    // Kept for the next start, without internet.
    api.offline = true;
    final again = await Online.load(api: api);
    expect(again.prizes.first, 900);
    expect(again.boost(DateTime.now())?.$1, 2);
    expect(again.boost(soon.add(const Duration(minutes: 1))), isNull, reason: 'over');

    final plain = Progress.memory(), doubled = Progress.memory();
    again.watch(doubled, Settings.memory());
    final a = plain.completeLevel(1, score: 5000, stars: 3), b = doubled.completeLevel(1, score: 5000, stars: 3);
    expect(a!.coins, greaterThan(0));
    expect(b!.coins, a.coins * 2);
    again.dispose();
  });

  test('a name the studio changed arrives; one changed offline is sent later', () async {
    final api = _Api();
    final online = Online.memory(api: api);
    await online.setName('Unkind');
    api.studioName = 'BubblyFox';
    await online.newLetters(now: now);
    expect(online.name, 'BubblyFox');

    api.offline = true;
    expect(await online.setName('MyChoice'), isNull);
    api.offline = false;
    await online.newLetters(now: now.add(const Duration(minutes: 9)));
    expect(online.name, 'MyChoice', reason: 'not put back before it was sent');
    await online.sync(Progress.memory(), Settings.memory());
    expect(api.renamed.last, 'MyChoice');
  });

  test('odd answers from the server are made safe', () {
    final l = Letter.fromJson({'id': 1, 'title': 'Hi', 'coins': 999999, 'item': 'dragon', 'count': 3});
    expect(l.coins, 10000);
    expect(l.item, isNull);
    final g = GameSettings.fromJson({'boost': 50, 'prizes': [1, 2]});
    expect(g.boost, 3);
    expect(g.prizes, GameSettings.standardPrizes);
  });

  testWidgets('the letter card fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const SizedBox();
    })));
    final done = showLetter(context, Letter(id: 1, title: 'W' * 40, body: 'word ' * 60, coins: 10000, item: PowerUp.rainbow, count: 20));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Collect'));
    await tester.tap(find.text('Collect'));
    await tester.pumpAndSettle();
    await done;
    expect(find.text('Collect'), findsNothing);
  });
}
