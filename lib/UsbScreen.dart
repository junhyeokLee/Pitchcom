import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pitchcom_demo/usb/UsbState.dart';

class UsbScreen extends ConsumerWidget {
  const UsbScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(usbViewModelProvider);
    final vm = ref.read(usbViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('피치컴 - USB CDC 수신 데모')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                ElevatedButton(
                  onPressed: st.connected ? null : vm.connect,
                  child: const Text('연결'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: st.connected ? vm.disconnect : null,
                  child: const Text('해제'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: st.connected ? vm.sendPing : null,
                  child: const Text('PING 전송'),
                ),
                const SizedBox(width: 16),
                Text(st.connected
                    ? '연결됨: ${st.portName}'
                    : '미연결',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('상태: ${st.status}'),
            ),
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('수신 로그 (최신 순):'),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  reverse: false,
                  itemCount: st.lines.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    child: Text(st.lines[i],
                        style: const TextStyle(fontFamily: 'monospace')),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}