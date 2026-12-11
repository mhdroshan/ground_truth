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
  double _radiusValue = 2.0;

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
      showGtSnackBar(
        context,
        message: 'Geofence anchor set to: ${details.label ?? prediction.mainText}',
        duration: const Duration(seconds: 2),
      );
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
    final rawName = _tagNameController.text.trim();
    if (rawName.isEmpty) {
      showGtSnackBar(
        context,
        tone: GtSnackTone.danger,
        message: 'Please enter an event or tag name',
      );
      return;
    }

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
      message:
          'Tag "${createdEvent.tagName}" anchored at ${anchorPoint.label ?? 'selected location'} with ${_radiusValue.toStringAsFixed(1)} $_selectedUnit radius!',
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
      title: _tagNameController.text.isNotEmpty ? _tagNameController.text : 'New Event Tag',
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: palette.heroSurface,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.radar_rounded,
                          color: GtPrimitives.emerald400,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: const Text(
                              'Geofence Boundary Map',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    GtStatusChip(
                      label: _selectedLocation != null ? 'GOOGLE PLACE ANCHOR' : 'GPS ANCHOR',
                      foreground: Colors.white,
                      background: _selectedLocation != null
                          ? palette.accent.withValues(alpha: 0.35)
                          : GtPrimitives.emerald700.withValues(alpha: 0.45),
                      borderColor: Colors.white.withValues(alpha: 0.22),
                      fontSize: 9.5,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Anchored to: ${activeAnchor.label ?? 'Current Location'} (${activeAnchor.latitude.toStringAsFixed(4)}, ${activeAnchor.longitude.toStringAsFixed(4)})',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Stack(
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
                top: 10,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: palette.heroSurface.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(GtPrimitives.radiusPill),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.circle, size: 7, color: GtPrimitives.emerald400),
                      const SizedBox(width: 6),
                      Text(
                        'Radius: ${_radiusValue.toStringAsFixed(1)} $_selectedUnit (${GeofenceMath.formatDistance(radiusInMeters)})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: _selectedLocation != null ? palette.verifiedSoft : palette.surfaceSubtle,
              border: Border(
                bottom: BorderSide(color: palette.divider),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _selectedLocation != null ? Icons.check_circle_rounded : Icons.my_location_rounded,
                  size: 16,
                  color: _selectedLocation != null ? palette.verified : palette.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedLocation != null
                        ? 'Anchored to: ${_selectedLocation!.label} (${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)})'
                        : 'Default: Current GPS Location (${userLoc.label ?? 'Live Coordinates'})',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: _selectedLocation != null ? FontWeight.w700 : FontWeight.w500,
                      color: _selectedLocation != null ? palette.verified : palette.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_selectedLocation != null)
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () {
                      setState(() {
                        _selectedLocation = null;
                        _locationSearchController.clear();
                      });
                    },
                    child: const Text('Reset to GPS', style: TextStyle(fontSize: 11.5)),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    Widget buildStepRailForm() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // STEP 01: Event Location Anchor
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GtStepRailHeader(
                  stepNumber: '01',
                  title: 'Step 1: Event Location',
                  subtitle: 'Search any city, landmark, or venue. Tap radar map to re-anchor.',
                  trailing: GtStatusChip(
                    label: 'Places',
                    icon: Icons.map_outlined,
                    foreground: palette.accent,
                    background: palette.accentSoft,
                    borderColor: palette.accentBorder,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 14),
                Semantics(
                  label: 'Search event location',
                  child: TextField(
                    controller: _locationSearchController,
                    onChanged: _onLocationQueryChanged,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded, color: palette.textMuted, size: 20),
                      suffixIcon: _isSearchingPlaces
                          ? Semantics(
                              label: 'Searching locations',
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: palette.accent,
                                  ),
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
                      hintText: 'Search place (e.g. Times Square, Connaught Place)...',
                    ),
                  ),
                ),
                if (_placeSuggestions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    container: true,
                    liveRegion: true,
                    child: Text(
                      '${_placeSuggestions.length} location suggestions found',
                      style: GtTypography.telemetry(context, fontSize: 10.5),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      border: Border(
                        top: BorderSide(color: palette.divider),
                        bottom: BorderSide(color: palette.divider),
                      ),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _placeSuggestions.length,
                      separatorBuilder: (context, index) => Divider(height: 1, color: palette.divider),
                      itemBuilder: (context, index) {
                        final suggestion = _placeSuggestions[index];
                        return ListTile(
                          minTileHeight: 48,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          leading: Icon(Icons.location_on_rounded, size: 18, color: palette.accent),
                          title: Text(
                            suggestion.mainText,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          subtitle: suggestion.secondaryText.isNotEmpty
                              ? Text(
                                  suggestion.secondaryText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11, color: palette.textMuted),
                                )
                              : null,
                          onTap: () => _selectPlace(suggestion),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: palette.divider),

          // STEP 02: Tag Identity & Category
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GtStepRailHeader(
                  stepNumber: '02',
                  title: 'Tag & Event Identity',
                  subtitle: 'Define public hashtag, category classification, and reporting brief.',
                ),
                const SizedBox(height: 16),
                ExcludeSemantics(
                  child: Text('EVENT / TAG NAME', style: GtTypography.labelCaps(context)),
                ),
                const SizedBox(height: 6),
                Semantics(
                  label: 'Event or tag name',
                  child: TextField(
                    controller: _tagNameController,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: InputDecoration(
                      prefixText: '# ',
                      prefixStyle: TextStyle(
                        color: palette.accent,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                      hintText: 'e.g. FarmersProtest, FloodRescue, ClimateStrike',
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('EVENT CATEGORY', style: GtTypography.labelCaps(context)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: EventCategory.values.map((cat) {
                    final isSelected = cat == _selectedCategory;
                    return GtFilterChip(
                      label: cat.label,
                      selected: isSelected,
                      onTap: () => setState(() => _selectedCategory = cat),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                ExcludeSemantics(
                  child: Text('DESCRIPTION & CONTEXT', style: GtTypography.labelCaps(context)),
                ),
                const SizedBox(height: 6),
                Semantics(
                  label: 'Event description and context',
                  child: TextField(
                    controller: _descriptionController,
                    maxLines: 3,
                    style: TextStyle(color: palette.textPrimary, fontSize: 13.5),
                    decoration: const InputDecoration(
                      hintText:
                          'Describe what is happening on the ground and what eyewitnesses should report...',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.divider),

          // STEP 03: Geofence Perimeter & Scope
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GtStepRailHeader(
                  stepNumber: '03',
                  title: 'Geofence Radius',
                  subtitle: 'Calibrate verified ground verification envelope.',
                  trailing: Container(
                    padding: const EdgeInsets.all(3),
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
                ),
                const SizedBox(height: 16),
                Text('SELECT EVENT TYPE', style: GtTypography.labelCaps(context)),
                const SizedBox(height: 8),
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
                                final rangeLabel = _selectedUnit == 'km'
                                    ? '${scope.minKm.toInt()}-${scope.maxKm.toInt()} km'
                                    : '${scope.minMi.toInt()}-${scope.maxMi.toInt()} mi';
                                return Semantics(
                                  button: true,
                                  selected: isSelected,
                                  inMutuallyExclusiveGroup: true,
                                  label: '${scope.label}, $rangeLabel',
                                  excludeSemantics: true,
                                  child: InkWell(
                                    onTap: () => _onScopeChanged(scope),
                                    child: Container(
                                      constraints: const BoxConstraints(minHeight: 48),
                                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
                                            size: 19,
                                            color: isSelected ? palette.accent : palette.textSecondary,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            scope.label,
                                            style: TextStyle(
                                              color: isSelected ? palette.accent : palette.textPrimary,
                                              fontSize: 12,
                                              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            rangeLabel,
                                            style: TextStyle(
                                              color: isSelected ? palette.accent : palette.textMuted,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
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
                const SizedBox(height: 8),
                Text(
                  _selectedScope.description,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: palette.divider),
                      bottom: BorderSide(color: palette.divider),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ALLOWED POSTING RADIUS',
                                  style: GtTypography.labelCaps(context),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Only users inside this boundary can post & verify news',
                                  style: TextStyle(color: palette.textSecondary, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: palette.ink,
                              borderRadius: BorderRadius.circular(GtPrimitives.radiusSm),
                            ),
                            child: Text(
                              '${_radiusValue.toStringAsFixed(_radiusValue < 10 ? 1 : 0)} $_selectedUnit',
                              style: GtTypography.telemetry(
                                context,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: palette.onInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 5,
                          activeTrackColor: palette.ink,
                          inactiveTrackColor: palette.borderControl,
                          thumbColor: palette.ink,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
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
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Min: ${_minRadius.toStringAsFixed(1)} $_selectedUnit',
                              style: GtTypography.telemetry(context, fontSize: 10.5),
                            ),
                            Text(
                              'Scope: ${_selectedScope.label}',
                              style: TextStyle(
                                color: palette.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Max: ${_maxRadius.toStringAsFixed(0)} $_selectedUnit',
                              style: GtTypography.telemetry(context, fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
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
                    label: Text(
                      'Activate Tag "${_tagNameController.text.isNotEmpty ? (_tagNameController.text.startsWith('#') ? _tagNameController.text : '#${_tagNameController.text}') : '#NewTag'}"',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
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
          'Create Event Tag',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;
          if (isWide) {
            final mapHeight = (constraints.maxHeight - 160).clamp(240.0, 480.0);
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
                    child: buildStepRailForm(),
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
                buildStepRailForm(),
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
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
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
