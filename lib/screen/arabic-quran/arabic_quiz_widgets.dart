import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:quran_app/models/arabic_learning/arabic_quiz_model.dart';
import 'package:quran_app/screen/arabic-quran/arabic_quiz_controller.dart';
import 'package:quran_app/screen/arabic-quran/arabic_widgets.dart';
import 'package:quran_app/theme/font.dart';

/// Ids selected by a user answer or named by a correct answer (choice types).
Set<String> _ids(dynamic value) {
  if (value == null) return {};
  if (value is List) return value.map((e) => e.toString()).toSet();
  return {value.toString()};
}

/// The right answer of [quiz] as readable text, from the server's check result.
String? arabicCorrectAnswerText(ArabicQuiz quiz, ArabicAnswerResult result) {
  final correct = result.correctAnswer;
  String optionText(List<ArabicOption> list, String id) =>
      list.where((o) => o.id == id).firstOrNull?.text ?? '';

  switch (quiz.type) {
    case ArabicQuizType.shortAnswer:
      return correct is List ? correct.join(' / ') : correct?.toString();
    case ArabicQuizType.matching:
      if (correct is! Map) return null;
      return correct.entries
          .map(
            (e) =>
                '${optionText(quiz.left, e.key.toString())} — '
                '${optionText(quiz.right, e.value.toString())}',
          )
          .join('\n');
    case ArabicQuizType.ordering:
      if (correct is! List) return null;
      return [
        for (var i = 0; i < correct.length; i++)
          '${i + 1}. ${optionText(quiz.options, correct[i].toString())}',
      ].join('\n');
    case ArabicQuizType.trueFalse:
      return correct == true ? 'Benar' : 'Salah';
    default:
      return _ids(correct)
          .map((id) => optionText(quiz.options, id))
          .where((t) => t.isNotEmpty)
          .join(', ');
  }
}

/// One question: prompt, media and the answer area for its type.
class ArabicQuestionView extends StatelessWidget {
  final ArabicQuizController controller;
  final ArabicQuiz quiz;

  const ArabicQuestionView({
    super.key,
    required this.controller,
    required this.quiz,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Prompt(controller: controller, quiz: quiz),
        const SizedBox(height: 18),
        Obx(() {
          final answer = controller.answers[quiz.id];
          final result = controller.results[quiz.id];
          switch (quiz.type) {
            case ArabicQuizType.multipleSelect:
            case ArabicQuizType.multipleChoice:
            case ArabicQuizType.fillBlank:
            case ArabicQuizType.trueFalse:
              return _ChoiceList(
                quiz: quiz,
                answer: answer,
                result: result,
                onChanged: (value) => controller.setAnswer(quiz, value),
              );
            case ArabicQuizType.shortAnswer:
              return _ShortAnswer(
                key: ValueKey(quiz.id),
                locked: result != null,
                onChanged: (value) => controller.setAnswer(quiz, value),
              );
            case ArabicQuizType.matching:
              return _Matching(
                key: ValueKey(quiz.id),
                quiz: quiz,
                pairs: answer is Map ? Map<String, String>.from(answer) : {},
                result: result,
                onChanged: (value) => controller.setAnswer(quiz, value),
              );
            case ArabicQuizType.ordering:
              return _Ordering(
                quiz: quiz,
                order: answer is List ? List<String>.from(answer) : [],
                result: result,
                onChanged: (value) => controller.setAnswer(quiz, value),
              );
            default:
              return Text(
                'Jenis soal ini belum didukung. Perbarui aplikasi.',
                style: pRegular12,
              );
          }
        }),
      ],
    );
  }
}

class _Prompt extends StatelessWidget {
  final ArabicQuizController controller;
  final ArabicQuiz quiz;
  const _Prompt({required this.controller, required this.quiz});

  /// Same names the admin question builder uses.
  String get _typeLabel => switch (quiz.type) {
    ArabicQuizType.multipleChoice => 'PILIHAN GANDA',
    ArabicQuizType.multipleSelect => 'BANYAK JAWABAN',
    ArabicQuizType.trueFalse => 'BENAR / SALAH',
    ArabicQuizType.shortAnswer => 'ISIAN SINGKAT',
    ArabicQuizType.matching => 'MENJODOHKAN',
    ArabicQuizType.ordering => 'SUSUN URUTAN',
    ArabicQuizType.fillBlank => 'LENGKAPI KALIMAT',
    _ => 'SOAL',
  };

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final arabic = quiz.arabicText ?? '';
    final hasAudio = quiz.audio != null;
    final thinking =
        quiz.type == ArabicQuizType.ordering ||
        quiz.type == ArabicQuizType.matching;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ArabicChip(
              label: _typeLabel,
              color: p.primaryText,
              background: p.primaryTint,
            ),
            if (quiz.points > 0)
              ArabicChip(
                label: '${quiz.points} poin',
                icon: LucideIcons.zap,
                color: p.amberText,
                background: p.amberTint,
              ),
            if ((quiz.timeLimit ?? 0) > 0) _TimerChip(controller, quiz),
          ],
        ),
        if (quiz.question.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(quiz.question, style: pBold18.copyWith(height: 1.4)),
        ],
        if (quiz.image != null) ...[
          const SizedBox(height: 14),
          ArabicImage(url: quiz.image!, height: 180),
        ],
        if (arabic.isNotEmpty || hasAudio) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              NunaView(
                thinking ? NunaPose.berpikir : NunaPose.senang,
                width: 84,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: ArabicBubble(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasAudio)
                        ArabicAudioButton(url: quiz.audio!, size: 44),
                      if (hasAudio && arabic.isNotEmpty)
                        const SizedBox(width: 12),
                      if (arabic.isNotEmpty)
                        Flexible(
                          child: Text(
                            arabic,
                            style: arabicTextStyle(size: 30, color: p.ink),
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Countdown of a timed question; disappears once the answer is checked.
class _TimerChip extends StatelessWidget {
  final ArabicQuizController c;
  final ArabicQuiz quiz;
  const _TimerChip(this.c, this.quiz);

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    return Obx(() {
      final left = c.secondsLeft.value;
      if (c.results.containsKey(quiz.id)) return const SizedBox.shrink();
      final low = left <= 5;
      return ArabicChip(
        label: '$left dtk',
        icon: LucideIcons.timer,
        color: low ? p.dangerText : p.amberText,
        background: low ? p.dangerTint : p.amberTint,
      );
    });
  }
}

/// Raised surface shared by every answer tile.
class _Tile extends StatelessWidget {
  final Widget child;
  final Color border;
  final Color fill;
  final VoidCallback? onTap;
  final double minHeight;
  final EdgeInsetsGeometry padding;

  const _Tile({
    required this.child,
    required this.border,
    required this.fill,
    this.onTap,
    this.minHeight = 60,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        constraints: BoxConstraints(minHeight: minHeight),
        margin: const EdgeInsets.only(bottom: 3),
        padding: padding,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: 2),
          boxShadow: [BoxShadow(color: border, offset: const Offset(0, 3))],
        ),
        child: child,
      ),
    );
  }
}

// ─── Choice types ──────────────────────────────────────────────────────────

class _ChoiceList extends StatelessWidget {
  final ArabicQuiz quiz;
  final dynamic answer;
  final ArabicAnswerResult? result;
  final ValueChanged<dynamic> onChanged;

  const _ChoiceList({
    required this.quiz,
    required this.answer,
    required this.result,
    required this.onChanged,
  });

  bool get _multi => quiz.type == ArabicQuizType.multipleSelect;
  bool get _isBool => quiz.type == ArabicQuizType.trueFalse;

  void _tap(String id) {
    if (result != null) return;
    if (_multi) {
      final selected = _ids(answer);
      selected.contains(id) ? selected.remove(id) : selected.add(id);
      onChanged(selected.toList());
    } else {
      onChanged(_isBool ? id == 'true' : id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _ids(answer);
    final correct = result == null ? <String>{} : _ids(result!.correctAnswer);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_multi)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Pilih semua jawaban yang benar',
              style: pMedium12.copyWith(color: ArabicPalette.of(context).muted),
              textAlign: TextAlign.center,
            ),
          ),
        for (var i = 0; i < quiz.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(
              option: quiz.options[i],
              letter: String.fromCharCode(65 + i),
              multi: _multi,
              state: _stateOf(quiz.options[i].id, selected, correct),
              onTap: () => _tap(quiz.options[i].id),
            ),
          ),
      ],
    );
  }

  _TileState _stateOf(String id, Set<String> selected, Set<String> correct) {
    if (result == null) {
      return selected.contains(id) ? _TileState.selected : _TileState.idle;
    }
    if (correct.contains(id)) return _TileState.correct;
    if (selected.contains(id)) return _TileState.wrong;
    return _TileState.dimmed;
  }
}

enum _TileState { idle, selected, correct, wrong, dimmed }

class _OptionTile extends StatelessWidget {
  final ArabicOption option;
  final String letter;
  final _TileState state;
  final bool multi;
  final VoidCallback onTap;

  const _OptionTile({
    required this.option,
    required this.letter,
    required this.state,
    required this.multi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final (fill, border, text, keyFill, keyText) = switch (state) {
      _TileState.idle => (p.card, p.line, p.ink, p.disabled, p.muted),
      _TileState.selected => (
        p.primaryTint,
        p.primary,
        p.primaryText,
        p.primary,
        Colors.white,
      ),
      _TileState.correct => (
        p.successTint,
        p.success,
        p.successText,
        p.success,
        Colors.white,
      ),
      _TileState.wrong => (
        p.dangerTint,
        p.danger,
        p.dangerText,
        p.danger,
        Colors.white,
      ),
      _TileState.dimmed => (
        p.card,
        p.line,
        p.muted.withValues(alpha: 0.6),
        p.disabled,
        p.muted.withValues(alpha: 0.6),
      ),
    };
    final ticked =
        state == _TileState.selected ||
        state == _TileState.correct ||
        state == _TileState.wrong;
    final label = option.text ?? '';
    final arabic = arabicContains(label);

    return Semantics(
      button: true,
      selected: ticked,
      child: _Tile(
        border: border,
        fill: fill,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: keyFill,
                borderRadius: BorderRadius.circular(9),
              ),
              // Multiple select shows a check box, single choice a letter.
              child: multi
                  ? (ticked
                        ? Icon(LucideIcons.check, size: 18, color: keyText)
                        : null)
                  : Text(letter, style: pBold12.copyWith(color: keyText)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (option.image != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: label.isEmpty ? 0 : 8),
                      child: ArabicImage(
                        url: option.image!,
                        height: 90,
                        fit: BoxFit.contain,
                        radius: 8,
                      ),
                    ),
                  if (label.isNotEmpty)
                    Text(
                      label,
                      style: arabic
                          ? arabicTextStyle(size: 24, color: text)
                          : pBold14.copyWith(color: text),
                      textAlign: arabic ? TextAlign.center : TextAlign.start,
                    ),
                ],
              ),
            ),
            if (state == _TileState.correct || state == _TileState.wrong) ...[
              const SizedBox(width: 8),
              Icon(
                state == _TileState.correct ? LucideIcons.check : LucideIcons.x,
                color: border,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Short answer ──────────────────────────────────────────────────────────

class _ShortAnswer extends StatelessWidget {
  final bool locked;
  final ValueChanged<String> onChanged;

  const _ShortAnswer({
    super.key,
    required this.locked,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    OutlineInputBorder outline(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color, width: 2),
    );

    return TextField(
      enabled: !locked,
      onChanged: onChanged,
      textAlign: TextAlign.center,
      style: pBold18,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        filled: true,
        fillColor: p.card,
        hintText: 'Ketik jawabanmu',
        hintStyle: pRegular14.copyWith(color: p.muted),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 20,
          horizontal: 16,
        ),
        border: outline(p.line),
        enabledBorder: outline(p.line),
        disabledBorder: outline(p.line),
        focusedBorder: outline(p.primary),
      ),
    );
  }
}

// ─── Matching ──────────────────────────────────────────────────────────────

const _pairColors = [
  Color(0xFF3B82F6),
  Color(0xFF8B5CF6),
  Color(0xFFD97706),
  Color(0xFFEC4899),
  Color(0xFF0D9488),
  Color(0xFFEA580C),
];

/// Tap an item on the left, then its partner on the right.
class _Matching extends StatefulWidget {
  final ArabicQuiz quiz;
  final Map<String, String> pairs; // left id -> right id
  final ArabicAnswerResult? result;
  final ValueChanged<Map<String, String>> onChanged;

  const _Matching({
    super.key,
    required this.quiz,
    required this.pairs,
    required this.result,
    required this.onChanged,
  });

  @override
  State<_Matching> createState() => _MatchingState();
}

class _MatchingState extends State<_Matching> {
  String? _selectedLeft;

  bool get _locked => widget.result != null;

  Color _colorOf(String leftId) =>
      _pairColors[widget.quiz.left.indexWhere((o) => o.id == leftId) %
          _pairColors.length];

  void _tapLeft(String id) {
    if (_locked) return;
    setState(() => _selectedLeft = _selectedLeft == id ? null : id);
  }

  void _tapRight(String id) {
    if (_locked) return;
    final pairs = Map<String, String>.from(widget.pairs);
    final owner = pairs.entries.where((e) => e.value == id).firstOrNull?.key;

    if (_selectedLeft == null) {
      // Tapping a paired item without a selection unpairs it.
      if (owner != null) {
        pairs.remove(owner);
        widget.onChanged(pairs);
      }
      return;
    }
    if (owner != null) pairs.remove(owner);
    pairs[_selectedLeft!] = id;
    widget.onChanged(pairs);
    setState(() => _selectedLeft = null);
  }

  /// Left id that is paired with the right item [rightId], if any.
  String? _leftOfRight(String rightId) =>
      widget.pairs.entries.where((e) => e.value == rightId).firstOrNull?.key;

  @override
  Widget build(BuildContext context) {
    final correct = widget.result?.correctAnswer;
    bool pairIsRight(String leftId) =>
        correct is Map && correct[leftId]?.toString() == widget.pairs[leftId];

    return Column(
      children: [
        Text(
          _locked
              ? ' '
              : 'Pilih item di kiri, lalu pasangannya di kanan. Ketuk pasangan untuk melepasnya.',
          style: pRegular12.copyWith(color: ArabicPalette.of(context).muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final left in widget.quiz.left)
                    _MatchTile(
                      option: left,
                      color:
                          widget.pairs.containsKey(left.id) ||
                              _selectedLeft == left.id
                          ? _colorOf(left.id)
                          : null,
                      verdict: _locked && widget.pairs.containsKey(left.id)
                          ? pairIsRight(left.id)
                          : null,
                      onTap: () => _tapLeft(left.id),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final right in widget.quiz.right)
                    Builder(
                      builder: (_) {
                        final owner = _leftOfRight(right.id);
                        return _MatchTile(
                          option: right,
                          color: owner == null ? null : _colorOf(owner),
                          verdict: _locked && owner != null
                              ? pairIsRight(owner)
                              : null,
                          onTap: () => _tapRight(right.id),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _MatchTile extends StatelessWidget {
  final ArabicOption option;
  final Color? color; // pair colour, null when unpaired
  final bool? verdict; // set after checking
  final VoidCallback onTap;

  const _MatchTile({
    required this.option,
    required this.color,
    required this.verdict,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final accent = verdict != null ? (verdict! ? p.success : p.danger) : color;
    final label = option.text ?? '';
    // Opaque, or the tile's own bottom edge would show through the tint.
    final fill = accent == null
        ? p.card
        : Color.alphaBlend(accent.withValues(alpha: 0.12), p.card);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _Tile(
        border: accent ?? p.line,
        fill: fill,
        onTap: onTap,
        minHeight: 66,
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (option.image != null)
              Padding(
                padding: EdgeInsets.only(bottom: label.isEmpty ? 0 : 6),
                child: ArabicImage(
                  url: option.image!,
                  height: 56,
                  fit: BoxFit.contain,
                  radius: 8,
                ),
              ),
            if (label.isNotEmpty)
              Text(
                label,
                style: arabicContains(label)
                    ? arabicTextStyle(size: 22, color: accent ?? p.ink)
                    : pBold14.copyWith(color: accent ?? p.ink),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Ordering ──────────────────────────────────────────────────────────────

/// Tap the chips of the word bank in order; tap a placed chip to take it back.
/// The answer is the list of option ids placed so far.
class _Ordering extends StatelessWidget {
  final ArabicQuiz quiz;
  final List<String> order;
  final ArabicAnswerResult? result;
  final ValueChanged<List<String>> onChanged;

  const _Ordering({
    required this.quiz,
    required this.order,
    required this.result,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final byId = {for (final o in quiz.options) o.id: o};
    final locked = result != null;
    // Arabic words are read, and therefore placed, from right to left.
    final direction = quiz.options.any((o) => arabicContains(o.text ?? ''))
        ? TextDirection.rtl
        : TextDirection.ltr;
    final border = !locked
        ? p.line
        : (result!.isCorrect ? p.success : p.danger);

    Widget bank(List<Widget> children) => Wrap(
      textDirection: direction,
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 12,
      children: children,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ketuk kata sesuai urutan yang benar',
          style: pRegular12.copyWith(color: p.muted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Container(
          key: const ValueKey('ordering-answer'),
          constraints: const BoxConstraints(minHeight: 130),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: border, width: 2),
            ),
          ),
          child: Wrap(
            textDirection: direction,
            spacing: 10,
            runSpacing: 12,
            children: [
              for (final id in order)
                _WordChip(
                  option: byId[id],
                  onTap: locked
                      ? null
                      : () => onChanged([...order]..remove(id)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        bank([
          for (final option in quiz.options)
            _WordChip(
              key: ValueKey('bank-${option.id}'),
              option: option,
              used: order.contains(option.id),
              onTap: locked || order.contains(option.id)
                  ? null
                  : () => onChanged([...order, option.id]),
            ),
        ]),
      ],
    );
  }
}

class _WordChip extends StatelessWidget {
  final ArabicOption? option;
  final VoidCallback? onTap;

  /// Leaves an empty slot of the same size in the bank.
  final bool used;

  const _WordChip({
    super.key,
    required this.option,
    required this.onTap,
    this.used = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final label = option?.text ?? '';

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (option?.image != null)
          SizedBox(
            width: 90,
            child: ArabicImage(
              url: option!.image!,
              height: 60,
              fit: BoxFit.contain,
              radius: 8,
            ),
          ),
        if (label.isNotEmpty)
          Text(
            label,
            style: arabicContains(label)
                ? arabicTextStyle(size: 24, color: p.ink)
                : pBold14.copyWith(color: p.ink),
            textAlign: TextAlign.center,
          ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52, minWidth: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: used
            ? BoxDecoration(
                color: p.disabled.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              )
            : BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line, width: 2),
                boxShadow: [
                  BoxShadow(color: p.line, offset: const Offset(0, 3)),
                ],
              ),
        // A used chip keeps its size but shows nothing.
        child: Visibility(
          visible: !used,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Center(widthFactor: 1, heightFactor: 1, child: content),
        ),
      ),
    );
  }
}

// ─── Feedback ──────────────────────────────────────────────────────────────

/// Sheet shown after a question is checked: verdict, correct answer,
/// explanation and the [action] that moves on.
class ArabicFeedback extends StatelessWidget {
  final ArabicQuiz quiz;
  final ArabicAnswerResult result;
  final Widget action;

  const ArabicFeedback({
    super.key,
    required this.quiz,
    required this.result,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final p = ArabicPalette.of(context);
    final ok = result.isCorrect;
    final (fill, text, accent) = ok
        ? (p.successTint, p.successText, p.success)
        : (p.dangerTint, p.dangerText, p.danger);
    final answer = ok ? null : arabicCorrectAnswerText(quiz, result);
    final explanation = result.explanation?.trim() ?? '';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => FractionalTranslation(
        translation: Offset(0, (1 - t) * 0.35),
        child: Opacity(opacity: t, child: child),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Long answers scroll instead of pushing the button away.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.28,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: accent,
                                    child: Icon(
                                      ok ? LucideIcons.check : LucideIcons.x,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      ok
                                          ? 'Masya Allah, benar!'
                                          : 'Belum tepat',
                                      style: pBold18.copyWith(color: text),
                                    ),
                                  ),
                                ],
                              ),
                              if (answer != null && answer.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Jawaban yang benar:',
                                  style: pBold12.copyWith(color: text),
                                ),
                                Text(
                                  answer,
                                  style: pSemiBold12.copyWith(
                                    color: text,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                              if (explanation.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  explanation,
                                  style: pMedium12.copyWith(
                                    color: text,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      NunaView(
                        ok ? NunaPose.gembira : NunaPose.semangat,
                        width: 88,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                action,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
