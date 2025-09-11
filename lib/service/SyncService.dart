// lib/domain/sync/sync_service.dart

abstract class SyncService {
  Future<void> connect();            // 장치 연결
  Future<void> disconnect();         // 연결 해제
  Future<int> syncAll();             // 전체/증분 동기화(내부에서 판단)
  Stream<String> get logStream;      // 실시간 로그/이벤트(배너/토스트 용)
}