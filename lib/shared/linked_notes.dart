import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_tokens.dart';
import 'open_library.dart';

final _urlPattern = RegExp(r'https?:\/\/[^\s]+', caseSensitive: false);

class LinkedNotes extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const LinkedNotes({super.key, required this.text, this.style});

  @override
  State<LinkedNotes> createState() => _LinkedNotesState();
}

class _LinkedNotesState extends State<LinkedNotes> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  List<InlineSpan> _spans(TextStyle style) {
    _disposeRecognizers();
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in _urlPattern.allMatches(widget.text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: widget.text.substring(start, match.start)));
      }
      var url = match.group(0)!;
      var trailing = '';
      while (url.isNotEmpty && '.,);]'.contains(url[url.length - 1])) {
        trailing = url[url.length - 1] + trailing;
        url = url.substring(0, url.length - 1);
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () => openExternalUrl(url);
      _recognizers.add(recognizer);
      spans.add(
        TextSpan(
          text: url,
          style: style.copyWith(
            color: AppTokens.primary,
            decoration: TextDecoration.underline,
          ),
          recognizer: recognizer,
        ),
      );
      if (trailing.isNotEmpty) spans.add(TextSpan(text: trailing));
      start = match.end;
    }
    if (start < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(start)));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: widget.text));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ??
        Theme.of(context).textTheme.bodyMedium ??
        const TextStyle();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(style: style, children: _spans(style)),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          tooltip: 'Sao chép ghi chú',
          icon: Icon(Icons.copy_outlined, size: 18, color: Colors.grey[700]),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: widget.text));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã sao chép ghi chú')),
            );
          },
        ),
      ],
    );
  }
}
