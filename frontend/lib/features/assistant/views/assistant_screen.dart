import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../expenses/viewmodels/expense_view_model.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<(String, bool)> _messages = [];
  bool _sending = false;
  String? _provider;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? suggestion]) async {
    final question = (suggestion ?? _input.text).trim();
    if (question.isEmpty || _sending) return;
    _input.clear();
    setState(() {
      _messages.add((question, true));
      _sending = true;
    });
    final auth = context.read<AuthViewModel>();
    final vm = context.read<ExpenseViewModel>();
    String answer;
    if (auth.isDemo) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      final top = vm.categoryTotals.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      answer = top.isEmpty
          ? 'There is not enough expense history to summarize yet. Add a few expenses and ask again.'
          : 'From your synthetic demo data, you have spent ${vm.monthTotal.toStringAsFixed(0)} MAD this month. ${top.first.key} is your largest category at ${top.first.value.toStringAsFixed(0)} MAD. You could review a few recent purchases to spot patterns. This is a general spending observation, not professional financial advice.';
    } else {
      try {
        final response = await context.read<ApiClient>().dio.post(
          '/assistant/chat',
          data: {'message': question},
        );
        answer = (response.data['reply'] ?? 'I could not prepare an answer.')
            .toString();
        _provider = response.data['provider']?.toString();
      } on DioException catch (error) {
        answer = error.response?.data?['detail']?.toString() ??
            'The assistant is unavailable right now. Please try again later.';
      }
    }
    if (!mounted) return;
    setState(() {
      _messages.add((answer, false));
      _sending = false;
    });
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = context.watch<AuthViewModel>().isDemo;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF6EE),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(Icons.auto_awesome, color: AppColors.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Financial assistant',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        demo
                            ? 'Local mock · synthetic demo data'
                            : _provider == 'mock'
                                ? 'Mock provider · your account aggregates'
                                : 'Private to your account',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_messages.isEmpty)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 42,
                        color: AppColors.primaryDark,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Ask about your spending',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Get a summary or explore a spending pattern.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      for (final item in [
                        'Summarize my month',
                        'What category costs me most?',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ActionChip(
                            label: Text(item),
                            onPressed: () => _send(item),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                itemCount: _messages.length + (_sending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  final message = _messages[index];
                  return Align(
                    alignment: message.$2
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 330),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: message.$2
                            ? AppColors.ink
                            : Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        message.$1,
                        style: TextStyle(
                          color: message.$2 ? Colors.white : null,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (demo || _provider == 'mock')
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 3, 18, 5),
              child: Text(
                demo
                    ? 'Mock responses are generated locally and are not real AI analysis.'
                    : 'This backend response uses the configured mock provider.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              8,
              14,
              MediaQuery.viewInsetsOf(context).bottom + 12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    maxLines: 1,
                    decoration: const InputDecoration(
                      hintText: 'Ask about your expenses',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : () => _send(),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
