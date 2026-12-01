import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

void main() {
  final void Function(FlutterErrorDetails)? defaultOnError =
      FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('[CHECK] FlutterError: ${details.exceptionAsString()}');
    defaultOnError?.call(details);
  };
  runApp(const ChecklistApp());
}

class ChecklistApp extends StatefulWidget {
  const ChecklistApp({super.key});

  @override
  State<ChecklistApp> createState() => _ChecklistAppState();
}

class _ChecklistAppState extends State<ChecklistApp> {
  ThemeMode _themeMode = ThemeMode.system;
  Locale? _locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'System Toolbar Checklist',
      themeMode: _themeMode,
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.blue,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      locale: _locale,
      supportedLocales: const <Locale>[
        Locale('en'),
        Locale('fr'),
        Locale('ar'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ChecklistHomePage(
        themeMode: _themeMode,
        locale: _locale,
        onThemeModeChanged: (ThemeMode mode) {
          setState(() => _themeMode = mode);
        },
        onLocaleChanged: (Locale? locale) {
          setState(() => _locale = locale);
        },
      ),
    );
  }
}

class ChecklistHomePage extends StatefulWidget {
  const ChecklistHomePage({
    super.key,
    required this.themeMode,
    required this.locale,
    required this.onThemeModeChanged,
    required this.onLocaleChanged,
  });

  final ThemeMode themeMode;
  final Locale? locale;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Locale?> onLocaleChanged;

  @override
  State<ChecklistHomePage> createState() => _ChecklistHomePageState();
}

class _ChecklistHomePageState extends State<ChecklistHomePage>
    implements TextSelectionGestureDetectorBuilderDelegate {
  static const MethodChannel _infoChannel = MethodChannel(
    'dev.flutter.check.checklist_app/info',
  );

  Map<String, dynamic>? _deviceInfo;
  final List<String> _logs = <String>[];
  bool _autoHideCustomItem = false;
  Timer? _delayedHideTimer;

  final TextEditingController _textFieldController = TextEditingController();
  final TextEditingController _formFieldController = TextEditingController(
    text: 'Editable form field',
  );
  final TextEditingController _searchController = TextEditingController(
    text: 'Search query',
  );
  final TextEditingController _cupertinoController = TextEditingController(
    text: 'Cupertino field',
  );
  final TextEditingController _cupertinoRowController = TextEditingController(
    text: 'Cupertino row',
  );
  final TextEditingController _actionsController = TextEditingController(
    text: 'Hello Flutter toolbar',
  );
  final TextEditingController _filteredController = TextEditingController();
  final TextEditingController _readOnlyController = TextEditingController(
    text: 'Read-only sample text',
  );
  final TextEditingController _customBuilderController = TextEditingController(
    text: 'Custom Flutter builder',
  );
  final TextEditingController _customItemController = TextEditingController(
    text: 'Custom system item',
  );
  final TextEditingController _nonFocusableController = TextEditingController(
    text: 'Cannot request focus',
  );
  final TextEditingController _manyItemsController = TextEditingController(
    text: 'Overflow check text',
  );
  final TextEditingController _unmappedItemsController = TextEditingController(
    text: 'Unmapped iOS items',
  );
  final TextEditingController _themeController = TextEditingController(
    text: 'Theme contrast sample',
  );
  final TextEditingController _localeController = TextEditingController(
    text: 'Locale check sample',
  );
  final TextEditingController _passwordController = TextEditingController(
    text: 'secret123',
  );

  final FocusNode _actionsFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<EditableTextState> _actionsEditableKey =
      GlobalKey<EditableTextState>();
  late final TextSelectionGestureDetectorBuilder _actionsGestureBuilder =
      TextSelectionGestureDetectorBuilder(delegate: this);

  @override
  GlobalKey<EditableTextState> get editableTextKey => _actionsEditableKey;

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => true;

  @override
  void initState() {
    super.initState();
    _loadDeviceInfo();
  }

  @override
  void dispose() {
    _delayedHideTimer?.cancel();
    _textFieldController.dispose();
    _formFieldController.dispose();
    _searchController.dispose();
    _cupertinoController.dispose();
    _cupertinoRowController.dispose();
    _actionsController.dispose();
    _filteredController.dispose();
    _readOnlyController.dispose();
    _customBuilderController.dispose();
    _customItemController.dispose();
    _nonFocusableController.dispose();
    _manyItemsController.dispose();
    _unmappedItemsController.dispose();
    _themeController.dispose();
    _localeController.dispose();
    _passwordController.dispose();
    _actionsFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadDeviceInfo() async {
    try {
      final Map<Object?, Object?>? raw = await _infoChannel
          .invokeMapMethod<Object?, Object?>('getDeviceInfo');
      if (!mounted || raw == null) {
        return;
      }
      setState(() {
        _deviceInfo = raw.map(
          (Object? k, Object? v) => MapEntry<String, dynamic>(k.toString(), v),
        );
      });
    } on MissingPluginException {
      // Widget tests without a host platform implementation reach here.
    }
  }

  void _log(String message) {
    final DateTime now = DateTime.now();
    final String hh = now.hour.toString().padLeft(2, '0');
    final String mm = now.minute.toString().padLeft(2, '0');
    final String ss = now.second.toString().padLeft(2, '0');
    final String entry = '[$hh:$mm:$ss] $message';
    debugPrint('[CHECK] $entry');
    if (!mounted) {
      return;
    }
    setState(() {
      _logs.insert(0, entry);
      if (_logs.length > 60) {
        _logs.removeLast();
      }
    });
  }

  Widget _defaultContextMenu(
    BuildContext context,
    EditableTextState editableTextState,
  ) {
    if (SystemContextMenu.isSupportedByField(editableTextState)) {
      return SystemContextMenu.editableText(
        editableTextState: editableTextState,
      );
    }
    return AdaptiveTextSelectionToolbar.editableText(
      editableTextState: editableTextState,
    );
  }

  Widget _systemMenuWithFallback(
    BuildContext context,
    EditableTextState editableTextState,
    List<IOSSystemContextMenuItem> items,
  ) {
    if (SystemContextMenu.isSupportedByField(editableTextState)) {
      return SystemContextMenu.editableText(
        editableTextState: editableTextState,
        items: items,
      );
    }
    return AdaptiveTextSelectionToolbar.editableText(
      editableTextState: editableTextState,
    );
  }

  String _manifestSummary() {
    final Map<String, dynamic>? info = _deviceInfo;
    if (info == null) {
      return 'unavailable (non-Android or test)';
    }
    final bool present = info['manifestKeyPresent'] as bool? ?? false;
    final Object? value = info['manifestKeyValue'];
    if (!present) {
      return 'absent (defaults false)';
    }
    return 'present ($value)';
  }

  String _androidVersionSummary() {
    final Map<String, dynamic>? info = _deviceInfo;
    if (info == null) {
      return 'unavailable';
    }
    return 'Android ${info['release']} (API ${info['sdkInt']})';
  }

  @override
  Widget build(BuildContext context) {
    final bool? rawSupport = MediaQuery.maybeSupportsShowingSystemContextMenu(
      context,
    );
    final bool effectiveSupport = SystemContextMenu.isSupported(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final CupertinoThemeData cupertinoTheme = CupertinoThemeData(
      brightness: Theme.of(context).brightness,
    );

    final Widget headerPanel = _HeaderPanel(
      androidVersion: _androidVersionSummary(),
      manifestSummary: _manifestSummary(),
      supportsShowingSystemContextMenu: rawSupport?.toString() ?? 'null',
      isSupported: effectiveSupport.toString(),
    );
    final Widget logPanel = _LogPanel(
      logs: _logs,
      onClear: () => setState(_logs.clear),
      onUnfocus: () {
        FocusScope.of(context).unfocus();
        _log('Unfocused primary focus');
      },
    );
    final List<Widget> cards = <Widget>[
      _ChecklistCard(
        number: 1,
        title: 'TextField (Material default)',
        steps: 'Copy "hello" in Clipboard Copier, then long-press this empty field and tap Paste.',
        expected: 'Opt-in A17: system bar with Paste inserts "hello" and no toast fires. Opt-out / <=A16: Flutter bar shows.',
        child: TextField(
          key: const Key('case_1_text_field'),
          controller: _textFieldController,
          decoration: const InputDecoration(
            labelText: 'Material TextField',
            hintText: 'Long-press to Paste',
            border: OutlineInputBorder(),
          ),
          onChanged: (String value) {
            _log('1. TextField onChanged: "$value"');
          },
        ),
      ),
      _ChecklistCard(
        number: 2,
        title: 'TextFormField (Material Form)',
        steps: 'Long-press the text inside this Form field.',
        expected:
            'Opt-in A17: system toolbar shows and edits update Form state.',
        child: Form(
          child: TextFormField(
            key: const Key('case_2_text_form_field'),
            controller: _formFieldController,
            decoration: const InputDecoration(
              labelText: 'Material TextFormField',
              border: OutlineInputBorder(),
            ),
            onChanged: (String value) {
              _log('2. TextFormField onChanged: "$value"');
            },
          ),
        ),
      ),
      _ChecklistCard(
        number: 3,
        title: 'SearchBar (Material)',
        steps: 'Tap or long-press the text in SearchBar.',
        expected:
            'Opt-in A17: system toolbar opens for the internal TextField.',
        child: SearchBar(
          key: const Key('case_3_search_bar'),
          controller: _searchController,
          hintText: 'Long-press SearchBar',
          onChanged: (String value) {
            _log('3. SearchBar onChanged: "$value"');
          },
        ),
      ),
      _ChecklistCard(
        number: 4,
        title: 'CupertinoTextField',
        steps: 'Long-press the text in this Cupertino field.',
        expected: 'Opt-in A17: system toolbar shows; Opt-out / <=A16: Cupertino toolbar shows.',
        child: CupertinoTheme(
          data: cupertinoTheme,
          child: CupertinoTextField(
            key: const Key('case_4_cupertino_text_field'),
            controller: _cupertinoController,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: colors.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            onChanged: (String value) {
              _log('4. CupertinoTextField onChanged: "$value"');
            },
          ),
        ),
      ),
      _ChecklistCard(
        number: 5,
        title: 'CupertinoTextFormFieldRow',
        steps: 'Long-press inside the Cupertino form row below.',
        expected: 'Opt-in A17: system toolbar shows; edits log below.',
        child: CupertinoTheme(
          data: cupertinoTheme,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: colors.outlineVariant),
              borderRadius: BorderRadius.circular(8),
            ),
            child: CupertinoFormSection.insetGrouped(
              margin: EdgeInsets.zero,
              children: <Widget>[
                CupertinoTextFormFieldRow(
                  key: const Key('case_5_cupertino_form_row'),
                  prefix: const Text('Row'),
                  controller: _cupertinoRowController,
                  onChanged: (String value) {
                    _log('5. CupertinoTextFormFieldRow onChanged: "$value"');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      _ChecklistCard(
        number: 6,
        title: 'Paste, Cut, Copy, Select all, Share + SelectionChangedCause',
        steps: 'Long-press a word, try Select all (bar should drop Select all), Copy, Cut, Share, and Paste.',
        expected: 'Every action runs Dart code and logs SelectionChangedCause (e.g. cause=toolbar); Share opens Android chooser.',
        child: Container(
          key: const Key('case_6_editable_text'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: colors.outline),
            borderRadius: BorderRadius.circular(8),
          ),
          child: _actionsGestureBuilder.buildGestureDetector(
            behavior: HitTestBehavior.translucent,
            child: EditableText(
              key: _actionsEditableKey,
              controller: _actionsController,
              focusNode: _actionsFocusNode,
              rendererIgnoresPointer: true,
              showSelectionHandles: true,
              style: Theme.of(context).textTheme.bodyLarge!,
              cursorColor: colors.primary,
              backgroundCursorColor: colors.surfaceContainerHighest,
              selectionColor: colors.primary.withValues(alpha: 0.3),
              selectionControls: materialTextSelectionHandleControls,
              contextMenuBuilder: _defaultContextMenu,
              onChanged: (String value) {
                _log('6. Actions onChanged: "$value"');
              },
              onSelectionChanged:
                  (TextSelection selection, SelectionChangedCause? cause) {
                    _log(
                      '6. Selection ${selection.baseOffset}..${selection.extentOffset} cause=${cause?.name ?? 'null'}',
                    );
                  },
            ),
          ),
        ),
      ),
      _ChecklistCard(
        number: 7,
        title: 'inputFormatters + onChanged',
        steps: 'Copy "Hello Flutter" and Paste into this field (allows [a-z ], max length 8).',
        expected: 'Formatter filters "Hello Flutter" to "ello lut" and logs onChanged; no Clipboard.getData fallback toast.',
        child: TextField(
          key: const Key('case_7_filtered'),
          controller: _filteredController,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'[a-z ]')),
            LengthLimitingTextInputFormatter(8),
          ],
          decoration: const InputDecoration(
            labelText: 'Filtered [a-z ], max 8',
            border: OutlineInputBorder(),
          ),
          onChanged: (String value) {
            _log('7. Filtered onChanged: "$value"');
          },
        ),
      ),
      _ChecklistCard(
        number: 8,
        title: 'Read-only TextField (negative)',
        steps: 'Long-press the read-only text.',
        expected: 'Always uses Flutter toolbar (Copy / Select all), never Android system toolbar.',
        child: TextField(
          key: const Key('case_8_readonly'),
          controller: _readOnlyController,
          readOnly: true,
          decoration: const InputDecoration(
            labelText: 'readOnly: true',
            border: OutlineInputBorder(),
          ),
        ),
      ),
      _ChecklistCard(
        number: 9,
        title: 'SelectableText (negative)',
        steps: 'Long-press inside SelectableText.',
        expected: 'Always uses Flutter toolbar and logs SelectionChangedCause; never Android system toolbar.',
        child: SelectableText(
          'Selectable non-editable text',
          key: const Key('case_9_selectable_text'),
          onSelectionChanged:
              (TextSelection selection, SelectionChangedCause? cause) {
                _log(
                  '9. SelectableText ${selection.baseOffset}..${selection.extentOffset} cause=${cause?.name ?? 'null'}',
                );
              },
        ),
      ),
      _ChecklistCard(
        number: 10,
        title: 'Custom contextMenuBuilder (negative)',
        steps: 'Long-press the text below.',
        expected: 'Always renders the custom Flutter menu ("Custom Flutter Action"), bypassing SystemContextMenu.',
        child: TextField(
          key: const Key('case_10_custom_builder'),
          controller: _customBuilderController,
          decoration: const InputDecoration(
            labelText: 'Custom Flutter contextMenuBuilder',
            border: OutlineInputBorder(),
          ),
          contextMenuBuilder:
              (BuildContext context, EditableTextState editableTextState) {
                return AdaptiveTextSelectionToolbar(
                  anchors: editableTextState.contextMenuAnchors,
                  children: <Widget>[
                    TextButton(
                      onPressed: () {
                        _log('10. Custom Flutter builder action pressed');
                        editableTextState.hideToolbar();
                      },
                      child: const Text('Custom Flutter Action'),
                    ),
                  ],
                );
              },
        ),
      ),
      _ChecklistCard(
        number: 11,
        title: 'Custom item in SystemContextMenu',
        steps: 'Long-press text, then tap "Custom" on the toolbar (toggle switch below to compare auto-hide behavior).',
        expected: 'Opt-in A17: "Custom" fires onPressed into log; bar stays open on Android unless callback calls hideToolbar().',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: const Text('Call hideToolbar() inside onPressed'),
              value: _autoHideCustomItem,
              onChanged: (bool value) {
                setState(() => _autoHideCustomItem = value);
              },
            ),
            TextField(
              key: const Key('case_11_custom_item'),
              controller: _customItemController,
              decoration: const InputDecoration(
                labelText: 'IOSSystemContextMenuItemCustom',
                border: OutlineInputBorder(),
              ),
              contextMenuBuilder:
                  (BuildContext context, EditableTextState editableTextState) {
                    return _systemMenuWithFallback(context, editableTextState, <
                      IOSSystemContextMenuItem
                    >[
                      ...SystemContextMenu.getDefaultItems(editableTextState),
                      IOSSystemContextMenuItemCustom(
                        title: 'Custom',
                        onPressed: () {
                          _log(
                            '11. IOSSystemContextMenuItemCustom pressed (autoHide=$_autoHideCustomItem)',
                          );
                          if (_autoHideCustomItem) {
                            editableTextState.hideToolbar();
                          }
                        },
                      ),
                    ]);
                  },
            ),
          ],
        ),
      ),
      _ChecklistCard(
        number: 12,
        title: 'Non-focusable field (canRequestFocus: false)',
        steps: 'Tap Unfocus (or start fresh), then long-press this field while no input connection is active.',
        expected: 'Known gap (debug builds): opt-in A17 throws TextInput._currentConnection != null and shows a red ErrorWidget overlay (blocking taps until restarted); opt-out shows Flutter\'s menu.',
        child: TextField(
          key: const Key('case_12_non_focusable'),
          controller: _nonFocusableController,
          canRequestFocus: false,
          decoration: const InputDecoration(
            labelText: 'TextField(canRequestFocus: false)',
            border: OutlineInputBorder(),
          ),
        ),
      ),
      _ChecklistCard(
        number: 13,
        title: 'Long list of items (Paste overflow check)',
        steps: 'Long-press text and confirm Paste stays on the main bar ahead of overflow.',
        expected: 'Opt-in A17: Paste remains visible on the primary floating bar (SHOW_AS_ACTION_ALWAYS) while extras overflow.',
        child: TextField(
          key: const Key('case_13_many_items'),
          controller: _manyItemsController,
          decoration: const InputDecoration(
            labelText: 'Defaults + Extra 1..6',
            border: OutlineInputBorder(),
          ),
          contextMenuBuilder:
              (BuildContext context, EditableTextState editableTextState) {
                return _systemMenuWithFallback(
                  context,
                  editableTextState,
                  <IOSSystemContextMenuItem>[
                    ...SystemContextMenu.getDefaultItems(editableTextState),
                    for (int i = 1; i <= 6; i++)
                      IOSSystemContextMenuItemCustom(
                        title: 'Extra $i',
                        onPressed: () {
                          _log('13. Extra $i pressed');
                        },
                      ),
                  ],
                );
              },
        ),
      ),
      _ChecklistCard(
        number: 14,
        title: 'Unmapped iOS-only items (LookUp / SearchWeb / LiveText)',
        steps: 'Long-press this field.',
        expected: 'Opt-in A17: no Android items map, so SystemContextMenuPlugin hides rather than showing an empty bar.',
        child: TextField(
          key: const Key('case_14_unmapped_ios_items'),
          controller: _unmappedItemsController,
          decoration: const InputDecoration(
            labelText: 'Only iOS-only items',
            border: OutlineInputBorder(),
          ),
          contextMenuBuilder:
              (BuildContext context, EditableTextState editableTextState) {
                return _systemMenuWithFallback(
                  context,
                  editableTextState,
                  const <IOSSystemContextMenuItem>[
                    IOSSystemContextMenuItemLookUp(),
                    IOSSystemContextMenuItemSearchWeb(),
                    IOSSystemContextMenuItemLiveText(),
                  ],
                );
              },
        ),
      ),
      _ChecklistCard(
        number: 15,
        title: 'Scroll, rotation & delayed hideToolbar()',
        steps: 'Open a toolbar, scroll the list or rotate the screen, or tap the button below while a toolbar is open.',
        expected: 'Bar tracks anchor on scroll/rotation and dismisses cleanly when Flutter calls hideToolbar().',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton(
              onPressed: () {
                _delayedHideTimer?.cancel();
                _log('15. Scheduled hideToolbar() in 1.5s');
                _delayedHideTimer = Timer(
                  const Duration(milliseconds: 1500),
                  () {
                    final EditableTextState? editable = FocusManager
                        .instance
                        .primaryFocus
                        ?.context
                        ?.findAncestorStateOfType<EditableTextState>();
                    editable?.hideToolbar();
                    _log(
                      '15. Called hideToolbar() (found=${editable != null})',
                    );
                  },
                );
              },
              child: const Text('Hide focused bar in 1.5s'),
            ),
          ],
        ),
      ),
      _ChecklistCard(
        number: 16,
        title: 'Dark app on a light system',
        steps: 'Switch app theme to Dark while OS stays Light, then long-press the field.',
        expected: 'App turns dark while system floating toolbar continues following the OS theme.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SegmentedButton<ThemeMode>(
              segments: const <ButtonSegment<ThemeMode>>[
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  label: Text('System'),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  label: Text('Light'),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                ),
              ],
              selected: <ThemeMode>{widget.themeMode},
              onSelectionChanged: (Set<ThemeMode> next) {
                widget.onThemeModeChanged(next.first);
                _log('16. App theme -> ${next.first.name}');
              },
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('case_16_theme_field'),
              controller: _themeController,
              decoration: const InputDecoration(
                labelText: 'Theme check field',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      _ChecklistCard(
        number: 17,
        title: 'App locale different from system locale',
        steps: 'Select French (fr) or Arabic (ar) while system is English, then select a word.',
        expected: 'Share comes from WidgetsLocalizations (Partager / مشاركة); Paste/Cut/Copy/Select all follow system locale.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SegmentedButton<String>(
              segments: const <ButtonSegment<String>>[
                ButtonSegment<String>(value: 'sys', label: Text('Sys')),
                ButtonSegment<String>(value: 'en', label: Text('en')),
                ButtonSegment<String>(value: 'fr', label: Text('fr')),
                ButtonSegment<String>(value: 'ar', label: Text('ar')),
              ],
              selected: <String>{widget.locale?.languageCode ?? 'sys'},
              onSelectionChanged: (Set<String> next) {
                final String code = next.first;
                final Locale? locale = code == 'sys' ? null : Locale(code);
                widget.onLocaleChanged(locale);
                _log('17. App locale -> $code');
              },
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('case_17_locale_field'),
              controller: _localeController,
              decoration: const InputDecoration(
                labelText: 'Locale check field',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      _ChecklistCard(
        number: 18,
        title: 'Password field (obscureText near bottom)',
        steps: 'Close keyboard, scroll so this field sits near bottom, then long-press.',
        expected: 'Opt-in A17: Paste only (no Cut/Copy) and no assertion crash when keyboard inset lifts the field.',
        child: TextField(
          key: const Key('case_18_password'),
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'obscureText: true',
            border: OutlineInputBorder(),
          ),
          onChanged: (String value) {
            _log('18. Password onChanged len=${value.length}');
          },
        ),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('System Toolbar Checklist')),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool stickyChrome = constraints.maxHeight >= 420;
          return Column(
            children: <Widget>[
              if (stickyChrome)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    headerPanel,
                    logPanel,
                    const Divider(height: 1),
                  ],
                )
              else
                const SizedBox.shrink(),
              Expanded(
                child: ListView(
                  controller: _scrollController,
                  padding: EdgeInsets.fromLTRB(
                    12,
                    stickyChrome ? 12 : 8,
                    12,
                    stickyChrome ? 240 : 120,
                  ),
                  children: cards,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderPanel extends StatelessWidget {
  const _HeaderPanel({
    required this.androidVersion,
    required this.manifestSummary,
    required this.supportsShowingSystemContextMenu,
    required this.isSupported,
  });

  final String androidVersion;
  final String manifestSummary;
  final String supportsShowingSystemContextMenu;
  final String isSupported;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colors.surfaceContainerLow,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _FactRow(label: 'OS / API', value: androidVersion),
          _FactRow(label: 'Manifest opt-in', value: manifestSummary),
          _FactRow(
            label: 'supportsShowingSystemContextMenu',
            value: supportsShowingSystemContextMenu,
          ),
          _FactRow(label: 'SystemContextMenu.isSupported', value: isSupported),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextStyle? base = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: base?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(value, style: base, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _LogPanel extends StatelessWidget {
  const _LogPanel({
    required this.logs,
    required this.onClear,
    required this.onUnfocus,
  });

  final List<String> logs;
  final VoidCallback onClear;
  final VoidCallback onUnfocus;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: colors.surfaceContainer,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                'Dart Log (newest first)',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              TextButton(onPressed: onUnfocus, child: const Text('Unfocus')),
              TextButton(onPressed: onClear, child: const Text('Clear')),
            ],
          ),
          SizedBox(
            height: 64,
            child: logs.isEmpty
                ? Text(
                    'No events yet — try a checklist card below.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                : ListView.builder(
                    itemCount: logs.length,
                    itemBuilder: (BuildContext context, int index) {
                      return Text(
                        logs[index],
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(fontFamily: 'monospace', fontSize: 11),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  const _ChecklistCard({
    required this.number,
    required this.title,
    required this.steps,
    required this.expected,
    required this.child,
  });

  final int number;
  final String title;
  final String steps;
  final String expected;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    '$number. $title',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Try: $steps', style: textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(
                    'Expected: $expected',
                    style: textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Semantics(container: true, explicitChildNodes: true, child: child),
          ],
        ),
      ),
    );
  }
}
