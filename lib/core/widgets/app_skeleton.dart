import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class _SkeletonScope extends InheritedNotifier<AnimationController> {
  const _SkeletonScope({
    required AnimationController controller,
    required super.child,
  }) : super(notifier: controller);

  static double? valueOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SkeletonScope>();
    return scope?.notifier?.value;
  }
}

class AppSkeletonScope extends StatefulWidget {
  final Widget child;

  const AppSkeletonScope({super.key, required this.child});

  @override
  State<AppSkeletonScope> createState() => _AppSkeletonScopeState();
}

class _AppSkeletonScopeState extends State<AppSkeletonScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SkeletonScope(controller: _controller, child: widget.child);
  }
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  static const Color _baseColor = Color(0xFFE7DFD3);
  static const Color _highlightColor = Color(0xFFF3EDE3);

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final t = _SkeletonScope.valueOf(context) ?? 0.35;
    final color = Color.lerp(_baseColor, _highlightColor, t) ?? _baseColor;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  final double size;

  const SkeletonCircle({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: size,
      height: size,
      borderRadius: size / 2,
    );
  }
}

class SkeletonChipRow extends StatelessWidget {
  final int count;

  const SkeletonChipRow({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    final widths = [64.0, 84.0, 72.0, 92.0];
    return AppSkeletonScope(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(
          count,
          (i) => SkeletonBox(
            width: widths[i % widths.length],
            height: 32,
            borderRadius: 16,
          ),
        ),
      ),
    );
  }
}

class _SkeletonSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const _SkeletonSurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class HomePageSkeleton extends StatelessWidget {
  const HomePageSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeaderSkeleton(),
            const SizedBox(height: 16),
            const _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Column(
                children: [
                  Row(
                    children: [
                      SkeletonCircle(size: 44),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 135, height: 16),
                            SizedBox(height: 6),
                            SkeletonBox(width: 175, height: 12),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      SkeletonBox(width: 78, height: 22, borderRadius: 12),
                    ],
                  ),
                  SizedBox(height: 12),
                  Divider(height: 1, color: AppColors.border),
                  SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 125, height: 11),
                      SkeletonBox(width: 132, height: 20, borderRadius: 8),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    SkeletonBox(width: 18, height: 18, borderRadius: 5),
                    SizedBox(width: 8),
                    SkeletonBox(width: 118, height: 15),
                  ],
                ),
                SkeletonBox(width: 86, height: 22, borderRadius: 12),
              ],
            ),
            const SizedBox(height: 12),
            const _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 90, height: 125, borderRadius: 8),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 72, height: 10, borderRadius: 4),
                            SizedBox(height: 6),
                            SkeletonBox(height: 17),
                            SizedBox(height: 5),
                            SkeletonBox(width: 110, height: 12),
                            SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SkeletonBox(width: 96, height: 11),
                                SkeletonBox(width: 28, height: 11),
                              ],
                            ),
                            SizedBox(height: 6),
                            SkeletonBox(height: 6, borderRadius: 4),
                            SizedBox(height: 10),
                            SkeletonBox(width: 132, height: 11),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),
                  SkeletonBox(height: 50, borderRadius: 25),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const _HomeSectionSkeleton(),
            const SizedBox(height: 24),
            const _HomeSectionSkeleton(),
          ],
        ),
      ),
    );
  }
}

class AppHeaderSkeleton extends StatelessWidget {
  const AppHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SkeletonCircle(size: 40),
        SizedBox(width: 12),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: SkeletonBox(width: 132, height: 16),
          ),
        ),
        SizedBox(width: 8),
        SkeletonBox(width: 50, height: 30, borderRadius: 20),
        SizedBox(width: 8),
        SkeletonCircle(size: 36),
      ],
    );
  }
}

class _HomeSectionSkeleton extends StatelessWidget {
  const _HomeSectionSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 165, height: 14),
                SizedBox(height: 5),
                SkeletonBox(width: 195, height: 11),
              ],
            ),
            SkeletonBox(width: 78, height: 14),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _HomeRecommendationCardSkeleton()),
            SizedBox(width: 12),
            Expanded(child: _HomeRecommendationCardSkeleton()),
          ],
        ),
      ],
    );
  }
}

class _HomeRecommendationCardSkeleton extends StatelessWidget {
  const _HomeRecommendationCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const _SkeletonSurfaceCard(
      padding: EdgeInsets.all(10),
      radius: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 140, borderRadius: 10),
          SizedBox(height: 10),
          SkeletonBox(height: 13),
          SizedBox(height: 5),
          SkeletonBox(width: 88, height: 11),
          SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 34, height: 12),
              SkeletonBox(width: 48, height: 11),
            ],
          ),
        ],
      ),
    );
  }
}

class _BookCardSkeletonItem extends StatelessWidget {
  const _BookCardSkeletonItem();

  @override
  Widget build(BuildContext context) {
    return const _SkeletonSurfaceCard(
      radius: 18,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 72, height: 104, borderRadius: 10),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 68, height: 22, borderRadius: 11),
                    SizedBox(height: 10),
                    SkeletonBox(height: 16),
                    SizedBox(height: 6),
                    SkeletonBox(width: 115, height: 12),
                    SizedBox(height: 10),
                    SkeletonBox(width: 85, height: 12),
                  ],
                ),
              ),
              SizedBox(width: 8),
              SkeletonCircle(size: 28),
            ],
          ),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SkeletonBox(width: 120, height: 12),
              SkeletonBox(width: 96, height: 28, borderRadius: 14),
            ],
          ),
        ],
      ),
    );
  }
}

class BookListSkeleton extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  const BookListSkeleton({
    super.key,
    this.itemCount = 4,
    this.padding = EdgeInsets.zero,
    this.shrinkWrap = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: ListView.separated(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (_, _) => const _BookCardSkeletonItem(),
      ),
    );
  }
}

class BookGridSkeleton extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  const BookGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsets.all(16),
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: GridView.builder(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        padding: padding,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.62,
        ),
        itemCount: itemCount,
        itemBuilder: (_, _) => const _SkeletonSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: SkeletonBox(height: 160, borderRadius: 12)),
              SizedBox(height: 10),
              SkeletonBox(height: 14),
              SizedBox(height: 6),
              SkeletonBox(width: 90, height: 11),
              SizedBox(height: 10),
              SkeletonBox(height: 30, borderRadius: 15),
            ],
          ),
        ),
      ),
    );
  }
}

class BookDetailSkeleton extends StatelessWidget {
  const BookDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          children: const [
            SkeletonBox(width: 148, height: 214, borderRadius: 16),
            SizedBox(height: 20),
            SkeletonBox(width: 220, height: 22),
            SizedBox(height: 8),
            SkeletonBox(width: 140, height: 14),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: SkeletonBox(height: 64, borderRadius: 14)),
                SizedBox(width: 10),
                Expanded(child: SkeletonBox(height: 64, borderRadius: 14)),
                SizedBox(width: 10),
                Expanded(child: SkeletonBox(height: 64, borderRadius: 14)),
              ],
            ),
            SizedBox(height: 18),
            _SkeletonSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 110, height: 16),
                  SizedBox(height: 12),
                  SkeletonBox(height: 12),
                  SizedBox(height: 8),
                  SkeletonBox(height: 12),
                  SizedBox(height: 8),
                  SkeletonBox(width: 200, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfilePageSkeleton extends StatelessWidget {
  const ProfilePageSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppHeaderSkeleton(),
            const SizedBox(height: 16),
            const _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SkeletonCircle(size: 78),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: SkeletonBox(height: 20)),
                            SizedBox(width: 12),
                            SkeletonCircle(size: 32),
                          ],
                        ),
                        SizedBox(height: 6),
                        SkeletonBox(width: 96, height: 13),
                        SizedBox(height: 8),
                        SkeletonBox(height: 12),
                        SizedBox(height: 5),
                        SkeletonBox(width: 135, height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Row(
              children: [
                Expanded(
                  child: _SkeletonSurfaceCard(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                    radius: 16,
                    child: Column(
                      children: [
                        SkeletonCircle(size: 42),
                        SizedBox(height: 8),
                        SkeletonBox(width: 60, height: 15),
                        SizedBox(height: 5),
                        SkeletonBox(width: 72, height: 11),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _SkeletonSurfaceCard(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                    radius: 16,
                    child: Column(
                      children: [
                        SkeletonCircle(size: 42),
                        SizedBox(height: 8),
                        SkeletonBox(width: 60, height: 15),
                        SizedBox(height: 5),
                        SkeletonBox(width: 72, height: 11),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _SkeletonSurfaceCard(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
                    radius: 16,
                    child: Column(
                      children: [
                        SkeletonCircle(size: 42),
                        SizedBox(height: 8),
                        SkeletonBox(width: 60, height: 15),
                        SizedBox(height: 5),
                        SkeletonBox(width: 72, height: 11),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 175, height: 15),
                      SkeletonBox(width: 44, height: 13),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            SkeletonBox(height: 118, borderRadius: 10),
                            SizedBox(height: 6),
                            SkeletonBox(height: 12),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: [
                            SkeletonBox(height: 118, borderRadius: 10),
                            SizedBox(height: 6),
                            SkeletonBox(height: 12),
                          ],
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: [
                            SkeletonBox(height: 118, borderRadius: 10),
                            SizedBox(height: 6),
                            SkeletonBox(height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Row(
                children: [
                  SkeletonCircle(size: 38),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 125, height: 14),
                        SizedBox(height: 5),
                        SkeletonBox(width: 160, height: 11),
                      ],
                    ),
                  ),
                  SkeletonBox(width: 56, height: 24, borderRadius: 12),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 150, height: 15),
                  SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: SkeletonBox(height: 68, borderRadius: 12)),
                      SizedBox(width: 10),
                      Expanded(child: SkeletonBox(height: 68, borderRadius: 12)),
                      SizedBox(width: 10),
                      Expanded(child: SkeletonBox(height: 68, borderRadius: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FriendProfileSkeleton extends StatelessWidget {
  const FriendProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: const [
            _SkeletonSurfaceCard(
              padding: EdgeInsets.all(20),
              radius: 20,
              child: Column(
                children: [
                  SkeletonCircle(size: 100),
                  SizedBox(height: 12),
                  SkeletonBox(width: 145, height: 20),
                  SizedBox(height: 6),
                  SkeletonBox(width: 92, height: 13),
                  SizedBox(height: 10),
                  SkeletonBox(width: 200, height: 12),
                  SizedBox(height: 16),
                  SkeletonBox(height: 44, borderRadius: 12),
                ],
              ),
            ),
            SizedBox(height: 16),
            _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 105, height: 13),
                      SizedBox(height: 6),
                      SkeletonBox(width: 78, height: 24),
                      SizedBox(height: 5),
                      SkeletonBox(width: 125, height: 12),
                    ],
                  ),
                  SkeletonCircle(size: 48),
                ],
              ),
            ),
            SizedBox(height: 16),
            _SkeletonSurfaceCard(
              padding: EdgeInsets.all(16),
              radius: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 155, height: 15),
                  SizedBox(height: 14),
                  SkeletonBox(height: 10, borderRadius: 5),
                  SizedBox(height: 10),
                  SkeletonBox(width: 210, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReadingSessionSkeleton extends StatelessWidget {
  const ReadingSessionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          children: const [
            AppHeaderSkeleton(),
            SizedBox(height: 16),
            Row(
              children: [
                SkeletonBox(width: 22, height: 22, borderRadius: 6),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 96, height: 11),
                      SizedBox(height: 5),
                      SkeletonBox(width: 165, height: 16),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                SkeletonBox(width: 84, height: 24, borderRadius: 20),
              ],
            ),
            SizedBox(height: 16),
            _SkeletonSurfaceCard(
              padding: EdgeInsets.all(14),
              radius: 16,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SkeletonBox(width: 55, height: 75, borderRadius: 8),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 84, height: 10, borderRadius: 4),
                        SizedBox(height: 6),
                        SkeletonBox(height: 15),
                        SizedBox(height: 5),
                        SkeletonBox(width: 105, height: 11),
                        SizedBox(height: 7),
                        SkeletonBox(width: 128, height: 22, borderRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            _SkeletonSurfaceCard(
              padding: EdgeInsets.all(20),
              radius: 20,
              child: Column(
                children: [
                  SkeletonBox(width: 170, height: 22, borderRadius: 12),
                  SizedBox(height: 16),
                  SkeletonBox(width: 196, height: 44, borderRadius: 10),
                  SizedBox(height: 6),
                  SkeletonBox(width: 148, height: 11),
                  SizedBox(height: 20),
                  _SkeletonSurfaceCard(
                    padding: EdgeInsets.all(12),
                    radius: 14,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SkeletonBox(width: 96, height: 12),
                            SkeletonBox(width: 68, height: 12),
                          ],
                        ),
                        SizedBox(height: 10),
                        SkeletonBox(height: 6, borderRadius: 4),
                        SizedBox(height: 10),
                        SkeletonBox(height: 44, borderRadius: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: SkeletonBox(height: 48, borderRadius: 14),
                ),
                SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SkeletonBox(height: 48, borderRadius: 14),
                ),
              ],
            ),
            SizedBox(height: 14),
            SkeletonBox(width: 96, height: 14, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}

class ListCardSkeletonList extends StatelessWidget {
  final int itemCount;
  final bool withAvatar;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  const ListCardSkeletonList({
    super.key,
    this.itemCount = 5,
    this.withAvatar = true,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 24),
    this.shrinkWrap = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: ListView.separated(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        padding: padding,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => _SkeletonSurfaceCard(
          child: Row(
            children: [
              if (withAvatar) ...[
                const SkeletonCircle(size: 46),
                const SizedBox(width: 12),
              ],
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 150, height: 15),
                    SizedBox(height: 8),
                    SkeletonBox(height: 12),
                    SizedBox(height: 6),
                    SkeletonBox(width: 90, height: 10),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const SkeletonBox(width: 68, height: 32, borderRadius: 14),
            ],
          ),
        ),
      ),
    );
  }
}

class FormSectionSkeleton extends StatelessWidget {
  const FormSectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppSkeletonScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: const [
            _SkeletonSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 16),
                  SizedBox(height: 14),
                  SkeletonBox(height: 46, borderRadius: 12),
                  SizedBox(height: 12),
                  SkeletonBox(height: 46, borderRadius: 12),
                  SizedBox(height: 12),
                  SkeletonBox(height: 84, borderRadius: 12),
                ],
              ),
            ),
            SizedBox(height: 14),
            _SkeletonSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 160, height: 16),
                  SizedBox(height: 14),
                  SkeletonBox(height: 46, borderRadius: 12),
                  SizedBox(height: 12),
                  SkeletonBox(height: 44, borderRadius: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
