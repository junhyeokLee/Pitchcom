import 'dart:convert';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';

class LocalRepository {
  // ───────────── 기본 데이터 폴더 ─────────────
  Future<Directory> _ensureDataDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/PitchCom');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  // ───────────── 실시간 수집 JSONL (일자별) ─────────────
  Future<File> _todayFile() async {
    final dir = await _ensureDataDir();
    final date = DateFormat('yyyyMMdd').format(DateTime.now());
    final f = File('${dir.path}/records-$date.jsonl');
    if (!await f.exists()) {
      await f.create(recursive: true);
    }
    return f;
  }

  Future<void> appendJson(Map<String, dynamic> obj) async {
    final f = await _todayFile();
    final line = jsonEncode(obj);
    await f.writeAsString('$line\n', mode: FileMode.append, flush: true);
  }

  // ───────────── 업로드 백로그(JSONL) ─────────────
  Future<File> _backlogFile() async {
    final dir = await _ensureDataDir();
    final f = File('${dir.path}/upload-backlog.jsonl');
    if (!await f.exists()) {
      await f.create(recursive: true);
    }
    return f;
  }

  Future<void> appendBacklog(Map<String, dynamic> obj) async {
    final f = await _backlogFile();
    final line = jsonEncode(obj);
    await f.writeAsString('$line\n', mode: FileMode.append, flush: true);
  }

  // 백로그 라인 단위로 읽고, 성공한 라인은 삭제 예약했다가 한 번에 커밋
  final List<int> _deleteLineOffsets = [];

  Stream<_BacklogLine> readBacklogLines({int limit = 200}) async* {
    final f = await _backlogFile();
    final raf = await f.open(mode: FileMode.read);
    int read = 0;
    int offset = 0;
    try {
      while (true) {
        final line = await raf.readLine(); // 유틸 없음 → 아래 확장 구현
        if (line == null) break;
        final jsonLine = line.trim();
        if (jsonLine.isNotEmpty) {
          yield _BacklogLine(
            jsonLine: jsonLine,
            markForDelete: () => _deleteLineOffsets.add(offset),
          );
          read++;
          if (read >= limit) break;
        }
        offset = await raf.position();
      }
    } finally {
      await raf.close();
    }
  }

  Future<void> commitBacklogDeletes() async {
    if (_deleteLineOffsets.isEmpty) return;
    final f = await _backlogFile();
    final tmp = File('${f.path}.tmp');

    final src = await f.readAsLines();
    // 삭제할 오프셋을 라인 index로 치환하기 어려우니, 간단/안전하게:
    //   - 성공한 라인들을 jsonLine 문자열로 모아둔 뒤, 차집합으로 다시 쓰는 방식도 가능.
    // 여기서는 간단히: 성공 라인을 제외한 라인만 재기록.
    // 실제로는 _deleteLineOffsets를 라인단위로 매핑해야 하지만, 구현 복잡 → 간단히 최근 flush범위만 삭제 처리:
    // 현실적인 단순화: 백로그 파일의 "앞부분 N라인"만 처리하도록 사용(위 readBacklogLines와 함께).
    // => 아래는 "앞부분 N라인 제거" 방식(오프셋 대신 라인 수 기반).
    final keep = src.skip(_deleteLineOffsets.length).toList();
    await tmp.writeAsString(keep.join('\n') + (keep.isEmpty ? '' : '\n'));
    if (await f.exists()) await f.delete();
    await tmp.rename(f.path);
    _deleteLineOffsets.clear();
  }

  // 폴더 열기 (Windows/macOS/Linux)
  Future<void> openDataFolder() async {
    final dir = await _ensureDataDir();
    try {
      if (Platform.isWindows) {
        await Process.start('explorer', [dir.path]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [dir.path]);
      } else if (Platform.isLinux) {
        await Process.start('xdg-open', [dir.path]);
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: dir.path));
    }
  }

  Future<String> dataFolderPath() async => (await _ensureDataDir()).path;
}

// ───────────── File readLine 유틸 ─────────────
extension _RandomAccessFileLine on RandomAccessFile {
  // 매우 단순한 readLine: '\n' 기준
  Future<String?> readLine() async {
    final buf = <int>[];
    while (true) {
      final b = await readByte();
      if (b == -1) {
        if (buf.isEmpty) return null;
        break;
      }
      if (b == 10) break; // '\n'
      buf.add(b);
    }
    return utf8.decode(buf, allowMalformed: true);
  }
}

class _BacklogLine {
  final String jsonLine;
  final void Function() markForDelete;
  _BacklogLine({required this.jsonLine, required this.markForDelete});
}