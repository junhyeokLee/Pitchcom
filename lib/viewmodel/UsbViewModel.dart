// 수신: 바이트 → 한 줄(JSON) → 화면 로그 + 로컬 저장 + (자동 업로드)
import 'dart:convert';
import 'dart:typed_data';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pitchcom_demo/repository/LocalRepository.dart';

import '../api/ApiClient.dart';
import '../api/network/UploadService.dart';
import '../data/UsbState.dart';
import '../repository/SerialRepository.dart';


final serialRepoProvider = Provider((_) => SerialRepository());
final localStoreProvider = Provider((_) => LocalRepository());

// 서버 URL/토큰은 여기에서 주입(필요 시 .env/설정화면으로 이동)
final apiClientProvider = Provider((_) => ApiClient(
  baseUrl: 'https://api.your-server.com', // 실제 서버 주소
  authToken: 'YOUR_TOKEN_HERE',           // 필요시 토큰
));

final uploadServiceProvider = Provider((ref) => UploadService(
  client: ref.read(apiClientProvider),
  local: ref.read(localStoreProvider),
  ingestPath: '/ingest', // 서버 엔드포인트 경로
));


final usbViewModelProvider =
StateNotifierProvider<UsbViewModel, UsbState>((ref) {
  return UsbViewModel(ref);
});

class UsbViewModel extends StateNotifier<UsbState> {
  final Ref _ref;
  UsbViewModel(this._ref)
      : super(const UsbState(
    connected: false,
    portName: null,
    lines: [],
    status: '대기',
    autoUpload: true,
  ));

  Stream<Uint8List>? _byteStream;
  final _buffer = <int>[]; // 라인 조립 버퍼

  Future<void> connect() async {
    final repo = _ref.read(serialRepoProvider);
    final port = repo.findTargetPort();
    if (port == null) {
      state = state.copyWith(status: '포트를 찾지 못했습니다(VID/PID 확인).');
      return;
    }
    await _openAndListen(port);
  }

  Future<void> connectPort(String portName) async => _openAndListen(portName);

  Future<void> _openAndListen(String portName) async {
    final repo = _ref.read(serialRepoProvider);
    if (!repo.openByName(portName, baud: 115200)) {
      state = state.copyWith(status: '포트 오픈 실패: $portName');
      return;
    }
    _byteStream = repo.stream;
    _byteStream?.listen(_onBytes, onError: (e) {
      state = state.copyWith(status: '수신 에러: $e');
    });
    state = state.copyWith(
      connected: true,
      portName: portName,
      status: '연결됨: $portName',
    );
  }

  void disconnect() {
    _ref.read(serialRepoProvider).close();
    _byteStream = null;
    _buffer.clear();
    state = state.copyWith(connected: false, portName: null, status: '해제됨');
  }

  void clearLog() => state = state.copyWith(lines: []);

  void toggleAutoUpload(bool value) =>
      state = state.copyWith(autoUpload: value);

  Future<void> retryUploadNow() async {
    final sent = await _ref.read(uploadServiceProvider).flushBacklog();
    state = state.copyWith(status: '백로그 재전송 완료: $sent 건');
  }

  void _onBytes(Uint8List chunk) {
    _buffer.addAll(chunk);
    while (true) {
      final idx = _buffer.indexOf(0x0A);
      if (idx < 0) break;
      final lineBytes = _buffer.sublist(0, idx);
      _buffer.removeRange(0, idx + 1);

      final line = utf8.decode(lineBytes, allowMalformed: true).trim();
      if (line.isEmpty) continue;

      String pretty = line;
      Map<String, dynamic>? jsonObj;
      try {
        final obj = jsonDecode(line);
        if (obj is Map<String, dynamic>) {
          jsonObj = obj;
          pretty =
          'player=${obj['playerId']} type=${obj['pitchType']} speed=${obj['speed']} ts=${obj['ts']}';
        }
      } catch (_) {}

      final newLines = List<String>.from(state.lines);
      newLines.insert(0, pretty);
      if (newLines.length > 300) newLines.removeRange(300, newLines.length);
      state = state.copyWith(lines: newLines);

      // 로컬 기록(원본 보존)
      if (jsonObj != null) {
        _ref.read(localStoreProvider).appendJson(jsonObj);
        // 자동 업로드 ON이면 즉시 시도
        if (state.autoUpload) {
          _ref.read(uploadServiceProvider).sendOrBacklog(jsonObj);
        }
      }
    }
  }

  void sendPing() {
    if (!state.connected) return;
    final repo = _ref.read(serialRepoProvider);
    repo.write(Uint8List.fromList('PING\n'.codeUnits));
    state = state.copyWith(status: 'PING 전송');
  }

  Future<void> openDataFolder() async =>
      _ref.read(localStoreProvider).openDataFolder();
}