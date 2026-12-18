/// Data types for the generated snippets and API reference.
library;

/// The code behind one live example (a `DemoSection` of the example gallery).
class DemoSnippet {
  const DemoSnippet({required this.title, this.description, required this.code});

  final String title;
  final String? description;
  final String code;
}

enum ApiKind { widget, classType, enumeration, function, typedef }

/// A documented public declaration of the library.
class ApiEntry {
  const ApiEntry({
    required this.kind,
    required this.name,
    this.doc = '',
    this.typeParameters,
    this.superclass,
    this.signature,
    this.constructors = const [],
    this.values = const [],
    this.statics = const [],
    this.members = const [],
  });

  final ApiKind kind;
  final String name;
  final String doc;
  final String? typeParameters;
  final String? superclass;
  final String? signature;
  final List<ApiConstructor> constructors;

  /// Enum values.
  final List<ApiValue> values;

  /// Public static constants and fields.
  final List<ApiValue> statics;

  /// Public methods, getters and (for state objects) fields.
  final List<ApiValue> members;
}

class ApiConstructor {
  const ApiConstructor({required this.name, this.doc = '', this.factory = false, this.params = const []});

  final String name;
  final String doc;
  final bool factory;
  final List<ApiParam> params;
}

class ApiParam {
  const ApiParam({
    required this.name,
    required this.type,
    this.required = false,
    this.positional = false,
    this.defaultValue,
    this.doc = '',
  });

  final String name;
  final String type;
  final bool required;
  final bool positional;
  final String? defaultValue;
  final String doc;
}

/// A name (enum value, static, member signature) with its doc comment.
class ApiValue {
  const ApiValue({required this.name, this.doc = ''});

  final String name;
  final String doc;
}
