// USB-CDC(가상 COM) 포트를 찾아 열고 바이트 스트림을 노출하는 레포지토리
import 'dart:typed_data';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import '../data/SerialPortEntry.dart';

class SerialRepository {
  SerialPort? _port;
  SerialPortReader? _reader;

  // 실제 장치의 VID/PID로 교체.
  static const int targetVid = 0x1234;
  static const int targetPid = 0x5678;

  // 포트 나열(수동 선택용)
  List<SerialPortEntry> availablePorts() {
    final entries = <SerialPortEntry>[];
    for (final name in SerialPort.availablePorts) {
      final sp = SerialPort(name);
      entries.add(SerialPortEntry(
        name: name,
        vendorId: sp.vendorId,
        productId: sp.productId,
        productName: sp.productName,
        serialNumber: sp.serialNumber,
      ));
    }
    return entries;
  }

  // VID/PID로 대상 포트 찾기(자동 연결)
  String? findTargetPort() {
    for (final name in SerialPort.availablePorts) {
      final sp = SerialPort(name);
      if (sp.vendorId == targetVid && sp.productId == targetPid) {
        return name;
      }
    }
    return null;
  }

  // 포트명으로 직접 열기
  bool openByName(String portName, {int baud = 115200}) {
    return open(portName, baud: baud);
  }

  // 실제 오픈
  bool open(String portName, {int baud = 115200}) {
    close();
    _port = SerialPort(portName);
    if (!_port!.openReadWrite()) { //  SerialPortMode.rw 아님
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

    _reader = SerialPortReader(_port!, timeout: 200);
    return true;
  }

  Stream<Uint8List>? get stream => _reader?.stream;

  int write(Uint8List data) => _port?.write(data) ?? 0;

  void close() {
    _reader?.close();
    _reader = null;
    _port?.close();
    _port = null;
  }

  bool get isOpen => _port?.isOpen == true;
}