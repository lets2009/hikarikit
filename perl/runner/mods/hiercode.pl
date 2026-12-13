# hiercode の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'hiercode',
    requires => ['HikariKit::Hiercode'],
    funcs    => [
        ['hiercode.code.validate', 'string string', 'bool', 'HikariKit::Hiercode::validate'],
        ['hiercode.code.level', 'string string', 'int', 'HikariKit::Hiercode::level'],
        ['hiercode.code.segments', 'string string', 'list:string', 'HikariKit::Hiercode::segments'],
        ['hiercode.code.join', 'list:string string', 'string', 'HikariKit::Hiercode::join_'],
        ['hiercode.code.parent', 'string string', 'string', 'HikariKit::Hiercode::parent'],
        ['hiercode.code.ancestors', 'string string', 'list:string', 'HikariKit::Hiercode::ancestors'],
        ['hiercode.code.is_ancestor', 'string string string', 'bool', 'HikariKit::Hiercode::is_ancestor'],
        ['hiercode.code.sort', 'list:string string', 'list:string', 'HikariKit::Hiercode::sort_'],
        ['hiercode.code.to_table', 'list:string string', 'table', 'HikariKit::Hiercode::to_table'],
        ['hiercode.code.from_table', 'table string', 'table', 'HikariKit::Hiercode::from_table'],
        ['hiercode.code.next_sibling', 'list:string string string enum', 'string', 'HikariKit::Hiercode::next_sibling'],
    ],
};
