import 'package:flutter_bloc/flutter_bloc.dart';

part 'index_state.dart';

class IndexCubit extends Cubit<IndexState> {
  /// Set by inner tab PopScopes (search dismissal) so the root back handler
  /// does not jump to Home on the same back press.
  bool _backHandledByChild = false;

  IndexCubit()
    : super(
        IndexState(
          quickAccessIndex: 0,
          navBarIndex: 0,
          isNavBarVisible: true,
          isReelsMode: false,
          isHomeSubPage: false,
          exploreSearchFocusTick: 0,
          homeResetTick: 0,
        ),
      );

  void updateIndex(int index) => emit(
    IndexState(
      quickAccessIndex: index,
      navBarIndex: state.navBarIndex,
      isNavBarVisible: state.isNavBarVisible,
      isReelsMode: state.isReelsMode,
      isHomeSubPage: state.isHomeSubPage,
      exploreSearchFocusTick: state.exploreSearchFocusTick,
      homeResetTick: state.homeResetTick,
    ),
  );

  void updateNavIndex(int index) => emit(
    IndexState(
      quickAccessIndex: state.quickAccessIndex,
      navBarIndex: index,
      isNavBarVisible: true,
      isReelsMode: index == 0 ? state.isReelsMode : false,
      isHomeSubPage: index == 0 ? state.isHomeSubPage : false,
      exploreSearchFocusTick: state.exploreSearchFocusTick,
      homeResetTick: state.homeResetTick,
    ),
  );

  void setNavBarVisible(bool visible) {
    if (state.isNavBarVisible == visible) return;
    emit(
      IndexState(
        quickAccessIndex: state.quickAccessIndex,
        navBarIndex: state.navBarIndex,
        isNavBarVisible: visible,
        isReelsMode: state.isReelsMode,
        isHomeSubPage: state.isHomeSubPage,
        exploreSearchFocusTick: state.exploreSearchFocusTick,
        homeResetTick: state.homeResetTick,
      ),
    );
  }

  void setReelsMode(bool inReels) {
    if (state.isReelsMode == inReels) return;
    emit(
      IndexState(
        quickAccessIndex: state.quickAccessIndex,
        navBarIndex: state.navBarIndex,
        isNavBarVisible: state.isNavBarVisible,
        isReelsMode: inReels,
        isHomeSubPage: state.isHomeSubPage,
        exploreSearchFocusTick: state.exploreSearchFocusTick,
        homeResetTick: state.homeResetTick,
      ),
    );
  }

  /// Tracks whether the Home PageView is past the landing hero (Card View /
  /// Reels player) so system back returns to Home before exiting the app.
  void setHomeSubPage(bool inSubPage) {
    if (state.isHomeSubPage == inSubPage) return;
    emit(
      IndexState(
        quickAccessIndex: state.quickAccessIndex,
        navBarIndex: state.navBarIndex,
        isNavBarVisible: state.isNavBarVisible,
        isReelsMode: state.isReelsMode,
        isHomeSubPage: inSubPage,
        exploreSearchFocusTick: state.exploreSearchFocusTick,
        homeResetTick: state.homeResetTick,
      ),
    );
  }

  void requestExploreSearchFocus() => emit(
    IndexState(
      quickAccessIndex: state.quickAccessIndex,
      navBarIndex: state.navBarIndex,
      isNavBarVisible: true,
      isReelsMode: state.isReelsMode,
      isHomeSubPage: state.isHomeSubPage,
      exploreSearchFocusTick: state.exploreSearchFocusTick + 1,
      homeResetTick: state.homeResetTick,
    ),
  );

  void markBackHandledByChild() => _backHandledByChild = true;

  void resetBackHandledByChild() => _backHandledByChild = false;

  bool consumeBackHandledByChild() {
    final handled = _backHandledByChild;
    _backHandledByChild = false;
    return handled;
  }

  void requestHomeReset() {
    _backHandledByChild = false;
    emit(
      IndexState(
      quickAccessIndex: 0,
      navBarIndex: 0,
      isNavBarVisible: true,
      isReelsMode: false,
      isHomeSubPage: false,
      exploreSearchFocusTick: state.exploreSearchFocusTick,
        homeResetTick: state.homeResetTick + 1,
      ),
    );
  }
}
