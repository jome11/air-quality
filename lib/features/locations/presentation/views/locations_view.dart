import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants.dart';
import '../../../../core/providers.dart';
import '../../../../models/air_quality_models.dart';
import '../viewmodels/locations_viewmodel.dart';

class LocationsView extends ConsumerStatefulWidget {
  const LocationsView({super.key});

  @override
  ConsumerState<LocationsView> createState() => _LocationsViewState();
}

class _LocationsViewState extends ConsumerState<LocationsView> {
  final TextEditingController _searchController = TextEditingController();
  bool _searchWorldwide = false;
  final MapController _mapController = MapController();
  LatLng _mapCenter = const LatLng(9.018, 38.725);
  double _mapZoom = 12.0;

  void _showAdminDialog(BuildContext context) {
    final currentKey = ref.read(adminKeyProvider) ?? '';
    final controller = TextEditingController(text: currentKey);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Admin Authentication'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter the admin key to enable editing and deleting seed locations (kept in memory only).'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'Admin Key', border: OutlineInputBorder()),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(adminKeyProvider.notifier).setKey(null);
              Navigator.pop(ctx);
            },
            child: const Text('Clear Key'),
          ),
          ElevatedButton(
            onPressed: () {
              ref.read(adminKeyProvider.notifier).setKey(controller.text);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Admin key set in memory.')));
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAddDialog(BuildContext context, {LatLng? initialLatLng}) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final latCtrl = TextEditingController(text: initialLatLng != null ? '${initialLatLng.latitude}' : '9.018');
    final lngCtrl = TextEditingController(text: initialLatLng != null ? '${initialLatLng.longitude}' : '38.725');
    final honeypotCtrl = TextEditingController();
    String type = 'Residential';
    String? formError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Add location (Public)'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Locations you add are saved in this browser only until the server is connected.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  if (formError != null) ...[
                    Text(formError!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                    const SizedBox(height: 8),
                  ],
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name (2-60 chars)')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: [
                      'Residential',
                      'Market / commercial',
                      'Industrial',
                      'Roadside / traffic',
                      'Campus / institutional',
                      'Park / green',
                      'Other'
                    ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (val) {
                      if (val != null) setStateDialog(() => type = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description (optional)')),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(labelText: 'Surrounding notes (traffic, sources, green cover, max 500 chars)'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: latCtrl, decoration: const InputDecoration(labelText: 'Latitude (-90 to 90)'))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: lngCtrl, decoration: const InputDecoration(labelText: 'Longitude (-180 to 180)'))),
                    ],
                  ),
                  // Hidden honeypot field
                  Offstage(
                    child: TextField(controller: honeypotCtrl, decoration: const InputDecoration(labelText: 'Website')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final lat = double.tryParse(latCtrl.text) ?? 9.0;
                final lng = double.tryParse(lngCtrl.text) ?? 38.7;

                final errorMsg = await ref.read(locationsViewModelProvider.notifier).addLocationPublic(
                      name: nameCtrl.text,
                      type: type,
                      description: descCtrl.text,
                      notes: notesCtrl.text,
                      lat: lat,
                      lng: lng,
                      honeypot: honeypotCtrl.text,
                    );

                if (errorMsg == null) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location added successfully.')));
                } else {
                  setStateDialog(() => formError = errorMsg);
                }
              },
              child: const Text('Add location'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLocationDetail(BuildContext context, LocationModel loc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(loc.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Type: ${loc.type}'),
            const SizedBox(height: 4),
            Text('Description: ${loc.description}'),
            const SizedBox(height: 4),
            Text('Surrounding notes: ${loc.notes}'),
            const SizedBox(height: 4),
            Text('Coordinates: ${loc.lat}, ${loc.lng}'),
            const SizedBox(height: 4),
            Text('Status: ${loc.online ? "Online" : "Offline"}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/analysis?location_ids=${loc.id}');
            },
            child: const Text('Run AI Analysis'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/');
            },
            child: const Text('View Dashboard'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(locationsViewModelProvider);
    final adminKey = ref.watch(adminKeyProvider);
    final isAdminSet = adminKey != null && adminKey.isNotEmpty;

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Title, Add Location button (public), Admin login
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Air quality: Locations manager',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _showAddDialog(context),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Add location'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showAdminDialog(context),
                      icon: Icon(isAdminSet ? Icons.lock_open : Icons.lock_outline, size: 16),
                      label: Text(isAdminSet ? 'Admin Active' : 'Admin Login'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Place Search Section (Nominatim)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: const InputDecoration(
                              hintText: 'Search place (e.g. Merkato, Addis Ababa)',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onSubmitted: (val) {
                              ref.read(locationsViewModelProvider.notifier).searchPlaces(val, searchWorldwide: _searchWorldwide);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: state.isSearching
                              ? null
                              : () {
                                  ref.read(locationsViewModelProvider.notifier).searchPlaces(_searchController.text, searchWorldwide: _searchWorldwide);
                                },
                          child: state.isSearching
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Search'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Checkbox(
                          value: _searchWorldwide,
                          onChanged: (val) {
                            if (val != null) setState(() => _searchWorldwide = val);
                          },
                        ),
                        const Text('Search worldwide (default: biased to Ethiopia)'),
                        const Spacer(),
                        const Text('Search by OpenStreetMap Nominatim', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                    if (state.searchError != null) ...[
                      const SizedBox(height: 8),
                      Text(state.searchError!, style: TextStyle(color: state.searchError!.contains('No places') ? Colors.grey : Colors.red, fontSize: 13)),
                    ],
                    if (state.searchResults.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Search results (tap to select):', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 120,
                        child: ListView.builder(
                          itemCount: state.searchResults.length,
                          itemBuilder: (context, index) {
                            final place = state.searchResults[index];
                            return ListTile(
                              dense: true,
                              title: Text(place.displayName, style: const TextStyle(fontSize: 13)),
                              onTap: () {
                                setState(() {
                                  _mapCenter = LatLng(place.lat, place.lng);
                                  _mapZoom = 15.0;
                                });
                                _mapController.move(_mapCenter, _mapZoom);
                                _showAddDialog(
                                  context,
                                  initialLatLng: LatLng(place.lat, place.lng),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Map and list layout
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // OpenStreetMap view
                  Expanded(
                    flex: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: _mapCenter,
                          initialZoom: _mapZoom,
                          onTap: (tapPos, latLng) {
                            _showAddDialog(context, initialLatLng: latLng);
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: AppConstants.osmTileUrl,
                            userAgentPackageName: 'com.example.air_quality_monitor',
                          ),
                          MarkerLayer(
                            markers: state.locations.map((loc) {
                              return Marker(
                                point: LatLng(loc.lat, loc.lng),
                                width: 40,
                                height: 40,
                                child: GestureDetector(
                                  onTap: () => _showLocationDetail(context, loc),
                                  child: const Icon(Icons.location_pin, color: Colors.red, size: 36),
                                ),
                              );
                            }).toList(),
                          ),
                          RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution(AppConstants.osmAttribution),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),

                  // Locations List
                  Expanded(
                    flex: 2,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Monitored locations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            Expanded(
                              child: state.isLoading
                                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                                  : ListView.builder(
                                      itemCount: state.locations.length,
                                      itemBuilder: (context, index) {
                                        final loc = state.locations[index];
                                        final isSeed = loc.id == 'merkato' || loc.id == 'aastu';
                                        final canEditDelete = !isSeed || isAdminSet;

                                        return ListTile(
                                          title: Text(loc.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                          subtitle: Text('${loc.type} · Lat: ${loc.lat}, Lng: ${loc.lng}'),
                                          trailing: canEditDelete
                                              ? IconButton(
                                                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                                  onPressed: () async {
                                                    final confirm = await showDialog<bool>(
                                                      context: context,
                                                      builder: (ctx) => AlertDialog(
                                                        title: const Text('Confirm Delete'),
                                                        content: Text('Delete location "${loc.name}"?'),
                                                        actions: [
                                                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                                          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                                                        ],
                                                      ),
                                                    );
                                                    if (confirm == true) {
                                                      await ref.read(locationsViewModelProvider.notifier).deleteLocation(loc.id);
                                                    }
                                                  },
                                                )
                                              : null,
                                          onTap: () => _showLocationDetail(context, loc),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
