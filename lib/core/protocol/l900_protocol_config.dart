import 'dart:typed_data';

class L900ProtocolConfig {
  final String profileName;
  final String droneIp;
  final int controlPort;
  final int videoPort;
  final String connectHandshakeHex;
  final String disconnectHandshakeHex;
  final String startVideoHex;
  final String keepaliveHex;
  final int frameHeaderByte; // default 0x66
  final int frameFooterByte; // default 0x99
  final int txRateHz;

  const L900ProtocolConfig({
    this.profileName = 'L900 Pro / RX Drone (Padrão)',
    this.droneIp = '192.168.4.153',
    this.controlPort = 8090,
    this.videoPort = 8080,
    this.connectHandshakeHex = '42 76',
    this.disconnectHandshakeHex = '42 77',
    this.startVideoHex = 'EF 00 04 00',
    this.keepaliveHex = 'AA 80 80 00 80 00 80 55',
    this.frameHeaderByte = 0x66,
    this.frameFooterByte = 0x99,
    this.txRateHz = 25,
  });

  static const List<L900ProtocolConfig> presets = [
    L900ProtocolConfig(),
    L900ProtocolConfig(
      profileName: 'L900 Lote B (172.16.10.1 / 8800)',
      droneIp: '172.16.10.1',
      controlPort: 8800,
      videoPort: 1234,
      connectHandshakeHex: 'EF 00 04 00',
      disconnectHandshakeHex: 'EF 00 05 00',
      startVideoHex: 'EF 00 04 00',
      keepaliveHex: '66 80 80 80 80 00 00 99',
    ),
    L900ProtocolConfig(
      profileName: 'L900 SE / Lewei (192.168.1.1 / 7070)',
      droneIp: '192.168.1.1',
      controlPort: 7070,
      videoPort: 8080,
      connectHandshakeHex: '42 76',
      disconnectHandshakeHex: '42 77',
      startVideoHex: '26 00 01 00',
      keepaliveHex: 'AA 80 80 00 80 00 80 55',
    ),
  ];

  L900ProtocolConfig copyWith({
    String? profileName,
    String? droneIp,
    int? controlPort,
    int? videoPort,
    String? connectHandshakeHex,
    String? disconnectHandshakeHex,
    String? startVideoHex,
    String? keepaliveHex,
  }) {
    return L900ProtocolConfig(
      profileName: profileName ?? this.profileName,
      droneIp: droneIp ?? this.droneIp,
      controlPort: controlPort ?? this.controlPort,
      videoPort: videoPort ?? this.videoPort,
      connectHandshakeHex: connectHandshakeHex ?? this.connectHandshakeHex,
      disconnectHandshakeHex: disconnectHandshakeHex ?? this.disconnectHandshakeHex,
      startVideoHex: startVideoHex ?? this.startVideoHex,
      keepaliveHex: keepaliveHex ?? this.keepaliveHex,
    );
  }

  static Uint8List parseHex(String hex) {
    final parts = hex
        .trim()
        .split(RegExp(r'[\s,:-]+'))
        .where((e) => e.isNotEmpty)
        .toList();
    final bytes = <int>[];
    for (final p in parts) {
      final clean = p.replaceFirst('0x', '');
      final val = int.tryParse(clean, radix: 16);
      if (val != null) bytes.add(val & 0xFF);
    }
    return Uint8List.fromList(bytes);
  }

  static String toHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');
  }
}
