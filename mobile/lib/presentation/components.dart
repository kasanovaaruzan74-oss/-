import 'package:flutter/material.dart';

const brandColor = Color(0xFF4C408F);
const brandDark = Color(0xFF3D327A);
const brandSoft = Color(0xFFEEEAF8);
const canvasColor = Color(0xFFF3F5FA);
const inkColor = Color(0xFF20263A);
const secondaryInk = Color(0xFF505B70);
const borderColor = Color(0xFFD9DFE9);
const errorColor = Color(0xFFA23947);
const successColor = Color(0xFF216B53);

ThemeData deanFlowTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandColor).copyWith(
    primary: brandColor,
    primaryContainer: brandSoft,
    onPrimaryContainer: brandDark,
    surface: Colors.white,
    onSurface: inkColor,
    onSurfaceVariant: secondaryInk,
    error: errorColor,
    outline: borderColor,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: borderColor),
  );
  return base.copyWith(
    scaffoldBackgroundColor: canvasColor,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: inkColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: inkColor,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: brandColor, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: brandSoft,
      height: 68,
    ),
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        color: inkColor,
        fontSize: 27,
        fontWeight: FontWeight.w800,
        height: 1.2,
      ),
      titleLarge: const TextStyle(
        color: inkColor,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      titleMedium: const TextStyle(
        color: inkColor,
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      bodyMedium: const TextStyle(color: inkColor, fontSize: 14, height: 1.4),
      bodySmall: const TextStyle(
        color: secondaryInk,
        fontSize: 12,
        height: 1.4,
      ),
    ),
  );
}

class DeanFlowBrand extends StatelessWidget {
  const DeanFlowBrand({super.key, this.showSubtitle = true, this.size = 42});

  final bool showSubtitle;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.asset('assets/aiu-mark.png', width: size, height: size),
        ),
        const SizedBox(width: 11),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text.rich(
                TextSpan(
                  text: 'UniDoc ',
                  children: [
                    TextSpan(
                      text: 'Space',
                      style: TextStyle(color: brandColor),
                    ),
                  ],
                ),
                style: TextStyle(
                  color: inkColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (showSubtitle) ...[
                const SizedBox(height: 4),
                Text(
                  'Деканаттың цифрлық құжат айналымы',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class PageContent extends StatelessWidget {
  const PageContent({
    super.key,
    required this.children,
    this.onRefresh,
    this.maxWidth = 740,
  });

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final scroll = ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      children: children,
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: onRefresh == null
            ? scroll
            : RefreshIndicator(onRefresh: onRefresh!, child: scroll),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.subtitle, this.action});

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (action != null) ...[const SizedBox(width: 8), action!],
      ],
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borderColor),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class ColorIcon extends StatelessWidget {
  const ColorIcon(
    this.icon, {
    super.key,
    this.color = brandColor,
    this.background = brandSoft,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: size * .52),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.code});

  final String label;
  final String? code;

  @override
  Widget build(BuildContext context) {
    final key = '${code ?? ''} $label'.toLowerCase().replaceAll('_', '');
    final (foreground, background) = switch (key) {
      final status
          when _containsAny(status, [
            'completed',
            'archived',
            'аяқтал',
            'архив',
          ]) =>
        (successColor, const Color(0xFFE5F2EC)),
      final status
          when _containsAny(status, [
            'rejected',
            'overdue',
            'returned',
            'өтті',
            'қайтар',
            'бас тарт',
          ]) =>
        (errorColor, const Color(0xFFF8E9E9)),
      final status
          when _containsAny(status, ['inprogress', 'assigned', 'орындал']) =>
        (const Color(0xFF3F639F), const Color(0xFFE8EFF9)),
      final status when _containsAny(status, ['approval', 'review', 'келіс']) =>
        (const Color(0xFF80520D), const Color(0xFFF8F0DF)),
      _ => (brandDark, brandSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

bool _containsAny(String value, List<String> terms) =>
    terms.any(value.contains);

class StatePanel extends StatelessWidget {
  const StatePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        children: [
          ColorIcon(icon, size: 48),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 5),
          Text(
            description,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8E9E9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, size: 20, color: errorColor),
            const SizedBox(width: 9),
            Expanded(
              child: Text(message, style: const TextStyle(color: errorColor)),
            ),
          ],
        ),
      ),
    );
  }
}
