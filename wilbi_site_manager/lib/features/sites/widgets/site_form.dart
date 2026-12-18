import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/models/site.dart';

class SiteForm extends StatefulWidget {
  final Site? site;

  const SiteForm({super.key, this.site});

  @override
  State<SiteForm> createState() => _SiteFormState();
}

class _SiteFormState extends State<SiteForm> {
  final formKey = GlobalKey<FormState>();

  late TextEditingController nameController;
  late TextEditingController latitudeController;
  late TextEditingController longitudeController;

  String selectedStatus = 'pending';

  bool get isEditing => widget.site != null;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(text: widget.site?.name ?? '');

    latitudeController = TextEditingController(
      text: widget.site?.latitude.toString() ?? '',
    );

    longitudeController = TextEditingController(
      text: widget.site?.longitude.toString() ?? '',
    );

    selectedStatus = widget.site?.status ?? 'pending';
  }

  @override
  void dispose() {
    nameController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    super.dispose();
  }

  void submitForm() {
    if (!formKey.currentState!.validate()) {
      return;
    }

    final site = Site(
      id: widget.site?.id ?? '',
      name: nameController.text.trim(),
      latitude: double.parse(latitudeController.text.trim()),
      longitude: double.parse(longitudeController.text.trim()),
      status: selectedStatus,
      installationRound: widget.site?.installationRound,
    );

    Navigator.pop(context, site);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isEditing ? 'Edit Site' : 'Add New Site',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 24),

              // Site Name
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Site Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a site name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Latitude
              TextFormField(
                controller: latitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final latitude = double.tryParse(value ?? '');

                  if (latitude == null || latitude.isInfinite) {
                    return 'Please enter a valid latitude value';
                  }
                  if (latitude < -90 || latitude > 90) {
                    return 'Latitude value must be between -90 and 90';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Longitude
              TextFormField(
                controller: longitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final longitude = double.tryParse(value ?? '');

                  if (longitude == null || longitude.isInfinite) {
                    return 'Please enter a valid longitude value';
                  }

                  if (longitude < -180 || longitude > 180) {
                    return 'Longitude value must be between -180 and 180';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Instalaltion Status
              Text(
                'Installation Status',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),

              RadioGroup<String>(
                groupValue: selectedStatus,
                onChanged: (value) {
                  setState(() {
                    selectedStatus = value!;
                  });
                },
                child: const Column(
                  children: [
                    RadioListTile<String>(
                      title: Text('Pending'),
                      value: 'pending',
                    ),
                    RadioListTile<String>(
                      title: Text('In Progress'),
                      value: 'in_progress',
                    ),
                    RadioListTile<String>(
                      title: Text('Completed'),
                      value: 'completed',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Submission
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: submitForm,
                    child: Text(isEditing ? 'Save Changes' : 'Create Site'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
