import 'package:equatable/equatable.dart';
import 'package:imprest_cash/core/imprest/imprest_enums.dart';
import 'package:imprest_cash/core/network/json_read.dart';

/// One master-data row for dropdowns: account, book, cost centre,
/// instrument or user. Shape of the proposed lookup endpoints (DESIGN.md O2).
class LookupItem extends Equatable {
  const LookupItem({required this.id, required this.name, this.code, this.type, this.bookType = BookType.unknown, this.isActive = true});

  factory LookupItem.fromJson(Map<String, dynamic> j) => LookupItem(
        id: readInt(j['id']),
        name: readString(j['name']),
        code: readStringOrNull(j['code']),
        type: readStringOrNull(j['type']),
        bookType: readEnum(j['bookType'], BookType.values, BookType.unknown, (e) => e.wire),
        isActive: readBool(j['isActive'], true),
      );

  final int id;
  final String name;
  final String? code;
  final String? type;
  final BookType bookType;
  final bool isActive;

  String get display {
    final base = code == null ? name : '$code - $name';
    return bookType == BookType.unknown ? base : '$base (${bookType.label})';
  }

  @override
  List<Object?> get props => [id, name, code, type, bookType, isActive];
}
