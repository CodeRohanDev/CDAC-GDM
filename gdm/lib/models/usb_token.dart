class UsbToken {
  final String id;
  final String name;
  final String manufacturer;
  final String serialNumber;
  final String connectionType;
  final bool isConnected;

  UsbToken({
    required this.id,
    required this.name,
    required this.manufacturer,
    required this.serialNumber,
    required this.connectionType,
    required this.isConnected,
  });

  factory UsbToken.fromJson(Map<String, dynamic> json) {
    return UsbToken(
      id: json['id'] as String,
      name: json['name'] as String,
      manufacturer: json['manufacturer'] as String,
      serialNumber: json['serialNumber'] as String,
      connectionType: json['connectionType'] as String,
      isConnected: json['isConnected'] as bool,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'manufacturer': manufacturer,
        'serialNumber': serialNumber,
        'connectionType': connectionType,
        'isConnected': isConnected,
      };

  @override
  String toString() => '$manufacturer $name (SN: $serialNumber)';
}
