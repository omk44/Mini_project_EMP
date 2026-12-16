import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart'; //import flutter pckg

//to check the network connectivity status of the device

//stream: provides multiple results over time.
abstract interface class ConnectivityStatus {
  Stream<bool>
  get isOnline; //declares getter that providescontinuos connectivity
  //status boolean

  Future<bool> hasNetworkConnection(); //check n/w once always return future.
}

class ConnectivityService implements ConnectivityStatus {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();
  //ifconnectivity provided use it otherwiseusednewobject of connecti.. class
  final Connectivity _connectivity;

  @override
  //Provides a stream it emits connecti. results when network connectivity changes.
  Stream<bool> get isOnline => _connectivity.onConnectivityChanged.map(
    (results) => results.any((result) => result != ConnectivityResult.none),
  ); //any() returns true if at least one element satisfies the condition.

  @override
  Future<bool> hasNetworkConnection() async {
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}
