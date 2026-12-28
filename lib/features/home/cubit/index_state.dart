part of 'index_cubit.dart';

class IndexState {
  int quickAccessIndex;
  int navBarIndex;
  bool isNavBarVisible;
  bool isReelsMode;

  IndexState({
    required this.quickAccessIndex,
    required this.navBarIndex,
    this.isNavBarVisible = true,
    this.isReelsMode = false,
  });
}
