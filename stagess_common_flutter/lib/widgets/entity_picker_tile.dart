import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:stagess_common/models/persons/teacher.dart';
import 'package:stagess_common/models/school_boards/school.dart';
import 'package:stagess_common_flutter/widgets/autocomplete_options_builder.dart';

class EntityPickerController {
  TextEditingController? _textController;
  final List<VoidCallback> _listeners = [];

  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  final String allElementsTitle;
  final Map<String, String> _allElements = {};

  String? _selection;
  String? get selection => _selection;
  String? get selectionId =>
      _allElements.entries.firstWhereOrNull((e) => e.value == _selection)?.key;

  set selection(String? value) {
    _selection = value;
    _textController?.text = value ?? '';
    _formKey.currentState?.didChange(value);
    for (final listener in _listeners) {
      listener();
    }
  }

  EntityPickerController({
    required this.allElementsTitle,
    required String? initialId,
    required List<School> schools,
    required List<Teacher> teachers,
  }) {
    _allElements.addAll(schools.asMap().map((_, v) => MapEntry(v.id, v.name)));
    _allElements.addAll(
      teachers.asMap().map((k, v) => MapEntry(v.id, v.fullName)),
    );
    _selection = _allElements[initialId] ?? allElementsTitle;
  }

  final _formKey = GlobalKey<FormFieldState<String>>();

  void dispose() {
    // Since _textController is managed by the FormField, we don't need to
    // dispose of it here.
  }
}

class EntityPickerTile extends StatelessWidget {
  const EntityPickerTile({
    super.key,
    this.title,
    required this.controller,
    required this.editMode,
  });

  final String? title;
  final EntityPickerController controller;
  final bool editMode;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      key: controller._formKey,
      initialValue: controller._selection,
      builder: (field) => _builder(context, field),
      enabled: editMode,
    );
  }

  Widget _builder(BuildContext context, FormFieldState<String> state) {
    final allOptions = [
      controller.allElementsTitle,
      ...controller._allElements.values,
    ];

    void commitSelectionFromText(String? rawText) {
      final trimmedText = rawText?.trim() ?? '';

      // Empty or matching the "all" title → revert to default
      if (trimmedText.isEmpty ||
          trimmedText.toLowerCase() ==
              controller.allElementsTitle.trim().toLowerCase()) {
        controller.selection = controller.allElementsTitle;
        return;
      }

      final matchedValue = controller._allElements.values.firstWhereOrNull(
        (v) => v.trim().toLowerCase() == trimmedText.toLowerCase(),
      );

      controller.selection = matchedValue ?? controller.allElementsTitle;
    }

    return Autocomplete<String>(
      initialValue: TextEditingValue(text: controller._selection ?? ''),
      optionsBuilder: (textEditingValue) {
        final text = textEditingValue.text.trim();
        final normalizedText = text.toLowerCase();

        // Suggestions are computed here; selection state should not be mutated,
        // otherwise the parent widget rebuilds while the dropdown is opening and
        // Enter/click selection becomes inconsistent.
        // Show all options when empty or when the full default title is displayed
        // (i.e. the user focused the field without changing it yet).
        if (text.isEmpty ||
            normalizedText ==
                controller.allElementsTitle.trim().toLowerCase()) {
          return allOptions;
        }

        return allOptions.where(
          (e) =>
              e.toLowerCase().contains(normalizedText) &&
              e.toLowerCase() != normalizedText,
        );
      },
      optionsViewBuilder: (context, onSelected, options) =>
          OptionsBuilderForAutocomplete(
        onSelected: onSelected,
        options: options,
        optionToString: (String e) => e,
      ),
      onSelected: (item) => controller.selection = item,
      fieldViewBuilder: (_, textController, focusNode, onSubmitted) {
        controller._textController = textController;

        return Focus(
          onFocusChange: (hasFocus) {
            if (!hasFocus) commitSelectionFromText(textController.text);
          },
          child: TextFormField(
            controller: controller._textController,
            focusNode: focusNode,
            readOnly: false,
            enabled: editMode,
            style: const TextStyle(color: Colors.black),
            autovalidateMode: AutovalidateMode.onUnfocus,
            onFieldSubmitted: (_) => onSubmitted(),
            validator: (value) => validateExactAutocompleteOption<String>(
              value: value,
              options: allOptions,
              optionToString: (e) => e,
              errorMessage: 'Sélectionner une option dans la liste',
            ),
            decoration: InputDecoration(
              labelText: title ?? 'Sélectionner dans la liste',
              labelStyle: const TextStyle(color: Colors.black),
              errorText: state.errorText,
              suffixIcon: editMode
                  ? IconButton(
                      onPressed: () {
                        if (focusNode.hasFocus) focusNode.previousFocus();
                        controller.selection = controller.allElementsTitle;
                        textController.text = controller.allElementsTitle;
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }
}
