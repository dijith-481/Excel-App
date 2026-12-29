import 'package:flutter_bloc/flutter_bloc.dart';

part 'index_state.dart';

class IndexCubit extends Cubit<IndexState> {
  IndexCubit()
    : super(
        IndexState(
          quickAccessIndex: 0,
          navBarIndex: 0,
          isNavBarVisible: true,
          isReelsMode: false,
          exploreSearchFocusTick: 0,
        ),
      );

  void updateIndex(int index) => emit(
    IndexState(
      quickAccessIndex: index,
      navBarIndex: state.navBarIndex,
      isNavBarVisible: state.isNavBarVisible,
      isReelsMode: state.isReelsMode,
      exploreSearchFocusTick: state.exploreSearchFocusTick,
    ),
  );

  void updateNavIndex(int index) => emit(
    IndexState(
      quickAccessIndex: state.quickAccessIndex,
      navBarIndex: index,
      isNavBarVisible: true,
      isReelsMode: index == 0 ? state.isReelsMode : false,
      exploreSearchFocusTick: state.exploreSearchFocusTick,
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
        exploreSearchFocusTick: state.exploreSearchFocusTick,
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
        exploreSearchFocusTick: state.exploreSearchFocusTick,
      ),
    );
  }

  void requestExploreSearchFocus() => emit(
    IndexState(
      quickAccessIndex: state.quickAccessIndex,
      navBarIndex: state.navBarIndex,
      isNavBarVisible: true,
      isReelsMode: state.isReelsMode,
      exploreSearchFocusTick: state.exploreSearchFocusTick + 1,
    ),
  );
}
