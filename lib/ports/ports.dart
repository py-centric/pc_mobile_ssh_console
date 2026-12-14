import '../domain/models.dart';

abstract class SshTransportPort {
  Future<List<TerminalLine>> execute(SshHostProfile profile, String command);
  Future<List<TerminalLine>> executeOffline(
      SshHostProfile profile, String command);
}
