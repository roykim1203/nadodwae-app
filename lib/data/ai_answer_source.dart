// 준비한 AI 답 읽기 — 앱은 AI를 부르지 않는다. 앱에 넣어 둔 파일에서 답을 꺼내기만 한다(API 키 없음).
import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/ai_answer.dart';

const aiAnswerFile = 'assets/ai/condition_candidates.json';

/// 준비한 답이 없는 공지면 null. 파일을 못 읽으면 오류를 낸다.
/// cache를 끈다: 켜 두면 한 번 실패한 결과가 남아서 "다시 시도"가 늘 실패한다
Future<AiAnswer?> readAiAnswer(AssetBundle bundle, int noticeId) async =>
    AiAnswer.fromJson(
      jsonDecode(await bundle.loadString(aiAnswerFile, cache: false)),
      noticeId,
    );
