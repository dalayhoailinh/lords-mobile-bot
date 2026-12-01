import '../../../../core/error/exceptions.dart';

// local/accounts/<user id>.json: udid is the login token, never log or show it
class LoginCredentials {
  final int userId;
  final String udid;
  final List<int> version; // e.g. [1, 44, 323]
  final int language;
  final String loginIp;
  final int versionU32;

  const LoginCredentials({
    required this.userId,
    required this.udid,
    required this.version,
    required this.language,
    required this.loginIp,
    this.versionU32 = 0,
  });

  // label = masked id, so an error never carries the file's content
  factory LoginCredentials.fromJson(Object? json, String label) {
    if (json is! Map<String, Object?>) {
      throw ConfigException('tệp tài khoản $label không phải JSON object');
    }
    T field<T>(String key) {
      final value = json[key];
      if (value is! T) {
        throw ConfigException('tệp tài khoản $label thiếu hoặc sai "$key"');
      }
      return value;
    }

    final version = field<List<Object?>>('version');
    if (version.length != 3 || version.any((v) => v is! int)) {
      throw ConfigException('tệp tài khoản $label: "version" phải là 3 số');
    }
    return LoginCredentials(
      userId: field<int>('user_id'),
      udid: field<String>('udid'),
      version: version.cast<int>(),
      language: field<int>('language'),
      loginIp: field<String>('login_ip'),
      versionU32: json['version_u32'] is int ? json['version_u32'] as int : 0,
    );
  }

  @override
  String toString() => 'LoginCredentials(<hidden>)';
}
