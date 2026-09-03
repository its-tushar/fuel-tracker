import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'custom_widgets.dart';
import 'transaction_model.dart';
import 'api_service.dart';

class ServiceScreen extends StatefulWidget {
  const ServiceScreen({super.key});

  @override
  State<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends State<ServiceScreen> {
  final ApiService _apiService = ApiService();
  List<ServiceRecord> _records = [];
  bool _isLoading = true;

  // Analytics state
  List<double> _recentServiceCosts = [];
  List<String> _recentServiceLabels = [];
  double _totalServiceSpent = 0.0;
  int _daysUntilNextService = 0;
  DateTime? _nextServiceDueDate;

  @override
  void initState() {
    super.initState();
    _loadRecords();
    // Refresh when a service record is added/edited/deleted from another
    // screen (e.g. edited via History), not just from this screen's own FAB.
    serviceRecordsVersion.addListener(_onExternalChange);
  }

  @override
  void dispose() {
    serviceRecordsVersion.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onExternalChange() {
    if (mounted) _loadRecords();
  }

  Future<void> _loadRecords() async {
    try {
      final records = await _apiService.getServiceRecords();
      // Sort by odometer to assign indexes
      records.sort((a, b) => a.odometer.compareTo(b.odometer));

      // Assign indexes based on odometer reading
      for (int i = 0; i < records.length; i++) {
        records[i] = records[i].copyWith(index: i);
      }

      // Sort by index (which represents chronological order by odometer)
      records.sort((a, b) => a.index.compareTo(b.index));

      // Calculate analytics
      _calculateServiceAnalytics(records);

      setState(() {
        _records = records;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error loading records: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _openAddSheet() async {
    final result = await showModalBottomSheet<ServiceRecord>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: const _AddServiceDialog(),
      ),
    );

    if (result != null) {
      try {
        await _apiService.addServiceRecord(result);
        await _loadRecords();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Service record added'),
                backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Error adding record: $e'),
                backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _onRefresh() async {
    await _loadRecords();
  }

  void _calculateServiceAnalytics(List<ServiceRecord> records) {
    // Calculate total spent
    double totalSpent = 0.0;
    for (var record in records) {
      totalSpent += record.cost;
    }
    _totalServiceSpent = totalSpent;

    // Get last 6 services
    List<double> costs = [];
    List<String> labels = [];

    int startIndex = records.length > 6 ? records.length - 6 : 0;
    for (int i = startIndex; i < records.length; i++) {
      costs.add(records[i].cost);
      labels.add("S${i + 1}");
    }

    _recentServiceCosts = costs;
    _recentServiceLabels = labels;

    // Calculate days until next service (183 days after most recent service)
    if (records.isNotEmpty) {
      final mostRecent = records.last; // records are sorted by index ascending
      final dueDate = mostRecent.date.add(const Duration(days: 183));
      _nextServiceDueDate = dueDate;
      final diff = dueDate.difference(DateTime.now()).inDays;
      _daysUntilNextService = diff > 0 ? diff : 0;
    } else {
      _nextServiceDueDate = null;
      _daysUntilNextService = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        backgroundColor: kBackgroundColor,
        title: const Text('Service Records',
            style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _onRefresh,
          ),
          IconButton(
            tooltip: 'Export',
            icon: const Icon(Icons.download, color: Colors.white),
            onPressed: _showExportOptions,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddSheet,
        backgroundColor: kPrimaryColor,
        tooltip: 'Add service record',
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
          : RefreshIndicator(
              onRefresh: _onRefresh,
              child: _records.isEmpty
                  ? const Center(
                      child: Text('No service records yet',
                          style: TextStyle(color: kSubTextColor, fontSize: 16)),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Total Spent on Service
                        const Text("Total Spent on Service",
                            style: TextStyle(
                                color: kTextColor,
                                fontSize: 16,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        CustomCard(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Total Service Cost",
                                    style: TextStyle(
                                        color: kSubTextColor, fontSize: 14)),
                                Text(
                                  "₹${_totalServiceSpent.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                      color: kPrimaryColor,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Next service due tile
                        CustomCard(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Next Service Due",
                                    style: TextStyle(
                                        color: kSubTextColor, fontSize: 14)),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (_nextServiceDueDate != null)
                                      Text(
                                        DateFormat('dd MMM yyyy')
                                            .format(_nextServiceDueDate!),
                                        style: const TextStyle(
                                            color: kPrimaryColor,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      )
                                    else
                                      const Text(
                                        'No records',
                                        style: TextStyle(
                                            color: kPrimaryColor,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _daysUntilNextService > 0
                                          ? '${_daysUntilNextService} days remaining'
                                          : 'Due now',
                                      style: const TextStyle(
                                          color: kSubTextColor, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 25),

                        // Previous 6 Services Cost Graph
                        if (_recentServiceCosts.isNotEmpty) ...[
                          const Text("Previous Services Cost",
                              style: TextStyle(
                                  color: kTextColor,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          CustomCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BarChart(
                                  dataPoints: _recentServiceCosts,
                                  labels: _recentServiceLabels,
                                  height: 180,
                                ),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.center,
                                  child: Text(
                                      'Showing last ${_recentServiceLabels.length} services',
                                      style: const TextStyle(
                                          color: kSubTextColor, fontSize: 10)),
                                )
                              ],
                            ),
                          ),
                          const SizedBox(height: 25),
                        ],

                        // Service records have been moved into the unified History screen.
                      ],
                    ),
            ),
    );
  }

  void _showExportOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kCardColor,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Export Service Records',
                style: TextStyle(
                    color: kTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Export as JSON',
                  style: TextStyle(color: kTextColor)),
              trailing: const Icon(Icons.file_download, color: kPrimaryColor),
              onTap: () {
                Navigator.pop(ctx);
                _exportRecords('json', null);
              },
            ),
            ListTile(
              title: const Text('Export as CSV',
                  style: TextStyle(color: kTextColor)),
              trailing: const Icon(Icons.file_download, color: kPrimaryColor),
              onTap: () {
                Navigator.pop(ctx);
                _exportRecords('csv', null);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportRecords(String format, String? customDir) async {
    try {
      String? targetDir = customDir;

      if (targetDir == null) {
        targetDir = await FilePicker.platform.getDirectoryPath();
        if (targetDir == null) return;
      }

      String? path;
      if (format == 'json') {
        path = await _apiService.exportServiceRecordsAsJson(
            customDir: targetDir);
      } else {
        path = await _apiService.exportServiceRecordsAsCsv(
            customDir: targetDir);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Exported to:\n$path'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

}

class _AddServiceDialog extends StatefulWidget {
  const _AddServiceDialog();

  @override
  State<_AddServiceDialog> createState() => __AddServiceDialogState();
}

class __AddServiceDialogState extends State<_AddServiceDialog> {
  final _dateController = TextEditingController();
  final _odometerController = TextEditingController();
  final _costController = TextEditingController();
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _dateController.text = DateFormat('EEE, MMM d, yyyy').format(_selectedDate);
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: kPrimaryColor,
              onPrimary: Colors.white,
              surface: kCardColor,
              onSurface: kTextColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text =
            DateFormat('EEE, MMM d, yyyy').format(_selectedDate);
      });
    }
  }

  @override
  void dispose() {
    _dateController.dispose();
    _odometerController.dispose();
    _costController.dispose();
    super.dispose();
  }

  void _save() {
    try {
      final odometer = int.parse(_odometerController.text);
      final cost = double.parse(_costController.text);
      if (odometer < 0) throw const FormatException('Odometer cannot be negative');
      if (cost < 0) throw const FormatException('Cost cannot be negative');

      final record = ServiceRecord(
        date: _selectedDate,
        odometer: odometer,
        cost: cost,
      );
      Navigator.pop(context, record);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Invalid input: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: const BoxDecoration(
          color: kBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: kSubTextColor,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            const Text("Add Service Record",
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: kTextColor)),
            const SizedBox(height: 20),
            _buildDateField(),
            const SizedBox(height: 15),
            _buildInputField(
                _odometerController, "Odometer Reading (km)", Icons.speed),
            const SizedBox(height: 15),
            _buildInputField(_costController, "Cost", Icons.currency_rupee),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  elevation: 5,
                ),
                child: const Text("Save Record",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: _selectDate,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: kCardColor,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: kSubTextColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _dateController.text,
                style: const TextStyle(color: kTextColor, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField(
      TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: kTextColor),
      keyboardType:
          label.contains("Date") ? TextInputType.text : TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: kSubTextColor),
        prefixIcon: Icon(icon, color: kSubTextColor),
        filled: true,
        fillColor: kCardColor,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
    );
  }
}
