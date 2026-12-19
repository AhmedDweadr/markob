import 'dart:io';

import 'package:markob_mock_server/auth_handlers.dart';

/// `dart run bin/server.dart [--port=4011]`. Data lives in `data/db.json`
/// next to `bin/`, whatever the working directory.
Future<void> main(List<String> args) async {
  final port = args
      .where((arg) => arg.startsWith('--port='))
      .map((arg) => int.parse(arg.substring('--port='.length)))
      .firstOrNull;
  final server = await serve(
    dataFile: File.fromUri(Platform.script.resolve('../data/db.json')),
    port: port ?? 4011,
  );
  print('Markob mock server on http://127.0.0.1:${server.port}');
}
