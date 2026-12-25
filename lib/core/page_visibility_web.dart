import 'package:web/web.dart' as web;

bool isPageVisible() {
  return web.document.hidden == false;
}

void onPageVisibilityChanged(void Function(bool visible) callback) {
  web.document.onVisibilityChange.listen((_) {
    callback(web.document.hidden == false);
  });
}
