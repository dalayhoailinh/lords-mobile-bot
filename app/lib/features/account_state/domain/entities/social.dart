import 'package:equatable/equatable.dart';

// One entry of MAILMETA / NOTICEMETA: an id and whether it was read
class MailMeta extends Equatable {
  final int id;
  final bool isRead;

  const MailMeta({required this.id, required this.isRead});

  @override
  List<Object?> get props => [id, isRead];
}

// A mail whose body the server pushed
class MailSummary extends Equatable {
  final int id;
  final DateTime at;
  final String sender; // empty on system mails
  final String title;
  final String content;

  const MailSummary({
    required this.id,
    required this.at,
    required this.sender,
    required this.title,
    this.content = '',
  });

  @override
  List<Object?> get props => [id, at, sender, title, content];
}

// A notice whose head the server sent; the body differs per kind and is not read
class NoticeSummary extends Equatable {
  final int id;
  final DateTime at;
  final int kind; // notice kind
  final bool isRead;

  const NoticeSummary({
    required this.id,
    required this.at,
    required this.kind,
    required this.isRead,
  });

  @override
  List<Object?> get props => [id, at, kind, isRead];
}

class GuildMain extends Equatable {
  final String name;
  final String tag;
  final String leader;
  final int power;
  final int memberCount;

  const GuildMain({
    required this.name,
    required this.tag,
    required this.leader,
    required this.power,
    required this.memberCount,
  });

  @override
  List<Object?> get props => [name, tag, leader, power, memberCount];
}

class GuildMember extends Equatable {
  final String name;
  final int rank; // 1..5, 5 = leader
  final int power;
  final int kills;

  const GuildMember({
    required this.name,
    required this.rank,
    required this.power,
    required this.kills,
  });

  @override
  List<Object?> get props => [name, rank, power, kills];
}

// A member asking the guild for help
class HelpRequest extends Equatable {
  final String player;
  final int kind; // help kind
  final int eventId; // building or research id
  final int level;
  final int helped;
  final int helpMax;

  const HelpRequest({
    required this.player,
    required this.kind,
    required this.eventId,
    required this.level,
    required this.helped,
    required this.helpMax,
  });

  @override
  List<Object?> get props => [player, kind, eventId, level, helped, helpMax];
}

// Treasury deposit
class Crypt extends Equatable {
  final int gems;
  final DateTime? depositedAt;
  final int kind; // 3 = 30 days

  const Crypt({
    required this.gems,
    required this.depositedAt,
    required this.kind,
  });

  @override
  List<Object?> get props => [gems, depositedAt, kind];
}

// Everything under the Mail, Guild and Treasury tabs; null until that packet arrives
class SocialState extends Equatable {
  final List<MailMeta>? mails;
  final List<MailMeta>? notices;
  final List<MailSummary> received; // newest first
  final List<NoticeSummary> noticesReceived; // newest first
  final int? guildId; // 0 = no guild
  final int? guildCoins;
  final GuildMain? guild;
  final List<GuildMember>? members;
  final List<HelpRequest>? helps;
  final Crypt? crypt;

  const SocialState({
    this.mails,
    this.notices,
    this.received = const [],
    this.noticesReceived = const [],
    this.guildId,
    this.guildCoins,
    this.guild,
    this.members,
    this.helps,
    this.crypt,
  });

  SocialState copyWith({
    List<MailMeta>? mails,
    List<MailMeta>? notices,
    List<MailSummary>? received,
    List<NoticeSummary>? noticesReceived,
    int? guildId,
    int? guildCoins,
    GuildMain? guild,
    List<GuildMember>? members,
    List<HelpRequest>? helps,
    Crypt? crypt,
  }) => SocialState(
    mails: mails ?? this.mails,
    notices: notices ?? this.notices,
    received: received ?? this.received,
    noticesReceived: noticesReceived ?? this.noticesReceived,
    guildId: guildId ?? this.guildId,
    guildCoins: guildCoins ?? this.guildCoins,
    guild: guild ?? this.guild,
    members: members ?? this.members,
    helps: helps ?? this.helps,
    crypt: crypt ?? this.crypt,
  );

  @override
  List<Object?> get props => [
    mails,
    notices,
    received,
    noticesReceived,
    guildId,
    guildCoins,
    guild,
    members,
    helps,
    crypt,
  ];
}
