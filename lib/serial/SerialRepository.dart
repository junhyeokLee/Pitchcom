// USB-CDC(가상 COM) 포트를 찾아 열고 읽는 최소 레포지토리
// - 잘못된 방식: 포트 이름을 하드코딩 → 환경마다 달라짐
// - 더 나은 방식: VID/PID로 대상 장치 식별 + 실패 시 수동 선택 지원
import 'dart:typed_data';
import 'package:flutter_libserialport/flutter_libserialport.dart';

class SerialRepository {
  SerialPort? _port;
  SerialPortReader? _reader;

  // 실제 장치의 VID/PID로 교체 (예시는 가짜 값)
  static const int targetVid = 0x1234;
  static const int targetPid = 0x5678;

  /// 대상 장치의 포트명을 VID/PID로 탐색
  String? findTargetPort() {
    for (final name in SerialPort.availablePorts) {
      final sp = SerialPort(name);
      if (sp.vendorId == targetVid && sp.productId == targetPid) {
        return name;
      }
    }
    return null;
  }

  /// 포트 열기 (기기와 동일한 설정으로 맞추기)
  bool open(String portName, {int baud = 115200}) {
    close();
    _port = SerialPort(portName);
    if (!_port!.openReadWrite()) {
      _port = null;
      return false;
    }
    final cfg = SerialPortConfig()
      ..baudRate = baud
      ..bits = 8
      ..stopBits = 1
      ..parity = SerialPortParity.none
      ..setFlowControl(SerialPortFlowControl.none);
    _port!.config = cfg;

    // timeout=200ms로 폴링성 스트림 구성
    _reader = SerialPortReader(_port!, timeout: 200);
    return true;
  }

  /// 수신 스트림 (바이트 청크)
  Stream<Uint8List>? get stream => _reader?.stream;

  /// 쓰기 (필요 시 사용)
  int write(Uint8List data) => _port?.write(data) ?? 0;

  /// 포트 닫기
  void close() {
    _reader?.close();
    _reader = null;
    _port?.close();
    _port = null;
  }

  bool get isOpen => _port?.isOpen == true;
}