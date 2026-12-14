import 'package:dio/dio.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:real_calc/core/adapter/network/dio/dio_network_adapter.dart';
import 'package:real_calc/core/seed_works/network.dart';

class CoreModule extends Module {
  /// Sem timeout, uma rede lenta deixa a requisição pendurada e atrasa o
  /// fallback para o cache da Selic.
  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 20);

  static Dio createDio() {
    return Dio(
      BaseOptions(
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
      ),
    );
  }

  @override
  void binds(Injector i) {
    i.addSingleton<Dio>(createDio);
  }

  @override
  void exportedBinds(Injector i) {
    i.addLazySingleton<Network>(() => DioNetworkAdapter(i.get<Dio>()));
  }
}
