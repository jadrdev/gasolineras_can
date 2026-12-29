import '../../recarga/charging_point.dart';
import '../../recarga/charging_detail_page.dart';
import 'dart:math' show min;
import 'package:gasolineras_can/core/format.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config.dart';
import '../../../core/directions_service.dart';
import '../../../core/enlaces.dart';
import '../../../core/location.dart';
import '../../../l10n/l10n.dart';
import '../../auth/user_profile_repository.dart';
import '../../favoritos/data.dart';
import '../../favoritos/presentacion.dart';
import '../BLoC/gas_station_bloc.dart';
import '../data/gas_station_repository.dart';
import '../data/precio_mas_bajo.dart';
import '../data/station_search.dart';
import 'widgets/station_price_summary.dart';
import '../fuel_colors.dart';
import '../models/gas_station.dart';
import 'details/gas_station_details.dart';
import 'map/gas_station_map_page.dart';
import 'station_search_field.dart';
import '../../recarga/charging_list_view.dart';
import '../../../core/widgets/margen_lateral.dart';

enum SortBy { precio, distancia }

class GasStationListPage extends StatefulWidget {
  final GasStationRepository? stationRepository;
  final FavoriteRepository? favoriteRepository;
  final Future<Position> Function()? locate;
  final Future<UserProfile?> Function()? loadProfile;
  const GasStationListPage({
    super.key,
    this.stationRepository,
    this.favoriteRepository,
    this.locate,
    this.loadProfile,
  });
  @override
  State<GasStationListPage> createState() => _GasStationListPageState();
}

class _GasStationListPageState extends State<GasStationListPage> {
  late final GasStationBloc _bloc;
  late final _favorites = widget.favoriteRepository ?? FavoriteRepository();
  final _search = TextEditingController();
  StreamSubscription<void>? _profileSubscription;
  StreamSubscription<void>? _enlaceSubscription;
  SortBy _sort = SortBy.precio;
  FuelType _fuel = FuelType.g95;
  // «⚡ Eléctrico»: la lista pasa a ser de puntos de recarga.
  bool _electric = false;

  /// Los puntos de recarga llevan su propio orden: lo normal es buscar el
  /// que está al lado, así que empiezan por distancia y no por precio.
  SortBy _evSort = SortBy.distancia;

  /// Orden de los puntos de recarga; sin ubicación solo puede ser por precio.
  SortBy get _evSortReal => _position == null ? SortBy.precio : _evSort;

  /// Pantalla ancha (iPhone Duo abierto): lista a la izquierda y la ficha
  /// de lo que se toque a la derecha, en vez de abrirla encima.
  bool _dosPaneles = false;
  GasStation? _seleccionada;
  ChargingPoint? _puntoSeleccionado;
  final _chargingKey = GlobalKey<ChargingListViewState>();
  double _tankLiters = 50;
  Position? _position;
  String _zone = 'nearby';
  String _query = '';
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _bloc = GasStationBloc(widget.stationRepository ?? GasStationRepository());
    _profileSubscription = UserProfileRepository.changes.listen(
      (_) => _loadPreferences(),
    );
    _enlaceSubscription = Enlaces.electricos.listen((_) {
      Enlaces.consumirElectricos();
      _abrirElectricos();
    });
    _loadPreferences();
    // Browsing/search does not wait for GPS permission or a location fix.
    _bloc.add(LoadStations());
    _locate();
  }

  Future<void> _locate({
    bool forceRefresh = false,
    bool requestPermission = false,
  }) async {
    if (_locating) return;
    setState(() => _locating = true);
    Position? position;
    try {
      if (widget.locate == null && !requestPermission) {
        final permission = await Geolocator.checkPermission();
        if (permission != LocationPermission.always &&
            permission != LocationPermission.whileInUse) {
          if (mounted) setState(() => _locating = false);
          return;
        }
      }
      position =
          await (widget.locate?.call() ??
              determinePosition(forceRefresh: forceRefresh));
    } catch (_) {
      /* Manual search remains available. */
    }
    if (!mounted) return;
    setState(() {
      _position = position;
      _locating = false;
      final state = _bloc.state;
      if (position != null && state is GasStationLoaded) {
        for (final station in state.stations) {
          station.calcularDistancia(position.latitude, position.longitude);
        }
      }
    });
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final fuel = prefs.getString('fuelType');
    UserProfile? profile;
    try {
      profile =
          await (widget.loadProfile?.call() ??
              UserProfileRepository().getProfile());
    } catch (_) {
      /* Use local settings. */
    }
    if (!mounted) return;
    setState(() {
      _sort = SortBy.values.firstWhere(
        (v) => v.name == prefs.getString('sortBy'),
        orElse: () => SortBy.precio,
      );
      _evSort = SortBy.values.firstWhere(
        (v) => v.name == prefs.getString('evSortBy'),
        orElse: () => SortBy.distancia,
      );
      _electric = fuel == 'electric';
      _fuel =
          profile?.preferredFuel ??
          FuelType.values.firstWhere(
            (v) => v.name == fuel,
            orElse: () => FuelType.g95,
          );
      _tankLiters = profile?.tankLiters ?? prefs.getDouble('tankLiters') ?? 50;
    });
    // Arranque en frío desde gasocan://app/electricos.
    if (Enlaces.consumirElectricos()) _abrirElectricos();
  }

  /// Botón ⚡/⛽ de arriba: pasa de gasolineras a puntos de carga y vuelta
  /// (al volver, con el combustible que tenía elegido).
  /// El título de arriba ya dice dónde está, sin más avisos.
  void _alternarElectrico() {
    setState(() {
      _electric = !_electric;
      if (_electric && _zone.startsWith('municipio:')) _zone = 'all';
    });
    _savePreferences();
  }

  void _abrirElectricos() {
    if (!mounted || _electric) return;
    setState(() {
      _electric = true;
      if (_zone.startsWith('municipio:')) _zone = 'all';
    });
    _savePreferences();
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fuelType', _electric ? 'electric' : _fuel.name);
    await prefs.setString('sortBy', _sort.name);
    await prefs.setString('evSortBy', _evSort.name);
  }

  Future<void> _refresh() async {
    unawaited(_locate(forceRefresh: true));
    if (_electric) {
      await _chargingKey.currentState?.refresh();
      return;
    }
    // Subscribe before dispatching and keep the refresh indicator until completion.
    final done = _bloc.stream.firstWhere(
      (s) => s is GasStationLoaded || s is GasStationError,
    );
    _bloc.add(
      LoadStations(
        lat: _position?.latitude,
        lng: _position?.longitude,
        forceRefresh: true,
      ),
    );
    await done;
  }

  List<GasStation> _visibleStations(List<GasStation> stations) {
    for (final station in stations) {
      if (_position != null) {
        station.calcularDistancia(_position!.latitude, _position!.longitude);
      }
    }
    final filtered = stations.where((s) {
      if (!matchesStation(s, _query)) return false;
      if (_zone.startsWith('municipio:')) {
        return s.municipio == _zone.substring(10);
      }
      // Typing searches every island; the 16 km radius must not hide matches.
      if (_zone == 'nearby' && _query.trim().isEmpty && _position != null) {
        return (s.distancia ?? double.infinity) <= 16;
      }
      return true;
    }).toList();
    filtered.sort((a, b) {
      final comparison = _sort == SortBy.precio
          ? (a.priceFor(_fuel) ?? double.infinity).compareTo(
              b.priceFor(_fuel) ?? double.infinity,
            )
          : (a.distancia ?? double.infinity).compareTo(
              b.distancia ?? double.infinity,
            );
      if (comparison != 0) return comparison;
      final distance = (a.distancia ?? double.infinity).compareTo(
        b.distancia ?? double.infinity,
      );
      return distance != 0 ? distance : a.nombre.compareTo(b.nombre);
    });
    return filtered;
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    _enlaceSubscription?.cancel();
    _search.dispose();
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _dosPaneles = constraints.maxWidth >= 840;
      final lista = _lista(context);
      if (!_dosPaneles) return MargenLateral(child: lista);
      return Row(
        children: [
          SizedBox(width: min(440, constraints.maxWidth * 0.45), child: lista),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: _detalle(context)),
        ],
      );
    },
  );

  /// Panel derecho en pantalla ancha: la ficha elegida o un aviso.
  Widget _detalle(BuildContext context) {
    final l10n = context.l10n;
    if (_electric) {
      final point = _puntoSeleccionado;
      if (point != null) {
        return ChargingDetailPage(key: ValueKey(point.id), point: point);
      }
      return _eligeUna(Icons.ev_station_outlined, l10n.evPickOne);
    }
    final station = _seleccionada;
    if (station != null) {
      return GasStationDetailPage(
        key: ValueKey(station.id),
        station: station,
        favoriteRepository: _favorites,
        directionsRepository: DirectionsService(AppConfig.googleMapsApiKey),
        preferredFuel: _fuel,
        tankLiters: _tankLiters,
      );
    }
    return _eligeUna(Icons.local_gas_station_outlined, l10n.stationPickOne);
  }

  Widget _eligeUna(IconData icon, String text) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(height: 12),
              Text(
                text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lista(
    BuildContext context,
  ) => BlocBuilder<GasStationBloc, GasStationState>(
    bloc: _bloc,
    builder: (context, state) {
      final stations = state is GasStationLoaded
          ? state.stations
          : <GasStation>[];
      final filtered = _visibleStations(stations);
      final masBaratas = idsPrecioMasBajo(filtered, _fuel);
      final municipalities =
          _electric
                ? <String>[]
                : stations
                      .map((s) => s.municipio)
                      .where((s) => s.isNotEmpty)
                      .toSet()
                      .toList()
            ..sort(
              (a, b) =>
                  normalizeStationText(a).compareTo(normalizeStationText(b)),
            );
      final l10n = context.l10n;
      return Scaffold(
        appBar: AppBar(
          title: Text(_electric ? l10n.evListTitle : l10n.stationListTitle),
          actions: [
            IconButton(
              tooltip: _electric
                  ? l10n.evSwitchToFuel
                  : l10n.evSwitchToElectric,
              onPressed: _alternarElectrico,
              icon: Icon(
                _electric ? Icons.local_gas_station : Icons.ev_station,
              ),
            ),
            if (_position == null)
              IconButton(
                tooltip: l10n.stationUseMyLocation,
                onPressed: _locating
                    ? null
                    : () =>
                          _locate(forceRefresh: true, requestPermission: true),
                icon: const Icon(Icons.my_location),
              ),
            IconButton(
              tooltip: l10n.stationRefreshPrices,
              onPressed: state is GasStationLoading ? null : _refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: StationSearchField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value:
                            _zone.startsWith('municipio:') &&
                                !municipalities.contains(_zone.substring(10))
                            ? null
                            : _zone,
                        hint: Text(_zone.replaceFirst('municipio:', '')),
                        selectedItemBuilder: (_) => [
                          _zoneLabel(
                            _position == null || _query.trim().isNotEmpty
                                ? l10n.stationZoneAll
                                : l10n.stationZoneNearby,
                          ),
                          _zoneLabel(l10n.stationZoneAll),
                          ...municipalities.map(_zoneLabel),
                        ],
                        items: [
                          DropdownMenuItem(
                            value: 'nearby',
                            child: Text(l10n.stationZoneNearby),
                          ),
                          DropdownMenuItem(
                            value: 'all',
                            child: Text(l10n.stationZoneAll),
                          ),
                          ...municipalities.map(
                            (m) => DropdownMenuItem(
                              value: 'municipio:$m',
                              child: Text(m, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _zone = value);
                          if (value == 'nearby') {
                            _locate(
                              forceRefresh: true,
                              requestPermission: true,
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Tipo de gasolina. Eléctrico va en el botón de arriba.
                  if (!_electric)
                    PopupMenuButton<String>(
                      tooltip: l10n.stationFuelTooltip(_fuel.label(l10n)),
                      initialValue: _fuel.name,
                      itemBuilder: (_) => [
                        ...FuelType.values.map(
                          (fuel) => PopupMenuItem(
                            value: fuel.name,
                            child: Text(fuel.label(l10n)),
                          ),
                        ),
                      ],
                      onSelected: (value) {
                        setState(() => _fuel = FuelType.values.byName(value));
                        _savePreferences();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _fuel.shortLabel,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const Icon(Icons.arrow_drop_down),
                          ],
                        ),
                      ),
                    ),
                  PopupMenuButton<SortBy>(
                    tooltip: l10n.stationSortTooltip,
                    initialValue: _electric ? _evSortReal : _sort,
                    icon: const Icon(Icons.sort),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: SortBy.precio,
                        child: Text(l10n.stationSortByPrice),
                      ),
                      PopupMenuItem(
                        value: SortBy.distancia,
                        enabled: _position != null,
                        child: Text(l10n.stationSortByDistance),
                      ),
                    ],
                    onSelected: (sort) {
                      setState(() => _electric ? _evSort = sort : _sort = sort);
                      _savePreferences();
                    },
                  ),
                ],
              ),
            ),
            if (_zone == 'nearby' && _query.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.stationTextSearchAllIslands,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            if (_electric)
              Expanded(
                child: ChargingListView(
                  key: _chargingKey,
                  position: _position,
                  query: _query,
                  nearby:
                      _zone == 'nearby' &&
                      _query.trim().isEmpty &&
                      _position != null,
                  sortByPrice: _evSortReal == SortBy.precio,
                  onSelect: _dosPaneles
                      ? (point) => setState(() => _puntoSeleccionado = point)
                      : null,
                  selected: _dosPaneles ? _puntoSeleccionado : null,
                ),
              ),
            if (!_electric && state is GasStationLoaded && state.offline)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  l10n.stationOfflineNotice(_date(l10n, state.fetchedAt)),
                ),
              ),
            if (!_electric && state is GasStationLoaded)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      _sort == SortBy.precio
                          ? l10n.stationCountByPrice(filtered.length)
                          : l10n.stationCountByDistance(filtered.length),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text(l10n.stationViewList),
                          icon: MediaQuery.textScalerOf(context).scale(14) > 18
                              ? null
                              : const Icon(Icons.view_list_outlined),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(l10n.stationViewMap),
                          icon: MediaQuery.textScalerOf(context).scale(14) > 18
                              ? null
                              : const Icon(Icons.map_outlined),
                        ),
                      ],
                      selected: const {false},
                      onSelectionChanged: filtered.isEmpty
                          ? null
                          : (selection) {
                              if (!selection.first) return;
                              FocusScope.of(context).unfocus();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                    name: rutaATodoElAncho,
                                  ),
                                  builder: (_) => GasStationMapPage(
                                    stations: filtered,
                                    preferredFuel: _fuel,
                                    tankLiters: _tankLiters,
                                  ),
                                ),
                              );
                            },
                    ),
                  ],
                ),
              ),
            if (!_electric)
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: state is GasStationLoaded
                      ? ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: filtered.isEmpty ? 1 : filtered.length,
                          itemBuilder: (context, index) => filtered.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.search_off, size: 40),
                                      Text(l10n.stationNoResults),
                                      Text(l10n.stationNoResultsHint),
                                      TextButton(
                                        onPressed: () => setState(() {
                                          _zone = 'all';
                                          _query = '';
                                          _search.clear();
                                        }),
                                        child: Text(l10n.stationClearSearchAll),
                                      ),
                                    ],
                                  ),
                                )
                              : _stationCard(
                                  filtered[index],
                                  masBarata: masBaratas.contains(
                                    filtered[index].id,
                                  ),
                                ),
                        )
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 40),
                            if (state is GasStationError) ...[
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  state.message,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Center(
                                child: FilledButton(
                                  onPressed: _refresh,
                                  child: Text(l10n.stationRetry),
                                ),
                              ),
                            ] else
                              const Center(child: CircularProgressIndicator()),
                          ],
                        ),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _zoneLabel(String label) => Align(
    alignment: Alignment.centerLeft,
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
  );

  /// Fecha y hora con el formato del idioma: «10/11/2026 14:14» en español,
  /// «10.11.2026 14:14» en alemán. En inglés se usa el formato británico
  /// (día/mes) y no el de Estados Unidos.
  static String _date(AppLocalizations l10n, DateTime? date) {
    if (date == null) return l10n.stationUnknownDate;
    final locale = l10n.localeName == 'en' ? 'en_GB' : l10n.localeName;
    return DateFormat.yMd(locale).add_Hm().format(date);
  }

  Widget _etiquetaMasBarata() {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, size: 16, color: colors.onPrimary),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                context.l10n.stationLowestPrice,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _distancia(double km) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final texto = decimal(km, 1);
    return Semantics(
      label: l10n.stationStraightLineKm(texto),
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '$texto km',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            l10n.stationStraightLineCaption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stationCard(GasStation station, {required bool masBarata}) {
    final l10n = context.l10n;
    final price = station.priceFor(_fuel);
    final stale =
        station.lastUpdate == null ||
        DateTime.now().difference(station.lastUpdate!).inHours >= 48;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: _dosPaneles && _seleccionada?.id == station.id
          ? Theme.of(context).colorScheme.secondaryContainer
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _dosPaneles
            ? setState(() => _seleccionada = station)
            : Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => GasStationDetailPage(
                    station: station,
                    favoriteRepository: _favorites,
                    directionsRepository: DirectionsService(
                      AppConfig.googleMapsApiKey,
                    ),
                    preferredFuel: _fuel,
                    tankLiters: _tankLiters,
                  ),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          station.nombre,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          [
                            station.municipio,
                            station.direccion,
                          ].where((part) => part.isNotEmpty).join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  FavoriteWidget(
                    key: ValueKey(station.id),
                    station: station,
                    repository: _favorites,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Precio y distancia, los dos datos para decidir, a la misma
              // altura.
              StationPriceSummary(
                fuel: _fuel,
                price: price,
                liters: _tankLiters,
                badge: masBarata ? _etiquetaMasBarata() : null,
                trailing: station.distancia == null
                    ? null
                    : _distancia(station.distancia!),
              ),
              const SizedBox(height: 8),
              Text(
                stale
                    ? l10n.stationStalePriceAt(_date(l10n, station.lastUpdate))
                    : l10n.stationUpdatedAt(_date(l10n, station.lastUpdate)),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: stale ? Theme.of(context).colorScheme.error : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
