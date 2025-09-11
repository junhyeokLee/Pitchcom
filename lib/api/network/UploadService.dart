// 업로드 서비스: 온라인이면 즉시 업로드, 실패/오프라인이면 백로그(JSONL)에 저장
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:pitchcom_demo/repository/LocalRepository.dart';

import '../ApiClient.dart';

class UploadService {
  final ApiClient client;
  final LocalRepository local;

  // 서버 엔드포인트 경로(필요시 변경)
  final String ingestPath;

  UploadService({
    required this.client,
    required this.local,
    this.ingestPath = '/ingest', // 예: POST /ingest
  });

  /// 한 건 업로드 시도. 실패하면 백로그로 보관.
  Future<void> sendOrBacklog(Map<String, dynamic> record) async {
    // 1) 네트워크 상태 빠르게 확인(선택)
    final conn = await Connectivity().checkConnectivity();
    final online = conn != ConnectivityResult.none;

    if (!online) {
      await local.appendBacklog(record);
      return;
    }

    // 2) 서버 업로드 시도
    try {
      await client.dio.post(ingestPath, data: jsonEncode(record));
      // 2xx면 OK → 아무것도 안 함
    } on DioException catch (e) {
      // 서버 5xx/네트워크 오류 → 백로그로 보관
      if (e.type == DioExceptionType.badResponse &&
          e.response?.statusCode != null &&
          e.response!.statusCode! >= 400 &&
          e.response!.statusCode! < 500) {
        // 4xx는 페이로드 오류일 수 있으니, 재시도해도 무의미 → 로그만 남기고 폐기할지 정책 결정
        // 여기선 보수적으로 백로그에 남겨 검토하도록 함.
      }
      await local.appendBacklog(record);
    } catch (_) {
      await local.appendBacklog(record);
    }
  }

  /// 백로그 모두 재전송(지능형: 실패 건은 남기고, 성공 건은 제거)
  /// - 간단 구현: 임시 파일로 읽어가며 업로드 성공한 건만 버림
  Future<int> flushBacklog({int maxBatch = 200}) async {
    final stream = local.readBacklogLines(limit: maxBatch);
    int sent = 0;

    await for (final item in stream) {
      try {
        await client.dio.post(ingestPath, data: item.jsonLine);
        item.markForDelete(); // 성공 → 삭제 예약
        sent++;
      } catch (_) {
        // 실패 → 그대로 둠(다음에 다시 시도)
      }
    }

    // 성공한 라인만 실제 삭제 커밋
    await local.commitBacklogDeletes();
    return sent;
  }
}