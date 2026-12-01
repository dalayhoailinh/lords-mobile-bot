import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/core/crypto/des.dart';
import 'package:app/core/error/exceptions.dart';
import 'package:app/core/wire/byte_reader.dart';
import 'package:app/core/wire/byte_writer.dart';
import 'package:app/core/wire/frames.dart';
import 'package:app/features/session/data/datasources/frame_recorder.dart';
import 'package:app/features/session/data/datasources/game_connection.dart';
import 'package:app/features/session/data/models/login_credentials.dart';
import 'package:app/features/session/data/models/login_packets.dart';
import 'package:app/features/session/data/models/session_packets.dart';
import 'package:app/features/session/data/repositories/live_session.dart';
import 'package:app/features/session/domain/entities/session_event.dart';
import 'package:app/features/session/domain/entities/session_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/role_info_bytes.dart';

// Loopback server: answers with reply, keeps what it received
class FakeServer {
  final ServerSocket _server;
  final void Function(Frame frame, void Function(List<int>) send) reply;

  FakeServer._(this._server, this.reply) {
    _server.listen((client) {
      _clients.add(client);
      final reader = FrameReader();
      client.listen(
        (data) {
          for (final frame in reader.feed(data)) {
            received.add(frame);
            reply(frame, client.add);
          }
        },
        onDone: () => closedByClient.complete(),
        onError: (Object _) {},
      );
    });
  }

  static Future<FakeServer> start(
    void Function(Frame frame, void Function(List<int>) send) reply,
  ) async => FakeServer._(
    await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    reply,
  );

  final _clients = <Socket>[];
  final received = <Frame>[];
  final closedByClient = Completer<void>();

  int get port => _server.port;

  void push(int opcode, Uint8List payload) {
    for (final c in _clients) {
      c.add(buildFrame(opcode, payload));
    }
  }

  Future<void> stop() async {
    for (final c in _clients) {
      c.destroy();
    }
    await _server.close();
  }
}

Stream<SessionStatus> statusesOf(LiveSession session) => session.events.expand(
  (event) => [if (event is StatusChanged) event.status],
);

void main() {
  const userId = 580681234;
  const credentials = LoginCredentials(
    userId: userId,
    udid: 'tok',
    version: [1, 44, 323],
    language: 30,
    loginIp: '10.1.2.3',
  );
  const fast = SessionTiming(
    heartbeat: Duration(milliseconds: 40),
    heartbeatReply: Duration(milliseconds: 300),
    loginReply: Duration(milliseconds: 300),
  );
  final des = Des(hexToBytes('133457799bbcdff1'));

  late Directory captures;
  late FakeServer game;
  late FakeServer login;
  late List<String> hostsAsked;
  var answerHeartbeats = true;

  Uint8List validate(int port) {
    final w = ByteWriter()
      ..i32(port)
      ..i64(userId)
      ..fixedString('127.0.0.1', 16)
      ..bytes(Uint8List(5));
    return w.toBytes();
  }

  Uint8List activeReply() {
    final w = ByteWriter()
      ..i64(1795900000)
      ..i64(1795900000);
    return w.toBytes();
  }

  Future<FakeServer> startGame() => FakeServer.start((frame, send) {
    if (frame.opcode == LoginPackets.loginTopOpcode) {
      send(buildFrame(0x3F0, roleInfoBytes(userId: userId, name: 'Lãnh Chúa')));
    }
    if (frame.opcode == SessionPackets.activeOpcode && answerHeartbeats) {
      send(buildFrame(SessionPackets.activeReplyOpcode, activeReply()));
    }
  });

  LiveSession session({
    Future<LoginCredentials> Function(int)? loadCredentials,
  }) => LiveSession(
    userId: userId,
    loadCredentials: loadCredentials ?? (_) async => credentials,
    loadDes: () async => des,
    connect: (host, ip, port) async {
      hostsAsked.add(host);
      final local = port == LoginPackets.loginPort ? login.port : port;
      return GameConnection(
        await Socket.connect(InternetAddress.loopbackIPv4, local),
      );
    },
    openRecorder: () =>
        FrameRecorder.create(captures, DateTime(2026, 12, 1, 10)),
    timing: fast,
  );

  setUp(() async {
    answerHeartbeats = true;
    hostsAsked = [];
    captures = await Directory.systemTemp.createTemp('captures');
    game = await startGame();
    login = await FakeServer.start((frame, send) {
      if (frame.opcode == LoginPackets.loginTolOpcode) {
        send(buildFrame(LoginPackets.loginValidateOpcode, validate(game.port)));
      }
    });
  });

  tearDown(() async {
    await game.stop();
    await login.stop();
    await captures.delete(recursive: true);
  });

  test(
    'logs in, beats, then ends when another device logs in (code 9)',
    () async {
      final statuses = <SessionStatus>[];
      final packets = <int>[];
      final done = Completer<void>();
      session().events.listen((event) {
        if (event is ServerPacket) packets.add(event.opcode);
        if (event is! StatusChanged) return;
        final s = event.status;
        statuses.add(s);
        if (s is SessionInGame &&
            s.lastHeartbeat != null &&
            statuses.whereType<SessionEnded>().isEmpty) {
          game.push(SessionPackets.loginErrorOpcode, hexToBytes('09'));
        }
      }, onDone: done.complete);
      await done.future.timeout(const Duration(seconds: 5));

      expect(statuses.take(3), [
        const SessionConnecting(LoginStep.loginServer),
        const SessionConnecting(LoginStep.gameServer),
        isA<SessionInGame>().having((s) => s.lord?.name, 'lord', 'Lãnh Chúa'),
      ]);
      expect(
        statuses.last,
        const SessionEnded(SessionEndReason.kickedElsewhere, code: 9),
      );
      expect(hostsAsked, [
        loginHostName('10.1.2.3'),
        gameHostName('127.0.0.1'),
      ]);

      expect(login.received.single.opcode, LoginPackets.loginTolOpcode);
      final sent = game.received;
      expect(sent[0].opcode, LoginPackets.loginTopOpcode);
      expect(sent[1].opcode, SessionPackets.clientInitOverOpcode);
      expect(ByteReader(des.decrypt(sent[1].payload.sublist(0, 8))).u32(0), 1);
      expect(sent[2].opcode, SessionPackets.activeOpcode);
      expect(
        ByteReader(sent[2].payload).u32(0),
        2,
        reason: 'heartbeat seq follows CLIENTINITOVER',
      );

      expect(
        packets,
        containsAll([1008, 1025, 1010]),
        reason: 'every packet is handed out',
      );

      final recording = captures.listSync().whereType<File>().single;
      expect(recording.path, endsWith('live_20261201_100000.tsv'));
      final lines = recording.readAsLinesSync().map((l) => l.split('\t'));
      expect(
        lines.map((l) => l[1]),
        containsAll(['1003', '1008', '1025', '1010']),
      );
      expect(lines.where((l) => l.length == 4).map((l) => [l[1], l[3]]), [
        ['1003', 'login'],
      ], reason: 'only the login server frame carries the 4th column');
    },
  );

  test(
    'login server answers LOGINTOLRESP: ended with its code, frame kept',
    () async {
      await login.stop();
      login = await FakeServer.start((frame, send) {
        if (frame.opcode == LoginPackets.loginTolOpcode) {
          send(
            buildFrame(
              LoginPackets.loginRejectedOpcode,
              hexToBytes('2a000000'),
            ),
          );
        }
      });

      final statuses = await statusesOf(session())
          .toList()
          .timeout(const Duration(seconds: 5));

      expect(
        statuses.last,
        const SessionEnded(SessionEndReason.loginRejected, code: 42),
      );
      final recording = captures.listSync().whereType<File>().single;
      expect(recording.readAsLinesSync().single.split('\t').sublist(1), [
        '1028',
        '2a000000',
        'login',
      ]);
    },
  );

  test(
    'request: refused before the game, then sealed with the next seq',
    () async {
      final live = session();
      final inGame = Completer<void>();
      final early = live.request(0x57E, Uint8List(14));
      final sub = live.events.listen((event) {
        if (event case StatusChanged(status: SessionInGame())) {
          if (!inGame.isCompleted) inGame.complete();
        }
      });
      await inGame.future.timeout(const Duration(seconds: 5));
      final params = Uint8List.fromList([
        0x7a,
        0x04,
        0x01,
        0x00,
        ...List.filled(10, 0),
      ]);
      expect(live.request(0x57E, params), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(early, isFalse);
      final sent = game.received.firstWhere((f) => f.opcode == 0x57E);
      final plain = [
        ...des.decrypt(sent.payload.sublist(0, 16)),
        ...sent.payload.sublist(16),
      ];
      final seq = ByteReader(Uint8List.fromList(plain)).u32(0);
      expect(seq, greaterThan(1), reason: 'after CLIENTINITOVER (seq 1)');
      expect(plain.sublist(4), params);
    },
  );

  test('login server says nothing: ended as loginSilent', () async {
    await login.stop();
    login = await FakeServer.start((_, _) {});

    final statuses = await statusesOf(session())
        .toList()
        .timeout(const Duration(seconds: 5));

    expect(statuses.last, const SessionEnded(SessionEndReason.loginSilent));
  });

  test('no heartbeat reply in time ends the session', () async {
    answerHeartbeats = false;

    final statuses = await statusesOf(session())
        .toList()
        .timeout(const Duration(seconds: 5));

    expect(
      statuses.last,
      const SessionEnded(SessionEndReason.noHeartbeatReply),
    );
  });

  test('stopping closes the gameplay connection', () async {
    final inGame = Completer<void>();
    final subscription = statusesOf(session()).listen((s) {
      if (s is SessionInGame && !inGame.isCompleted) {
        inGame.complete();
      }
    });
    await inGame.future.timeout(const Duration(seconds: 5));

    await subscription.cancel();

    await game.closedByClient.future.timeout(const Duration(seconds: 5));
  });

  test('a broken account file ends at once with its message', () async {
    final statuses = await statusesOf(
      session(
        loadCredentials: (_) async =>
            throw const ConfigException('tệp tài khoản …1234 thiếu "udid"'),
      ),
    ).toList();

    expect(statuses, [
      const SessionConnecting(LoginStep.loginServer),
      const SessionEnded(
        SessionEndReason.badSetup,
        detail: 'tệp tài khoản …1234 thiếu "udid"',
      ),
    ]);
  });
}
