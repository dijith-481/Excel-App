import 'package:dropdown_search/dropdown_search.dart';
import 'package:excelapp2025/core/api/routes/api_routes.dart';
import 'package:excelapp2025/core/api/services/api_service.dart';
import 'package:excelapp2025/core/api/services/auth_service.dart';
import 'package:excelapp2025/core/services/image_cache_service.dart';
import 'package:excelapp2025/core/theme/excel_theme.dart';
import 'package:excelapp2025/core/theme/excel_tokens.dart';
import 'package:excelapp2025/core/theme/excel_typography.dart';
import 'package:excelapp2025/core/widgets/excel_ambient_background.dart';
import 'package:excelapp2025/core/widgets/excel_monochrome_loader.dart';
import 'package:excelapp2025/features/profile/bloc/profile_bloc.dart';
import 'package:excelapp2025/features/profile/widgets/dialogue_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

enum CreateAccMode { CREATE, UPDATE }

class CreateAccScreen extends StatefulWidget {
  const CreateAccScreen({super.key, required this.mode});
  final CreateAccMode mode;

  @override
  State<CreateAccScreen> createState() => _CreateAccScreenState();
}

class _CreateAccScreenState extends State<CreateAccScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _institutionNameController =
      TextEditingController();

  String? _selectedGender;
  final List<String> genderOptions = ['Male', 'Female', 'Others'];
  List<String> collegeOptions = ['Other'];
  List<String> schoolOptions = ['Other'];

  String? _selectedInstitutionType;
  String? _selectedInstitution;

  bool _isInitialized = false;
  bool _isSaving = false;

  String _origName = '';
  String? _origGender;
  String _origContact = '';
  String _origInstitutionName = '';
  String? _origInstitution;

  bool get _hasChanges {
    return _firstNameController.text.trim() != _origName ||
        _selectedGender != _origGender ||
        _contactController.text.trim() != _origContact ||
        _institutionNameController.text.trim() != _origInstitutionName ||
        _selectedInstitution != _origInstitution;
  }

  Future<int> updateProfile() async {
    final token = await AuthService.getToken();
    final response = await ApiService.post(
      ApiRoutes.profileUpdate,
      baseUrl: ApiService.accountsBaseUrl,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json-patch+json',
      },
      body: {
        'name': _firstNameController.text.trim(),
        'gender': _selectedGender,
        'mobileNumber': _contactController.text.trim(),
        'institutionName': _selectedInstitution == 'Other' ||
                _selectedInstitutionType == 'Other Institution'
            ? _institutionNameController.text.trim()
            : _selectedInstitution.toString().split(' ').sublist(1).join(' '),
        'institutionId': _selectedInstitution == null
            ? '0'
            : _selectedInstitution.toString().split(' ')[0],
        'categoryId': '0',
      },
    );
    return response['id'] != -1 ? 200 : 500;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);
    try {
      final code = await updateProfile();
      if (!mounted) return;
      if (code == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated!')),
        );
        context.read<ProfileBloc>().add(LoadProfileData());
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update profile.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().contains('(Status code: 422)')
                ? 'No changes found to update.'
                : 'Failed to update profile.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null || !mounted) return;

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(
          '${ApiService.accountsBaseUrl}${ApiRoutes.profilePictureUpload}',
        ),
      );
      request.files.add(await http.MultipartFile.fromPath('Image', image.path));
      final token = await AuthService.getToken();
      request.headers.addAll({
        'accept': 'application/json',
        'Content-Type': 'multipart/form-data',
        'Authorization': 'Bearer $token',
      });

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      if (!mounted) return;

      if (response.statusCode == 200) {
        final currentState = context.read<ProfileBloc>().state;
        if (currentState is ProfileLoaded &&
            currentState.profileModel.picture.startsWith('http')) {
          await NetworkImage(currentState.profileModel.picture).evict();
        }
        if (!mounted) return;
        context.read<ProfileBloc>().add(LoadProfileData());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${response.statusCode}')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not upload image.')),
      );
    }
  }

  void _initInstitutionOptions(ProfileLoaded state) async {
    final id = state.profileModel.institutionId;
    _selectedInstitutionType = id >= 2300
        ? 'School'
        : id >= 400
            ? 'College'
            : null;
    try {
      final token = await AuthService.getToken();
      final headers = ApiService.authHeaders(token);

      final colleges = await ApiService.get(
        ApiRoutes.collegeList,
        baseUrl: ApiService.accountsBaseUrl,
        headers: headers,
      );
      if (mounted && colleges is List) {
        setState(() {
          collegeOptions =
              colleges.map((item) => "${item['id']} ${item['name']}").toList();
          if (_selectedInstitutionType == 'College') {
            _selectedInstitution = collegeOptions.firstWhere(
              (inst) => inst.contains(state.profileModel.institutionName),
              orElse: () => 'Other',
            );
            _origInstitution = _selectedInstitution;
          }
        });
      }

      final schools = await ApiService.get(
        ApiRoutes.schoolList,
        baseUrl: ApiService.accountsBaseUrl,
        headers: headers,
      );
      if (mounted && schools is List) {
        setState(() {
          schoolOptions =
              schools.map((item) => "${item['id']} ${item['name']}").toList();
          if (_selectedInstitutionType == 'School') {
            _selectedInstitution = schoolOptions.firstWhere(
              (inst) => inst.startsWith(id.toString()),
              orElse: () => 'Other',
            );
            _origInstitution = _selectedInstitution;
          }
        });
      }
    } catch (_) {
      // Keep fallback 'Other' option when offline/unauthorized.
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _institutionNameController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required ColorScheme scheme,
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null
          ? Icon(icon, size: 20, color: scheme.primary.withValues(alpha: 0.78))
          : null,
      labelStyle: ExcelTypography.bodyMd(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.62),
      ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w400),
      floatingLabelStyle: ExcelTypography.labelSm(
        color: scheme.primary,
      ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
      hintStyle: ExcelTypography.bodyMd(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.42),
      ).copyWith(fontSize: 14.5, fontWeight: FontWeight.w400),
      filled: true,
      fillColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF26242E).withValues(alpha: 0.88)
          : Colors.white.withValues(alpha: 0.78),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: Colors.black.withValues(alpha: 0.14),
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.error, width: 1.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.error, width: 1.4),
      ),
    );
  }

  Widget _buildInputField({
    required ColorScheme scheme,
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        style: ExcelTypography.bodyMd(color: scheme.onSurface)
            .copyWith(fontWeight: FontWeight.w500),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Enter $label';
          }
          if (label == 'Contact' &&
              (value.trim().length != 10 ||
                  !RegExp(r'^[0-9]+$').hasMatch(value.trim()))) {
            return 'Enter a valid 10-digit contact number';
          }
          return null;
        },
        decoration: _fieldDecoration(
          scheme: scheme,
          label: label,
          hint: hint ?? 'Enter $label',
          icon: icon,
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required ColorScheme scheme,
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    IconData? icon,
    bool searchable = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownSearch<String>(
        selectedItem: value,
        items: (f, cs) => items,
        popupProps: PopupProps.menu(
          fit: FlexFit.loose,
          showSearchBox: searchable,
          searchFieldProps: TextFieldProps(
            autofocus: searchable,
            style: ExcelTypography.bodyMd(color: scheme.onSurface),
            decoration: _fieldDecoration(
              scheme: scheme,
              label: 'Search…',
              hint: 'Type to filter…',
              icon: Icons.search_rounded,
            ),
          ),
          menuProps: MenuProps(
            backgroundColor: scheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        decoratorProps: DropDownDecoratorProps(
          decoration: _fieldDecoration(
            scheme: scheme,
            label: label,
            icon: icon,
          ),
        ),
        dropdownBuilder: (_, selectedItem) => Text(
          selectedItem ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ExcelTypography.bodyMd(color: scheme.onSurface),
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Select $label' : null,
        onChanged: onChanged,
      ),
    );
  }

  void _confirmDiscard() {
    if (!_hasChanges) {
      Navigator.pop(context);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.16),
      builder: (_) => DialogueSheet(
        title: 'Discard changes?',
        description: 'Unsaved updates to your profile will be lost.',
        primaryActionText: 'Discard',
        secondaryActionText: 'Keep Editing',
        onPrimaryAction: () {
          Navigator.pop(context);
          Navigator.pop(context);
        },
        onSecondaryAction: () => Navigator.pop(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.excelColors;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final keyboardBottom = MediaQuery.viewInsetsOf(context).bottom;
    final isCreate = widget.mode == CreateAccMode.CREATE;

    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        if (state is ProfileLoaded && !_isInitialized) {
          _isInitialized = true;
          _firstNameController.text = state.profileModel.name;
          _selectedGender = genderOptions.contains(state.profileModel.gender)
              ? state.profileModel.gender
              : null;
          _contactController.text =
              state.profileModel.mobileNumber == 'Not Provided'
                  ? ''
                  : state.profileModel.mobileNumber;
          _emailController.text = state.profileModel.email;
          _institutionNameController.text =
              state.profileModel.institutionName == 'Unknown'
                  ? ''
                  : state.profileModel.institutionName;
          _origName = _firstNameController.text.trim();
          _origGender = _selectedGender;
          _origContact = _contactController.text.trim();
          _origInstitutionName = _institutionNameController.text.trim();
          _origInstitution = _selectedInstitution;
          _initInstitutionOptions(state);
        }

        if (state is ProfileLoading) {
          return Scaffold(
            body: ExcelAmbientBackground(
              child: Center(
                child: ExcelMonochromeLoader(
                  size: 68,
                  color: scheme.primary,
                ),
              ),
            ),
          );
        }

        if (state is ProfileLoaded) {
          final hasPic = state.profileModel.picture.startsWith('http');

          return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: scheme.surface,
            body: ExcelAmbientBackground(
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // Crisp Multiverse top bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        ExcelSpacing.pageMargin,
                        10,
                        ExcelSpacing.pageMargin,
                        8,
                      ),
                      child: Row(
                        children: [
                          Material(
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? const Color(0xFF26242E).withValues(alpha: 0.88)
                                : Colors.white.withValues(alpha: 0.88),
                            shape: CircleBorder(
                              side: BorderSide(
                                color: Colors.black.withValues(alpha: 0.08),
                                width: 0.8,
                              ),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: isCreate
                                  ? () => Navigator.pop(context)
                                  : _confirmDiscard,
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: Icon(
                                  Icons.chevron_left_rounded,
                                  color: scheme.onSurface,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              isCreate ? 'COMPLETE PROFILE' : 'EDIT PROFILE',
                              style: ExcelTypography.flex(
                                fontSize: 20,
                                wght: 920,
                                wdth: 112,
                                rond: 100,
                                slnt: -6,
                                letterSpacing: -0.6,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          ExcelSpacing.pageMargin,
                          16,
                          ExcelSpacing.pageMargin,
                          bottomPad + keyboardBottom + 112,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isCreate) ...[
                                Text(
                                  'Let\'s get you set up for Excel 2026.',
                                  style: ExcelTypography.bodyMd(
                                    color: scheme.onSurfaceVariant,
                                  ).copyWith(fontSize: 16),
                                ),
                                const SizedBox(height: 24),
                              ] else ...[
                                Center(
                                  child: Stack(
                                    children: [
                                      Container(
                                        width: 108,
                                        height: 108,
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: [
                                              scheme.primary,
                                              ExcelColors.brandCoral,
                                            ],
                                          ),
                                        ),
                                        child: ClipOval(
                                          child: hasPic
                                              ? CachedImage(
                                                  imageUrl:
                                                      state.profileModel.picture,
                                                  width: 112,
                                                  height: 112,
                                                  fit: BoxFit.cover,
                                                )
                                              : Container(
                                                  color: Colors.white,
                                                  child: Icon(
                                                    Icons.person_rounded,
                                                    size: 46,
                                                    color: scheme.primary,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 2,
                                        right: 2,
                                        child: Material(
                                          color: scheme.primary,
                                          shape: const CircleBorder(),
                                          child: InkWell(
                                            customBorder: const CircleBorder(),
                                            onTap: _pickAndUploadImage,
                                            child: const SizedBox(
                                              width: 34,
                                              height: 34,
                                              child: Icon(
                                                Icons.camera_alt_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 28),
                              ],

                              _buildInputField(
                                scheme: scheme,
                                controller: _firstNameController,
                                label: 'Name',
                                icon: Icons.person_outline_rounded,
                                capitalization: TextCapitalization.words,
                              ),
                              _buildDropdownField(
                                scheme: scheme,
                                label: 'Gender',
                                icon: Icons.wc_rounded,
                                value: _selectedGender,
                                items: genderOptions,
                                onChanged: (v) =>
                                    setState(() => _selectedGender = v),
                              ),
                              _buildInputField(
                                scheme: scheme,
                                controller: _contactController,
                                label: 'Contact',
                                icon: Icons.phone_outlined,
                                keyboardType: TextInputType.phone,
                              ),
                              _buildDropdownField(
                                scheme: scheme,
                                label: 'Institution Type',
                                icon: Icons.school_outlined,
                                value: _selectedInstitutionType,
                                items: const [
                                  'College',
                                  'School',
                                  'Other Institution',
                                ],
                                onChanged: (v) {
                                  setState(() {
                                    _selectedInstitutionType = v;
                                    _selectedInstitution = null;
                                    _institutionNameController.clear();
                                  });
                                },
                              ),
                              if (_selectedInstitutionType == 'College' ||
                                  _selectedInstitutionType == 'School')
                                _buildDropdownField(
                                  scheme: scheme,
                                  label: _selectedInstitutionType == 'College'
                                      ? 'College Name'
                                      : 'School Name',
                                  icon: Icons.apartment_rounded,
                                  value: _selectedInstitution,
                                  items: _selectedInstitutionType == 'College'
                                      ? collegeOptions
                                      : schoolOptions,
                                  searchable: true,
                                  onChanged: (v) =>
                                      setState(() => _selectedInstitution = v),
                                ),
                              if (_selectedInstitution == 'Other' ||
                                  _selectedInstitutionType ==
                                      'Other Institution')
                                _buildInputField(
                                  scheme: scheme,
                                  controller: _institutionNameController,
                                  label: 'Institution Name',
                                  icon: Icons.location_on_outlined,
                                  capitalization: TextCapitalization.words,
                                ),

                              const SizedBox(height: 18),

                              Material(
                                color: scheme.primary,
                                borderRadius: ExcelRadius.pill,
                                child: InkWell(
                                  borderRadius: ExcelRadius.pill,
                                  onTap: _isSaving ? null : _saveProfile,
                                  child: SizedBox(
                                    height: 58,
                                    width: double.infinity,
                                    child: Center(
                                      child: _isSaving
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.4,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              isCreate
                                                  ? 'Save & Continue'
                                                  : 'Save Changes',
                                              style: ExcelTypography.flex(
                                                fontSize: 17.5,
                                                wght: 860,
                                                wdth: 108,
                                                rond: 95,
                                                slnt: -3,
                                                color: Colors.white,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          body: ExcelAmbientBackground(
            child: Center(
              child: ExcelMonochromeLoader(
                size: 68,
                color: scheme.primary,
              ),
            ),
          ),
        );
      },
    );
  }
}
