import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../bloc/dashboard/dashboard_bloc.dart';
import '../../data/data_source/hrms_datasource.dart';
import '../../offline/database/app_database.dart';
import '../../offline/location/location_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.location,
    required this.dataSource,
    required this.database,
  });

  final SimulatedLocationService location;
  final HrmsDataSource dataSource;
  final AppDatabase database;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _scenario;
  int _scenarioEpoch = 0;
  String? _message;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;

  @override
  void initState() {
    super.initState();
    _scenario = widget.dataSource.scenario;
    _latitude = TextEditingController(
      text: widget.location.officeLatitude.toString(),
    );
    _longitude = TextEditingController(
      text: widget.location.officeLongitude.toString(),
    );
    _loadScenario();
  }

  Future<void> _loadScenario() async {
    try {
      final scenario = await widget.dataSource.fetchScenario();
      if (!mounted || scenario == _scenario) return;
      setState(() {
        _scenario = scenario;
        _scenarioEpoch++;
      });
    } catch (_) {
      // Keep the last selected value if the mock API cannot be reached.
    }
  }

  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  Future<void> _saveOffice() async {
    final latitude = double.tryParse(_latitude.text.trim());
    final longitude = double.tryParse(_longitude.text.trim());
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      setState(() {
        _message = 'Enter a valid latitude and longitude.';
      });
      return;
    }

    widget.location.setOffice(latitude: latitude, longitude: longitude);
    await widget.database.putSetting('office_latitude', latitude.toString());
    await widget.database.putSetting('office_longitude', longitude.toString());
    if (!mounted) return;
    context.read<DashboardBloc>().add(const DashboardRefreshed());
    setState(() {
      _message =
          'Office location saved: $latitude, $longitude. Radius remains 200 m.';
    });
  }

  Future<void> _useCurrentLocation() async {
    final result = await DeviceLocationService().current();
    if (!mounted) return;
    if (!result.isOk) {
      setState(() => _message = locationMessage(result.failure!));
      return;
    }
    _latitude.text = result.latitude!.toString();
    _longitude.text = result.longitude!.toString();
    await _saveOffice();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Reviewer tools', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Set the office coordinates used by the 200 m attendance check. '
          'Use a simulation when the device GPS is not at the office.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _latitude,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: const InputDecoration(labelText: 'Office latitude'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _longitude,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          decoration: const InputDecoration(labelText: 'Office longitude'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _useCurrentLocation,
                child: const Text('Use current GPS'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _saveOffice,
                child: const Text('Save office'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: widget.location.mode,
          decoration: const InputDecoration(labelText: 'Location simulation'),
          items: const [
            DropdownMenuItem(value: 'device', child: Text('Use device GPS')),
            DropdownMenuItem(value: 'office', child: Text('Simulate at office')),
            DropdownMenuItem(
              value: 'outside',
              child: Text('Simulate outside 200 m'),
            ),
            DropdownMenuItem(
              value: 'denied',
              child: Text('Simulate permission denied'),
            ),
            DropdownMenuItem(
              value: 'permanentlyDenied',
              child: Text('Simulate permanently denied'),
            ),
            DropdownMenuItem(
              value: 'unavailable',
              child: Text('Simulate location unavailable'),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            setState(() => widget.location.mode = value);
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: ValueKey('scenario-$_scenarioEpoch-$_scenario'),
          initialValue: _scenario,
          decoration: const InputDecoration(labelText: 'Mock API scenario'),
          items: const [
            DropdownMenuItem(value: 'success', child: Text('Successful responses')),
            DropdownMenuItem(value: 'slow', child: Text('Slow responses')),
            DropdownMenuItem(value: 'timeout', child: Text('Timeouts')),
            DropdownMenuItem(value: 'error', child: Text('Server errors')),
            DropdownMenuItem(
              value: 'duplicate',
              child: Text('Duplicate attendance conflict'),
            ),
            DropdownMenuItem(
              value: 'leaveReject',
              child: Text('Leave validation rejection'),
            ),
          ],
          onChanged: (value) async {
            if (value == null) return;
            try {
              await widget.dataSource.setScenario(value);
              if (!mounted) return;
              setState(() {
                _scenario = value;
                _scenarioEpoch++;
                _message = 'Mock scenario set to $value.';
              });
            } catch (_) {
              if (!mounted) return;
              setState(() {
                _message = 'Could not reach the mock API. Start the server first.';
              });
            }
          },
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!),
        ],
      ],
    );
  }
}
