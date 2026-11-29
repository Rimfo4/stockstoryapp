import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../models/craft.dart';
import '../widgets/common.dart';

/// 제작 폼 공통: 입력 검증(DB 제약과 같은 기준) 후 서버에 보내고, 성공하면 true 로 닫는다
mixin _SubmitForm<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;

  Future<void> submit(String path, Map<String, Object?> body, String doneMessage) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.post(path, body);
      if (!mounted) return;
      showSnack(context, doneMessage);
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget errorText() => error == null
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: AppColors.up)));
}

Widget _gap() => const SizedBox(height: 18);

// ---------------------------------------------------------------- S13 종목 만들기 (#26)

class CraftStockForm extends StatefulWidget {
  const CraftStockForm({super.key});

  @override
  State<CraftStockForm> createState() => _CraftStockFormState();
}

class _CraftStockFormState extends State<CraftStockForm> with _SubmitForm {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _sector = TextEditingController();
  final _price = TextEditingController();
  String _volatility = 'MID';

  @override
  void dispose() {
    _name.dispose();
    _sector.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    submit(
      '/craft/stocks',
      {
        'name': _name.text.trim(),
        'sector': _sector.text.trim(),
        'base_price': int.parse(_price.text.trim()),
        'volatility': _volatility,
      },
      '종목을 만들었어요',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('종목 만들기')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
            LabeledField(
              label: '종목명 (30자 이하, 중복 불가)',
              child: TextFormField(controller: _name, maxLength: 30, validator: (v) => validateText(v ?? '', '종목명', 30)),
            ),
            _gap(),
            LabeledField(
              label: '업종 (20자 이하)',
              child: TextFormField(controller: _sector, maxLength: 20, validator: (v) => validateText(v ?? '', '업종', 20)),
            ),
            _gap(),
            LabeledField(
              label: '시작가 (1,000~500,000원)',
              child: TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(suffixText: '원'),
                validator: (v) => validateBasePrice(v ?? ''),
              ),
            ),
            _gap(),
            LabeledField(
              label: '변동성 (하루 최대 흔들림)',
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'LOW', label: Text('낮음 ±2%')),
                  ButtonSegment(value: 'MID', label: Text('보통 ±4%')),
                  ButtonSegment(value: 'HIGH', label: Text('높음 ±6%')),
                ],
                selected: {_volatility},
                onSelectionChanged: (v) => setState(() => _volatility = v.first),
              ),
            ),
            errorText(),
            const SizedBox(height: 24),
            FilledButton(onPressed: busy ? null : _save, child: const Text('만들기')),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- S14 시나리오 만들기 (#27)

class CraftScenarioForm extends StatefulWidget {
  const CraftScenarioForm({super.key, required this.stocks});
  final List<CraftStock> stocks; // 영향 대상 후보 (기본 + 내 창작, #24)

  @override
  State<CraftScenarioForm> createState() => _CraftScenarioFormState();
}

class _CraftScenarioFormState extends State<CraftScenarioForm> with _SubmitForm {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _impact = TextEditingController();
  int _dayNo = 1;
  int _difficulty = 2;
  String _targetType = 'MARKET'; // MARKET / SECTOR / STOCK
  String? _sector;
  int? _stockId;

  late final List<String> _sectors = {for (final s in widget.stocks) s.sector}.toList();

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _impact.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    submit(
      '/craft/scenarios',
      {
        'day_no': _dayNo,
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'difficulty': _difficulty,
        'impact_pct': double.parse(_impact.text.trim()),
        // 영향 대상: 업종만 / 종목만 / 둘 다 없음 = 시장 전체
        'sector': _targetType == 'SECTOR' ? _sector : null,
        'stock_id': _targetType == 'STOCK' ? _stockId : null,
      },
      '시나리오를 만들었어요',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('시나리오 만들기')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
            LabeledField(
              label: '일차 (그날 후보에 나와요)',
              child: DropdownButtonFormField<int>(
                initialValue: _dayNo,
                items: [for (var d = 1; d <= 7; d++) DropdownMenuItem(value: d, child: Text('Day $d'))],
                onChanged: (v) => setState(() => _dayNo = v!),
              ),
            ),
            _gap(),
            LabeledField(
              label: '제목 (50자 이하)',
              child: TextFormField(controller: _title, maxLength: 50, validator: (v) => validateText(v ?? '', '제목', 50)),
            ),
            _gap(),
            LabeledField(
              label: '배경 설명 (300자 이하)',
              child: TextFormField(
                controller: _description,
                maxLength: 300,
                minLines: 3,
                maxLines: 6,
                validator: (v) => validateText(v ?? '', '설명', 300),
              ),
            ),
            _gap(),
            LabeledField(
              label: '난이도',
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('★')),
                  ButtonSegment(value: 2, label: Text('★★')),
                  ButtonSegment(value: 3, label: Text('★★★')),
                ],
                selected: {_difficulty},
                onSelectionChanged: (v) => setState(() => _difficulty = v.first),
              ),
            ),
            _gap(),
            const Text('아래 영향 대상·영향률은 플레이 중에 공개되지 않아요', style: TextStyle(color: AppColors.primary)),
            const SizedBox(height: 12),
            LabeledField(
              label: '영향 대상',
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'MARKET', label: Text('시장 전체')),
                  ButtonSegment(value: 'SECTOR', label: Text('업종')),
                  ButtonSegment(value: 'STOCK', label: Text('종목')),
                ],
                selected: {_targetType},
                onSelectionChanged: (v) => setState(() => _targetType = v.first),
              ),
            ),
            if (_targetType == 'SECTOR') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _sector,
                hint: const Text('업종 선택'),
                items: [for (final s in _sectors) DropdownMenuItem(value: s, child: Text(s))],
                onChanged: (v) => setState(() => _sector = v),
                validator: (v) => v == null ? '업종을 골라 주세요' : null,
              ),
            ],
            if (_targetType == 'STOCK') ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _stockId,
                hint: const Text('종목 선택'),
                items: [
                  for (final s in widget.stocks)
                    DropdownMenuItem(value: s.id, child: Text(s.isCustom ? '${s.name} (내 창작)' : s.name)),
                ],
                onChanged: (v) => setState(() => _stockId = v),
                validator: (v) => v == null ? '종목을 골라 주세요' : null,
              ),
            ],
            _gap(),
            LabeledField(
              label: '영향률 (-30 ~ 30%, 장 마감까지 서서히 반영)',
              child: TextFormField(
                controller: _impact,
                keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
                decoration: const InputDecoration(suffixText: '%', hintText: '예) 5.5 또는 -8'),
                validator: (v) => validateImpactPct(v ?? ''),
              ),
            ),
            errorText(),
            const SizedBox(height: 24),
            FilledButton(onPressed: busy ? null : _save, child: const Text('만들기')),
          ]),
        ),
      );
}
