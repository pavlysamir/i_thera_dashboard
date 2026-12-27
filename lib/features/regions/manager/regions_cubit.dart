import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:i_thera_dashboard/core/errors/failures.dart';
import 'package:i_thera_dashboard/features/regions/data/models/region_model.dart';
import 'package:i_thera_dashboard/features/regions/data/models/region_price_model.dart';
import 'package:i_thera_dashboard/features/regions/data/repo/regions_repo.dart';

// States
abstract class RegionsState {}

class RegionsInitial extends RegionsState {}

class RegionsLoading extends RegionsState {}

class RegionsLoaded extends RegionsState {
  final List<RegionModel> regions;
  final List<RegionPriceModel> prices;

  RegionsLoaded({required this.regions, required this.prices});

  /// Regions that don't have a price yet.
  List<RegionModel> get regionsWithoutPrice {
    final pricedIds = prices.map((p) => p.regionId).toSet();
    return regions.where((r) => !pricedIds.contains(r.id)).toList();
  }
}

/// The page could not be loaded at all.
class RegionsError extends RegionsState {
  final String message;
  RegionsError(this.message);
}

/// An action failed while the page was loaded. Always followed by a
/// [RegionsLoaded], so the page content stays visible.
class RegionsActionError extends RegionsState {
  final String message;
  RegionsActionError(this.message);
}

// Cubit
class RegionsCubit extends Cubit<RegionsState> {
  final RegionsRepository _repo;

  RegionsCubit(this._repo) : super(RegionsInitial());

  List<RegionModel> _regions = [];
  List<RegionPriceModel> _prices = [];

  Future<void> loadData() async {
    emit(RegionsLoading());
    try {
      // Load both in parallel
      final (regions, prices) = await (
        _repo.getAllRegions(),
        _repo.getRegionPrices(),
      ).wait;
      _regions = regions;
      _prices = prices;
      _emitLoaded();
    } on ParallelWaitError catch (e) {
      final (regionsError, pricesError) = e.errors as (AsyncError?, AsyncError?);
      final error = (regionsError ?? pricesError)?.error;
      if (!isClosed) emit(RegionsError(_message(error)));
    }
  }

  /// The actions return whether the change was saved.
  Future<bool> addPrice(int regionId, num price) => _run(
    () => _repo.addRegionPrices([
      {'regionId': regionId, 'price': price},
    ]),
  );

  Future<bool> updatePrice(RegionPriceModel item, num price) => _run(
    () => _repo.updateRegionPrice(
      id: item.id,
      regionId: item.regionId,
      price: price,
    ),
  );

  Future<bool> deletePrice(int id) => _run(() => _repo.deleteRegionPrice(id));

  Future<bool> _run(Future<void> Function() action) async {
    var saved = false;
    try {
      await action();
      saved = true;
      _prices = await _repo.getRegionPrices();
    } catch (e) {
      if (!isClosed) emit(RegionsActionError(_message(e)));
    }
    _emitLoaded();
    return saved;
  }

  void _emitLoaded() {
    if (!isClosed) emit(RegionsLoaded(regions: _regions, prices: _prices));
  }

  String _message(Object? error) =>
      error is Failure ? error.message : error.toString();
}
