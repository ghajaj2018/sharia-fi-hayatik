import 'package:flutter/material.dart';
import '../config.dart';
import '../data/assistant.dart';
import '../state.dart';
import '../widgets.dart';
import 'search.dart';

/// «اسأل الموسوعة»: يجيب من المواد المعتمدة المنشورة فقط، مع مصادر تُفتح بلمسة.
/// إن لم يجد مادة كافية قال ذلك صراحة ولم يجتهد. ليس فتوى.
class AskScreen extends StatefulWidget {
  final String initial;
  final AskClient? client; // للاختبار
  const AskScreen({super.key, this.initial = '', this.client});
  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  late final TextEditingController _q = TextEditingController(text: widget.initial);
  late final AskClient _client = widget.client ?? AskClient();
  bool _busy = false, _flagged = false;
  AskResult? _result;
  String? _error;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = AppScope.of(context);
    final q = _q.text.trim();
    if (q.length < 3) {
      setState(() => _error = 'askShort');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
      _flagged = false;
    });
    try {
      final r = await _client.ask(q, ar: s.ar);
      if (mounted) setState(() => _result = r);
    } on AskError catch (e) {
      if (mounted) setState(() => _error = e.key);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _report() async {
    final s = AppScope.of(context);
    final id = _result?.logId;
    if (id == null) return;
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.t('report')),
        content: TextField(controller: note, maxLength: 300, maxLines: 3, decoration: InputDecoration(hintText: s.t('reportHint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(s.t('send'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final sent = await _client.flag(id, note.text.trim());
    if (!mounted) return;
    setState(() => _flagged = sent);
    toast(context, s.t(sent ? 'reported' : 'askNet'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final r = _result;
    return AppPage(title: s.t('ask'), subtitle: s.t('askD'), icon: Icons.question_answer_rounded, children: [
      if (!Server.enabled) LabeledCard(label: s.t('ask'), tone: Tone.gold, child: Text(s.t('askOff'))),
      TextField(
        controller: _q,
        minLines: 2,
        maxLines: 4,
        maxLength: 500,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _send(),
        decoration: InputDecoration(hintText: s.t('askHint'), border: const OutlineInputBorder()),
      ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton.icon(
          onPressed: _busy ? null : _send,
          icon: _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send),
          label: Text(s.t(_busy ? 'asking' : 'send')),
        ),
      ),
      const SizedBox(height: 12),
      if (_error != null) LabeledCard(label: s.t('ask'), tone: Tone.gold, child: Text(s.t(_error!))),
      if (r != null) ...[
        LabeledCard(
          label: s.t(r.answered ? 'answer' : 'notFound'),
          tone: r.answered ? Tone.plain : Tone.gold,
          child: SelectableText(r.answer, style: const TextStyle(fontSize: 16, height: 1.8)),
        ),
        if (r.sources.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(s.t(r.answered ? 'sources' : 'related'), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(Brand.goldText)))),
          for (final src in r.sources)
            ItemRow(
              badge: '${src.n}',
              title: src.title,
              subtitle: src.excerpt.isEmpty ? null : src.excerpt,
              onTap: () {
                if (src.ref == null) {
                  toast(context, s.t('notHere'));
                } else {
                  openRef(context, src.ref!);
                }
              },
            ),
        ],
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (r.answered) CopyButton(r.answer),
          if (r.logId != null)
            OutlinedButton.icon(
              onPressed: _flagged ? null : _report,
              icon: const Icon(Icons.flag_outlined),
              label: Text(s.t(_flagged ? 'reported' : 'report')),
            ),
        ]),
      ],
      const SizedBox(height: 16),
      Text(s.t('askNote'), style: TextStyle(fontSize: 12.5, color: Theme.of(context).hintColor)),
    ]);
  }
}
