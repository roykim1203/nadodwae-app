// 낱말 단위 줄바꿈 — Flutter는 한글을 글자마다 끊어서 "전시/회"처럼 낱말 가운데에서 줄이 바뀐다.
import 'package:flutter/material.dart';

/// 눈에 보이지 않고, 앞뒤에서 줄을 바꾸지 못하게 하는 글자 (U+2060)
const wordJoiner = '\u2060';

/// 이보다 긴 낱말은 그대로 둔다. 좁은 화면에서 한 줄에 못 들어갈 수 있다
const _longestWord = 12;

/// 낱말 안의 글자 사이를 붙여서 띄어쓴 곳에서만 줄이 바뀌게 한다
String keepWords(String text) => text.splitMapJoin(
  RegExp(r'\S+'),
  onMatch: (m) {
    final letters = m[0]!.characters;
    return letters.length > _longestWord ? m[0]! : letters.join(wordJoiner);
  },
);

/// [keepWords]로 보여 주는 글자. 화면 낭독기에는 원래 글자를 준다
class KeepText extends StatelessWidget {
  const KeepText(
    String this._text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : _spans = null;

  /// 일부만 굵거나 색이 다른 글
  const KeepText.rich(
    List<TextSpan> this._spans, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : _text = null;

  final String? _text;
  final List<TextSpan>? _spans;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final spans = _spans ?? [TextSpan(text: _text)];
    // 끼운 글자에도 글자 간격이 한 번씩 더 들어가므로 간격을 반으로 나눈다
    final base = DefaultTextStyle.of(context).style.merge(style);
    final pieces = <TextSpan>[];
    var glued = false; // 앞 조각이 띄어쓰기 없이 끝났나
    for (final span in spans) {
      final text = span.text ?? '';
      if (text.isEmpty) continue;
      final joins = glued && text.trimLeft().length == text.length;
      pieces.add(
        TextSpan(
          text: '${joins ? wordJoiner : ''}${keepWords(text)}',
          style: span.style,
        ),
      );
      glued = text.trimRight().length == text.length;
    }
    return Text.rich(
      TextSpan(children: pieces),
      semanticsLabel: spans.map((s) => s.text ?? '').join(),
      style: base.copyWith(letterSpacing: (base.letterSpacing ?? 0) / 2),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
