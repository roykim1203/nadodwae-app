// 화면 2 — 상세: 목록 카드의 제목이 이 화면 제목으로 이어진다(Hero)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notice.dart';
import '../viewmodels/notice_view_model.dart';
import '../widgets/ai_suggestion_card.dart';
import '../widgets/notice_card.dart';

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
          NoticeTitleHero(
            notice,
            child: Text(
              notice.titleOrPlaceholder,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${notice.category} · ${notice.date}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          FilledButton.tonalIcon(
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
