import 'dart:developer' as developer;
import 'dart:io';

import '../error/exceptions.dart';
import '../error/failures.dart';
import 'result.dart';

Future<Result<T>> guard<T>(Future<T> Function() run) async {
  try {
    return Ok(await run());
  } on ConfigException catch (e) {
    return Err(ConfigFailure(e.message));
  } on FileSystemException catch (e) {
    developer.log('file error', name: 'guard', error: e);
    return const Err(StorageFailure());
  } catch (e, stackTrace) {
    developer.log(
      'unexpected error',
      name: 'guard',
      error: e,
      stackTrace: stackTrace,
    );
    return const Err(UnknownFailure());
  }
}
