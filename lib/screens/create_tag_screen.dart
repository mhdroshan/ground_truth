import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/event_model.dart';
import '../providers/app_state.dart';
import '../providers/location_service.dart';
import '../services/google_places_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/geofence_math.dart';
import '../widgets/map/tactical_radar_map.dart';
import '../widgets/common/minimal_widgets.dart';
import 'event_detail_screen.dart';

class CreateTagScreen extends StatefulWidget {
  const CreateTagScreen({super.key});

  @override
  State<CreateTagScreen> createState() => _CreateTagScreenState();
}

class _CreateTagScreenState extends State<CreateTagScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tagNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationSearchController = TextEditingController();

  GeoPoint? _selectedLocation;
  List<PlacePrediction> _placeSuggestions = [];
  bool _isSearchingPlaces = false;
  Timer? _searchDebounce;

  EventCategory _selectedCategory = EventCategory.protest;
  EventScope _selectedScope = EventScope.cityWide;
  String _selectedUnit = 'km'; // 'km' or 'mi'
  double _radiusValue = 2.5;

  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _resetRadiusForScope();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tagNameController.dispose();
    _descriptionController.dispose();
    _locationSearchController.dispose();
    super.dispose();
  }

  void _onLocationQueryChanged(String query) {
    _searchDebounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _placeSuggestions = [];
        _isSearchingPlaces = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _isSearchingPlaces = true);
      final results = await GooglePlacesService.getAutocomplete(query);
      if (mounted) {
        setState(() {
          _placeSuggestions = results;
          _isSearchingPlaces = false;
        });
      }
    });
  }

  Future<void> _selectPlace(PlacePrediction prediction) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isSearchingPlaces = true;
      _placeSuggestions = [];
      _locationSearchController.text = prediction.mainText;
    });

    final details = await GooglePlacesService.getPlaceDetails(prediction.placeId);
    if (!mounted) return;

    if (details != null) {
      setState(() {
        _selectedLocation = details;
        _isSearchingPlaces = false;
      });
    } else {
      setState(() => _isSearchingPlaces = false);
      showGtSnackBar(
        context,
        tone: GtSnackTone.danger,
        message: 'Could not fetch coordinates for this location',
      );
    }
  }

  void _resetRadiusForScope() {
    if (_selectedUnit == 'km') {
      switch (_selectedScope) {
        case EventScope.cityWide:
          _radiusValue = 2.5;
          break;
        case EventScope.stateWide:
          _radiusValue = 50.0;
          break;
        case EventScope.nationWide:
          _radiusValue = 500.0;
          break;
      }
    } else {
      switch (_selectedScope) {
        case EventScope.cityWide:
          _radiusValue = 1.5;
          break;
        case EventScope.stateWide:
          _radiusValue = 30.0;
          break;
        case EventScope.nationWide:
          _radiusValue = 300.0;
          break;
      }
    }
  }

  double get _minRadius =>
      _selectedUnit == 'km' ? _selectedScope.minKm : _selectedScope.minMi;

  double get _maxRadius =>
      _selectedUnit == 'km' ? _selectedScope.maxKm : _selectedScope.maxMi;

  void _onScopeChanged(EventScope scope) {
    setState(() {
      _selectedScope = scope;
      _resetRadiusForScope();
    });
  }

  void _onUnitChanged(String unit) {
    if (_selectedUnit == unit) return;
    setState(() {
      if (unit == 'mi') {
        _radiusValue =
            (_radiusValue * 0.621371).clamp(_selectedScope.minMi, _selectedScope.maxMi);
      } else {
        _radiusValue =
            (_radiusValue * 1.60934).clamp(_selectedScope.minKm, _selectedScope.maxKm);
      }
      _selectedUnit = unit;
    });
  }

  void _submitTag() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final rawName = _tagNameController.text.trim();
    setState(() => _isCreating = true);

    final appState = context.read<AppState>();
    final locationService = context.read<LocationService>();
    final anchorPoint = _selectedLocation ?? locationService.currentLocation;

    final labelParts = (anchorPoint.label ?? '')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final tagCity = labelParts.isNotEmpty ? labelParts.first : 'Metro District';
    final tagCountry = labelParts.length > 1 ? labelParts.last : '';

    final createdEvent = appState.createTag(
      title: rawName,
      description: _descriptionController.text.trim(),
      category: _selectedCategory,
      scope: _selectedScope,
      radiusValue: _radiusValue,
      radiusUnit: _selectedUnit,
      center: anchorPoint,
      city: tagCity,
      country: tagCountry,
      riskLevel: _selectedCategory == EventCategory.naturalDisaster ||
              _selectedCategory == EventCategory.fire
          ? RiskLevel.critical
          : RiskLevel.high,
    );

    setState(() => _isCreating = false);

    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EventDetailScreen(eventId: createdEvent.id),
      ),
    );

    showGtSnackBar(
      context,
      tone: GtSnackTone.verified,
      message: 'Tag "${createdEvent.tagName}" created',
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final locationService = context.watch<LocationService>();
    final userLoc = locationService.currentLocation;
    final activeAnchor = _selectedLocation ?? userLoc;

    final double radiusInMeters =
        _selectedUnit == 'mi' ? _radiusValue * 1609.344 : _radiusValue * 1000.0;

    final previewEvent = EventModel(
      id: 'tag_geo_preview',
      title: _tagNameController.text.isNotEmpty ? _tagNameController.text : 'New Tag',
      description: '',
      category: _selectedCategory,
      scope: _selectedScope,
      riskLevel: RiskLevel.high,
      status: EventStatus.active,
      city: activeAnchor.label ?? 'Selected Location',
      country: 'Live',
      center: activeAnchor,
      radiusMeters: radiusInMeters,
      radiusUnit: _selectedUnit,
      bannerImageUrl: '',
      startTime: DateTime.now(),
      activeContributors: 1,
      totalPosts: 0,
      totalVideos: 0,
    );

    Widget buildRadarPane({required double mapHeight}) {
      final anchorLabel = _selectedLocation != null
          ? (_selectedLocation!.label ?? 'Pinned Location')
          : (userLoc.label ?? 'Current GPS');

      return Stack(
        children: [
          TacticalRadarMap(
            event: previewEvent,
            userLocation: userLoc,
            customCenter: activeAnchor,
            height: mapHeight,
            isInteractive: true,
            onLocationSelected: (newPoint) {
              setState(() {
                _selectedLocation = newPoint;
                _locationSearchController.text =
                    '${newPoint.latitude.toStringAsFixed(4)}, ${newPoint.longitude.toStringAsFixed(4)}';
              });
            },
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: palette.heroSurface.withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _selectedLocation != null
                              ? Icons.location_on_rounded
                              : Icons.my_location_rounded,
                          size: 13,
                          color: GtPrimitives.emerald400,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            anchorLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (_selectedLocation != null) ...[
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedLocation = null;
                                _locationSearchController.clear();
                              });
                            },
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: palette.heroSurface.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: Text(
                    GeofenceMath.formatDistance(radiusInMeters),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    Widget buildForm() {
      final formattedTag = _tagNameController.text.trim().isNotEmpty
          ? (_tagNameController.text.trim().startsWith('#')
              ? _tagNameController.text.trim()
              : '#${_tagNameController.text.trim()}')
          : '#NewTag';

      return Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Location
              Text('LOCATION', style: GtTypography.labelCaps(context)),
              const SizedBox(height: 8),
              Semantics(
                label: 'Search event location',
                child: TextField(
                  controller: _locationSearchController,
                  onChanged: _onLocationQueryChanged,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, color: palette.textMuted, size: 20),
                    suffixIcon: _isSearchingPlaces
                        ? Padding(
                            padding: const EdgeInsets.all(12),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.accent,
                              ),
                            ),
                          )
                        : (_locationSearchController.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear location',
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _locationSearchController.clear();
                                  setState(() {
                                    _selectedLocation = null;
                                    _placeSuggestions = [];
                                  });
                                },
                              )
                            : null),
                    hintText: 'Search place or tap map',
                  ),
                ),
              ),
              if (_placeSuggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                    border: Border.all(color: palette.divider),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _placeSuggestions.length,
                    separatorBuilder: (context, index) => Divider(height: 1, color: palette.divider),
                    itemBuilder: (context, index) {
                      final suggestion = _placeSuggestions[index];
                      return ListTile(
                        minTileHeight: 48,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                        leading: Icon(Icons.location_on_rounded, size: 18, color: palette.accent),
                        title: Text(
                          suggestion.mainText,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                        subtitle: suggestion.secondaryText.isNotEmpty
                            ? Text(
                                suggestion.secondaryText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11.5, color: palette.textMuted),
                              )
                            : null,
                        onTap: () => _selectPlace(suggestion),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // 2. Tag Name & Category
              Text('TAG NAME', style: GtTypography.labelCaps(context)),
              const SizedBox(height: 8),
              Semantics(
                label: 'Event or tag name',
                child: TextFormField(
                  controller: _tagNameController,
                  onChanged: (_) => setState(() {}),
                  validator: (val) =>
                      (val == null || val.trim().isEmpty) ? 'Enter a tag name' : null,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    prefixText: '# ',
                    prefixStyle: TextStyle(
                      color: palette.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                    hintText: 'e.g. ClimateStrike, FloodAlert',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: EventCategory.values.map((cat) {
                  return GtFilterChip(
                    label: cat.label,
                    selected: cat == _selectedCategory,
                    onTap: () => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Semantics(
                label: 'Event context',
                child: TextField(
                  controller: _descriptionController,
                  maxLines: 2,
                  style: TextStyle(color: palette.textPrimary, fontSize: 13.5),
                  decoration: const InputDecoration(
                    hintText: 'Brief context (optional)',
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 3. Geofence Scope & Radius
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('GEOFENCE', style: GtTypography.labelCaps(context)),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: palette.surfaceSubtle,
                      borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                      border: Border.all(color: palette.borderControl),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildUnitOption(context, 'km'),
                        _buildUnitOption(context, 'mi'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: palette.borderControl),
                  borderRadius: BorderRadius.circular(GtPrimitives.radiusMd),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < EventScope.values.length; i++) ...[
                        if (i > 0) Container(width: 1, color: palette.divider),
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final scope = EventScope.values[i];
                              final isSelected = scope == _selectedScope;
                              return Semantics(
                                button: true,
                                selected: isSelected,
                                inMutuallyExclusiveGroup: true,
                                label: scope.label,
                                excludeSemantics: true,
                                child: InkWell(
                                  onTap: () => _onScopeChanged(scope),
                                  child: Container(
                                    constraints: const BoxConstraints(minHeight: 48),
                                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                    color: isSelected ? palette.accentSoft : Colors.transparent,
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          scope == EventScope.cityWide
                                              ? Icons.location_city_rounded
                                              : (scope == EventScope.stateWide
                                                  ? Icons.map_outlined
                                                  : Icons.public_rounded),
                                          size: 18,
                                          color: isSelected ? palette.accent : palette.textSecondary,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          scope.label,
                                          style: TextStyle(
                                            color: isSelected ? palette.accent : palette.textPrimary,
                                            fontSize: 12,
                                            fontWeight:
                                                isSelected ? FontWeight.w800 : FontWeight.w600,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Radius',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: palette.ink,
                      borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                    ),
                    child: Text(
                      '${_radiusValue.toStringAsFixed(_radiusValue < 10 ? 1 : 0)} $_selectedUnit',
                      style: GtTypography.telemetry(
                        context,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: palette.onInk,
                      ),
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: palette.ink,
                  inactiveTrackColor: palette.borderControl,
                  thumbColor: palette.ink,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                  overlayColor: palette.ink.withValues(alpha: 0.14),
                ),
                child: Semantics(
                  label: 'Geofence radius in $_selectedUnit',
                  child: Slider(
                    value: _radiusValue.clamp(_minRadius, _maxRadius),
                    min: _minRadius,
                    max: _maxRadius,
                    semanticFormatterCallback: (val) =>
                        '${val.toStringAsFixed(val < 10 ? 1 : 0)} $_selectedUnit',
                    onChanged: (val) => setState(() => _radiusValue = val),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 4. Primary Action
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: double.infinity, minHeight: 50),
                child: ElevatedButton.icon(
                  onPressed: _isCreating ? null : _submitTag,
                  icon: _isCreating
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.onInk,
                          ),
                        )
                      : const Icon(Icons.add_location_alt_outlined, size: 19),
                  label: Text('Create $formattedTag'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.heroSurface,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Create Tag',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;
          if (isWide) {
            final mapHeight = (constraints.maxHeight - 80).clamp(260.0, 520.0);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    child: buildRadarPane(mapHeight: mapHeight),
                  ),
                ),
                Container(width: 1, color: palette.divider),
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    child: buildForm(),
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                buildRadarPane(mapHeight: 220),
                buildForm(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildUnitOption(BuildContext context, String unit) {
    final palette = context.gt;
    final isSelected = _selectedUnit == unit;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: unit == 'km' ? 'Kilometers' : 'Miles',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _onUnitChanged(unit),
        borderRadius: BorderRadius.circular(6),
        child: Container(
          constraints: const BoxConstraints(minWidth: 40, minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            unit.toUpperCase(),
            style: TextStyle(
              color: isSelected ? palette.textPrimary : palette.textSecondary,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
