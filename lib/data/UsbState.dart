
class UsbState {
  final bool connected;
  final String? portName;
  final List<String> lines;
  final String status;
  final bool autoUpload;      // 자동 업로드 ON/OFF

  const UsbState({
    required this.connected,
    required this.portName,
    required this.lines,
    required this.status,
    required this.autoUpload,
  });

  UsbState copyWith({
    bool? connected,
    String? portName,
    List<String>? lines,
    String? status,
    bool? autoUpload,
  }) =>
      UsbState(
        connected: connected ?? this.connected,
        portName: portName ?? this.portName,
        lines: lines ?? this.lines,
        status: status ?? this.status,
        autoUpload: autoUpload ?? this.autoUpload,
      );
}