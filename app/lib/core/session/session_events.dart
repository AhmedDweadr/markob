import 'dart:async';

enum SessionEnd { expired, suspended }

/// Lets the network layer end the session without knowing the auth feature.
class SessionEvents {
  final _controller = StreamController<SessionEnd>.broadcast();

  Stream<SessionEnd> get stream => _controller.stream;

  void end(SessionEnd reason) => _controller.add(reason);
}
