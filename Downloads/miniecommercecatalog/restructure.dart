import 'dart:io';

const Map<String, String> layout = {
  'main.dart': '',
  'app.dart': 'app',
  'app_theme.dart': 'core/theme',
  'app_colors.dart': 'core/theme',
  'app_state.dart': 'core/state',
  'product.dart': 'core/models',
  'product_data.dart': 'core/data',
  'page_transitions.dart': 'core/utils',
  'app_snackbar.dart': 'core/widgets',
  'glass_dialog.dart': 'core/widgets',
  'glass_scrollbar.dart': 'core/widgets',
  'glass_sheet.dart': 'core/widgets',
  'product_image.dart': 'core/widgets',
  'shiny_logo.dart': 'core/widgets',
  'white_card.dart': 'core/widgets',
  'welcome_page.dart': 'features/welcome',
  'cartoon_character.dart': 'features/welcome/widgets',
  'login_page.dart': 'features/auth',
  'fox_avatar.dart': 'features/auth/widgets',
  'home_page.dart': 'features/home',
  'guide_message.dart': 'features/home/widgets',
  'offer_ticker.dart': 'features/home/widgets',
  'details_page.dart': 'features/product',
  'checkout_page.dart': 'features/cart',
  'order_confirmation_page.dart': 'features/cart',
  'profile_page.dart': 'features/profile',
};

final RegExp importPattern = RegExp(
  r'''(import\s+)(['"])((?!package:|dart:)[^'"]+\.dart)(['"])''',
);

String dirOf(String path) {
  final i = path.lastIndexOf('/');
  return i < 0 ? '' : path.substring(0, i);
}

String relativePath(String fromDir, String toPath) {
  final from = fromDir.split('/').where((p) => p.isNotEmpty).toList();
  final to = toPath.split('/');
  var i = 0;
  while (i < from.length && i < to.length - 1 && from[i] == to[i]) {
    i++;
  }
  return [...List.filled(from.length - i, '..'), ...to.sublist(i)].join('/');
}

void backup(Directory src, Directory dst) {
  dst.createSync(recursive: true);
  for (final e in src.listSync(recursive: true)) {
    final rel = e.path.substring(src.path.length + 1).replaceAll('\\', '/');
    final target = '${dst.path}/$rel';
    if (e is Directory) {
      Directory(target).createSync(recursive: true);
    } else if (e is File) {
      File(target).parent.createSync(recursive: true);
      e.copySync(target);
    }
  }
}

void main() {
  final lib = Directory('lib');
  if (!lib.existsSync()) {
    stderr.writeln(
      'Run this from your project root (the folder that contains lib/ and pubspec.yaml).',
    );
    exit(1);
  }

  final current = <String, String>{};
  for (final entity in lib.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      final rel = entity.path
          .replaceAll('\\', '/')
          .replaceFirst(RegExp(r'^lib/'), '');
      current[rel.split('/').last] = rel;
    }
  }

  final backupDir = Directory('../lib_backup_before_restructure');
  if (!backupDir.existsSync()) {
    backup(lib, backupDir);
    stdout.writeln('Backup saved to: ${backupDir.path}');
  }

  String target(String name) {
    if (layout.containsKey(name)) {
      final dir = layout[name]!;
      return dir.isEmpty ? name : '$dir/$name';
    }
    return current[name]!;
  }

  String fix(String text, String fromDir) {
    return text.replaceAllMapped(importPattern, (m) {
      final base = m.group(3)!.split('/').last;
      if (current.containsKey(base) || layout.containsKey(base)) {
        return '${m.group(1)}${m.group(2)}${relativePath(fromDir, target(base))}${m.group(4)}';
      }
      return m.group(0)!;
    });
  }

  final pending = <String, String>{};
  final moves = <String>[];

  for (final entry in current.entries) {
    final name = entry.key;
    final oldPath = entry.value;
    final text = File('lib/$oldPath').readAsStringSync();
    final newPath = target(name);

    if (name == 'main.dart' && !current.containsKey('app.dart')) {
      final mainMatch = RegExp(r'void\s+main\s*\(\s*\)\s*\{[^}]*\}\s*')
          .firstMatch(text);
      final hasWidgetClass = RegExp(
        r'class\s+\w+\s+extends\s+State(less|ful)Widget',
      ).hasMatch(text);

      if (mainMatch != null && hasWidgetClass) {
        final nl = text.contains('\r\n') ? '\r\n' : '\n';
        final className =
            RegExp(r'runApp\(\s*(?:const\s+)?(\w+)\(')
                .firstMatch(text)
                ?.group(1) ??
            'MyShop';
        final appText =
            text.substring(0, mainMatch.start) + text.substring(mainMatch.end);

        pending['app/app.dart'] = fix(appText, 'app').trimRight() + nl;
        pending['main.dart'] = [
          "import 'package:flutter/material.dart';",
          "import 'app/app.dart';",
          '',
          'void main() {',
          '  runApp(const $className());',
          '}',
          '',
        ].join(nl);
        moves.add('main.dart  ->  main.dart + app/app.dart');
        continue;
      }
    }

    pending[newPath] = fix(text, dirOf(newPath));
    if (newPath != oldPath) {
      moves.add('$oldPath  ->  $newPath');
    }
  }

  for (final oldPath in current.values) {
    final f = File('lib/$oldPath');
    if (f.existsSync()) {
      f.deleteSync();
    }
  }

  pending.forEach((path, text) {
    final f = File('lib/$path');
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(text);
  });

  if (moves.isEmpty) {
    stdout.writeln('Nothing to move. Everything is already in place.');
  } else {
    moves.sort();
    stdout.writeln('Done. ${moves.length} changes:');
    for (final m in moves) {
      stdout.writeln('  $m');
    }
  }
}
