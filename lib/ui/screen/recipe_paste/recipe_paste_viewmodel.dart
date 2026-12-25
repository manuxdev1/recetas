import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:stacked/stacked.dart';

/// ViewModel de la entrada de una receta por enlace o por texto.
class RecipePasteViewModel extends BaseViewModel with NavigatorMixin {
  RecipePasteViewModel(this._source);

  final RecipeSourceRepository _source;

  String _text = '';
  bool _isReading = false;
  RecipeSourceError? _problem;

  bool get isReading => _isReading;
  bool get canRead => _text.trim().isNotEmpty;
  RecipeSourceError? get problem => _problem;

  void setText(String value) {
    _text = value;
    _problem = null;
    notifyListeners();
  }

  /// Lee lo pegado y pasa a revisarlo. Esta pantalla queda debajo, con su
  /// texto, por si hay que volver a corregirlo.
  Future<void> read() async {
    if (_isReading || !canRead) return;
    _isReading = true;
    _problem = null;
    notifyListeners();
    try {
      final recipe = await _source.read(_text);
      // Si salió mientras cargaba, ya no quiere verla.
      if (disposed) return;
      unawaited(navigationService.navigateToRecipeImportView(recipe: recipe));
    } on RecipeSourceException catch (e) {
      _problem = e.error;
    } finally {
      _isReading = false;
      if (!disposed) notifyListeners();
    }
  }

  void goBack() => navigationService.back();
}
