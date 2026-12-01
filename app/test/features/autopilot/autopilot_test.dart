import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:app/core/tables/game_tables.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/features/account_state/domain/entities/account_change.dart';
import 'package:app/features/account_state/domain/entities/account_state.dart';
import 'package:app/features/account_state/domain/entities/research.dart';
import 'package:app/features/account_state/domain/entities/social.dart';
import 'package:app/features/account_state/domain/entities/world.dart';
import 'package:app/features/autopilot/data/action_packets.dart';
import 'package:app/features/autopilot/domain/auto_planner.dart';
import 'package:app/features/autopilot/domain/entities/intent.dart';
import 'package:app/features/autopilot/presentation/autopilot.dart';
import 'package:app/features/role/domain/entities/lord.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:app/features/settings/domain/entities/account_settings.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int seconds) => DateTime.fromMillisecondsSinceEpoch(seconds * 1000);

const tables = GameTables(
  itemEffects: {
    1146: ItemEffect(14, 1, 240), // Khiên 4 giờ
    1053: ItemEffect(14, 1, 4320), // Khiên 3 ngày
    1147: ItemEffect(14, 2, 240), // Chống do thám 4 giờ
    1043: ItemEffect(13, 1, 100), // điểm VIP
    2032: ItemEffect(19, 1, 0), // rương
    2999: ItemEffect(19, 6, 0), // rương không rõ: bỏ qua
  },
);

// Bag and buffs known, no shield running
AccountState ready({Map<int, int> bag = const {1146: 2, 1053: 1}}) =>
    const AccountState()
        .apply(const BuffsLoaded([]))
        .apply(BagPartLoaded(first: true, items: bag));

AccountState attackComing(AccountState s, {int kind = 5}) => s.apply(
  WatchLineAdded(WatchLine(lineId: 1, kind: kind, arrivesAt: at(1040))),
);

void main() {
  const settings = AccountSettings();
  final now = at(1000);

  List<Intent> decide(
    AccountState state, {
    AccountSettings s = settings,
    String? lordName,
  }) => AutoPlanner.decide(
    state: state,
    settings: s,
    tables: tables,
    now: now,
    lordName: lordName,
  );

  group('packets', () {
    test('USEITEM: id, quantity, then 10 zero bytes, like the game', () {
      expect(
        ActionPackets.useItem(1146, 1),
        hexToBytes('7a04 0100 0000 0000 0000 00000000'),
      );
      expect(() => ActionPackets.useItem(1146, 0), throwsRangeError);
    });

    test('TROOPRETURN one byte slot, ALLIANCE_HELP one byte kind', () {
      expect(ActionPackets.troopReturn(1), hexToBytes('01'));
      expect(ActionPackets.allianceHelp(0), hexToBytes('00'));
    });
  });

  group('planner', () {
    test('nothing before BUFFINFO and ITEMINFO arrived', () {
      expect(decide(attackComing(const AccountState())), isEmpty);
    });

    test('an attack coming and no shield: the shortest shield, urgent', () {
      final intent = decide(attackComing(ready())).single;
      expect(intent.action, const UseItemAction(1146, 1));
      expect(intent.urgent, isTrue);
      expect(intent.why, isA<ThreatComing>());
    });

    test('longer first, or the chosen shield while the bag has it', () {
      final longer = settings.withFlag(BoolSetting.longerShield, true);
      expect(
        decide(attackComing(ready()), s: longer).single.action,
        const UseItemAction(1053, 1),
      );
      final chosen = settings.withNumber(IntSetting.preferredShield, 1053);
      expect(
        decide(attackComing(ready()), s: chosen).single.action,
        const UseItemAction(1053, 1),
      );
    });

    test('a shield already running: nothing to do', () {
      final shielded = attackComing(ready()).apply(
        BuffsLoaded([
          Buff(
            buffId: 2,
            itemId: 1053,
            kind: BuffKind.shield,
            endsAt: at(9000),
          ),
        ]),
      );
      expect(decide(shielded), isEmpty);
    });

    test('the shield log: a broken shield counts as none', () {
      final broken = attackComing(ready()).apply(
        ShieldLogLoaded([
          ShieldLogEntry(itemId: 1146, begin: at(900), end: at(950)),
        ]),
      );
      expect(decide(broken).single.action, const UseItemAction(1146, 1));
      final running = attackComing(
        ready(),
      ).apply(ShieldLogLoaded([ShieldLogEntry(itemId: 1146, begin: at(900))]));
      expect(decide(running), isEmpty);
    });

    test('blocked: prisoners held, or no shield in the bag', () {
      final prisoners = attackComing(ready())
          .apply(const PrisonersLoaded(Prison(prisoners: 2, highestLevel: 30)));
      expect(decide(prisoners).single.blocked, const HoldingPrisoners(2));

      final empty = attackComing(ready(bag: const {5: 1}));
      final intent = decide(empty).single;
      expect(intent.action, isNull);
      expect(intent.blocked, const NoneInBag(Cover.shield));
    });

    test('always on: replaced when it is about to end', () {
      final always = settings.withFlag(BoolSetting.alwaysShield, true);
      final soon = ready().apply(
        BuffsLoaded([
          Buff(
            buffId: 2,
            itemId: 1146,
            kind: BuffKind.shield,
            endsAt: at(1200),
          ),
        ]),
      );
      expect(decide(soon, s: always).single.why, isA<EndingSoon>());
      expect(decide(soon), isEmpty, reason: 'off by default');
    });

    test('anti-scout only when asked; a scout line counts', () {
      final scout = attackComing(ready(bag: const {1147: 1}), kind: 8);
      final asked = settings
          .withFlag(BoolSetting.antiOnScout, true)
          .withFlag(BoolSetting.shieldOnScout, false);
      expect(
        decide(scout, s: asked).single.action,
        const UseItemAction(1147, 1),
      );
    });

    test('recall: gathering marches while an attack comes', () {
      final marching = attackComing(ready()).apply(
        MarchesLoaded([
          March(
            slot: 0,
            kind: 7,
            troops: 100,
            zone: 1,
            point: 1,
            endsAt: at(2000),
          ),
          March(
            slot: 1,
            kind: 5,
            troops: 100,
            zone: 1,
            point: 1,
            endsAt: at(2000),
          ),
        ]),
      );
      final recalls = decide(marching).where((i) => i.action is RecallAction);
      expect(recalls.map((i) => i.action), [const RecallAction(0)]);
      expect(recalls.single.urgent, isTrue);
    });

    test('guild help: once per running queue, not when already asked', () {
      final busy = ready()
          .apply(const GuildIdLoaded(id: 5))
          .apply(
            BuildQueuesLoaded([
              BuildQueue(
                kind: BuildQueueKind.construct,
                x: 0,
                y: 0,
                buildId: 2,
                level: 25,
                endsAt: at(5000),
              ),
            ]),
          )
          .apply(
            ResearchLoaded(
              ResearchState(
                levels: const {},
                runningId: 167,
                targetLevel: 6,
                endsAt: at(5000),
              ),
            ),
          );
      final helps = decide(busy).where((i) => i.action is AskHelpAction);
      expect(helps.map((i) => i.action), [
        const AskHelpAction(1),
        const AskHelpAction(0),
      ]);
      expect(helps.every((i) => i.once), isTrue);

      final asked = busy.apply(
        const GuildHelpsLoaded([
          HelpRequest(
            player: 'Me',
            kind: 1,
            eventId: 2,
            level: 25,
            helped: 0,
            helpMax: 30,
          ),
        ]),
      );
      expect(
        decide(asked, lordName: 'Me').where((i) => i.action is AskHelpAction),
        hasLength(1),
      );
      expect(
        decide(busy.apply(const GuildIdLoaded(id: 0))),
        isEmpty,
        reason: 'no guild',
      );
    });

    test('bag: VIP points by default, chests only when asked', () {
      final bag = ready(bag: const {1043: 4, 2032: 3, 2999: 1});
      expect(decide(bag).map((i) => i.action), [const UseItemAction(1043, 4)]);
      final chests = settings.withFlag(BoolSetting.openChests, true);
      expect(decide(bag, s: chests).map((i) => i.action), [
        const UseItemAction(1043, 4),
        const UseItemAction(2032, 3),
      ]);
    });
  });

  group('runner', () {
    late DateTime clock;
    late AccountSettings current;
    late AccountState numbers;
    late SessionStatus status;
    late StreamController<SessionStatus> statuses;
    late List<(int, Uint8List)> sent;
    late List<String> lines;
    late Autopilot autopilot;

    Future<void> advance(Duration by) async {
      clock = clock.add(by);
      autopilot.tick();
      await pumpEventQueue();
    }

    setUp(() async {
      clock = at(1000);
      current = settings;
      numbers = attackComing(ready());
      status = SessionInGame(
        since: clock,
        lord: const Lord(name: 'Me', level: 1, gems: 0),
      );
      statuses = StreamController<SessionStatus>();
      sent = [];
      lines = [];
      autopilot = Autopilot(
        settings: () => current,
        numbers: () => numbers,
        status: () => status,
        statuses: statuses.stream,
        send: (opcode, params) {
          sent.add((opcode, params));
          return true;
        },
        log: (level, text) => lines.add(text),
        tables: tables,
        clock: const Stream.empty(),
        rng: Random(1),
        now: () => clock,
      );
      statuses.add(status);
      await pumpEventQueue();
    });

    tearDown(() async {
      await autopilot.close();
      await statuses.close();
    });

    test(
      'waits for the login burst, then a delay, then only writes (dry run)',
      () async {
        await advance(const Duration(seconds: 1));
        expect(lines, isEmpty, reason: 'settling after login');

        await advance(const Duration(seconds: 8)); // ready: the delay starts
        await advance(const Duration(seconds: 3));
        expect(sent, isEmpty);
        expect(lines.single, startsWith('[Thử, chưa gửi] dùng'));

        await advance(const Duration(seconds: 30));
        expect(lines, hasLength(1), reason: 'said again only after 10 minutes');
      },
    );

    test(
      'Gửi thật on: the request goes out once, then waits for the answer',
      () async {
        current = settings.withFlag(BoolSetting.sendActions, true);
        await advance(const Duration(seconds: 9));
        await advance(const Duration(seconds: 3));

        expect(sent.single.$1, ActionPackets.useItemOpcode);
        expect(sent.single.$2, ActionPackets.useItem(1146, 1));
        expect(lines.single, startsWith('Đã gửi: dùng'));

        // our own use now covers: no second shield while the push is on its way
        await advance(const Duration(seconds: 30));
        expect(sent, hasLength(1));
      },
    );

    test('a new login clears what was done', () async {
      current = settings.withFlag(BoolSetting.sendActions, true);
      await advance(const Duration(seconds: 9));
      await advance(const Duration(seconds: 3));
      expect(sent, hasLength(1));

      statuses
        ..add(const SessionConnecting(LoginStep.loginServer))
        ..add(status);
      await pumpEventQueue();
      await advance(const Duration(seconds: 9));
      await advance(const Duration(seconds: 3));
      expect(sent, hasLength(2));
    });

    test('nothing while the session is not in the game', () async {
      status = const SessionStopped();
      await advance(const Duration(seconds: 30));
      expect(lines, isEmpty);
      expect(sent, isEmpty);
    });
  });
}
