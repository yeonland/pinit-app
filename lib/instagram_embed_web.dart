import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:web/web.dart' as web;

import 'instagram_embed.dart';
import 'instagram_embed_stub.dart' as stub;

// 웹: 인스타그램 공식 임베드를 iframe으로 표시 (원작자 계정 · 출처가 함께 보임)
class InstagramPost extends StatefulWidget {
  final String url;
  const InstagramPost({super.key, required this.url});

  @override
  State<InstagramPost> createState() => _InstagramPostState();
}

class _InstagramPostState extends State<InstagramPost> {
  bool _loaded = false; // iframe 문서를 다 불러오기 전까지 로딩 표시

  @override
  Widget build(BuildContext context) {
    final embedUrl = instagramEmbedUrl(widget.url);
    if (embedUrl == null) return stub.InstagramPost(url: widget.url);

    // 게시물 카드가 너무 커지지 않게 폭을 제한 (넘치는 부분은 iframe 안에서 스크롤)
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 540,
            child: Stack(
              fit: StackFit.expand,
              children: [
                HtmlElementView.fromTagName(
                  tagName: 'iframe',
                  onElementCreated: (Object element) {
                    final iframe = element as web.HTMLIFrameElement
                      ..src = embedUrl
                      ..style.border = 'none'
                      ..style.width = '100%'
                      ..style.height = '100%';
                    iframe.addEventListener(
                      'load',
                      ((web.Event _) {
                        if (mounted) setState(() => _loaded = true);
                      }).toJS,
                    );
                  },
                ),
                if (!_loaded) const _LoadingCover(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 피드 카드용 미리보기: 공식 임베드를 카드 크기로 축소해서 사진이 바로 보이게
class InstagramThumb extends StatefulWidget {
  final String url;
  final Widget fallback;
  const InstagramThumb({super.key, required this.url, required this.fallback});

  @override
  State<InstagramThumb> createState() => _InstagramThumbState();
}

class _InstagramThumbState extends State<InstagramThumb> {
  bool _loaded = false;

  @override
  Widget build(BuildContext context) {
    final embedUrl = instagramEmbedUrl(widget.url);
    if (embedUrl == null) return widget.fallback;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 임베드 최소 폭(326px)으로 그린 뒤 브라우저 CSS로 카드 폭에 맞게 축소 · 위쪽(계정 줄 + 사진)부터 보임
        // (Flutter FittedBox로 줄이면 웹에서 iframe 클리핑이 깨져 빈 칸이 됨)
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final scale = width / 326;
            return HtmlElementView.fromTagName(
              key: ValueKey(width), // 카드 폭이 바뀌면 배율을 다시 계산
              tagName: 'div',
              // 카드 탭이 임베드에 먹히지 않고 Flutter로 전달돼 상세 화면을 열도록
              hitTestBehavior: PlatformViewHitTestBehavior.transparent,
              onElementCreated: (Object element) {
                final box = element as web.HTMLDivElement
                  ..style.overflow = 'hidden'
                  ..style.pointerEvents = 'none';
                final iframe = web.HTMLIFrameElement()
                  ..src = embedUrl
                  ..setAttribute('scrolling', 'no') // 축소된 카드에 스크롤바가 보이지 않게
                  ..style.border = 'none'
                  ..style.width = '326px'
                  ..style.height = '${constraints.maxHeight / scale}px'
                  ..style.transformOrigin = '0 0'
                  ..style.transform = 'scale($scale)';
                iframe.addEventListener(
                  'load',
                  ((web.Event _) {
                    if (mounted) setState(() => _loaded = true);
                  }).toJS,
                );
                box.append(iframe);
              },
            );
          },
        ),
        if (!_loaded) const _LoadingCover(compact: true),
      ],
    );
  }
}

class _LoadingCover extends StatelessWidget {
  final bool compact;
  const _LoadingCover({this.compact = false});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).cardColor,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
          if (!compact) ...const [
            SizedBox(height: 12),
            Text('인스타그램 게시물 불러오는 중…', style: TextStyle(fontSize: 13, color: Colors.grey)),
          ],
        ],
      ),
    );
  }
}
