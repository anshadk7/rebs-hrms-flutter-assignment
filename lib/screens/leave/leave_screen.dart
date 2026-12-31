import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../bloc/leave/leave_bloc.dart';
import '../../core/utils/global_widgets/state_view.dart';
import '../../core/utils/global_widgets/status_chip.dart';
import '../../data/model/leave_model.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  LeaveType _type = LeaveType.casual;
  DateTime? _start;
  DateTime? _end;
  int _formEpoch = 0;
  final _reason = TextEditingController();

  void _clearForm() {
    _reason.clear();
    setState(() {
      _type = LeaveType.casual;
      _start = null;
      _end = null;
      _formEpoch++;
    });
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LeaveBloc, LeaveState>(
      listener: (context, state) {
        if (state.submitSucceeded) {
          _clearForm();
        }
        if (state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message!)),
          );
        }
      },
      builder: (context, state) {
        if (state.status == LeaveStatusView.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.status == LeaveStatusView.failure) {
          return StateView(
            title: 'Could not load leave',
            message: state.message ?? 'Please try again.',
            actionLabel: 'Retry',
            onAction: () => context.read<LeaveBloc>().add(const LeaveStarted()),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!state.online)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Offline. Saved leave requests are shown. Submission needs connectivity.',
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apply for leave',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Balance: Casual ${state.balance?.casual ?? 0} · Sick ${state.balance?.sick ?? 0}',
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<LeaveType>(
                      key: ValueKey(_formEpoch),
                      initialValue: _type,
                      decoration: const InputDecoration(labelText: 'Leave type'),
                      items: const [
                        DropdownMenuItem(
                          value: LeaveType.casual,
                          child: Text('Casual'),
                        ),
                        DropdownMenuItem(
                          value: LeaveType.sick,
                          child: Text('Sick'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _type = value);
                      },
                    ),
                    const SizedBox(height: 12),
                    _DateField(
                      label: 'Start date',
                      value: _start,
                      firstDate: _today(),
                      lastDate: _lastLeaveDate(),
                      onPick: (value) => setState(() {
                        _start = value;
                        if (_end != null && _end!.isBefore(value)) {
                          _end = null;
                        }
                      }),
                    ),
                    const SizedBox(height: 12),
                    _DateField(
                      label: 'End date',
                      value: _end,
                      firstDate: _start ?? _today(),
                      lastDate: _lastLeaveDate(),
                      onPick: (value) => setState(() => _end = value),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _reason,
                      minLines: 3,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Reason',
                        hintText: 'At least 10 non-whitespace characters',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: state.submitting ? null : _submit,
                        child: Text(
                          state.submitting ? 'Submitting…' : 'Submit leave',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Leave requests',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (state.requests.isEmpty)
              const StateView(
                title: 'No leave requests',
                message: 'Submitted requests will appear here.',
              )
            else
              ...state.requests.map(_requestTile),
          ],
        );
      },
    );
  }

  Widget _requestTile(LeaveRequest request) {
    final color = switch (request.status) {
      LeaveStatus.pending => Colors.orange,
      LeaveStatus.approved => Colors.teal,
      LeaveStatus.rejected => Colors.red,
    };
    return Card(
      child: ListTile(
        title: Text(
          '${request.type.name} · ${request.startDate} to ${request.endDate}',
        ),
        subtitle: Text(request.reason),
        trailing: StatusChip(label: request.status.name, color: color),
      ),
    );
  }

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime _lastLeaveDate() {
    final now = DateTime.now();
    return DateTime(now.year + 1, 12, 31);
  }

  void _submit() {
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a start date and an end date.')),
      );
      return;
    }
    final format = DateFormat('yyyy-MM-dd');
    context.read<LeaveBloc>().add(
          LeaveSubmitted(
            type: _type,
            startDate: format.format(_start!),
            endDate: format.format(_end!),
            reason: _reason.text,
          ),
        );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.firstDate,
    required this.lastDate,
    required this.onPick,
  });

  final String label;
  final DateTime? value;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final initial = value ?? DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: _clampDate(initial, firstDate, lastDate),
          firstDate: firstDate,
          lastDate: lastDate,
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(
          value == null ? 'Select date' : DateFormat('yyyy-MM-dd').format(value!),
        ),
      ),
    );
  }
}

DateTime _clampDate(DateTime value, DateTime firstDate, DateTime lastDate) {
  final date = DateTime(value.year, value.month, value.day);
  if (date.isBefore(firstDate)) return firstDate;
  if (date.isAfter(lastDate)) return lastDate;
  return date;
}
