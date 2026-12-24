import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

/// Widgets the other demo pages do not show: `GlassBatch`, popovers, a menu
/// controller, date widgets, `GlassForm` and a sliver refresh. Run with
/// `flutter run -t lib/more_widgets_demo.dart`.
Future<void> main() async {
  await AdaptiveLiquidGlass.initialize();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      darkTheme: ThemeData(brightness: Brightness.dark),
      home: const MoreWidgetsDemo(),
    ),
  );
}

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// The demo page.
class MoreWidgetsDemo extends StatefulWidget {
  /// Creates the page.
  const MoreWidgetsDemo({super.key});

  @override
  State<MoreWidgetsDemo> createState() => _MoreWidgetsDemoState();
}

class _MoreWidgetsDemoState extends State<MoreWidgetsDemo> {
  final _menu = GlassMenuController();
  DateTime _date = DateTime(2026, 10, 6);

  @override
  Widget build(BuildContext context) => GlassScaffold(
    navigationBar: const GlassNavigationBar(title: Text('More widgets')),
    // Below the scaffold, so the padding clears the bar.
    body: Builder(
      builder: (context) => ListView(
        padding: MediaQuery.paddingOf(context)
            .add(const EdgeInsetsDirectional.all(20)),
        children: [
          const _Caption('GlassBatch: many chips, one native view'),
          GlassBatch(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 1; i <= 12; i++)
                  GlassChip(label: 'Tag $i', onSelected: (_) {}),
              ],
            ),
          ),
          const _Caption('Popover and menu controller'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Builder(
                builder: (context) => GlassButton(
                  onPressed: () => showGlassPopover<void>(
                    context: context,
                    builder: (_) => const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('A popover'),
                    ),
                  ),
                  child: const Text('Popover'),
                ),
              ),
              GlassMenuButton(
                icon: CupertinoIcons.ellipsis,
                semanticLabel: 'Actions',
                controller: _menu,
                items: [GlassMenuItem(label: 'Copy', onSelected: () {})],
              ),
              GlassButton(
                onPressed: _menu.open,
                child: const Text('Open that menu'),
              ),
            ],
          ),
          const _Caption('Button shape and size for a group of buttons'),
          GlassControlSizeScope(
            size: GlassControlSize.large,
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                GlassButton(
                  onPressed: () {},
                  shape: GlassButtonShape.capsule,
                  child: const Text('Capsule'),
                ),
                GlassButton(
                  onPressed: () {},
                  shape: GlassButtonShape.roundedRect,
                  child: const Text('Rounded'),
                ),
              ],
            ),
          ),
          const _Caption('Wheel date picker'),
          GlassDateWheel(
            value: _date,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030, 12, 31),
            onChanged: (d) => setState(() => _date = d),
          ),
          const _Caption('Calendar'),
          GlassButton(
            onPressed: () async {
              final picked = await showGlassDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030, 12, 31),
              );
              if (picked != null && mounted) setState(() => _date = picked);
            },
            child: const Text('Calendar sheet'),
          ),
          const SizedBox(height: 12),
          GlassCalendar(
            selected: _date,
            inline: true,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030, 12, 31),
            onSelected: (d) => setState(() => _date = d),
          ),
          const _Caption('More pages'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              GlassButton(
                onPressed: () => _push(context, const FormDemo()),
                child: const Text('Form'),
              ),
              GlassButton(
                onPressed: () => _push(context, const SliverRefreshDemo()),
                child: const Text('Sliver refresh'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(top: 24, bottom: 10),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

/// `GlassForm` with a `GlassGroupBox` and a `GlassSymbol`.
class FormDemo extends StatelessWidget {
  /// Creates the page.
  const FormDemo({super.key});

  @override
  Widget build(BuildContext context) => const GlassScaffold(
    navigationBar: GlassNavigationBar(
      leading: GlassBackButton(),
      title: Text('Form'),
    ),
    body: GlassForm(
      children: [
        GlassListSection(
          header: Text('Account'),
          children: [
            GlassListTile(
              leading: GlassSymbol('person.fill', fallback: Icons.person),
              title: Text('Name'),
              value: 'Sam',
            ),
          ],
        ),
        GlassGroupBox(
          label: Text('Storage'),
          child: Text('A titled box for content that is not a list.'),
        ),
      ],
    ),
  );
}

/// Pull to refresh as a sliver.
class SliverRefreshDemo extends StatelessWidget {
  /// Creates the page.
  const SliverRefreshDemo({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CustomScrollView(
      physics: const GlassRefreshScrollPhysics(),
      slivers: [
        const SliverGlassNavigationBar(largeTitle: Text('Updates')),
        SliverGlassRefresh(
          onRefresh: () => Future<void>.delayed(const Duration(seconds: 1)),
        ),
        SliverList.builder(
          itemCount: 30,
          itemBuilder: (_, i) => ListTile(title: Text('Update ${i + 1}')),
        ),
      ],
    ),
  );
}
