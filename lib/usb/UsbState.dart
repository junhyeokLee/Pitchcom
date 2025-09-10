// Riverpod StateNotifier: MVVM의 ViewModel 역할
// - 연결: VID/PID로 포트 탐색 후 오픈
// - 수신: 바이트 → 한 줄(JSON 가정) → 화면 로그에 추가
import 'dart:convert';
import 'dart:typed_data';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../serial/SerialRepository.dart';

final serialRepoProvider = Provider((_) => SerialRepository());

class UsbState {
  final bool connected;
  final String? portName;
  final List<String> lines; // 화면에 표시할 로그 라인들(최근순)
  final String status;      // 상태 메시지

  const UsbState({
    required this.connected,
    required this.portName,
    required this.lines,
    required this.status,
  });

  UsbState copyWith({
    bool? connected,
    String? portName,
    List<String>? lines,
    String? status,
  }) =>
      UsbState(
        connected: connected ?? this.connected,
        portName: portName ?? this.portName,
        lines: lines ?? this.lines,
        status: status ?? this.status,
      );
}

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
  ));

  Stream<Uint8List>? _byteStream;
  final _buffer = <int>[]; // 라인 조립 버퍼

  /// 연결(자동 탐색)
  Future<void> connect() async {
    final repo = _ref.read(serialRepoProvider);
    final port = repo.findTargetPort();
    if (port == null) {
      state = state.copyWith(status: '포트를 찾지 못했습니다(VID/PID 확인).');
      return;
    }
    if (!repo.open(port, baud: 115200)) {
      state = state.copyWith(status: '포트 오픈 실패: $port');
      return;
    }
    _byteStream = repo.stream;
    _byteStream?.listen(_onBytes, onError: (e) {
      state = state.copyWith(status: '수신 에러: $e');
    });

    state = state.copyWith(
      connected: true,
      portName: port,
      status: '연결됨: $port',
    );
  }

  /// 해제
  void disconnect() {
    _ref.read(serialRepoProvider).close();
    _byteStream = null;
    _buffer.clear();
    state = state.copyWith(connected: false, portName: null, status: '해제됨');
  }

  /// 수신 바이트 → 줄 단위(JSON Lines 가정)로 파싱
  /// - 기기에서 한 레코드마다 '\n'으로 구분해 준다고 가정
  /// - 잘못된 방식: 임의 바이트를 곧바로 문자열로 변환 → 멀티바이트 깨짐/반쪽 라인
  /// - 더 나은 방식: 버퍼에 쌓아 '\n' 기준으로 안전하게 자르기
  void _onBytes(Uint8List chunk) {
    _buffer.addAll(chunk);
    while (true) {
      final idx = _buffer.indexOf(0x0A); // '\n'
      if (idx < 0) break;
      final lineBytes = _buffer.sublist(0, idx);
      _buffer.removeRange(0, idx + 1); // 개행 포함 제거
      final line = utf8.decode(lineBytes, allowMalformed: true).trim();
      if (line.isEmpty) continue;

      // JSON 한 줄 가정: {"playerId":"P001","pitchType":"FF","speed":145,"ts":"...Z"}
      String pretty = line;
      try {
        final obj = jsonDecode(line);
        if (obj is Map<String, dynamic>) {
          pretty =
          'player=${obj['playerId']} type=${obj['pitchType']} speed=${obj['speed']} ts=${obj['ts']}';
        }
      } catch (_) {
        // JSON이 아니면 원문 표시 (펌웨어 초기 테스트 단계에서 유용)
      }

      final newLines = List<String>.from(state.lines);
      newLines.insert(0, pretty);
      if (newLines.length > 200) newLines.removeRange(200, newLines.length); // 메모리 보호
      state = state.copyWith(lines: newLines);
    }
  }

  /// (옵션) 기기로 간단 명령 전송 (예: "PING\n")
  void sendPing() {
    if (!state.connected) return;
    final repo = _ref.read(serialRepoProvider);
    repo.write(Uint8List.fromList('PING\n'.codeUnits));
    state = state.copyWith(status: 'PING 전송');
  }
}