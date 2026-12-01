class ConfigException implements Exception {
  final String message;

  const ConfigException(this.message);

  @override
  String toString() => 'ConfigException: $message';
}

class ProtocolException implements Exception {
  final String message;

  const ProtocolException(this.message);

  @override
  String toString() => 'ProtocolException: $message';
}
