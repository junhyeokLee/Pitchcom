import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pitchcom_demo/screen/widget/StatusBanner.dart';
import '../viewmodel/UsbViewModel.dart';

class UsbScreen extends ConsumerWidget {
  const UsbScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(usbViewModelProvider);
    final vm = ref.read(usbViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('피치컴 - USB 수신 & 서버 업로드')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Wrap(
              spacing: 8, runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: st.connected ? null : vm.connect,
                  child: const Text('연결(자동)'),
                ),
                ElevatedButton(
                  onPressed: st.connected
                      ? null
                      : () async {
                    final selected = await _showPortPicker(context, ref);
                    if (selected != null) await vm.connectPort(selected);
                  },
                  child: const Text('포트 선택 연결'),
                ),
                ElevatedButton(
                  onPressed: st.connected ? vm.disconnect : null,
                  child: const Text('해제'),
                ),
                ElevatedButton(
                  onPressed: st.connected ? vm.sendPing : null,
                  child: const Text('PING'),
                ),
                const SizedBox(width: 8),
                // ElevatedButton.icon(
                //   onPressed: vm.openDataFolder,
                //   icon: const Icon(Icons.folder_open),
                //   label: const Text('데이터 폴더'),
                // ),
                ElevatedButton.icon(
                  onPressed: vm.clearLog,
                  icon: const Icon(Icons.clear_all),
                  label: const Text('로그 비우기'),
                ),
                // 자동 업로드 스위치 + 수동 재시도
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('자동 업로드'),
                  Switch(
                    value: st.autoUpload,
                    onChanged: vm.toggleAutoUpload,
                  ),
                ]),
                // ElevatedButton.icon(
                //   onPressed: vm.retryUploadNow,
                //   icon: const Icon(Icons.cloud_upload),
                //   label: const Text('백로그 재전송'),
                // ),
              ],
            ),

            const SizedBox(height: 12),
            StatusBanner(
              message: st.connected ? '연결됨: ${st.portName}' : '미연결',
              color: st.connected
                  ? Colors.green.withOpacity(0.2)
                  : Colors.red.withOpacity(0.2),
            ),
            const SizedBox(height: 8),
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
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView.builder(
                  itemCount: st.lines.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(st.lines[i], style: const TextStyle(fontFamily: 'monospace')),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showPortPicker(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(serialRepoProvider);
    final ports = repo.availablePorts();
    if (ports.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('사용 가능한 포트를 찾지 못했습니다. 장치 연결을 확인하세요.')),
        );
      }
      return null;
    }
    return showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('포트 선택'),
          content: SizedBox(
            width: 480, height: 360,
            child: ListView.separated(
              itemCount: ports.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final p = ports[i];
                final subtitle = StringBuffer()
                  ..write('VID: ${p.vidHex}  PID: ${p.pidHex}');
                if (p.productName != null) subtitle.write('  •  ${p.productName}');
                if (p.serialNumber != null) subtitle.write('  •  S/N: ${p.serialNumber}');
                return ListTile(
                  title: Text(p.name),
                  subtitle: Text(subtitle.toString()),
                  onTap: () => Navigator.of(ctx).pop(p.name),
                );
              },
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('취소')),
          ],
        );
      },
    );
  }
}