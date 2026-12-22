// 화면 2 — 상세: 목록과 같은 NoticeViewModel을 본다(즐겨찾기 공유) + Hero 전환
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notice.dart';
import '../viewmodels/notice_view_model.dart';
import '../widgets/ai_suggestion_card.dart';

class NoticeDetailScreen extends StatelessWidget {
  const NoticeDetailScreen({super.key, required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    final fav = vm.isFavorite(notice.id);

    return Scaffold(
      appBar: AppBar(title: const Text('공지')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            // 왜 움직이나: 목록에서 누른 그 항목이 이 화면이 됐다는 맥락을 잇는다.
            // (Reduce Motion이면 motionRoute의 전환 시간이 0이라 날아가지 않고 바로 바뀐다)
            child: Hero(
              tag: 'notice-icon-${notice.id}',
              child: const CircleAvatar(
                radius: 48,
                child: Icon(Icons.article_outlined, size: 48),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            notice.title,
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            '${notice.category} · ${notice.date}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.tonalIcon(
            // 여기서 누르면 목록의 하트와 상단 숫자도 같이 바뀐다
            onPressed: () => vm.toggleFavorite(notice.id),
            icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
            label: Text(fav ? '즐겨찾기 해제' : '즐겨찾기에 추가'),
          ),
          const SizedBox(height: 24),
          AiSuggestionCard(notice: notice),
        ],
      ),
    );
  }
}
