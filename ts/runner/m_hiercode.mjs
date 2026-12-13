// hiercode モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function hiercode({ HierCode }) {
  return {
    'hiercode.code.validate': ['string string', 'bool', (a, b) => HierCode.validate(a, b)],
    'hiercode.code.level': ['string string', 'int', (a, b) => HierCode.level(a, b)],
    'hiercode.code.segments': ['string string', 'list:string', (a, b) => HierCode.segments(a, b)],
    'hiercode.code.join': ['list:string string', 'string', (a, b) => HierCode.join(a, b)],
    'hiercode.code.parent': ['string string', 'string', (a, b) => HierCode.parent(a, b)],
    'hiercode.code.ancestors': ['string string', 'list:string', (a, b) => HierCode.ancestors(a, b)],
    'hiercode.code.is_ancestor': ['string string string', 'bool', (a, b, c) => HierCode.isAncestor(a, b, c)],
    'hiercode.code.sort': ['list:string string', 'list:string', (a, b) => HierCode.sort(a, b)],
    'hiercode.code.to_table': ['list:string string', 'table', (a, b) => HierCode.toTable(a, b)],
    'hiercode.code.from_table': ['table string', 'table', (a, b) => HierCode.fromTable(a, b)],
    'hiercode.code.next_sibling': ['list:string string string enum', 'string', (a, b, c, d) => HierCode.nextSibling(a, b, c, d)],
  };
}
