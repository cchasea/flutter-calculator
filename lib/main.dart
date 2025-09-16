import 'package:flutter/material.dart';
import 'package:expressions/expressions.dart'; // expression parser/evaluator
import 'dart:math' as math; // for sqrt

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Cameron Arruda — Calculator'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  String _input = '';
  String _result = '0';
  String? _error;

  static const Set<String> _ops = {'+', '-', '*', '/'};

  void _pressKey(String key) {
    setState(() {
      _error = null;

      if (_input.contains(' = ')) {
        if (RegExp(r'^\d|\.$').hasMatch(key) || key == '√') {
          _input = '';
        } else if (_ops.contains(key)) {
          _input = _result == 'Error' ? '' : _result;
        }
      }

      if (key == 'C') {
        _clear();
        return;
      }

      if (key == '=') {
        _finalize();
        return;
      }

      if (key == '⌫') {
        if (_input.isNotEmpty) {
          _input = _input.substring(0, _input.length - 1);
          _liveEvaluate();
        } else {
          _result = '0';
        }
        return;
      }

      // Square root handling
      if (key == '√') {
        _input += 'sqrt(';
        _liveEvaluate();
        return;
      }

      if (_ops.contains(key)) {
        if (_input.isEmpty) {
          if (key == '-') {
            _input = '-';
          }
          return;
        }
        final last = _input[_input.length - 1];
        if (_ops.contains(last)) {
          _input = _input.substring(0, _input.length - 1) + key;
        } else {
          _input += key;
        }
        _liveEvaluate();
        return;
      }

      if (key == '.') {
        final lastToken = _currentNumberToken(_input);
        if (lastToken.contains('.')) return;
        if (lastToken.isEmpty || _ops.contains(_input.isEmpty ? '' : _input[_input.length - 1])) {
          _input += '0.';
        } else {
          _input += '.';
        }
        _liveEvaluate();
        return;
      }

      if (RegExp(r'^\d$').hasMatch(key)) {
        _input += key;
        _liveEvaluate();
        return;
      }
    });
  }

  void _liveEvaluate() {
    final sanitized = _sanitize(_input);
    if (sanitized.isEmpty) {
      _result = '0';
      return;
    }
    final safe = _stripTrailingOperator(sanitized);
    if (safe.isEmpty) {
      _result = '0';
      return;
    }
    try {
      final value = _evaluate(safe);
      if (value.isInfinite || value.isNaN) {
        _result = 'Error';
      } else {
        _result = _formatNumber(value);
      }
    } catch (_) {
      _result = '…';
    }
  }

  void _finalize() {
    final sanitized = _sanitize(_input);
    if (sanitized.isEmpty) return;

    final safe = _stripTrailingOperator(sanitized);
    if (safe.isEmpty) return;

    try {
      final value = _evaluate(safe);
      if (value.isInfinite || value.isNaN) {
        throw const FormatException('Math error');
      }
      final pretty = _formatNumber(value);
      _result = pretty;
      _input = '$safe = $pretty';
      _error = null;
    } catch (e) {
      _result = 'Error';
      _error = 'Invalid expression: ${e is FormatException ? e.message : 'check your input'}';
    }
  }

  void _clear() {
    _input = '';
    _result = '0';
    _error = null;
  }

  double _evaluate(String exprText) {
    final expr = Expression.parse(exprText);
    final evaluator = const ExpressionEvaluator();
    final dynamic out = evaluator.eval(expr, {
      'sqrt': (num x) => math.sqrt(x.toDouble()), // register sqrt
    });
    if (out is int) return out.toDouble();
    if (out is num) return out.toDouble();
    throw const FormatException('Unsupported result type');
  }

  String _sanitize(String s) =>
      s.replaceAll('×', '*').replaceAll('÷', '/').trim();

  String _stripTrailingOperator(String s) {
    if (s.isEmpty) return s;
    final last = s[s.length - 1];
    if (_ops.contains(last) || last == '.') {
      return s.substring(0, s.length - 1);
    }
    return s;
  }

  String _currentNumberToken(String s) {
    if (s.isEmpty) return '';
    int i = s.length - 1;
    while (i >= 0 && !_ops.contains(s[i])) {
      i--;
    }
    return s.substring(i + 1);
  }

  String _formatNumber(double x) {
    String s = x.toStringAsFixed(10);
    s = s.replaceFirst(RegExp(r'\.?0+$'), '');
    return s.isEmpty ? '0' : s;
  }

  @override
  Widget build(BuildContext context) {
    final buttons = <String>[
      '7', '8', '9', '/',
      '4', '5', '6', '*',
      '1', '2', '3', '-',
      'C', '0', '.', '+',
      '√', '⌫', '='
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Display
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _input.isEmpty ? ' ' : _input,
                          textAlign: TextAlign.right,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: Colors.grey[700]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _result,
                          textAlign: TextAlign.right,
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.right,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: Colors.red[700]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Buttons grid
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 360;
                    const crossAxisCount = 4;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: isWide ? 1.6 : 1.3,
                      ),
                      itemCount: buttons.length,
                      itemBuilder: (context, index) {
                        final key = buttons[index];
                        final isOp = _ops.contains(key) ||
                            key == '=' ||
                            key == 'C' ||
                            key == '⌫' ||
                            key == '√';
                        final isPrimary = key == '=';

                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: isPrimary
                                ? Theme.of(context).colorScheme.primary
                                : (isOp
                                    ? Theme.of(context)
                                        .colorScheme
                                        .surfaceVariant
                                    : Theme.of(context).colorScheme.surface),
                            foregroundColor: isPrimary
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context).colorScheme.onSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => _pressKey(key),
                          child: Text(
                            key,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _pressKey('='),
        tooltip: 'Equals',
        child: const Icon(Icons.play_arrow),
      ),
    );
  }
}
