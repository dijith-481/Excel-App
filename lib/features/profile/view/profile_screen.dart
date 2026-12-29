import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/profile/view/profile_main.dart';
import 'package:excelapp2025/features/profile/view/profile_signin.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      body: ProfileScreenLoader(),
    );
  }
}

class ProfileScreenLoader extends StatefulWidget {
  const ProfileScreenLoader({super.key});

  @override
  State<ProfileScreenLoader> createState() => _ProfileScreenLoaderState();
}

class _ProfileScreenLoaderState extends State<ProfileScreenLoader>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ProfileBloc>();
    if (bloc.state is ProfileInitial) {
      bloc.add(LoadProfileData());
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = context.excelColors;

    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is ProfileSignedIn) {
          context.read<ProfileBloc>().add(LoadProfileData());
        }
      },
      builder: (context, state) {
        if (state is ProfileLoaded) {
          return const ProfileScreenMainView();
        }
        if (state is ProfileSignedOut || (kDebugMode && state is ProfileError)) {
          return const ProfileSignInScreen();
        }
        if (state is ProfileError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ExcelSpacing.pageMargin,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 56,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'UNABLE TO LOAD',
                    textAlign: TextAlign.center,
                    style: ExcelTypography.flex(
                      fontSize: 28,
                      wght: 920,
                      wdth: 118,
                      rond: 100,
                      slnt: -6,
                      letterSpacing: -0.9,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: ExcelTypography.bodyMd(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Material(
                    color: scheme.primary,
                    borderRadius: ExcelRadius.pill,
                    child: InkWell(
                      borderRadius: ExcelRadius.pill,
                      onTap: () {
                        context.read<ProfileBloc>().add(LoadProfileData());
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 28,
                          vertical: 14,
                        ),
                        child: Text(
                          'Try Again',
                          style: ExcelTypography.labelLg(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Center(
          child: ExcelMonochromeLoader(
            size: 68,
            color: scheme.primary,
          ),
        );
      },
    );
  }
}
