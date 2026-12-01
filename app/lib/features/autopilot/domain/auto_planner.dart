import '../../../core/tables/game_tables.dart';
import '../../account_state/domain/entities/account_state.dart';
import '../../account_state/domain/entities/social.dart';
import '../../settings/domain/entities/account_settings.dart';
import 'entities/intent.dart';

// What the autopilot would do right now.
// Pure: the account's numbers, the settings and a time in, intents out. Unknown stays unknown:
// before BUFFINFO and ITEMINFO no shield rule acts.
abstract final class AutoPlanner {
  static const kindVip = 13;
  static const kindProtection = 14;
  static const kindChestMaterial = 18;
  static const kindChest = 19;
  static const effectShield = 1;
  static const effectAntiScout = 2;
  static const chestEffectUnclear = 6; // "Hộp Vi Diệu", "Coca-Cola": left alone
  static const lineAttack = 5;
  static const lineScout = 8;
  static const lineRally = {4, 11};
  static const gatherKinds = {2, 7}; // EMET_Gathering, EMET_GatherMarching
  static const helpResearch = 0;
  static const helpBuilding = [1, 2]; // per build queue: permanent, rented
  static const logLag = Duration(
    seconds: 60,
  ); // our own use vs the server's log of it

  static List<Intent> decide({
    required AccountState state,
    required AccountSettings settings,
    required GameTables tables,
    required DateTime now,
    String? lordName,
    Protection? ownShield, // the autopilot just used one: covers until a push says otherwise
    Protection? ownAnti,
    Duration Function(String key, int maxMinutes)?
    extraFor, // random extra, fixed per cover
  }) {
    final extra = extraFor ?? (_, _) => Duration.zero;
    return [
      ..._shield(state, settings, tables, now, ownShield, extra),
      ..._antiScout(state, settings, tables, now, ownAnti, extra),
      ..._recall(state, settings, now),
      ..._help(state, settings, now, lordName),
      ..._bagItems(state, settings, tables),
    ];
  }

  // Minutes of a shield / anti-scout item, null for anything else
  static int? protectionMinutes(GameTables tables, int itemId, int effect) {
    final e = tables.itemEffects[itemId];
    if (e == null || e.kind != kindProtection || e.effect != effect) {
      return null;
    }
    return e.value;
  }

  static int? pickProtection(
    Map<int, int> bag,
    GameTables tables,
    int effect, {
    required bool longerFirst,
  }) {
    int? best;
    int? bestMinutes;
    for (final MapEntry(key: id, value: count) in bag.entries) {
      final minutes = protectionMinutes(tables, id, effect);
      if (count <= 0 || minutes == null) continue;
      final better =
          bestMinutes == null ||
          (longerFirst ? minutes > bestMinutes : minutes < bestMinutes);
      if (better) {
        best = id;
        bestMinutes = minutes;
      }
    }
    return best;
  }

  // The chosen shield while the bag has it; chosen but gone = the longest; none chosen = by the length setting
  static int? pickShield(
    Map<int, int> bag,
    GameTables tables, {
    required int preferred,
    required bool longerFirst,
  }) {
    if (preferred != 0 && (bag[preferred] ?? 0) > 0) return preferred;
    return pickProtection(
      bag,
      tables,
      effectShield,
      longerFirst: longerFirst || preferred != 0,
    );
  }

  // The shield log (pushed after each change) beats the login BUFFINFO; our own newer use beats both
  static Protection? shieldCover(
    AccountState state,
    GameTables tables,
    Protection? own,
  ) {
    Protection? cover;
    final log = state.shieldLog;
    if (log != null && log.isNotEmpty) {
      final newest = log.reduce((a, b) => b.begin.isAfter(a.begin) ? b : a);
      final minutes = protectionMinutes(tables, newest.itemId, effectShield);
      if (newest.end == null && minutes != null) {
        cover = Protection(
          newest.begin,
          newest.begin.add(Duration(minutes: minutes)),
        );
      }
    } else {
      cover = _fromBuffs(state, BuffKind.shield);
    }
    return _withOwn(cover, own);
  }

  static Protection? antiCover(AccountState state, Protection? own) =>
      _withOwn(_fromBuffs(state, BuffKind.antiScout), own);

  static Protection? _fromBuffs(AccountState state, BuffKind kind) {
    Protection? best;
    for (final buff in state.buffs) {
      if (buff.kind != kind) continue;
      if (best == null || buff.endsAt.isAfter(best.end)) {
        best = Protection(buff.endsAt, buff.endsAt);
      }
    }
    return best;
  }

  static Protection? _withOwn(Protection? cover, Protection? own) {
    if (own == null) return cover;
    if (cover == null || own.begin.isAfter(cover.begin.add(logLag))) return own;
    return cover;
  }

  static List<Intent> _shield(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Protection? own,
    Duration Function(String, int) extra,
  ) {
    final kinds = {
      if (settings.flag(BoolSetting.shieldOnAttack)) lineAttack,
      if (settings.flag(BoolSetting.shieldOnScout)) lineScout,
      if (settings.flag(BoolSetting.shieldOnRally)) ...lineRally,
    };
    final cover = shieldCover(state, tables, own);
    final threat = _threats(state, now, kinds);
    final why = _coverReason(
      state: state,
      name: 'shield',
      cover: cover,
      threat: threat,
      always: settings.flag(BoolSetting.alwaysShield),
      redeployMinutes: settings.number(IntSetting.shieldRedeployMinutes),
      randomMinutes: settings.number(IntSetting.shieldRandomMinutes),
      now: now,
      extra: extra,
    );
    if (why == null) return const [];
    final prisoners = state.map.prison?.prisoners ?? 0;
    if (settings.flag(BoolSetting.noShieldWithPrisoner) && prisoners > 0) {
      return [
        Intent(key: 'shield', why: why, blocked: HoldingPrisoners(prisoners)),
      ];
    }
    final item = pickShield(
      state.bag ?? const {},
      tables,
      preferred: settings.number(IntSetting.preferredShield),
      longerFirst: settings.flag(BoolSetting.longerShield),
    );
    final bare = cover == null || !cover.end.isAfter(now);
    return [
      _useItem('shield', item, Cover.shield, why, threat.isNotEmpty || bare),
    ];
  }

  static List<Intent> _antiScout(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
    DateTime now,
    Protection? own,
    Duration Function(String, int) extra,
  ) {
    final threat = settings.flag(BoolSetting.antiOnScout)
        ? _threats(state, now, {lineScout})
        : const <WatchLineView>[];
    final why = _coverReason(
      state: state,
      name: 'anti',
      cover: antiCover(state, own),
      threat: threat,
      always: settings.flag(BoolSetting.alwaysAnti),
      redeployMinutes: settings.number(IntSetting.antiRedeployMinutes),
      randomMinutes: 0,
      now: now,
      extra: extra,
    );
    if (why == null) return const [];
    final item = pickProtection(
      state.bag ?? const {},
      tables,
      effectAntiScout,
      longerFirst: settings.flag(BoolSetting.longerAnti),
    );
    return [_useItem('anti', item, Cover.antiScout, why, threat.isNotEmpty)];
  }

  static Why? _coverReason({
    required AccountState state,
    required String name,
    required Protection? cover,
    required List<WatchLineView> threat,
    required bool always,
    required int redeployMinutes,
    required int randomMinutes,
    required DateTime now,
    required Duration Function(String, int) extra,
  }) {
    if (!state.buffsKnown || state.bag == null) return null;
    final running = cover != null && cover.end.isAfter(now);
    if (threat.isNotEmpty && !running) {
      final nearest = threat.reduce(
        (a, b) => b.arrivesAt.isBefore(a.arrivesAt) ? b : a,
      );
      return ThreatComing(nearest.kind, nearest.arrivesAt.difference(now));
    }
    if (!always) return null;
    if (!running) return const AlwaysOnMissing();
    final left = cover.end.difference(now);
    final margin =
        Duration(minutes: redeployMinutes) +
        extra('$name:${cover.begin.millisecondsSinceEpoch}', randomMinutes);
    return left <= margin ? EndingSoon(left, redeployMinutes) : null;
  }

  static Intent _useItem(
    String key,
    int? itemId,
    Cover cover,
    Why why,
    bool urgent,
  ) => itemId == null
      ? Intent(key: key, why: why, blocked: NoneInBag(cover))
      : Intent(
          key: key,
          why: why,
          action: UseItemAction(itemId, 1),
          urgent: urgent,
        );

  static List<WatchLineView> _threats(
    AccountState state,
    DateTime now,
    Set<int> kinds,
  ) => [
    for (final line in state.map.watchLines)
      if (kinds.contains(line.kind) && !line.arrivesAt.isBefore(now))
        WatchLineView(line.kind, line.arrivesAt),
  ];

  static List<Intent> _recall(
    AccountState state,
    AccountSettings settings,
    DateTime now,
  ) {
    final threat = _threats(state, now, {
      if (settings.flag(BoolSetting.recallOnAttack)) lineAttack,
      if (settings.flag(BoolSetting.recallOnScout)) lineScout,
    });
    if (threat.isEmpty) return const [];
    final why = ThreatComing(
      threat.first.kind,
      threat.first.arrivesAt.difference(now),
    );
    final marches = [...?state.map.marches]
      ..sort((a, b) => a.slot.compareTo(b.slot));
    return [
      for (final march in marches)
        if (gatherKinds.contains(march.kind))
          Intent(
            key: 'recall:${march.slot}:${march.endsAt.millisecondsSinceEpoch}',
            why: why,
            action: RecallAction(march.slot),
            urgent: true,
          ),
    ];
  }

  static List<Intent> _help(
    AccountState state,
    AccountSettings settings,
    DateTime now,
    String? lordName,
  ) {
    final guild = state.social.guildId;
    if (!settings.flag(BoolSetting.requestHelp) ||
        guild == null ||
        guild == 0) {
      return const [];
    }
    final running = <(int, int, DateTime)>[]; // help kind, event id, end
    final queues = state.buildQueues;
    for (var i = 0; i < queues.length && i < helpBuilding.length; i++) {
      final q = queues[i];
      if (q.isBusy && q.endsAt.isAfter(now)) {
        running.add((helpBuilding[i], q.buildId, q.endsAt));
      }
    }
    final research = state.research;
    final researchEnd = research?.endsAt;
    if (research != null &&
        research.isBusy &&
        researchEnd != null &&
        researchEnd.isAfter(now)) {
      running.add((helpResearch, research.runningId, researchEnd));
    }
    final asked = {
      for (final h in state.social.helps ?? const <HelpRequest>[])
        if (lordName != null && h.player == lordName) (h.kind, h.eventId),
    };
    return [
      for (final (kind, eventId, end) in running)
        if (!asked.contains((kind, eventId)))
          Intent(
            key: 'help:$kind:${end.millisecondsSinceEpoch}',
            why: QueueRunning(kind),
            action: AskHelpAction(kind),
            once: true,
          ),
    ];
  }

  static List<Intent> _bagItems(
    AccountState state,
    AccountSettings settings,
    GameTables tables,
  ) {
    final useVip = settings.flag(BoolSetting.useVip);
    final openChests = settings.flag(BoolSetting.openChests);
    final ids = (state.bag ?? const <int, int>{}).keys.toList()..sort();
    return [
      for (final id in ids)
        if ((state.bag![id] ?? 0) > 0)
          if (_bagWhy(tables, id, useVip, openChests) case final why?)
            Intent(
              key: 'use:$id:${state.bag![id]}',
              why: why,
              action: UseItemAction(id, state.bag![id]!.clamp(1, 0xFFFF)),
            ),
    ];
  }

  static Why? _bagWhy(GameTables tables, int id, bool useVip, bool openChests) {
    final e = tables.itemEffects[id];
    if (e == null) return null;
    if (useVip && e.kind == kindVip) return const BagItem(vip: true);
    final chest =
        e.kind == kindChestMaterial ||
        (e.kind == kindChest && e.effect != chestEffectUnclear);
    if (openChests && chest) return const BagItem(vip: false);
    return null;
  }
}

// The part of a watch tower line the rules read
class WatchLineView {
  final int kind;
  final DateTime arrivesAt;

  const WatchLineView(this.kind, this.arrivesAt);
}
