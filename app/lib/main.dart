import 'dart:math';

import 'package:flutter_localizations/flutter_localizations.dart';

import 'gallery/device_gallery.dart';
import 'review/review.dart';
import 'review/store.dart';
import 'ui/design.dart';
import 'ui/home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final size =
      WidgetsBinding.instance.platformDispatcher.views.first.physicalSize;
  final edge = min(2048, max(960, max(size.width, size.height * .7).ceil()));
  runApp(
    PhotoMatch(
      review: Review(DeviceGallery(), FileStore(privateDirectory), edge: edge),
    ),
  );
}

class PhotoMatch extends StatefulWidget {
  const PhotoMatch({super.key, required this.review});
  final Review review;

  @override
  State<PhotoMatch> createState() => _PhotoMatchState();
}

class _PhotoMatchState extends State<PhotoMatch> with WidgetsBindingObserver {
  final messenger = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.review.addListener(_feedback);
    widget.review.refresh();
  }

  void _feedback() {
    final review = widget.review;
    final text = review.message;
    if (text == null || review.failed || review.busy) return;
    messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.review.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.review.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Photo Match',
    scaffoldMessengerKey: messenger,
    debugShowCheckedModeBanner: false,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    // mono_ds uses the SDK's MaterialApp and its matching localizations.
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: MonoTheme.dark,
    home: Home(review: widget.review),
  );
}
