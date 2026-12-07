import '../domain/models.dart';

abstract class SshTransportPort {
  Future<List<TerminalLine>> execute(SshHostProfile profile, String command);
}
