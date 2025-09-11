class SerialPortEntry {
  final String name;
  final int? vendorId;
  final int? productId;
  final String? productName;
  final String? serialNumber;

  const SerialPortEntry({
    required this.name,
    this.vendorId,
    this.productId,
    this.productName,
    this.serialNumber,
  });

  String get vidHex => vendorId == null ? '----' : '0x${vendorId!.toRadixString(16).padLeft(4, '0')}';
  String get pidHex => productId == null ? '----' : '0x${productId!.toRadixString(16).padLeft(4, '0')}';
}