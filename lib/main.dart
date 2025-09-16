import 'package:flutter/material.dart';
import 'package:expressions/expressions.dart'; // expression parser/evaluator

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Root of your application.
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
  // Accumulator / input expression (what the user types)
  String _input = '';
  // Displayed result (preview updates live; finalized on '=')
  String _result = '0';
  // Error message (shown under display if non-null)
  String? _error;

  // Allowed operators for quick checks
  static const Set<String> _ops = {'+', '-', '*', '/'};

  // Append a digit, dot, or operator, handling common edge cases
  void _pressKey(String key) {
    setState(() {
      _error = null;

      // If last completed expression included " = ", start fresh on next number/operator
      if (_input.contains(' = ')) {
        if (RegExp(r'^\d|\.$').hasMatch(key)) {
          // Start a new expression with number/dot
          _input = '';
        } else if (_ops.contains(key)) {
          // Continue from last result if operator pressed after "="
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

      // Prevent two operators in a row (replace the previous operator)
      if (_ops.contains(key)) {
        if (_input.isEmpty) {
          // Allow leading '-' for negative numbers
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

      // Handle decimal dot: allow only one dot per current number token
      if (key == '.') {
        final lastToken = _currentNumberToken(_input);
        if (lastToken.contains('.')) return; // already has a dot
        if (lastToken.isEmpty || _ops.contains(_input.isEmpty ? '' : _input[_input.length - 1])) {
          // starting a new decimal number like ".5" -> "0."
          _input += '0.';
        } else {
          _input += '.';
        }
        _liveEvaluate();
        return;
      }

      // Digits
      if (RegExp(r'^\d$').hasMatch(key)) {
        _input += key;
        _liveEvaluate();
        return;
      }
    });
  }

  // Evaluate continuously to show a preview result
  void _liveEvaluate() {
    final sanitized = _sanitize(_input);
    if (sanitized.isEmpty) {
      _result = '0';
      return;
    }
    // Avoid trailing operator during live evaluation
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
      // Do not show scary errors while typing; defer to '='
      _result = '…';
    }
  }

  // Final evaluation when '=' is pressed; freezes the line like "expr = result"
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
      // Keep the input so user can fix it
    }
  }

  void _clear() {
    _input = '';
    _result = '0';
    _error = null;
  }

  // Helpers

  // Evaluate expression string using `expressions` package.
  double _evaluate(String exprText) {
    // Parse and evaluate with no variables (pure arithmetic)
    final expr = Expression.parse(exprText);
    final evaluator = const ExpressionEvaluator();
    final dynamic out = evaluator.eval(expr, const {});
    // The package may return int/num; normalize to double
    if (out is int) return out.toDouble();
    if (out is num) return out.toDouble();
    throw const FormatException('Unsupported result type');
  }

  // Replace any friendly symbols if you later add them; for now pass through
  String _sanitize(String s) => s.replaceAll('×', '*').replaceAll('÷', '/').trim();

  // Remove a trailing operator to avoid parse errors ("1+")
  String _stripTrailingOperator(String s) {
    if (s.isEmpty) return s;
    final last = s[s.length - 1];
    if (_ops.contains(last) || last == '.') {
      return s.substring(0, s.length - 1);
    }
    return s;
  }

  // Get the current number token (chars after the last operator)
  String _currentNumberToken(String s) {
    if (s.isEmpty) return '';
    int i = s.length - 1;
    while (i >= 0 && !_ops.contains(s[i])) {
      i--;
    }
    return s.substring(i + 1);
  }

  String _formatNumber(double x) {
    // Avoid long floats; trim trailing zeros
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
      '⌫', '='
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
                // Display (accumulator + result)
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Accumulator (small)
                        Text(
                          _input.isEmpty ? ' ' : _input,
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.grey[700],
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        // Result (big)
                        Text(
                          _result,
                          textAlign: TextAlign.right,
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.red[700],
                                ),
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
                    final crossAxisCount = 4;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: isWide ? 1.6 : 1.3,
                      ),
                      itemCount: buttons.length,
                      itemBuilder: (context, index) {
                        final key = buttons[index];
                        final isOp = _ops.contains(key) || key == '=' || key == 'C' || key == '⌫';
                        final isPrimary = key == '=';

                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            padding: const EdgeInsets.all(0),
                            backgroundColor: isPrimary
                                ? Theme.of(context).colorScheme.primary
                                : (isOp
                                    ? Theme.of(context).colorScheme.surfaceVariant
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
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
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
