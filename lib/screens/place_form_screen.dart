// 화면 3 — 폼: Form + 입력 검증. 다음 단계에서 "내 조건"(PATCH /profile)으로 바꿀 자리라
// 템플릿의 입력 칸과 검증만 남겨 두고, 저장은 하지 않는다. (공지는 앱에서 만들지 않는다)
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/settings_view_model.dart';
import '../widgets/dark_pattern_demo.dart';

/// 폼의 드롭다운에 쓰는 템플릿 카테고리
const _categories = ['카페', '식당', '공부', '산책', '기타'];

/// StatefulWidget: 입력 중인 글자처럼 이 화면 안에서 바뀌는 값을 가진다.
class PlaceFormScreen extends StatefulWidget {
  const PlaceFormScreen({super.key});

  @override
  State<PlaceFormScreen> createState() => _PlaceFormScreenState();
}

class _PlaceFormScreenState extends State<PlaceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _memo = TextEditingController();
  String? _category;
  int _rating = 3;
  bool _triedSubmit = false; // 한 번 저장을 눌러 본 뒤부터는 입력할 때마다 다시 검사

  @override
  void dispose() {
    _title.dispose();
    _memo.dispose();
    super.dispose();
  }

  // ── 입력 검증 규칙 (테스트: test/place_form_test.dart) ──
  static String? validateTitle(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return '이름을 입력하세요.';
    if (t.length < 2) return '이름은 2자 이상이어야 합니다.';
    if (t.length > 30) return '이름은 30자 이하로 줄여 주세요.';
    return null;
  }

  static String? validateMemo(String? v) =>
      (v ?? '').length > 100 ? '메모는 100자 이하로 적어 주세요.' : null;

  void _submit() {
    // 검증 실패면 각 칸 아래에 빨간 안내가 뜨고 여기서 멈춘다
    setState(() => _triedSubmit = true);
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('입력을 확인했어요. 저장은 다음 단계에서 만들어요.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showDark = context.watch<SettingsViewModel>().showDarkPattern;

    return Scaffold(
      appBar: AppBar(title: const Text('폼 (내 조건으로 바꿀 자리)')),
      body: Form(
        key: _formKey,
        autovalidateMode: _triedSubmit
            ? AutovalidateMode.onUserInteraction
            : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('field-title'),
              controller: _title,
              decoration: const InputDecoration(
                labelText: '이름 *',
                hintText: '예: 중앙도서관 3층',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: validateTitle,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              key: const Key('field-category'),
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: '카테고리 *',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _category = v),
              validator: (v) => v == null ? '카테고리를 고르세요.' : null,
            ),
            const SizedBox(height: 16),
            Text('별점: $_rating'),
            Slider(
              value: _rating.toDouble(),
              min: 0,
              max: 5,
              divisions: 5,
              label: '$_rating',
              onChanged: (v) => setState(() => _rating = v.round()),
            ),
            TextFormField(
              key: const Key('field-memo'),
              controller: _memo,
              decoration: const InputDecoration(
                labelText: '메모',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              validator: validateMemo,
            ),
            if (showDark) ...[
              const SizedBox(height: 24),
              const DarkPatternDemo(),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('btn-save'),
              onPressed: _submit,
              icon: const Icon(Icons.save),
              label: const Text('저장'),
            ),
          ],
        ),
      ),
    );
  }
}
