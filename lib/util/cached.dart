// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../extensions/file.dart';

class CachedNotifier<T> extends ValueNotifier<T> {
  CachedNotifier(super.value);

  void notify() {
    notifyListeners();
  }
}

sealed class CachedState<T> {
  const CachedState();
}

class CachedValue<T> extends CachedState<T> {
  const CachedValue(this.value);
  final T value;
}

class CachedLoading<T> extends CachedState<T> {
  const CachedLoading();
}

class CachedError<T> extends CachedState<T> {
  const CachedError(this.error);
  final dynamic error;
}

class Cached<T> {
  Cached(this.getFunc);

  Future<T> Function() getFunc;
  Future<CachedState<T>>? future;

  CachedNotifier<CachedState<T>>? _listenable;
  CachedNotifier<CachedState<T>> get listenable {
    var locListenable = _listenable;
    if(locListenable != null)
      return locListenable;
    locListenable = CachedNotifier<CachedState<T>>(CachedLoading<T>());
    future = getFunc().then<CachedState<T>>((val) {
      var futureVal = CachedValue(val);
      locListenable!.value = futureVal;
      return futureVal;
    }).onError((error, _) async {
      var futureVal = CachedError<T>(error);
      locListenable!.value = futureVal;
      return futureVal;
    });
    _listenable = locListenable;
    return locListenable;
  }

  Future<CachedNotifier<CachedState<T>>> validListenable() async {
    var locListenable = listenable;
    await tillValid();
    return locListenable;
  }

  void notify() {
    listenable.notify();
  }

  Future<void> tillValid() async {
    await future!;
  }

  Future<T> get value async {
    var locListenable = listenable;
    await tillValid();
    switch(locListenable.value) {
      case CachedValue<T>(value: var value):
        return value;

      case CachedLoading<T>():
        // must not happen
        throw UnimplementedError();

      case CachedError<T>(error: var error):
        throw error;
    }
  }

  Future<void> setValue(T newValue) async {
    var locListenable = await validListenable();
    locListenable.value = CachedValue<T>(newValue);
  }

  ValueListenableBuilder builder(Widget Function(T value) build, {Widget Function()? errorBuild, Widget Function()? loadingBuild}) {
    return ValueListenableBuilder<CachedState<T>>(
      valueListenable: listenable,
      builder: (context, listenableValue, child) {
        switch(listenableValue) {
          case CachedValue<T>(value: var value):
            return build(value);
          case CachedLoading<T>():
            if(loadingBuild == null)
              return const Center(child: CircularProgressIndicator());
            return loadingBuild();
          case CachedError<T>(error: var error):
            if(errorBuild == null)
              return Text(error.toString());
            return errorBuild();
        }
      }
    );
  }

  ValueListenableBuilder optionalBuilder(Widget Function(T?) build) {
    return ValueListenableBuilder<CachedState<T>>(
        valueListenable: listenable,
        builder: (context, listenableValue, child) {
          switch(listenableValue) {
            case CachedValue<T>(value: var value):
              return build(value);
            case CachedLoading<T>():
              return build(null);
            case CachedError<T>():
              return build(null);
          }
        }
    );
  }
}

class CachedJsonFile<T> extends Cached<T> {
  CachedJsonFile({
    required this.filenameFunc,
    required this.fromJsonFunc,
    required this.emptyObjectFunc
  }): super(() => _load(filenameFunc, fromJsonFunc, emptyObjectFunc));

  final Future<String> Function() filenameFunc;
  final T Function(Map<String, dynamic> json) fromJsonFunc;
  final T Function() emptyObjectFunc;

  static const maxRndInt = 1<<32;

  static Future<T> _load<T>(Future<String> Function() filenameFunc, T Function(Map<String, dynamic> json) fromJsonFunc, T Function() emptyObjectFunc) async {
    try {
      var filename = await filenameFunc();
      var file = File(filename);
      var jsonStr = await file.readAsString();
      var json = jsonDecode(jsonStr) as Map<String, dynamic>;
      var val = fromJsonFunc(json);
      return val;
    } catch(_) {
      return emptyObjectFunc();
    }
  }

  Future<void> save() async {
    var filename = await filenameFunc();
    var file = File(filename);
    var value_ = await value;
    await file.writeJsonAtomic(value_);
  }

  Future<bool> delete() async {
    try {
      var filename = await filenameFunc();
      var f = File(filename);
      if(await f.exists())
        await f.delete();
      return true;
    } catch(_) {
      return false;
    }
  }
}
